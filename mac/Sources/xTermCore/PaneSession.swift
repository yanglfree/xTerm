import Foundation
import SwiftUI
#if canImport(AppKit)
import AppKit
#endif
import SwiftTerm

/// Represents a single interactive terminal pane session.
@Observable
@MainActor
public final class PaneSession: Identifiable {
    public let id: UUID
    public var title: String
    public var currentDirectory: String
    public var gitBranch: String?
    public var isRunning: Bool
    public var exitCode: Int32?
    public var customLabel: String?
    
    /// Low-level input sink callback registered by the underlying TerminalView
    public var inputSink: (@MainActor (String) -> Void)?
    
    /// Request sink to tell the terminal view to clear screen or scrollback
    public var clearSink: (@MainActor () -> Void)?

    /// Request sink to discard scrollback history without clearing active screen
    public var clearScrollbackSink: (@MainActor () -> Void)?

    /// Request sink to reset terminal emulation state
    public var resetSink: (@MainActor () -> Void)?

    /// Request sink to restart the shell process inside this pane
    public var restartSink: (@MainActor () -> Void)?

    /// Request sink to trigger find in buffer
    public var searchSink: (@MainActor (String, Bool) -> Void)?

    /// Request sink to terminate the shell process inside this pane and release its resources
    public var terminateSink: (@MainActor () -> Void)?

    /// Indicates whether this session has been permanently terminated
    public private(set) var isTerminated: Bool = false

    public init(
        id: UUID = UUID(),
        title: String = "zsh",
        currentDirectory: String = FileManager.default.homeDirectoryForCurrentUser.path,
        customLabel: String? = nil
    ) {
        self.id = id
        self.title = title
        self.currentDirectory = currentDirectory
        self.isRunning = true
        self.exitCode = nil
        self.customLabel = customLabel
        self.gitBranch = nil

        // Asynchronously detect git branch so initialization never blocks the main actor
        Task.detached(priority: .utility) { [weak self] in
            let branch = Self.detectGitBranch(at: currentDirectory)
            await MainActor.run { [weak self] in
                self?.gitBranch = branch
            }
        }
    }

    /// Sends text input to this pane's interactive shell.
    public func sendInput(_ text: String) {
        inputSink?(text)
    }

    /// Clears the terminal screen and scrollback buffer.
    public func clearBuffer() {
        clearSink?()
    }

    /// Clears only the terminal scrollback buffer.
    public func clearScrollback() {
        clearScrollbackSink?()
    }

    /// Resets the terminal emulator state.
    public func resetTerminal() {
        resetSink?()
    }

    /// Restarts the interactive shell process in this pane.
    public func restartSession() {
        restartSink?()
    }

    /// Searches text in the terminal view buffer.
    public func search(query: String, forward: Bool = true) {
        searchSink?(query, forward)
    }

    /// Permanently terminates the session, killing child processes and releasing buffers.
    public func terminate() {
        guard !isTerminated else { return }
        isTerminated = true
        isRunning = false
        terminateSink?()
        // Disconnect all sinks to break retain cycles and ensure clean deallocation
        inputSink = nil
        clearSink = nil
        clearScrollbackSink = nil
        resetSink = nil
        restartSink = nil
        searchSink = nil
        terminateSink = nil
    }

    /// Updates current directory and asynchronously evaluates the git branch.
    public func updateDirectory(_ path: String) {
        var cleanPath = path
        if cleanPath.hasPrefix("file://") {
            if let url = URL(string: cleanPath) {
                cleanPath = url.path
            }
        }
        guard cleanPath != self.currentDirectory else { return }
        guard FileManager.default.fileExists(atPath: cleanPath) else { return }
        self.currentDirectory = cleanPath

        Task.detached(priority: .utility) { [weak self] in
            let branch = Self.detectGitBranch(at: cleanPath)
            await MainActor.run { [weak self] in
                if self?.gitBranch != branch {
                    self?.gitBranch = branch
                }
            }
        }
    }

    /// Detects current git branch if the directory is a git repository.
    public nonisolated static func detectGitBranch(at path: String) -> String? {
        var dirURL = URL(fileURLWithPath: path)
        let fileManager = FileManager.default
        
        // Walk up to 4 directory levels looking for .git
        for _ in 0..<4 {
            let headURL = dirURL.appendingPathComponent(".git/HEAD")
            if fileManager.fileExists(atPath: headURL.path) {
                if let content = try? String(contentsOf: headURL, encoding: .utf8) {
                    let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
                    if trimmed.hasPrefix("ref: refs/heads/") {
                        return String(trimmed.dropFirst("ref: refs/heads/".count))
                    } else if trimmed.count >= 7 {
                        return String(trimmed.prefix(7)) // Detached HEAD hash
                    }
                }
                return "git"
            }
            let parent = dirURL.deletingLastPathComponent()
            if parent.path == dirURL.path { break }
            dirURL = parent
        }
        return nil
    }
}

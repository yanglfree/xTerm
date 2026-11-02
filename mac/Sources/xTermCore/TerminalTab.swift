import Foundation
import SwiftUI

/// Represents a single tab in the terminal application, containing a split-pane layout tree.
@Observable
@MainActor
public final class TerminalTab: Identifiable {
    public let id: UUID
    public var customTitle: String?
    public var rootPane: PaneNode
    public var activePaneId: UUID

    public var title: String {
        if let custom = customTitle, !custom.isEmpty {
            return custom
        }
        if let active = activeSession {
            return active.title.isEmpty ? "zsh" : active.title
        }
        return "Terminal"
    }

    /// Current resolved working directory path
    public var currentWorkingPath: String {
        guard let session = activeSession else {
            return FileManager.default.homeDirectoryForCurrentUser.path
        }
        if session.currentDirectory != FileManager.default.homeDirectoryForCurrentUser.path {
            return session.currentDirectory
        }
        if let extracted = ProcessDirectoryLookup.extractPath(from: session.title) {
            return extracted
        }
        return session.currentDirectory
    }

    /// Formatted relative path (e.g. `../AI_CODE/XHub`, `Desktop`, or `~`)
    public var relativeDisplayPath: String {
        return Self.abbreviatePath(currentWorkingPath)
    }

    /// Shell process name, e.g. `-zsh`
    public var processName: String {
        guard let session = activeSession else { return "-zsh" }
        let trimmed = session.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty || trimmed == "zsh" || trimmed == "-zsh" || trimmed.contains("@") || trimmed.contains("/") || trimmed.contains(":") {
            return "-zsh"
        }
        return trimmed
    }

    /// Combined tab label: `../AI_CODE/XHub (-zsh)`
    public var tabText: String {
        if let custom = customTitle, !custom.isEmpty {
            return custom
        }
        return "\(relativeDisplayPath) (\(processName))"
    }

    /// Full title for the title bar: `user@hostname:~/Documents/AI_CODE/XHub`
    public var fullDisplayTitle: String {
        if let custom = customTitle, !custom.isEmpty {
            return custom
        }
        if let session = activeSession {
            if session.title.contains("@") && session.title.contains(":") {
                return session.title
            }
            let user = NSUserName()
            let host = ProcessInfo.processInfo.hostName.components(separatedBy: ".").first ?? "mac"
            let home = FileManager.default.homeDirectoryForCurrentUser.path
            var path = currentWorkingPath
            if path == home {
                path = "~"
            } else if path.hasPrefix(home + "/") {
                path = "~/" + path.dropFirst(home.count + 1)
            }
            return "\(user)@\(host):\(path)"
        }
        return "xTerm"
    }

    /// Abbreviates a full directory path into a relative-style path (last two segments prefixed with `../`)
    public static func abbreviatePath(_ fullPath: String) -> String {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        if fullPath == home {
            return "~"
        }
        var relative = fullPath
        if fullPath.hasPrefix(home + "/") {
            relative = String(fullPath.dropFirst(home.count + 1))
        }
        let parts = relative.split(separator: "/").map(String.init)
        if parts.isEmpty {
            return "~"
        } else if parts.count == 1 {
            return parts[0]
        } else {
            let lastTwo = parts.suffix(2)
            return "../" + lastTwo.joined(separator: "/")
        }
    }

    public var activeSession: PaneSession? {
        rootPane.findSession(byId: activePaneId) ?? rootPane.allSessions.first
    }

    public var allSessions: [PaneSession] {
        rootPane.allSessions
    }

    public init(id: UUID = UUID(), initialDirectory: String? = nil) {
        self.id = id
        let homeDir = initialDirectory ?? FileManager.default.homeDirectoryForCurrentUser.path
        let initialSession = PaneSession(currentDirectory: homeDir)
        self.rootPane = .leaf(initialSession)
        self.activePaneId = initialSession.id
    }

    /// Splits the currently active pane in the specified direction and focuses the new pane.
    @discardableResult
    public func splitActivePane(direction: SplitDirection) -> PaneSession {
        return splitPane(id: activePaneId, direction: direction)
    }

    /// Splits a specific pane by ID in the specified direction and focuses the new pane.
    @discardableResult
    public func splitPane(id targetId: UUID, direction: SplitDirection) -> PaneSession {
        let targetSession = rootPane.findSession(byId: targetId) ?? activeSession
        let currentDir = targetSession?.currentDirectory ?? FileManager.default.homeDirectoryForCurrentUser.path
        let newSession = PaneSession(currentDirectory: currentDir)
        rootPane = rootPane.splitPane(targetId: targetId, direction: direction, newSession: newSession)
        activePaneId = newSession.id
        return newSession
    }

    /// Closes the pane with the specified ID. Returns `false` if the entire tab has no remaining panes.
    public func closePane(id: UUID) -> Bool {
        if let sessionToClose = rootPane.findSession(byId: id) {
            sessionToClose.terminate()
        }
        if let updated = rootPane.closePane(targetId: id) {
            rootPane = updated
            if activePaneId == id {
                activePaneId = rootPane.allSessions.first?.id ?? UUID()
            }
            return true
        } else {
            // No panes left in this tab
            return false
        }
    }

    /// Terminates all pane sessions in this tab and releases their processes and buffers.
    public func terminateAllPanes() {
        for session in allSessions {
            session.terminate()
        }
    }

    /// Navigates keyboard focus to a neighboring pane.
    public func navigatePane(direction: NavigationDirection) {
        if let neighborId = rootPane.findNeighbor(of: activePaneId, in: direction) {
            activePaneId = neighborId
        }
    }
}

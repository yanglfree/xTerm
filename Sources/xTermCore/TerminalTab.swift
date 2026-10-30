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
        let currentDir = activeSession?.currentDirectory ?? FileManager.default.homeDirectoryForCurrentUser.path
        let newSession = PaneSession(currentDirectory: currentDir)
        rootPane = rootPane.splitPane(targetId: activePaneId, direction: direction, newSession: newSession)
        activePaneId = newSession.id
        return newSession
    }

    /// Closes the pane with the specified ID. Returns `false` if the entire tab has no remaining panes.
    public func closePane(id: UUID) -> Bool {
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

    /// Navigates keyboard focus to a neighboring pane.
    public func navigatePane(direction: NavigationDirection) {
        if let neighborId = rootPane.findNeighbor(of: activePaneId, in: direction) {
            activePaneId = neighborId
        }
    }
}

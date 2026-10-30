import Foundation
import SwiftUI

/// Defines the broadcast target scope for simultaneous keystroke delivery.
public enum BroadcastScope: String, CaseIterable, Identifiable, Sendable {
    case none = "Off"
    case currentTab = "Current Tab Panes"
    case allTabs = "All Open Panes"

    public var id: String { rawValue }
}

/// Dispatches keystrokes and shell commands to multiple terminal sessions concurrently.
@Observable
@MainActor
public final class BroadcastDispatcher {
    public var scope: BroadcastScope = .none

    public var isBroadcasting: Bool {
        scope != .none
    }

    public init() {}

    /// Toggles broadcast mode on or off.
    public func toggle() {
        switch scope {
        case .none:
            scope = .currentTab
        case .currentTab:
            scope = .none
        case .allTabs:
            scope = .none
        }
    }

    /// Dispatches input text to appropriate sessions based on the current broadcast scope.
    /// - Parameters:
    ///   - text: The raw text or escape command to send.
    ///   - senderId: The ID of the session originating the event.
    ///   - activeTab: The currently active tab.
    ///   - allTabs: All tabs in the window.
    public func dispatch(
        text: String,
        from senderId: UUID,
        activeTab: TerminalTab,
        allTabs: [TerminalTab]
    ) {
        switch scope {
        case .none:
            // Input only goes to sender
            break

        case .currentTab:
            for session in activeTab.allSessions where session.id != senderId {
                session.sendInput(text)
            }

        case .allTabs:
            for tab in allTabs {
                for session in tab.allSessions where session.id != senderId {
                    session.sendInput(text)
                }
            }
        }
    }
}

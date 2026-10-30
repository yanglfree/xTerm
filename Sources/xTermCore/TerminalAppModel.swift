import Foundation
import SwiftUI

/// Top-level application state model coordinating tabs, panes, preferences, and commands.
@Observable
@MainActor
public final class TerminalAppModel {
    public var tabs: [TerminalTab] = []
    public var activeTabId: UUID
    public let preferences: TerminalPreferences
    public let broadcastDispatcher: BroadcastDispatcher
    public let snippetManager: SnippetManager

    public var isSearching: Bool = false
    public var searchQuery: String = ""
    public var isSnippetSheetPresented: Bool = false
    public var isPreferencesPresented: Bool = false

    public var activeTab: TerminalTab? {
        tabs.first(where: { $0.id == activeTabId }) ?? tabs.first
    }

    public var activeSession: PaneSession? {
        activeTab?.activeSession
    }

    public init(
        preferences: TerminalPreferences = TerminalPreferences(),
        broadcastDispatcher: BroadcastDispatcher = BroadcastDispatcher(),
        snippetManager: SnippetManager = SnippetManager()
    ) {
        self.preferences = preferences
        self.broadcastDispatcher = broadcastDispatcher
        self.snippetManager = snippetManager

        let initialTab = TerminalTab()
        self.tabs = [initialTab]
        self.activeTabId = initialTab.id
    }

    // MARK: - Tab Management

    @discardableResult
    public func createNewTab(initialDirectory: String? = nil) -> TerminalTab {
        let dir = initialDirectory ?? activeSession?.currentDirectory
        let tab = TerminalTab(initialDirectory: dir)
        tabs.append(tab)
        activeTabId = tab.id
        return tab
    }

    public func closeTab(id: UUID) {
        guard let index = tabs.firstIndex(where: { $0.id == id }) else { return }
        tabs.remove(at: index)
        if tabs.isEmpty {
            let fallback = createNewTab()
            activeTabId = fallback.id
        } else {
            let nextIndex = min(index, tabs.count - 1)
            activeTabId = tabs[nextIndex].id
        }
    }

    public func selectTab(at index: Int) {
        guard index >= 0 && index < tabs.count else { return }
        activeTabId = tabs[index].id
    }

    public func selectNextTab() {
        guard !tabs.isEmpty, let currentIndex = tabs.firstIndex(where: { $0.id == activeTabId }) else { return }
        let nextIndex = (currentIndex + 1) % tabs.count
        activeTabId = tabs[nextIndex].id
    }

    public func selectPreviousTab() {
        guard !tabs.isEmpty, let currentIndex = tabs.firstIndex(where: { $0.id == activeTabId }) else { return }
        let prevIndex = (currentIndex - 1 + tabs.count) % tabs.count
        activeTabId = tabs[prevIndex].id
    }

    // MARK: - Split Pane Management

    @discardableResult
    public func splitActivePane(direction: SplitDirection) -> PaneSession? {
        guard let tab = activeTab else { return nil }
        return tab.splitActivePane(direction: direction)
    }

    public func closeActivePane() {
        guard let tab = activeTab else { return }
        let currentPaneId = tab.activePaneId
        let remaining = tab.closePane(id: currentPaneId)
        if !remaining {
            closeTab(id: tab.id)
        }
    }

    public func navigatePane(direction: NavigationDirection) {
        activeTab?.navigatePane(direction: direction)
    }

    // MARK: - Command & Snippet Execution

    public func executeSnippet(_ snippet: Snippet) {
        guard let session = activeSession else { return }
        var commandText = snippet.command
        if snippet.executeImmediately && !commandText.hasSuffix("\n") {
            commandText += "\n"
        }
        session.sendInput(commandText)
        
        // Also broadcast if broadcast mode is active
        if broadcastDispatcher.isBroadcasting, let currentTab = activeTab {
            broadcastDispatcher.dispatch(
                text: commandText,
                from: session.id,
                activeTab: currentTab,
                allTabs: tabs
            )
        }
    }

    public func clearActiveScreen() {
        activeSession?.clearBuffer()
    }

    public func handleInput(text: String, from senderId: UUID) {
        if broadcastDispatcher.isBroadcasting, let currentTab = activeTab {
            broadcastDispatcher.dispatch(
                text: text,
                from: senderId,
                activeTab: currentTab,
                allTabs: tabs
            )
        }
    }
}

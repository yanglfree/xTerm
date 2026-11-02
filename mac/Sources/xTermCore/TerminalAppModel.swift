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

    private var memoryPressureSource: (any DispatchSourceMemoryPressure)?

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

        setupMemoryPressureMonitoring()
    }

    private func setupMemoryPressureMonitoring() {
        let source = DispatchSource.makeMemoryPressureSource(eventMask: [.warning, .critical], queue: .main)
        source.setEventHandler { [weak self] in
            guard let self = self else { return }
            self.purgeInactiveBuffers()
        }
        source.resume()
        self.memoryPressureSource = source
    }

    /// Discards scrollback history in inactive background tabs to reclaim memory under system pressure.
    public func purgeInactiveBuffers() {
        for tab in tabs where tab.id != activeTabId {
            for session in tab.allSessions {
                session.clearScrollback()
            }
        }
    }

    // MARK: - Tab Management

    @discardableResult
    public func createNewTab(initialDirectory: String? = nil) -> TerminalTab {
        let dir = initialDirectory ?? FileManager.default.homeDirectoryForCurrentUser.path
        let tab = TerminalTab(initialDirectory: dir)
        tabs.append(tab)
        activeTabId = tab.id
        return tab
    }

    public func closeTab(id: UUID) {
        guard let index = tabs.firstIndex(where: { $0.id == id }) else { return }
        let tab = tabs.remove(at: index)
        tab.terminateAllPanes()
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

    @discardableResult
    public func duplicateTab(id: UUID) -> TerminalTab? {
        guard let index = tabs.firstIndex(where: { $0.id == id }) else { return nil }
        let sourceTab = tabs[index]
        let newTab = TerminalTab(initialDirectory: sourceTab.currentWorkingPath)
        tabs.insert(newTab, at: index + 1)
        activeTabId = newTab.id
        return newTab
    }

    public func closeOtherTabs(keepingId: UUID) {
        guard let keptTab = tabs.first(where: { $0.id == keepingId }) else { return }
        for tab in tabs where tab.id != keepingId {
            tab.terminateAllPanes()
        }
        tabs = [keptTab]
        activeTabId = keptTab.id
    }

    public func closeTabsToTheRight(ofId: UUID) {
        guard let index = tabs.firstIndex(where: { $0.id == ofId }), index + 1 < tabs.count else { return }
        let removedTabs = Array(tabs[(index + 1)..<tabs.count])
        for tab in removedTabs {
            tab.terminateAllPanes()
        }
        tabs.removeSubrange((index + 1)..<tabs.count)
        if !tabs.contains(where: { $0.id == activeTabId }) {
            activeTabId = ofId
        }
    }

    // MARK: - Split Pane Management

    @discardableResult
    public func splitActivePane(direction: SplitDirection) -> PaneSession? {
        guard let tab = activeTab else { return nil }
        return tab.splitActivePane(direction: direction)
    }

    public func closeActivePane() {
        guard let tab = activeTab else { return }
        closePane(sessionId: tab.activePaneId, inTabId: tab.id)
    }

    public func closePane(sessionId: UUID, inTabId: UUID) {
        guard let tab = tabs.first(where: { $0.id == inTabId }) else { return }
        let remaining = tab.closePane(id: sessionId)
        if !remaining {
            closeTab(id: tab.id)
        }
    }

    @discardableResult
    public func movePaneToNewTab(sessionId: UUID, fromTabId: UUID) -> TerminalTab? {
        guard let sourceTab = tabs.first(where: { $0.id == fromTabId }),
              sourceTab.allSessions.count > 1,
              let session = sourceTab.rootPane.findSession(byId: sessionId) else {
            return nil
        }
        let dir = session.currentDirectory
        _ = sourceTab.closePane(id: sessionId)
        return createNewTab(initialDirectory: dir)
    }

    public func openSearch(withQuery query: String? = nil) {
        isSearching = true
        if let query {
            let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty {
                searchQuery = trimmed
                activeSession?.search(query: trimmed, forward: true)
            }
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

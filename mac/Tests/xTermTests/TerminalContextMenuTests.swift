import XCTest
@testable import xTermCore

@MainActor
final class TerminalContextMenuTests: XCTestCase {
    func testDefaultMenuItemsWithoutSelectionOrTarget() {
        let state = TerminalContextMenuState(
            selectedText: "",
            clipboardHasText: true,
            resolvedTarget: nil,
            currentWorkingDirectory: "/Users/test",
            hasMultiplePanes: false,
            hasMultipleTabs: false,
            isBroadcasting: false,
            isSessionRunning: true
        )

        let items = TerminalContextMenuBuilder.buildItems(for: state)
        let actionItems = items.filter { !$0.isSeparator }

        // Copy should be disabled when nothing is selected
        let copyItem = actionItems.first { $0.action == .copy }
        XCTAssertNotNil(copyItem)
        XCTAssertFalse(copyItem?.isEnabled ?? true)

        // Paste should be enabled when clipboard has text
        let pasteItem = actionItems.first { $0.action == .paste }
        XCTAssertNotNil(pasteItem)
        XCTAssertTrue(pasteItem?.isEnabled ?? false)

        // Selection-only items should not appear
        XCTAssertNil(actionItems.first { $0.action == .pasteSelection })
        XCTAssertNil(actionItems.first { $0.action == .clearSelection })

        // Core split & tab actions should be present
        XCTAssertNotNil(actionItems.first { $0.action == .splitVertically })
        XCTAssertNotNil(actionItems.first { $0.action == .splitHorizontally })
        XCTAssertNotNil(actionItems.first { $0.action == .newTabHere })
        XCTAssertNil(actionItems.first { $0.action == .movePaneToNewTab })

        // Buffer & session actions should be present
        XCTAssertNotNil(actionItems.first { $0.action == .clearBuffer })
        XCTAssertNotNil(actionItems.first { $0.action == .clearScrollback })
        XCTAssertNotNil(actionItems.first { $0.action == .resetTerminal })
        XCTAssertNotNil(actionItems.first { $0.action == .restartSession })
        XCTAssertNotNil(actionItems.first { $0.action == .closePane })
        XCTAssertNil(actionItems.first { $0.action == .closeTab })
    }

    func testMenuItemsWithSelection() {
        let state = TerminalContextMenuState(
            selectedText: "git status --short",
            clipboardHasText: false,
            resolvedTarget: nil,
            currentWorkingDirectory: "/Users/test",
            hasMultiplePanes: true,
            hasMultipleTabs: true,
            isBroadcasting: true,
            isSessionRunning: true
        )

        let items = TerminalContextMenuBuilder.buildItems(for: state)
        let actionItems = items.filter { !$0.isSeparator }

        // Copy, Paste Selection, Clear Selection enabled
        let copyItem = actionItems.first { $0.action == .copy }
        XCTAssertTrue(copyItem?.isEnabled ?? false)
        XCTAssertNotNil(actionItems.first { $0.action == .pasteSelection })
        XCTAssertNotNil(actionItems.first { $0.action == .clearSelection })

        // Search in Terminal & Web lookup items present
        XCTAssertNotNil(actionItems.first { $0.action == .searchInTerminal("git status --short") })
        XCTAssertNotNil(actionItems.first { $0.action == .searchWeb("git status --short") })

        // Multi-pane & multi-tab actions present
        XCTAssertNotNil(actionItems.first { $0.action == .movePaneToNewTab })
        XCTAssertNotNil(actionItems.first { $0.action == .closeTab })

        // Broadcast item reflects active checkmark
        let broadcastItem = actionItems.first { $0.action == .toggleBroadcastInput }
        XCTAssertTrue(broadcastItem?.isChecked ?? false)
    }

    func testMenuItemsWithWebURLTarget() {
        let webTarget = TerminalPathOpener.ResolvedTarget(
            url: URL(string: "https://example.com/docs")!,
            isWebURL: true,
            isDirectory: false
        )
        let state = TerminalContextMenuState(resolvedTarget: webTarget)
        let actionItems = TerminalContextMenuBuilder.buildItems(for: state).filter { !$0.isSeparator }

        XCTAssertEqual(actionItems.first?.action, .openResolvedTarget(webTarget))
        XCTAssertEqual(actionItems.first?.title, "Open URL")
        XCTAssertTrue(actionItems.contains { $0.action == .copyTargetValue("https://example.com/docs") })
    }

    func testMenuItemsWithLocalFileTarget() {
        let fileURL = URL(fileURLWithPath: "/tmp/project/README.md")
        let fileTarget = TerminalPathOpener.ResolvedTarget(
            url: fileURL,
            isWebURL: false,
            isDirectory: false
        )
        let state = TerminalContextMenuState(resolvedTarget: fileTarget)
        let actionItems = TerminalContextMenuBuilder.buildItems(for: state).filter { !$0.isSeparator }

        XCTAssertEqual(actionItems.first?.action, .openResolvedTarget(fileTarget))
        XCTAssertEqual(actionItems.first?.title, "Open File")
        XCTAssertTrue(actionItems.contains { $0.action == .revealInFinder(fileURL) })
        XCTAssertTrue(actionItems.contains { $0.action == .copyTargetValue("/tmp/project/README.md") })
        XCTAssertTrue(actionItems.contains { $0.action == .changeDirectoryToTarget("/tmp/project") })
    }

    func testPathOpenerHelpers() {
        XCTAssertEqual(TerminalPathOpener.shellEscapedPath("/Users/liang/project"), "/Users/liang/project")
        XCTAssertEqual(TerminalPathOpener.shellEscapedPath("/Users/liang/My Project"), "'/Users/liang/My Project'")
        XCTAssertEqual(TerminalPathOpener.shellEscapedPath("/tmp/a'b"), "'/tmp/a'\\''b'")

        let searchURL = TerminalPathOpener.searchWebURL(for: "swift 6 concurrency")
        XCTAssertNotNil(searchURL)
        XCTAssertTrue(searchURL?.absoluteString.contains("https://www.google.com/search?q=") ?? false)
    }

    func testTabAndPaneContextOperationsOnModel() {
        let model = TerminalAppModel()
        let tab1 = model.tabs[0]
        tab1.activeSession?.updateDirectory("/tmp")

        // Duplicate tab
        let duplicated = model.duplicateTab(id: tab1.id)
        XCTAssertNotNil(duplicated)
        XCTAssertEqual(model.tabs.count, 2)
        XCTAssertEqual(duplicated?.currentWorkingPath, "/tmp")

        // Split pane and move pane to new tab
        let newPane = tab1.splitActivePane(direction: .vertical)
        XCTAssertEqual(tab1.allSessions.count, 2)

        let movedTab = model.movePaneToNewTab(sessionId: newPane.id, fromTabId: tab1.id)
        XCTAssertNotNil(movedTab)
        XCTAssertEqual(tab1.allSessions.count, 1)
        XCTAssertEqual(model.tabs.count, 3)

        // Close tabs to the right of tab1
        model.closeTabsToTheRight(ofId: tab1.id)
        XCTAssertEqual(model.tabs.count, 1)
        XCTAssertEqual(model.activeTabId, tab1.id)

        // Create two more tabs and test closeOtherTabs
        let t2 = model.createNewTab()
        _ = model.createNewTab()
        XCTAssertEqual(model.tabs.count, 3)
        model.closeOtherTabs(keepingId: t2.id)
        XCTAssertEqual(model.tabs.count, 1)
        XCTAssertEqual(model.activeTabId, t2.id)

        // Open search with query
        model.openSearch(withQuery: "  error:  ")
        XCTAssertTrue(model.isSearching)
        XCTAssertEqual(model.searchQuery, "error:")
    }

    func testPaneSessionSinks() {
        let session = PaneSession()
        var clearedScrollback = false
        var resetCalled = false
        var restartCalled = false

        session.clearScrollbackSink = { clearedScrollback = true }
        session.resetSink = { resetCalled = true }
        session.restartSink = { restartCalled = true }

        session.clearScrollback()
        session.resetTerminal()
        session.restartSession()

        XCTAssertTrue(clearedScrollback)
        XCTAssertTrue(resetCalled)
        XCTAssertTrue(restartCalled)
    }
}

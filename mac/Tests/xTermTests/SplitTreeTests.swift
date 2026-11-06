import XCTest
@testable import xTermCore

@MainActor
final class SplitTreeTests: XCTestCase {
    func testInitialLeafNode() {
        let session = PaneSession(title: "test")
        let root: PaneNode = .leaf(session)
        
        XCTAssertEqual(root.allSessions.count, 1)
        XCTAssertEqual(root.allSessions.first?.id, session.id)
        XCTAssertTrue(root.containsSession(id: session.id))
        XCTAssertNotNil(root.findSession(byId: session.id))
    }

    func testSplitVertical() {
        let session1 = PaneSession(title: "term1")
        let session2 = PaneSession(title: "term2")
        let root: PaneNode = .leaf(session1)
        
        let splitTree = root.splitPane(targetId: session1.id, direction: .vertical, newSession: session2)
        
        XCTAssertEqual(splitTree.allSessions.count, 2)
        XCTAssertTrue(splitTree.containsSession(id: session1.id))
        XCTAssertTrue(splitTree.containsSession(id: session2.id))
        
        if case .split(_, let dir, let ratio, _, _) = splitTree {
            XCTAssertEqual(dir, .vertical)
            XCTAssertEqual(ratio, 0.5)
        } else {
            XCTFail("Root should be split node")
        }
    }

    func testSplitHorizontalAndClose() {
        let s1 = PaneSession(title: "s1")
        let s2 = PaneSession(title: "s2")
        let s3 = PaneSession(title: "s3")
        
        var tree: PaneNode = .leaf(s1)
        tree = tree.splitPane(targetId: s1.id, direction: .vertical, newSession: s2)
        tree = tree.splitPane(targetId: s2.id, direction: .horizontal, newSession: s3)
        
        XCTAssertEqual(tree.allSessions.count, 3)
        
        // Close s3, tree should prune and retain s1 and s2
        let pruned = tree.closePane(targetId: s3.id)
        XCTAssertNotNil(pruned)
        XCTAssertEqual(pruned?.allSessions.count, 2)
        XCTAssertFalse(pruned?.containsSession(id: s3.id) ?? true)
        XCTAssertTrue(pruned?.containsSession(id: s1.id) ?? false)
        XCTAssertTrue(pruned?.containsSession(id: s2.id) ?? false)
    }

    func testCloseRootLeafReturnsNil() {
        let s1 = PaneSession(title: "s1")
        let tree: PaneNode = .leaf(s1)
        let pruned = tree.closePane(targetId: s1.id)
        XCTAssertNil(pruned)
    }

    func testNavigationBetweenPanes() {
        let s1 = PaneSession(title: "s1")
        let s2 = PaneSession(title: "s2")
        let tree = PaneNode.leaf(s1).splitPane(targetId: s1.id, direction: .vertical, newSession: s2)
        
        let rightNeighbor = tree.findNeighbor(of: s1.id, in: .right)
        XCTAssertEqual(rightNeighbor, s2.id)
        
        let leftNeighbor = tree.findNeighbor(of: s2.id, in: .left)
        XCTAssertEqual(leftNeighbor, s1.id)
    }
}

@MainActor
final class BroadcastAndThemeTests: XCTestCase {
    func testBroadcastDispatcher() {
        let dispatcher = BroadcastDispatcher()
        XCTAssertEqual(dispatcher.scope, .none)
        XCTAssertFalse(dispatcher.isBroadcasting)
        
        dispatcher.toggle()
        XCTAssertEqual(dispatcher.scope, .currentTab)
        XCTAssertTrue(dispatcher.isBroadcasting)
        
        dispatcher.toggle()
        XCTAssertEqual(dispatcher.scope, .none)
        XCTAssertFalse(dispatcher.isBroadcasting)
    }

    func testTerminalThemes() {
        let themes = ThemePresets.all
        XCTAssertGreaterThanOrEqual(themes.count, 6)
        
        let dracula = ThemePresets.theme(withId: "dracula")
        XCTAssertEqual(dracula.name, "Dracula")
        XCTAssertEqual(dracula.ansiColorsHex.count, 16)
        
        let palette = dracula.swiftTermPalette()
        XCTAssertEqual(palette.count, 16)
    }

    func testTabSessionManagement() {
        let tab = TerminalTab()
        XCTAssertEqual(tab.allSessions.count, 1)
        
        let s2 = tab.splitActivePane(direction: .vertical)
        XCTAssertEqual(tab.allSessions.count, 2)
        XCTAssertEqual(tab.activePaneId, s2.id)
        
        let remaining = tab.closePane(id: s2.id)
        XCTAssertTrue(remaining)
        XCTAssertEqual(tab.allSessions.count, 1)
    }
}

@MainActor
final class TerminalAppModelTests: XCTestCase {
    func testMultiTabCreationAndSwitching() {
        let model = TerminalAppModel()
        XCTAssertEqual(model.tabs.count, 1)
        let tab1 = model.tabs[0]
        XCTAssertEqual(model.activeTabId, tab1.id)
        XCTAssertEqual(model.activeTab?.id, tab1.id)

        let tab2 = model.createNewTab()
        XCTAssertEqual(model.tabs.count, 2)
        XCTAssertEqual(model.activeTabId, tab2.id)
        XCTAssertEqual(model.activeTab?.id, tab2.id)

        // Switching back to tab1
        model.selectTab(at: 0)
        XCTAssertEqual(model.activeTabId, tab1.id)
        XCTAssertEqual(model.activeTab?.id, tab1.id)

        // Select next tab
        model.selectNextTab()
        XCTAssertEqual(model.activeTabId, tab2.id)

        // Select previous tab
        model.selectPreviousTab()
        XCTAssertEqual(model.activeTabId, tab1.id)
    }

    func testConsecutiveTabCreationsFromTabBarBlankSpaceAction() {
        let model = TerminalAppModel()
        XCTAssertEqual(model.tabs.count, 1)
        let initialId = model.activeTabId

        // Simulating double clicks on the blank space to the right of the last tab
        let secondTab = model.createNewTab()
        XCTAssertEqual(model.tabs.count, 2)
        XCTAssertEqual(model.activeTabId, secondTab.id)
        XCTAssertNotEqual(model.activeTabId, initialId)

        let thirdTab = model.createNewTab()
        XCTAssertEqual(model.tabs.count, 3)
        XCTAssertEqual(model.activeTabId, thirdTab.id)
        XCTAssertEqual(model.tabs.last?.id, thirdTab.id)
    }

    func testClosingActiveTabSelectsNeighbor() {
        let model = TerminalAppModel()
        _ = model.tabs[0]
        let tab2 = model.createNewTab()
        let tab3 = model.createNewTab()
        XCTAssertEqual(model.activeTabId, tab3.id)

        model.closeTab(id: tab3.id)
        XCTAssertEqual(model.tabs.count, 2)
        XCTAssertEqual(model.activeTabId, tab2.id)
    }

    func testAbbreviatePath() {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        XCTAssertEqual(TerminalTab.abbreviatePath(home), "~")
        XCTAssertEqual(TerminalTab.abbreviatePath(home + "/Desktop"), "Desktop")
        XCTAssertEqual(TerminalTab.abbreviatePath(home + "/Documents/AI_CODE/XHub"), "../AI_CODE/XHub")
        XCTAssertEqual(TerminalTab.abbreviatePath(home + "/Documents/AI_CODE/XAcounts"), "../AI_CODE/XAcounts")
    }

    func testTabTextAndFullDisplayTitle() {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let tab = TerminalTab(initialDirectory: home + "/Documents/AI_CODE/XHub")
        XCTAssertEqual(tab.relativeDisplayPath, "../AI_CODE/XHub")
        XCTAssertEqual(tab.processName, "-zsh")
        XCTAssertEqual(tab.tabText, "../AI_CODE/XHub (-zsh)")
        XCTAssertTrue(tab.fullDisplayTitle.contains("@"))
        XCTAssertTrue(tab.fullDisplayTitle.contains("~/Documents/AI_CODE/XHub"))
    }

    func testProcessDirectoryLookup() {
        let pid = ProcessInfo.processInfo.processIdentifier
        let cwd = ProcessDirectoryLookup.currentDirectory(for: pid)
        XCTAssertNotNil(cwd)
        XCTAssertTrue(FileManager.default.fileExists(atPath: cwd ?? ""))

        let extracted = ProcessDirectoryLookup.extractPath(from: "user@host: /tmp")
        XCTAssertEqual(extracted, "/tmp")

        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let extractedHome = ProcessDirectoryLookup.extractPath(from: "haceng1005@liangdeMacBook-Pro: ~")
        XCTAssertEqual(extractedHome, home)
    }

    func testDynamicPathUpdateFromSessionTitle() {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let tab = TerminalTab(initialDirectory: home)
        XCTAssertEqual(tab.tabText, "~ (-zsh)")

        // When shell changes title after cd
        tab.activeSession?.title = "haceng1005@liangdeMacBook-Pro: ~/Documents/AI_CODE/XHub"
        XCTAssertEqual(tab.relativeDisplayPath, "../AI_CODE/XHub")
        XCTAssertEqual(tab.tabText, "../AI_CODE/XHub (-zsh)")
    }

    func testCreateNewTabDefaultsToHomeDirectory() {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let model = TerminalAppModel()
        model.activeSession?.currentDirectory = "/tmp"

        let newTab = model.createNewTab()
        XCTAssertEqual(newTab.activeSession?.currentDirectory, home)

        let explicitTab = model.createNewTab(initialDirectory: "/var/tmp")
        XCTAssertEqual(explicitTab.activeSession?.currentDirectory, "/var/tmp")
    }
}

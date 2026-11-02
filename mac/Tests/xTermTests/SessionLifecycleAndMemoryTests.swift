import XCTest
@testable import xTermCore

@MainActor
final class SessionLifecycleAndMemoryTests: XCTestCase {
    func testSessionTerminationAndSinksCleanup() {
        let session = PaneSession()
        var terminateSinkCalled = false

        session.terminateSink = {
            terminateSinkCalled = true
        }
        session.inputSink = { _ in }
        session.clearSink = {}
        session.clearScrollbackSink = {}
        session.resetSink = {}
        session.restartSink = {}
        session.searchSink = { _, _ in }

        XCTAssertFalse(session.isTerminated)
        XCTAssertTrue(session.isRunning)

        session.terminate()

        XCTAssertTrue(terminateSinkCalled)
        XCTAssertTrue(session.isTerminated)
        XCTAssertFalse(session.isRunning)

        // All sinks should be completely nilled out
        XCTAssertNil(session.terminateSink)
        XCTAssertNil(session.inputSink)
        XCTAssertNil(session.clearSink)
        XCTAssertNil(session.clearScrollbackSink)
        XCTAssertNil(session.resetSink)
        XCTAssertNil(session.restartSink)
        XCTAssertNil(session.searchSink)

        // Repeat terminate should be idempotent
        terminateSinkCalled = false
        session.terminate()
        XCTAssertFalse(terminateSinkCalled)
    }

    func testClosingTabTerminatesAllPanes() {
        let model = TerminalAppModel()
        let tab1 = model.tabs[0]
        let session1a = tab1.activeSession!
        let session1b = tab1.splitActivePane(direction: .vertical)

        var terminatedSessionIds: Set<UUID> = []
        session1a.terminateSink = { terminatedSessionIds.insert(session1a.id) }
        session1b.terminateSink = { terminatedSessionIds.insert(session1b.id) }

        let tab2 = model.createNewTab()
        let session2 = tab2.activeSession!
        session2.terminateSink = { terminatedSessionIds.insert(session2.id) }

        XCTAssertEqual(model.tabs.count, 2)

        // Close tab1
        model.closeTab(id: tab1.id)

        XCTAssertTrue(terminatedSessionIds.contains(session1a.id))
        XCTAssertTrue(terminatedSessionIds.contains(session1b.id))
        XCTAssertFalse(terminatedSessionIds.contains(session2.id))
        XCTAssertTrue(session1a.isTerminated)
        XCTAssertTrue(session1b.isTerminated)
        XCTAssertFalse(session2.isTerminated)
    }

    func testClosePaneTerminatesSession() {
        let model = TerminalAppModel()
        let tab = model.tabs[0]
        let sessionA = tab.activeSession!
        let sessionB = tab.splitActivePane(direction: .horizontal)

        var terminatedSessionIds: Set<UUID> = []
        sessionA.terminateSink = { terminatedSessionIds.insert(sessionA.id) }
        sessionB.terminateSink = { terminatedSessionIds.insert(sessionB.id) }

        model.closePane(sessionId: sessionB.id, inTabId: tab.id)

        XCTAssertTrue(terminatedSessionIds.contains(sessionB.id))
        XCTAssertTrue(sessionB.isTerminated)
        XCTAssertFalse(sessionA.isTerminated)
    }

    func testCloseOtherTabsAndTabsToRightTerminate() {
        let model = TerminalAppModel()
        let tab1 = model.tabs[0]
        let tab2 = model.createNewTab()
        let tab3 = model.createNewTab()

        var terminatedTabs: Set<UUID> = []
        tab1.activeSession?.terminateSink = { terminatedTabs.insert(tab1.id) }
        tab2.activeSession?.terminateSink = { terminatedTabs.insert(tab2.id) }
        tab3.activeSession?.terminateSink = { terminatedTabs.insert(tab3.id) }

        model.closeTabsToTheRight(ofId: tab2.id)
        XCTAssertTrue(terminatedTabs.contains(tab3.id))
        XCTAssertFalse(terminatedTabs.contains(tab1.id))
        XCTAssertFalse(terminatedTabs.contains(tab2.id))

        model.closeOtherTabs(keepingId: tab2.id)
        XCTAssertTrue(terminatedTabs.contains(tab1.id))
        XCTAssertFalse(tab2.activeSession?.isTerminated ?? true)
    }

    func testPurgeInactiveBuffers() {
        let model = TerminalAppModel()
        let tab1 = model.tabs[0]
        let tab2 = model.createNewTab()
        model.activeTabId = tab2.id

        var tab1Cleared = false
        var tab2Cleared = false

        tab1.activeSession?.clearScrollbackSink = { tab1Cleared = true }
        tab2.activeSession?.clearScrollbackSink = { tab2Cleared = true }

        model.purgeInactiveBuffers()

        // Inactive tab1 scrollback should be cleared; active tab2 should be preserved
        XCTAssertTrue(tab1Cleared)
        XCTAssertFalse(tab2Cleared)
    }
}

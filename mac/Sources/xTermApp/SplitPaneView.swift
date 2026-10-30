import SwiftUI
import xTermCore

/// Recursively renders a split pane tree node.
struct SplitPaneView: View {
    @Bindable var model: TerminalAppModel
    let tab: TerminalTab
    let node: PaneNode

    var body: some View {
        switch node {
        case .leaf(let session):
            TerminalSessionContainerView(
                model: model,
                tab: tab,
                session: session
            )

        case .split(let id, let direction, let ratio, let first, let second):
            ResizableSplitView(
                direction: direction,
                ratio: ratio,
                onRatioChanged: { newRatio in
                    tab.rootPane = tab.rootPane.updateRatio(splitId: id, newRatio: newRatio)
                },
                firstContent: {
                    SplitPaneView(model: model, tab: tab, node: first)
                },
                secondContent: {
                    SplitPaneView(model: model, tab: tab, node: second)
                }
            )
        }
    }
}

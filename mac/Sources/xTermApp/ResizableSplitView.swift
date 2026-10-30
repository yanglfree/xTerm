import SwiftUI
import AppKit
import xTermCore

/// An interactive split container that divides space either vertically or horizontally with a draggable divider.
struct ResizableSplitView<First: View, Second: View>: View {
    let direction: SplitDirection
    let ratio: Double
    let onRatioChanged: (Double) -> Void
    @ViewBuilder let firstContent: First
    @ViewBuilder let secondContent: Second

    @State private var isHoveringDivider: Bool = false

    var body: some View {
        GeometryReader { geometry in
            switch direction {
            case .vertical:
                let totalWidth = geometry.size.width
                let dividerWidth: CGFloat = 4.0
                let availableWidth = max(totalWidth - dividerWidth, 100)
                let firstWidth = max(50, min(availableWidth - 50, availableWidth * CGFloat(ratio)))
                let secondWidth = max(50, availableWidth - firstWidth)

                HStack(spacing: 0) {
                    firstContent
                        .frame(width: firstWidth)

                    // Vertical Divider Handle
                    Rectangle()
                        .fill(isHoveringDivider ? Color.accentColor.opacity(0.8) : Color.gray.opacity(0.25))
                        .frame(width: dividerWidth)
                        .contentShape(Rectangle())
                        .onHover { hovering in
                            isHoveringDivider = hovering
                            if hovering {
                                NSCursor.resizeLeftRight.push()
                            } else {
                                NSCursor.pop()
                            }
                        }
                        .gesture(
                            DragGesture(minimumDistance: 1)
                                .onChanged { value in
                                    let newRatio = Double((firstWidth + value.translation.width) / availableWidth)
                                    onRatioChanged(newRatio)
                                }
                        )

                    secondContent
                        .frame(width: secondWidth)
                }
                .frame(width: totalWidth, height: geometry.size.height)

            case .horizontal:
                let totalHeight = geometry.size.height
                let dividerHeight: CGFloat = 4.0
                let availableHeight = max(totalHeight - dividerHeight, 80)
                let firstHeight = max(40, min(availableHeight - 40, availableHeight * CGFloat(ratio)))
                let secondHeight = max(40, availableHeight - firstHeight)

                VStack(spacing: 0) {
                    firstContent
                        .frame(height: firstHeight)

                    // Horizontal Divider Handle
                    Rectangle()
                        .fill(isHoveringDivider ? Color.accentColor.opacity(0.8) : Color.gray.opacity(0.25))
                        .frame(height: dividerHeight)
                        .contentShape(Rectangle())
                        .onHover { hovering in
                            isHoveringDivider = hovering
                            if hovering {
                                NSCursor.resizeUpDown.push()
                            } else {
                                NSCursor.pop()
                            }
                        }
                        .gesture(
                            DragGesture(minimumDistance: 1)
                                .onChanged { value in
                                    let newRatio = Double((firstHeight + value.translation.height) / availableHeight)
                                    onRatioChanged(newRatio)
                                }
                        )

                    secondContent
                        .frame(height: secondHeight)
                }
                .frame(width: geometry.size.width, height: totalHeight)
            }
        }
    }
}

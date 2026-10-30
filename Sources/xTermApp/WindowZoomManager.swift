import SwiftUI
import AppKit

/// Manages expanding a window to fill the current display's visible area (Zoom) without entering macOS Spaces fullscreen.
@MainActor
public final class WindowZoomManager {
    public static let shared = WindowZoomManager()

    /// Tracks previous window frames before zooming so they can be restored upon the next double click.
    private var previousFrames: [NSWindow: NSRect] = [:]

    private init() {}

    /// Toggles the window frame between its regular size and the full visible screen frame (excluding Dock and Menu Bar).
    public func toggleZoomToFill(window: NSWindow) {
        guard let screen = window.screen ?? NSScreen.main else { return }
        let visibleFrame = screen.visibleFrame
        let currentFrame = window.frame

        let isAlreadyFilled = abs(currentFrame.width - visibleFrame.width) < 10 &&
                              abs(currentFrame.height - visibleFrame.height) < 10 &&
                              abs(currentFrame.origin.x - visibleFrame.origin.x) < 10 &&
                              abs(currentFrame.origin.y - visibleFrame.origin.y) < 10

        if isAlreadyFilled {
            // Restore window to previous frame
            if let saved = previousFrames[window] {
                let targetX = max(visibleFrame.minX, min(saved.origin.x, visibleFrame.maxX - 200))
                let targetY = max(visibleFrame.minY, min(saved.origin.y, visibleFrame.maxY - 200))
                let safeWidth = max(saved.width, 500)
                let safeHeight = max(saved.height, 350)
                let restoredFrame = NSRect(x: targetX, y: targetY, width: safeWidth, height: safeHeight)
                window.setFrame(restoredFrame, display: true, animate: true)
                previousFrames.removeValue(forKey: window)
            } else {
                // If no saved frame exists, restore to a clean centered default size
                let defaultWidth: CGFloat = min(960, visibleFrame.width * 0.75)
                let defaultHeight: CGFloat = min(620, visibleFrame.height * 0.75)
                let defaultX = visibleFrame.midX - (defaultWidth / 2)
                let defaultY = visibleFrame.midY - (defaultHeight / 2)
                let defaultFrame = NSRect(x: defaultX, y: defaultY, width: defaultWidth, height: defaultHeight)
                window.setFrame(defaultFrame, display: true, animate: true)
            }
        } else {
            // Save current position and size, then zoom to fill visible screen
            previousFrames[window] = currentFrame
            window.setFrame(visibleFrame, display: true, animate: true)
        }
    }
}

/// Native AppKit view capturing double-clicks to zoom and single-click drag events to move the window.
final class TitleBarInteractionNSView: NSView {
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func mouseDown(with event: NSEvent) {
        guard let window = self.window else {
            super.mouseDown(with: event)
            return
        }

        if event.clickCount == 2 {
            // Double click: Zoom to fill screen without entering Spaces full screen
            WindowZoomManager.shared.toggleZoomToFill(window: window)
            return
        }

        // Single click: initiate native window dragging
        window.performDrag(with: event)
    }
}

/// SwiftUI wrapper for TitleBarInteractionNSView.
struct TitleBarInteractionView: NSViewRepresentable {
    func makeNSView(context: Context) -> TitleBarInteractionNSView {
        let view = TitleBarInteractionNSView(frame: .zero)
        return view
    }

    func updateNSView(_ nsView: TitleBarInteractionNSView, context: Context) {}
}

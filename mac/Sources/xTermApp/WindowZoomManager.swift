import Foundation
import SwiftUI
import AppKit

/// Manages window zooming behavior (maximizing to fill visible screen without entering Spaces full screen).
@MainActor
public final class WindowZoomManager {
    public static let shared = WindowZoomManager()
    
    /// Tracks the timestamp of the last zoom toggle to avoid rapid double-action glitches.
    private var lastZoomTime: TimeInterval = 0
    private var eventMonitor: Any?
    private var isMonitoring = false
    
    /// Remembers the window frame prior to zooming, providing a reliable fallback to restore previous dimensions.
    private var savedUserFrames: [ObjectIdentifier: NSRect] = [:]

    private init() {
        startMonitoringTitleBarDoubleClicks()
    }

    /// Determines whether the window is currently zoomed to fill the screen.
    public func isWindowZoomed(_ window: NSWindow) -> Bool {
        if window.isZoomed { return true }
        guard let screen = window.screen ?? NSScreen.main else { return false }
        let visible = screen.visibleFrame
        let frame = window.frame
        return abs(frame.width - visible.width) <= 6 &&
               abs(frame.height - visible.height) <= 6 &&
               abs(frame.origin.x - visible.origin.x) <= 6 &&
               abs(frame.origin.y - visible.origin.y) <= 6
    }

    /// Starts monitoring native window title bar double-clicks application-wide.
    public func startMonitoringTitleBarDoubleClicks() {
        guard !isMonitoring else { return }
        isMonitoring = true
        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown]) { [weak self] event in
            guard let self = self, event.clickCount == 2, let window = event.window else {
                return event
            }
            let location = event.locationInWindow
            let windowHeight = window.frame.height
            let windowWidth = window.frame.width

            // Title bar region: top 64pt of the window (TitleBarHeaderView 28pt + TabBarView 36pt).
            // Window traffic lights reside at x <= 74.
            // Right-side action buttons reside around the trailing 160pt.
            let isTopBarY = location.y >= windowHeight - 64
            let isSafeX = location.x > 74 && location.x < (windowWidth - 160)

            if isTopBarY && isSafeX {
                // If user clicks on an interactive control in TabBar (e.g. Tab item or button), don't hijack
                if location.y < windowHeight - 28 {
                    if let contentView = window.contentView,
                       let hitView = contentView.hitTest(location),
                       !(hitView is TitleBarInteractionNSView) {
                        return event
                    }
                }

                self.toggleZoomToFill(window: window)
                return nil // Event handled, prevent duplicate default actions
            }

            return event
        }
    }

    /// Toggles the window frame between its regular size and the full visible screen frame (excluding Dock and Menu Bar).
    public func toggleZoomToFill(window: NSWindow) {
        let now = Date().timeIntervalSince1970
        // Strict 600ms debounce protects against mouseUp duplicates, gesture delay, and rapid clicks.
        guard now - lastZoomTime > 0.6 else { return }
        lastZoomTime = now

        let windowId = ObjectIdentifier(window)
        let currentlyZoomed = isWindowZoomed(window)

        if currentlyZoomed {
            // Restore window to previous frame
            window.zoom(nil)

            if let saved = savedUserFrames[windowId] {
                // Defensive safeguard: verify that window actually exited zoomed state after animation
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self, weak window] in
                    guard let self = self, let window = window else { return }
                    if self.isWindowZoomed(window) {
                        window.setFrame(saved, display: true, animate: true)
                    }
                }
                savedUserFrames.removeValue(forKey: windowId)
            }
        } else {
            // Save current position and size before expanding
            savedUserFrames[windowId] = window.frame
            window.zoom(nil)
        }
    }
}

/// Native AppKit view capturing double-clicks to zoom and mouse-drag events to move the window.
final class TitleBarInteractionNSView: NSView {
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func mouseDown(with event: NSEvent) {
        if event.clickCount == 2 {
            if let window = self.window {
                WindowZoomManager.shared.toggleZoomToFill(window: window)
            }
            return
        }
        // Single-click drag: initiate native window moving
        window?.performDrag(with: event)
    }

    override func mouseDragged(with event: NSEvent) {
        window?.performDrag(with: event)
    }
}

/// SwiftUI Representable embedding TitleBarInteractionNSView in the UI hierarchy.
struct TitleBarInteractionView: NSViewRepresentable {
    func makeNSView(context: Context) -> TitleBarInteractionNSView {
        let view = TitleBarInteractionNSView(frame: .zero)
        return view
    }

    func updateNSView(_ nsView: TitleBarInteractionNSView, context: Context) {}
}

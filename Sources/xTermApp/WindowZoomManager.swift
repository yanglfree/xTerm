import Foundation
import SwiftUI
import AppKit

/// Manages window zooming behavior (maximizing to fill visible screen without entering Spaces full screen).
@MainActor
public final class WindowZoomManager {
    public static let shared = WindowZoomManager()
    private var lastZoomTime: TimeInterval = 0
    private var eventMonitor: Any?
    private var isMonitoring = false

    private init() {
        startMonitoringTitleBarDoubleClicks()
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

            // The native title bar is located at the top of the window (top 42pt).
            // Window traffic lights reside at x <= 72. Any double click in the title bar area
            // to the right of traffic lights triggers zoom-to-fill.
            let isTitleBarY = location.y >= windowHeight - 42 || location.y >= window.contentLayoutRect.maxY
            if isTitleBarY && location.x > 72 {
                self.toggleZoomToFill(window: window)
                return nil // Event handled, prevent duplicate default actions
            }

            return event
        }
    }

    /// Toggles the window frame between its regular size and the full visible screen frame (excluding Dock and Menu Bar).
    public func toggleZoomToFill(window: NSWindow) {
        let now = Date().timeIntervalSince1970
        guard now - lastZoomTime > 0.25 else { return }
        lastZoomTime = now
        window.zoom(nil)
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
                return
            }
        }
        super.mouseDown(with: event)
    }

    override func mouseDragged(with event: NSEvent) {
        window?.performDrag(with: event)
    }

    override func mouseUp(with event: NSEvent) {
        if event.clickCount == 2 {
            if let window = self.window {
                WindowZoomManager.shared.toggleZoomToFill(window: window)
                return
            }
        }
        super.mouseUp(with: event)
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

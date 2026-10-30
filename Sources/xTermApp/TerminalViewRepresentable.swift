import Foundation
import SwiftUI
import AppKit
import SwiftTerm
import xTermCore

/// Custom subclass of LocalProcessTerminalView supporting file drag-and-drop and custom styling.
final class XTermProcessTerminalView: LocalProcessTerminalView {
    var onFileDropped: ((String) -> Void)?

    override init(frame: NSRect) {
        super.init(frame: frame)
        registerForDraggedTypes([.fileURL, .string])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        let pasteboard = sender.draggingPasteboard
        if pasteboard.canReadItem(withDataConformingToTypes: [NSPasteboard.PasteboardType.fileURL.rawValue, NSPasteboard.PasteboardType.string.rawValue]) {
            return .copy
        }
        return []
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        let pasteboard = sender.draggingPasteboard
        if let urls = pasteboard.readObjects(forClasses: [NSURL.self], options: nil) as? [URL], !urls.isEmpty {
            let escapedPaths = urls.map { url -> String in
                var path = url.path
                if path.contains(" ") {
                    path = "'\(path)'"
                }
                return path
            }.joined(separator: " ")
            onFileDropped?(escapedPaths)
            return true
        } else if let strings = pasteboard.readObjects(forClasses: [NSString.self], options: nil) as? [String], !strings.isEmpty {
            onFileDropped?(strings.joined(separator: " "))
            return true
        }
        return false
    }
}

/// SwiftUI wrapper for macOS LocalProcessTerminalView.
struct TerminalViewRepresentable: NSViewRepresentable {
    let session: PaneSession
    let theme: TerminalTheme
    let preferences: TerminalPreferences
    let onInputSent: (String) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeNSView(context: Context) -> XTermProcessTerminalView {
        let view = XTermProcessTerminalView(frame: .zero)
        let coordinator = context.coordinator
        view.processDelegate = coordinator
        coordinator.terminalView = view

        // Apply appearance
        applyStyle(to: view)

        // Handle drag and drop
        view.onFileDropped = { [weak coordinator] droppedText in
            coordinator?.sendInputToProcess(droppedText)
        }

        // Connect session input sink
        session.inputSink = { [weak coordinator] input in
            coordinator?.sendInputToProcess(input)
        }

        // Connect session clear sink
        session.clearSink = { [weak view] in
            view?.send(data: ArraySlice(Array("\u{001B}[2J\u{001B}[H".utf8)))
        }

        // Connect search sink
        session.searchSink = { [weak view] query, forward in
            guard let view = view else { return }
            let options = SearchOptions()
            if forward {
                view.findNext(query, options: options, scrollToResult: true)
            } else {
                view.findPrevious(query, options: options, scrollToResult: true)
            }
        }

        // Start shell process
        let shell = preferences.defaultShell.isEmpty ? "/bin/zsh" : preferences.defaultShell
        view.startProcess(
            executable: shell,
            args: ["--login"],
            environment: nil,
            currentDirectory: session.currentDirectory
        )

        return view
    }

    func updateNSView(_ nsView: XTermProcessTerminalView, context: Context) {
        context.coordinator.parent = self
        applyStyle(to: nsView)
    }

    private func applyStyle(to view: XTermProcessTerminalView) {
        // Colors
        view.installColors(theme.swiftTermPalette())
        view.nativeBackgroundColor = TerminalTheme.hexToNSColor(theme.backgroundHex, alpha: preferences.backgroundOpacity)
        view.nativeForegroundColor = TerminalTheme.hexToNSColor(theme.foregroundHex)
        view.caretColor = TerminalTheme.hexToNSColor(theme.cursorHex)

        // Font
        let baseFont: NSFont
        if let customFont = NSFont(name: preferences.fontFamily, size: CGFloat(preferences.fontSize)) {
            baseFont = customFont
        } else {
            baseFont = NSFont.monospacedSystemFont(ofSize: CGFloat(preferences.fontSize), weight: .regular)
        }
        view.font = baseFont

        // Cursor style
        let terminal = view.getTerminal()
        switch preferences.cursorStyle {
        case "underline":
            terminal.setCursorStyle(preferences.cursorBlink ? .blinkUnderline : .steadyUnderline)
        case "verticalBar":
            terminal.setCursorStyle(preferences.cursorBlink ? .blinkBar : .steadyBar)
        default:
            terminal.setCursorStyle(preferences.cursorBlink ? .blinkBlock : .steadyBlock)
        }
    }

    final class Coordinator: NSObject, LocalProcessTerminalViewDelegate, @unchecked Sendable {
        var parent: TerminalViewRepresentable
        weak var terminalView: XTermProcessTerminalView?

        init(_ parent: TerminalViewRepresentable) {
            self.parent = parent
        }

        @MainActor
        func sendInputToProcess(_ text: String) {
            guard let view = terminalView else { return }
            let bytes = ArraySlice(Array(text.utf8))
            view.send(data: bytes)
            parent.onInputSent(text)
        }

        // MARK: - LocalProcessTerminalViewDelegate

        nonisolated func sizeChanged(source: LocalProcessTerminalView, newCols: Int, newRows: Int) {}

        nonisolated func setTerminalTitle(source: LocalProcessTerminalView, title: String) {
            Task { @MainActor in
                self.parent.session.title = title
            }
        }

        nonisolated func hostCurrentDirectoryUpdate(source: TerminalView, directory: String?) {
            if let dir = directory {
                Task { @MainActor in
                    self.parent.session.updateDirectory(dir)
                }
            }
        }

        nonisolated func processTerminated(source: TerminalView, exitCode: Int32?) {
            Task { @MainActor in
                self.parent.session.isRunning = false
                self.parent.session.exitCode = exitCode
            }
        }
    }
}

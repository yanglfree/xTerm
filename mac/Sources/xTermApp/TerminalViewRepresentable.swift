import Foundation
import SwiftUI
import AppKit
import SwiftTerm
import xTermCore

/// Reference wrapper used to attach `TerminalContextMenuAction` to `NSMenuItem.representedObject`.
private final class ContextMenuActionBox: NSObject {
    let action: TerminalContextMenuAction

    init(action: TerminalContextMenuAction) {
        self.action = action
    }
}

/// Custom subclass of LocalProcessTerminalView supporting file drag-and-drop, custom styling,
/// iTerm-style right-click context menu, and Command-hover link highlighting with pointing hand cursor and click-to-open.
@MainActor
final class XTermProcessTerminalView: LocalProcessTerminalView {
    var onFileDropped: ((String) -> Void)?
    var contextMenuProvider: ((NSEvent) -> NSMenu?)?
    var currentWorkingDir: String?

    private var customTrackingArea: NSTrackingArea?
    private var localEventMonitor: Any?
    private var isHoveringLink = false
    private weak var lastProcessedMouseMoveEvent: NSEvent?

    init(frame: NSRect, options: TerminalOptions) {
        super.init(frame: frame, font: nil, options: options)
        registerForDraggedTypes([.fileURL, .string])
        linkHighlightMode = .hoverWithModifier
        linkReporting = .implicit
    }

    override init(frame: NSRect) {
        var defaultOptions = TerminalOptions.default
        defaultOptions.scrollback = 10000
        defaultOptions.kittyImageCacheLimitBytes = 32 * 1024 * 1024
        super.init(frame: frame, font: nil, options: defaultOptions)
        registerForDraggedTypes([.fileURL, .string])
        linkHighlightMode = .hoverWithModifier
        linkReporting = .implicit
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// Releases tracking areas and unregisters the local event monitor to prevent global leaks.
    func cleanup() {
        if let monitor = localEventMonitor {
            NSEvent.removeMonitor(monitor)
            localEventMonitor = nil
        }
        if let existing = customTrackingArea {
            removeTrackingArea(existing)
            customTrackingArea = nil
        }
        onFileDropped = nil
        contextMenuProvider = nil
    }

    override func menu(for event: NSEvent) -> NSMenu? {
        if let customMenu = contextMenuProvider?(event) {
            return customMenu
        }
        return super.menu(for: event)
    }

    override func paste(_ sender: Any) {
        let pasteboard = NSPasteboard.general
        if pasteboard.string(forType: .string) == nil,
           let urls = pasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL],
           !urls.isEmpty {
            let escapedPaths = urls.map { TerminalPathOpener.shellEscapedPath($0.path) }.joined(separator: " ")
            insertText(escapedPaths, replacementRange: NSRange(location: 0, length: 0))
            return
        }
        super.paste(sender)
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard let window = window else {
            if let monitor = localEventMonitor {
                NSEvent.removeMonitor(monitor)
                localEventMonitor = nil
            }
            return
        }

        window.acceptsMouseMovedEvents = true

        if localEventMonitor == nil {
            localEventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved, .flagsChanged]) { [weak self] event in
                guard let self = self, self.window != nil, !self.isHidden else { return event }
                let locationInWindow = event.locationInWindow
                let pointInView = self.convert(locationInWindow, from: nil)

                if self.bounds.contains(pointInView) {
                    if event.type == .mouseMoved {
                        self.handleMouseMovedEvent(event, atPointInWindow: locationInWindow)
                    } else if event.type == .flagsChanged {
                        self.handleFlagsChangedEvent(event, atPointInWindow: locationInWindow)
                    }
                } else if self.isHoveringLink {
                    self.clearLinkHover()
                }
                return event
            }
        }
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let existing = customTrackingArea {
            removeTrackingArea(existing)
        }
        let area = NSTrackingArea(
            rect: bounds,
            options: [.mouseMoved, .mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        customTrackingArea = area
    }

    override func mouseUp(with event: NSEvent) {
        if event.modifierFlags.contains(.command) {
            let pointInView = convert(event.locationInWindow, from: nil)
            if let target = resolvedTarget(atPointInWindow: event.locationInWindow, pointInView: pointInView) {
                TerminalPathOpener.open(target: target)
                return
            }
        }
        super.mouseUp(with: event)
    }

    override func requestOpenLink(source: TerminalView, link: String, params: [String : String]) {
        if let resolved = TerminalPathOpener.resolve(link: link, workingDirectory: currentWorkingDir) {
            TerminalPathOpener.open(target: resolved)
        } else {
            super.requestOpenLink(source: source, link: link, params: params)
        }
    }

    private func handleMouseMovedEvent(_ event: NSEvent, atPointInWindow pointInWindow: NSPoint) {
        if lastProcessedMouseMoveEvent !== event {
            lastProcessedMouseMoveEvent = event
            self.mouseMoved(with: event)
        }
        updateLinkHoverAndCursor(modifierFlags: event.modifierFlags, pointInWindow: pointInWindow)
    }

    private func handleFlagsChangedEvent(_ event: NSEvent, atPointInWindow pointInWindow: NSPoint) {
        self.flagsChanged(with: event)
        let pointInView = convert(pointInWindow, from: nil)
        if bounds.contains(pointInView) {
            updateLinkHoverAndCursor(modifierFlags: event.modifierFlags, pointInWindow: pointInWindow)
        } else {
            clearLinkHover()
        }
    }

    private func updateLinkHoverAndCursor(modifierFlags: NSEvent.ModifierFlags, pointInWindow: NSPoint) {
        guard modifierFlags.contains(.command) else {
            clearLinkHover()
            return
        }

        let pointInView = convert(pointInWindow, from: nil)
        guard bounds.contains(pointInView) else {
            clearLinkHover()
            return
        }

        let target = resolvedTarget(atPointInWindow: pointInWindow, pointInView: pointInView)
        if target != nil {
            isHoveringLink = true
            NSCursor.pointingHand.set()
        } else {
            clearLinkHover()
        }
    }

    private func clearLinkHover() {
        if isHoveringLink {
            isHoveringLink = false
            NSCursor.iBeam.set()
        }
    }

    func resolvedTarget(atPointInWindow pointInWindow: NSPoint, pointInView: NSPoint) -> TerminalPathOpener.ResolvedTarget? {
        guard bounds.contains(pointInView) else { return nil }
        let charIndex = characterIndex(for: pointInWindow)
        guard terminal != nil, terminal.cols > 0 else { return nil }
        let screenRow = charIndex / terminal.cols
        let screenCol = charIndex % terminal.cols

        // 1. Query SwiftTerm's implicit & explicit link detection
        let screenPos = Position(col: screenCol, row: screenRow)
        if let candidate = terminal.link(at: .screen(screenPos), mode: .explicitAndImplicit),
           let resolved = TerminalPathOpener.resolve(link: candidate, workingDirectory: currentWorkingDir) {
            return resolved
        }

        // 2. Fallback: inspect display buffer line to match file or directory tokens relative to working directory
        if let line = terminal.getScrollInvariantLine(row: screenRow) {
            let lineStr = line.translateToString(trimRight: true)
            if let token = TerminalPathOpener.extractToken(from: lineStr, atColumn: screenCol),
               let resolved = TerminalPathOpener.resolve(link: token, workingDirectory: currentWorkingDir) {
                return resolved
            }
        }

        return nil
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

/// SwiftUI wrapper for macOS LocalProcessTerminalView with differential updates to prevent redundant layout cycles.
struct TerminalViewRepresentable: NSViewRepresentable {
    let model: TerminalAppModel
    let tab: TerminalTab
    let session: PaneSession
    let isTabActive: Bool
    let isPaneActive: Bool
    let theme: TerminalTheme
    let preferences: TerminalPreferences
    let onInputSent: (String) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeNSView(context: Context) -> XTermProcessTerminalView {
        var options = TerminalOptions.default
        options.scrollback = max(500, preferences.scrollbackLines)
        // Cap Kitty image cache to 32MB instead of SwiftTerm's default 320MB to prevent memory bloat
        options.kittyImageCacheLimitBytes = 32 * 1024 * 1024

        let view = XTermProcessTerminalView(frame: .zero, options: options)
        view.currentWorkingDir = session.currentDirectory
        let coordinator = context.coordinator
        view.processDelegate = coordinator
        coordinator.terminalView = view

        // Apply appearance initially
        coordinator.applyAppearance(on: view, theme: theme, preferences: preferences, force: true)

        view.isHidden = !isTabActive

        // Provide iTerm-style right-click context menu
        view.contextMenuProvider = { [weak coordinator, weak view] event in
            guard let coordinator = coordinator, let view = view else { return nil }
            return coordinator.buildContextMenu(for: event, in: view)
        }

        // Handle drag and drop
        view.onFileDropped = { [weak coordinator] droppedText in
            coordinator?.sendInputToProcess(droppedText)
        }

        // Connect session input sink
        session.inputSink = { [weak coordinator] input in
            coordinator?.sendInputToProcess(input)
        }

        // Connect session clear sink (clears scrollback and redraws active screen)
        session.clearSink = { [weak coordinator, weak view] in
            guard let view = view else { return }
            view.clearScrollback()
            if coordinator?.parent.session.isRunning == true {
                view.send(data: ArraySlice([0x0C]))
            } else {
                view.feed(text: "\u{001B}[2J\u{001B}[3J\u{001B}[H")
            }
        }

        // Connect session clear scrollback sink
        session.clearScrollbackSink = { [weak view] in
            view?.clearScrollback()
        }

        // Connect session reset sink
        session.resetSink = { [weak coordinator, weak view] in
            guard let view = view else { return }
            view.getTerminal().resetToInitialState()
            view.clearScrollback()
            view.needsDisplay = true
            if coordinator?.parent.session.isRunning == true {
                view.send(data: ArraySlice([0x0C]))
            }
        }

        // Connect session restart sink
        session.restartSink = { [weak coordinator, weak view] in
            guard let coordinator = coordinator, let view = view else { return }
            coordinator.startOrRestartShellProcess(on: view, isRestart: true)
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

        // Connect session terminate sink: terminates child process and releases memory immediately
        session.terminateSink = { [weak coordinator, weak view] in
            guard let view = view else { return }
            if view.process?.running == true {
                view.terminate()
            }
            view.clearScrollback()
            view.cleanup()
            coordinator?.terminalView = nil
        }

        // Start initial shell process
        coordinator.startOrRestartShellProcess(on: view, isRestart: false)

        if isTabActive && isPaneActive {
            DispatchQueue.main.async {
                if let window = view.window, window.firstResponder != view {
                    window.makeFirstResponder(view)
                }
            }
        }

        return view
    }

    static func dismantleNSView(_ nsView: XTermProcessTerminalView, coordinator: Coordinator) {
        coordinator.cleanup(view: nsView)
    }

    func updateNSView(_ nsView: XTermProcessTerminalView, context: Context) {
        context.coordinator.parent = self
        context.coordinator.applyAppearance(on: nsView, theme: theme, preferences: preferences, force: false)

        nsView.currentWorkingDir = session.currentDirectory
        let wasHidden = nsView.isHidden
        let shouldHide = !isTabActive
        if wasHidden != shouldHide {
            nsView.isHidden = shouldHide
            if !shouldHide {
                nsView.needsDisplay = true
            }
        }

        if isTabActive && isPaneActive {
            context.coordinator.refreshWorkingDirectory(from: nsView)
            DispatchQueue.main.async {
                if let window = nsView.window, window.firstResponder != nsView {
                    window.makeFirstResponder(nsView)
                }
            }
        }
    }

    @MainActor
    final class Coordinator: NSObject, LocalProcessTerminalViewDelegate, @unchecked Sendable {
        var parent: TerminalViewRepresentable
        weak var terminalView: XTermProcessTerminalView?

        // Cached properties to prevent redundant font and layout resets
        private var appliedThemeId: String?
        private var appliedFontFamily: String?
        private var appliedFontSize: Double?
        private var appliedOpacity: Double?
        private var appliedCursorStyle: String?
        private var appliedCursorBlink: Bool?
        private var appliedScrollbackLines: Int?

        init(_ parent: TerminalViewRepresentable) {
            self.parent = parent
        }

        /// Builds a font with an explicit cascade list including installed Powerline/Nerd Fonts for missing glyphs (e.g. \uE0A0 branch icon).
        static func buildCascadedFont(family: String, size: CGFloat) -> NSFont {
            let baseFont: NSFont
            if let customFont = NSFont(name: family, size: size) {
                baseFont = customFont
            } else {
                baseFont = NSFont.monospacedSystemFont(ofSize: size, weight: .regular)
            }

            let candidateFallbacks = [
                "Meslo LG M for Powerline",
                "Meslo LG S for Powerline",
                "MesloLGS NF",
                "MesloLGS-NF-Regular",
                "Source Code Pro for Powerline",
                "Fira Mono for Powerline",
                "DejaVu Sans Mono for Powerline",
                "Hack Nerd Font",
                "JetBrainsMono Nerd Font",
                "FiraCode Nerd Font",
                "Hack"
            ]

            let available = Set(NSFontManager.shared.availableFontFamilies)
            let fallbackDescriptors = candidateFallbacks
                .filter { available.contains($0) && $0 != family }
                .map { NSFontDescriptor(fontAttributes: [.name: $0]) }

            guard !fallbackDescriptors.isEmpty else { return baseFont }

            let cascadedDescriptor = baseFont.fontDescriptor.addingAttributes([
                .cascadeList: fallbackDescriptors
            ])

            return NSFont(descriptor: cascadedDescriptor, size: size) ?? baseFont
        }

        func applyAppearance(on view: XTermProcessTerminalView, theme: TerminalTheme, preferences: TerminalPreferences, force: Bool) {
            // 1. Color palette
            if force || appliedThemeId != theme.id {
                view.installColors(theme.swiftTermPalette())
                view.nativeForegroundColor = TerminalTheme.hexToNSColor(theme.foregroundHex)
                view.caretColor = TerminalTheme.hexToNSColor(theme.cursorHex)
                appliedThemeId = theme.id
            }

            // 2. Background opacity
            if force || appliedOpacity != preferences.backgroundOpacity {
                view.nativeBackgroundColor = TerminalTheme.hexToNSColor(theme.backgroundHex, alpha: preferences.backgroundOpacity)
                appliedOpacity = preferences.backgroundOpacity
            }

            // 3. Font (ONLY set font when family or size actually changed, to avoid resetFont() & SIGWINCH cascade)
            if force || appliedFontFamily != preferences.fontFamily || appliedFontSize != preferences.fontSize {
                view.font = Coordinator.buildCascadedFont(family: preferences.fontFamily, size: CGFloat(preferences.fontSize))
                appliedFontFamily = preferences.fontFamily
                appliedFontSize = preferences.fontSize
            }

            // 4. Cursor style
            if force || appliedCursorStyle != preferences.cursorStyle || appliedCursorBlink != preferences.cursorBlink {
                let terminal = view.getTerminal()
                switch preferences.cursorStyle {
                case "underline":
                    terminal.setCursorStyle(preferences.cursorBlink ? .blinkUnderline : .steadyUnderline)
                case "verticalBar":
                    terminal.setCursorStyle(preferences.cursorBlink ? .blinkBar : .steadyBar)
                default:
                    terminal.setCursorStyle(preferences.cursorBlink ? .blinkBlock : .steadyBlock)
                }
                appliedCursorStyle = preferences.cursorStyle
                appliedCursorBlink = preferences.cursorBlink
            }

            // 5. Scrollback limit update (applies to SwiftTerm normal buffer)
            if force || appliedScrollbackLines != preferences.scrollbackLines {
                view.changeScrollback(max(500, preferences.scrollbackLines))
                appliedScrollbackLines = preferences.scrollbackLines
            }
        }

        func cleanup(view: XTermProcessTerminalView) {
            if parent.session.isRunning {
                view.terminate()
                parent.session.isRunning = false
            }
            view.clearScrollback()
            view.cleanup()
            terminalView = nil
        }

        func startOrRestartShellProcess(on view: XTermProcessTerminalView, isRestart: Bool) {
            if isRestart {
                view.terminate()
                view.getTerminal().resetToInitialState()
                view.clearScrollback()
                view.needsDisplay = true
            }

            var env = ProcessInfo.processInfo.environment
            env["TERM"] = "xterm-256color"
            env["COLORTERM"] = "truecolor"
            env["TERM_PROGRAM"] = "xTerm"
            env["TERM_PROGRAM_VERSION"] = "1.0.0"
            if env["LANG"] == nil {
                env["LANG"] = "en_US.UTF-8"
            }
            let envArray = env.map { "\($0.key)=\($0.value)" }

            let shell = parent.preferences.defaultShell.isEmpty ? "/bin/zsh" : parent.preferences.defaultShell
            parent.session.isRunning = true
            parent.session.exitCode = nil
            view.startProcess(
                executable: shell,
                args: ["--login"],
                environment: envArray,
                currentDirectory: parent.session.currentDirectory
            )
        }

        func buildContextMenu(for event: NSEvent, in view: XTermProcessTerminalView) -> NSMenu {
            // Focus the pane that was right-clicked
            if parent.model.activeTabId != parent.tab.id {
                parent.model.activeTabId = parent.tab.id
            }
            if parent.tab.activePaneId != parent.session.id {
                parent.tab.activePaneId = parent.session.id
            }
            if let window = view.window, window.firstResponder != view {
                window.makeFirstResponder(view)
            }

            refreshWorkingDirectory(from: view)

            let pointInWindow = event.locationInWindow
            let pointInView = view.convert(pointInWindow, from: nil)
            let selectedText = (view.selection?.active == true) ? view.selection.getSelectedText() : ""

            var resolved = view.resolvedTarget(atPointInWindow: pointInWindow, pointInView: pointInView)
            if resolved == nil, !selectedText.isEmpty {
                resolved = TerminalPathOpener.resolve(
                    link: selectedText,
                    workingDirectory: parent.session.currentDirectory
                )
            }

            let pasteboard = NSPasteboard.general
            let hasClipboard = pasteboard.canReadItem(withDataConformingToTypes: [
                NSPasteboard.PasteboardType.string.rawValue,
                NSPasteboard.PasteboardType.fileURL.rawValue
            ])

            let state = TerminalContextMenuState(
                selectedText: selectedText,
                clipboardHasText: hasClipboard,
                resolvedTarget: resolved,
                currentWorkingDirectory: parent.session.currentDirectory,
                hasMultiplePanes: parent.tab.allSessions.count > 1,
                hasMultipleTabs: parent.model.tabs.count > 1,
                isBroadcasting: parent.model.broadcastDispatcher.isBroadcasting,
                isSessionRunning: parent.session.isRunning
            )

            let specs = TerminalContextMenuBuilder.buildItems(for: state)
            let menu = NSMenu(title: "Terminal")
            menu.autoenablesItems = false

            for spec in specs {
                if spec.isSeparator {
                    menu.addItem(.separator())
                    continue
                }
                guard let action = spec.action else { continue }
                let item = NSMenuItem(
                    title: spec.title,
                    action: #selector(handleContextMenuAction(_:)),
                    keyEquivalent: spec.keyEquivalent
                )
                item.target = self
                item.isEnabled = spec.isEnabled
                item.state = spec.isChecked ? .on : .off
                item.keyEquivalentModifierMask = Self.nsModifierFlags(from: spec.keyModifiers)
                item.representedObject = ContextMenuActionBox(action: action)
                if let symbol = spec.systemImage {
                    item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: spec.title)
                }
                menu.addItem(item)
            }

            return menu
        }

        private static func nsModifierFlags(from modifiers: TerminalContextMenuKeyModifiers) -> NSEvent.ModifierFlags {
            var flags: NSEvent.ModifierFlags = []
            if modifiers.contains(.command) { flags.insert(.command) }
            if modifiers.contains(.shift)   { flags.insert(.shift) }
            if modifiers.contains(.option)  { flags.insert(.option) }
            if modifiers.contains(.control) { flags.insert(.control) }
            return flags
        }

        @objc func handleContextMenuAction(_ sender: NSMenuItem) {
            guard let box = sender.representedObject as? ContextMenuActionBox else { return }
            executeContextMenuAction(box.action, sender: sender)
        }

        func executeContextMenuAction(_ action: TerminalContextMenuAction, sender: Any) {
            switch action {
            case .openResolvedTarget(let target):
                TerminalPathOpener.open(target: target)

            case .revealInFinder(let url):
                TerminalPathOpener.revealInFinder(url: url)

            case .copyTargetValue(let value):
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(value, forType: .string)

            case .changeDirectoryToTarget(let dirPath):
                let escaped = TerminalPathOpener.shellEscapedPath(dirPath)
                sendInputToProcess("cd \(escaped)\n")

            case .copy:
                terminalView?.copy(sender)

            case .paste:
                terminalView?.paste(sender)

            case .pasteSelection:
                if let view = terminalView, view.selection?.active == true {
                    let selected = view.selection.getSelectedText()
                    if !selected.isEmpty {
                        sendInputToProcess(selected)
                    }
                }

            case .selectAll:
                terminalView?.selectAll(sender)

            case .clearSelection:
                terminalView?.selection?.active = false
                terminalView?.needsDisplay = true

            case .searchInTerminal(let query):
                parent.model.openSearch(withQuery: query)

            case .searchWeb(let query):
                if let url = TerminalPathOpener.searchWebURL(for: query) {
                    NSWorkspace.shared.open(url)
                }

            case .splitVertically:
                parent.model.activeTabId = parent.tab.id
                _ = parent.tab.splitPane(id: parent.session.id, direction: .vertical)

            case .splitHorizontally:
                parent.model.activeTabId = parent.tab.id
                _ = parent.tab.splitPane(id: parent.session.id, direction: .horizontal)

            case .movePaneToNewTab:
                _ = parent.model.movePaneToNewTab(sessionId: parent.session.id, fromTabId: parent.tab.id)

            case .newTabHere:
                refreshWorkingDirectory()
                _ = parent.model.createNewTab(initialDirectory: parent.session.currentDirectory)

            case .openWorkingDirectoryInFinder:
                refreshWorkingDirectory()
                TerminalPathOpener.openDirectoryInFinder(path: parent.session.currentDirectory)

            case .copyWorkingDirectoryPath:
                refreshWorkingDirectory()
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(parent.session.currentDirectory, forType: .string)

            case .findInBuffer:
                let selected = (terminalView?.selection?.active == true) ? terminalView?.selection.getSelectedText() : nil
                parent.model.openSearch(withQuery: selected)

            case .openSnippetsLibrary:
                parent.model.isSnippetSheetPresented = true

            case .toggleBroadcastInput:
                parent.model.broadcastDispatcher.toggle()

            case .clearBuffer:
                parent.session.clearBuffer()

            case .clearScrollback:
                parent.session.clearScrollback()

            case .resetTerminal:
                parent.session.resetTerminal()

            case .restartSession:
                parent.session.restartSession()

            case .closePane:
                parent.model.closePane(sessionId: parent.session.id, inTabId: parent.tab.id)

            case .closeTab:
                parent.model.closeTab(id: parent.tab.id)
            }
        }

        func sendInputToProcess(_ text: String) {
            guard let view = terminalView else { return }
            let bytes = ArraySlice(Array(text.utf8))
            view.send(data: bytes)
            parent.onInputSent(text)

            // When user submits a command (Enter key), schedule CWD checks to catch directory changes
            if text.contains("\r") || text.contains("\n") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
                    self?.refreshWorkingDirectory()
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
                    self?.refreshWorkingDirectory()
                }
            }
        }

        func refreshWorkingDirectory(from source: LocalProcessTerminalView? = nil) {
            let view = source ?? terminalView
            let pid = view?.process?.shellPid ?? 0

            // 1. Primary: query macOS kernel for actual child process CWD
            if pid > 0, let kernelCwd = ProcessDirectoryLookup.currentDirectory(for: pid) {
                if FileManager.default.fileExists(atPath: kernelCwd) {
                    parent.session.updateDirectory(kernelCwd)
                    (view as? XTermProcessTerminalView)?.currentWorkingDir = kernelCwd
                    return
                }
            }

            // 2. Secondary: extract directory from session title (e.g. user@host:~/...)
            if let extracted = ProcessDirectoryLookup.extractPath(from: parent.session.title) {
                parent.session.updateDirectory(extracted)
                (view as? XTermProcessTerminalView)?.currentWorkingDir = extracted
            }
        }

        // MARK: - LocalProcessTerminalViewDelegate

        nonisolated func sizeChanged(source: LocalProcessTerminalView, newCols: Int, newRows: Int) {}

        nonisolated func setTerminalTitle(source: LocalProcessTerminalView, title: String) {
            Task { @MainActor in
                if self.parent.session.title != title {
                    self.parent.session.title = title
                }
                self.refreshWorkingDirectory(from: source)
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

import Foundation

/// Keyboard modifier flags for context menu shortcuts in a platform-independent representation.
public struct TerminalContextMenuKeyModifiers: OptionSet, Equatable, Sendable {
    public let rawValue: UInt

    public init(rawValue: UInt) {
        self.rawValue = rawValue
    }

    public static let command = TerminalContextMenuKeyModifiers(rawValue: 1 << 0)
    public static let shift   = TerminalContextMenuKeyModifiers(rawValue: 1 << 1)
    public static let option  = TerminalContextMenuKeyModifiers(rawValue: 1 << 2)
    public static let control = TerminalContextMenuKeyModifiers(rawValue: 1 << 3)
}

/// Actions that can be triggered from the terminal viewport right-click context menu.
public enum TerminalContextMenuAction: Equatable, Sendable {
    case openResolvedTarget(TerminalPathOpener.ResolvedTarget)
    case revealInFinder(URL)
    case copyTargetValue(String)
    case changeDirectoryToTarget(String)

    case copy
    case paste
    case pasteSelection
    case selectAll
    case clearSelection

    case searchInTerminal(String)
    case searchWeb(String)

    case splitVertically
    case splitHorizontally
    case movePaneToNewTab
    case newTabHere

    case openWorkingDirectoryInFinder
    case copyWorkingDirectoryPath

    case findInBuffer
    case openSnippetsLibrary
    case toggleBroadcastInput

    case clearBuffer
    case clearScrollback
    case resetTerminal
    case restartSession

    case closePane
    case closeTab
}

/// Specification of a single menu entry (action item or separator) in the terminal context menu.
public struct TerminalContextMenuItemSpec: Equatable, Sendable {
    public let isSeparator: Bool
    public let title: String
    public let systemImage: String?
    public let keyEquivalent: String
    public let keyModifiers: TerminalContextMenuKeyModifiers
    public let isEnabled: Bool
    public let isChecked: Bool
    public let action: TerminalContextMenuAction?

    public static var separator: TerminalContextMenuItemSpec {
        TerminalContextMenuItemSpec(
            isSeparator: true,
            title: "",
            systemImage: nil,
            keyEquivalent: "",
            keyModifiers: [],
            isEnabled: false,
            isChecked: false,
            action: nil
        )
    }

    public static func item(
        title: String,
        systemImage: String? = nil,
        keyEquivalent: String = "",
        keyModifiers: TerminalContextMenuKeyModifiers = [],
        isEnabled: Bool = true,
        isChecked: Bool = false,
        action: TerminalContextMenuAction
    ) -> TerminalContextMenuItemSpec {
        TerminalContextMenuItemSpec(
            isSeparator: false,
            title: title,
            systemImage: systemImage,
            keyEquivalent: keyEquivalent,
            keyModifiers: keyModifiers,
            isEnabled: isEnabled,
            isChecked: isChecked,
            action: action
        )
    }
}

/// Snapshot of terminal state at the moment the user invokes a right-click context menu.
public struct TerminalContextMenuState: Equatable, Sendable {
    public let selectedText: String
    public let clipboardHasText: Bool
    public let resolvedTarget: TerminalPathOpener.ResolvedTarget?
    public let currentWorkingDirectory: String
    public let hasMultiplePanes: Bool
    public let hasMultipleTabs: Bool
    public let isBroadcasting: Bool
    public let isSessionRunning: Bool

    public init(
        selectedText: String = "",
        clipboardHasText: Bool = false,
        resolvedTarget: TerminalPathOpener.ResolvedTarget? = nil,
        currentWorkingDirectory: String = FileManager.default.homeDirectoryForCurrentUser.path,
        hasMultiplePanes: Bool = false,
        hasMultipleTabs: Bool = false,
        isBroadcasting: Bool = false,
        isSessionRunning: Bool = true
    ) {
        self.selectedText = selectedText
        self.clipboardHasText = clipboardHasText
        self.resolvedTarget = resolvedTarget
        self.currentWorkingDirectory = currentWorkingDirectory
        self.hasMultiplePanes = hasMultiplePanes
        self.hasMultipleTabs = hasMultipleTabs
        self.isBroadcasting = isBroadcasting
        self.isSessionRunning = isSessionRunning
    }

    /// Trimmed non-empty selection text.
    public var normalizedSelection: String {
        selectedText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Whether there is any selected text in the terminal buffer.
    public var hasSelection: Bool {
        !selectedText.isEmpty
    }

    /// Shortened single-line preview of the selected text for menu item titles.
    public var selectionPreview: String {
        let singleLine = normalizedSelection
            .replacingOccurrences(of: "\r\n", with: " ")
            .replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: "\r", with: " ")
        if singleLine.count <= 24 {
            return singleLine
        }
        return String(singleLine.prefix(24)) + "…"
    }
}

/// Builder that constructs the iTerm-style context menu items from a `TerminalContextMenuState`.
public enum TerminalContextMenuBuilder {
    public static func buildItems(for state: TerminalContextMenuState) -> [TerminalContextMenuItemSpec] {
        var items: [TerminalContextMenuItemSpec] = []

        // 1. Contextual URL / File / Directory section when right-clicking a link or path
        if let target = state.resolvedTarget {
            if target.isWebURL {
                items.append(.item(
                    title: "Open URL",
                    systemImage: "globe",
                    action: .openResolvedTarget(target)
                ))
                items.append(.item(
                    title: "Copy Link Address",
                    systemImage: "link",
                    action: .copyTargetValue(target.url.absoluteString)
                ))
            } else {
                let openTitle = target.isDirectory ? "Open Folder in Finder" : "Open File"
                let openIcon = target.isDirectory ? "folder" : "doc.text"
                items.append(.item(
                    title: openTitle,
                    systemImage: openIcon,
                    action: .openResolvedTarget(target)
                ))
                items.append(.item(
                    title: "Reveal in Finder",
                    systemImage: "folder.badge.gearshape",
                    action: .revealInFinder(target.url)
                ))
                items.append(.item(
                    title: "Copy Path",
                    systemImage: "doc.on.doc",
                    action: .copyTargetValue(target.url.path)
                ))
                let targetDir = target.isDirectory ? target.url.path : target.url.deletingLastPathComponent().path
                items.append(.item(
                    title: "cd to Folder",
                    systemImage: "terminal",
                    action: .changeDirectoryToTarget(targetDir)
                ))
            }
            items.append(.separator)
        }

        // 2. Clipboard & Selection section
        items.append(.item(
            title: "Copy",
            systemImage: "doc.on.doc",
            keyEquivalent: "c",
            keyModifiers: [.command],
            isEnabled: state.hasSelection,
            action: .copy
        ))
        items.append(.item(
            title: "Paste",
            systemImage: "doc.on.clipboard",
            keyEquivalent: "v",
            keyModifiers: [.command],
            isEnabled: state.clipboardHasText,
            action: .paste
        ))
        if state.hasSelection {
            items.append(.item(
                title: "Paste Selection",
                systemImage: "text.insert",
                isEnabled: true,
                action: .pasteSelection
            ))
        }
        items.append(.item(
            title: "Select All",
            systemImage: "selection.pin.in.out",
            keyEquivalent: "a",
            keyModifiers: [.command],
            isEnabled: true,
            action: .selectAll
        ))
        if state.hasSelection {
            items.append(.item(
                title: "Clear Selection",
                systemImage: "xmark.square",
                isEnabled: true,
                action: .clearSelection
            ))
        }

        // 3. Selection Search & Web Lookup section
        let query = state.normalizedSelection
        if !query.isEmpty {
            let preview = state.selectionPreview
            items.append(.separator)
            items.append(.item(
                title: "Search in Terminal for \"\(preview)\"",
                systemImage: "text.magnifyingglass",
                action: .searchInTerminal(query)
            ))
            items.append(.item(
                title: "Search the Web for \"\(preview)\"",
                systemImage: "safari",
                action: .searchWeb(query)
            ))
        }

        // 4. Split Panes & Tab Management section (iTerm2 core pane operations)
        items.append(.separator)
        items.append(.item(
            title: "Split Pane Vertically",
            systemImage: "rectangle.split.2x1",
            keyEquivalent: "d",
            keyModifiers: [.command],
            action: .splitVertically
        ))
        items.append(.item(
            title: "Split Pane Horizontally",
            systemImage: "rectangle.split.1x2",
            keyEquivalent: "d",
            keyModifiers: [.command, .shift],
            action: .splitHorizontally
        ))
        if state.hasMultiplePanes {
            items.append(.item(
                title: "Move Pane to New Tab",
                systemImage: "macwindow.on.rectangle",
                action: .movePaneToNewTab
            ))
        }
        items.append(.item(
            title: "New Tab Here",
            systemImage: "plus.square.on.square",
            keyEquivalent: "t",
            keyModifiers: [.command],
            action: .newTabHere
        ))

        // 5. Working Directory & Workspace Tools section
        items.append(.separator)
        items.append(.item(
            title: "Open Working Directory in Finder",
            systemImage: "folder",
            action: .openWorkingDirectoryInFinder
        ))
        items.append(.item(
            title: "Copy Working Directory Path",
            systemImage: "link",
            action: .copyWorkingDirectoryPath
        ))

        items.append(.separator)
        items.append(.item(
            title: "Find...",
            systemImage: "magnifyingglass",
            keyEquivalent: "f",
            keyModifiers: [.command],
            action: .findInBuffer
        ))
        items.append(.item(
            title: "Command Snippets...",
            systemImage: "curlybraces.square",
            keyEquivalent: "k",
            keyModifiers: [.command, .shift],
            action: .openSnippetsLibrary
        ))
        items.append(.item(
            title: "Broadcast Input to All Panes",
            systemImage: "antenna.radiowaves.left.and.right",
            keyEquivalent: "b",
            keyModifiers: [.command, .option],
            isChecked: state.isBroadcasting,
            action: .toggleBroadcastInput
        ))

        // 6. Buffer & Session Lifecycle section
        items.append(.separator)
        items.append(.item(
            title: "Clear Buffer",
            systemImage: "eraser",
            keyEquivalent: "k",
            keyModifiers: [.command],
            action: .clearBuffer
        ))
        items.append(.item(
            title: "Clear Scrollback",
            systemImage: "text.line.first.and.arrowtriangle.forward",
            action: .clearScrollback
        ))
        items.append(.item(
            title: "Reset Terminal",
            systemImage: "arrow.counterclockwise",
            action: .resetTerminal
        ))
        items.append(.item(
            title: "Restart Session",
            systemImage: "bolt.clockwise",
            action: .restartSession
        ))

        // 7. Close Pane / Tab section
        items.append(.separator)
        items.append(.item(
            title: "Close Pane",
            systemImage: "xmark.rectangle",
            keyEquivalent: "w",
            keyModifiers: [.command],
            action: .closePane
        ))
        if state.hasMultiplePanes || state.hasMultipleTabs {
            items.append(.item(
                title: "Close Tab",
                systemImage: "xmark.square",
                keyEquivalent: "w",
                keyModifiers: [.command, .shift],
                action: .closeTab
            ))
        }

        return items
    }
}

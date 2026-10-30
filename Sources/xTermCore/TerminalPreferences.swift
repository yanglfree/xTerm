import Foundation
import SwiftUI

/// Persisted user preferences for the terminal appearance and behavior.
@Observable
@MainActor
public final class TerminalPreferences {
    private enum Keys {
        static let themeId = "xTerm.themeId"
        static let fontFamily = "xTerm.fontFamily"
        static let fontSize = "xTerm.fontSize"
        static let backgroundOpacity = "xTerm.backgroundOpacity"
        static let enableBackgroundBlur = "xTerm.enableBackgroundBlur"
        static let cursorStyle = "xTerm.cursorStyle"
        static let cursorBlink = "xTerm.cursorBlink"
        static let defaultShell = "xTerm.defaultShell"
        static let scrollbackLines = "xTerm.scrollbackLines"
    }

    public var themeId: String {
        didSet { UserDefaults.standard.set(themeId, forKey: Keys.themeId) }
    }

    public var fontFamily: String {
        didSet { UserDefaults.standard.set(fontFamily, forKey: Keys.fontFamily) }
    }

    public var fontSize: Double {
        didSet { UserDefaults.standard.set(fontSize, forKey: Keys.fontSize) }
    }

    public var backgroundOpacity: Double {
        didSet { UserDefaults.standard.set(backgroundOpacity, forKey: Keys.backgroundOpacity) }
    }

    public var enableBackgroundBlur: Bool {
        didSet { UserDefaults.standard.set(enableBackgroundBlur, forKey: Keys.enableBackgroundBlur) }
    }

    public var cursorStyle: String {
        didSet { UserDefaults.standard.set(cursorStyle, forKey: Keys.cursorStyle) }
    }

    public var cursorBlink: Bool {
        didSet { UserDefaults.standard.set(cursorBlink, forKey: Keys.cursorBlink) }
    }

    public var defaultShell: String {
        didSet { UserDefaults.standard.set(defaultShell, forKey: Keys.defaultShell) }
    }

    public var scrollbackLines: Int {
        didSet { UserDefaults.standard.set(scrollbackLines, forKey: Keys.scrollbackLines) }
    }

    public var currentTheme: TerminalTheme {
        ThemePresets.theme(withId: themeId)
    }

    public init() {
        let defaults = UserDefaults.standard
        self.themeId = defaults.string(forKey: Keys.themeId) ?? ThemePresets.xTermDark.id
        self.fontFamily = defaults.string(forKey: Keys.fontFamily) ?? "Menlo"
        self.fontSize = defaults.object(forKey: Keys.fontSize) != nil ? defaults.double(forKey: Keys.fontSize) : 13.0
        self.backgroundOpacity = defaults.object(forKey: Keys.backgroundOpacity) != nil ? defaults.double(forKey: Keys.backgroundOpacity) : 0.92
        self.enableBackgroundBlur = defaults.object(forKey: Keys.enableBackgroundBlur) != nil ? defaults.bool(forKey: Keys.enableBackgroundBlur) : true
        self.cursorStyle = defaults.string(forKey: Keys.cursorStyle) ?? "block"
        self.cursorBlink = defaults.object(forKey: Keys.cursorBlink) != nil ? defaults.bool(forKey: Keys.cursorBlink) : true
        self.defaultShell = defaults.string(forKey: Keys.defaultShell) ?? (ProcessInfo.processInfo.environment["SHELL"] ?? "/bin/zsh")
        self.scrollbackLines = defaults.object(forKey: Keys.scrollbackLines) != nil ? defaults.integer(forKey: Keys.scrollbackLines) : 10000
    }

    public func zoomIn() {
        if fontSize < 32 {
            fontSize += 1
        }
    }

    public func zoomOut() {
        if fontSize > 9 {
            fontSize -= 1
        }
    }

    public func resetZoom() {
        fontSize = 13.0
    }
}

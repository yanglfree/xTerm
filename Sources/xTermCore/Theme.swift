import Foundation
import SwiftUI
#if canImport(AppKit)
import AppKit
#endif
import SwiftTerm

/// Represents a 16-color ANSI terminal palette with custom chrome colors.
public struct TerminalTheme: Identifiable, Hashable, Sendable, Codable {
    public let id: String
    public let name: String
    public let isDark: Bool
    
    // Core terminal colors in 6-digit or 8-digit hex strings (e.g. "#1E1E1E")
    public let backgroundHex: String
    public let foregroundHex: String
    public let cursorHex: String
    public let selectionHex: String
    
    // 16 ANSI colors: 0-7 Normal, 8-15 Bright
    // 0: Black, 1: Red, 2: Green, 3: Yellow, 4: Blue, 5: Magenta, 6: Cyan, 7: White
    // 8: Bright Black, 9: Bright Red, 10: Bright Green, 11: Bright Yellow, 12: Bright Blue, 13: Bright Magenta, 14: Bright Cyan, 15: Bright White
    public let ansiColorsHex: [String]
    
    public init(
        id: String,
        name: String,
        isDark: Bool,
        backgroundHex: String,
        foregroundHex: String,
        cursorHex: String,
        selectionHex: String,
        ansiColorsHex: [String]
    ) {
        precondition(ansiColorsHex.count == 16, "ANSI color palette must have exactly 16 colors")
        self.id = id
        self.name = name
        self.isDark = isDark
        self.backgroundHex = backgroundHex
        self.foregroundHex = foregroundHex
        self.cursorHex = cursorHex
        self.selectionHex = selectionHex
        self.ansiColorsHex = ansiColorsHex
    }
}

public extension TerminalTheme {
    /// Convert hex string to SwiftTerm Color (16-bit RGB 0..65535)
    static func hexToSwiftTermColor(_ hex: String) -> SwiftTerm.Color {
        var cleanHex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        if cleanHex.count == 3 {
            cleanHex = cleanHex.map { "\($0)\($0)" }.joined()
        }
        var intVal: UInt64 = 0
        Scanner(string: cleanHex).scanHexInt64(&intVal)
        
        let r, g, b: UInt16
        if cleanHex.count == 6 {
            r = UInt16((intVal >> 16) & 0xFF) * 257
            g = UInt16((intVal >> 8) & 0xFF) * 257
            b = UInt16(intVal & 0xFF) * 257
        } else {
            r = 0
            g = 0
            b = 0
        }
        return SwiftTerm.Color(red: r, green: g, blue: b)
    }

    #if canImport(AppKit)
    /// Convert hex string to NSColor with optional opacity override
    static func hexToNSColor(_ hex: String, alpha: CGFloat = 1.0) -> NSColor {
        var cleanHex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        if cleanHex.count == 3 {
            cleanHex = cleanHex.map { "\($0)\($0)" }.joined()
        }
        var intVal: UInt64 = 0
        Scanner(string: cleanHex).scanHexInt64(&intVal)
        
        let r, g, b: CGFloat
        if cleanHex.count == 6 {
            r = CGFloat((intVal >> 16) & 0xFF) / 255.0
            g = CGFloat((intVal >> 8) & 0xFF) / 255.0
            b = CGFloat(intVal & 0xFF) / 255.0
        } else {
            r = 0.1
            g = 0.1
            b = 0.1
        }
        return NSColor(calibratedRed: r, green: g, blue: b, alpha: alpha)
    }
    #endif

    /// Returns the array of 16 SwiftTerm.Color objects for installColors(_:)
    func swiftTermPalette() -> [SwiftTerm.Color] {
        return ansiColorsHex.map { Self.hexToSwiftTermColor($0) }
    }
}

/// Collection of built-in classic terminal themes.
public enum ThemePresets {
    public static let xTermDark = TerminalTheme(
        id: "xterm_dark",
        name: "xTerm Dark",
        isDark: true,
        backgroundHex: "#14161B",
        foregroundHex: "#D8DEE9",
        cursorHex: "#5294E2",
        selectionHex: "#2C313C",
        ansiColorsHex: [
            "#1E222A", "#E06C75", "#98C379", "#E5C07B",
            "#61AFEF", "#C678DD", "#56B6C2", "#ABB2BF",
            "#5C6370", "#BE5046", "#A8D485", "#D19A66",
            "#4D78CC", "#B267E6", "#409090", "#FFFFFF"
        ]
    )

    public static let dracula = TerminalTheme(
        id: "dracula",
        name: "Dracula",
        isDark: true,
        backgroundHex: "#282A36",
        foregroundHex: "#F8F8F2",
        cursorHex: "#FF79C6",
        selectionHex: "#44475A",
        ansiColorsHex: [
            "#21222C", "#FF5555", "#50FA7B", "#F1FA8C",
            "#BD93F9", "#FF79C6", "#8BE9FD", "#F8F8F2",
            "#6272A4", "#FF6E6E", "#69FF94", "#FFFFA5",
            "#D6ACFF", "#FF92DF", "#A4FFFF", "#FFFFFF"
        ]
    )

    public static let oneDark = TerminalTheme(
        id: "one_dark",
        name: "One Dark",
        isDark: true,
        backgroundHex: "#1E1E1E",
        foregroundHex: "#ABB2BF",
        cursorHex: "#528BFF",
        selectionHex: "#3E4451",
        ansiColorsHex: [
            "#282C34", "#E06C75", "#98C379", "#E5C07B",
            "#61AFEF", "#C678DD", "#56B6C2", "#ABB2BF",
            "#5C6370", "#E06C75", "#98C379", "#E5C07B",
            "#61AFEF", "#C678DD", "#56B6C2", "#FFFFFF"
        ]
    )

    public static let solarizedDark = TerminalTheme(
        id: "solarized_dark",
        name: "Solarized Dark",
        isDark: true,
        backgroundHex: "#002B36",
        foregroundHex: "#839496",
        cursorHex: "#93A1A1",
        selectionHex: "#073642",
        ansiColorsHex: [
            "#073642", "#DC322F", "#859900", "#B58900",
            "#268BD2", "#D33682", "#2AA198", "#EEE8D5",
            "#002B36", "#CB4B16", "#586E75", "#657B83",
            "#839496", "#6C71C4", "#93A1A1", "#FDF6E3"
        ]
    )

    public static let solarizedLight = TerminalTheme(
        id: "solarized_light",
        name: "Solarized Light",
        isDark: false,
        backgroundHex: "#FDF6E3",
        foregroundHex: "#657B83",
        cursorHex: "#586E75",
        selectionHex: "#EEE8D5",
        ansiColorsHex: [
            "#EEE8D5", "#DC322F", "#859900", "#B58900",
            "#268BD2", "#D33682", "#2AA198", "#073642",
            "#FDF6E3", "#CB4B16", "#93A1A1", "#839496",
            "#657B83", "#6C71C4", "#586E75", "#002B36"
        ]
    )

    public static let monokai = TerminalTheme(
        id: "monokai",
        name: "Monokai Pro",
        isDark: true,
        backgroundHex: "#2D2A2E",
        foregroundHex: "#FCFCFA",
        cursorHex: "#FFD866",
        selectionHex: "#403E41",
        ansiColorsHex: [
            "#2D2A2E", "#FF6188", "#A9DC76", "#FFD866",
            "#78DCE8", "#AB9DF2", "#78DCE8", "#FCFCFA",
            "#727072", "#FF6188", "#A9DC76", "#FFD866",
            "#78DCE8", "#AB9DF2", "#78DCE8", "#FFFFFF"
        ]
    )

    public static let retroGreen = TerminalTheme(
        id: "retro_green",
        name: "Retro CRT Green",
        isDark: true,
        backgroundHex: "#0C100C",
        foregroundHex: "#33FF33",
        cursorHex: "#33FF33",
        selectionHex: "#1A3A1A",
        ansiColorsHex: [
            "#000000", "#CC3333", "#22CC22", "#CCCC22",
            "#2244CC", "#CC22CC", "#22CCCC", "#CCCCCC",
            "#444444", "#FF4444", "#44FF44", "#FFFF44",
            "#4466FF", "#FF44FF", "#44FFFF", "#33FF33"
        ]
    )

    public static let all: [TerminalTheme] = [
        xTermDark,
        dracula,
        oneDark,
        solarizedDark,
        solarizedLight,
        monokai,
        retroGreen
    ]

    public static func theme(withId id: String) -> TerminalTheme {
        all.first(where: { $0.id == id }) ?? xTermDark
    }
}

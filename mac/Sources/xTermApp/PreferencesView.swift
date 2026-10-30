import SwiftUI
import xTermCore

/// Preferences window allowing customization of themes, fonts, blur, shell, and behaviors.
struct PreferencesView: View {
    @Bindable var preferences: TerminalPreferences
    @Environment(\.dismiss) private var dismiss

    @State private var selectedTab: Int = 0

    private var availableFonts: [String] {
        var baseList = [
            "Menlo",
            "SF Mono",
            "Monaco",
            "Courier New",
            "JetBrains Mono",
            "Fira Code"
        ]
        let availableFamilies = Set(NSFontManager.shared.availableFontFamilies)
        let powerlineCandidates = [
            "Meslo LG M for Powerline",
            "Meslo LG S for Powerline",
            "MesloLGS NF",
            "Source Code Pro for Powerline",
            "Fira Mono for Powerline",
            "DejaVu Sans Mono for Powerline",
            "Hack"
        ]
        for font in powerlineCandidates where availableFamilies.contains(font) {
            if !baseList.contains(font) {
                baseList.append(font)
            }
        }
        return baseList
    }

    var body: some View {
        VStack(spacing: 0) {
            // Top Tab Picker
            Picker("", selection: $selectedTab) {
                Text("Appearance").tag(0)
                Text("Shell & Terminal").tag(1)
                Text("About").tag(2)
            }
            .pickerStyle(.segmented)
            .padding(14)

            Divider()

            // Content
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if selectedTab == 0 {
                        appearanceTab
                    } else if selectedTab == 1 {
                        shellTab
                    } else {
                        aboutTab
                    }
                }
                .padding(20)
            }

            Divider()

            // Footer
            HStack {
                Spacer()
                Button("Done") {
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
            }
            .padding(12)
        }
        .frame(width: 520, height: 460)
    }

    // MARK: - Appearance Tab

    private var appearanceTab: some View {
        VStack(alignment: .leading, spacing: 18) {
            // Color Themes
            VStack(alignment: .leading, spacing: 8) {
                Text("Color Theme")
                    .font(.headline)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    ForEach(ThemePresets.all) { theme in
                        themeCard(theme)
                    }
                }
            }

            Divider()

            // Typography
            VStack(alignment: .leading, spacing: 10) {
                Text("Typography")
                    .font(.headline)

                HStack {
                    Text("Font Family")
                        .frame(width: 120, alignment: .leading)
                    Picker("", selection: $preferences.fontFamily) {
                        ForEach(availableFonts, id: \.self) { fontName in
                            Text(fontName).tag(fontName)
                        }
                    }
                    .pickerStyle(.menu)
                }

                HStack {
                    Text("Font Size")
                        .frame(width: 120, alignment: .leading)
                    Slider(value: $preferences.fontSize, in: 10...24, step: 1)
                    Text("\(Int(preferences.fontSize)) pt")
                        .font(.system(.body, design: .monospaced))
                        .frame(width: 50, alignment: .trailing)
                }
            }

            Divider()

            // Window Opacity & Blur
            VStack(alignment: .leading, spacing: 10) {
                Text("Window Transparency & Blur")
                    .font(.headline)

                HStack {
                    Text("Background Opacity")
                        .frame(width: 120, alignment: .leading)
                    Slider(value: $preferences.backgroundOpacity, in: 0.5...1.0, step: 0.02)
                    Text("\(Int(preferences.backgroundOpacity * 100))%")
                        .font(.system(.body, design: .monospaced))
                        .frame(width: 50, alignment: .trailing)
                }

                Toggle("Enable Frosted Glass (Liquid Glass) Blur", isOn: $preferences.enableBackgroundBlur)
            }

            Divider()

            // Cursor Style
            VStack(alignment: .leading, spacing: 10) {
                Text("Cursor")
                    .font(.headline)

                HStack {
                    Text("Cursor Style")
                        .frame(width: 120, alignment: .leading)
                    Picker("", selection: $preferences.cursorStyle) {
                        Text("Block").tag("block")
                        Text("Underline").tag("underline")
                        Text("Vertical Bar").tag("verticalBar")
                    }
                    .pickerStyle(.segmented)
                }

                Toggle("Blink Cursor", isOn: $preferences.cursorBlink)
            }
        }
    }

    private func themeCard(_ theme: TerminalTheme) -> some View {
        let isSelected = preferences.themeId == theme.id

        return HStack(spacing: 8) {
            // Theme color sample swatches
            HStack(spacing: 2) {
                Circle().fill(Color(hex: theme.backgroundHex)).frame(width: 12, height: 12)
                Circle().fill(Color(hex: theme.foregroundHex)).frame(width: 12, height: 12)
                Circle().fill(Color(hex: theme.cursorHex)).frame(width: 12, height: 12)
            }

            Text(theme.name)
                .font(.system(size: 12, weight: isSelected ? .bold : .regular))
                .lineLimit(1)

            Spacer()

            if isSelected {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.accentColor)
                    .font(.system(size: 12))
            }
        }
        .padding(8)
        .background(isSelected ? Color.accentColor.opacity(0.15) : Color.gray.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .contentShape(Rectangle())
        .onTapGesture {
            preferences.themeId = theme.id
        }
    }

    // MARK: - Shell Tab

    private var shellTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Shell Configuration")
                .font(.headline)

            VStack(alignment: .leading, spacing: 6) {
                Text("Default Shell Executable")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                TextField("Path to shell (e.g. /bin/zsh)", text: $preferences.defaultShell)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(size: 12, design: .monospaced))
            }

            Divider()

            Text("Buffer & History")
                .font(.headline)

            HStack {
                Text("Scrollback Buffer Lines")
                    .frame(width: 160, alignment: .leading)
                Stepper("\(preferences.scrollbackLines) lines", value: $preferences.scrollbackLines, in: 1000...50000, step: 1000)
            }
        }
    }

    // MARK: - About Tab

    private var aboutTab: some View {
        VStack(spacing: 14) {
            Image(systemName: "terminal.fill")
                .font(.system(size: 48))
                .foregroundColor(.accentColor)

            Text("xTerm")
                .font(.system(size: 20, weight: .bold))

            Text("Self-developed Modern Terminal Emulator for macOS")
                .font(.subheadline)
                .foregroundColor(.secondary)

            Text("Version 1.0.0 (Build 2026.10)")
                .font(.caption)
                .foregroundColor(.secondary)

            Divider()
                .padding(.vertical, 8)

            VStack(alignment: .leading, spacing: 6) {
                Text("Key Features:")
                    .font(.headline)
                bulletPoint("High Performance VT100 / Xterm 24-bit TrueColor Emulation")
                bulletPoint("Unlimited Multi-tier Horizontal & Vertical Split Panes")
                bulletPoint("Simultaneous Keystroke Broadcast Input")
                bulletPoint("Buffer Text Search with Match Navigation")
                bulletPoint("Dracula, Solarized, One Dark & Retro Themes with Translucent Blur")
                bulletPoint("Command Snippets Library for Developer Efficiency")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func bulletPoint(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 6) {
            Image(systemName: "checkmark")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.green)
                .padding(.top, 2)
            Text(text)
                .font(.system(size: 12))
                .foregroundColor(.secondary)
        }
    }
}

extension Color {
    init(hex: String) {
        var cleanHex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        if cleanHex.count == 3 {
            cleanHex = cleanHex.map { "\($0)\($0)" }.joined()
        }
        var intVal: UInt64 = 0
        Scanner(string: cleanHex).scanHexInt64(&intVal)
        let r = Double((intVal >> 16) & 0xFF) / 255.0
        let g = Double((intVal >> 8) & 0xFF) / 255.0
        let b = Double(intVal & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}

# xTerm

A modern, high-performance, self-developed native macOS terminal emulator built in Swift 6, SwiftUI, and AppKit. Designed for developers who demand native Apple craftsmanship, fluid split-pane workflows, frosted glass aesthetics, and production-grade VT100/xterm emulation.

---

## ⚡️ Key Features

- **Industrial VT100 / Xterm 24-bit TrueColor Emulation**:
  Full support for interactive curses applications (`vim`, `nano`, `htop`, `tmux`, `less`), ANSI escape sequences, mouse tracking, bracketed paste, and alternate screen buffers.
- **iTerm-Style Right-Click Context Menu**:
  Native context menu on both terminal panes and tabs: context-sensitive URL/file/folder actions (`Open`, `Reveal in Finder`, `Copy Path`, `cd to Folder`), selection tools (`Copy`, `Paste`, `Paste Selection`, `Search in Terminal`, `Search the Web`), split pane & tab management (`Split Pane Vertically`, `Split Pane Horizontally`, `Move Pane to New Tab`, `New Tab Here`, `Duplicate Tab`, `Close Other Tabs`, `Close Tabs to the Right`), and session controls (`Clear Buffer`, `Clear Scrollback`, `Reset Terminal`, `Restart Session`).
- **Unlimited Binary Tree Split Panes**:
  Split any active pane horizontally or vertically (`Cmd+D` / `Cmd+Shift+D`) to arbitrary depths. Smooth draggable split dividers, automatic sibling promotion when closing panes, and keyboard-driven pane focus navigation (`Cmd+Option+ArrowKeys`).
- **Simultaneous Broadcast Input**:
  Toggle broadcast mode (`Cmd+Option+B`) to broadcast keyboard keystrokes and shell commands to all split panes within the current tab or across all open tabs simultaneously—a hallmark feature for multi-server operations and cluster management.
- **Real-time Status & Context Awareness**:
  OSC 7 directory change detection, automatic Git repository root detection and active branch indicator, live process status, and directory copy shortcuts.
- **In-Buffer Full Text Search**:
  Floating search overlay (`Cmd+F`) with next (`Cmd+G`) and previous (`Cmd+Shift+G`) match navigation and instant scroll-to-reveal.
- **Title Bar Double-Click Zoom (Fill Screen)**:
  Double-clicking anywhere on the title bar or tab bar background automatically zooms the window to fill the current display's visible work area (`visibleFrame`, avoiding the macOS Dock and Menu Bar) without switching to a separate Spaces fullscreen. Double-clicking again restores the previous window bounds. Single-clicking and dragging moves the window natively.
- **Classic Theme Presets & Liquid Glass Blur**:
  Built-in palettes including **Dracula**, **One Dark**, **Solarized Dark**, **Solarized Light**, **Monokai Pro**, **Retro CRT Green**, and **xTerm Dark**. Full support for hardware-accelerated translucent frosted glass (`NSVisualEffectView`) with customizable opacity.
- **Developer Command Snippets Library**:
  Built-in categorized command snippets (`Cmd+Shift+K`) for Git, Docker, System Diagnostics, and Network queries with one-click injection.
- **Drag & Drop Integration**:
  Drag files or folders from Finder into the terminal to automatically paste properly escaped shell paths.

---

## ⌨️ Keyboard Shortcuts

| Shortcut | Action |
| :--- | :--- |
| `Cmd + T` | New Terminal Tab |
| `Cmd + D` | Split Pane Vertically |
| `Cmd + Shift + D` | Split Pane Horizontally |
| `Cmd + W` | Close Active Pane (or Tab if last pane) |
| `Cmd + Shift + W` | Close Current Tab |
| `Cmd + Option + B` | Toggle Broadcast Input Mode |
| `Cmd + Control + Z` | Zoom to Fill Screen (Toggle) |
| `Cmd + F` | Find in Terminal Buffer |
| `Cmd + G` | Find Next Match |
| `Cmd + Shift + G` | Find Previous Match |
| `Cmd + K` | Clear Terminal Screen & Scrollback |
| `Cmd + Shift + K` | Open Command Snippets Library |
| `Cmd + ]` / `Cmd + [` | Select Next / Previous Tab |
| `Cmd + Option + ←/→/↑/↓` | Navigate Pane Focus Directionally |
| `Cmd + +` / `Cmd + -` | Zoom Font In / Out |
| `Cmd + 0` | Reset Font Zoom |
| `Cmd + ,` | Preferences Window |

---

## 🏛 Architecture

The project is structured into modular layers adhering to Swift 6 strict concurrency:

```
xTerm/
├── Sources/
│   ├── xTermCore/                  # Pure Swift business logic & terminal engine
│   │   ├── Theme.swift             # 16-color ANSI themes, hex parsing, color bridges
│   │   ├── PaneSession.swift       # Session state, OSC 7, Git branch detection
│   │   ├── SplitTree.swift         # Immutable Binary Split Tree topology & operations
│   │   ├── TerminalTab.swift       # Tab state model managing pane trees
│   │   ├── BroadcastDispatcher.swift # Simultaneous keystroke broadcaster
│   │   ├── SnippetManager.swift    # Snippets storage and persistence
│   │   ├── TerminalPreferences.swift # Persisted user configurations
│   │   └── TerminalAppModel.swift  # Root coordinator model
│   └── xTermApp/                   # SwiftUI & AppKit presentation layer
│       ├── xTermApp.swift          # @main entry point with macOS CommandMenu
│       ├── ContentView.swift       # Main visual shell with Liquid Glass blur
│       ├── TabBarView.swift        # Sleek tab strip with actions
│       ├── SplitPaneView.swift     # Recursive binary tree pane renderer
│       ├── ResizableSplitView.swift # Draggable splitter component
│       ├── TerminalSessionContainerView.swift # Individual pane wrapper & header
│       ├── TerminalViewRepresentable.swift    # AppKit LocalProcessTerminalView bridge
│       ├── FindBarView.swift       # Floating buffer search bar
│       ├── SnippetSheetView.swift  # Command snippet manager drawer
│       └── PreferencesView.swift   # Visual preference settings modal
├── Tests/
│   └── xTermTests/                 # Unit test suite for SplitTree, Themes, Broadcast
├── scripts/
│   └── build_app.sh                # Release build and .app bundle packager
└── Package.swift                   # Swift Package Manager definition
```

---

## 🛠 Building & Running

### Requirements
- macOS 14.0 or later
- Xcode 15+ / Swift 6.0+

### Build Debug Binary
```bash
swift build
```

### Run Unit Tests
```bash
swift test
```

### Build & Package macOS `.app` Application Bundle
```bash
./scripts/build_app.sh
```
The resulting self-contained, ad-hoc signed application bundle will be created at:
`output/xTerm.app`

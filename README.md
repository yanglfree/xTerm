# xTerm

A modern, high-performance, developer-first terminal emulator suite supporting macOS and HarmonyOS NEXT (Pad and PC 2-in-1).

---

## 📁 Repository Structure

```text
xTerm/
├── mac/        # Native macOS terminal emulator (Swift 6, SwiftUI, AppKit)
└── harmony/    # Native HarmonyOS terminal application (ArkTS, ArkUI, Pad & 2in1 only)
```

---

## 🍏 macOS Native App (`mac/`)

Built with Swift 6, SwiftUI, and AppKit for native Apple silicon performance:
- **VT100 / Xterm 24-bit TrueColor Emulation**
- **iTerm-Style Right-Click Context Menu**: Context-aware URL/path opening & Finder reveal, clipboard/selection actions (`Copy`, `Paste`, `Paste Selection`), terminal & web search on selection, split pane management (`Split Vertically`, `Split Horizontally`, `Move Pane to New Tab`), working directory shortcuts, and session buffer controls (`Clear Buffer`, `Clear Scrollback`, `Reset Terminal`, `Restart Session`).
- **Unlimited Binary Tree Split Panes** (`Cmd+D`, `Cmd+Shift+D`)
- **Simultaneous Broadcast Input** (`Cmd+Option+B`)
- **In-Buffer Full Text Search** (`Cmd+F`)
- **Developer Command Snippets Library** (`Cmd+Shift+K`)
- **Title Bar Double-Click Zoom (Fill Screen)**
- **Classic Themes**: Dracula, One Dark, Solarized Dark, Solarized Light, Monokai Pro, Retro CRT Green, and xTerm Dark.

### macOS Build & Test
```bash
cd mac
swift test
swift build -c release
```

---

## 📱 HarmonyOS Native App (`harmony/`)

Architected exclusively for large-screen HarmonyOS devices: **Pad (Tablet)** and **PC 2-in-1** (`deviceTypes: ["tablet", "2in1"]`).

### Key Features
- **Pad & PC 2-in-1 Adaptive Architecture**: Permanent navigation sidebar, wide multi-pane layout, touch accessory keybar for tablets, and full physical keyboard/mouse support for 2-in-1s.
- **Binary Tree Split Panes**: Horizontally and vertically split terminal panes with responsive dividers, active session focus rings, and automatic child promotion upon closure.
- **Simultaneous Broadcast Input**: Broadcast commands across all split panes within the active tab simultaneously.
- **Full Shell Sandbox Engine**: Integrated persistent workspace (`/workspace`) with built-in commands (`ls`, `cd`, `pwd`, `cat`, `mkdir`, `touch`, `cp`, `mv`, `rm`, `grep`, `echo`, `curl`, `ping`, `ssh`, `uname`, `uptime`, `whoami`, `env`, `export`, `date`, `clear`, `history`).
- **Interactive Workspace File Explorer**: Browse folders, create files, delete entries, and inspect code in a graphical side-by-side file preview pane.
- **Remote SSH Host Manager**: Manage SSH connection profiles, test DNS/network reachability, and trigger SSH connection commands directly.
- **Developer Command Snippets Library**: Instant access to organized commands for Git, Docker, System Diagnostics, Network, and HarmonyOS tools.
- **In-Buffer Full-Text Search**: Search terminal lines with match counter and previous/next navigation.
- **Matching Color Palettes**: Dracula, One Dark, Solarized Dark, Solarized Light, Monokai Pro, Retro CRT Green, and xTerm Dark.

### HarmonyOS Build
```bash
cd harmony
hvigorw assembleHap
```
The compiled HAP package is generated under `harmony/entry/build/default/outputs/default/entry-default-signed.hap`.

---

## 🚀 Quick Run & Release Script

The root directory provides `run_release` (symlinked to `run_release.sh`), following the PinyinDic runner pattern to automatically detect connected devices, compile release packages, install, and launch:

```bash
# Auto-detect connected HarmonyOS tablet / 2-in-1 device, build HAP, install, and launch
./run_release

# Explicitly target HarmonyOS device
./run_release ohos

# Explicitly target local macOS desktop app
./run_release mac

# Specify device ID or build configuration
./run_release -d <device-id>
./run_release --debug

# Dry run to inspect detected environment and commands
./run_release --dry-run
```

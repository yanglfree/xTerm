import SwiftUI
import AppKit
import xTermCore

/// Bottom status bar displaying real-time metrics, active path, git branch, and quick shortcuts.
struct StatusBarView: View {
    @Bindable var model: TerminalAppModel

    private var activeSession: PaneSession? {
        model.activeSession
    }

    var body: some View {
        HStack(spacing: 12) {
            // Tab & Pane Statistics
            HStack(spacing: 4) {
                Image(systemName: "square.split.2x2")
                    .font(.system(size: 9))
                let paneCount = model.activeTab?.allSessions.count ?? 1
                let tabCount = model.tabs.count
                Text("\(tabCount) \(tabCount == 1 ? "Tab" : "Tabs") · \(paneCount) \(paneCount == 1 ? "Pane" : "Panes")")
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
            }
            .foregroundColor(.secondary)

            Divider()
                .frame(height: 10)

            // Current Directory
            if let dir = activeSession?.currentDirectory {
                HStack(spacing: 4) {
                    Image(systemName: "folder")
                        .font(.system(size: 9))
                    Text(dir.replacingOccurrences(of: FileManager.default.homeDirectoryForCurrentUser.path, with: "~"))
                        .font(.system(size: 10, design: .monospaced))
                        .lineLimit(1)
                }
                .foregroundColor(.secondary)
                .help("Click to copy directory path")
                .onTapGesture {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(dir, forType: .string)
                }
            }

            // Git Branch
            if let branch = activeSession?.gitBranch {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.triangle.branch")
                        .font(.system(size: 9))
                    Text(branch)
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                }
                .foregroundColor(.accentColor)
            }

            Spacer()

            // Broadcast Warning Badge
            if model.broadcastDispatcher.isBroadcasting {
                HStack(spacing: 4) {
                    Image(systemName: "antenna.radiowaves.left.and.right")
                        .font(.system(size: 9))
                    Text("BROADCAST ACTIVE")
                        .font(.system(size: 9, weight: .bold))
                }
                .foregroundColor(.orange)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.orange.opacity(0.18))
                .clipShape(Capsule())
            }

            // Font zoom level
            Text("\(Int(model.preferences.fontSize))pt")
                .font(.system(size: 10, design: .monospaced))
                .foregroundColor(.secondary)

            // Shell indicator
            Text(URL(fileURLWithPath: model.preferences.defaultShell).lastPathComponent)
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundColor(.secondary)
                .padding(.horizontal, 5)
                .padding(.vertical, 1)
                .background(Color.gray.opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: 3))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 3)
        .background(Color(NSColor.windowBackgroundColor).opacity(0.4))
        .overlay(
            Divider()
                .opacity(0.3),
            alignment: .top
        )
    }
}

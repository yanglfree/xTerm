import SwiftUI
import xTermCore

/// Container view for an individual terminal pane session, complete with header chrome, focus handling, and actions.
struct TerminalSessionContainerView: View {
    @Bindable var model: TerminalAppModel
    let tab: TerminalTab
    let session: PaneSession

    private var isTabActive: Bool {
        model.activeTabId == tab.id
    }

    private var isPaneActive: Bool {
        isTabActive && tab.activePaneId == session.id
    }

    private var hasMultiplePanes: Bool {
        tab.allSessions.count > 1
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header bar for pane (especially useful when split into multiple panes)
            if hasMultiplePanes {
                paneHeader
            }

            // Terminal Core View
            TerminalViewRepresentable(
                model: model,
                tab: tab,
                session: session,
                isTabActive: isTabActive,
                isPaneActive: isPaneActive,
                theme: model.preferences.currentTheme,
                preferences: model.preferences,
                onInputSent: { text in
                    model.handleInput(text: text, from: session.id)
                }
            )
            .id(session.id)
            .clipped()
        }
        .contentShape(Rectangle())
        .onTapGesture {
            model.activeTabId = tab.id
            tab.activePaneId = session.id
        }
        .overlay(
            RoundedRectangle(cornerRadius: 4)
                .stroke(isPaneActive && hasMultiplePanes ? Color.accentColor.opacity(0.6) : Color.clear, lineWidth: 1.5)
        )
    }

    private var paneHeader: some View {
        HStack(spacing: 8) {
            // Process status indicator
            Circle()
                .fill(session.isRunning ? Color.green.opacity(0.8) : Color.red.opacity(0.8))
                .frame(width: 7, height: 7)

            // Title
            Text(session.title)
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundColor(isPaneActive ? .primary : .secondary)

            // Working directory folder name
            Text(URL(fileURLWithPath: session.currentDirectory).lastPathComponent)
                .font(.system(size: 10, design: .monospaced))
                .foregroundColor(.secondary)
                .lineLimit(1)

            // Git Branch badge
            if let branch = session.gitBranch {
                HStack(spacing: 3) {
                    Image(systemName: "arrow.triangle.branch")
                        .font(.system(size: 9))
                    Text(branch)
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                }
                .foregroundColor(.accentColor)
                .padding(.horizontal, 5)
                .padding(.vertical, 2)
                .background(Color.accentColor.opacity(0.12))
                .clipShape(Capsule())
            }

            // Broadcast indicator on pane
            if model.broadcastDispatcher.isBroadcasting {
                HStack(spacing: 3) {
                    Image(systemName: "antenna.radiowaves.left.and.right")
                        .font(.system(size: 9))
                    Text("BROADCAST")
                        .font(.system(size: 9, weight: .bold))
                }
                .foregroundColor(.orange)
                .padding(.horizontal, 5)
                .padding(.vertical, 2)
                .background(Color.orange.opacity(0.15))
                .clipShape(Capsule())
            }

            Spacer()

            // Split vertically button
            Button(action: {
                _ = tab.splitPane(id: session.id, direction: .vertical)
            }) {
                Image(systemName: "rectangle.split.2x1")
                    .font(.system(size: 10))
            }
            .buttonStyle(.plain)
            .help("Split Vertically (Cmd+D)")

            // Split horizontally button
            Button(action: {
                _ = tab.splitPane(id: session.id, direction: .horizontal)
            }) {
                Image(systemName: "rectangle.split.1x2")
                    .font(.system(size: 10))
            }
            .buttonStyle(.plain)
            .help("Split Horizontally (Cmd+Shift+D)")

            // Close pane button
            Button(action: {
                model.closePane(sessionId: session.id, inTabId: tab.id)
            }) {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
            .help("Close Pane (Cmd+W)")
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(isPaneActive ? Color.gray.opacity(0.15) : Color.gray.opacity(0.08))
        .contextMenu {
            Button("Split Pane Vertically") {
                _ = tab.splitPane(id: session.id, direction: .vertical)
            }
            Button("Split Pane Horizontally") {
                _ = tab.splitPane(id: session.id, direction: .horizontal)
            }
            if hasMultiplePanes {
                Button("Move Pane to New Tab") {
                    _ = model.movePaneToNewTab(sessionId: session.id, fromTabId: tab.id)
                }
            }
            Divider()
            Button("Open Working Directory in Finder") {
                TerminalPathOpener.openDirectoryInFinder(path: session.currentDirectory)
            }
            Button("Copy Working Directory Path") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(session.currentDirectory, forType: .string)
            }
            Divider()
            Button("Clear Buffer") {
                session.clearBuffer()
            }
            Button("Restart Session") {
                session.restartSession()
            }
            Divider()
            Button("Close Pane") {
                model.closePane(sessionId: session.id, inTabId: tab.id)
            }
        }
    }
}

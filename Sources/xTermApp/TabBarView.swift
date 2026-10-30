import SwiftUI
import xTermCore

/// Modern, sleek tab bar with tab item cards, close buttons, quick action icons, and double-click to zoom.
struct TabBarView: View {
    @Bindable var model: TerminalAppModel

    var body: some View {
        HStack(spacing: 0) {
            // Scrollable Tab List (starts cleanly on the left without an awkward empty gap)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(Array(model.tabs.enumerated()), id: \.element.id) { index, tab in
                        tabItemView(tab: tab, index: index)
                    }
                }
                .padding(.leading, 8)
                .padding(.trailing, 4)
                .padding(.vertical, 4)
            }

            // Interactive title bar region: double-click to zoom/fill, drag to move window
            TitleBarInteractionView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .onTapGesture(count: 2) {
                    if let window = NSApplication.shared.keyWindow ?? NSApplication.shared.mainWindow {
                        WindowZoomManager.shared.toggleZoomToFill(window: window)
                    }
                }

            // Header Action Buttons
            HStack(spacing: 6) {
                // New Tab button
                Button(action: {
                    model.createNewTab()
                }) {
                    Image(systemName: "plus")
                        .font(.system(size: 11, weight: .semibold))
                        .padding(5)
                        .background(Color.gray.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 5))
                }
                .buttonStyle(.plain)
                .help("New Tab (Cmd+T)")

                // Broadcast Mode Toggle Button
                Button(action: {
                    model.broadcastDispatcher.toggle()
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "antenna.radiowaves.left.and.right")
                            .font(.system(size: 11))
                        if model.broadcastDispatcher.isBroadcasting {
                            Text("Broadcast")
                                .font(.system(size: 10, weight: .bold))
                        }
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .background(model.broadcastDispatcher.isBroadcasting ? Color.orange.opacity(0.25) : Color.gray.opacity(0.12))
                    .foregroundColor(model.broadcastDispatcher.isBroadcasting ? .orange : .primary)
                    .clipShape(RoundedRectangle(cornerRadius: 5))
                }
                .buttonStyle(.plain)
                .help("Toggle Broadcast Input (Cmd+Opt+B)")

                // Snippets Library Button
                Button(action: {
                    model.isSnippetSheetPresented.toggle()
                }) {
                    Image(systemName: "curlybraces.square")
                        .font(.system(size: 12))
                        .padding(5)
                        .background(model.isSnippetSheetPresented ? Color.accentColor.opacity(0.2) : Color.gray.opacity(0.12))
                        .foregroundColor(model.isSnippetSheetPresented ? .accentColor : .primary)
                        .clipShape(RoundedRectangle(cornerRadius: 5))
                }
                .buttonStyle(.plain)
                .help("Command Snippets Library (Cmd+Shift+K)")

                // Search in Buffer Button
                Button(action: {
                    model.isSearching.toggle()
                }) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 11))
                        .padding(5)
                        .background(model.isSearching ? Color.accentColor.opacity(0.2) : Color.gray.opacity(0.12))
                        .foregroundColor(model.isSearching ? .accentColor : .primary)
                        .clipShape(RoundedRectangle(cornerRadius: 5))
                }
                .buttonStyle(.plain)
                .help("Find in Buffer (Cmd+F)")

                // Preferences Button
                Button(action: {
                    model.isPreferencesPresented.toggle()
                }) {
                    Image(systemName: "gearshape")
                        .font(.system(size: 11))
                        .padding(5)
                        .background(Color.gray.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 5))
                }
                .buttonStyle(.plain)
                .help("Preferences (Cmd+,)")
            }
            .padding(.trailing, 10)
        }
        .frame(height: 38)
        .background(
            ZStack {
                Color(NSColor.windowBackgroundColor).opacity(0.5)
                TitleBarInteractionView()
            }
        )
        .overlay(
            Divider()
                .opacity(0.3),
            alignment: .bottom
        )
    }

    private func tabItemView(tab: TerminalTab, index: Int) -> some View {
        let isSelected = model.activeTabId == tab.id
        let paneCount = tab.allSessions.count

        return HStack(spacing: 6) {
            // Tab icon or index hint
            Image(systemName: "terminal.fill")
                .font(.system(size: 10))
                .foregroundColor(isSelected ? .accentColor : .secondary)

            // Title
            Text(tab.title)
                .font(.system(size: 12, weight: isSelected ? .semibold : .regular))
                .foregroundColor(isSelected ? .primary : .secondary)
                .lineLimit(1)
                .frame(maxWidth: 160, alignment: .leading)

            // Multi-pane badge
            if paneCount > 1 {
                Text("\(paneCount)")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 1)
                    .background(Color.gray.opacity(0.2))
                    .clipShape(Capsule())
            }

            // Close Tab button
            Button(action: {
                model.closeTab(id: tab.id)
            }) {
                Image(systemName: "xmark")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundColor(.secondary)
                    .padding(3)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(isSelected ? Color.gray.opacity(0.22) : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .contentShape(Rectangle())
        .onTapGesture {
            model.activeTabId = tab.id
        }
    }
}

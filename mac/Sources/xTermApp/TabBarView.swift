import SwiftUI
import xTermCore

/// Modern, sleek tab bar with tab item cards, close buttons, quick action icons, and double-click blank space to create a new tab.
struct TabBarView: View {
    @Bindable var model: TerminalAppModel

    var body: some View {
        HStack(spacing: 0) {
            ViewThatFits(in: .horizontal) {
                // Option 1: Unclipped tabs with trailing interactive blank tab area
                HStack(spacing: 0) {
                    tabsHStack
                        .fixedSize(horizontal: true, vertical: false)

                    TabBarBlankInteractionView(onDoubleClick: {
                        model.createNewTab()
                    })
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }

                // Option 2: Scrollable tab list when tabs exceed available width
                ScrollViewReader { proxy in
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 0) {
                            tabsHStack

                            TabBarBlankInteractionView(onDoubleClick: {
                                model.createNewTab()
                            })
                            .frame(width: 48, height: 36)
                        }
                    }
                    .onChange(of: model.activeTabId) { _, newId in
                        DispatchQueue.main.async {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                proxy.scrollTo(newId, anchor: .center)
                            }
                        }
                    }
                    .onAppear {
                        DispatchQueue.main.async {
                            proxy.scrollTo(model.activeTabId, anchor: .center)
                        }
                    }
                }
            }
            .id(model.tabs.count)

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
        .frame(height: 36)
        .background(
            ZStack {
                Color(NSColor.windowBackgroundColor).opacity(0.35)
                TabBarBlankInteractionView(onDoubleClick: {
                    model.createNewTab()
                })
            }
        )
        .overlay(
            Divider()
                .opacity(0.3),
            alignment: .bottom
        )
    }

    private var tabsHStack: some View {
        HStack(spacing: 4) {
            ForEach(Array(model.tabs.enumerated()), id: \.element.id) { index, tab in
                tabItemView(tab: tab, index: index)
            }
        }
        .padding(.leading, 8)
        .padding(.trailing, 10)
        .padding(.vertical, 4)
    }

    private func tabItemView(tab: TerminalTab, index: Int) -> some View {
        let isSelected = model.activeTabId == tab.id
        let paneCount = tab.allSessions.count
        let shortcutNumber = index < 9 ? "⌘\(index + 1)" : ""

        return HStack(spacing: 6) {
            // Relative path + process name (e.g. ../AI_CODE/XHub (-zsh))
            Text(tab.tabText)
                .font(.system(size: 11.5, weight: isSelected ? .medium : .regular, design: .default))
                .foregroundColor(isSelected ? .primary : Color(nsColor: .secondaryLabelColor))
                .lineLimit(1)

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

            // Keyboard shortcut hint (e.g. ⌘1, ⌘2)
            if !shortcutNumber.isEmpty {
                Text(shortcutNumber)
                    .font(.system(size: 11, weight: .regular))
                    .foregroundColor(isSelected ? Color.secondary : Color.secondary.opacity(0.7))
            }

            // Close Tab button
            Button(action: {
                model.closeTab(id: tab.id)
            }) {
                Image(systemName: "xmark")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundColor(isSelected ? .secondary : Color.secondary.opacity(0.5))
                    .padding(3)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(isSelected ? Color.white.opacity(0.12) : Color.clear)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isSelected ? Color.white.opacity(0.22) : Color.clear, lineWidth: 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: 12))
        .onTapGesture {
            model.activeTabId = tab.id
        }
        .contextMenu {
            Button("New Tab") {
                model.createNewTab()
            }
            Button("Duplicate Tab") {
                _ = model.duplicateTab(id: tab.id)
            }
            Divider()
            Button("Split Pane Vertically") {
                model.activeTabId = tab.id
                _ = tab.splitActivePane(direction: .vertical)
            }
            Button("Split Pane Horizontally") {
                model.activeTabId = tab.id
                _ = tab.splitActivePane(direction: .horizontal)
            }
            Divider()
            Button("Open Working Directory in Finder") {
                TerminalPathOpener.openDirectoryInFinder(path: tab.currentWorkingPath)
            }
            Button("Copy Working Directory Path") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(tab.currentWorkingPath, forType: .string)
            }
            Divider()
            Button("Close Tab") {
                model.closeTab(id: tab.id)
            }
            if model.tabs.count > 1 {
                Button("Close Other Tabs") {
                    model.closeOtherTabs(keepingId: tab.id)
                }
            }
            if index + 1 < model.tabs.count {
                Button("Close Tabs to the Right") {
                    model.closeTabsToTheRight(ofId: tab.id)
                }
            }
        }
        .id(tab.id)
    }
}

/// Native AppKit view for the blank space in TabBar:
/// - Double-click: creates a new tab (matching modern browser behavior)
/// - Single-click drag: initiates native window drag to move the window
final class TabBarBlankInteractionNSView: NSView {
    var onDoubleClick: (() -> Void)?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func mouseDown(with event: NSEvent) {
        if event.clickCount >= 2 && event.clickCount % 2 == 0 {
            DispatchQueue.main.async { [weak self] in
                self?.onDoubleClick?()
            }
            return
        }
        // Single-click / drag: initiate native window moving
        window?.performDrag(with: event)
    }

    override func mouseDragged(with event: NSEvent) {
        window?.performDrag(with: event)
    }
}

/// SwiftUI Representable embedding TabBarBlankInteractionNSView in the TabBar UI hierarchy.
struct TabBarBlankInteractionView: NSViewRepresentable {
    var onDoubleClick: () -> Void

    func makeNSView(context: Context) -> TabBarBlankInteractionNSView {
        let view = TabBarBlankInteractionNSView(frame: .zero)
        view.onDoubleClick = onDoubleClick
        return view
    }

    func updateNSView(_ nsView: TabBarBlankInteractionNSView, context: Context) {
        nsView.onDoubleClick = onDoubleClick
    }
}


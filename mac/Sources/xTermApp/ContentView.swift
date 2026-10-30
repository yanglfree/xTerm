import SwiftUI
import AppKit
import xTermCore

/// macOS NSVisualEffectView bridge providing native vibrant blurred translucency.
struct VisualEffectBlur: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .underWindowBackground
    var blendingMode: NSVisualEffectView.BlendingMode = .behindWindow

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
    }
}

/// Top title bar row sitting alongside native macOS window traffic lights.
struct TitleBarHeaderView: View {
    @Bindable var model: TerminalAppModel

    var body: some View {
        HStack(spacing: 8) {
            // Space reserved for native window traffic lights (close, minimize, zoom)
            Spacer()
                .frame(width: 74)

            // Current active tab full path / host title
            Text(model.activeTab?.fullDisplayTitle ?? "xTerm")
                .font(.system(size: 12, weight: .regular, design: .default))
                .foregroundColor(Color(nsColor: .secondaryLabelColor))
                .lineLimit(1)
                .truncationMode(.middle)
                .allowsHitTesting(false)

            Spacer()
        }
        .frame(height: 28)
        .background(TitleBarInteractionView())
    }
}

/// Main application content view containing title bar, tab bar, split panes, search overlay, status bar, and sheets.
struct ContentView: View {
    @Bindable var model: TerminalAppModel

    var body: some View {
        ZStack {
            // Optional frosted glass background blur
            if model.preferences.enableBackgroundBlur {
                VisualEffectBlur()
                    .ignoresSafeArea()
            }

            VStack(spacing: 0) {
                // Top Title Bar Row (Window Header with traffic lights space + full path)
                TitleBarHeaderView(model: model)

                // Tab Bar Strip
                TabBarView(model: model)

                // Tab Content Area with Split Panes (all tabs preserved in background)
                ZStack {
                    ForEach(model.tabs) { tab in
                        let isTabActive = tab.id == model.activeTabId
                        SplitPaneView(model: model, tab: tab, node: tab.rootPane)
                            .opacity(isTabActive ? 1.0 : 0.0)
                            .allowsHitTesting(isTabActive)
                            .zIndex(isTabActive ? 1.0 : 0.0)
                    }

                    // Floating Search Overlay
                    if model.isSearching {
                        VStack {
                            HStack {
                                Spacer()
                                FindBarView(model: model)
                                    .padding(.top, 10)
                                    .padding(.trailing, 16)
                            }
                            Spacer()
                        }
                    }
                }

                // Bottom Status Bar
                StatusBarView(model: model)
            }
        }
        .ignoresSafeArea(.all, edges: .top)
        .onAppear {
            _ = WindowZoomManager.shared
        }
        .sheet(isPresented: $model.isSnippetSheetPresented) {
            SnippetSheetView(model: model)
        }
        .sheet(isPresented: $model.isPreferencesPresented) {
            PreferencesView(preferences: model.preferences)
        }
    }
}

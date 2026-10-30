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

/// Main application content view containing tab bar, split panes, search overlay, status bar, and sheets.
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
                // Top Tab Bar Strip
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

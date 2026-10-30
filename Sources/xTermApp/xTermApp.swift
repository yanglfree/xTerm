import SwiftUI
import AppKit
import xTermCore

@main
struct xTermApp: App {
    @State private var model = TerminalAppModel()

    var body: some Scene {
        WindowGroup {
            ContentView(model: model)
                .frame(minWidth: 640, minHeight: 400)
        }
        .windowStyle(.hiddenTitleBar)
        .commands {
            // Shell Menu
            CommandMenu("Shell") {
                Button("New Tab") {
                    model.createNewTab()
                }
                .keyboardShortcut("t", modifiers: .command)

                Button("Split Vertically") {
                    model.splitActivePane(direction: .vertical)
                }
                .keyboardShortcut("d", modifiers: .command)

                Button("Split Horizontally") {
                    model.splitActivePane(direction: .horizontal)
                }
                .keyboardShortcut("d", modifiers: [.command, .shift])

                Divider()

                Button("Close Pane") {
                    model.closeActivePane()
                }
                .keyboardShortcut("w", modifiers: .command)

                Button("Close Tab") {
                    if let tab = model.activeTab {
                        model.closeTab(id: tab.id)
                    }
                }
                .keyboardShortcut("w", modifiers: [.command, .shift])
            }

            // Edit Menu additions
            CommandGroup(after: .pasteboard) {
                Divider()

                Button("Clear Screen") {
                    model.clearActiveScreen()
                }
                .keyboardShortcut("k", modifiers: .command)

                Button("Find in Terminal...") {
                    model.isSearching = true
                }
                .keyboardShortcut("f", modifiers: .command)
            }

            // View Menu
            CommandMenu("View") {
                Button("Toggle Broadcast Mode") {
                    model.broadcastDispatcher.toggle()
                }
                .keyboardShortcut("b", modifiers: [.command, .option])

                Button("Command Snippets Library...") {
                    model.isSnippetSheetPresented.toggle()
                }
                .keyboardShortcut("k", modifiers: [.command, .shift])

                Divider()

                Button("Zoom In") {
                    model.preferences.zoomIn()
                }
                .keyboardShortcut("+", modifiers: .command)

                Button("Zoom Out") {
                    model.preferences.zoomOut()
                }
                .keyboardShortcut("-", modifiers: .command)

                Button("Actual Size") {
                    model.preferences.resetZoom()
                }
                .keyboardShortcut("0", modifiers: .command)
            }

            // Window Navigation
            CommandGroup(after: .windowArrangement) {
                Divider()

                Button("Zoom to Fill Screen (Toggle)") {
                    if let keyWindow = NSApplication.shared.keyWindow ?? NSApplication.shared.mainWindow {
                        WindowZoomManager.shared.toggleZoomToFill(window: keyWindow)
                    }
                }
                .keyboardShortcut("z", modifiers: [.command, .control])

                Divider()

                Button("Select Next Tab") {
                    model.selectNextTab()
                }
                .keyboardShortcut("]", modifiers: .command)

                Button("Select Previous Tab") {
                    model.selectPreviousTab()
                }
                .keyboardShortcut("[", modifiers: .command)

                Divider()

                Button("Navigate Pane Left") {
                    model.navigatePane(direction: .left)
                }
                .keyboardShortcut(.leftArrow, modifiers: [.command, .option])

                Button("Navigate Pane Right") {
                    model.navigatePane(direction: .right)
                }
                .keyboardShortcut(.rightArrow, modifiers: [.command, .option])

                Button("Navigate Pane Up") {
                    model.navigatePane(direction: .up)
                }
                .keyboardShortcut(.upArrow, modifiers: [.command, .option])

                Button("Navigate Pane Down") {
                    model.navigatePane(direction: .down)
                }
                .keyboardShortcut(.downArrow, modifiers: [.command, .option])
            }
        }
    }
}

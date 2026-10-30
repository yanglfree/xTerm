import SwiftUI
import xTermCore

/// Floating search bar for finding text in the active terminal buffer.
struct FindBarView: View {
    @Bindable var model: TerminalAppModel
    @FocusState private var isFieldFocused: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.secondary)
                .font(.system(size: 11))

            TextField("Find in terminal...", text: $model.searchQuery)
                .textFieldStyle(.plain)
                .font(.system(size: 12))
                .frame(width: 160)
                .focused($isFieldFocused)
                .onSubmit {
                    performSearch(forward: true)
                }

            // Previous result button
            Button(action: {
                performSearch(forward: false)
            }) {
                Image(systemName: "chevron.up")
                    .font(.system(size: 10, weight: .bold))
            }
            .buttonStyle(.plain)
            .help("Previous Match (Cmd+Shift+G)")

            // Next result button
            Button(action: {
                performSearch(forward: true)
            }) {
                Image(systemName: "chevron.down")
                    .font(.system(size: 10, weight: .bold))
            }
            .buttonStyle(.plain)
            .help("Next Match (Cmd+G)")

            Divider()
                .frame(height: 12)

            // Close search button
            Button(action: {
                model.isSearching = false
                model.searchQuery = ""
            }) {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
            .help("Close Search (Esc)")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(.ultraThinMaterial)
                .shadow(color: Color.black.opacity(0.3), radius: 6, x: 0, y: 3)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.gray.opacity(0.2), lineWidth: 1)
        )
        .onAppear {
            isFieldFocused = true
        }
    }

    private func performSearch(forward: Bool) {
        guard !model.searchQuery.isEmpty else { return }
        model.activeSession?.search(query: model.searchQuery, forward: forward)
    }
}

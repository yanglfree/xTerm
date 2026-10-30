import SwiftUI
import xTermCore

/// Sheet interface allowing developers to manage, search, and one-click inject command snippets into the terminal.
struct SnippetSheetView: View {
    @Bindable var model: TerminalAppModel
    @Environment(\.dismiss) private var dismiss

    @State private var searchText: String = ""
    @State private var selectedCategory: String = "All"
    @State private var isAddingSnippet: Bool = false

    // New snippet form state
    @State private var newName: String = ""
    @State private var newCommand: String = ""
    @State private var newCategory: String = "General"

    private var categories: [String] {
        let set = Set(model.snippetManager.snippets.map(\.category))
        return ["All"] + Array(set).sorted()
    }

    private var filteredSnippets: [Snippet] {
        model.snippetManager.snippets.filter { snippet in
            let matchesCategory = (selectedCategory == "All" || snippet.category == selectedCategory)
            let matchesSearch = searchText.isEmpty ||
                snippet.name.localizedCaseInsensitiveContains(searchText) ||
                snippet.command.localizedCaseInsensitiveContains(searchText)
            return matchesCategory && matchesSearch
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "curlybraces.square.fill")
                        .font(.system(size: 16))
                        .foregroundColor(.accentColor)
                    Text("Command Snippets Library")
                        .font(.system(size: 15, weight: .bold))
                }

                Spacer()

                Button(action: {
                    isAddingSnippet.toggle()
                }) {
                    Label(isAddingSnippet ? "Cancel" : "Add Snippet", systemImage: isAddingSnippet ? "xmark" : "plus")
                        .font(.system(size: 11, weight: .medium))
                }
                .buttonStyle(.borderedProminent)

                Button("Done") {
                    dismiss()
                }
                .buttonStyle(.bordered)
            }
            .padding(14)

            Divider()

            if isAddingSnippet {
                newSnippetForm
                    .padding(14)
                    .background(Color.gray.opacity(0.08))
                Divider()
            }

            // Category Filter Pills & Search
            HStack(spacing: 10) {
                // Search box
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                        .font(.system(size: 11))
                    TextField("Filter snippets...", text: $searchText)
                        .textFieldStyle(.plain)
                        .font(.system(size: 12))
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.gray.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 6))

                // Category selector
                Picker("Category", selection: $selectedCategory) {
                    ForEach(categories, id: \.self) { cat in
                        Text(cat).tag(cat)
                    }
                }
                .pickerStyle(.menu)
                .frame(width: 120)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)

            Divider()

            // Snippet List
            List {
                ForEach(filteredSnippets) { snippet in
                    snippetRow(snippet)
                }
                .onDelete { indices in
                    for index in indices {
                        let snippet = filteredSnippets[index]
                        model.snippetManager.removeSnippet(byId: snippet.id)
                    }
                }
            }
            .listStyle(.inset)
        }
        .frame(width: 540, height: 440)
    }

    private func snippetRow(_ snippet: Snippet) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(snippet.name)
                        .font(.system(size: 13, weight: .semibold))

                    Text(snippet.category)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(Color.gray.opacity(0.15))
                        .clipShape(Capsule())
                }

                Text(snippet.command.trimmingCharacters(in: .newlines))
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            Button(action: {
                model.executeSnippet(snippet)
                dismiss()
            }) {
                HStack(spacing: 4) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 9))
                    Text("Run")
                        .font(.system(size: 11, weight: .semibold))
                }
            }
            .buttonStyle(.borderedProminent)
            .help("Inject command into active terminal")
        }
        .padding(.vertical, 3)
    }

    private var newSnippetForm: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                TextField("Snippet Name (e.g. Docker Prune)", text: $newName)
                    .textFieldStyle(.roundedBorder)

                TextField("Category", text: $newCategory)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 140)
            }

            TextField("Shell Command (e.g. docker system prune -a -f)", text: $newCommand)
                .textFieldStyle(.roundedBorder)
                .font(.system(size: 12, design: .monospaced))

            HStack {
                Spacer()
                Button("Save Snippet") {
                    guard !newName.isEmpty && !newCommand.isEmpty else { return }
                    let item = Snippet(
                        name: newName,
                        command: newCommand,
                        category: newCategory.isEmpty ? "General" : newCategory
                    )
                    model.snippetManager.addSnippet(item)
                    newName = ""
                    newCommand = ""
                    isAddingSnippet = false
                }
                .buttonStyle(.borderedProminent)
                .disabled(newName.isEmpty || newCommand.isEmpty)
            }
        }
    }
}

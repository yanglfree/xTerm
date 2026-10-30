import Foundation
import SwiftUI

/// Represents a reusable developer shell command snippet.
public struct Snippet: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public var name: String
    public var command: String
    public var category: String
    public var executeImmediately: Bool

    public init(
        id: UUID = UUID(),
        name: String,
        command: String,
        category: String = "General",
        executeImmediately: Bool = true
    ) {
        self.id = id
        self.name = name
        self.command = command
        self.category = category
        self.executeImmediately = executeImmediately
    }
}

/// Manages snippet library and persistence.
@Observable
@MainActor
public final class SnippetManager {
    public var snippets: [Snippet] = []

    private let storageKey = "xTerm.savedSnippets"

    public init() {
        loadSnippets()
    }

    public func addSnippet(_ snippet: Snippet) {
        snippets.append(snippet)
        saveSnippets()
    }

    public func removeSnippet(byId id: UUID) {
        snippets.removeAll { $0.id == id }
        saveSnippets()
    }

    public func updateSnippet(_ snippet: Snippet) {
        if let index = snippets.firstIndex(where: { $0.id == snippet.id }) {
            snippets[index] = snippet
            saveSnippets()
        }
    }

    private func loadSnippets() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let loaded = try? JSONDecoder().decode([Snippet].self, from: data),
           !loaded.isEmpty {
            self.snippets = loaded
        } else {
            self.snippets = Self.defaultSnippets
            saveSnippets()
        }
    }

    private func saveSnippets() {
        if let data = try? JSONEncoder().encode(snippets) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    public static let defaultSnippets: [Snippet] = [
        Snippet(
            name: "Git Status (Compact)",
            command: "git status -sb\n",
            category: "Git"
        ),
        Snippet(
            name: "Git Pretty Log",
            command: "git log --oneline --graph --decorate -n 15\n",
            category: "Git"
        ),
        Snippet(
            name: "Show Listening Ports",
            command: "lsof -iTCP -sTCP:LISTEN -n -P\n",
            category: "Network"
        ),
        Snippet(
            name: "Top CPU Processes",
            command: "top -o cpu -n 10\n",
            category: "System"
        ),
        Snippet(
            name: "Docker Running Containers",
            command: "docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'\n",
            category: "Docker"
        ),
        Snippet(
            name: "Disk Usage Summary",
            command: "df -h\n",
            category: "System"
        ),
        Snippet(
            name: "Flush DNS Cache",
            command: "sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder\n",
            category: "Network"
        )
    ]
}

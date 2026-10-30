import Foundation
import AppKit

/// Utility to sanitize, resolve, and open URLs or local filesystem paths from terminal buffers.
public struct TerminalPathOpener {
    /// Result of parsing a candidate link string.
    public struct ResolvedTarget: Equatable {
        public let url: URL
        public let isWebURL: Bool
        public let isDirectory: Bool
        public let lineNumber: Int?
        public let columnNumber: Int?

        public init(url: URL, isWebURL: Bool, isDirectory: Bool, lineNumber: Int? = nil, columnNumber: Int? = nil) {
            self.url = url
            self.isWebURL = isWebURL
            self.isDirectory = isDirectory
            self.lineNumber = lineNumber
            self.columnNumber = columnNumber
        }
    }

    /// Strips enclosing quotes, braces, brackets, and trailing non-path punctuation from a candidate string.
    public static func sanitize(raw: String) -> String {
        var str = raw.trimmingCharacters(in: .whitespacesAndNewlines)

        var changed = true
        while changed {
            let previous = str

            // 1. Remove matching quote/bracket pairs
            if (str.hasPrefix("\"") && str.hasSuffix("\"") && str.count >= 2) ||
               (str.hasPrefix("'") && str.hasSuffix("'") && str.count >= 2) ||
               (str.hasPrefix("`") && str.hasSuffix("`") && str.count >= 2) ||
               (str.hasPrefix("(") && str.hasSuffix(")") && str.count >= 2) ||
               (str.hasPrefix("[") && str.hasSuffix("]") && str.count >= 2) ||
               (str.hasPrefix("<") && str.hasSuffix(">") && str.count >= 2) {
                str = String(str.dropFirst().dropLast())
            }

            // 2. Remove trailing punctuation commonly attached in text (commas, semicolons)
            while let last = str.last, [",", ";"].contains(last) {
                str.removeLast()
            }

            str = str.trimmingCharacters(in: .whitespacesAndNewlines)
            changed = (str != previous)
        }

        return str
    }

    /// Resolves a candidate string to an actionable URL (web URL, local file, or local directory).
    /// If `workingDirectory` is provided, relative paths are tested against it.
    public static func resolve(
        link: String,
        workingDirectory: String? = nil,
        fileManager: FileManager = .default
    ) -> ResolvedTarget? {
        let cleaned = sanitize(raw: link)
        guard !cleaned.isEmpty else { return nil }

        // 1. Web / Network URLs
        let webSchemes = ["https", "http", "mailto", "ftp", "ssh", "file"]
        if let candidateURL = URL(string: cleaned),
           let scheme = candidateURL.scheme?.lowercased(),
           webSchemes.contains(scheme) {
            if scheme == "file" {
                let filePath = candidateURL.path
                var isDir: ObjCBool = false
                if fileManager.fileExists(atPath: filePath, isDirectory: &isDir) {
                    return ResolvedTarget(url: candidateURL, isWebURL: false, isDirectory: isDir.boolValue)
                }
            } else {
                return ResolvedTarget(url: candidateURL, isWebURL: true, isDirectory: false)
            }
        }

        // 2. Parse optional line and column number suffix (e.g. file.swift:42 or file.swift:42:10)
        var pathPart = cleaned
        var lineNum: Int? = nil
        var colNum: Int? = nil

        let lineColPattern = #"^(.+?):([0-9]+)(?::([0-9]+))?$"#
        if let regex = try? NSRegularExpression(pattern: lineColPattern, options: []),
           let match = regex.firstMatch(in: cleaned, options: [], range: NSRange(cleaned.startIndex..<cleaned.endIndex, in: cleaned)) {
            if let pathRange = Range(match.range(at: 1), in: cleaned) {
                pathPart = String(cleaned[pathRange])
            }
            if let lineRange = Range(match.range(at: 2), in: cleaned) {
                lineNum = Int(cleaned[lineRange])
            }
            if match.numberOfRanges > 3, let colRange = Range(match.range(at: 3), in: cleaned) {
                colNum = Int(cleaned[colRange])
            }
        }

        // 3. Absolute path or Tilde path
        if pathPart.hasPrefix("~") || pathPart.hasPrefix("/") {
            let expanded = NSString(string: pathPart).expandingTildeInPath
            var isDir: ObjCBool = false
            if fileManager.fileExists(atPath: expanded, isDirectory: &isDir) {
                let url = URL(fileURLWithPath: expanded)
                return ResolvedTarget(
                    url: url,
                    isWebURL: false,
                    isDirectory: isDir.boolValue,
                    lineNumber: lineNum,
                    columnNumber: colNum
                )
            }
        }

        // 4. Relative path tested against workingDirectory
        if let baseDir = workingDirectory, !baseDir.isEmpty {
            let expandedBase = NSString(string: baseDir).expandingTildeInPath
            let resolved = URL(fileURLWithPath: expandedBase).appendingPathComponent(pathPart).standardized.path
            var isDir: ObjCBool = false
            if fileManager.fileExists(atPath: resolved, isDirectory: &isDir) {
                let url = URL(fileURLWithPath: resolved)
                return ResolvedTarget(
                    url: url,
                    isWebURL: false,
                    isDirectory: isDir.boolValue,
                    lineNumber: lineNum,
                    columnNumber: colNum
                )
            }
        }

        // 5. Relative path tested against process current directory
        let fallbackPath = URL(fileURLWithPath: fileManager.currentDirectoryPath).appendingPathComponent(pathPart).standardized.path
        var isDir: ObjCBool = false
        if fileManager.fileExists(atPath: fallbackPath, isDirectory: &isDir) {
            let url = URL(fileURLWithPath: fallbackPath)
            return ResolvedTarget(
                url: url,
                isWebURL: false,
                isDirectory: isDir.boolValue,
                lineNumber: lineNum,
                columnNumber: colNum
            )
        }

        return nil
    }

    /// Opens the target in the system default application (web browser, Finder for folders, or editor for files).
    @discardableResult
    public static func open(target: ResolvedTarget) -> Bool {
        NSWorkspace.shared.open(target.url)
    }

    /// Extracts a word/path token from a line of text at the specified column index.
    public static func extractToken(from line: String, atColumn column: Int) -> String? {
        guard column >= 0 && column < line.count else { return nil }
        let chars = Array(line)
        let index = column

        // Delimiters that separate words/paths in terminal
        let delimiters = CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: "\"\'`[]()<>,;"))

        // If the character itself is a delimiter or space, no token
        guard let unicodeScalar = chars[index].unicodeScalars.first, !delimiters.contains(unicodeScalar) else {
            return nil
        }

        var start = index
        while start > 0 {
            let prevScalar = chars[start - 1].unicodeScalars.first!
            if delimiters.contains(prevScalar) {
                break
            }
            start -= 1
        }

        var end = index
        while end < chars.count - 1 {
            let nextScalar = chars[end + 1].unicodeScalars.first!
            if delimiters.contains(nextScalar) {
                break
            }
            end += 1
        }

        let token = String(chars[start...end])
        return sanitize(raw: token)
    }
}

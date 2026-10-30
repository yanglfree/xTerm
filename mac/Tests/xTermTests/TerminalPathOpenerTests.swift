import XCTest
@testable import xTermCore

final class TerminalPathOpenerTests: XCTestCase {
    func testSanitize() {
        XCTAssertEqual(TerminalPathOpener.sanitize(raw: "  https://example.com/  "), "https://example.com/")
        XCTAssertEqual(TerminalPathOpener.sanitize(raw: "\"~/Documents/AI_CODE\""), "~/Documents/AI_CODE")
        XCTAssertEqual(TerminalPathOpener.sanitize(raw: "'./Package.swift'"), "./Package.swift")
        XCTAssertEqual(TerminalPathOpener.sanitize(raw: "`scripts/build_app.sh`"), "scripts/build_app.sh")
        XCTAssertEqual(TerminalPathOpener.sanitize(raw: "(https://github.com/app),"), "https://github.com/app")
        XCTAssertEqual(TerminalPathOpener.sanitize(raw: "<Sources/xTermApp/ContentView.swift:42:10>"), "Sources/xTermApp/ContentView.swift:42:10")
    }

    func testResolveWebURLs() {
        let target = TerminalPathOpener.resolve(link: "https://github.com/apple/swift")
        XCTAssertNotNil(target)
        XCTAssertTrue(target?.isWebURL ?? false)
        XCTAssertFalse(target?.isDirectory ?? true)
        XCTAssertEqual(target?.url.absoluteString, "https://github.com/apple/swift")
    }

    func testResolveAbsoluteAndTildeDirectory() {
        let homeTarget = TerminalPathOpener.resolve(link: "~")
        XCTAssertNotNil(homeTarget)
        XCTAssertFalse(homeTarget?.isWebURL ?? true)
        XCTAssertTrue(homeTarget?.isDirectory ?? false)

        let rootTarget = TerminalPathOpener.resolve(link: "/tmp")
        XCTAssertNotNil(rootTarget)
        XCTAssertTrue(rootTarget?.isDirectory ?? false)
    }

    func testResolveRelativeFileWithWorkingDirectory() {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try? FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let sampleFile = tempDir.appendingPathComponent("sample.txt")
        FileManager.default.createFile(atPath: sampleFile.path, contents: "test".data(using: .utf8))

        // Direct filename relative to workingDirectory
        let resolved = TerminalPathOpener.resolve(link: "sample.txt", workingDirectory: tempDir.path)
        XCTAssertNotNil(resolved)
        XCTAssertEqual(resolved?.url.path, sampleFile.path)
        XCTAssertFalse(resolved?.isDirectory ?? true)

        // Filename with line number
        let resolvedWithLine = TerminalPathOpener.resolve(link: "sample.txt:25:4", workingDirectory: tempDir.path)
        XCTAssertNotNil(resolvedWithLine)
        XCTAssertEqual(resolvedWithLine?.url.path, sampleFile.path)
        XCTAssertEqual(resolvedWithLine?.lineNumber, 25)
        XCTAssertEqual(resolvedWithLine?.columnNumber, 4)
    }

    func testExtractTokenFromLine() {
        let line = "drwxr-xr-x  10 user  staff   320 Oct 30 22:24 Sources/xTermApp/ContentView.swift:42"
        let tokenCol = 65 // inside "Sources/xTermApp/ContentView.swift:42"
        let extracted = TerminalPathOpener.extractToken(from: line, atColumn: tokenCol)
        XCTAssertEqual(extracted, "Sources/xTermApp/ContentView.swift:42")

        let spaceCol = 11 // on the space between drwxr-xr-x and 10
        XCTAssertNil(TerminalPathOpener.extractToken(from: line, atColumn: spaceCol))
    }
}

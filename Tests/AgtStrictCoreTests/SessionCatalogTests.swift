import Foundation
import XCTest
@testable import AgtStrictCore

final class SessionCatalogTests: XCTestCase {
    func testDiscoversOnlyTopLevelUUIDTranscripts() throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let project = home.appendingPathComponent(".claude/projects/project-a", isDirectory: true)
        let subagents = project.appendingPathComponent("subagents", isDirectory: true)
        try FileManager.default.createDirectory(at: subagents, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }

        let valid = project.appendingPathComponent("123e4567-e89b-12d3-a456-426614174000.jsonl")
        let invalid = project.appendingPathComponent("not-a-session.jsonl")
        let subagent = subagents.appendingPathComponent("agent-12345678.jsonl")
        let line = #"{"type":"user","uuid":"u-1","cwd":"/work/project-a","message":{"role":"user","content":"Hello local session"}}"#
        try (line + "\n").write(to: valid, atomically: true, encoding: .utf8)
        try (line + "\n").write(to: invalid, atomically: true, encoding: .utf8)
        try (line + "\n").write(to: subagent, atomically: true, encoding: .utf8)

        let results = SessionCatalog.scan(homeDirectory: home)
        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results.first?.sessionID, "123e4567-e89b-12d3-a456-426614174000")
        XCTAssertEqual(results.first?.profileName, "claude")
    }



    func testDoesNotFollowSymlinkedProfileRoot() throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let outside = home.appendingPathComponent("outside", isDirectory: true)
        let projects = outside.appendingPathComponent("projects/project-a", isDirectory: true)
        try FileManager.default.createDirectory(at: projects, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }

        let transcript = projects.appendingPathComponent("123e4567-e89b-12d3-a456-426614174000.jsonl")
        let line = #"{"type":"user","uuid":"u-1","message":{"role":"user","content":"must not be followed"}}"#
        try (line + "\\n").write(to: transcript, atomically: true, encoding: .utf8)
        try FileManager.default.createSymbolicLink(
            at: home.appendingPathComponent(".claude", isDirectory: true),
            withDestinationURL: outside
        )

        XCTAssertTrue(SessionCatalog.scan(homeDirectory: home).isEmpty)
    }

    func testDoesNotFollowSymlinkedProjectsRoot() throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let config = home.appendingPathComponent(".claude", isDirectory: true)
        let outside = home.appendingPathComponent("outside", isDirectory: true)
        try FileManager.default.createDirectory(at: config, withIntermediateDirectories: true)
        let outsideProjects = outside.appendingPathComponent("projects/project-a", isDirectory: true)
        try FileManager.default.createDirectory(at: outsideProjects, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }

        let transcript = outsideProjects.appendingPathComponent("123e4567-e89b-12d3-a456-426614174000.jsonl")
        let line = #"{"type":"user","uuid":"u-1","message":{"role":"user","content":"must not be followed"}}"#
        try (line + "\\n").write(to: transcript, atomically: true, encoding: .utf8)
        try FileManager.default.createSymbolicLink(
            at: config.appendingPathComponent("projects", isDirectory: true),
            withDestinationURL: outside.appendingPathComponent("projects", isDirectory: true)
        )

        XCTAssertTrue(SessionCatalog.scan(homeDirectory: home).isEmpty)
    }

    func testRefreshCanReuseUnchangedSummaryCache() throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let project = home.appendingPathComponent(".claude/projects/project-a", isDirectory: true)
        try FileManager.default.createDirectory(at: project, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }

        let url = project.appendingPathComponent("123e4567-e89b-12d3-a456-426614174000.jsonl")
        let line = #"{"type":"user","uuid":"u-1","cwd":"/work/project-a","message":{"role":"user","content":"Cached summary"}}"#
        try (line + "\n").write(to: url, atomically: true, encoding: .utf8)

        let first = SessionCatalog.scan(homeDirectory: home)
        let cache = Dictionary(uniqueKeysWithValues: first.map { ($0.transcriptURL.path, $0) })
        let second = SessionCatalog.scan(homeDirectory: home, previous: cache)

        XCTAssertEqual(first, second)
    }
}

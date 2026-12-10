import Foundation
import XCTest
@testable import AgtStrictCore

final class TranscriptReaderTests: XCTestCase {
    func testReadsUserAndAssistantTextFromJSONL() throws {
        let url = try makeTranscript([
            #"{"type":"user","uuid":"u-1","timestamp":"2026-12-10T12:00:00Z","message":{"role":"user","content":"Hello Strict"}}"#,
            #"{"type":"assistant","uuid":"a-1","timestamp":"2026-12-10T12:00:02Z","message":{"role":"assistant","content":[{"type":"text","text":"Local-only answer"}]}}"#
        ])
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }

        let messages = try TranscriptReader.messages(at: url)
        XCTAssertEqual(messages.count, 2)
        XCTAssertEqual(messages[0].role, "user")
        XCTAssertEqual(messages[0].text, "Hello Strict")
        XCTAssertEqual(messages[1].role, "assistant")
        XCTAssertEqual(messages[1].text, "Local-only answer")
    }

    func testSummaryUsesTitleAndWorkingDirectory() throws {
        let url = try makeTranscript([
            #"{"type":"user","uuid":"u-1","cwd":"/work/project-alpha","timestamp":"2026-12-10T12:00:00Z","message":{"role":"user","content":"Please inspect this code"}}"#,
            #"{"type":"custom-title","customTitle":"Strict review"}"#
        ])
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }

        let summary = try XCTUnwrap(TranscriptReader.summary(
            at: url,
            profileName: "claude",
            modifiedAt: Date(timeIntervalSince1970: 100),
            fileSize: 123
        ))
        XCTAssertEqual(summary.title, "Strict review")
        XCTAssertEqual(summary.workingDirectory, "/work/project-alpha")
        XCTAssertEqual(summary.preview, "Please inspect this code")
        XCTAssertEqual(summary.profileName, "claude")
    }

    func testSkipsMetaAndToolOnlyEvents() throws {
        let url = try makeTranscript([
            #"{"type":"user","uuid":"u-1","isMeta":true,"message":{"role":"user","content":"meta prompt"}}"#,
            #"{"type":"assistant","uuid":"a-1","message":{"role":"assistant","content":[{"type":"tool_use","name":"Read"}]}}"#,
            #"{"type":"assistant","uuid":"a-2","message":{"role":"assistant","content":"Visible answer"}}"#
        ])
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }

        let messages = try TranscriptReader.messages(at: url)
        XCTAssertEqual(messages.count, 1)
        XCTAssertEqual(messages.first?.text, "Visible answer")
    }

    func testRejectsNonUUIDTranscriptNames() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent("not-a-session.jsonl")
        try #"{"type":"user","message":{"role":"user","content":"Hello"}}"#.write(to: url, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: directory) }

        let summary = try TranscriptReader.summary(at: url, profileName: "claude", modifiedAt: Date(), fileSize: 1)
        XCTAssertNil(summary)
    }

    private func makeTranscript(_ lines: [String]) throws -> URL {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent("123e4567-e89b-12d3-a456-426614174000.jsonl")
        try (lines.joined(separator: "\n") + "\n").write(to: url, atomically: true, encoding: .utf8)
        return url
    }
}

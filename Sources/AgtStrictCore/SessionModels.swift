import Foundation

public struct SessionSummary: Identifiable, Hashable, Sendable {
    public let id: String
    public let sessionID: String
    public let profileName: String
    public let title: String
    public let preview: String
    public let workingDirectory: String?
    public let modifiedAt: Date
    public let fileSize: Int64
    public let transcriptURL: URL

    public init(
        id: String,
        sessionID: String,
        profileName: String,
        title: String,
        preview: String,
        workingDirectory: String?,
        modifiedAt: Date,
        fileSize: Int64,
        transcriptURL: URL
    ) {
        self.id = id
        self.sessionID = sessionID
        self.profileName = profileName
        self.title = title
        self.preview = preview
        self.workingDirectory = workingDirectory
        self.modifiedAt = modifiedAt
        self.fileSize = fileSize
        self.transcriptURL = transcriptURL
    }
}

public struct TranscriptMessage: Identifiable, Hashable, Sendable {
    public let id: String
    public let role: String
    public let text: String
    public let timestamp: Date?
}

public enum TranscriptReader {
    private static let summaryTailBytes: UInt64 = 512 * 1024
    private static let detailTailBytes: UInt64 = 2 * 1024 * 1024

    public static func summary(
        at url: URL,
        profileName: String,
        modifiedAt: Date,
        fileSize: Int64
    ) throws -> SessionSummary? {
        let sessionID = url.deletingPathExtension().lastPathComponent
        guard isUUID(sessionID) else { return nil }

        let events = try readEvents(at: url, maxBytes: summaryTailBytes)
        var aiTitle: String?
        var customTitle: String?
        var cwd: String?
        var recentMessages: [TranscriptMessage] = []

        for event in events {
            switch event["type"] as? String {
            case "ai-title":
                aiTitle = nonEmpty(event["aiTitle"] as? String) ?? aiTitle
            case "custom-title":
                customTitle = nonEmpty(event["customTitle"] as? String) ?? customTitle
            case "user", "assistant":
                if let eventCwd = event["cwd"] as? String { cwd = eventCwd }
                if let message = decodeMessage(event) { recentMessages.append(message) }
            default:
                break
            }
        }

        let latestUserText = recentMessages.last(where: { $0.role == "user" })?.text
        let latestText = recentMessages.last?.text
        let fallback = cwd.map { URL(fileURLWithPath: $0).lastPathComponent } ?? sessionID
        let title = customTitle ?? aiTitle ?? fallback
        let preview = latestUserText ?? latestText ?? "No readable message in the recent transcript tail."

        return SessionSummary(
            id: "\(profileName)::\(sessionID)",
            sessionID: sessionID,
            profileName: profileName,
            title: title,
            preview: String(preview.prefix(500)),
            workingDirectory: cwd,
            modifiedAt: modifiedAt,
            fileSize: fileSize,
            transcriptURL: url
        )
    }

    public static func messages(at url: URL, limit: Int = 250) throws -> [TranscriptMessage] {
        let events = try readEvents(at: url, maxBytes: detailTailBytes)
        return Array(events.compactMap(decodeMessage).suffix(max(0, limit)))
    }

    private static func readEvents(at url: URL, maxBytes: UInt64) throws -> [[String: Any]] {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }

        let size = try handle.seekToEnd()
        let offset = size > maxBytes ? size - maxBytes : 0
        try handle.seek(toOffset: offset)
        var data = try handle.readToEnd() ?? Data()

        if offset > 0, let newline = data.firstIndex(of: 0x0A) {
            data = data.subdata(in: data.index(after: newline)..<data.endIndex)
        }

        return data.split(separator: 0x0A, omittingEmptySubsequences: true).compactMap { line in
            guard let object = try? JSONSerialization.jsonObject(with: Data(line)),
                  let event = object as? [String: Any] else { return nil }
            return event
        }
    }

    private static func decodeMessage(_ event: [String: Any]) -> TranscriptMessage? {
        guard let type = event["type"] as? String, type == "user" || type == "assistant" else {
            return nil
        }
        if event["isMeta"] as? Bool == true || event["isSidechain"] as? Bool == true {
            return nil
        }
        guard let message = event["message"] as? [String: Any] else { return nil }
        let role = (message["role"] as? String) ?? type
        guard role == "user" || role == "assistant",
              let content = message["content"],
              let text = extractText(content),
              !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }

        let timestamp = (event["timestamp"] as? String).flatMap(parseDate)
        let id = (event["uuid"] as? String) ?? "\(role)-\(timestamp?.timeIntervalSince1970 ?? 0)-\(text.hashValue)"
        return TranscriptMessage(id: id, role: role, text: String(text.prefix(20_000)), timestamp: timestamp)
    }

    private static func extractText(_ content: Any) -> String? {
        if let string = content as? String { return string }
        guard let blocks = content as? [[String: Any]] else { return nil }
        let parts = blocks.compactMap { block -> String? in
            guard block["type"] as? String == "text" else { return nil }
            return block["text"] as? String
        }
        return parts.isEmpty ? nil : parts.joined(separator: "\n")
    }

    private static func parseDate(_ value: String) -> Date? {
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = fractional.date(from: value) { return date }
        let standard = ISO8601DateFormatter()
        standard.formatOptions = [.withInternetDateTime]
        return standard.date(from: value)
    }

    private static func nonEmpty(_ value: String?) -> String? {
        guard let value, !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return value
    }

    private static func isUUID(_ value: String) -> Bool {
        value.count == 36 && UUID(uuidString: value) != nil
    }
}

import Foundation

@main
struct SessionCatalogCacheBenchmark {
    static func main() throws {
        let sessionCount = max(1, Int(ProcessInfo.processInfo.environment["SESSIONS"] ?? "1000") ?? 1000)
        let payloadBytes = max(1024, Int(ProcessInfo.processInfo.environment["TEXT_BYTES"] ?? "65536") ?? 65536)
        let home = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let project = home.appendingPathComponent(".claude/projects/benchmark", isDirectory: true)
        try FileManager.default.createDirectory(at: project, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }

        let payload = String(repeating: "x", count: payloadBytes)
        for _ in 0..<sessionCount {
            let sessionID = UUID().uuidString.lowercased()
            let event: [String: Any] = [
                "type": "user",
                "uuid": UUID().uuidString,
                "timestamp": "2026-12-10T12:00:00Z",
                "cwd": "/benchmark/project",
                "message": ["role": "user", "content": payload]
            ]
            let data = try JSONSerialization.data(withJSONObject: event)
            try data.write(to: project.appendingPathComponent("\(sessionID).jsonl"))
        }

        let coldStart = ContinuousClock.now
        let cold = SessionCatalog.scan(homeDirectory: home)
        let coldDuration = coldStart.duration(to: .now)
        let cache = Dictionary(uniqueKeysWithValues: cold.map { ($0.transcriptURL.path, $0) })

        let warmStart = ContinuousClock.now
        let warm = SessionCatalog.scan(homeDirectory: home, previous: cache)
        let warmDuration = warmStart.duration(to: .now)

        precondition(cold.count == sessionCount, "cold scan missed transcripts")
        precondition(warm == cold, "cached scan changed session results")

        func seconds(_ duration: Duration) -> Double {
            Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
        }
        let coldSeconds = seconds(coldDuration)
        let warmSeconds = seconds(warmDuration)
        print("sessions=\(sessionCount) payload_bytes=\(payloadBytes)")
        print(String(format: "cold_scan_s=%.4f warm_scan_s=%.4f refresh_speedup=%.2fx",
                     coldSeconds, warmSeconds, coldSeconds / max(warmSeconds, 1e-9)))
    }
}

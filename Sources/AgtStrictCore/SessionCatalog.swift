import Foundation

public enum SessionCatalog {
    private static let resourceKeys: Set<URLResourceKey> = [
        .isRegularFileKey, .isDirectoryKey, .isSymbolicLinkKey,
        .fileSizeKey, .contentModificationDateKey
    ]

    /// Read-only discovery of Claude Code transcript files. No settings, credentials,
    /// hooks, databases or other files are written or modified.
    public static func scan(homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser) -> [SessionSummary] {
        let fm = FileManager.default
        let homeNames = (try? fm.contentsOfDirectory(atPath: homeDirectory.path)) ?? []
        let profileNames = homeNames.filter { $0 == ".claude" || $0.hasPrefix(".claude-") }.sorted()
        var results: [SessionSummary] = []

        for profileName in profileNames {
            let profileRoot = homeDirectory.appendingPathComponent(profileName, isDirectory: true)
            let projectsRoot = profileRoot.appendingPathComponent("projects", isDirectory: true)
            var isDirectory: ObjCBool = false
            guard fm.fileExists(atPath: projectsRoot.path, isDirectory: &isDirectory), isDirectory.boolValue,
                  let enumerator = fm.enumerator(
                    at: projectsRoot,
                    includingPropertiesForKeys: Array(resourceKeys),
                    options: [],
                    errorHandler: { _, _ in true }
                  ) else {
                continue
            }

            for case let fileURL as URL in enumerator {
                guard let values = try? fileURL.resourceValues(forKeys: resourceKeys) else { continue }
                if values.isSymbolicLink == true {
                    enumerator.skipDescendants()
                    continue
                }
                if values.isDirectory == true, fileURL.lastPathComponent == "subagents" {
                    enumerator.skipDescendants()
                    continue
                }
                guard values.isRegularFile == true, fileURL.pathExtension == "jsonl",
                      let modified = values.contentModificationDate else {
                    continue
                }

                do {
                    if let summary = try TranscriptReader.summary(
                        at: fileURL,
                        profileName: String(profileName.dropFirst()),
                        modifiedAt: modified,
                        fileSize: Int64(values.fileSize ?? 0)
                    ) {
                        results.append(summary)
                    }
                } catch {
                    // A concurrently written or malformed transcript is skipped; scanning continues.
                    continue
                }
            }
        }

        return results.sorted { $0.modifiedAt > $1.modifiedAt }
    }
}

import SwiftUI
import AgtStrictCore

@main
struct AgentCompanionStrictApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 900, minHeight: 560)
        }
    }
}

@MainActor
final class SessionStore: ObservableObject {
    @Published private(set) var sessions: [SessionSummary] = []
    @Published private(set) var isLoading = false
    @Published private(set) var lastScanAt: Date?

    func refresh() {
        guard !isLoading else { return }
        isLoading = true
        let previous = Dictionary(uniqueKeysWithValues: sessions.map { ($0.transcriptURL.path, $0) })
        Task {
            let results = await Task.detached(priority: .utility) {
                SessionCatalog.scan(previous: previous)
            }.value
            sessions = results
            lastScanAt = Date()
            isLoading = false
        }
    }
}

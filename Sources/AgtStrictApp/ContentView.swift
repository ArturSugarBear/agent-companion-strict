import SwiftUI
import AgtStrictCore

struct ContentView: View {
    @StateObject private var store = SessionStore()
    @State private var searchText = ""
    @State private var selectedID: String?

    private var filteredSessions: [SessionSummary] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return store.sessions }
        return store.sessions.filter {
            $0.title.localizedCaseInsensitiveContains(query)
                || $0.preview.localizedCaseInsensitiveContains(query)
                || $0.profileName.localizedCaseInsensitiveContains(query)
                || ($0.workingDirectory?.localizedCaseInsensitiveContains(query) ?? false)
        }
    }

    private var selectedSession: SessionSummary? {
        guard let selectedID else { return nil }
        return store.sessions.first { $0.id == selectedID }
    }

    var body: some View {
        NavigationSplitView {
            VStack(spacing: 0) {
                HStack {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                    TextField("Search local sessions", text: $searchText)
                        .textFieldStyle(.plain)
                }
                .padding(10)
                .background(.quaternary, in: RoundedRectangle(cornerRadius: 9))
                .padding(.horizontal, 12)
                .padding(.top, 12)
                List(selection: $selectedID) {
                    ForEach(filteredSessions) { session in
                        VStack(alignment: .leading, spacing: 5) {
                            HStack {
                                Text(session.title)
                                    .font(.headline)
                                    .lineLimit(1)
                                Spacer(minLength: 4)
                                Text(session.modifiedAt, style: .relative)
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                            }
                            Text(session.preview)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                            HStack(spacing: 6) {
                                Text(session.profileName)
                                if let cwd = session.workingDirectory {
                                    Text("·")
                                    Text(URL(fileURLWithPath: cwd).lastPathComponent)
                                        .lineLimit(1)
                                }
                            }
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                        }
                        .padding(.vertical, 4)
                        .tag(session.id)
                    }
                }
                .listStyle(.sidebar)
                Divider()
                HStack {
                    Text("\(filteredSessions.count) sessions")
                    Spacer()
                    if store.isLoading {
                        ProgressView().controlSize(.small)
                    } else if let lastScanAt = store.lastScanAt {
                        Text("Scanned \(lastScanAt, style: .time)")
                    }
                    Button(action: store.refresh) {
                        Image(systemName: "arrow.clockwise")
                    }
                    .buttonStyle(.borderless)
                    .help("Refresh local sessions")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(10)
            }
            .navigationTitle("Sessions")
            .navigationSplitViewColumnWidth(min: 260, ideal: 330)
        } detail: {
            if let session = selectedSession {
                SessionDetailView(session: session)
            } else {
                ContentUnavailableView(
                    "Select a session",
                    systemImage: "text.bubble",
                    description: Text("Local Claude Code transcripts stay on this Mac.")
                )
            }
        }
        .onAppear { store.refresh() }
    }
}

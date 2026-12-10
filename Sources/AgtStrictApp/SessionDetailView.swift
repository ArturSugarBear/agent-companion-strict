import SwiftUI
import AgtStrictCore

struct SessionDetailView: View {
    let session: SessionSummary
    @State private var messages: [TranscriptMessage] = []
    @State private var isLoading = true

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Text(session.title).font(.title2.weight(.semibold))
                Text(session.workingDirectory ?? session.transcriptURL.path)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
                HStack {
                    Label(session.profileName, systemImage: "person.crop.circle")
                    Label(session.modifiedAt.formatted(date: .abbreviated, time: .shortened), systemImage: "clock")
                    Spacer()
                    Text(ByteCountFormatter.string(fromByteCount: session.fileSize, countStyle: .file))
                }
                .font(.caption)
                .foregroundStyle(.tertiary)
            }
            .padding(18)
            Divider()
            if isLoading {
                Spacer()
                ProgressView("Reading local transcript…")
                Spacer()
            } else if messages.isEmpty {
                ContentUnavailableView("No recent messages", systemImage: "text.alignleft")
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 14) {
                        ForEach(messages) { message in
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(message.role.capitalized)
                                        .font(.caption.weight(.semibold))
                                    Spacer()
                                    if let timestamp = message.timestamp {
                                        Text(timestamp, style: .time)
                                            .font(.caption2)
                                            .foregroundStyle(.tertiary)
                                    }
                                }
                                Text(message.text)
                                    .font(.system(.body, design: .monospaced))
                                    .textSelection(.enabled)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .padding(12)
                            .background(message.role == "user" ? Color.accentColor.opacity(0.08) : Color.secondary.opacity(0.07),
                                        in: RoundedRectangle(cornerRadius: 10))
                        }
                    }
                    .padding(18)
                }
            }
        }
        .task(id: session.id) {
            isLoading = true
            let url = session.transcriptURL
            let loaded = await Task.detached(priority: .userInitiated) {
                (try? TranscriptReader.messages(at: url)) ?? []
            }.value
            messages = loaded
            isLoading = false
        }
    }
}

import AgtCore
import SwiftUI
@MainActor
final class AppUpdater: ObservableObject {
    static let shared = AppUpdater()
    enum State: Equatable { case localBuild, noSpace, active(URL), failed(String) }
    @Published private(set) var state: State = .localBuild
    @Published private(set) var canCheck = false
    static var isReleaseBuild: Bool { false }
    static var versionLabel: String {
        let info = Bundle.main.infoDictionary
        let v = info?["CFBundleShortVersionString"] as? String ?? AgtIdentity.version
        guard let b = info?["CFBundleVersion"] as? String else { return v }
        return L(format: "%@ (build %@)", v, b)
    }
    private init() {}
    func use(servers: [String]) {}
    var canCheckNow: Bool { false }
    func checkForUpdates() {}
    var automaticallyChecks: Bool { get { false } set {} }
    var automaticallyInstalls: Bool { get { false } set {} }
    var lastCheck: Date? { nil }
}
struct CheckForUpdatesCommand: View { var body: some View { EmptyView() } }
struct UpdateSettings: View {
    @Environment(\.theme) private var theme
    var body: some View {
        Form {
            Section {
                LabeledContent("Installed version") { Text(AppUpdater.versionLabel).font(Typo.mono).textSelection(.enabled) }
                LabeledContent("Update policy") { Text("Manual installation only").foregroundStyle(theme.secondary) }
            } footer: {
                SettingsNote { Text("Automatic update checks and downloads are removed in STRICT_LOCAL mode.") }
            }
        }.formStyle(.grouped)
    }
}

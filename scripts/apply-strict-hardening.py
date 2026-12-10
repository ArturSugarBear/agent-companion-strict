from pathlib import Path
R = Path(__file__).resolve().parents[1]

def edit(path, old, new):
    p = R / path
    s = p.read_text()
    if old not in s:
        raise SystemExit("patch precondition failed: " + path + " / " + old[:80])
    p.write_text(s.replace(old, new, 1))

(R / "Sources/AgtCore/SecurityPolicy.swift").write_text("""import Foundation
public enum AgtSecurityPolicy {
    public static let profile = "STRICT_LOCAL"
    public static let allowOutboundHTTP = false
    public static let allowTeamNetwork = false
    public static let allowLocalMCPHTTP = false
    public static let allowClaudeOAuthQuota = false
    public static let allowAutomaticUpdates = false
    // Explicit exception: only user-triggered Claude Code CLI workflows.
    public static let allowUserInvokedClaudeCLI = true
}
""")

edit("Sources/AgtCore/Curl.swift",
"""                               timeout: TimeInterval = 30, started: ((Process) -> Void)? = nil) throws -> Response {
        let fm = FileManager.default
""",
"""                               timeout: TimeInterval = 30, started: ((Process) -> Void)? = nil) throws -> Response {
        guard AgtSecurityPolicy.allowOutboundHTTP else {
            throw NetworkError(message: "Outbound HTTP disabled by STRICT_LOCAL")
        }
        let fm = FileManager.default
""")

edit("Sources/AgtCore/Space.swift",
"""    public func call(_ method: String, _ path: String, body: [String: Any]? = nil, token: String? = nil) throws -> [String: Any] {
        guard let url = URL(string: server + path) else { throw SpaceError.invalid(L("invalid address")) }
""",
"""    public func call(_ method: String, _ path: String, body: [String: Any]? = nil, token: String? = nil) throws -> [String: Any] {
        guard AgtSecurityPolicy.allowTeamNetwork else { throw SpaceError.transport("Team networking disabled by STRICT_LOCAL") }
        guard let url = URL(string: server + path) else { throw SpaceError.invalid(L("invalid address")) }
""")

edit("Sources/AgtBus/TeamKV.swift",
"""    public static func run(_ nats: String, _ args: [String], env: [String: String] = [:], timeout: TimeInterval = 5) -> (Int32, String) {
        let p = Process()
""",
"""    public static func run(_ nats: String, _ args: [String], env: [String: String] = [:], timeout: TimeInterval = 5) -> (Int32, String) {
        guard AgtSecurityPolicy.allowTeamNetwork else { return (-1, "NATS disabled by STRICT_LOCAL") }
        let p = Process()
""")

edit("Sources/AgtBus/BusService.swift",
"""    public func start() {
        q.async { self.reconcile() }
""",
"""    public func start() {
        guard AgtSecurityPolicy.allowTeamNetwork else { return }
        q.async { self.reconcile() }
""")
edit("Sources/AgtBus/BusService.swift",
"""    private func reconcile() {
        if localEnabled() { startLocalServer() } else { stopLocalServer() }
""",
"""    private func reconcile() {
        guard AgtSecurityPolicy.allowTeamNetwork else {
            for reader in readers.values { reader.stop() }
            readers.removeAll()
            stopLocalServer()
            return
        }
        if localEnabled() { startLocalServer() } else { stopLocalServer() }
""")

edit("Sources/AgtQuota/Quota.swift",
"""    public static func lookup(configDir: String, run: (([String]) -> (Int32, String))? = nil) -> Lookup {
        let exec = run ?? { args in securityRun(args) }
""",
"""    public static func lookup(configDir: String, run: (([String]) -> (Int32, String))? = nil) -> Lookup {
        guard AgtSecurityPolicy.allowClaudeOAuthQuota else { return .absent }
        let exec = run ?? { args in securityRun(args) }
""")
edit("Sources/AgtQuota/Quota.swift",
"""    public static func fetch(token: String, timeout: Int = 20) -> Result<[QuotaWindow], Failure> {
        func quote(_ s: String) -> String { "\\"" + s.replacingOccurrences(of: "\\\\", with: "\\\\\\\\").replacingOccurrences(of: "\\"", with: "\\\\\\"") + "\\"" }
""",
"""    public static func fetch(token: String, timeout: Int = 20) -> Result<[QuotaWindow], Failure> {
        guard AgtSecurityPolicy.allowClaudeOAuthQuota else {
            return .failure(.network("Claude OAuth quota disabled by STRICT_LOCAL"))
        }
        func quote(_ s: String) -> String { "\\"" + s.replacingOccurrences(of: "\\\\", with: "\\\\\\\\").replacingOccurrences(of: "\\"", with: "\\\\\\"") + "\\"" }
""")

edit("Sources/agcod/NodeService.swift",
"""    func ensureRunning() {
        lock.withLock { wanted = true }
""",
"""    func ensureRunning() {
        guard AgtSecurityPolicy.allowTeamNetwork else {
            lock.withLock { wanted = false; lastError = "Peer networking disabled by STRICT_LOCAL" }
            return
        }
        lock.withLock { wanted = true }
""")

edit("Sources/agcod/MCPBridgeMethods.swift",
"""        var st = MCPBridgeState(setting: stored?.isOn == true ? stored : nil, stored: stored)
        defer { mcpBridgeState = st }
""",
"""        var st = MCPBridgeState(setting: stored?.isOn == true ? stored : nil, stored: stored)
        guard AgtSecurityPolicy.allowLocalMCPHTTP else {
            st.setting = nil
            st.error = "Local HTTP MCP disabled by STRICT_LOCAL"
            mcpBridgeState = st
            return st
        }
        defer { mcpBridgeState = st }
""")

edit("Sources/AgtMCPBridge/HTTPServer.swift",
"""    func start() throws {
        let fd = socket(AF_INET, SOCK_STREAM, 0)
""",
"""    func start() throws {
        guard AgtSecurityPolicy.allowLocalMCPHTTP else { throw MCPBridgeFailure("MCP HTTP listener disabled by STRICT_LOCAL") }
        let fd = socket(AF_INET, SOCK_STREAM, 0)
""")

edit("Sources/AgtMCPBridge/Relay.swift",
"""    public func run(input: FileHandle = .standardInput) async {
        for await data in Self.lines(of: input) {
""",
"""    public func run(input: FileHandle = .standardInput) async {
        guard AgtSecurityPolicy.allowLocalMCPHTTP else {
            FileHandle.standardError.write(Data("MCP HTTP relay disabled by STRICT_LOCAL\\n".utf8))
            return
        }
        for await data in Self.lines(of: input) {
""")

edit("Sources/agco/MCPRelayCommand.swift",
"""    func run() throws {
        guard let exe = command.first else { throw ValidationError(L("original command expected after --")) }
""",
"""    func run() throws {
        guard AgtSecurityPolicy.allowLocalMCPHTTP else { throw ValidationError("MCP HTTP relay disabled by STRICT_LOCAL") }
        guard let exe = command.first else { throw ValidationError(L("original command expected after --")) }
""")

updater = """import AgtCore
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
    @Environment(\\.theme) private var theme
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
"""
(R / "Sources/AgtApp/Updater.swift").write_text(updater)

p = R / "Package.swift"
s = p.read_text()
s = s.replace('        .package(url: "https://github.com/sparkle-project/Sparkle.git", from: "2.10.1"),' + chr(10), '')
s = s.replace(',' + chr(10) + '                                                         .product(name: "Sparkle", package: "Sparkle")]', ']')
if "sparkle-project/Sparkle.git" in s or 'product(name: "Sparkle"' in s: raise SystemExit("Sparkle dependency still in Package.swift")
p.write_text(s)

edit("Resources/bundle/Info.plist",
"""  <key>NSLocalNetworkUsageDescription</key>
  <string>Agent Companion looks for your team's Macs on the local network to reach them directly, without a relay.</string>
  <key>NSBonjourServices</key>
  <array><string>_agco-node._udp</string></array>
""", "")

(R / "Resources/bundle/AgentCompanion-app.entitlements").write_text("""<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>com.apple.security.automation.apple-events</key><true/>
</dict></plist>
""")

installer = r'''#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
[[ "$(uname -s)" == "Darwin" ]] || { echo "Run on macOS." >&2; exit 1; }
command -v swift >/dev/null || { echo "Swift 6 / Xcode Command Line Tools required." >&2; exit 1; }
command -v claude >/dev/null || [[ -x "$HOME/.local/bin/claude" || -x /opt/homebrew/bin/claude || -x /usr/local/bin/claude ]] || {
  echo "Claude Code CLI not found. Install Claude Code first." >&2; exit 1;
}
VERSION="$(sed -n 's/.*static let version = "\\(.*\\)".*/\\1/p' Sources/AgtCore/Paths.swift)"
BUILD="$(git rev-list --count HEAD 2>/dev/null || echo 1)"
BUNDLE_ID="app.agentcompanion"
OUT="$ROOT/build/Agent Companion.app"
DEST="$HOME/Applications/Agent Companion.app"
echo "Building STRICT_LOCAL Agent Companion $VERSION ($BUILD)"
swift build -c release --product agcod
swift build -c release --product agco
swift build -c release --product AgtApp
BIN="$(swift build -c release --show-bin-path)"
rm -rf "$OUT"
mkdir -p "$OUT/Contents/MacOS" "$OUT/Contents/Helpers" "$OUT/Contents/Library/LaunchAgents" "$OUT/Contents/Resources/Licenses"
install -m 0755 "$BIN/AgtApp" "$OUT/Contents/MacOS/AgentCompanion"
install -m 0755 "$BIN/agcod" "$OUT/Contents/Helpers/agcod"
install -m 0755 "$BIN/agco" "$OUT/Contents/Helpers/agco"
sed -e "s/__VERSION__/$VERSION/" -e "s/__BUILD__/$BUILD/" Resources/bundle/Info.plist > "$OUT/Contents/Info.plist"
cp "Resources/bundle/$BUNDLE_ID.daemon.plist" "$OUT/Contents/Library/LaunchAgents/"
cp -R Resources/bundle/fr.lproj Resources/bundle/en.lproj "$OUT/Contents/Resources/"
cp Resources/bundle/AppIcon.icns "$OUT/Contents/Resources/"
install -m 0644 THIRD_PARTY_NOTICES.md "$OUT/Contents/Resources/Licenses/"
[[ ! -f .build/checkouts/GRDB.swift/LICENSE ]] || install -m 0644 .build/checkouts/GRDB.swift/LICENSE "$OUT/Contents/Resources/Licenses/GRDB.swift-LICENSE"
[[ ! -f .build/checkouts/swift-argument-parser/LICENSE.txt ]] || install -m 0644 .build/checkouts/swift-argument-parser/LICENSE.txt "$OUT/Contents/Resources/Licenses/swift-argument-parser-LICENSE.txt"
codesign --force --options runtime --timestamp=none --entitlements Resources/bundle/AgentCompanion.entitlements --sign - "$OUT/Contents/Helpers/agco"
codesign --force --options runtime --timestamp=none --entitlements Resources/bundle/AgentCompanion.entitlements --sign - "$OUT/Contents/Helpers/agcod"
codesign --force --options runtime --timestamp=none --entitlements Resources/bundle/AgentCompanion-app.entitlements --sign - "$OUT"
codesign --verify --deep --strict "$OUT"
mkdir -p "$HOME/Applications"
rm -rf "$DEST"
ditto "$OUT" "$DEST"
mkdir -p "$HOME/.local/bin"
ln -sfn "$DEST/Contents/Helpers/agco" "$HOME/.local/bin/agco"
"$DEST/Contents/MacOS/AgentCompanion" --reregister-daemon
open "$DEST"
echo "Installed: $DEST"
echo "CLI: $HOME/.local/bin/agco"
echo "STRICT_LOCAL: Companion HTTP/team/quota/MCP/updater traffic disabled."
echo "Exception: user-invoked Claude Code CLI may contact Anthropic."
'''
(R / "scripts/install-strict.sh").write_text(installer)
(R / "scripts/install-strict.sh").chmod(0o755)

(R / "STRICT-LOCAL.md").write_text("""# STRICT_LOCAL profile

Preserves the local Agent Companion app, menu-bar UI, daemon, agco CLI, session
ingestion/search, local SQLite index and local process/session management.

Disabled: direct HTTP clients, team-space APIs, NATS/team bus, peer-to-peer node,
local HTTP MCP listener/relay, Claude OAuth Keychain lookup and undocumented quota
endpoint, Sparkle and automatic updates. Webhooks, Notion, ntfy and remote LLM HTTP
providers are blocked by the shared HTTP transport.

Explicit exception: a user-triggered Claude Code CLI operation may launch the
installed claude binary. Claude Code uses its own authenticated configuration and
may connect to Anthropic. The Companion does not read or forward its OAuth token.

Install on macOS 14+ with Swift 6 / Xcode Command Line Tools and Claude Code using
scripts/install-strict.sh. This local build is ad-hoc signed, not Developer ID signed
or notarized. Do not treat it as enterprise-approved until runtime traffic capture,
IPC review, full test validation and notarization are complete.
""")
print("STRICT_LOCAL patch applied")

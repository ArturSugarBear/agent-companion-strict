#!/usr/bin/env python3
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
def read(path): return (ROOT / path).read_text(encoding="utf-8")

policy = read("Sources/AgtCore/SecurityPolicy.swift")
required_flags = [
    'allowOutboundHTTP = false',
    'allowTeamNetwork = false',
    'allowLocalMCPHTTP = false',
    'allowLocalMCPStdio = false',
    'allowExternalPackageInstall = false',
    'allowTeamKitInstall = false',
    'allowBackgroundClaudeCLI = false',
    'allowClaudeOAuthQuota = false',
    'allowAutomaticUpdates = false',
    'allowUserInvokedClaudeCLI = true',
]
failures = [f"SecurityPolicy missing: {x}" for x in required_flags if x not in policy]

guards = {
    "Sources/AgtCore/Curl.swift": "guard AgtSecurityPolicy.allowOutboundHTTP",
    "Sources/AgtCore/Space.swift": "guard allowTeamNetwork else",
    "Sources/AgtCore/Space.swift#secrets": "guard AgtSecurityPolicy.allowTeamNetwork",
    "Sources/AgtBus/TeamKV.swift": "guard AgtSecurityPolicy.allowTeamNetwork",
    "Sources/AgtBus/BusService.swift": "guard allowTeamNetwork else { return }",
    "Sources/AgtBus/BusService.swift#send": "guard allowTeamNetwork else { throw AgtError.refused(\"Team bus disabled by STRICT_LOCAL\") }",
    "Sources/AgtBus/BusService.swift#receive": "guard allowTeamNetwork else { return false }",
    "Sources/AgtQuota/Quota.swift": "guard AgtSecurityPolicy.allowClaudeOAuthQuota",
    "Sources/agcod/NodeService.swift": "guard AgtSecurityPolicy.allowTeamNetwork",
    "Sources/agcod/MCPBridgeMethods.swift": "guard AgtSecurityPolicy.allowLocalMCPHTTP",
    "Sources/AgtMCPBridge/HTTPServer.swift": "guard AgtSecurityPolicy.allowLocalMCPHTTP",
    "Sources/AgtMCPBridge/Hub.swift": "allowLocalStdio: AgtSecurityPolicy.allowLocalMCPStdio",
    "Sources/AgtMCPBridge/StdioChild.swift": "guard allowLocalStdio else",
    "Sources/AgtMCPBridge/Relay.swift": "guard AgtSecurityPolicy.allowLocalMCPHTTP",
    "Sources/agco/MCPRelayCommand.swift": "guard AgtSecurityPolicy.allowLocalMCPHTTP",
    "Sources/agcod/SocketServer.swift": "getpeereid(cfd, &peerUID, &peerGID) == 0, peerUID == geteuid()",
    "Sources/AgtCore/KitInstaller.swift": "guard tools.allowExternalPackageInstall",
    "Sources/AgtCore/KitInstaller.swift#team-kit": "guard tools.allowTeamKitInstall",
    "Sources/AgtLLM/Engine.swift": '["manual", "cli", "retry", "export"].contains(job.trigger)',
    "Sources/AgtCore/ClaudeCLI.swift": "guard AgtSecurityPolicy.allowUserInvokedClaudeCLI, userInitiated",
    "Sources/AgtCore/ClaudeCLI.swift#nonessential": "CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC",
    "Sources/AgtCore/ClaudeCLI.swift#updates": 'DISABLE_UPDATES"] = "1"',
    "Sources/AgtCore/ClaudeCLI.swift#marketplace": "CLAUDE_CODE_DISABLE_OFFICIAL_MARKETPLACE_AUTOINSTALL",
    "Sources/AgtCore/ClaudeCLI.swift#claudeai-mcp": 'ENABLE_CLAUDEAI_MCP_SERVERS"] = "false"',
    "Sources/AgtLLM/Providers.swift": '"--safe-mode"',

    "Sources/AgtCore/SessionAsk.swift": '"--setting-sources"',

    "Sources/AgtLifecycle/Merge.swift#settings": '"--setting-sources"',

    "Tests/AgtBusTests/TeamKVIntegrationTests.swift": "AgtSecurityPolicy.allowTeamNetwork &&",

    "Tests/AgtCoreTests/SpaceIntegrationTests.swift": "AgtSecurityPolicy.allowTeamNetwork &&",

    "Sources/AgtLifecycle/Merge.swift": "userInitiated: true",
    "Sources/agcod/AskMethods.swift": "userInitiated: true",
    "Sources/AgtCore/SpaceTeam.swift": "allowTeamNetwork: AgtSecurityPolicy.allowTeamNetwork",
    "Sources/AgtMCPBridge/Bridge.swift": "allowLocalHTTP: AgtSecurityPolicy.allowLocalMCPHTTP",
    "Sources/AgtMCPBridge/Bridge.swift#stdio": "allowLocalStdio: AgtSecurityPolicy.allowLocalMCPStdio",
}
for path, needle in guards.items():
    actual_path = path.split("#", 1)[0]
    if needle not in read(actual_path):
        failures.append(f"missing fail-closed guard: {actual_path} ({needle})")

pkg = read("Package.swift")
if "sparkle-project/Sparkle" in pkg or 'product(name: "Sparkle"' in pkg:
    failures.append("Sparkle updater remains in the package graph")
if "import Sparkle" in read("Sources/AgtApp/Updater.swift"):
    failures.append("Sparkle import remains in updater")
if "disable-library-validation" in read("Resources/bundle/AgentCompanion-app.entitlements"):
    failures.append("library-validation bypass remains enabled")
info = read("Resources/bundle/Info.plist")
if "NSBonjourServices" in info or "NSLocalNetworkUsageDescription" in info:
    failures.append("local-network / Bonjour capability remains advertised")

# Reject alternate in-process networking stacks, except SpaceClient's separately guarded team transport.
import re
for source in (ROOT / "Sources").rglob("*.swift"):
    content = source.read_text(encoding="utf-8")
    # Strip line comments before checking API tokens to avoid matching documentation.
    code = "\n".join(line.split("//", 1)[0] for line in content.splitlines())
    if re.search(r"\bURLSession\s*[.(]|\bURLRequest\s*\(", code):
        if source.relative_to(ROOT).as_posix() != "Sources/AgtCore/Space.swift":
            failures.append(f"direct URLSession networking is not allowed: {source.relative_to(ROOT)}")
        elif "guard allowTeamNetwork else" not in content:
            failures.append("SpaceClient URLSession path is missing its strict policy guard")
    if re.search(r"\bNW(Connection|Listener|Browser)\b", code):
        failures.append(f"Network.framework socket use is not allowed: {source.relative_to(ROOT)}")
    if re.search(r"\\bsocket\\s*\\(\\s*AF_INET6?\\b", code):
        if source.relative_to(ROOT).as_posix() != "Sources/AgtMCPBridge/HTTPServer.swift" or "guard allowLocalHTTP else" not in content:
            failures.append(f"unapproved IP socket path: {source.relative_to(ROOT)}")

# No hosted workflow may consume runner minutes or re-import upstream over the strict patch.
workflow_dir = ROOT / ".github" / "workflows"
if workflow_dir.exists():
    for workflow in workflow_dir.glob("*"):
        if workflow.is_file():
            body = workflow.read_text(encoding="utf-8")
            if "runs-on:" in body or "git push origin HEAD:main" in body:
                failures.append(f"hosted runner / upstream overwrite workflow remains: {workflow.relative_to(ROOT)}")

if failures:
    print("STRICT_LOCAL POLICY CHECK: FAIL")
    for item in failures: print(" - " + item)
    sys.exit(1)
print("STRICT_LOCAL POLICY CHECK: PASS (static wiring only; not runtime egress proof)")

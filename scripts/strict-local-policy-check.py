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
    'allowClaudeOAuthQuota = false',
    'allowAutomaticUpdates = false',
    'allowUserInvokedClaudeCLI = true',
]
failures = [f"SecurityPolicy missing: {x}" for x in required_flags if x not in policy]

guards = {
    "Sources/AgtCore/Curl.swift": "guard AgtSecurityPolicy.allowOutboundHTTP",
    "Sources/AgtCore/Space.swift": "guard AgtSecurityPolicy.allowTeamNetwork",
    "Sources/AgtBus/TeamKV.swift": "guard AgtSecurityPolicy.allowTeamNetwork",
    "Sources/AgtBus/BusService.swift": "guard AgtSecurityPolicy.allowTeamNetwork",
    "Sources/AgtQuota/Quota.swift": "guard AgtSecurityPolicy.allowClaudeOAuthQuota",
    "Sources/agcod/NodeService.swift": "guard AgtSecurityPolicy.allowTeamNetwork",
    "Sources/agcod/MCPBridgeMethods.swift": "guard AgtSecurityPolicy.allowLocalMCPHTTP",
    "Sources/AgtMCPBridge/HTTPServer.swift": "guard AgtSecurityPolicy.allowLocalMCPHTTP",
    "Sources/AgtMCPBridge/Relay.swift": "guard AgtSecurityPolicy.allowLocalMCPHTTP",
    "Sources/agco/MCPRelayCommand.swift": "guard AgtSecurityPolicy.allowLocalMCPHTTP",
    "Sources/agcod/SocketServer.swift": "getpeereid(cfd, &peerUID, &peerGID) == 0, peerUID == geteuid()",
}
for path, needle in guards.items():
    if needle not in read(path):
        failures.append(f"missing fail-closed guard: {path}")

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

if failures:
    print("STRICT_LOCAL POLICY CHECK: FAIL")
    for item in failures: print(" - " + item)
    sys.exit(1)
print("STRICT_LOCAL POLICY CHECK: PASS (static wiring only; not runtime egress proof)")

#!/usr/bin/env python3
"""Fail-closed first-pass gate for Agent Companion Strict.

This gate is an indicator scanner, not a complete SAST tool or runtime proof.
It deliberately fails until the upstream source tree has been imported and
all prohibited capabilities have been removed from the Strict build graph.
"""
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
SOURCES = ROOT / "Sources"
PACKAGE = ROOT / "Package.swift"
ENTITLEMENTS = ROOT / "Resources" / "bundle" / "AgentCompanion-app.entitlements"

if not SOURCES.is_dir() or not PACKAGE.is_file():
    print("STRICT ZERO-EGRESS: BLOCKED — upstream source tree is not imported.")
    sys.exit(2)

RULES = {
    "OAuth quota endpoint": ("api.anthropic.com/api/oauth/usage", "Claude Code-credentials"),
    "External HTTP clients": ("URLSession", "/usr/bin/curl"),
    "Updater framework": ("import Sparkle", "SPUStandardUpdaterController"),
    "Network listeners": ("NWListener", "socket(AF_INET", "listen("),
    "P2P / relay": ("libp2p", "relay.agentcompanion.app", "NodeService"),
    "NATS bus": ("nats-server", "NATS"),
    "MCP HTTP bridge": ("AgtMCPBridge", "GCDWebServer"),
}
findings = []
for path in SOURCES.rglob("*"):
    if not path.is_file() or path.suffix not in {".swift", ".go", ".m", ".mm"}:
        continue
    content = path.read_text(encoding="utf-8", errors="replace")
    for category, needles in RULES.items():
        for needle in needles:
            if needle in content:
                findings.append((path.relative_to(ROOT).as_posix(), category, needle))

package = PACKAGE.read_text(encoding="utf-8")
for needle, category in (
    ("Sparkle", "Sparkle package dependency"),
    ("AgtQuota", "Quota target in build graph"),
    ("AgtMCPBridge", "MCP bridge target in build graph"),
    ("AgtBus", "Bus target in build graph"),
):
    if needle in package:
        findings.append(("Package.swift", category, needle))

if ENTITLEMENTS.exists() and "disable-library-validation" in ENTITLEMENTS.read_text(encoding="utf-8"):
    findings.append((ENTITLEMENTS.relative_to(ROOT).as_posix(),
                     "Library-validation bypass", "disable-library-validation"))

if findings:
    print(f"STRICT ZERO-EGRESS: FAIL ({len(findings)} indicators)")
    for file, category, needle in findings:
        print(f"{file}: [{category}] {needle}")
    print("Indicators require manual reachability review; this is not a vulnerability count.")
    sys.exit(1)

print("STRICT ZERO-EGRESS: STATIC INDICATORS CLEAR.")
print("This is not runtime proof. Complete macOS DNS/socket/process capture before release.")

#!/usr/bin/env python3
"""Fail-closed static gate for the actual Agent Companion Strict build graph.

Legacy upstream source is retained for audit/reference, but must never be linked
into the Strict products. This gate scans only the Strict targets and verifies
that Package.swift has no external package dependencies or legacy targets.
"""
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
PACKAGE = ROOT / "Package.swift"
STRICT_DIRS = [ROOT / "Sources" / "AgtStrictCore", ROOT / "Sources" / "AgtStrictApp"]
FORBIDDEN = {
    "HTTP/network clients": ("URLSession", "URLRequest", "NWConnection", "NWListener",
                             "http://", "https://", "URLSession.shared"),
    "Process execution": ("Process()", "Process(", "/usr/bin/curl", "/usr/bin/security"),
    "Credential APIs": ("SecItemCopyMatching", "Claude Code-credentials", "api.anthropic.com/api/oauth/usage"),
    "Network stacks/listeners": ("socket(AF_INET", "socket(AF_INET6", "listen(",
                                  "NWBrowser", "Network.framework"),
    "Remote integrations": ("Sparkle", "libp2p", "nats-server", "AgtMCPBridge",
                            "OpenRouter", "api.anthropic.com"),
}

errors = []
if not PACKAGE.is_file():
    errors.append("Package.swift is missing")
else:
    package = PACKAGE.read_text(encoding="utf-8")
    if ".package(" in package:
        errors.append("Strict package must not declare external package dependencies")
    for required in ('name: "AgtStrictCore"', 'name: "AgtStrictApp"', 'name: "AgtStrictCoreTests"'):
        if required not in package:
            errors.append(f"Required Strict target missing: {required}")
    for legacy in ('name: "AgtApp"', 'name: "agco"', 'name: "agcod"', 'name: "AgtLLM"',
                   'name: "AgtQuota"', 'name: "AgtBus"', 'name: "AgtMCPBridge"',
                   'name: "AgtInterop"', 'name: "AgtDest"', 'name: "AgtTools"'):
        if legacy in package:
            errors.append(f"Legacy upstream target still in build graph: {legacy}")

scanned = 0
for directory in STRICT_DIRS:
    if not directory.is_dir():
        errors.append(f"Strict source directory missing: {directory.relative_to(ROOT)}")
        continue
    for path in directory.rglob("*.swift"):
        scanned += 1
        source = path.read_text(encoding="utf-8", errors="replace")
        for category, needles in FORBIDDEN.items():
            for needle in needles:
                if needle in source:
                    errors.append(f"{path.relative_to(ROOT)}: [{category}] {needle}")

if errors:
    print(f"STRICT ZERO-EGRESS: FAIL ({len(errors)} findings; scanned {scanned} Strict source files)")
    for error in errors:
        print(error)
    sys.exit(1)

print(f"STRICT ZERO-EGRESS: STATIC PASS ({scanned} Strict source files; no external dependencies)")
print("Scope: declared Strict build graph only. Runtime macOS zero-egress proof is still required.")

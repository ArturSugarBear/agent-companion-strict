# Agent Companion Strict

A security-reduced, local-first macOS session browser based on the Agent Companion upstream project.

**Security target:** Strict Zero-Egress.  
**Current status:** A minimal standalone Strict app and isolated Swift package are implemented. Validation is running; this is not yet a release or approved for company-managed devices.

## Source provenance

- Upstream: https://github.com/Insourcia/agent-companion
- Imported commit: `e490d89107db78cd0986337c2d4dc99f6aea63a2`
- The imported upstream code is retained for audit/reference. It is not part of the Strict build graph.

## Strict build architecture

The root `Package.swift` declares only:
- `AgtStrictCore` – local transcript discovery and bounded JSONL parsing.
- `AgtStrictApp` – native SwiftUI session browser and transcript detail.
- `AgtStrictCoreTests` – parser tests.

The Strict package has **no third-party Swift package dependencies**. It does not compile the upstream app, daemon, CLI, quota, LLM, bus, P2P, MCP or updater targets.

The app:
- Reads `~/.claude/projects` and `~/.claude-*/projects`.
- Skips symlinks and subagent folders.
- Reads bounded tails of transcript files for summaries and detail.
- Does not write to transcripts, install hooks, read Keychain credentials, launch child processes or open network listeners.

## Engineering and validation

- [Strict Zero-Egress policy](docs/STRICT-ZERO-EGRESS.md)
- [Initial upstream audit](docs/INITIAL-AUDIT.md)
- [Implementation status](docs/STRICT-IMPLEMENTATION-STATUS.md)
- Static gate: `scripts/strict-zero-egress-gate.py`
- Reproducible benchmark: `benchmarks/profile-membership.swift`
- Benchmark baseline: `benchmarks/BASELINE-2026-12-10.md`

## Release rule

The static gate is necessary but not sufficient. Do not call this release-ready until macOS parser tests and app build pass, the final bundle is signed/notarized, and runtime capture proves zero DNS/network traffic from the app and its descendants.

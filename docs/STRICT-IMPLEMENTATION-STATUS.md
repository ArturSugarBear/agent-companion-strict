# Strict Implementation Status

## Implemented on `strict/phase-0-engineering-baseline`

- Pinned upstream snapshot imported from `e490d89107db78cd0986337c2d4dc99f6aea63a2`.
- Strict package manifest now declares only `AgtStrictCore`, `AgtStrictApp` and `AgtStrictCoreTests`.
- Strict app has no third-party Swift package dependencies.
- Local read-only Claude Code session discovery scans `~/.claude/projects` and `~/.claude-*/projects`.
- Transcript parsing reads bounded file tails, ignores symlinks and subagent folders, and does not write to source transcripts.
- Standalone SwiftUI session browser, local search and transcript detail view added.
- Parser and catalog-discovery tests added, including subagent exclusion and in-memory refresh-cache coverage.
- Session refresh reuses summaries when transcript path, profile, file size and modification time are unchanged; no cache is persisted to disk.
- Cold-versus-cached discovery benchmark added for a synthetic local transcript corpus.
- Static gate scans only the declared Strict source targets and checks for forbidden networking, credential and process APIs.
- macOS validation workflow added for parser tests, app build and the reproducible membership benchmark.

## Deliberately not included in the Strict build graph

The imported upstream targets for quota, remote LLM, team bus, P2P, MCP HTTP, updater, daemon and CLI are not declared in the new `Package.swift`. Their source remains in the repository as upstream audit/reference material and is not compiled into the Strict products.

## Not yet proven

- The macOS validation workflow has not yet been observed completing successfully.
- No macOS runtime packet capture has yet proved zero DNS/network traffic.
- No app bundle signing or notarization has been performed.
- No independent security review has been performed.
- The legacy source remains in the repository and must not be built using the original upstream manifest.

## Release decision

**Not release-ready.** Do not install on a company-managed Mac until macOS build/tests pass, the app is signed/notarized, and runtime zero-egress tests are completed.

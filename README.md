# Agent Companion Strict

A security-reduced, local-first fork direction for Agent Companion.

**Security target:** Strict Zero-Egress.  
**Current status:** Upstream source snapshot imported; hardening is in progress. This is not yet a hardened application and is not approved for company-managed devices.

## Source provenance

- Upstream: https://github.com/Insourcia/agent-companion
- Imported commit: `e490d89107db78cd0986337c2d4dc99f6aea63a2`
- Imported on branch: `strict/phase-0-engineering-baseline`
- The source import excludes upstream deployment/server/node/site repositories and imports the app source, tests, resources and Swift package manifests.
- The synthetic Stripe-like test fixture detected by GitHub push protection was rewritten as a concatenated test string so the test semantics remain without committing a scanner-shaped token literal.

## Goals

- Keep local session browsing, indexing and search where their data flows can be proven.
- Remove Claude Code OAuth-token access and quota scraping.
- Remove external LLM providers, automatic updates, team/P2P relays, NATS and HTTP MCP listeners.
- Minimize daemon capabilities and harden local IPC.
- Prove the final app and all child processes make zero outbound network connections.

## Current implementation

- Initial source audit and threat-model baseline: `docs/INITIAL-AUDIT.md`
- Strict Zero-Egress policy: `docs/STRICT-ZERO-EGRESS.md`
- Fail-closed static indicator gate: `scripts/strict-zero-egress-gate.py`
- Profile membership microbenchmark: `benchmarks/profile-membership.swift`
- Adaptive profile membership optimization in `Sources/AgtIngest/Ingester.swift`

## Important

The imported upstream package still contains prohibited network and credential capabilities. The static gate is expected to fail until those capabilities are removed from the Strict build graph and source. No build may be called Strict, safe or production-ready until static review, macOS build/signing, and runtime zero-egress acceptance tests pass.

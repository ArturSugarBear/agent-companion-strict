# Agent Companion Strict

A security-reduced, local-first fork direction for Agent Companion.

**Security target:** Strict Zero-Egress.  
**Current status:** Bootstrap repository only — not yet a hardened application and not approved for company-managed devices.

## Goals

- Keep local session browsing, indexing and search where their data flows can be proven.
- Remove Claude Code OAuth-token access and quota scraping.
- Remove external LLM providers, automatic updates, team/P2P relays, NATS and HTTP MCP listeners.
- Minimize daemon capabilities and harden local IPC.
- Prove the final app and all child processes make zero outbound network connections.

## Repository status

This repository is currently a documentation and engineering baseline. The upstream source tree has **not** yet been imported. No production code has been security-hardened in this repository yet.

See:
- [Strict Zero-Egress policy](docs/STRICT-ZERO-EGRESS.md)
- [Initial source audit](docs/INITIAL-AUDIT.md)
- [Performance validation plan](docs/PERFORMANCE.md)

## Release rule

No build may be called Strict, safe or production-ready until static review, macOS build/signing, and runtime zero-egress acceptance tests pass.
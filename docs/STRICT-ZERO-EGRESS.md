# Strict Zero-Egress Policy

## Objective

Agent Companion and every process it starts must operate without outbound network communication. This is a deny-by-default policy, not a user-facing preference toggle.

## Allowed capabilities

- Local UI and local session browsing.
- Local indexing and SQLite storage, limited to data required by the UI.
- A local Unix-domain socket only if required, protected by restrictive filesystem permissions and peer/process authorization.
- Explicitly initiated local actions using fixed executable paths and validated argument schemas.

## Prohibited capabilities

- Outbound DNS, HTTP(S), TCP, UDP, WebSocket, QUIC, WebRTC, libp2p, NATS, relay or other network traffic initiated by the app or descendants.
- Claude Code OAuth credential lookup, token copying, quota endpoints or token forwarding.
- Remote LLM providers, including Anthropic API, OpenRouter and configurable OpenAI-compatible endpoints.
- Automatic update checks, Sparkle and background downloads.
- Team-space, peer sync, relay, Notion, webhooks, ntfy and remote MCP.
- Local TCP/UDP listeners, including localhost HTTP listeners, unless separately justified and explicitly approved. Default: remove.
- Automatic shell-hook installation or settings mutation.
- Commands derived from transcript text, remote messages or untrusted configuration.

## Process boundary

The policy covers Agent Companion and all child processes it launches. If the user independently launches Claude Code, that separate program may communicate with Anthropic under its own configuration. That does not count as Agent Companion being offline.

## Required proof before release

1. Static search and review of all networking, credential, process-launch and persistence paths.
2. macOS build and signed app bundle inspection.
3. Runtime capture covering DNS, IPv4, IPv6, loopback and child processes.
4. Zero outbound connections during launch, indexing, search, idle and shutdown scenarios.
5. No Claude Code OAuth Keychain access.
6. No updater, node, NATS or MCP listener started.
7. Documented test logs, build provenance and artifact hashes.

## Release status

This policy is a target specification. It is not evidence that the current application meets it.
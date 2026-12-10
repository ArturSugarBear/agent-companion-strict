# STRICT_LOCAL profile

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

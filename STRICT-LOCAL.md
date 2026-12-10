# STRICT_LOCAL profile

Preserves the local Agent Companion app, menu-bar UI, daemon, agco CLI, session
ingestion/search, local SQLite index and local process/session management.

Disabled: direct HTTP clients, team-space APIs, NATS/team bus, peer-to-peer node,
local HTTP MCP listener/relay, Claude OAuth Keychain lookup and undocumented quota
endpoint, Sparkle and automatic updates. Webhooks, Notion, ntfy and remote LLM HTTP
providers are blocked by the shared HTTP transport.

Explicit exception: a user-triggered Claude Code CLI operation may launch the
installed claude binary. Claude Code uses its own authenticated configuration and
may connect to Anthropic for the requested model response. The Companion does not
read or forward its OAuth token. The subprocess disables nonessential traffic,
telemetry, error reporting, all updates, official marketplace auto-install and
claude.ai MCP server fetching; it also starts with no user/project setting sources,
no MCP configuration and no built-in tools. Some Claude Code features that require
feature-flag fetching are therefore unavailable.

Install on macOS 14+ with Swift 6 / Xcode Command Line Tools and Claude Code using
scripts/install-strict.sh. This local build is ad-hoc signed, not Developer ID signed
or notarized. Do not treat it as enterprise-approved until runtime traffic capture,
IPC review, full test validation and notarization are complete.


## Build without hosted CI runners

No GitHub-hosted runner is required. The target Mac is the build and test machine:
- The installer first runs the static policy gate.
- It runs the complete Swift test suite with `swift test -c release`.
- Only after tests pass does it build the daemon, CLI and macOS app in release mode.
- It verifies the ad-hoc app signature, preserves any previous app installation as a timestamped backup, installs to `~/Applications`, registers the daemon and opens the app.

Run from a clone:

```bash
bash scripts/install-strict.sh
```

The installer fetches Swift package dependencies on first use. That bootstrap traffic is separate from runtime behavior: after installation, the Companion's own HTTP clients and integrations are fail-closed by STRICT_LOCAL. The explicitly user-invoked Claude Code CLI remains the documented network exception.

A green local test run is required before calling the build verified. This repository does not currently have a hosted macOS build result; removing the hosted workflow avoids depending on exhausted runner minutes, but does not substitute for running the installer on a Mac.


## IPC trust boundary

The daemon validates the connecting Unix-domain socket peer UID with the kernel's
`getpeereid` API and accepts only the current effective user. The socket remains
inside the mode-0700 application-support directory and is chmod 0600. This does
not isolate mutually untrusted processes running as the same macOS user: same-user
processes remain inside the local trust boundary and require OS account separation
for stronger isolation.


## Additional process restrictions

STRICT_LOCAL also refuses local stdio MCP child processes, team-kit plugin
operations and external package installation through `npx skills`. The LLM
engine refuses the Claude CLI provider for background-triggered jobs; manual
and explicitly invoked Claude Code CLI workflows remain the exception. This
prevents scheduled/background work from silently using the user's Anthropic
session. Direct local HTTP MCP and remote/team services remain disabled.

The local policy checker scans the Swift sources for alternate URLSession and
Network.framework networking paths, verifies the explicit process guards, and
fails if a hosted runner or upstream-overwrite workflow is present. It is a
static regression gate, not a substitute for macOS runtime capture or a formal
security audit.


## Release and security evidence status

- The source repository is currently public. Do not commit proprietary source, internal project data, or credentials until the repository owner changes its visibility to private. The strict runtime profile does not change GitHub repository visibility.
- The complete Swift test suite has not yet been executed on macOS in this environment. The installer will stop before installation if any test fails.
- Runtime packet capture proving zero Companion-originated egress has not yet been performed. Static policy checks are regression checks, not packet-level proof.
- The daemon accepts same-effective-UID clients. This protects against other OS users, not malicious processes running as the same user.
- The app is ad-hoc signed and not notarized. It is not yet an enterprise-approved build.
- No end-to-end 100x performance result is claimed. The profile-membership microbenchmark is an isolated operation only.

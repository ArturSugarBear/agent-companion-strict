# Initial Upstream Security Audit

## Scope and limitations

The uploaded `agent-companion-main.zip` was statically inspected as the source basis for this project. The archive contained 540 entries, including 342 Swift files, 45 Go files and 18 shell scripts. The archive did not include Git metadata, so its exact source commit cannot be proven from the ZIP.

This was an initial source review, not a complete line-by-line audit, independent penetration test, macOS runtime test or security certification. No code hardening has yet been completed in this repository.

## Findings

| ID | Severity | Finding | Required treatment |
|---|---|---|---|
| AC-S01 | Critical | Quota integration reads Claude Code OAuth credentials from Keychain and sends them to an Anthropic usage endpoint. The missing setting defaults to enabled. | Remove the quota feature, credential lookup and endpoint implementation from Strict. |
| AC-S02 | High | External LLM providers include Anthropic, OpenRouter and configurable OpenAI-compatible endpoints. | Exclude remote providers and provider-secret handling. |
| AC-S03 | High | Sparkle updater can make outbound feed and package requests. | Remove Sparkle, updater code and feed metadata. |
| AC-S04 | High | Team-space, peer sync, relay and libp2p components create network capability. | Exclude team, peer, relay and node components. |
| AC-S05 | High | Optional NATS bus and bundled NATS binaries create local network services; documented listener is unauthenticated on loopback. | Remove NATS bus and bundled binaries. |
| AC-S06 | High | MCP bridge opens a local HTTP listener. | Remove HTTP bridge from Strict. |
| AC-S07 | High | Daemon Unix socket uses restrictive mode but does not authenticate the connecting process; some methods can launch binaries. | Add peer authorization, narrow RPC allowlist, strict schemas and process-launch review. |
| AC-S08 | High | Main app enables `com.apple.security.cs.disable-library-validation`. | Remove unnecessary entitlement after updater removal; verify hardened runtime. |
| AC-S09 | High | Build scripts fetch external artifacts and assemble network-capable components. | Create a minimal offline-capable build pipeline with pinned inputs and SBOM. |
| AC-S10 | High | App code launches child processes, including `claude`, `security` and `curl`; quota code can install hooks and mutate Claude settings. | Remove quota/keychain integrations and automatic hook installation; allow only reviewed local actions. |
| AC-S11 | Medium/High | Same-user processes may access session files and login Keychain under the documented trust model. | Minimize stored data, harden permissions and document residual same-user risk. |
| AC-S12 | Medium/High | No independent audit or Developer ID notarization was documented. | Require independent review, signed/notarized release and artifact provenance. |

## Source locations identified

- `Sources/AgtQuota/Quota.swift`
- `Sources/AgtLLM/Providers.swift`
- `Sources/AgtApp/Updater.swift`
- `Sources/AgtMCPBridge/HTTPServer.swift`
- `Sources/agcod/SocketServer.swift`
- `Resources/bundle/AgentCompanion-app.entitlements`
- `scripts/build-app.sh`
- `scripts/package-release.sh`
- `scripts/fetch-nats.sh`
- `Sources/AgtCore/PeerTeamSync.swift`
- `Sources/AgtBus/BusService.swift`
- `Sources/agcod/NodeService.swift`

## Current decision

The inspected upstream source is **NO-GO** for a company-managed Mac under Strict Zero-Egress. The findings above are the initial audit baseline. Each finding must be closed by code change and verification, not by documentation or a disabled UI setting alone.
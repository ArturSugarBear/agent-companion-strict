# STRICT_LOCAL macOS acceptance run

Run on the actual target Mac after installing the app:

```bash
bash scripts/strict-macos-acceptance.sh
```

The acceptance script:
1. checks macOS 14+, Swift 6, the installed app signature and required tools;
2. runs the static STRICT_LOCAL regression gate;
3. runs the complete release Swift test suite;
4. records process/socket snapshots while capturing IP headers on the default
   network interface during a user-controlled observation window.

Before starting the observation window, close unrelated applications. Exercise
only local Agent Companion features and do not invoke Claude Code CLI during this
Companion-only capture. A separately invoked Claude Code CLI process is the
documented network exception and should be tested in a separate observation.

Evidence is written to a timestamped directory under the user's home directory.
The pcap is local and is not uploaded. Even with a short packet snap length, the
capture contains network metadata (addresses, ports and timing); protect it as
sensitive operational data.

## Pass/fail interpretation

- Static gate failure: FAIL.
- Any Swift test failure: FAIL; the script stops.
- App signature verification failure: FAIL.
- Any unexplained remote socket owned by Agent Companion, agcod or agco, or any
  unexplained outbound destination during the isolated observation: FAIL pending
  investigation.
- A capture with no attributable Companion egress is supporting evidence only.
  It is not a formal proof of zero egress: packet capture is interface-wide and
  process attribution requires correlation with the socket snapshots.
- Claude Code CLI network activity must be evaluated separately as the explicit
  user-invoked Anthropic exception.

This script does not notarize the app, perform an independent penetration test,
or establish enterprise approval. Do not use the build with confidential company
data until the repository is private, all local checks pass, the capture has been
reviewed, and the IPC/security review is complete.

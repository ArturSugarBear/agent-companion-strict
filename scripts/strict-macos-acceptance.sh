#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

fail() { echo "STRICT_LOCAL ACCEPTANCE: BLOCKED — $*" >&2; exit 1; }
[[ "$(uname -s)" == "Darwin" ]] || fail "run this on the target Mac."
MACOS_VERSION="$(sw_vers -productVersion)"
MACOS_MAJOR="${MACOS_VERSION%%.*}"
(( MACOS_MAJOR >= 14 )) || fail "macOS 14 or newer required."
command -v python3 >/dev/null || fail "python3 is required."
command -v swift >/dev/null || fail "Swift 6 / Xcode Command Line Tools required."
command -v tcpdump >/dev/null || fail "tcpdump is required."
command -v lsof >/dev/null || fail "lsof is required."
command -v codesign >/dev/null || fail "codesign is required."

SWIFT_VERSION="$(swift --version 2>&1 | head -n 1)"
[[ "$SWIFT_VERSION" =~ (Apple\ Swift\ version\ 6|Swift\ version\ 6) ]] || fail "Swift 6 required; found: $SWIFT_VERSION"

APP="$HOME/Applications/Agent Companion.app"
[[ -d "$APP" ]] || fail "install the app first with: bash scripts/install-strict.sh"
codesign --verify --deep --strict "$APP" || fail "installed app signature verification failed."

STAMP="$(date +%Y%m%d-%H%M%S)"
OUT="$HOME/strict-local-acceptance-$STAMP"
mkdir -p "$OUT"
echo "Evidence directory: $OUT"
echo "macOS: $MACOS_VERSION" | tee "$OUT/environment.txt"
echo "$SWIFT_VERSION" | tee -a "$OUT/environment.txt"
git rev-parse HEAD 2>/dev/null | tee -a "$OUT/environment.txt" || true
codesign -dv --verbose=4 "$APP" 2> "$OUT/codesign.txt"

echo
echo "1/4 Static strict-policy regression gate"
python3 scripts/strict-local-policy-check.py | tee "$OUT/policy-check.txt"

echo
echo "2/4 Full Swift test suite (release configuration)"
set -o pipefail
swift test -c release 2>&1 | tee "$OUT/swift-test.log"

echo
echo "3/4 Confirm the installed app and daemon processes"
pgrep -fl 'AgentCompanion|agcod|agco' | tee "$OUT/processes-before-capture.txt" || true

IFACE="$(route -n get default 2>/dev/null | awk '/interface:/{print $2; exit}')"
[[ -n "$IFACE" ]] || fail "could not determine the default network interface."
echo "Capture interface: $IFACE" | tee -a "$OUT/environment.txt"

cat <<'NOTICE'
4/4 Runtime traffic observation

This captures IP headers on the default network interface with a short snap length.
The capture can still reveal destination IPs, ports and timing. It is stored locally
in the evidence directory and is NOT uploaded. Close unrelated apps first to reduce
background noise. Keep this terminal open while exercising Agent Companion.

Exercise local workflows only:
- open/search local sessions
- use local process/session controls
- leave the menu-bar app and daemon running
Do NOT invoke Claude Code CLI during this strict Companion-only observation.
If you separately test a user-invoked Claude CLI workflow, record it as the
documented Anthropic-network exception; do not mix it into this capture.
Press ENTER when the observation window is complete.
NOTICE

sudo -v
sudo sh -c 'echo $$ > "$1"; exec tcpdump -i "$2" -nn -s 128 -U -w "$3" "ip or ip6"' sh "$OUT/tcpdump.pid" "$IFACE" "$OUT/network.pcap" >"$OUT/tcpdump.log" 2>&1 &
SUDO_PID=$!
for _ in 1 2 3 4 5; do
  [[ -s "$OUT/tcpdump.pid" ]] && break
  sleep 1
done
[[ -s "$OUT/tcpdump.pid" ]] || { cat "$OUT/tcpdump.log" >&2 || true; fail "tcpdump did not start successfully."; }
CAPTURE_PID="$(cat "$OUT/tcpdump.pid")"
if ! sudo kill -0 "$CAPTURE_PID" 2>/dev/null; then
  cat "$OUT/tcpdump.log" >&2 || true
  fail "tcpdump exited during startup."
fi
cleanup() {
  sudo kill -INT "$CAPTURE_PID" 2>/dev/null || true
  wait "$SUDO_PID" 2>/dev/null || true
}
trap cleanup EXIT INT TERM

while true; do
  if IFS= read -r -t 2 _; then break; fi
  {
    printf '\n--- %s ---\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    lsof -nP -i 2>/dev/null | awk 'NR==1 || /AgentCompanion|agcod|agco|claude/'
  } >> "$OUT/process-sockets.log"
done

cleanup
trap - EXIT INT TERM
sudo chown "$(id -u):$(id -g)" "$OUT/network.pcap" 2>/dev/null || true
tcpdump -nn -r "$OUT/network.pcap" > "$OUT/network-summary.txt" 2>&1 || true
shasum -a 256 "$OUT/network.pcap" > "$OUT/network.pcap.sha256"
echo
echo "ACCEPTANCE EVIDENCE COLLECTED: $OUT"
echo "This is an observation bundle, NOT an automatic zero-egress verdict."
echo "Review network-summary.txt alongside process-sockets.log."
echo "Any unexplained Companion-owned remote socket or destination is a FAIL."
echo "A clean capture still does not replace independent security review."

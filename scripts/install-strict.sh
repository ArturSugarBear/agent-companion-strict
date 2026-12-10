#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
[[ "$(uname -s)" == "Darwin" ]] || { echo "Run on macOS." >&2; exit 1; }
MACOS_MAJOR="$(sw_vers -productVersion | cut -d. -f1)"
(( MACOS_MAJOR >= 14 )) || { echo "macOS 14 (Sonoma) or newer is required." >&2; exit 1; }
command -v swift >/dev/null || { echo "Swift 6 / Xcode Command Line Tools required." >&2; exit 1; }
xcode-select -p >/dev/null 2>&1 || { echo "Install Xcode Command Line Tools: xcode-select --install" >&2; exit 1; }
SWIFT_VERSION="$(swift --version 2>&1 | head -n 1)"
[[ "$SWIFT_VERSION" =~ (Apple\ Swift\ version\ 6|Swift\ version\ 6) ]] || {
  echo "Swift 6 is required; found: $SWIFT_VERSION" >&2; exit 1;
}
command -v claude >/dev/null || [[ -x "$HOME/.local/bin/claude" || -x /opt/homebrew/bin/claude || -x /usr/local/bin/claude ]] || {
  echo "Claude Code CLI not found. Install Claude Code first." >&2; exit 1;
}
VERSION="$(sed -n 's/.*static let version = "\(.*\)".*/\1/p' Sources/AgtCore/Paths.swift)"
BUILD="$(git rev-list --count HEAD 2>/dev/null || echo 1)"
BUNDLE_ID="app.agentcompanion"
OUT="$ROOT/build/Agent Companion.app"
DEST="$HOME/Applications/Agent Companion.app"
echo "Building STRICT_LOCAL Agent Companion $VERSION ($BUILD)"
python3 scripts/strict-local-policy-check.py
echo "Running complete Swift test suite on this Mac..."
swift test -c release
echo "Swift tests passed; building release binaries..."
swift build -c release --product agcod
swift build -c release --product agco
swift build -c release --product AgtApp
BIN="$(swift build -c release --show-bin-path)"
rm -rf "$OUT"
mkdir -p "$OUT/Contents/MacOS" "$OUT/Contents/Helpers" "$OUT/Contents/Library/LaunchAgents" "$OUT/Contents/Resources/Licenses"
install -m 0755 "$BIN/AgtApp" "$OUT/Contents/MacOS/AgentCompanion"
install -m 0755 "$BIN/agcod" "$OUT/Contents/Helpers/agcod"
install -m 0755 "$BIN/agco" "$OUT/Contents/Helpers/agco"
sed -e "s/__VERSION__/$VERSION/" -e "s/__BUILD__/$BUILD/" Resources/bundle/Info.plist > "$OUT/Contents/Info.plist"
cp "Resources/bundle/$BUNDLE_ID.daemon.plist" "$OUT/Contents/Library/LaunchAgents/"
cp -R Resources/bundle/fr.lproj Resources/bundle/en.lproj "$OUT/Contents/Resources/"
cp Resources/bundle/AppIcon.icns "$OUT/Contents/Resources/"
install -m 0644 THIRD_PARTY_NOTICES.md "$OUT/Contents/Resources/Licenses/"
[[ ! -f .build/checkouts/GRDB.swift/LICENSE ]] || install -m 0644 .build/checkouts/GRDB.swift/LICENSE "$OUT/Contents/Resources/Licenses/GRDB.swift-LICENSE"
[[ ! -f .build/checkouts/swift-argument-parser/LICENSE.txt ]] || install -m 0644 .build/checkouts/swift-argument-parser/LICENSE.txt "$OUT/Contents/Resources/Licenses/swift-argument-parser-LICENSE.txt"
codesign --force --options runtime --timestamp=none --entitlements Resources/bundle/AgentCompanion.entitlements --sign - "$OUT/Contents/Helpers/agco"
codesign --force --options runtime --timestamp=none --entitlements Resources/bundle/AgentCompanion.entitlements --sign - "$OUT/Contents/Helpers/agcod"
codesign --force --options runtime --timestamp=none --entitlements Resources/bundle/AgentCompanion-app.entitlements --sign - "$OUT"
codesign --verify --deep --strict "$OUT"
mkdir -p "$HOME/Applications"
if [[ -d "$DEST" ]]; then
  BACKUP="$HOME/Applications/Agent Companion.backup.$(date +%Y%m%d%H%M%S).app"
  echo "Preserving previous installation at: $BACKUP"
  mv "$DEST" "$BACKUP"
fi
ditto "$OUT" "$DEST"
mkdir -p "$HOME/.local/bin"
ln -sfn "$DEST/Contents/Helpers/agco" "$HOME/.local/bin/agco"
"$DEST/Contents/MacOS/AgentCompanion" --reregister-daemon
open "$DEST"
echo "Installed: $DEST"
echo "Tests: PASS (swift test -c release)"
echo "CLI: $HOME/.local/bin/agco"
echo "STRICT_LOCAL: Companion HTTP/team/quota/MCP/updater traffic disabled."
echo "Exception: user-invoked Claude Code CLI may contact Anthropic."

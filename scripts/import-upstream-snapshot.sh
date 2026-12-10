#!/usr/bin/env bash
set -euo pipefail

# Reproducible source import. This copies source/build inputs only; it does not
# claim they are Strict-safe. The imported source must pass the hardening gate.
UPSTREAM_URL="https://github.com/Insourcia/agent-companion.git"
UPSTREAM_COMMIT="e490d89107db78cd0986337c2d4dc99f6aea63a2"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

git -C "$TMP" init -q upstream
git -C "$TMP/upstream" remote add origin "$UPSTREAM_URL"
git -C "$TMP/upstream" fetch --depth=1 origin "$UPSTREAM_COMMIT"
ACTUAL="$(git -C "$TMP/upstream" rev-parse FETCH_HEAD)"
if [[ "$ACTUAL" != "$UPSTREAM_COMMIT" ]]; then
  echo "Refusing unexpected upstream revision: $ACTUAL" >&2
  exit 1
fi
git -C "$TMP/upstream" checkout --detach -q "$ACTUAL"

cd "$ROOT"
for path in Sources Tests Resources; do
  rm -rf "$path"
  cp -R "$TMP/upstream/$path" "$path"
done
cp "$TMP/upstream/Package.swift" "$ROOT/Package.swift"
cp "$TMP/upstream/Package.resolved" "$ROOT/Package.resolved"
cp "$TMP/upstream/LICENSE" "$ROOT/LICENSE"
printf '%s\n' "$UPSTREAM_COMMIT" > "$ROOT/UPSTREAM-COMMIT.txt"

echo "Imported source snapshot $UPSTREAM_COMMIT."
echo "This is an upstream baseline only; do not build/install as Strict yet."

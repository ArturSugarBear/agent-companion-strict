#!/bin/bash
set -euo pipefail
# Compatibility entry point: all local builds must use the hardened Strict installer.
exec "$(dirname "$0")/install-strict.sh" "$@"

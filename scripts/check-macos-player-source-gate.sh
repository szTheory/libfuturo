#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
PYTHON3="$(command -v python3 || true)"
[[ -n "$PYTHON3" && -x "$PYTHON3" ]] || {
  printf '%s\n' 'macos_player_source_gate: Python 3 is unavailable result=fail' >&2
  exit 1
}

case "${1:-}" in
  --controls)
    [[ $# -eq 1 ]] || { printf '%s\n' 'usage: check-macos-player-source-gate.sh [--controls]' >&2; exit 2; }
    exec "$PYTHON3" "$ROOT_DIR/scripts/record-macos-player-release-evidence.py" --gate-controls
    ;;
  "")
    exec "$PYTHON3" "$ROOT_DIR/scripts/record-macos-player-release-evidence.py" --source-gate
    ;;
  *)
    printf '%s\n' 'usage: check-macos-player-source-gate.sh [--controls]' >&2
    exit 2
    ;;
esac

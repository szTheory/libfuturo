#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Fast window-only gate: verify and stage the pinned payload, guard the
# electron/ sources, assemble the fused scratch bundle and run only the
# window stage. The window stage opens one visible window, so run it once per
# invocation and never in a loop.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
readonly ROOT_DIR
readonly PAYLOAD_DEST="$ROOT_DIR/.local/phase25/payload/player"
readonly BUNDLE_BINARY="$ROOT_DIR/.local/phase25/bundle/LibFuturo Desktop.app/Contents/MacOS/Electron"

die() { printf 'error: %s\n' "$1" >&2; exit 1; }

"$ROOT_DIR/scripts/verify-desktop-payload.sh"
"$ROOT_DIR/scripts/check-desktop-sources.sh"
"$ROOT_DIR/scripts/stage-desktop-payload.sh" --dest "$PAYLOAD_DEST"

node "$ROOT_DIR/tests/desktop/gate/harness.mjs" --window-only

# No --gate Electron process may survive the run. Scope the pattern to the
# scratch bundle so an unrelated Electron app can never match.
SURVIVORS="$(pgrep -f "$BUNDLE_BINARY --gate" || true)"
if [[ -n "$SURVIVORS" ]]; then
  printf 'error: surviving --gate Electron processes: %s\n' "$SURVIVORS" >&2
  # shellcheck disable=SC2086  # split the pid list
  kill -TERM $SURVIVORS 2>/dev/null || true
  sleep 1
  REMAIN="$(pgrep -f "$BUNDLE_BINARY --gate" || true)"
  if [[ -n "$REMAIN" ]]; then
    # shellcheck disable=SC2086  # split the pid list
    kill -KILL $REMAIN 2>/dev/null || true
  fi
  exit 1
fi

printf 'Window gate passed: receipt at .local/phase26/window-receipt.json\n'

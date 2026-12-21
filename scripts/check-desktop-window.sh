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

die() { printf 'error: %s\n' "$1" >&2; exit 1; }

"$ROOT_DIR/scripts/verify-desktop-payload.sh"
"$ROOT_DIR/scripts/check-desktop-sources.sh"
"$ROOT_DIR/scripts/stage-desktop-payload.sh" --dest "$PAYLOAD_DEST"

node "$ROOT_DIR/tests/desktop/gate/harness.mjs" --window-only

printf 'Window gate passed: receipt at .local/phase26/window-receipt.json\n'

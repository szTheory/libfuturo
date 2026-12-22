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

# shellcheck source=scripts/lib/desktop-gate-sweep.sh
source "$ROOT_DIR/scripts/lib/desktop-gate-sweep.sh"

die() { printf 'error: %s\n' "$1" >&2; exit 1; }

"$ROOT_DIR/scripts/verify-desktop-payload.sh"
"$ROOT_DIR/scripts/check-desktop-sources.sh"
"$ROOT_DIR/scripts/stage-desktop-payload.sh" --dest "$PAYLOAD_DEST"

# The survivor sweep is unconditional: a failing harness must not skip it,
# because that is the path where a leaked --gate Electron process is most
# likely. Scope the pattern to the scratch bundle so an unrelated Electron app
# can never match.
# Fast gate: the hidden lifecycle stage (WIN-07 About/notices), the hidden
# open stage (OPEN-01 File > Open Game…), the hidden argv stage (OPEN-04
# command line), the hidden launch stage (OPEN-02/OPEN-03 open-file and second
# instance), then the window stage, whose one visible fullscreen transition
# stays last and once.
run_gate_then_sweep "$BUNDLE_BINARY --gate" node "$ROOT_DIR/tests/desktop/gate/harness.mjs" --all

printf 'Window gate passed: receipts at .local/phase27/lifecycle-receipt.json, .local/phase28/open-receipt.json, .local/phase28/argv-file-receipt.json, .local/phase28/argv-space-receipt.json, .local/phase28/launch-receipt.json and .local/phase26/window-receipt.json\n'

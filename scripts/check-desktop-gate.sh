#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Canonical local gate entry: verify the payload, stage it, assemble a fused
# scratch Electron bundle, run the boot once, assert the receipt, and guard the
# electron/ sources against forbidden renderer/network constructs.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
readonly ROOT_DIR
readonly PAYLOAD_DEST="$ROOT_DIR/.local/phase25/payload/player"
readonly BUNDLE_BINARY="$ROOT_DIR/.local/phase25/bundle/LibFuturo Desktop.app/Contents/MacOS/Electron"

# shellcheck source=scripts/lib/desktop-gate-sweep.sh
source "$ROOT_DIR/scripts/lib/desktop-gate-sweep.sh"

die() { printf 'error: %s\n' "$1" >&2; exit 1; }

[[ -d "$ROOT_DIR/electron" ]] || die "electron/ is missing"

# The shipped payload must be untouched on every gate run. A clean checkout has
# no archive; verify must persist the download it makes so staging reuses it.
# The version is single-sourced in verify-desktop-payload.sh (PINNED_VERSION);
# derive the archive path from it so a version bump cannot leave a stale literal.
readonly VERIFY_SCRIPT="$ROOT_DIR/scripts/verify-desktop-payload.sh"
PINNED_VERSION="$(sed -n 's/^readonly PINNED_VERSION="\([^"]*\)"$/\1/p' "$VERIFY_SCRIPT" | head -n1)"
[[ -n "$PINNED_VERSION" ]] || die "could not read PINNED_VERSION from ${VERIFY_SCRIPT#"$ROOT_DIR"/}"
readonly DEFAULT_ARCHIVE="$ROOT_DIR/build/browser-player/libfuturo-browser-player-v${PINNED_VERSION}.zip"
HAD_ARCHIVE=0
[[ -f "$DEFAULT_ARCHIVE" ]] && HAD_ARCHIVE=1
"$ROOT_DIR/scripts/verify-desktop-payload.sh"
if [[ "$HAD_ARCHIVE" -eq 0 ]]; then
  [[ -f "$DEFAULT_ARCHIVE" ]] \
    || die "verify did not persist the downloaded archive; clean-checkout staging is broken"
fi

# Static guard: the main process must not reach for a renderer/network escape.
# One shared definition lives in check-desktop-sources.sh so both gates agree.
"$ROOT_DIR/scripts/check-desktop-sources.sh"

# Stage the pinned archive under the ignored scratch directory.
"$ROOT_DIR/scripts/stage-desktop-payload.sh" --dest "$PAYLOAD_DEST"

# Assemble the fused scratch bundle, boot the real folder once, assert. The
# survivor sweep is unconditional: a failing harness must not skip it, because
# that is the path where a leaked --gate Electron process is most likely.
# The capabilities suite runs here only; --all never runs it.
run_gate_then_sweep "$BUNDLE_BINARY --gate" node "$ROOT_DIR/tests/desktop/gate/harness.mjs"

# Phase 27/28: the hidden lifecycle (WIN-07), open (OPEN-01), argv (OPEN-04)
# and launch (OPEN-02/OPEN-03) stages, then the window stage, assembled once;
# the one visible fullscreen transition stays last.
run_gate_then_sweep "$BUNDLE_BINARY --gate" node "$ROOT_DIR/tests/desktop/gate/harness.mjs" --all

printf 'Desktop gate passed: receipts at .local/phase25/receipt.json, .local/phase27/lifecycle-receipt.json, .local/phase28/open-receipt.json, .local/phase28/argv-file-receipt.json, .local/phase28/argv-space-receipt.json, .local/phase28/launch-receipt.json and .local/phase26/window-receipt.json\n'

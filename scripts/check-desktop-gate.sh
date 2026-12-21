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

die() { printf 'error: %s\n' "$1" >&2; exit 1; }

[[ -d "$ROOT_DIR/electron" ]] || die "electron/ is missing"

# The shipped payload must be untouched on every gate run. A clean checkout has
# no archive; verify must persist the download it makes so staging reuses it.
# The version is single-sourced in verify-desktop-payload.sh (PINNED_VERSION);
# derive the archive path from it so a version bump cannot leave a stale literal.
readonly VERIFY_SCRIPT="$ROOT_DIR/scripts/verify-desktop-payload.sh"
PINNED_VERSION="$(sed -n 's/^readonly PINNED_VERSION="\([^"]*\)"$/\1/p' "$VERIFY_SCRIPT" | head -n1)"
[[ -n "$PINNED_VERSION" ]] || die "could not read PINNED_VERSION from $VERIFY_SCRIPT"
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

# Assemble the fused scratch bundle, boot the real folder once, assert.
node "$ROOT_DIR/tests/desktop/gate/harness.mjs"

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

printf 'Desktop gate passed: receipt at .local/phase25/receipt.json\n'

#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Canonical local gate entry: verify the payload, stage it, assemble a fused
# scratch Electron bundle, run the boot once, assert the receipt, and guard the
# electron/ sources against forbidden renderer/network constructs.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
readonly ROOT_DIR
readonly PAYLOAD_DEST="$ROOT_DIR/.local/phase25/payload/player"
readonly ELECTRON_DIR="$ROOT_DIR/electron"
readonly FORBIDDEN='webSecurity[[:space:]]*:[[:space:]]*false|bypassCSP|loadFile\(|loadURL\(["'"'"']file:|--allow-file-access-from-files|file://|createServer|\.listen\('

die() { printf 'error: %s\n' "$1" >&2; exit 1; }

[[ -d "$ELECTRON_DIR" ]] || die "electron/ is missing"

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
if grep -REn "$FORBIDDEN" "$ELECTRON_DIR"; then
  die "electron/ contains a forbidden renderer or network construct"
fi

# Stage the pinned archive under the ignored scratch directory.
"$ROOT_DIR/scripts/stage-desktop-payload.sh" --dest "$PAYLOAD_DEST"

# Assemble the fused scratch bundle, boot the real folder once, assert.
node "$ROOT_DIR/tests/desktop/gate/harness.mjs"

printf 'Desktop gate passed: receipt at .local/phase25/receipt.json\n'

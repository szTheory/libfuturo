#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Prove scripts/stage-desktop-payload.sh is self-sufficient on a clean checkout.
# The script is run from a scratch root that has no build/ archive, so it must
# download and verify the published v0.7.1 asset before extracting. Requires
# network. Never touches the real build/browser-player tree.
set -euo pipefail

SOURCE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
SCRATCH="$(mktemp -d "${TMPDIR:-/tmp}/libfuturo-clean-stage.XXXXXX")"
cleanup() { rm -rf "$SCRATCH"; }
trap cleanup EXIT

mkdir -p "$SCRATCH/scripts"
cp "$SOURCE_DIR/stage-desktop-payload.sh" "$SCRATCH/scripts/stage-desktop-payload.sh"
cp "$SOURCE_DIR/verify-desktop-payload.sh" "$SCRATCH/scripts/verify-desktop-payload.sh"
# The staging scripts resolve the archive helper from their own root, so the
# scratch root needs its own copy beside them.
cp "$SOURCE_DIR/desktop-archive.mjs" "$SCRATCH/scripts/desktop-archive.mjs"

ARCHIVE="$SCRATCH/build/browser-player/libfuturo-browser-player-v0.7.1.zip"
if [[ -e "$ARCHIVE" ]]; then
  printf 'error: the scratch root already contains the archive\n' >&2
  exit 1
fi

# No --archive: the default is absent, so staging must download and verify it.
"$SCRATCH/scripts/stage-desktop-payload.sh" --dest "$SCRATCH/.local/payload/player"

MANIFEST="$SCRATCH/.local/payload/player/manifest.json"
[[ -f "$MANIFEST" ]] || { printf 'error: staging produced no manifest\n' >&2; exit 1; }
node -e '
  const manifest = require(process.argv[1]);
  if (manifest.moduleVersion !== "0.7.1") {
    console.error(`unexpected moduleVersion ${manifest.moduleVersion}`);
    process.exit(1);
  }
' "$MANIFEST"

printf 'Clean-checkout staging passed: the payload was downloaded, verified and staged\n'

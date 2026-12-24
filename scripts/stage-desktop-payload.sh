#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Stage the published v0.7.0 browser-player archive as the desktop payload.
# Verifies the pinned archive SHA-256 and every manifest digest before the tree
# is used, extracts into a fresh temp directory, and only moves the verified
# tree into place. Never writes into build/browser-player and never rebuilds.
#
#   scripts/stage-desktop-payload.sh --dest <dir> [--archive <zip>] [--sha256 <hex>]
#
# The default archive is build/browser-player/libfuturo-browser-player-v0.7.0.zip
# and the default digest is the published v0.7.0 asset. When the default archive
# is absent (a clean checkout) the published asset is downloaded to a temp file
# and verified before extraction, so the gate is self-contained.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
readonly ROOT_DIR
readonly PINNED_SHA256="326ea7eb224c863180997f10d0b8f6dc45e67e4f3fbe1031bf8256b6348abd9a"
readonly PINNED_VERSION="0.7.2"
readonly RELEASE_URL="https://github.com/szTheory/libfuturo/releases/download/v${PINNED_VERSION}/libfuturo-browser-player-v${PINNED_VERSION}.zip"

ARCHIVE="$ROOT_DIR/build/browser-player/libfuturo-browser-player-v${PINNED_VERSION}.zip"
EXPLICIT_ARCHIVE=0
DEST=""
SHA256="$PINNED_SHA256"

usage() {
  printf '%s\n' 'Usage: scripts/stage-desktop-payload.sh --dest <dir> [--archive <zip>] [--sha256 <hex>]' >&2
}

die() { printf 'error: %s\n' "$1" >&2; exit 1; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    --archive)
      [[ $# -ge 2 ]] || { usage; exit 2; }
      ARCHIVE="$2"; EXPLICIT_ARCHIVE=1; shift 2 ;;
    --dest)
      [[ $# -ge 2 ]] || { usage; exit 2; }
      DEST="$2"; shift 2 ;;
    --sha256)
      [[ $# -ge 2 ]] || { usage; exit 2; }
      SHA256="$2"; shift 2 ;;
    *)
      usage; exit 2 ;;
  esac
done
[[ -n "$DEST" ]] || { usage; exit 2; }

# Refuse dangerous --dest targets before any destructive operation. The
# destination must resolve under the checkout's .local/ scratch root, so a typo
# such as --dest / or --dest <checkout> cannot delete the filesystem or sources.
DEST="${DEST%/}"
[[ -n "$DEST" && "$DEST" != "/" ]] || die "--dest must not be empty or /"
DEST_PARENT="$(dirname "$DEST")"
mkdir -p "$DEST_PARENT"
DEST_PARENT="$(cd "$DEST_PARENT" && pwd -P)"
DEST="$DEST_PARENT/$(basename "$DEST")"
case "$DEST" in
  "$ROOT_DIR"/.local/*) : ;;
  *) die "--dest must be under $ROOT_DIR/.local/ (got $DEST)" ;;
esac

STAGE=""
DOWNLOADED=""
cleanup() {
  if [[ -n "$STAGE" ]]; then rm -rf "$STAGE"; fi
  if [[ -n "$DOWNLOADED" ]]; then rm -f "$DOWNLOADED"; fi
}
trap cleanup EXIT

# One cross-platform helper for hashing and zip extraction: the Windows runner
# has no Git Bash `unzip` or `shasum`, and this script runs there too.
sha256_of() { node "$ROOT_DIR/scripts/desktop-archive.mjs" sha256 "$1"; }

# Self-sufficient on a clean checkout: download the published asset when the
# default archive is absent. An explicit --archive that is missing is an error.
if [[ ! -f "$ARCHIVE" ]]; then
  if [[ "$EXPLICIT_ARCHIVE" -eq 1 ]]; then
    die "the given archive is missing: $ARCHIVE"
  fi
  DOWNLOADED="$(mktemp "${TMPDIR:-/tmp}/libfuturo-payload.XXXXXX")"
  curl -fsSL --retry 3 --proto '=https' -o "$DOWNLOADED" "$RELEASE_URL" \
    || die "could not download the published v${PINNED_VERSION} archive"
  ARCHIVE="$DOWNLOADED"
fi
ACTUAL="$(sha256_of "$ARCHIVE")"
[[ "$ACTUAL" = "$SHA256" ]] || die "the archive SHA-256 does not match the pin"

STAGE="$(mktemp -d "$DEST_PARENT/.stage.XXXXXX")"
node "$ROOT_DIR/scripts/desktop-archive.mjs" extract "$ARCHIVE" "$STAGE"

node - "$STAGE" "$PINNED_VERSION" <<'NODE'
"use strict";
const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");
const [stage, expectedVersion] = process.argv.slice(2);
const manifest = JSON.parse(fs.readFileSync(path.join(stage, "manifest.json"), "utf8"));
if (manifest.moduleVersion !== expectedVersion) {
  process.stderr.write(`manifest moduleVersion ${manifest.moduleVersion} is not ${expectedVersion}\n`);
  process.exit(1);
}
const expected = ["manifest.json", ...manifest.files.map(file => file.name)].sort();
const actual = fs.readdirSync(stage).sort();
if (JSON.stringify(actual) !== JSON.stringify(expected)) {
  process.stderr.write("the staged entries do not match the manifest\n");
  process.exit(1);
}
for (const file of manifest.files) {
  const digest = crypto.createHash("sha256").update(fs.readFileSync(path.join(stage, file.name))).digest("hex");
  if (digest !== file.sha256) {
    process.stderr.write(`digest mismatch: ${file.name}\n`);
    process.exit(1);
  }
  if (typeof file.bytes === "number" && fs.statSync(path.join(stage, file.name)).size !== file.bytes) {
    process.stderr.write(`size mismatch: ${file.name}\n`);
    process.exit(1);
  }
}
NODE

rm -rf "$DEST"
mv "$STAGE" "$DEST"
STAGE=""
printf 'Staged payload at %s\n' "$DEST"

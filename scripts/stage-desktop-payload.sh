#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Stage the published v0.6.1 browser-player archive as the desktop payload.
# Verifies the pinned archive SHA-256 and every manifest digest before the tree
# is used, extracts into a fresh temp directory, and only moves the verified
# tree into place. Never writes into build/browser-player.
#
#   scripts/stage-desktop-payload.sh --dest <dir> [--archive <zip>] [--sha256 <hex>]
#
# The default archive is build/browser-player/libfuturo-browser-player-v0.6.1.zip
# and the default digest is the published v0.6.1 asset.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
readonly ROOT_DIR
readonly PINNED_SHA256="e4c687cb2eda3854b12fc9bc131160a7c939b5ec1c0d0dd6e36843553e42fdce"
readonly PINNED_VERSION="0.6.1"

ARCHIVE="$ROOT_DIR/build/browser-player/libfuturo-browser-player-v0.6.1.zip"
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
      ARCHIVE="$2"; shift 2 ;;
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

STAGE=""
cleanup() { if [[ -n "$STAGE" ]]; then rm -rf "$STAGE"; fi; }
trap cleanup EXIT

sha256_of() { shasum -a 256 "$1" | awk '{print $1}'; }

[[ -f "$ARCHIVE" ]] || die "the pinned archive is missing; expected build/browser-player/libfuturo-browser-player-v0.6.1.zip"
ACTUAL="$(sha256_of "$ARCHIVE")"
[[ "$ACTUAL" = "$SHA256" ]] || die "the archive SHA-256 does not match the pin"

DEST_PARENT="$(dirname "$DEST")"
mkdir -p "$DEST_PARENT"
STAGE="$(mktemp -d "$DEST_PARENT/.stage.XXXXXX")"
unzip -q "$ARCHIVE" -d "$STAGE"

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

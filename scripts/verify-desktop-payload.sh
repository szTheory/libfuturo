#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# No-Electron payload check: the pinned archive, every manifest digest, the
# module version, the 12 shipped sources byte-identical to dist, and an
# unchanged player folder. Safe to run in CI without installing Electron.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
readonly ROOT_DIR
readonly PINNED_SHA256="e4c687cb2eda3854b12fc9bc131160a7c939b5ec1c0d0dd6e36843553e42fdce"
readonly PINNED_VERSION="0.6.1"
readonly ARCHIVE="$ROOT_DIR/build/browser-player/libfuturo-browser-player-v0.6.1.zip"
readonly DIST="$ROOT_DIR/build/browser-player/dist"
readonly SOURCE="$ROOT_DIR/examples/browser-player"

die() { printf 'error: %s\n' "$1" >&2; exit 1; }
sha256_of() { shasum -a 256 "$1" | awk '{print $1}'; }

EXTRACT=""
cleanup() { if [[ -n "$EXTRACT" ]]; then rm -rf "$EXTRACT"; fi; }
trap cleanup EXIT

[[ -f "$ARCHIVE" ]] || die "the pinned archive is missing; expected build/browser-player/libfuturo-browser-player-v0.6.1.zip"
ACTUAL="$(sha256_of "$ARCHIVE")"
[[ "$ACTUAL" = "$PINNED_SHA256" ]] || die "the archive SHA-256 does not match the pin"

EXTRACT="$(mktemp -d "${TMPDIR:-/tmp}/libfuturo-payload-check.XXXXXX")"
unzip -q "$ARCHIVE" -d "$EXTRACT"

node - "$EXTRACT" "$PINNED_VERSION" <<'NODE'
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
  process.stderr.write("the archive entries do not match the manifest\n");
  process.exit(1);
}
for (const file of manifest.files) {
  const digest = crypto.createHash("sha256").update(fs.readFileSync(path.join(stage, file.name))).digest("hex");
  if (digest !== file.sha256) {
    process.stderr.write(`archive digest mismatch: ${file.name}\n`);
    process.exit(1);
  }
}
NODE

# The release folder must be exactly the archive the project published.
for name in \
  libfuturo-player.mjs audio-worklet.mjs page.mjs index.html \
  core-worker.mjs core-protocol.mjs worker-host.mjs in-process-host.mjs \
  pacing.mjs saves.mjs boot.mjs player.css; do
  cmp -s "$SOURCE/$name" "$DIST/$name" \
    || die "examples/browser-player/$name differs from build/browser-player/dist/$name"
  cmp -s "$EXTRACT/$name" "$DIST/$name" \
    || die "the archive's $name differs from build/browser-player/dist/$name"
done

CHANGED="$(git -C "$ROOT_DIR" status --porcelain -- examples/browser-player build/browser-player/dist)"
[[ -z "$CHANGED" ]] || die "the player folder changed: $CHANGED"

printf 'Payload verified: v%s archive, manifest digests, and an unchanged player folder\n' "$PINNED_VERSION"

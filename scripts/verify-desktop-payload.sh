#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# No-Electron payload check: the pinned archive, every manifest digest, the
# module version, the shipped sources byte-identical to the archive, and an
# unchanged player folder. Downloads the published archive only when the default
# archive is absent, persisting it so staging reuses it (a clean checkout works
# end to end).
#
#   scripts/verify-desktop-payload.sh [--archive <zip>] [--archive-only]
#
# --archive-only checks the pinned archive and manifest digests but skips the
# source byte-compare and the clean-tree check. CI and packaging use it because
# the desktop pipeline consumes the published pin, not the current browser-host
# sources; the full check is a release-time invariant.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
readonly ROOT_DIR
readonly PINNED_SHA256="e4c687cb2eda3854b12fc9bc131160a7c939b5ec1c0d0dd6e36843553e42fdce"
readonly PINNED_VERSION="0.6.1"
readonly RELEASE_URL="https://github.com/szTheory/libfuturo/releases/download/v${PINNED_VERSION}/libfuturo-browser-player-v${PINNED_VERSION}.zip"
readonly DEFAULT_ARCHIVE="$ROOT_DIR/build/browser-player/libfuturo-browser-player-v${PINNED_VERSION}.zip"
readonly DIST="$ROOT_DIR/build/browser-player/dist"
readonly SOURCE="$ROOT_DIR/examples/browser-player"

usage() {
  printf '%s\n' 'Usage: scripts/verify-desktop-payload.sh [--archive <zip>] [--archive-only]' >&2
}

die() { printf 'error: %s\n' "$1" >&2; exit 1; }
# One cross-platform helper for hashing and zip extraction: the Windows runner
# has no Git Bash `unzip` or `shasum`, and this script runs there too.
sha256_of() { node "$ROOT_DIR/scripts/desktop-archive.mjs" sha256 "$1"; }

ARCHIVE="$DEFAULT_ARCHIVE"
EXPLICIT_ARCHIVE=0
ARCHIVE_ONLY=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --archive)
      [[ $# -ge 2 ]] || { usage; exit 2; }
      ARCHIVE="$2"; EXPLICIT_ARCHIVE=1; shift 2 ;;
    --archive-only)
      ARCHIVE_ONLY=1; shift ;;
    *)
      usage; exit 2 ;;
  esac
done

DOWNLOADED=""
EXTRACT=""
cleanup() {
  if [[ -n "$DOWNLOADED" ]]; then rm -f "$DOWNLOADED"; fi
  if [[ -n "$EXTRACT" ]]; then rm -rf "$EXTRACT"; fi
}
trap cleanup EXIT

# Download only when the default archive is absent, persisting it so the next
# staging step reuses it. An explicit --archive that is missing is an error.
if [[ ! -f "$ARCHIVE" ]]; then
  if [[ "$EXPLICIT_ARCHIVE" -eq 1 ]]; then
    die "the given archive is missing: $ARCHIVE"
  fi
  mkdir -p "$(dirname "$DEFAULT_ARCHIVE")"
  DOWNLOADED="$DEFAULT_ARCHIVE"
  curl -fsSL --retry 3 --proto '=https' -o "$DOWNLOADED" "$RELEASE_URL" \
    || die "could not download the published v${PINNED_VERSION} archive"
  ARCHIVE="$DOWNLOADED"
fi

ACTUAL="$(sha256_of "$ARCHIVE")"
if [[ "$ACTUAL" != "$PINNED_SHA256" ]]; then
  [[ -n "$DOWNLOADED" ]] && rm -f "$DOWNLOADED"
  die "the archive SHA-256 does not match the pin"
fi
# Keep the verified download so stage-desktop-payload.sh can reuse it.
DOWNLOADED=""

EXTRACT="$(mktemp -d "${TMPDIR:-/tmp}/libfuturo-payload-check.XXXXXX")"
node "$ROOT_DIR/scripts/desktop-archive.mjs" extract "$ARCHIVE" "$EXTRACT"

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

# The archive must be exactly the shipped sources. When the build tree exists,
# it is compared too; CI has no build tree, so the tracked sources are the check.
# This is a release-time invariant, so --archive-only skips it: a legitimate
# browser-host edit must not turn the desktop pipeline red before the pin moves.
if [[ "$ARCHIVE_ONLY" -eq 0 ]]; then
  readonly SHIPPED=(
    libfuturo-player.mjs audio-worklet.mjs page.mjs index.html
    core-worker.mjs core-protocol.mjs worker-host.mjs in-process-host.mjs
    pacing.mjs saves.mjs boot.mjs player.css
  )
  if [[ -d "$DIST" ]]; then
    for name in "${SHIPPED[@]}"; do
      cmp -s "$SOURCE/$name" "$DIST/$name" \
        || die "examples/browser-player/$name differs from build/browser-player/dist/$name"
      cmp -s "$EXTRACT/$name" "$DIST/$name" \
        || die "the archive's $name differs from build/browser-player/dist/$name"
    done
  else
    for name in "${SHIPPED[@]}"; do
      cmp -s "$EXTRACT/$name" "$SOURCE/$name" \
        || die "the archive's $name differs from examples/browser-player/$name"
    done
  fi

  CHANGED="$(git -C "$ROOT_DIR" status --porcelain -- examples/browser-player build/browser-player/dist)"
  [[ -z "$CHANGED" ]] || die "the player folder changed: $CHANGED"
fi

if [[ "$ARCHIVE_ONLY" -eq 1 ]]; then
  printf 'Payload verified: v%s archive and manifest digests (archive-only)\n' "$PINNED_VERSION"
else
  printf 'Payload verified: v%s archive, manifest digests, and an unchanged player folder\n' "$PINNED_VERSION"
fi

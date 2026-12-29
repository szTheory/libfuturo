#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Archive the built browser release folder deterministically and record its
# identity (D-04, D-17). The archive is build/browser-player/dist as built: the
# manifest carries every file digest, and NOTICE.md and LICENSE keep their real
# names (a copyDigested output would rename them).
#
#   scripts/release-browser-player.sh           write the archive and the record
#   scripts/release-browser-player.sh --check   also prove two runs are byte-identical
#
# Needs: scripts/play-web.sh --build-only, Node, zip and unzip. The record goes
# to ignored .local/phase24/release.json. Nothing here prints a cartridge path or
# an absolute home path.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
readonly ROOT_DIR
readonly WORK_DIR="$ROOT_DIR/build/browser-player"
readonly DIST="$WORK_DIR/dist"
readonly RECORD_DIR="$ROOT_DIR/.local/phase24"
readonly RECORD="$RECORD_DIR/release.json"

usage() {
  printf '%s\n' 'Usage: scripts/release-browser-player.sh [--check]' >&2
}

MODE=write
if [[ $# -gt 1 ]]; then usage; exit 2; fi
case "${1:-}" in
  '') ;;
  --check) MODE=check ;;
  *) usage; exit 2 ;;
esac
readonly MODE

die() { printf 'error: %s\n' "$1" >&2; exit 1; }

STAGE=""
EXTRACT=""
cleanup() {
  if [[ -n "$STAGE" ]]; then rm -rf "$STAGE"; fi
  if [[ -n "$EXTRACT" ]]; then rm -rf "$EXTRACT"; fi
}
trap cleanup EXIT

sha256_of() { shasum -a 256 "$1" | awk '{print $1}'; }

# The artifact must not be older than the source. This is the same byte
# comparison tests/latency/measure.mjs uses, over every shipped source file this
# phase can change.
check_dist() {
  [[ -f "$DIST/manifest.json" ]] \
    || die "build/browser-player/dist is missing; run scripts/play-web.sh --build-only first"
  local name
  for name in \
    libfuturo-player.mjs audio-worklet.mjs page.mjs index.html \
    home.mjs locale.mjs icons.mjs recents.mjs states.mjs core-worker.mjs core-protocol.mjs worker-host.mjs in-process-host.mjs \
    pacing.mjs saves.mjs boot.mjs player.css hosted.html hosted.mjs hosted.css; do
    if ! cmp -s "$ROOT_DIR/examples/browser-player/$name" "$DIST/$name"; then
      die "build/browser-player/dist is stale or missing ($name); run scripts/play-web.sh --build-only first"
    fi
  done
  [[ -f "$DIST/libfuturo-a7800.wasm" && -f "$DIST/libfuturo-nes.wasm" \
    && -f "$DIST/libfuturo-ngpc.wasm" && -f "$DIST/libfuturo-gb.wasm" \
    && -f "$DIST/libfuturo-sms.wasm" && -f "$DIST/libfuturo-pce.wasm" && -f "$DIST/libfuturo-md.wasm" && -f "$DIST/libfuturo-ws.wasm" ]] \
    || die "build/browser-player/dist is missing a core wasm; run scripts/play-web.sh --build-only first"
}

manifest_version() {
  node -p 'JSON.parse(require("fs").readFileSync(process.argv[1], "utf8")).moduleVersion' \
    "$DIST/manifest.json"
}

# Copy dist to a fresh staging directory, normalize every mtime, and zip the
# sorted file list. `-X` drops extra attributes and `-D` omits directory entries,
# so two runs over the same dist produce identical bytes.
archive_once() {
  local out="$1"
  mkdir -p "$(dirname "$out")"
  # zip updates an existing archive in place, so remove it first: a file that
  # left the dist must not survive in the archive.
  rm -f "$out"
  STAGE="$(mktemp -d "${TMPDIR:-/tmp}/libfuturo-release.XXXXXX")"
  cp -R "$DIST"/. "$STAGE"/
  (
    cd "$STAGE"
    find . -type f | sort | TZ=UTC xargs touch -t 198001010000.00
    find . -type f | sort | TZ=UTC zip -X -D -q "$out" -@
  )
  rm -rf "$STAGE"
  STAGE=""
}

# The archive carries the named files under their real names, and every file the
# manifest lists is present with its recorded digest.
verify_archive() {
  local archive="$1" listing pairs name expected actual
  listing="$(unzip -Z1 "$archive")"
  for name in manifest.json NOTICE.md LICENSE; do
    grep -Fxq "$name" <<<"$listing" || die "the archive is missing $name"
  done
  # The archive must carry exactly the manifest's files plus the manifest; an
  # extra entry (a stale file, .DS_Store) must fail rather than ship.
  local expected actual
  expected="$(node -p 'const m = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8")); ["manifest.json", ...m.files.map(file => file.name)].sort().join("\n")' \
    "$DIST/manifest.json")"
  actual="$(sort <<<"$listing")"
  [[ "$actual" = "$expected" ]] || die "the archive entries do not match the manifest"
  EXTRACT="$(mktemp -d "${TMPDIR:-/tmp}/libfuturo-release-check.XXXXXX")"
  unzip -q "$archive" -d "$EXTRACT"
  pairs="$(node -p 'const m = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8")); m.files.map(file => file.name + " " + file.sha256).join("\n")' \
    "$DIST/manifest.json")"
  while IFS=' ' read -r name expected; do
    if [[ -z "$name" ]]; then continue; fi
    grep -Fxq "$name" <<<"$listing" || die "the archive is missing the manifest file $name"
    actual="$(sha256_of "$EXTRACT/$name")"
    [[ "$actual" = "$expected" ]] || die "the archived $name does not match its manifest digest"
  done <<<"$pairs"
  rm -rf "$EXTRACT"
  EXTRACT=""
}

check_dist

VERSION="$(manifest_version)"
[[ -n "$VERSION" && "$VERSION" != "undefined" ]] || die "the manifest has no moduleVersion"
# The archive records the commit it was built from. A dirty tree would make that
# record false, so refuse rather than record a commit that does not contain the
# shipped bytes.
if [[ -n "$(git -C "$ROOT_DIR" status --porcelain)" ]]; then
  die "the working tree is dirty; commit before cutting a release"
fi
MANIFEST_DIGEST="$(sha256_of "$DIST/manifest.json")"
SOURCE_COMMIT="$(git -C "$ROOT_DIR" rev-parse HEAD)"

ARCHIVE_NAME="libfuturo-browser-player-v$VERSION.zip"
ARCHIVE="$WORK_DIR/$ARCHIVE_NAME"
ARCHIVE_REL="build/browser-player/$ARCHIVE_NAME"

archive_once "$ARCHIVE"
SHA256="$(sha256_of "$ARCHIVE")"

if [[ "$MODE" == check ]]; then
  CHECK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/libfuturo-release-twice.XXXXXX")"
  archive_once "$CHECK_DIR/check.zip"
  CHECK_SHA256="$(sha256_of "$CHECK_DIR/check.zip")"
  rm -rf "$CHECK_DIR"
  [[ "$CHECK_SHA256" = "$SHA256" ]] \
    || die "two archive runs differ: $SHA256 vs $CHECK_SHA256"
fi
# Verify the archive in both modes, not only under --check.
verify_archive "$ARCHIVE"

node -e '
  const fs = require("fs");
  const path = require("path");
  const [file, archive, sha256, sourceCommit, moduleVersion, manifestDigest] = process.argv.slice(1);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, JSON.stringify({
    archive, sha256, sourceCommit, moduleVersion, manifestDigest,
  }, null, 2) + "\n");
' "$RECORD" "$ARCHIVE_REL" "$SHA256" "$SOURCE_COMMIT" "$VERSION" "$MANIFEST_DIGEST"

printf 'Archived %s\nSHA-256 %s\n' "$ARCHIVE_REL" "$SHA256"

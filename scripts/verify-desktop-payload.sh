#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# No-Electron payload check: the pinned archive, every manifest digest, the
# module version, the shipped sources byte-identical to the archive, and an
# unchanged player folder. Downloads the published archive only when the default
# archive is absent, persisting it so staging reuses it (a clean checkout works
# end to end).
#
#   scripts/verify-desktop-payload.sh [--archive <zip>] [--archive-only] [--payload <dir>]
#
# --archive-only checks the pinned archive and manifest digests but skips the
# source byte-compare and the clean-tree check. CI and packaging use it because
# the desktop pipeline consumes the published pin, not the current browser-host
# sources; the full check is a release-time invariant.
#
# --payload verifies a local source build (normally build/browser-player/dist)
# against its own manifest digests and sizes. It is a local dogfood mode, is
# refused in CI, and is never used by the release script; the default pinned
# archive path is unchanged.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
readonly ROOT_DIR
readonly PINNED_SHA256="8256acb6a2a3b487238609f0726597ba622fbfe9970af925a49e37cd500935d1"
readonly PINNED_VERSION="0.10.0"
readonly RELEASE_URL="https://github.com/szTheory/libfuturo/releases/download/v${PINNED_VERSION}/libfuturo-browser-player-v${PINNED_VERSION}.zip"
readonly DEFAULT_ARCHIVE="$ROOT_DIR/build/browser-player/libfuturo-browser-player-v${PINNED_VERSION}.zip"
readonly DIST="$ROOT_DIR/build/browser-player/dist"
readonly SOURCE="$ROOT_DIR/examples/browser-player"

usage() {
  printf '%s\n' 'Usage: scripts/verify-desktop-payload.sh [--archive <zip>] [--archive-only] [--payload <dir>]' >&2
}

die() { printf 'error: %s\n' "$1" >&2; exit 1; }
# One cross-platform helper for hashing and zip extraction: the Windows runner
# has no Git Bash `unzip` or `shasum`, and this script runs there too.
sha256_of() { node "$ROOT_DIR/scripts/desktop-archive.mjs" sha256 "$1"; }

ARCHIVE="$DEFAULT_ARCHIVE"
EXPLICIT_ARCHIVE=0
ARCHIVE_ONLY=0
PAYLOAD=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --archive)
      [[ $# -ge 2 ]] || { usage; exit 2; }
      ARCHIVE="$2"; EXPLICIT_ARCHIVE=1; shift 2 ;;
    --archive-only)
      ARCHIVE_ONLY=1; shift ;;
    --payload)
      [[ $# -ge 2 ]] || { usage; exit 2; }
      PAYLOAD="$2"; shift 2 ;;
    *)
      usage; exit 2 ;;
  esac
done

# The local source-payload mode: a dogfood path, never a CI or release path.
# It verifies the built folder against its own manifest before packaging, so a
# local build cannot reach the desktop payload with a stale or edited file.
if [[ -n "$PAYLOAD" ]]; then
  [[ "$EXPLICIT_ARCHIVE" -eq 0 && "$ARCHIVE_ONLY" -eq 0 ]] \
    || die "--payload cannot be combined with --archive or --archive-only"
  [[ -z "${CI:-}" ]] || die "--payload is a local dogfood mode and is refused in CI"
  [[ -d "$PAYLOAD" ]] || die "the payload directory is missing: $PAYLOAD"
  # bash 3.2 cannot parse a here-document inside a command substitution, so the
  # node program writes to a file and the value is read back.
  _version_file="$(mktemp "${TMPDIR:-/tmp}/lf-payload-version.XXXXXX")"
  node - "$PAYLOAD" >"$_version_file" <<'NODE'
"use strict";
const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");
const directory = process.argv[2];
const manifest = JSON.parse(fs.readFileSync(path.join(directory, "manifest.json"), "utf8"));
const source = fs.readFileSync(path.join(directory, "libfuturo-player.mjs"), "utf8");
const match = /const MODULE_VERSION = "([^"]+)";/.exec(source);
if (!match) {
  process.stderr.write("the player module has no MODULE_VERSION\n");
  process.exit(1);
}
if (manifest.moduleVersion !== match[1]) {
  process.stderr.write(`manifest moduleVersion ${manifest.moduleVersion} is not ${match[1]}\n`);
  process.exit(1);
}
const expected = ["manifest.json", ...manifest.files.map(file => file.name)].sort();
const actual = fs.readdirSync(directory).sort();
if (JSON.stringify(actual) !== JSON.stringify(expected)) {
  process.stderr.write("the payload entries do not match the manifest\n");
  process.exit(1);
}
for (const file of manifest.files) {
  const bytes = fs.readFileSync(path.join(directory, file.name));
  const digest = crypto.createHash("sha256").update(bytes).digest("hex");
  if (digest !== file.sha256) {
    process.stderr.write(`payload digest mismatch: ${file.name}\n`);
    process.exit(1);
  }
  if (typeof file.bytes === "number" && bytes.length !== file.bytes) {
    process.stderr.write(`payload size mismatch: ${file.name}\n`);
    process.exit(1);
  }
}
process.stdout.write(match[1]);
NODE
  MODULE_VERSION="$(cat "$_version_file")"
  rm -f "$_version_file"
  printf 'Payload verified: local source payload %s (module %s, %s files)\n' \
    "$PAYLOAD" "$MODULE_VERSION" \
    "$(node -e 'process.stdout.write(String(JSON.parse(require("node:fs").readFileSync(process.argv[1], "utf8")).files.length))' "$PAYLOAD/manifest.json")"
  exit 0
fi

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
    libfuturo-player.mjs audio-worklet.mjs page.mjs index.html home.mjs locale.mjs icons.mjs recents.mjs states.mjs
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

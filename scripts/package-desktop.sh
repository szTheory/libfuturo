#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Build the FuturoPlayer artifact for the current platform from the pinned
# v0.7.0 payload. Verifies and stages the archive, writes player-identity.json
# beside (never inside) the payload, snapshots the CMake build/ tree so packaging
# cannot write into it, runs electron-builder, gates on the macOS ad-hoc
# signature, and prints the artifact digest and checkout-relative path.
#
#   scripts/package-desktop.sh [--mac|--win|--linux] [--dir]
#       [--app-version <version>] [--output <dir>] [--payload <dir>]
#
# --payload <dir> packages a local source build (normally
# build/browser-player/dist) after verifying every file against its manifest
# digests and sizes. It is a local dogfood mode, refused in CI, and never used
# by the release script; the default pinned-archive path is unchanged.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
readonly ROOT_DIR

TARGET=""
DIR_MODE=false
APP_VERSION_OVERRIDE=""
OUTPUT_OVERRIDE=""
PAYLOAD_SOURCE=""

usage() {
  printf '%s\n' \
    'Usage: scripts/package-desktop.sh [--mac|--win|--linux] [--dir]' \
    '       [--app-version <version>] [--output <dir>] [--payload <dir>]' >&2
}
die() { printf 'error: %s\n' "$1" >&2; exit 1; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    --mac|--win|--linux)
      TARGET="${1#--}"
      shift
      ;;
    --dir)
      DIR_MODE=true
      shift
      ;;
    --app-version)
      [[ $# -ge 2 ]] || die "--app-version needs a value"
      APP_VERSION_OVERRIDE="$2"
      shift 2
      ;;
    --output)
      [[ $# -ge 2 ]] || die "--output needs a value"
      OUTPUT_OVERRIDE="$2"
      shift 2
      ;;
    --payload)
      [[ $# -ge 2 ]] || die "--payload needs a value"
      PAYLOAD_SOURCE="$2"
      shift 2
      ;;
    *)
      usage
      exit 2
      ;;
  esac
done

# With no target flag, dispatch on the host so CI can call the script bare.
if [[ -z "$TARGET" ]]; then
  case "$(uname -s)" in
    Darwin) TARGET=mac ;;
    MINGW*|MSYS*|CYGWIN*) TARGET=win ;;
    Linux) TARGET=linux ;;
    *)
      die "unsupported host '$(uname -s)'; pass --mac, --win or --linux"
      ;;
  esac
fi

case "$TARGET" in
  mac|win|linux) ;;
  *)
    usage
    exit 2
    ;;
esac

# One source for the pin: derive both values from the verify script so a
# substituted archive fails before staging and the version cannot drift.
readonly VERIFY_SCRIPT="$ROOT_DIR/scripts/verify-desktop-payload.sh"
PINNED_VERSION="$(sed -n 's/^readonly PINNED_VERSION="\([^"]*\)"$/\1/p' "$VERIFY_SCRIPT" | head -n1)"
PINNED_SHA256="$(sed -n 's/^readonly PINNED_SHA256="\([^"]*\)"$/\1/p' "$VERIFY_SCRIPT" | head -n1)"
[[ -n "$PINNED_VERSION" ]] || die "could not read PINNED_VERSION from ${VERIFY_SCRIPT#"$ROOT_DIR"/}"
[[ -n "$PINNED_SHA256" ]] || die "could not read PINNED_SHA256 from ${VERIFY_SCRIPT#"$ROOT_DIR"/}"
readonly PINNED_VERSION PINNED_SHA256

readonly STAGE_DIR="$ROOT_DIR/.local/desktop-stage"
readonly PLAYER_DIR="$STAGE_DIR/player"
readonly IDENTITY_FILE="$STAGE_DIR/player-identity.json"
readonly BUILD_DIR="$ROOT_DIR/build"
# --output lets the version-change proof build beside the 0.1.0 artifact so it
# never clobbers the release candidate.
if [[ -n "$OUTPUT_OVERRIDE" ]]; then
  OUTPUT_DIR="$ROOT_DIR/$OUTPUT_OVERRIDE"
else
  OUTPUT_DIR="$ROOT_DIR/desktop-dist"
fi
readonly OUTPUT_DIR
readonly APP_BUNDLE="$OUTPUT_DIR/mac-arm64/FuturoPlayer.app"
readonly RECEIPT="$OUTPUT_DIR/package-receipt.json"

sha256_of() {
  node -e 'const c=require("node:crypto"),f=require("node:fs");process.stdout.write(c.createHash("sha256").update(f.readFileSync(process.argv[1])).digest("hex"))' "$1"
}

# 1. Verify the payload, then stage it. The pinned archive path is unchanged:
#    verify the published archive (digests only; a legitimate player edit must
#    not fail the build) and stage it. The local source-payload path verifies
#    the built folder against its own manifest and copies it into the same
#    staging location. The staging step refuses any destination outside .local/.
ARCHIVE_SHA256="$PINNED_SHA256"
PAYLOAD_KIND="pinned-archive"
SOURCE_REVISION=""
if [[ -n "$PAYLOAD_SOURCE" ]]; then
  [[ -z "${CI:-}" ]] || die "--payload is a local dogfood mode and is refused in CI"
  case "$PAYLOAD_SOURCE" in
    /*) : ;;
    *) PAYLOAD_SOURCE="$ROOT_DIR/$PAYLOAD_SOURCE" ;;
  esac
  [[ -d "$PAYLOAD_SOURCE" ]] || die "the payload directory is missing: $PAYLOAD_SOURCE"
  "$ROOT_DIR/scripts/verify-desktop-payload.sh" --payload "$PAYLOAD_SOURCE"
  rm -rf "$PLAYER_DIR"
  mkdir -p "$PLAYER_DIR"
  cp -R "$PAYLOAD_SOURCE/." "$PLAYER_DIR/"
  ARCHIVE_SHA256=""
  PAYLOAD_KIND="local-source"
  SOURCE_REVISION="$(git -C "$ROOT_DIR" rev-parse HEAD)"
  printf 'Local source payload: %s (module %s, revision %s)\n' \
    "${PAYLOAD_SOURCE#"$ROOT_DIR"/}" \
    "$(node -e 'process.stdout.write(require(process.argv[1]).moduleVersion)' "$PLAYER_DIR/manifest.json")" \
    "$SOURCE_REVISION"
else
  "$ROOT_DIR/scripts/verify-desktop-payload.sh" --archive-only
  "$ROOT_DIR/scripts/stage-desktop-payload.sh" --dest "$PLAYER_DIR"
fi
[[ -d "$PLAYER_DIR" ]] || die "the staged player is missing at .local/desktop-stage/player"

# 2. Write the identity beside the payload. extraResources copies it to
#    resources/player-identity.json, outside resources/player, so the payload
#    folder stays exactly the archive. --app-version overrides the effective
#    version here too: a bumped build must never report the package.json value
#    (Pitfall 6). A local source payload records its revision and no archive
#    digest, so the identity never claims a published archive it did not use.
APP_VERSION="${APP_VERSION_OVERRIDE:-$(node -e 'process.stdout.write(require(process.argv[1]).version)' "$ROOT_DIR/package.json")}"
MODULE_VERSION="$(node -e 'process.stdout.write(require(process.argv[1]).moduleVersion)' "$PLAYER_DIR/manifest.json")"
MANIFEST_SHA256="$(sha256_of "$PLAYER_DIR/manifest.json")"
node - "$IDENTITY_FILE" "$APP_VERSION" "$MODULE_VERSION" "$ARCHIVE_SHA256" "$MANIFEST_SHA256" "$PAYLOAD_KIND" "$SOURCE_REVISION" <<'NODE'
"use strict";
const fs = require("node:fs");
const [out, appVersion, moduleVersion, archiveSha256, manifestSha256, payloadKind, sourceRevision] = process.argv.slice(2);
const identity = {
  appVersion,
  moduleVersion,
  archiveSha256: archiveSha256 || null,
  manifestSha256,
  payloadKind,
};
if (sourceRevision) identity.sourceRevision = sourceRevision;
fs.writeFileSync(out, `${JSON.stringify(identity, null, 2)}\n`);
NODE

# 3. Snapshot the CMake build/ tree. Packaging output belongs in desktop-dist/;
#    a change to build/'s top-level entry set means the config drifted into the
#    native build tree.
BUILD_ENTRIES_BEFORE="$(ls -A "$BUILD_DIR" 2>/dev/null | sort || true)"

# 4. Build. Invoke the Node entry point, never a .bin shim, so POSIX and Git
#    Bash agree on which interpreter runs the CLI. Pass only the platform flag:
#    naming a target on the CLI (`--win nsis`) would override the config's
#    declared target AND arch, so a cross-build on an arm64 host would produce
#    an arm64 installer. The config is the single source for target and arch.
#    `--publish never` is required: electron-builder auto-publishes when it
#    detects CI and would fail (or create a release) without a GitHub token.
#    Publishing belongs to Phase 30. --dir skips the DMG for the short
#    version-change loop; -c.extraMetadata.version drives Info.plist and the
#    asar package.json without editing the tree.
BUILDER_ARGS=("--$TARGET" "--publish" "never")
# electron-builder skips code signing entirely on a pull request, which would
# leave the macOS signature gate nothing to verify and put an unsigned bundle in
# the DMG. The config signs ad hoc (identity "-"), never with a real identity,
# so allow it on a pull request too. No secret is involved either way.
if [[ "$TARGET" == mac ]]; then
  export CSC_FOR_PULL_REQUEST=true
fi
if [[ "$DIR_MODE" == true ]]; then
  BUILDER_ARGS+=("--dir")
fi
if [[ -n "$APP_VERSION_OVERRIDE" ]]; then
  BUILDER_ARGS+=("-c.extraMetadata.version=$APP_VERSION_OVERRIDE")
fi
if [[ -n "$OUTPUT_OVERRIDE" ]]; then
  BUILDER_ARGS+=("-c.directories.output=$OUTPUT_OVERRIDE")
fi
( cd "$ROOT_DIR" && node node_modules/electron-builder/cli.js "${BUILDER_ARGS[@]}" )

BUILD_ENTRIES_AFTER="$(ls -A "$BUILD_DIR" 2>/dev/null | sort || true)"
if [[ "$BUILD_ENTRIES_BEFORE" != "$BUILD_ENTRIES_AFTER" ]]; then
  die "the build changed the top-level entries of build/ (the CMake tree must not receive packaging output)"
fi

# Resolve exactly one artifact matching a name pattern. Reading find's output
# fully avoids the SIGPIPE that `find | head -n1` produces under pipefail when
# more than one file matches, and a stale artifact in desktop-dist can never be
# recorded in place of the one this build produced.
one_artifact() {
  local pattern="$1" label="$2"
  local matches=()
  local line
  while IFS= read -r line; do
    matches+=("$line")
  done < <(find "$OUTPUT_DIR" -maxdepth 1 -name "$pattern" -type f -print)
  if [[ ${#matches[@]} -ne 1 ]]; then
    local listing="none"
    [[ ${#matches[@]} -eq 0 ]] || listing="${matches[*]}"
    die "expected exactly one ${label} under desktop-dist/, found ${#matches[@]}: ${listing}"
  fi
  printf '%s\n' "${matches[0]}"
}

# 5. A --dir build produces no installer, so there is no artifact to record.
#    The macOS bundle is still signature-checked; the version-change proof reads
#    its Info.plist, asar and player-identity.json directly.
if [[ "$DIR_MODE" == true ]]; then
  case "$TARGET" in
    mac)
      [[ -d "$APP_BUNDLE" ]] || die "the --dir build did not produce the app bundle at ${APP_BUNDLE#"$ROOT_DIR"/}"
      codesign --verify --deep --strict "$APP_BUNDLE"
      printf 'ok dir-build %s\n' "${APP_BUNDLE#"$ROOT_DIR"/}"
      ;;
    *)
      printf 'ok dir-build %s\n' "${OUTPUT_DIR#"$ROOT_DIR"/}"
      ;;
  esac
  exit 0
fi

# 5. Gate and record per target. macOS signs the whole bundle after flipping the
#    fuses and before creating the DMG, so codesign is the gate there. The
#    Windows installer and the Linux deb have no signature to verify; the
#    recorder asserts their metadata and digest instead.
case "$TARGET" in
  mac)
    [[ -d "$APP_BUNDLE" ]] || die "the packaged app is missing at ${APP_BUNDLE#"$ROOT_DIR"/}"
    codesign --verify --deep --strict "$APP_BUNDLE"
    DMG="$(one_artifact '*.dmg' DMG)"
    node "$ROOT_DIR/scripts/record-desktop-artifact.mjs" \
      --app "$APP_BUNDLE" \
      --dmg "$DMG" \
      --out "$RECEIPT"
    printf '%s  %s\n' "$(sha256_of "$DMG")" "${DMG#"$ROOT_DIR"/}"
    ;;
  win)
    EXE="$(one_artifact '*.exe' 'Windows installer')"
    node "$ROOT_DIR/scripts/record-desktop-artifact.mjs" \
      --exe "$EXE" \
      --out "$OUTPUT_DIR/package-win.json"
    printf '%s  %s\n' "$(sha256_of "$EXE")" "${EXE#"$ROOT_DIR"/}"
    ;;
  linux)
    DEB="$(one_artifact '*.deb' deb)"
    node "$ROOT_DIR/scripts/record-desktop-artifact.mjs" \
      --deb "$DEB" \
      --out "$OUTPUT_DIR/package-linux.json"
    printf '%s  %s\n' "$(sha256_of "$DEB")" "${DEB#"$ROOT_DIR"/}"
    ;;
esac

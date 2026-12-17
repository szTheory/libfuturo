#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
BUILD_ROOT="$ROOT_DIR/build"
PRODUCT_BUILD="$BUILD_ROOT/macos-player-product-only"
HOST_BUILD="$BUILD_ROOT/macos-player"
APP_BUNDLE="$PRODUCT_BUILD/libfuturo_player.app"
SUPERVISOR="$HOST_BUILD/product_app_supervisor"
ARCHIVE_CHECKER="$ROOT_DIR/tests/installed-macos-host/check-product-archive.py"
ARTIFACT_PARENT="$BUILD_ROOT/macos-player-artifacts"
STAGING_PARENT="$BUILD_ROOT/macos-player-staging"
ARCHIVE_NAME="LibFuturo-0.3.0-local.zip"
SKIP_LAUNCH=false

if [[ $# -gt 0 ]]; then
  [[ $# -eq 1 && "$1" = --skip-launch ]] || {
    printf '%s\n' 'usage: package-macos-player.sh [--skip-launch]' >&2
    exit 2
  }
  SKIP_LAUNCH=true
fi

fail() {
  printf 'macos_player_package: %s result=fail\n' "$1" >&2
  exit 1
}

[[ -d "$BUILD_ROOT" ]] || fail 'build root is missing'
BUILD_ROOT_REAL="$(cd "$BUILD_ROOT" && pwd -P)"

[[ -d "$APP_BUNDLE" && ! -L "$APP_BUNDLE" ]] ||
  fail 'product app is missing or is a symlink; run ./scripts/check-macos-player.sh --build'
APP_REAL="$(cd "$APP_BUNDLE" && pwd -P)"
case "$APP_REAL/" in
  "$BUILD_ROOT_REAL"/*) ;;
  *) fail 'product app resolved outside the build tree' ;;
esac
[[ -x "$SUPERVISOR" ]] ||
  fail 'product app supervisor is missing; run ./scripts/check-macos-player.sh --build'
[[ -f "$ARCHIVE_CHECKER" ]] || fail 'product archive checker is missing'

[[ ! -L "$ARTIFACT_PARENT" && ! -L "$STAGING_PARENT" ]] ||
  fail 'refusing to use a symlinked artifact or staging directory'
mkdir -p "$ARTIFACT_PARENT" "$STAGING_PARENT"
ARTIFACT_PARENT_REAL="$(cd "$ARTIFACT_PARENT" && pwd -P)"
STAGING_PARENT_REAL="$(cd "$STAGING_PARENT" && pwd -P)"
case "$ARTIFACT_PARENT_REAL/" in
  "$BUILD_ROOT_REAL"/*) ;;
  *) fail 'artifact directory resolved outside the build tree' ;;
esac
case "$STAGING_PARENT_REAL/" in
  "$BUILD_ROOT_REAL"/*) ;;
  *) fail 'staging directory resolved outside the build tree' ;;
esac

ARCHIVE="$ARTIFACT_PARENT_REAL/$ARCHIVE_NAME"
[[ ! -L "$ARCHIVE" ]] || fail 'refusing to replace a symlinked package archive'
TEMP_DIR="$(mktemp -d "$ARTIFACT_PARENT_REAL/.package.XXXXXX")"
STAGE_DIR=""
finish() {
  local status=$?
  trap - EXIT
  if [[ -n "$STAGE_DIR" && -d "$STAGE_DIR" ]]; then
    case "$STAGE_DIR/" in
      "$STAGING_PARENT_REAL"/*) rm -rf -- "$STAGE_DIR" ;;
      *) printf 'macos_player_package: unsafe cleanup path retained\n' >&2; status=1 ;;
    esac
  fi
  if [[ -n "$TEMP_DIR" && -d "$TEMP_DIR" ]]; then
    case "$TEMP_DIR/" in
      "$ARTIFACT_PARENT_REAL"/*) rm -rf -- "$TEMP_DIR" ;;
      *) printf 'macos_player_package: unsafe temporary path retained\n' >&2; status=1 ;;
    esac
  fi
  if [[ $status -ne 0 ]]; then
    printf 'macos_player_package: exit=%s result=fail\n' "$status" >&2
  fi
  exit "$status"
}
trap finish EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP

TEMP_DIR_REAL="$(cd "$TEMP_DIR" && pwd -P)"
case "$TEMP_DIR_REAL/" in
  "$ARTIFACT_PARENT_REAL"/*) ;;
  *) fail 'temporary archive directory resolved outside the build tree' ;;
esac

PACKAGE_BUNDLE="$TEMP_DIR_REAL/LibFuturo.app"
TEMP_ARCHIVE="$TEMP_DIR_REAL/$ARCHIVE_NAME"
/usr/bin/ditto "$APP_REAL" "$PACKAGE_BUNDLE" ||
  fail 'could not stage the product bundle under its release name'
/usr/bin/ditto -c -k --keepParent "$PACKAGE_BUNDLE" "$TEMP_ARCHIVE" ||
  fail 'ditto could not create the local app archive'
PYTHON3="$(sed -n 's/^Python3_EXECUTABLE:[^=]*=//p' "$HOST_BUILD/CMakeCache.txt" | tail -n 1)"
if [[ -z "$PYTHON3" || ! -x "$PYTHON3" ]]; then
  PYTHON3="$(command -v python3 || true)"
fi
[[ -n "$PYTHON3" && -x "$PYTHON3" ]] || fail 'Python 3 is unavailable'
"$PYTHON3" -B "$ARCHIVE_CHECKER" --preflight "$TEMP_ARCHIVE"

TEMP_SHA256="$(/usr/bin/shasum -a 256 "$TEMP_ARCHIVE" | awk '{print $1}')"
[[ "$TEMP_SHA256" =~ ^[0-9a-f]{64}$ ]] || fail 'archive digest could not be computed'

STAGE_DIR="$(mktemp -d "$STAGING_PARENT_REAL/package.XXXXXX")"
STAGE_DIR="$(cd "$STAGE_DIR" && pwd -P)"
case "$STAGE_DIR/" in
  "$STAGING_PARENT_REAL"/*) ;;
  *) fail 'staging directory resolved outside the build tree' ;;
esac

/usr/bin/ditto -x -k "$TEMP_ARCHIVE" "$STAGE_DIR" ||
  fail 'system ZIP extraction failed after archive preflight'
STAGED_APP="$STAGE_DIR/LibFuturo.app"
PRODUCT_PROFILE=api7
if grep -Fqx 'LF_HOST_CORE_WAVE:BOOL=ON' "$PRODUCT_BUILD/CMakeCache.txt"; then
  PRODUCT_PROFILE=core-wave
fi
"$PYTHON3" -B "$ARCHIVE_CHECKER" --profile "$PRODUCT_PROFILE" --bundle "$STAGED_APP"

if [[ "$SKIP_LAUNCH" = false ]]; then
  "$SUPERVISOR" "$STAGED_APP"
fi
AFTER_EXTRACT_SHA256="$(/usr/bin/shasum -a 256 "$TEMP_ARCHIVE" | awk '{print $1}')"
[[ "$AFTER_EXTRACT_SHA256" = "$TEMP_SHA256" ]] ||
  fail 'local archive bytes changed during staged validation'

/bin/mv -f "$TEMP_ARCHIVE" "$ARCHIVE"
ARCHIVE_SHA256="$(/usr/bin/shasum -a 256 "$ARCHIVE" | awk '{print $1}')"
[[ "$ARCHIVE_SHA256" = "$TEMP_SHA256" ]] ||
  fail 'archive digest changed while publishing into the local build output'

if [[ "$SKIP_LAUNCH" = true ]]; then
  printf 'macos_player_package: archive=%s sha256=%s staging=isolated launch=skipped signature=integrity-only distribution=not-qualified result=pass\n' \
    "$ARCHIVE_NAME" "$ARCHIVE_SHA256"
else
  printf 'macos_player_package: archive=%s sha256=%s staging=isolated launch=pass signature=integrity-only distribution=not-qualified result=pass\n' \
    "$ARCHIVE_NAME" "$ARCHIVE_SHA256"
fi

#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
BUILD_ROOT="$ROOT_DIR/build"
ARTIFACT_PARENT="$BUILD_ROOT/macos-player-artifacts"
ARCHIVE="$ARTIFACT_PARENT/LibFuturo-0.1.0-local.zip"
HOST_BUILD="$BUILD_ROOT/macos-player"

fail() {
  printf 'product_archive_controls: %s result=fail\n' "$1" >&2
  exit 1
}

[[ -d "$BUILD_ROOT" ]] || fail 'build root is missing'
BUILD_ROOT_REAL="$(cd "$BUILD_ROOT" && pwd -P)"
[[ ! -L "$ARTIFACT_PARENT" && -d "$ARTIFACT_PARENT" ]] ||
  fail 'local product archive is unavailable or redirected'
ARTIFACT_PARENT_REAL="$(cd "$ARTIFACT_PARENT" && pwd -P)"
case "$ARTIFACT_PARENT_REAL/" in
  "$BUILD_ROOT_REAL"/*) ;;
  *) fail 'archive output resolved outside the build tree' ;;
esac
[[ -f "$ARCHIVE" && ! -L "$ARCHIVE" ]] ||
  fail 'run ./scripts/check-macos-player.sh --package first'

PYTHON3="$(sed -n 's/^Python3_EXECUTABLE:[^=]*=//p' "$HOST_BUILD/CMakeCache.txt" | tail -n 1)"
if [[ -z "$PYTHON3" || ! -x "$PYTHON3" ]]; then
  PYTHON3="$(command -v python3 || true)"
fi
[[ -n "$PYTHON3" && -x "$PYTHON3" ]] || fail 'Python 3 is unavailable'

TEMP_DIR="$(mktemp -d "$BUILD_ROOT_REAL/macos-player-archive-controls.XXXXXX")"
TEMP_DIR="$(cd "$TEMP_DIR" && pwd -P)"
case "$TEMP_DIR/" in
  "$BUILD_ROOT_REAL"/*) ;;
  *) fail 'temporary control directory resolved outside the build tree' ;;
esac

finish() {
  local status=$?
  trap - EXIT
  if [[ -n "$TEMP_DIR" && -d "$TEMP_DIR" ]]; then
    case "$TEMP_DIR/" in
      "$BUILD_ROOT_REAL"/*) rm -rf -- "$TEMP_DIR" ;;
      *) printf 'product_archive_controls: unsafe cleanup path retained\n' >&2; status=1 ;;
    esac
  fi
  if [[ $status -ne 0 ]]; then
    printf 'product_archive_controls: exit=%s result=fail\n' "$status" >&2
  fi
  exit "$status"
}
trap finish EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP

"$PYTHON3" "$ROOT_DIR/tests/installed-macos-host/check-product-archive.py" \
  --controls "$ARCHIVE" --work-dir "$TEMP_DIR"

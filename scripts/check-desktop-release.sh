#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Packaged release check: prove the *installed* artifact, not the dev build.
# Each stage builds and installs the same --dir bundle, then runs the hidden
# staged smoke against the installed binary with a runner-owned temporary
# profile. Every launch is bounded and only this script's own pid is ever
# killed; receipts are path-free under .local/phase30/.
#
#   scripts/check-desktop-release.sh boot|launch|play|version-change|quarantine|all
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
readonly ROOT_DIR
cd "$ROOT_DIR"

readonly APP_BUNDLE="$ROOT_DIR/desktop-dist/mac-arm64/LibFuturo Desktop.app"
readonly INSTALLED_APP="$HOME/Applications/LibFuturo Desktop.app"
readonly INSTALLED_BIN="$INSTALLED_APP/Contents/MacOS/LibFuturo Desktop"
readonly RECEIPT_DIR="$ROOT_DIR/.local/phase30"
readonly BUNDLE_ID="org.libfuturo.desktop"

die() { printf 'error: %s\n' "$1" >&2; exit 1; }
note() { printf '%s\n' "$1"; }

usage() {
  printf '%s\n' \
    'usage: check-desktop-release.sh boot|launch|play|version-change|quarantine|all' >&2
}

TMP_ROOT=""
cleanup() {
  if [[ -n "$TMP_ROOT" && -d "$TMP_ROOT" ]]; then
    rm -rf "$TMP_ROOT"
  fi
}
trap cleanup EXIT

# One build/install path for every stage: verify and stage the pinned payload,
# build the macOS app with --dir (no DMG, so the loop stays short), install it
# beside the native player, and smoke the installed copy.
build_and_install() {
  scripts/verify-desktop-payload.sh
  scripts/stage-desktop-payload.sh --dest .local/desktop-stage/player
  node node_modules/electron-builder/cli.js --mac --dir
  [[ -d "$APP_BUNDLE" ]] || die "the --dir build did not produce the app bundle"
  scripts/install-desktop-app.sh --app "$APP_BUNDLE"
}

new_temp_profile() {
  TMP_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/lf-release-check.XXXXXX")"
  local profile="$TMP_ROOT/profile"
  mkdir -p "$profile"
  printf '%s\n' "$profile"
}

cmd_boot() {
  build_and_install
  local profile
  profile="$(new_temp_profile)"
  mkdir -p "$RECEIPT_DIR"
  node scripts/run-desktop-smoke.mjs \
    --app "$INSTALLED_BIN" \
    --receipt "$RECEIPT_DIR/boot.json" \
    --profile "$profile" \
    --stage boot \
    --skip-install
  note "ok boot .local/phase30/boot.json"
}

cmd_launch() {
  die "the launch stage is implemented by Plan 30-01 Task 3"
}

cmd_play() {
  die "the play stage is implemented by Plan 30-02"
}

cmd_version_change() {
  die "the version-change stage is implemented by Plan 30-02"
}

cmd_quarantine() {
  die "the quarantine stage is implemented by Plan 30-02"
}

main() {
  case "${1:-}" in
    boot) cmd_boot ;;
    launch) cmd_launch ;;
    play) cmd_play ;;
    version-change) cmd_version_change ;;
    quarantine) cmd_quarantine ;;
    all)
      cmd_boot
      cmd_launch
      ;;
    *)
      usage
      exit 2
      ;;
  esac
}

main "$@"

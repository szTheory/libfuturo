#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Cheap local packaged check: verify and stage the payload, build the macOS app
# with --dir (no DMG, so the loop stays short), install it beside the native
# player, smoke the installed copy, record the app-only artifact facts, and
# prove the smoke's failure modes. Every launch is bounded and only this
# script's processes are ever killed.
#
#   scripts/check-desktop-package.sh [--payload <dir>]
#
# The default path packages the pinned archive. --payload packages a verified
# local source build instead, for the dogfood app; it is refused in CI by
# package-desktop.sh.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
readonly ROOT_DIR
cd "$ROOT_DIR"

readonly APP_BUNDLE="$ROOT_DIR/desktop-dist/mac-arm64/FuturoPlayer.app"
readonly INSTALLED_BIN="$HOME/Applications/FuturoPlayer.app/Contents/MacOS/FuturoPlayer"
readonly REAL_PROFILE="$HOME/Library/Application Support/LibFuturo Desktop"
readonly OLD_DESKTOP_APP="$HOME/Applications/LibFuturo Desktop.app"
readonly DEV_ELECTRON="$ROOT_DIR/node_modules/electron/dist/Electron.app/Contents/MacOS/Electron"

die() { printf 'error: %s\n' "$1" >&2; exit 1; }
note() { printf '%s\n' "$1"; }

PAYLOAD=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --payload)
      [[ $# -ge 2 ]] || die "--payload needs a value"
      PAYLOAD="$2"
      shift 2
      ;;
    *)
      die "unknown argument: $1"
      ;;
  esac
done

TMP_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/lf-preflight.XXXXXX")"
readonly TMP_ROOT
readonly SMOKE_PROFILE="$TMP_ROOT/profile"
readonly DEV_PROFILE="$TMP_ROOT/dev-profile"
readonly DEV_RECEIPT="$TMP_ROOT/dev-receipt.json"
readonly EMPTY_RECEIPT="$TMP_ROOT/empty-receipt.json"
readonly CONTROL2_LOG="$TMP_ROOT/control2.log"
mkdir -p "$SMOKE_PROFILE" "$DEV_PROFILE"

DEV_PID=""
cleanup() {
  # Kill only the process this script started, by pid, if it is still alive.
  if [[ -n "$DEV_PID" ]] && kill -0 "$DEV_PID" 2>/dev/null; then
    kill -9 "$DEV_PID" 2>/dev/null || true
    wait "$DEV_PID" 2>/dev/null || true
  fi
  rm -rf "$TMP_ROOT"
}
trap cleanup EXIT

# Wait for a pid with a ceiling; a watchdog subshell kills the pid at the limit.
# `wait` reaps the child, so an exited-but-unreaped process is never mistaken for
# a hang. Only the given pid is ever killed.
wait_bounded() {
  local pid="$1" limit="$2"
  ( sleep "$limit"; kill -9 "$pid" 2>/dev/null ) &
  local watchdog=$!
  local code=0
  wait "$pid" || code=$?
  kill "$watchdog" 2>/dev/null || true
  wait "$watchdog" 2>/dev/null || true
  return $code
}

profile_mtime() {
  if [[ -e "$REAL_PROFILE" ]]; then stat -f '%m' "$REAL_PROFILE"; else printf 'absent'; fi
}

# --- Positive path -----------------------------------------------------------
# Use the one packaging entry point so the identity file is always written and
# the pinned path stays the same. --payload swaps only the payload source.
if [[ -n "$PAYLOAD" ]]; then
  scripts/package-desktop.sh --mac --dir --payload "$PAYLOAD"
else
  scripts/package-desktop.sh --mac --dir
fi
[[ -d "$APP_BUNDLE" ]] || die "the --dir build did not produce the app bundle"

scripts/install-desktop-app.sh --app "$APP_BUNDLE"

# The rename leaves exactly one desktop bundle beside the untouched native app.
APP_COUNT="$(find "$HOME/Applications" -maxdepth 1 -type d -name 'FuturoPlayer.app' | wc -l | tr -d ' ')"
[[ "$APP_COUNT" -eq 1 ]] || die "expected exactly one FuturoPlayer.app in ~/Applications, found $APP_COUNT"
[[ ! -e "$OLD_DESKTOP_APP" ]] || die "the old desktop bundle still exists at $OLD_DESKTOP_APP"
[[ -d "$HOME/Applications/LibFuturo.app" ]] || die "the native LibFuturo.app is missing"
note "ok exactly-one FuturoPlayer.app; old desktop bundle absent"

REAL_MTIME_BEFORE="$(profile_mtime)"
node scripts/run-desktop-smoke.mjs \
  --app "$INSTALLED_BIN" \
  --receipt desktop-dist/smoke-preflight.json \
  --profile "$SMOKE_PROFILE" \
  --skip-install
REAL_MTIME_AFTER="$(profile_mtime)"

node scripts/record-desktop-artifact.mjs \
  --app "$APP_BUNDLE" \
  --out desktop-dist/package-receipt.json

# --- Negative control 1: a dev build must not satisfy the smoke --------------
# Run the real Electron binary so the pid this script owns is the app itself.
"$DEV_ELECTRON" . --smoke --smoke-receipt "$DEV_RECEIPT" --smoke-profile "$DEV_PROFILE" >/dev/null 2>&1 &
DEV_PID=$!
set +e
wait_bounded "$DEV_PID" 45
DEV_CODE=$?
set -e
DEV_PID=""
[[ $DEV_CODE -eq 137 ]] && die "control 1: the dev-build smoke hung and was killed"
[[ $DEV_CODE -ne 0 ]] || die "control 1: the dev-build smoke exited 0; it must fail packaged"
[[ -f "$DEV_RECEIPT" ]] || die "control 1: the dev-build smoke wrote no receipt"
node -e '
const fs = require("node:fs");
const receipt = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
const packaged = Array.isArray(receipt.assertions) ? receipt.assertions.find(entry => entry.id === "packaged") : null;
if (!packaged || packaged.status !== "fail") {
  console.error("the packaged assertion is not fail");
  process.exit(1);
}
' "$DEV_RECEIPT" || die "control 1: the dev-build receipt does not fail packaged"
note "ok control 1: a dev build fails packaged and exits non-zero"

# --- Negative control 2: a missing receipt is a failure ----------------------
# `true` exits 0 without writing a receipt. Resolve the real binary, not the
# shell builtin (`command -v true` returns the builtin name in bash/zsh).
TRUE_BIN="/usr/bin/true"
[[ -x "$TRUE_BIN" ]] || TRUE_BIN="$(type -P true || true)"
[[ -n "$TRUE_BIN" && -x "$TRUE_BIN" ]] || die "control 2: could not resolve a true binary"
set +e
node scripts/run-desktop-smoke.mjs --app "$TRUE_BIN" --receipt "$EMPTY_RECEIPT" >"$CONTROL2_LOG" 2>&1
CONTROL2_CODE=$?
set -e
[[ $CONTROL2_CODE -ne 0 ]] || die "control 2: a missing receipt exited 0"
grep -q "no receipt was written" "$CONTROL2_LOG" || die "control 2: the missing-receipt message is absent"
note "ok control 2: a missing receipt fails the runner"

# --- Negative control 3: the real profile is untouched -----------------------
[[ "$REAL_MTIME_BEFORE" == "$REAL_MTIME_AFTER" ]] || die "control 3: the real frozen desktop profile changed during the smoke"
find "$SMOKE_PROFILE" -name 'smoke-input.nes' -type f | grep -q . || die "control 3: the temp smoke profile has no fixture"
note "ok control 3: the fixture landed in the smoke profile and the real profile is unchanged"

# --- No survivor -------------------------------------------------------------
if pgrep -f -- "$INSTALLED_BIN" >/dev/null 2>&1; then
  die "an Electron process survived the preflight"
fi
if pgrep -f -- "$DEV_ELECTRON" >/dev/null 2>&1; then
  die "a dev Electron process survived the preflight"
fi
note "ok no Electron process survived"

note "Preflight passed: receipts at desktop-dist/smoke-preflight.json and desktop-dist/package-receipt.json"

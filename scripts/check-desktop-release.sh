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
LAUNCH_PID=""
cleanup() {
  # Kill only the pid this script started, and only if it survived the bounded
  # TERM wait. A user-launched instance is never a target.
  if [[ -n "$LAUNCH_PID" ]] && kill -0 "$LAUNCH_PID" 2>/dev/null; then
    kill -TERM "$LAUNCH_PID" 2>/dev/null || true
    sleep 1
    kill -KILL "$LAUNCH_PID" 2>/dev/null || true
  fi
  if [[ -n "$TMP_ROOT" && -d "$TMP_ROOT" ]]; then
    rm -rf "$TMP_ROOT"
  fi
}
trap cleanup EXIT

window_state_mtime() {
  local file="$1"
  if [[ -e "$file" ]]; then stat -f '%Fm' "$file"; else printf 'absent'; fi
}

# Write the path-free launch receipt. Only booleans cross; no path, pid or
# profile name is recorded.
write_launch_receipt() {
  local launched="$1" seen="$2" advanced="$3" terminated="$4"
  mkdir -p "$RECEIPT_DIR"
  node -e '
const fs = require("node:fs");
const [file, launched, seen, advanced, terminated] = process.argv.slice(1);
const bool = value => value === "true";
const rows = [
  ["launched", bool(launched)],
  ["lsappinfo-seen", bool(seen)],
  ["window-state-advanced", bool(advanced)],
  ["terminated", bool(terminated)],
];
const assertions = rows.map(([id, value]) => ({
  id,
  status: value ? "pass" : "fail",
  expected: true,
  observed: value,
}));
const summary = {
  pass: assertions.filter(assertion => assertion.status === "pass").length,
  fail: assertions.filter(assertion => assertion.status === "fail").length,
};
fs.writeFileSync(file, `${JSON.stringify({ schemaVersion: 1, stage: "launch", assertions, summary }, null, 2)}\n`);
' "$RECEIPT_DIR/launch.json" "$launched" "$seen" "$advanced" "$terminated"
}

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
  [[ -d "$INSTALLED_APP" ]] || die "the installed app is missing: $INSTALLED_APP"
  # Fail closed before launch: a user-launched instance must never be targeted
  # by the pid-scoped TERM below.
  if /usr/bin/lsappinfo list 2>/dev/null | grep -q 'bundleID="org.libfuturo.desktop"'; then
    die "org.libfuturo.desktop is already running; refusing to launch a second instance"
  fi

  local state_file="$HOME/Library/Application Support/LibFuturo Desktop/window-state.json"
  local before after launched=true seen=false advanced=false terminated=false
  before="$(window_state_mtime "$state_file")"

  # Start through LaunchServices exactly as a user would, outside the harness.
  open -a "$INSTALLED_APP" || launched=false

  # Bounded wait for the bundle id to appear.
  local seen_deadline=$((SECONDS + 30))
  while (( SECONDS < seen_deadline )); do
    if /usr/bin/lsappinfo list 2>/dev/null | grep -q 'bundleID="org.libfuturo.desktop"'; then
      seen=true
      break
    fi
    sleep 0.5
  done
  if [[ "$seen" != true ]]; then
    write_launch_receipt "$launched" "$seen" "$advanced" "$terminated"
    die "the app did not appear in lsappinfo"
  fi

  # Let the window show and the page load before the close path runs. The
  # production window persists its normal bounds on close, so a TERM before
  # ready would skip the only write. Bounded so a stuck launch cannot hang.
  sleep 5

  # Resolve the running pid from LaunchServices. If it cannot be resolved, fail
  # closed rather than falling back to a pattern kill.
  local asn pid
  asn="$(/usr/bin/lsappinfo find bundleID=org.libfuturo.desktop 2>/dev/null || true)"
  [[ -n "$asn" ]] || {
    write_launch_receipt "$launched" "$seen" "$advanced" "$terminated"
    die "lsappinfo could not resolve the bundle id to an application"
  }
  pid="$(/usr/bin/lsappinfo info -only pid "$asn" 2>/dev/null | tr -cd '0-9' || true)"
  [[ -n "$pid" ]] || {
    write_launch_receipt "$launched" "$seen" "$advanced" "$terminated"
    die "lsappinfo could not resolve a pid"
  }
  LAUNCH_PID="$pid"

  # The window persists its normal bounds on close; TERM triggers that close
  # path, so the mtime advance is the proof the real profile was used.
  kill -TERM "$pid" 2>/dev/null || true
  local exit_deadline=$((SECONDS + 15))
  while (( SECONDS < exit_deadline )) && kill -0 "$pid" 2>/dev/null; do
    sleep 0.2
  done
  if ! kill -0 "$pid" 2>/dev/null; then
    terminated=true
    LAUNCH_PID=""
  fi

  # Bounded wait for LaunchServices to drop the bundle id.
  local drop_deadline=$((SECONDS + 10))
  while (( SECONDS < drop_deadline )); do
    if ! /usr/bin/lsappinfo list 2>/dev/null | grep -q 'bundleID="org.libfuturo.desktop"'; then
      break
    fi
    sleep 0.2
  done

  after="$(window_state_mtime "$state_file")"
  if [[ "$after" != absent && "$after" != "$before" ]]; then
    advanced=true
  fi

  write_launch_receipt "$launched" "$seen" "$advanced" "$terminated"

  [[ "$launched" == true ]] || die "open -a did not start the app"
  [[ "$terminated" == true ]] || die "the app did not exit after a pid-scoped TERM"
  [[ "$advanced" == true ]] || die "window-state.json did not advance under the real profile"
  if kill -0 "$pid" 2>/dev/null; then
    die "process $pid survived the pid-scoped TERM"
  fi
  note "ok launch .local/phase30/launch.json"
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

#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Packaged release check: prove the *installed* artifact, not the dev build.
# Each stage builds and installs the same --dir bundle, then runs the hidden
# staged smoke against the installed binary with a runner-owned temporary
# profile. Every launch is bounded and only this script's own pid is ever
# killed; receipts are path-free under .local/phase30/.
#
#   scripts/check-desktop-release.sh boot|launch|play|version-change|quarantine|released|all
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
readonly ROOT_DIR
cd "$ROOT_DIR"

readonly APP_BUNDLE="$ROOT_DIR/desktop-dist/mac-arm64/FuturoPlayer.app"
readonly INSTALLED_APP="$HOME/Applications/FuturoPlayer.app"
readonly INSTALLED_BIN="$INSTALLED_APP/Contents/MacOS/FuturoPlayer"
readonly RECEIPT_DIR="$ROOT_DIR/.local/phase30"
readonly BUNDLE_ID="org.libfuturo.desktop"
# The version-change proof reads the save play-a wrote. play owns this explicit
# profile under $TMPDIR and leaves it in place; the runner deletes a profile
# only when it created one (no --profile).
readonly PLAY_PROFILE="${TMPDIR:-/tmp}/lf-phase30-play-profile"
readonly VERSION_CHANGE_DIR="$ROOT_DIR/desktop-dist/version-change"
readonly VERSION_CHANGE_APP="$VERSION_CHANGE_DIR/mac-arm64/FuturoPlayer.app"
# The released check installs the *published* DMG, so its receipts are kept
# apart from the local-build boot/play evidence in .local/phase30/. The
# historical desktop-v0.1.0 artifact still carries the retired LibFuturo Desktop
# name; the release phase re-pins this stage to the FuturoPlayer build.
readonly RELEASED_TAG="desktop-v0.1.0"
readonly RELEASED_DIR="$ROOT_DIR/.local/desktop-release/released"
readonly RELEASED_RECEIPT_DIR="$RECEIPT_DIR/released"
readonly RELEASED_PLAY_PROFILE="${TMPDIR:-/tmp}/lf-phase30-released-play-profile"

die() { printf 'error: %s\n' "$1" >&2; exit 1; }
note() { printf '%s\n' "$1"; }

usage() {
  printf '%s\n' \
    'usage: check-desktop-release.sh boot|launch|play|version-change|quarantine|released|all' >&2
}

TEMP_ROOTS=()
LAUNCH_PID=""
# Set once this script starts the app, so cleanup can quit it even when a later
# step fails before a pid is resolved. Cleared after a clean termination.
LAUNCHED_APP=""
# The release build to reinstall if a version-change leaves 0.1.1 installed on
# an error path; cmd_version_change clears it after its own successful restore.
RESTORE_RELEASE_APP=""
cleanup() {
  # Kill only the pid this script started, and only if it survived the bounded
  # TERM wait. A user-launched instance is never a target.
  if [[ -n "$LAUNCH_PID" ]] && kill -0 "$LAUNCH_PID" 2>/dev/null; then
    kill -TERM "$LAUNCH_PID" 2>/dev/null || true
    sleep 1
    kill -KILL "$LAUNCH_PID" 2>/dev/null || true
  fi
  # Fallback for the branch where the app started but no pid was ever resolved.
  # The pre-launch check proved no instance was running, so a bundle-scoped quit
  # can only target the app this script started. Never a pattern kill (CR-01).
  if [[ -n "$LAUNCHED_APP" && -z "$LAUNCH_PID" ]]; then
    /usr/bin/osascript -e 'tell application id "org.libfuturo.desktop" to quit' >/dev/null 2>&1 || true
  fi
  # Restore the release build if a version-change failed before reinstalling it
  # (WR-01).
  if [[ -n "$RESTORE_RELEASE_APP" && -d "$RESTORE_RELEASE_APP" ]]; then
    scripts/install-desktop-app.sh --app "$RESTORE_RELEASE_APP" >/dev/null 2>&1 || true
  fi
  if [[ ${#TEMP_ROOTS[@]} -gt 0 ]]; then
    local root
    for root in "${TEMP_ROOTS[@]}"; do
      if [[ -d "$root" ]]; then
        rm -rf "$root"
      fi
    done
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
# write player-identity.json with the package.json version, build the macOS app
# with --dir (no DMG, so the loop stays short), install it beside the native
# player, and smoke the installed copy. Reusing package-desktop.sh keeps the
# identity in step with the bundle after a version-change build.
build_and_install() {
  scripts/package-desktop.sh --mac --dir
  [[ -d "$APP_BUNDLE" ]] || die "the --dir build did not produce the app bundle"
  scripts/install-desktop-app.sh --app "$APP_BUNDLE"
}

new_temp_profile() {
  local root
  root="$(mktemp -d "${TMPDIR:-/tmp}/lf-release-check.XXXXXX")"
  TEMP_ROOTS+=("$root")
  local profile="$root/profile"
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
  # Refuse to qualify a build that is not the release: a version-change that left
  # 0.1.1 installed must not record a passing launch receipt for it (WR-01).
  local installed
  installed="$(installed_version)"
  [[ "$installed" == "0.1.0" ]] \
    || die "the installed app is $installed, expected 0.1.0; refusing to launch"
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
  # Record that this script started the app so cleanup can quit it even if a
  # later step fails before a pid is resolved (CR-01).
  if [[ "$launched" == true ]]; then
    LAUNCHED_APP=1
  fi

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

  # Resolve the running pid as soon as the bundle is visible, before the settle
  # wait, so the cleanup trap owns this script's app on every later failure path.
  # If it cannot be resolved, fail closed rather than falling back to a pattern
  # kill; cleanup's bundle-scoped quit covers the app it just started (CR-01).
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

  # Let the window show and the page load before the close path runs. The
  # production window persists its normal bounds on close, so a TERM before
  # ready would skip the only write. Bounded so a stuck launch cannot hang.
  sleep 5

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
    LAUNCHED_APP=""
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
  build_and_install
  # Recreate the shared profile so a stale save from an earlier run cannot pass.
  # This explicit path is passed with --profile, so the runner leaves it for the
  # version-change stage instead of deleting it.
  rm -rf "$PLAY_PROFILE"
  mkdir -p "$PLAY_PROFILE" "$RECEIPT_DIR"
  node scripts/run-desktop-smoke.mjs \
    --app "$INSTALLED_BIN" \
    --receipt-dir "$RECEIPT_DIR" \
    --profile "$PLAY_PROFILE" \
    --play \
    --skip-install
  note "ok play .local/phase30/play-a.json .local/phase30/play-b.json"
}

installed_version() {
  /usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' \
    "$INSTALLED_APP/Contents/Info.plist" 2>/dev/null || printf 'absent'
}

cmd_version_change() {
  [[ -d "$PLAY_PROFILE/LibFuturo Desktop" ]] \
    || die "run the play stage first: the shared profile is missing"
  [[ -d "$INSTALLED_APP" ]] || die "the installed app is missing: $INSTALLED_APP"
  local installed
  installed="$(installed_version)"
  [[ "$installed" == "0.1.0" ]] \
    || die "the installed app is $installed, expected 0.1.0; run the play stage first"

  # Build 0.1.1 beside the release candidate. --app-version writes the identity
  # with the effective version, so the app cannot report 0.1.0 from a stale file
  # (Pitfall 6). The payload stays 0.7.1.
  scripts/package-desktop.sh --mac --dir --app-version 0.1.1 --output desktop-dist/version-change
  [[ -d "$VERSION_CHANGE_APP" ]] || die "the 0.1.1 --dir build is missing"

  local plist_version asar_version identity_app module_version
  plist_version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' \
    "$VERSION_CHANGE_APP/Contents/Info.plist")"
  [[ "$plist_version" == "0.1.1" ]] || die "Info.plist says $plist_version, expected 0.1.1"
  asar_version="$(node -e '
const asar = require("@electron/asar");
const body = JSON.parse(asar.extractFile(process.argv[1], "package.json").toString("utf8"));
process.stdout.write(String(body.version));
' "$VERSION_CHANGE_APP/Contents/Resources/app.asar")"
  [[ "$asar_version" == "0.1.1" ]] || die "the asar package.json says $asar_version, expected 0.1.1"
  identity_app="$(node -e 'process.stdout.write(String(require(process.argv[1]).appVersion))' \
    "$VERSION_CHANGE_APP/Contents/Resources/player-identity.json")"
  module_version="$(node -e 'process.stdout.write(String(require(process.argv[1]).moduleVersion))' \
    "$VERSION_CHANGE_APP/Contents/Resources/player-identity.json")"
  [[ "$identity_app" == "0.1.1" ]] \
    || die "player-identity.json appVersion says $identity_app, expected 0.1.1"
  [[ "$module_version" == "0.7.1" ]] \
    || die "player-identity.json moduleVersion says $module_version, expected 0.7.1"

  # Install 0.1.1 over 0.1.0 and prove the save written by 0.1.0 is restored on
  # the same profile. The runner reads play-a.json from the receipt directory to
  # carry the expected revision into play-version.
  # From here the installed app is 0.1.1: arm the cleanup restore so any failure
  # in the runner or the reinstall still returns the release build to disk
  # (WR-01).
  RESTORE_RELEASE_APP="$APP_BUNDLE"
  scripts/install-desktop-app.sh --app "$VERSION_CHANGE_APP"
  node scripts/run-desktop-smoke.mjs \
    --app "$INSTALLED_BIN" \
    --receipt-dir "$RECEIPT_DIR" \
    --profile "$PLAY_PROFILE" \
    --stage play-version \
    --skip-install

  # Leave the installed state matching the release.
  [[ -d "$APP_BUNDLE" ]] || die "the 0.1.0 --dir build is missing; run the play stage first"
  scripts/install-desktop-app.sh --app "$APP_BUNDLE"
  RESTORE_RELEASE_APP=""
  note "ok version-change .local/phase30/play-version.json (0.1.0 reinstalled)"
}

cmd_quarantine() {
  [[ -d "$APP_BUNDLE" ]] || die "no built app to quarantine; run the play stage first"
  local quarantine_root
  quarantine_root="$(mktemp -d "${TMPDIR:-/tmp}/lf-quarantine.XXXXXX")"
  TEMP_ROOTS+=("$quarantine_root")
  local copy="$quarantine_root/FuturoPlayer.app"
  ditto "$APP_BUNDLE" "$copy"
  # Mark the copy as downloaded from the internet. Gatekeeper must class it
  # rejected while the ad-hoc signature still verifies, so "damaged" and
  # "rejected" stay distinguishable.
  xattr -w com.apple.quarantine "0083;00000000;Safari;" "$copy"
  xattr -r -w com.apple.quarantine "0083;00000000;Safari;" "$copy" 2>/dev/null || true

  local spctl_out spctl_code codesign_code
  set +e
  spctl_out="$(spctl --assess --type execute --verbose=4 "$copy" 2>&1)"
  spctl_code=$?
  codesign --verify --deep --strict "$copy" >/dev/null 2>&1
  codesign_code=$?
  set -e

  mkdir -p "$RECEIPT_DIR"
  node -e '
const { quarantineVerdict } = require("./electron/play-smoke.cjs");
const fs = require("node:fs");
const [file, spctlCode, spctlOut, codesignCode] = process.argv.slice(1);
const verdict = quarantineVerdict({
  spctlCode: Number(spctlCode),
  spctlOutput: spctlOut,
  codesignCode: Number(codesignCode),
});
const assertions = [
  ["spctl-rejected", verdict.spctlRejected],
  ["codesign-verifies", verdict.codesignVerified],
].map(([id, value]) => ({
  id, status: value ? "pass" : "fail", expected: true, observed: value,
}));
const summary = {
  pass: assertions.filter(assertion => assertion.status === "pass").length,
  fail: assertions.filter(assertion => assertion.status === "fail").length,
};
fs.writeFileSync(file, `${JSON.stringify({ schemaVersion: 1, stage: "quarantine", assertions, summary }, null, 2)}\n`);
if (!verdict.ok) process.exit(1);
' "$RECEIPT_DIR/quarantine.json" "$spctl_code" "$spctl_out" "$codesign_code"
  note "ok quarantine .local/phase30/quarantine.json"
}

cmd_released() {
  # Fetch the served DMG from the release. The published bytes, not the local
  # --dir build, are what boot and play must qualify.
  rm -rf "$RELEASED_DIR"
  mkdir -p "$RELEASED_DIR" "$RELEASED_RECEIPT_DIR"
  gh release download "$RELEASED_TAG" --pattern '*.dmg' -D "$RELEASED_DIR" >/dev/null
  local matches=()
  local line
  while IFS= read -r line; do
    matches+=("$line")
  done < <(find "$RELEASED_DIR" -maxdepth 1 -type f -name '*.dmg' -print)
  [[ ${#matches[@]} -eq 1 ]] || die "expected exactly one published DMG, found ${#matches[@]}"
  local dmg="${matches[0]}"

  scripts/install-desktop-app.sh --dmg "$dmg"
  local version
  version="$(installed_version)"
  [[ "$version" == "0.1.0" ]] || die "the installed app is $version, expected 0.1.0"

  # Boot on a fresh temporary profile, then play on its own explicit profile so
  # the two launches share a save without touching the local-build evidence.
  local profile
  profile="$(new_temp_profile)"
  node scripts/run-desktop-smoke.mjs \
    --app "$INSTALLED_BIN" \
    --receipt "$RELEASED_RECEIPT_DIR/boot.json" \
    --profile "$profile" \
    --stage boot \
    --skip-install

  rm -rf "$RELEASED_PLAY_PROFILE"
  mkdir -p "$RELEASED_PLAY_PROFILE"
  node scripts/run-desktop-smoke.mjs \
    --app "$INSTALLED_BIN" \
    --receipt-dir "$RELEASED_RECEIPT_DIR" \
    --profile "$RELEASED_PLAY_PROFILE" \
    --play \
    --skip-install

  note "ok released .local/phase30/released/boot.json play-a.json play-b.json (installed $version)"
}

main() {
  case "${1:-}" in
    boot) cmd_boot ;;
    launch) cmd_launch ;;
    play) cmd_play ;;
    version-change) cmd_version_change ;;
    quarantine) cmd_quarantine ;;
    released) cmd_released ;;
    all)
      cmd_boot
      cmd_launch
      cmd_play
      cmd_version_change
      cmd_quarantine
      ;;
    *)
      usage
      exit 2
      ;;
  esac
}

main "$@"

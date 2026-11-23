#!/usr/bin/env bash
set -euo pipefail

usage() {
  printf '%s\n' 'Usage: scripts/check-browser-host-worktree.sh all|host-tracer|host-content|host-input|host-input-audio|host-lifecycle|host-saves|host-ui|mac-player-build|mac-player-smoke|mac-player' >&2
}

if [[ $# -ne 1 || ! "$1" =~ ^(all|host-tracer|host-content|host-input|host-input-audio|host-lifecycle|host-saves|host-ui|mac-player-build|mac-player-smoke|mac-player)$ ]]; then
  usage
  exit 2
fi
readonly SCENARIO="$1"
readonly ROOT_DIR="$(git rev-parse --show-toplevel 2>/dev/null || true)"
readonly BROWSER_CACHE_DIR="$ROOT_DIR/build/browser-host-cache"
if [[ -z "$ROOT_DIR" ]]; then
  printf '%s\n' 'error: could not determine the repository root' >&2
  exit 2
fi
readonly SOURCE_CHECKOUT_HEAD="$(git -C "$ROOT_DIR" rev-parse HEAD)"
if ! git -C "$ROOT_DIR" check-ignore -q build/browser-host-cache/browser-artifact.zip; then
  printf '%s\n' 'error: build/ is not ignored; refusing to write browser cache artifacts there' >&2
  exit 2
fi
mkdir -p "$BROWSER_CACHE_DIR"

if ! SNAPSHOT_DIR="$(mktemp -d "${TMPDIR:-/tmp}/libfuturo-browser-host.XXXXXX")"; then
  printf '%s\n' 'error: could not allocate a temporary browser worktree snapshot' >&2
  exit 1
fi
readonly SNAPSHOT_DIR
readonly EVIDENCE_DIR="$ROOT_DIR/build/browser-host-worktree/${SCENARIO}-$(date -u +%Y%m%dT%H%M%SZ)-$$"
record_preservation_failure() {
  local description="$1" status="$2"
  printf 'error: browser evidence %s failed (status %s)\n' "$description" "$status" >&2
  if (( preserve_status == 0 )); then preserve_status="$status"; fi
  return 0
}
preserve_evidence_command() {
  local description="$1" status
  shift
  if "$@"; then
    return 0
  else
    status="$?"
    record_preservation_failure "$description" "$status"
    return 0
  fi
}
preserve_evidence() {
  local preserve_status=0 route_dir source_evidence destination report write_status
  preserve_evidence_command 'create the evidence directory' mkdir -p "$EVIDENCE_DIR"
  for route_dir in "$SNAPSHOT_DIR"/build/browser-package/*; do
    [[ -d "$route_dir/evidence" ]] || continue
    source_evidence="$route_dir/evidence"
    destination="$EVIDENCE_DIR"
    preserve_evidence_command 'create browser evidence directory' mkdir -p "$destination"
    for report in image-pull.log compile-route.log consumer-report.json browser-report.json \
                  browser-qualification.json browser-process.log browser-runtime-packages.txt \
                  host-ui-mobile.png host-ui-desktop.png; do
      if [[ -f "$source_evidence/$report" ]]; then
        preserve_evidence_command "copy $report" cp -p "$source_evidence/$report" "$destination/$report"
      fi
    done
    if [[ -d "$source_evidence/qualification" ]]; then
      preserve_evidence_command 'copy qualification evidence' cp -pR "$source_evidence/qualification" "$destination/qualification"
    fi
    printf 'Preserved browser scenario evidence: %s\n' "${destination#"$ROOT_DIR"/}"
    break
  done
  if [[ "$SCENARIO" == mac-player-build || "$SCENARIO" == mac-player-smoke || "$SCENARIO" == mac-player ]]; then
    local player_run player_evidence player_assets player_destination
    local -a player_runs=()
    for player_run in "$SNAPSHOT_DIR"/build/browser-macos-player/*; do
      [[ -d "$player_run" ]] || continue
      player_runs+=("$player_run")
    done
    if (( ${#player_runs[@]} != 1 )); then
      printf 'Mac player diagnostic: expected one build run, found %s\n' "${#player_runs[@]}" >&2
      record_preservation_failure 'identify the Mac player build evidence' 1
    else
      player_run="${player_runs[0]}"
      player_evidence="$player_run/evidence"
      player_assets="$player_run/player-build/assets"
      player_destination="$EVIDENCE_DIR/mac-player-build"
      if [[ ! -s "$player_evidence/mac-player-build.json" || ! -d "$player_assets" ]]; then
        printf '%s\n' 'error: the Mac player route did not preserve a build report and assets' >&2
        record_preservation_failure 'validate Mac player build evidence' 1
      else
        preserve_evidence_command 'create Mac player evidence directories' mkdir -p "$player_destination/assets" "$player_destination/evidence"
        preserve_evidence_command 'copy Mac player assets' cp -pR "$player_assets"/. "$player_destination/assets/"
        for report in mac-player-build.json mac-player-qualification.json api7-consumer-report.json \
                      api7-package-route.log player-build.log artifact-sha256.txt mac-player-fixtures \
                      chrome.log mac-player-default.png mac-player-320.png mac-player-200-percent.png; do
          if [[ -f "$player_evidence/$report" ]]; then
            preserve_evidence_command "copy Mac player $report" cp -p "$player_evidence/$report" "$player_destination/evidence/$report"
          fi
        done
        if PLAYER_PRESERVED_ASSETS="${player_destination#"$ROOT_DIR"/}/assets" \
          node - "$player_destination/evidence/mac-player-build.json" <<'NODE'
const fs = require("node:fs");
const reportPath = process.argv[2];
const report = JSON.parse(fs.readFileSync(reportPath, "utf8"));
report.preserved_assets_directory = process.env.PLAYER_PRESERVED_ASSETS;
fs.writeFileSync(reportPath, `${JSON.stringify(report, null, 2)}\n`, { mode: 0o600 });
NODE
        then
          :
        else
          write_status="$?"
          record_preservation_failure 'update the Mac player build report' "$write_status"
        fi
        printf 'Preserved Mac player assets and build report: %s\n' "${player_destination#"$ROOT_DIR"/}"
      fi
    fi
  fi
  if [[ -d "$SNAPSHOT_DIR/.git" ]]; then
    if printf 'scenario=%s snapshot_kind=worktree-snapshot checkout_head=%s synthetic_commit=%s synthetic_tree=%s\n' \
      "$SCENARIO" "$SOURCE_CHECKOUT_HEAD" \
      "$(git -C "$SNAPSHOT_DIR" rev-parse HEAD 2>/dev/null || printf unknown)" \
      "$(git -C "$SNAPSHOT_DIR" rev-parse 'HEAD^{tree}' 2>/dev/null || printf unknown)" \
      > "$EVIDENCE_DIR/snapshot.txt"; then
      :
    else
      write_status="$?"
      record_preservation_failure 'write the snapshot identity' "$write_status"
    fi
  fi
  return "$preserve_status"
}
cleanup() {
  local route_status="$?" preserve_status=0 snapshot_status=0
  trap - EXIT
  if preserve_evidence; then
    :
  else
    preserve_status="$?"
    printf 'error: evidence preservation failed (status %s)\n' "$preserve_status" >&2
  fi
  if rm -rf "$SNAPSHOT_DIR"; then
    :
  else
    snapshot_status="$?"
    printf 'error: browser snapshot removal failed (status %s): %s\n' \
      "$snapshot_status" "$SNAPSHOT_DIR" >&2
  fi
  if (( route_status != 0 )); then exit "$route_status"; fi
  if (( preserve_status != 0 )); then exit "$preserve_status"; fi
  exit "$snapshot_status"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

# Recreate tracked worktree contents, including edits, while excluding generated
# build output. Only the two planned new source files may enter as untracked files;
# unrelated user files and planning metadata never enter the synthetic snapshot.
while IFS= read -r -d '' relative_path; do
  case "$relative_path" in
    .git/*|build/*) continue ;;
  esac
  source_path="$ROOT_DIR/$relative_path"
  if [[ -e "$source_path" || -L "$source_path" ]]; then
    destination="$SNAPSHOT_DIR/$relative_path"
    mkdir -p "$(dirname "$destination")"
    cp -pR "$source_path" "$destination"
  fi
done < <(git -C "$ROOT_DIR" ls-files -z)

for relative_path in \
  tests/browser/mac-player.mjs \
  tests/browser/mac-player-evidence.mjs \
  tests/browser/mac-player-evidence.test.mjs \
  tests/browser/mac-player-fixtures.c; do
  if [[ -f "$ROOT_DIR/$relative_path" ]] &&
     ! git -C "$ROOT_DIR" ls-files --error-unmatch -- "$relative_path" >/dev/null 2>&1; then
    destination="$SNAPSHOT_DIR/$relative_path"
    mkdir -p "$(dirname "$destination")"
    cp -p "$ROOT_DIR/$relative_path" "$destination"
  fi
done

for relative_path in \
  tests/web-consumer/consumer-host.js \
  tests/browser/qualification.mjs \
  tests/browser/qualification.test.mjs \
  scripts/check-browser-host-worktree.sh; do
  if [[ -f "$ROOT_DIR/$relative_path" ]] &&
     ! git -C "$ROOT_DIR" ls-files --error-unmatch -- "$relative_path" >/dev/null 2>&1; then
    destination="$SNAPSHOT_DIR/$relative_path"
    mkdir -p "$(dirname "$destination")"
    cp -p "$ROOT_DIR/$relative_path" "$destination"
  fi
done

git -C "$SNAPSHOT_DIR" init --quiet
git -C "$SNAPSHOT_DIR" config user.name 'LibFuturo Browser Check'
git -C "$SNAPSHOT_DIR" config user.email 'browser-check@localhost'
git -C "$SNAPSHOT_DIR" add --all
git -C "$SNAPSHOT_DIR" commit --quiet -m "test: isolated browser host worktree snapshot"
if [[ -n "$(git -C "$SNAPSHOT_DIR" status --porcelain --untracked-files=all)" ]]; then
  printf '%s\n' 'error: synthetic browser snapshot is not clean' >&2
  exit 2
fi

printf 'Browser worktree snapshot: scenario=%s source=%s\n' \
  "$SCENARIO" "$(git -C "$SNAPSHOT_DIR" rev-parse --short HEAD)"
if [[ "$SCENARIO" == all ]]; then
  (cd "$SNAPSHOT_DIR" && \
    LIBFUTURO_SOURCE_SNAPSHOT=worktree-snapshot \
    LIBFUTURO_BROWSER_CACHE_DIR="$BROWSER_CACHE_DIR" \
    scripts/check-browser-package.sh)
elif [[ "$SCENARIO" == mac-player-build || "$SCENARIO" == mac-player-smoke || "$SCENARIO" == mac-player ]]; then
  player_mode=build-only
  [[ "$SCENARIO" == mac-player-smoke ]] && player_mode=smoke
  [[ "$SCENARIO" == mac-player ]] && player_mode=qualify
  (cd "$SNAPSHOT_DIR" && \
    LIBFUTURO_SOURCE_SNAPSHOT=worktree-snapshot \
    LIBFUTURO_CHECKOUT_HEAD="$SOURCE_CHECKOUT_HEAD" \
    LIBFUTURO_CHECKOUT_ROOT="$ROOT_DIR" \
    LIBFUTURO_BROWSER_CACHE_DIR="$BROWSER_CACHE_DIR" \
    scripts/check-browser-macos-player.sh "--$player_mode")
else
  (cd "$SNAPSHOT_DIR" && \
    LIBFUTURO_SOURCE_SNAPSHOT=worktree-snapshot \
    LIBFUTURO_BROWSER_CACHE_DIR="$BROWSER_CACHE_DIR" \
    scripts/check-browser-package.sh "--scenario=$SCENARIO")
fi

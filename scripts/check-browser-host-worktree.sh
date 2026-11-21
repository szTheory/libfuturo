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

readonly SNAPSHOT_DIR="$(mktemp -d "${TMPDIR:-/tmp}/libfuturo-browser-host.XXXXXX")"
readonly EVIDENCE_DIR="$ROOT_DIR/build/browser-host-worktree/${SCENARIO}-$(date -u +%Y%m%dT%H%M%SZ)-$$"
preserve_evidence() {
  local route_dir source_evidence destination
  for route_dir in "$SNAPSHOT_DIR"/build/browser-package/*; do
    [[ -d "$route_dir/evidence" ]] || continue
    source_evidence="$route_dir/evidence"
    destination="$EVIDENCE_DIR"
    mkdir -p "$destination"
    for report in image-pull.log compile-route.log consumer-report.json browser-report.json \
                  browser-qualification.json \
                  browser-process.log browser-runtime-packages.txt \
                  host-ui-mobile.png host-ui-desktop.png; do
      if [[ -f "$source_evidence/$report" ]]; then
        cp -p "$source_evidence/$report" "$destination/$report"
      fi
    done
    if [[ -d "$source_evidence/qualification" ]]; then
      cp -pR "$source_evidence/qualification" "$destination/qualification"
    fi
    printf 'scenario=%s snapshot_kind=worktree-snapshot checkout_head=%s synthetic_commit=%s synthetic_tree=%s\n' \
      "$SCENARIO" "$SOURCE_CHECKOUT_HEAD" \
      "$(git -C "$SNAPSHOT_DIR" rev-parse HEAD 2>/dev/null || printf unknown)" \
      "$(git -C "$SNAPSHOT_DIR" rev-parse 'HEAD^{tree}' 2>/dev/null || printf unknown)" \
      > "$destination/snapshot.txt"
    printf 'Preserved browser scenario evidence: %s\n' \
      "${destination#"$ROOT_DIR"/}"
    break
  done
  if [[ "$SCENARIO" == mac-player-build || "$SCENARIO" == mac-player-smoke || "$SCENARIO" == mac-player ]]; then
    local player_run player_evidence player_assets destination
    local -a player_runs=()
    for player_run in "$SNAPSHOT_DIR"/build/browser-macos-player/*; do
      [[ -d "$player_run" ]] || continue
      player_runs+=("$player_run")
    done
    if (( ${#player_runs[@]} != 1 )); then
      printf 'Mac player diagnostic: expected one build run, found %s\n' "${#player_runs[@]}" >&2
      return 0
    fi
    player_run="${player_runs[0]}"
    player_evidence="$player_run/evidence"
    player_assets="$player_run/player-build/assets"
    destination="$EVIDENCE_DIR/mac-player-build"
    if [[ ! -s "$player_evidence/mac-player-build.json" || ! -d "$player_assets" ]]; then
      printf '%s\n' 'error: the Mac player route did not preserve a build report and assets' >&2
      return 1
    fi
    mkdir -p "$destination/assets" "$destination/evidence"
    cp -pR "$player_assets"/. "$destination/assets/"
    for report in mac-player-build.json mac-player-qualification.json api7-consumer-report.json \
                  api7-package-route.log player-build.log artifact-sha256.txt mac-player-fixtures \
                  chrome.log mac-player-default.png mac-player-320.png mac-player-200-percent.png; do
      if [[ -f "$player_evidence/$report" ]]; then
        cp -p "$player_evidence/$report" "$destination/evidence/$report"
      fi
    done
    PLAYER_PRESERVED_ASSETS="${destination#"$ROOT_DIR"/}/assets" \
      node - "$destination/evidence/mac-player-build.json" <<'NODE'
const fs = require("node:fs");
const reportPath = process.argv[2];
const report = JSON.parse(fs.readFileSync(reportPath, "utf8"));
report.preserved_assets_directory = process.env.PLAYER_PRESERVED_ASSETS;
fs.writeFileSync(reportPath, `${JSON.stringify(report, null, 2)}\n`, { mode: 0o600 });
NODE
    printf 'Preserved Mac player assets and build report: %s\n' \
      "${destination#"$ROOT_DIR"/}"
  fi
}
cleanup() {
  preserve_evidence
  rm -rf "$SNAPSHOT_DIR"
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

#!/usr/bin/env bash
set -euo pipefail

usage() {
  printf '%s\n' 'Usage: scripts/check-browser-host-worktree.sh api7-package|all|host-tracer|host-content|host-input|host-input-audio|host-lifecycle|host-saves|host-ui|firefox-feasibility' >&2
}

if [[ $# -ne 1 || ! "$1" =~ ^(api7-package|all|host-tracer|host-content|host-input|host-input-audio|host-lifecycle|host-saves|host-ui|firefox-feasibility)$ ]]; then
  usage
  exit 2
fi
readonly SCENARIO="$1"
readonly ROOT_DIR="$(git rev-parse --show-toplevel 2>/dev/null || true)"
if [[ -z "$ROOT_DIR" ]]; then
  printf '%s\n' 'error: could not determine the repository root' >&2
  exit 2
fi
readonly BROWSER_CACHE_DIR="$ROOT_DIR/build/browser-host-cache"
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
  local preserve_status=0 route_dir source_evidence destination route_name route_id report_tree_destination
  preserve_evidence_command 'create the evidence directory' mkdir -p "$EVIDENCE_DIR"
  for route_dir in "$SNAPSHOT_DIR"/build/browser-package/*; do
    [[ -d "$route_dir/evidence" ]] || continue
    source_evidence="$route_dir/evidence"
    route_id="$(basename "$route_dir")"
    if [[ -f "$source_evidence/browser-qualification.json" || -f "$source_evidence/api7-preflight.log" ]]; then
      route_name=api8-browser
    elif [[ -f "$source_evidence/api7-consumer.log" ]]; then
      route_name=api7-package
    else
      route_name="route-$(basename "$route_dir")"
    fi
    destination="$EVIDENCE_DIR/$route_name"
    preserve_evidence_command "create $route_name evidence directory" mkdir -p "$destination"
    if [[ "$SCENARIO" == all ]]; then
      # Keep the canonical aggregate's build/browser-package/<run>/evidence
      # references resolvable from the preserved API8 report directory.
      report_tree_destination="$EVIDENCE_DIR/api8-browser/build/browser-package/$route_id/evidence"
      preserve_evidence_command 'create the API 8 report evidence tree' mkdir -p "$report_tree_destination"
    else
      report_tree_destination=""
    fi
    for report in image-pull.log compile-route.log runner-observations.json consumer-report.json browser-report.json \
                  browser-qualification.json canonical-route-report.json api7-preflight.log \
                  browser-process.log browser-runtime-packages.txt \
                  firefox-feasibility.json firefox-runtime-packages.txt \
                  firefox-manifest-signature.status firefox-manifest-signature.log \
                  firefox-SHA256SUMS firefox-SHA256SUMS.asc firefox-release-key.asc \
                  geckodriver-release.json geckodriver-commit.json \
                  api7-package-timings.json api7-relocated-consumer.log \
                  api7-consumer.log api7-metadata-mismatch.log \
                  host-ui-mobile.png host-ui-desktop.png; do
      if [[ -f "$source_evidence/$report" ]]; then
        preserve_evidence_command "copy $route_name/$report" cp -p "$source_evidence/$report" "$destination/$report"
        if [[ -n "$report_tree_destination" ]]; then
          preserve_evidence_command "copy API 8 report tree $report" cp -p "$source_evidence/$report" "$report_tree_destination/$report"
        fi
      fi
    done
    if [[ -d "$source_evidence/qualification" ]]; then
      preserve_evidence_command "copy $route_name/qualification" cp -pR "$source_evidence/qualification" "$destination/qualification"
      if [[ -n "$report_tree_destination" ]]; then
        preserve_evidence_command 'copy API 8 report tree qualification' cp -pR "$source_evidence/qualification" "$report_tree_destination/qualification"
      fi
    fi
    printf 'Preserved browser scenario evidence: %s\n' \
      "${destination#"$ROOT_DIR"/}"
  done
  if [[ -d "$SNAPSHOT_DIR/.git" ]]; then
    if printf 'scenario=%s snapshot_kind=worktree-snapshot checkout_head=%s synthetic_commit=%s synthetic_tree=%s\n' \
      "$SCENARIO" "$SOURCE_CHECKOUT_HEAD" \
      "$(git -C "$SNAPSHOT_DIR" rev-parse HEAD 2>/dev/null || printf unknown)" \
      "$(git -C "$SNAPSHOT_DIR" rev-parse 'HEAD^{tree}' 2>/dev/null || printf unknown)" \
      > "$EVIDENCE_DIR/snapshot.txt"; then
      :
    else
      local write_status="$?"
      record_preservation_failure 'write the snapshot identity' "$write_status"
    fi
    printf 'Preserved browser source snapshot identity: %s\n' \
      "${EVIDENCE_DIR#"$ROOT_DIR"/}/snapshot.txt"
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
# build output. Only explicitly allowlisted new source files may enter as
# untracked files; unrelated user files and planning metadata never enter.
while IFS= read -r -d '' relative_path; do
  case "$relative_path" in
    .git/*|build/*|.planning/*) continue ;;
  esac
  source_path="$ROOT_DIR/$relative_path"
  if [[ -e "$source_path" || -L "$source_path" ]]; then
    destination="$SNAPSHOT_DIR/$relative_path"
    mkdir -p "$(dirname "$destination")"
    cp -pR "$source_path" "$destination"
  fi
done < <(git -C "$ROOT_DIR" ls-files -z)

for relative_path in \
  tests/web-consumer/consumer-host.js \
  scripts/check-browser-api7-consumer.sh \
  tests/browser/qualification.mjs \
  tests/browser/qualification.test.mjs \
  tests/browser/firefox-feasibility.mjs \
  tests/browser/firefox-feasibility.test.mjs \
  scripts/check-browser-firefox-feasibility.sh \
  scripts/check-browser-host-worktree.sh \
  tests/installed-consumer/muhtari_api7_web_consumer.c \
  tests/installed-consumer/muhtari_web_fixture.h \
  tests/installed-consumer/muhtari_reset_fixture.h \
  tests/installed-consumer/muhtari_two_button_fixture.h \
  tests/installed-consumer/muhtari_select_fixture.h \
  tests/installed-consumer/api7-web-consumer/CMakeLists.txt; do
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
elif [[ "$SCENARIO" == firefox-feasibility ]]; then
  (cd "$SNAPSHOT_DIR" && \
    LIBFUTURO_SOURCE_SNAPSHOT=worktree-snapshot \
    LIBFUTURO_BROWSER_CACHE_DIR="$BROWSER_CACHE_DIR" \
    scripts/check-browser-package.sh --firefox-feasibility-only)
elif [[ "$SCENARIO" == api7-package ]]; then
  (cd "$SNAPSHOT_DIR" && \
    LIBFUTURO_SOURCE_SNAPSHOT=worktree-snapshot \
    LIBFUTURO_BROWSER_CACHE_DIR="$BROWSER_CACHE_DIR" \
    scripts/check-browser-package.sh --api7-package-only)
else
  (cd "$SNAPSHOT_DIR" && \
    LIBFUTURO_SOURCE_SNAPSHOT=worktree-snapshot \
    LIBFUTURO_BROWSER_CACHE_DIR="$BROWSER_CACHE_DIR" \
    scripts/check-browser-package.sh "--scenario=$SCENARIO")
fi

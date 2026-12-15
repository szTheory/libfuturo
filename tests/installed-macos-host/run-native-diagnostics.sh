#!/bin/sh
# Supervised native diagnostics journeys for the installed macOS host.
#
# Each mode launches one installed_macos_host instance through the exact
# native_smoke_supervisor LaunchServices protocol. The app drives the journey
# itself and reports a per-mode result marker; this script validates the
# observable bundle shape with the Phase 15 verifier after the exact instance
# terminates.
set -eu

SCRIPT_DIR=$(CDPATH='' cd "$(dirname "$0")" && pwd -P)

if [ "$#" -ne 3 ]; then
  echo "native diagnostics: expected app bundle, Nesturbator fixture emitter, and supervisor path" >&2
  exit 2
fi

APP_BUNDLE=$1
FIXTURE_EMITTER=$2
SUPERVISOR=$3

if [ ! -d "$APP_BUNDLE" ]; then
  echo "native diagnostics: app bundle is missing: $APP_BUNDLE" >&2
  exit 2
fi
if [ ! -x "$FIXTURE_EMITTER" ]; then
  echo "native diagnostics: fixture emitter is missing or not executable: $FIXTURE_EMITTER" >&2
  exit 2
fi
if [ ! -x "$SUPERVISOR" ]; then
  echo "native diagnostics: supervisor is missing or not executable: $SUPERVISOR" >&2
  exit 2
fi

. "$SCRIPT_DIR/native-smoke-cleanup.sh"

TEMP_ROOT=${TMPDIR:-/tmp}
SCRATCH=$(/usr/bin/mktemp -d "$TEMP_ROOT/libfuturo-native-diagnostics.XXXXXX")
FIXTURE=$SCRATCH/nesturbator-generated-nrom-diagnostics.nes
# A path that is never created, used to drive a real content-read failure.
MISSING_CONTENT=$SCRATCH/missing-content.nes
# Content that fails before a core instance exists (profile rejection) and a
# valid NES header with an unsupported mapper that fails at load (session create).
MALFORMED_CONTENT=$SCRATCH/malformed.nes
UNSUPPORTED_MAPPER_CONTENT=$SCRATCH/unsupported-mapper.nes
FIFO=$SCRATCH/supervisor-control
STATUS=$SCRATCH/supervisor-status
SUPERVISOR_PID=
SUPERVISOR_SEQUENCE=0
CURRENT_MODE=
CURRENT_RESULT=
DELETE_FAILURE_NAME=
# Count every journey runner invocation exactly once. The recovery-seed setup
# launch calls launch_mode directly and is intentionally not counted.
JOURNEYS_RUN=0
# One preference suite per run so the recovery offer marker is isolated from the
# user's real preferences and removed with the other run-owned state.
RECOVERY_SUITE=
# One preference suite per save journey, cleaned up with the scratch root.
SAVE_DEFAULTS_SUITE=

fail_mode() {
  printf 'native_diagnostics: fail mode=%s detail=%s\n' "$CURRENT_MODE" "$1" >&2
  # The app's progress log names the failed journey phase; scratch is not
  # uploaded from CI, so print it with the failure.
  if [ -n "$CURRENT_RESULT" ] && [ -f "$CURRENT_RESULT.progress" ]; then
    /bin/cat "$CURRENT_RESULT.progress" >&2
  fi
  exit 1
}

count_journey() {
  JOURNEYS_RUN=$((JOURNEYS_RUN + 1))
}

test_app_is_running() {
  native_smoke_supervisor_app_is_running "$STATUS"
}

cleanup_sleep() {
  /bin/sleep "$1"
}

reap_supervisor() {
  if wait "$1" 2>/dev/null; then
    return 0
  fi
  echo "native diagnostics: supervisor exited with status $?" >&2
  return 2
}

request_test_app_termination() {
  case "${1:-}" in
    TERMINATE) ACTION=TERMINATE ;;
    FORCE_TERMINATE) ACTION=FORCE_TERMINATE ;;
    *) echo 'native diagnostics: invalid termination request' >&2; return 2 ;;
  esac
  if test_app_is_running; then
    :
  else
    TEST_APP_STATUS=$?
    [ "$TEST_APP_STATUS" -eq 1 ] && return 0
    return 2
  fi
  SUPERVISOR_SEQUENCE=$((SUPERVISOR_SEQUENCE + 1))
  if ! printf '%s %s\n' "$ACTION" "$SUPERVISOR_SEQUENCE" >&3; then
    echo 'native diagnostics: could not send a termination request' >&2
    return 2
  fi
  ATTEMPT=0
  while [ "$ATTEMPT" -lt 20 ]; do
    if native_smoke_read_supervisor_state "$STATUS" && \
        [ "$smoke_supervisor_ack" -ge "$SUPERVISOR_SEQUENCE" ]; then
      return 0
    fi
    /bin/sleep 0.1
    ATTEMPT=$((ATTEMPT + 1))
  done
  echo 'native diagnostics: supervisor did not acknowledge termination' >&2
  return 2
}

stop_current_app() {
  if [ -z "$SUPERVISOR_PID" ]; then
    return 0
  fi
  if native_smoke_stop_supervised_app \
      "$SUPERVISOR_PID" request_test_app_termination test_app_is_running \
      cleanup_sleep 50 50 reap_supervisor; then
    SUPERVISOR_PID=
    return 0
  fi
  return $?
}

cleanup() {
  STATUS_CODE=$?
  trap - EXIT
  if [ "$STATUS_CODE" -ne 0 ]; then
    if ! stop_current_app; then
      echo "native diagnostics: preserving scratch after cleanup uncertainty: $SCRATCH" >&2
      exit "$STATUS_CODE"
    fi
    echo "native diagnostics: preserving scratch for diagnosis: $SCRATCH" >&2
  else
    if ! stop_current_app; then
      echo "native diagnostics: preserving scratch after cleanup uncertainty: $SCRATCH" >&2
      exit 1
    fi
    # Remove only the run-owned scratch root created above; never enumerate or
    # delete anything else.
    case "$SCRATCH" in
      */libfuturo-native-diagnostics.*)
        /bin/rm -rf "$SCRATCH"
        ;;
      *)
        echo "native diagnostics: refusing to remove unexpected scratch path: $SCRATCH" >&2
        exit 1
        ;;
    esac
    if [ -n "$RECOVERY_SUITE" ]; then
      /usr/bin/defaults delete "$RECOVERY_SUITE" >/dev/null 2>&1 || true
    fi
    if [ -n "$SAVE_DEFAULTS_SUITE" ]; then
      /usr/bin/defaults delete "$SAVE_DEFAULTS_SUITE" >/dev/null 2>&1 || true
    fi
  fi
  exec 3>&- || true
  exit "$STATUS_CODE"
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

if ! "$FIXTURE_EMITTER" --emit-nrom-file "$FIXTURE" >/dev/null; then
  echo 'native diagnostics: could not generate the Nesturbator fixture' >&2
  exit 1
fi

# Malformed-but-.nes content: rejected before a core instance exists.
/usr/bin/python3 -B - "$MALFORMED_CONTENT" <<'PY'
import pathlib, sys
pathlib.Path(sys.argv[1]).write_bytes(b"not an NES image\n")
PY
# A valid NES header (16-byte header + 16 KiB PRG + 8 KiB CHR) carrying an
# unsupported mapper in flags6 bits 4-7, so the core is created then fails load.
/usr/bin/python3 -B - "$UNSUPPORTED_MAPPER_CONTENT" <<'PY'
import pathlib, sys
data = bytearray(16 + 16384 + 8192)
data[0:4] = b"NES\x1a"
data[4] = 1
data[6] = 0x10
pathlib.Path(sys.argv[1]).write_bytes(bytes(data))
PY

/usr/bin/mkfifo "$FIFO"
exec 3<> "$FIFO"

launch_supervisor() {
  MODE=$1
  ROOT=$2
  RESULT=$3
  CONTENT=$4
  DEFAULTS_SUITE=$5
  CURRENT_MODE=$MODE
  CURRENT_RESULT=$RESULT
  SUPERVISOR_PID=
  : > "$STATUS"
  set -- --test-diagnostics "$MODE" \
    --test-diagnostics-root "$ROOT" \
    --test-result-file "$RESULT"
  if [ -n "$CONTENT" ]; then
    set -- --content "$CONTENT" "$@"
  fi
  if [ -n "$DEFAULTS_SUITE" ]; then
    set -- "$@" --test-defaults-suite "$DEFAULTS_SUITE"
  fi
  case "$MODE" in
    copy-report|copy-report-failure)
      # A named pasteboard keeps the user's general pasteboard untouched; the
      # copy output lets this script compare the copied bytes independently.
      set -- "$@" --test-pasteboard-name \
        "libfuturo.native-diagnostics.$MODE.$$" \
        --test-copy-output "$SCRATCH/copy-output-$MODE.txt"
      ;;
    save-report-new)
      # Inject an OK response naming a destination folder that does not exist
      # yet; the publication helper must create it.
      set -- "$@" --test-save-response ok \
        --test-save-path "$SCRATCH/saved-report-new"
      ;;
    save-report-existing)
      # Pre-create the destination with a stale pair and an unrelated file.
      SAVE_EXISTING=$SCRATCH/saved-report-existing
      /bin/mkdir -p "$SAVE_EXISTING"
      printf 'stale text\n' > "$SAVE_EXISTING/report.txt"
      printf 'stale json\n' > "$SAVE_EXISTING/report.json"
      printf 'unrelated\n' > "$SAVE_EXISTING/keep.txt"
      printf 'unrelated\n' > "$SCRATCH/save-existing-keep.expected"
      /bin/chmod 700 "$SAVE_EXISTING"
      /bin/chmod 600 "$SAVE_EXISTING/report.txt" "$SAVE_EXISTING/report.json" \
        "$SAVE_EXISTING/keep.txt"
      set -- "$@" --test-save-response ok --test-save-path "$SAVE_EXISTING"
      ;;
    save-cancel)
      set -- "$@" --test-save-response cancel \
        --test-save-path "$SCRATCH/saved-report-cancel"
      ;;
    save-failure)
      # Pre-create the destination with a prior pair and an unrelated file,
      # then force a publication failure after the first staged file.
      SAVE_FAILURE=$SCRATCH/saved-report-failure
      /bin/mkdir -p "$SAVE_FAILURE"
      printf 'prior text\n' > "$SAVE_FAILURE/report.txt"
      printf 'prior json\n' > "$SAVE_FAILURE/report.json"
      printf 'unrelated\n' > "$SAVE_FAILURE/keep.txt"
      printf 'prior text\n' > "$SCRATCH/save-failure-text.expected"
      printf 'prior json\n' > "$SCRATCH/save-failure-json.expected"
      /bin/chmod 700 "$SAVE_FAILURE"
      /bin/chmod 600 "$SAVE_FAILURE/report.txt" "$SAVE_FAILURE/report.json" \
        "$SAVE_FAILURE/keep.txt"
      set -- "$@" --test-save-response ok --test-save-path "$SAVE_FAILURE" \
        --test-save-failure
      ;;
    retention-prune|retention-prune-failure)
      # Name the seeded oldest finalized bundle that must survive the prune.
      set -- "$@" --test-inspected-bundle \
        "$SCRATCH/root-$MODE/2026-01-01T00-00-01"
      ;;
    delete-all-partial)
      # Force exactly one seeded bundle to fail deletion, and protect it as the
      # inspected bundle so the journey can assert the partial delete does not
      # drop inspect protection for surviving evidence.
      set -- "$@" --test-delete-failure "$DELETE_FAILURE_NAME" \
        --test-inspected-bundle "$SCRATCH/root-$MODE/fail-bundle"
      ;;
    save-failure-record)
      # Save a completed failure record through the save-panel seam.
      set -- "$@" --test-save-response ok \
        --test-save-path "$SCRATCH/saved-failure-record"
      ;;
  esac
  "$SUPERVISOR" "$STATUS" "$APP_BUNDLE" -- "$@" <&3 &
  SUPERVISOR_PID=$!
}

launch_mode() {
  MODE=$1
  ROOT=$2
  RESULT=$3
  CONTENT=$4
  DEFAULTS_SUITE=${5:-}
  /bin/mkdir -p "$ROOT"
  launch_supervisor "$MODE" "$ROOT" "$RESULT" "$CONTENT" "$DEFAULTS_SUITE"
}

# Mirrors launch_mode but never creates the root, so the app's read-only scan
# can be shown to leave a nonexistent diagnostics root absent.
launch_mode_no_root() {
  MODE=$1
  ROOT=$2
  RESULT=$3
  CONTENT=$4
  DEFAULTS_SUITE=${5:-}
  launch_supervisor "$MODE" "$ROOT" "$RESULT" "$CONTENT" "$DEFAULTS_SUITE"
}

wait_for_result() {
  RESULT=$1
  ATTEMPT=0
  while [ ! -f "$RESULT" ] && [ "$ATTEMPT" -lt 300 ]; do
    if [ -f "$STATUS" ] && native_smoke_read_supervisor_state "$STATUS"; then
      case "$smoke_supervisor_state" in
        terminated)
          # The app writes its result and then quits, so it can do both after
          # the check above. Termination is final; look once more.
          [ -f "$RESULT" ] || fail_mode 'app terminated before writing its result'
          ;;
        unknown)
          fail_mode 'supervisor reported an unknown app state'
          ;;
      esac
    fi
    /bin/sleep 0.1
    ATTEMPT=$((ATTEMPT + 1))
  done
  [ -f "$RESULT" ] || fail_mode 'app produced no result within 30 seconds'
}

wait_for_termination() {
  # The supervisor writes its first status asynchronously after launch, so the
  # freshly truncated status file can still be empty for one scheduling window.
  ATTEMPT=0
  while [ "$ATTEMPT" -lt 300 ]; do
    if native_smoke_read_supervisor_state "$STATUS"; then
      case "$smoke_supervisor_state" in
        terminated) return 0 ;;
        unknown) fail_mode 'supervisor reported an unknown app state' ;;
      esac
    fi
    /bin/sleep 0.1
    ATTEMPT=$((ATTEMPT + 1))
  done
  fail_mode 'exact app termination was not confirmed'
}

reap_mode() {
  if ! reap_supervisor "$SUPERVISOR_PID"; then
    fail_mode 'supervisor did not exit successfully after termination'
  fi
  SUPERVISOR_PID=
}

bundles_under() {
  ROOT=$1
  /usr/bin/find "$ROOT" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | LC_ALL=C sort
}

bundle_count() {
  COUNT=0
  for BUNDLE in $(bundles_under "$1"); do
    COUNT=$((COUNT + 1))
  done
  printf '%s\n' "$COUNT"
}

single_bundle() {
  ROOT=$1
  BUNDLES=$(bundles_under "$ROOT")
  COUNT=$(printf '%s\n' "$BUNDLES" | /usr/bin/grep -c . || true)
  [ "$COUNT" -eq 1 ] || fail_mode "expected one bundle, found $COUNT"
  printf '%s\n' "$BUNDLES"
}

verify_bundle() {
  BUNDLE=$1
  SENTINEL_PATH=${2:-$FIXTURE}
  if ! /usr/bin/python3 -B "$SCRIPT_DIR/diagnostics_evidence.py" verify "$BUNDLE" \
      --content-sentinel "$(basename "$SENTINEL_PATH")"; then
    fail_mode "verifier rejected bundle $(basename "$BUNDLE")"
  fi
}

verify_saved_pair() {
  SAVED_DIR=$1
  SENTINEL_PATH=${2:-$FIXTURE}
  if ! /usr/bin/python3 -B "$SCRIPT_DIR/diagnostics_evidence.py" \
      verify-save "$SAVED_DIR" \
      --content-sentinel "$(basename "$SENTINEL_PATH")"; then
    fail_mode "verifier rejected saved pair $(basename "$SAVED_DIR")"
  fi
}

manifest_field() {
  BUNDLE=$1
  FIELD=$2
  /usr/bin/python3 -B - "$BUNDLE/manifest.json" "$FIELD" <<'PY'
import json, sys
with open(sys.argv[1], "r", encoding="utf-8") as stream:
    manifest = json.load(stream)
value = manifest.get(sys.argv[2])
if value is None:
    raise SystemExit(1)
sys.stdout.write(str(value))
PY
}

assert_complete_bundle() {
  BUNDLE=$1
  STATUS_VALUE=$(manifest_field "$BUNDLE" status || true)
  [ "$STATUS_VALUE" = "complete" ] || fail_mode "bundle status is not complete"
  [ ! -e "$BUNDLE/INCOMPLETE" ] || fail_mode 'complete bundle retains INCOMPLETE'
  [ ! -e "$BUNDLE/events.jsonl" ] || fail_mode 'complete bundle retains events.jsonl'
  [ -f "$BUNDLE/summary.txt" ] || fail_mode 'complete bundle is missing summary.txt'
  [ -f "$BUNDLE/events.json" ] || fail_mode 'complete bundle is missing events.json'
  assert_report_pair "$BUNDLE"
  FRAME_COUNT=$(manifest_field "$BUNDLE" frames || true)
  [ "${FRAME_COUNT:-0}" -gt 0 ] || fail_mode 'complete bundle captured no frames'
  PNG_COUNT=$(/usr/bin/find "$BUNDLE/frames" -maxdepth 1 -name '*.png' -type f | /usr/bin/grep -c . || true)
  [ "$PNG_COUNT" -gt 0 ] || fail_mode 'complete bundle has no frame PNG'
  SIZE_BEFORE=$(/usr/bin/wc -c < "$BUNDLE/events.json")
  /bin/sleep 0.2
  SIZE_AFTER=$(/usr/bin/wc -c < "$BUNDLE/events.json")
  [ "$SIZE_BEFORE" = "$SIZE_AFTER" ] || fail_mode 'events.json changed after finalize'
}

assert_report_pair() {
  BUNDLE=$1
  [ -f "$BUNDLE/report.json" ] || fail_mode 'bundle is missing report.json'
  [ -f "$BUNDLE/report.txt" ] || fail_mode 'bundle is missing report.txt'
  [ "$(manifest_field "$BUNDLE" report_schema || true)" = "1" ] ||
    fail_mode 'manifest report_schema is not 1'
  /usr/bin/grep -Fqx 'LibFuturo Support Report' "$BUNDLE/report.txt" ||
    fail_mode 'report.txt is missing the human report header'
}

assert_interrupted_bundle() {
  BUNDLE=$1
  STATUS_VALUE=$(manifest_field "$BUNDLE" status || true)
  [ "$STATUS_VALUE" = "recording" ] || fail_mode "interrupted bundle status is $STATUS_VALUE"
  [ -f "$BUNDLE/INCOMPLETE" ] || fail_mode 'interrupted bundle is missing INCOMPLETE'
  [ -f "$BUNDLE/events.jsonl" ] || fail_mode 'interrupted bundle is missing events.jsonl'
  [ ! -e "$BUNDLE/summary.txt" ] || fail_mode 'interrupted bundle unexpectedly has summary.txt'
  [ ! -e "$BUNDLE/events.json" ] || fail_mode 'interrupted bundle unexpectedly has events.json'
  [ ! -e "$BUNDLE/report.json" ] || fail_mode 'interrupted bundle unexpectedly has report.json'
  [ ! -e "$BUNDLE/report.txt" ] || fail_mode 'interrupted bundle unexpectedly has report.txt'
  SIDECAR_LINES=$(/usr/bin/grep -c '^' "$BUNDLE/events.jsonl" || true)
  [ "$SIDECAR_LINES" -gt 0 ] || fail_mode 'interrupted sidecar has no events'
  verify_bundle "$BUNDLE"
}

failure_field() {
  BUNDLE=$1
  FIELD=$2
  /usr/bin/python3 -B - "$BUNDLE/failure.json" "$FIELD" <<'PY'
import json, sys
with open(sys.argv[1], "r", encoding="utf-8") as stream:
    failure = json.load(stream)
value = failure.get(sys.argv[2])
if value is None:
    raise SystemExit(1)
sys.stdout.write(str(value))
PY
}

assert_failure_json() {
  BUNDLE=$1
  STAGE=$2
  CODE=$3
  CONTENT=$4
  CORE=$5
  /usr/bin/python3 -B - "$BUNDLE/failure.json" "$STAGE" "$CODE" "$CONTENT" "$CORE" <<'PY'
import json, sys
path, stage, code, content, core = sys.argv[1:6]
with open(path, "r", encoding="utf-8") as stream:
    doc = json.load(stream)
error = doc.get("error") or {}
ok = (doc.get("kind") == "failure"
      and doc.get("stage") == stage
      and error.get("code") == int(code)
      and (("content" in doc) == (content == "yes"))
      and (("core_status" in error) == (core == "yes")))
raise SystemExit(0 if ok else 1)
PY
}

assert_failure_bundle() {
  BUNDLE=$1
  STAGE=$2
  CODE=$3
  CONTENT=$4
  CORE=$5
  SENTINEL=$6
  STATUS_VALUE=$(manifest_field "$BUNDLE" status || true)
  [ "$STATUS_VALUE" = "complete" ] || fail_mode "failure bundle status is $STATUS_VALUE"
  KIND_VALUE=$(manifest_field "$BUNDLE" kind || true)
  [ "$KIND_VALUE" = "failure" ] || fail_mode "failure bundle kind is $KIND_VALUE"
  assert_failure_json "$BUNDLE" "$STAGE" "$CODE" "$CONTENT" "$CORE" || \
    fail_mode "failure bundle shape mismatch for $STAGE"
  [ -f "$BUNDLE/failure.json" ] || fail_mode 'failure bundle is missing failure.json'
  [ ! -e "$BUNDLE/INCOMPLETE" ] || fail_mode 'failure bundle retains INCOMPLETE'
  [ ! -e "$BUNDLE/events.jsonl" ] || fail_mode 'failure bundle retains events.jsonl'
  [ ! -e "$BUNDLE/events.json" ] || fail_mode 'failure bundle retains events.json'
  assert_report_pair "$BUNDLE"
  verify_bundle "$BUNDLE" "$SENTINEL"
}

run_mode() {
  count_journey
  MODE=$1
  ROOT=$SCRATCH/root-$MODE
  RESULT=$SCRATCH/result-$MODE.txt
  launch_mode "$MODE" "$ROOT" "$RESULT" "$FIXTURE"

  case "$MODE" in
    interrupt)
      # The app exits abnormally without a result file; the supervisor still
      # confirms exact-instance termination. The bundle is asserted once by the
      # caller after this mode returns.
      wait_for_termination
      reap_mode
      ;;
    *)
      wait_for_result "$RESULT"
      EXPECTED="installed_macos_host: native-diagnostics mode=$MODE result=pass"
      if ! /usr/bin/grep -Fqx "$EXPECTED" "$RESULT"; then
        [ ! -f "$RESULT.progress" ] || /bin/cat "$RESULT.progress" >&2
        fail_mode 'app result marker is missing or unexpected'
      fi
      wait_for_termination
      reap_mode
      ;;
  esac
}

run_mode_content() {
  count_journey
  MODE=$1
  CONTENT=$2
  ROOT=$SCRATCH/root-$MODE
  RESULT=$SCRATCH/result-$MODE.txt
  launch_mode "$MODE" "$ROOT" "$RESULT" "$CONTENT"
  wait_for_result "$RESULT"
  EXPECTED="installed_macos_host: native-diagnostics mode=$MODE result=pass"
  if ! /usr/bin/grep -Fqx "$EXPECTED" "$RESULT"; then
    [ ! -f "$RESULT.progress" ] || /bin/cat "$RESULT.progress" >&2
    fail_mode 'app result marker is missing or unexpected'
  fi
  wait_for_termination
  reap_mode
}

run_mode_recovery() {
  count_journey
  MODE=$1
  ROOT=$2
  SUITE=$3
  RESULT=$SCRATCH/result-$MODE.txt
  launch_mode "$MODE" "$ROOT" "$RESULT" "" "$SUITE"
  wait_for_result "$RESULT"
  EXPECTED="installed_macos_host: native-diagnostics mode=$MODE result=pass"
  if ! /usr/bin/grep -Fqx "$EXPECTED" "$RESULT"; then
    [ ! -f "$RESULT.progress" ] || /bin/cat "$RESULT.progress" >&2
    fail_mode 'app result marker is missing or unexpected'
  fi
  wait_for_termination
  reap_mode
}

snapshot_report() {
  BUNDLE=$1
  DIGESTS=$2
  MTIMES=$3
  /usr/bin/shasum -a 256 "$BUNDLE/report.txt" |
    /usr/bin/sed "s#${BUNDLE}/##" > "$DIGESTS"
  /usr/bin/stat -f '%N %m' "$BUNDLE/report.txt" |
    /usr/bin/sed "s#${BUNDLE}/##" > "$MTIMES"
}

run_mode_copy_report() {
  count_journey
  MODE=copy-report
  ROOT=$SCRATCH/root-$MODE
  RESULT=$SCRATCH/result-$MODE.txt
  launch_mode "$MODE" "$ROOT" "$RESULT" "$FIXTURE"
  wait_for_result "$RESULT"
  EXPECTED="installed_macos_host: native-diagnostics mode=$MODE result=pass"
  if ! /usr/bin/grep -Fqx "$EXPECTED" "$RESULT"; then
    [ ! -f "$RESULT.progress" ] || /bin/cat "$RESULT.progress" >&2
    fail_mode 'app result marker is missing or unexpected'
  fi
  BUNDLE=$(single_bundle "$ROOT")
  [ -f "$BUNDLE/report.json" ] || fail_mode 'copy-report bundle is missing report.json'
  [ -f "$BUNDLE/report.txt" ] || fail_mode 'copy-report bundle is missing report.txt'
  [ "$(manifest_field "$BUNDLE" report_schema || true)" = "1" ] ||
    fail_mode 'copy-report manifest report_schema is not 1'
  DIGEST_BEFORE=$SCRATCH/copy-report-digest-before.txt
  MTIME_BEFORE=$SCRATCH/copy-report-mtime-before.txt
  DIGEST_AFTER=$SCRATCH/copy-report-digest-after.txt
  MTIME_AFTER=$SCRATCH/copy-report-mtime-after.txt
  # The bundle is final once the app writes its result marker; snapshot it while
  # the app is still draining, then again after exact termination.
  snapshot_report "$BUNDLE" "$DIGEST_BEFORE" "$MTIME_BEFORE"
  wait_for_termination
  reap_mode
  snapshot_report "$BUNDLE" "$DIGEST_AFTER" "$MTIME_AFTER"
  /usr/bin/diff -u "$DIGEST_BEFORE" "$DIGEST_AFTER" >/dev/null ||
    fail_mode 'copy changed the report digest'
  /usr/bin/diff -u "$MTIME_BEFORE" "$MTIME_AFTER" >/dev/null ||
    fail_mode 'copy changed the report mtime'
  COPY_OUTPUT="$SCRATCH/copy-output-$MODE.txt"
  [ -f "$COPY_OUTPUT" ] || fail_mode 'copy-report wrote no copy output'
  /usr/bin/cmp -s "$COPY_OUTPUT" "$BUNDLE/report.txt" ||
    fail_mode 'copied bytes do not match report.txt'
  verify_bundle "$BUNDLE"
}

run_mode_copy_report_failure() {
  count_journey
  MODE=copy-report-failure
  ROOT=$SCRATCH/root-$MODE
  RESULT=$SCRATCH/result-$MODE.txt
  launch_mode "$MODE" "$ROOT" "$RESULT" "$MISSING_CONTENT"
  wait_for_result "$RESULT"
  EXPECTED="installed_macos_host: native-diagnostics mode=$MODE result=pass"
  if ! /usr/bin/grep -Fqx "$EXPECTED" "$RESULT"; then
    [ ! -f "$RESULT.progress" ] || /bin/cat "$RESULT.progress" >&2
    fail_mode 'app result marker is missing or unexpected'
  fi
  BUNDLE=$(single_bundle "$ROOT")
  [ -f "$BUNDLE/report.json" ] || fail_mode 'failure copy bundle is missing report.json'
  [ -f "$BUNDLE/report.txt" ] || fail_mode 'failure copy bundle is missing report.txt'
  [ "$(manifest_field "$BUNDLE" report_schema || true)" = "1" ] ||
    fail_mode 'failure copy manifest report_schema is not 1'
  assert_failure_json "$BUNDLE" content-read 3 no no ||
    fail_mode 'failure copy bundle shape mismatch'
  DIGEST_BEFORE=$SCRATCH/copy-report-failure-digest-before.txt
  MTIME_BEFORE=$SCRATCH/copy-report-failure-mtime-before.txt
  DIGEST_AFTER=$SCRATCH/copy-report-failure-digest-after.txt
  MTIME_AFTER=$SCRATCH/copy-report-failure-mtime-after.txt
  snapshot_report "$BUNDLE" "$DIGEST_BEFORE" "$MTIME_BEFORE"
  wait_for_termination
  reap_mode
  snapshot_report "$BUNDLE" "$DIGEST_AFTER" "$MTIME_AFTER"
  /usr/bin/diff -u "$DIGEST_BEFORE" "$DIGEST_AFTER" >/dev/null ||
    fail_mode 'failure copy changed the report digest'
  /usr/bin/diff -u "$MTIME_BEFORE" "$MTIME_AFTER" >/dev/null ||
    fail_mode 'failure copy changed the report mtime'
  COPY_OUTPUT="$SCRATCH/copy-output-$MODE.txt"
  [ -f "$COPY_OUTPUT" ] || fail_mode 'copy-report-failure wrote no copy output'
  /usr/bin/cmp -s "$COPY_OUTPUT" "$BUNDLE/report.txt" ||
    fail_mode 'copied failure bytes do not match report.txt'
  verify_bundle "$BUNDLE" "$MISSING_CONTENT"
}

run_mode_save_report_new() {
  count_journey
  MODE=save-report-new
  ROOT=$SCRATCH/root-$MODE
  RESULT=$SCRATCH/result-$MODE.txt
  SAVED=$SCRATCH/saved-report-new
  launch_mode "$MODE" "$ROOT" "$RESULT" "$FIXTURE" "$SAVE_DEFAULTS_SUITE"
  wait_for_result "$RESULT"
  EXPECTED="installed_macos_host: native-diagnostics mode=$MODE result=pass"
  if ! /usr/bin/grep -Fqx "$EXPECTED" "$RESULT"; then
    [ ! -f "$RESULT.progress" ] || /bin/cat "$RESULT.progress" >&2
    fail_mode 'app result marker is missing or unexpected'
  fi
  BUNDLE=$(/usr/bin/sed -n 's/^save-source: path=//p' "$RESULT.progress" | \
    /usr/bin/tail -n 1)
  [ -n "$BUNDLE" ] || fail_mode 'app did not record the save source bundle'
  [ -f "$BUNDLE/report.json" ] || fail_mode 'save bundle is missing report.json'
  [ -f "$BUNDLE/report.txt" ] || fail_mode 'save bundle is missing report.txt'
  # The app asserts the exact success announcement; confirm it in the progress
  # log as well, naming only the destination folder's last path component.
  if ! /usr/bin/grep -Fq \
      "Saved report.txt and report.json in saved-report-new." \
      "$RESULT.progress" 2>/dev/null; then
    fail_mode 'save success announcement is missing or unexpected'
  fi
  DIGEST_BEFORE=$SCRATCH/save-digest-before.txt
  MTIME_BEFORE=$SCRATCH/save-mtime-before.txt
  DIGEST_AFTER=$SCRATCH/save-digest-after.txt
  MTIME_AFTER=$SCRATCH/save-mtime-after.txt
  snapshot_report "$BUNDLE" "$DIGEST_BEFORE" "$MTIME_BEFORE"
  wait_for_termination
  reap_mode
  snapshot_report "$BUNDLE" "$DIGEST_AFTER" "$MTIME_AFTER"
  /usr/bin/diff -u "$DIGEST_BEFORE" "$DIGEST_AFTER" >/dev/null ||
    fail_mode 'save changed the source report digest'
  /usr/bin/diff -u "$MTIME_BEFORE" "$MTIME_AFTER" >/dev/null ||
    fail_mode 'save changed the source report mtime'
  [ -d "$SAVED" ] || fail_mode 'save did not create the destination folder'
  ENTRY_COUNT=$(/usr/bin/find "$SAVED" -mindepth 1 -maxdepth 1 | \
    /usr/bin/grep -c . || true)
  [ "$ENTRY_COUNT" -eq 2 ] || fail_mode "save destination has $ENTRY_COUNT entries"
  [ -f "$SAVED/report.txt" ] || fail_mode 'saved folder is missing report.txt'
  [ -f "$SAVED/report.json" ] || fail_mode 'saved folder is missing report.json'
  /usr/bin/cmp -s "$SAVED/report.txt" "$BUNDLE/report.txt" ||
    fail_mode 'saved report.txt is not byte-identical'
  /usr/bin/cmp -s "$SAVED/report.json" "$BUNDLE/report.json" ||
    fail_mode 'saved report.json is not byte-identical'
  verify_saved_pair "$SAVED"
}

assert_save_result_marker() {
  RESULT=$1
  SAVE_MODE=$2
  EXPECTED="installed_macos_host: native-diagnostics mode=$SAVE_MODE result=pass"
  if ! /usr/bin/grep -Fqx "$EXPECTED" "$RESULT"; then
    [ ! -f "$RESULT.progress" ] || /bin/cat "$RESULT.progress" >&2
    fail_mode 'app result marker is missing or unexpected'
  fi
}

run_mode_save_report_existing() {
  count_journey
  MODE=save-report-existing
  ROOT=$SCRATCH/root-$MODE
  RESULT=$SCRATCH/result-$MODE.txt
  DEST=$SCRATCH/saved-report-existing
  launch_mode "$MODE" "$ROOT" "$RESULT" "$FIXTURE" "$SAVE_DEFAULTS_SUITE"
  wait_for_result "$RESULT"
  assert_save_result_marker "$RESULT" "$MODE"
  if ! /usr/bin/grep -Fq \
      "Saved report.txt and report.json in saved-report-existing." \
      "$RESULT.progress" 2>/dev/null; then
    fail_mode 'save-existing announcement is missing or unexpected'
  fi
  BUNDLE=$(/usr/bin/sed -n 's/^save-source: path=//p' "$RESULT.progress" | \
    /usr/bin/tail -n 1)
  [ -n "$BUNDLE" ] || fail_mode 'app did not record the save source bundle'
  DIGEST_BEFORE=$SCRATCH/save-existing-digest-before.txt
  MTIME_BEFORE=$SCRATCH/save-existing-mtime-before.txt
  DIGEST_AFTER=$SCRATCH/save-existing-digest-after.txt
  MTIME_AFTER=$SCRATCH/save-existing-mtime-after.txt
  snapshot_report "$BUNDLE" "$DIGEST_BEFORE" "$MTIME_BEFORE"
  wait_for_termination
  reap_mode
  snapshot_report "$BUNDLE" "$DIGEST_AFTER" "$MTIME_AFTER"
  /usr/bin/diff -u "$DIGEST_BEFORE" "$DIGEST_AFTER" >/dev/null ||
    fail_mode 'save-existing changed the source report digest'
  /usr/bin/diff -u "$MTIME_BEFORE" "$MTIME_AFTER" >/dev/null ||
    fail_mode 'save-existing changed the source report mtime'
  ENTRY_COUNT=$(/usr/bin/find "$DEST" -mindepth 1 -maxdepth 1 | \
    /usr/bin/grep -c . || true)
  [ "$ENTRY_COUNT" -eq 3 ] ||
    fail_mode "save-existing destination has $ENTRY_COUNT entries"
  [ -f "$DEST/keep.txt" ] || fail_mode 'save-existing removed keep.txt'
  /usr/bin/cmp -s "$DEST/keep.txt" "$SCRATCH/save-existing-keep.expected" ||
    fail_mode 'save-existing modified the unrelated file'
  /usr/bin/cmp -s "$DEST/report.txt" "$BUNDLE/report.txt" ||
    fail_mode 'save-existing did not replace report.txt byte-for-byte'
  /usr/bin/cmp -s "$DEST/report.json" "$BUNDLE/report.json" ||
    fail_mode 'save-existing did not replace report.json byte-for-byte'
  verify_saved_pair "$DEST"
}

run_mode_save_cancel() {
  count_journey
  MODE=save-cancel
  ROOT=$SCRATCH/root-$MODE
  RESULT=$SCRATCH/result-$MODE.txt
  DEST=$SCRATCH/saved-report-cancel
  launch_mode "$MODE" "$ROOT" "$RESULT" "$FIXTURE" "$SAVE_DEFAULTS_SUITE"
  wait_for_result "$RESULT"
  assert_save_result_marker "$RESULT" "$MODE"
  wait_for_termination
  reap_mode
  [ ! -e "$DEST" ] || fail_mode 'save-cancel created the destination folder'
}

run_mode_save_failure() {
  count_journey
  MODE=save-failure
  ROOT=$SCRATCH/root-$MODE
  RESULT=$SCRATCH/result-$MODE.txt
  DEST=$SCRATCH/saved-report-failure
  launch_mode "$MODE" "$ROOT" "$RESULT" "$FIXTURE" "$SAVE_DEFAULTS_SUITE"
  wait_for_result "$RESULT"
  assert_save_result_marker "$RESULT" "$MODE"
  wait_for_termination
  reap_mode
  ENTRY_COUNT=$(/usr/bin/find "$DEST" -mindepth 1 -maxdepth 1 | \
    /usr/bin/grep -c . || true)
  [ "$ENTRY_COUNT" -eq 3 ] ||
    fail_mode "save-failure destination has $ENTRY_COUNT entries (staged or backup file survives)"
  /usr/bin/cmp -s "$DEST/report.txt" "$SCRATCH/save-failure-text.expected" ||
    fail_mode 'save-failure changed the prior report.txt'
  /usr/bin/cmp -s "$DEST/report.json" "$SCRATCH/save-failure-json.expected" ||
    fail_mode 'save-failure changed the prior report.json'
  [ -f "$DEST/keep.txt" ] || fail_mode 'save-failure removed keep.txt'
}

seed_retention_bundle() {
  ROOT=$1
  NAME=$2
  STATUS=$3
  INCOMPLETE=$4
  DIR="$ROOT/$NAME"
  /bin/mkdir -p "$DIR"
  /bin/chmod 700 "$DIR"
  printf '{"schema_version":1,"kind":"capture","status":"%s"}\n' "$STATUS" \
    > "$DIR/manifest.json"
  /bin/chmod 600 "$DIR/manifest.json"
  if [ "$INCOMPLETE" = yes ]; then
    printf 'incomplete\n' > "$DIR/INCOMPLETE"
    /bin/chmod 600 "$DIR/INCOMPLETE"
  fi
}

seed_retention_root() {
  ROOT=$1
  /bin/mkdir -p "$ROOT"
  /bin/chmod 700 "$ROOT"
  for N in 01 02 03 04 05 06 07 08 09; do
    seed_retention_bundle "$ROOT" "2026-01-01T00-00-$N" complete no
  done
  for N in 10 11 12; do
    seed_retention_bundle "$ROOT" "2026-01-01T00-00-$N" recording yes
  done
  /bin/mkdir -p "$ROOT/not-a-bundle"
  /bin/chmod 700 "$ROOT/not-a-bundle"
}

bundle_dir_count() {
  ROOT=$1
  COUNT=0
  for DIR in "$ROOT"/*/; do
    [ -d "$DIR" ] || continue
    if [ -f "$DIR/manifest.json" ]; then
      COUNT=$((COUNT + 1))
    fi
  done
  printf '%s\n' "$COUNT"
}

is_seeded_bundle_name() {
  case "$1" in
    2026-01-01T00-00-0[1-9]|2026-01-01T00-00-1[0-2]) return 0 ;;
  esac
  return 1
}

new_writer_bundle() {
  ROOT=$1
  for DIR in "$ROOT"/*/; do
    [ -d "$DIR" ] || continue
    [ -f "$DIR/manifest.json" ] || continue
    NAME=$(/usr/bin/basename "$DIR")
    if ! is_seeded_bundle_name "$NAME"; then
      printf '%s\n' "${DIR%/}"
      return 0
    fi
  done
  return 1
}

assert_retention_seeded_removals() {
  ROOT=$1
  [ -d "$ROOT/2026-01-01T00-00-01" ] ||
    fail_mode 'protected oldest finalized bundle was pruned'
  for N in 02 03 04; do
    [ ! -e "$ROOT/2026-01-01T00-00-$N" ] ||
      fail_mode "seeded finalized bundle $N survived the prune"
  done
  for N in 01 05 06 07 08 09 10 11 12; do
    [ -d "$ROOT/2026-01-01T00-00-$N" ] ||
      fail_mode "seeded bundle $N was pruned unexpectedly"
  done
  [ -d "$ROOT/not-a-bundle" ] ||
    fail_mode 'private non-bundle directory was pruned'
}

run_mode_retention_prune() {
  count_journey
  MODE=retention-prune
  ROOT=$SCRATCH/root-$MODE
  RESULT=$SCRATCH/result-$MODE.txt
  seed_retention_root "$ROOT"
  launch_mode "$MODE" "$ROOT" "$RESULT" "$FIXTURE"
  wait_for_result "$RESULT"
  assert_save_result_marker "$RESULT" "$MODE"
  wait_for_termination
  reap_mode
  assert_retention_seeded_removals "$ROOT"
  COUNT=$(bundle_dir_count "$ROOT")
  [ "$COUNT" -eq 10 ] ||
    fail_mode "retention-prune left $COUNT bundle directories"
  NEW_BUNDLE=$(new_writer_bundle "$ROOT") ||
    fail_mode 'retention-prune created no new writer bundle'
  verify_bundle "$NEW_BUNDLE"
  for N in 10 11 12; do
    [ -f "$ROOT/2026-01-01T00-00-$N/INCOMPLETE" ] ||
      fail_mode "incomplete bundle $N lost its INCOMPLETE marker"
  done
}

run_mode_retention_prune_failure() {
  count_journey
  MODE=retention-prune-failure
  ROOT=$SCRATCH/root-$MODE
  RESULT=$SCRATCH/result-$MODE.txt
  seed_retention_root "$ROOT"
  launch_mode "$MODE" "$ROOT" "$RESULT" "$MISSING_CONTENT"
  wait_for_result "$RESULT"
  assert_save_result_marker "$RESULT" "$MODE"
  wait_for_termination
  reap_mode
  assert_retention_seeded_removals "$ROOT"
  COUNT=$(bundle_dir_count "$ROOT")
  [ "$COUNT" -eq 10 ] ||
    fail_mode "retention-prune-failure left $COUNT bundle directories"
  FAIL_BUNDLE=$(new_writer_bundle "$ROOT") ||
    fail_mode 'retention-prune-failure created no new failure bundle'
  assert_failure_bundle "$FAIL_BUNDLE" content-read 3 no no "$MISSING_CONTENT"
}

root_regular_file_bytes() {
  ROOT=$1
  /usr/bin/find "$ROOT" -type f -print0 |
    /usr/bin/xargs -0 /usr/bin/stat -f '%z' 2>/dev/null |
    /usr/bin/awk 'BEGIN { total = 0 } { total += $1 } END { printf "%s\n", total }'
}

seed_delete_all_root() {
  ROOT=$1
  /bin/mkdir -p "$ROOT"
  /bin/chmod 700 "$ROOT"
  seed_retention_bundle "$ROOT" "2026-01-01T00-00-01" complete no
  seed_retention_bundle "$ROOT" "2026-01-01T00-00-02" complete no
  seed_retention_bundle "$ROOT" "2026-01-01T00-00-03" recording yes
}

run_mode_delete_all() {
  count_journey
  MODE=delete-all
  ROOT=$SCRATCH/root-$MODE
  RESULT=$SCRATCH/result-$MODE.txt
  seed_delete_all_root "$ROOT"
  DELETE_ALL_BYTES=$(root_regular_file_bytes "$ROOT")
  launch_mode "$MODE" "$ROOT" "$RESULT" "$FIXTURE"
  wait_for_result "$RESULT"
  assert_save_result_marker "$RESULT" "$MODE"
  if ! /usr/bin/grep -Fqx \
      "installed_macos_host: native-diagnostics mode=delete-all reveal-delta=0" \
      "$RESULT"; then
    fail_mode 'delete-all reveal-delta line is missing or nonzero'
  fi
  if ! /usr/bin/grep -Fq \
      "Deleted 3 diagnostics bundles ($DELETE_ALL_BYTES bytes), including 1 incomplete." \
      "$RESULT.progress" 2>/dev/null; then
    fail_mode 'delete-all result announcement is missing or unexpected'
  fi
  wait_for_termination
  reap_mode
  COUNT=$(bundle_count "$ROOT")
  [ "$COUNT" -eq 1 ] ||
    fail_mode "delete-all recreated $COUNT bundles, expected 1"
  NEW_BUNDLE=$(single_bundle "$ROOT")
  verify_bundle "$NEW_BUNDLE"
}

run_mode_delete_all_partial() {
  count_journey
  MODE=delete-all-partial
  ROOT=$SCRATCH/root-$MODE
  RESULT=$SCRATCH/result-$MODE.txt
  /bin/mkdir -p "$ROOT"
  /bin/chmod 700 "$ROOT"
  seed_retention_bundle "$ROOT" "fail-bundle" complete no
  seed_retention_bundle "$ROOT" "ok-bundle" complete no
  DELETE_FAILURE_NAME=fail-bundle
  OK_BYTES=$(root_regular_file_bytes "$ROOT/ok-bundle")
  launch_mode "$MODE" "$ROOT" "$RESULT" "$FIXTURE"
  wait_for_result "$RESULT"
  assert_save_result_marker "$RESULT" "$MODE"
  if ! /usr/bin/grep -Fq \
      "Deleted 1 diagnostics bundle ($OK_BYTES bytes). 1 bundle could not be deleted; choose Delete All Local Diagnostics again to retry." \
      "$RESULT.progress" 2>/dev/null; then
    fail_mode 'delete-all-partial announcement is missing or unexpected'
  fi
  if ! /usr/bin/grep -Fq \
      "Stop diagnostics before deleting local diagnostics." \
      "$RESULT.progress" 2>/dev/null; then
    fail_mode 'delete-all-partial active-capture copy is missing'
  fi
  if ! /usr/bin/grep -Fq \
      "No local diagnostics were found to delete." \
      "$RESULT.progress" 2>/dev/null; then
    fail_mode 'delete-all-partial race copy is missing'
  fi
  if ! /usr/bin/grep -Fq \
      "No local diagnostics are available to delete." \
      "$RESULT.progress" 2>/dev/null; then
    fail_mode 'delete-all-partial empty-root copy is missing'
  fi
  wait_for_termination
  reap_mode
  [ -d "$ROOT/fail-bundle" ] ||
    fail_mode 'delete-all-partial removed the failed bundle'
  [ -d "$ROOT" ] || fail_mode 'delete-all-partial removed the root'
  [ ! -e "$ROOT/ok-bundle" ] ||
    fail_mode 'delete-all-partial left the healthy bundle in place'
}

run_mode_save_failure_record() {
  count_journey
  MODE=save-failure-record
  ROOT=$SCRATCH/root-$MODE
  RESULT=$SCRATCH/result-$MODE.txt
  DEST=$SCRATCH/saved-failure-record
  launch_mode "$MODE" "$ROOT" "$RESULT" "$MISSING_CONTENT"
  wait_for_result "$RESULT"
  assert_save_result_marker "$RESULT" "$MODE"
  BUNDLE=$(single_bundle "$ROOT")
  assert_failure_bundle "$BUNDLE" content-read 3 no no "$MISSING_CONTENT"
  ENTRY_COUNT=$(/usr/bin/find "$DEST" -mindepth 1 -maxdepth 1 | \
    /usr/bin/grep -c . || true)
  [ "$ENTRY_COUNT" -eq 2 ] ||
    fail_mode "save-failure-record destination has $ENTRY_COUNT entries"
  [ -f "$DEST/report.txt" ] ||
    fail_mode 'save-failure-record is missing report.txt'
  [ -f "$DEST/report.json" ] ||
    fail_mode 'save-failure-record is missing report.json'
  VERIFY_OUTPUT=$(/usr/bin/python3 -B "$SCRIPT_DIR/diagnostics_evidence.py" \
    verify-save "$DEST" \
    --content-sentinel "$(basename "$MISSING_CONTENT")" 2>&1) ||
    fail_mode 'verifier rejected the saved failure pair'
  printf '%s\n' "$VERIFY_OUTPUT" | /usr/bin/grep -Fq 'kind=failure' ||
    fail_mode 'saved failure pair was not reported with kind=failure'
  wait_for_termination
  reap_mode
  # Saving must not mutate the source failure bundle.
  assert_failure_bundle "$BUNDLE" content-read 3 no no "$MISSING_CONTENT"
  verify_bundle "$BUNDLE" "$MISSING_CONTENT"
}

run_mode_recovery_absent_root() {
  count_journey
  SUITE=$1
  MODE=recovery-absent-root
  ROOT=$SCRATCH/root-recovery-absent
  RESULT=$SCRATCH/result-$MODE.txt
  launch_mode_no_root "$MODE" "$ROOT" "$RESULT" "$FIXTURE" "$SUITE"
  wait_for_result "$RESULT"
  EXPECTED="installed_macos_host: native-diagnostics mode=$MODE result=pass"
  if ! /usr/bin/grep -Fqx "$EXPECTED" "$RESULT"; then
    [ ! -f "$RESULT.progress" ] || /bin/cat "$RESULT.progress" >&2
    fail_mode 'app result marker is missing or unexpected'
  fi
  wait_for_termination
  reap_mode
  [ ! -e "$ROOT" ] || fail_mode 'scan created the nonexistent diagnostics root'
}

record_recovery_evidence() {
  BUNDLE=$1
  DIGESTS=$2
  MTIMES=$3
  /usr/bin/shasum -a 256 \
    "$BUNDLE/manifest.json" "$BUNDLE/INCOMPLETE" "$BUNDLE/events.jsonl" |
    /usr/bin/sed "s#${BUNDLE}/##" > "$DIGESTS"
  /usr/bin/stat -f '%N %m' \
    "$BUNDLE/manifest.json" "$BUNDLE/INCOMPLETE" "$BUNDLE/events.jsonl" |
    /usr/bin/sed "s#${BUNDLE}/##" > "$MTIMES"
}

run_mode success
SUCCESS_BUNDLE=$(single_bundle "$SCRATCH/root-success")
assert_complete_bundle "$SUCCESS_BUNDLE"
verify_bundle "$SUCCESS_BUNDLE"
# The app also asserts manifest.profile equals the session's derived identity;
# here confirm the recorded profile names the fixture session's profile_id.
SUCCESS_PROFILE=$(manifest_field "$SUCCESS_BUNDLE" profile || true)
case "$SUCCESS_PROFILE" in
  *nesturbator-ntsc-v1*) ;;
  *)
    fail_mode 'success manifest profile does not name the session profile'
    ;;
esac

run_mode_copy_report
run_mode_copy_report_failure
SAVE_DEFAULTS_SUITE="libfuturo.diagnostics.save.$$.$(/bin/date +%s)"
run_mode_save_report_new
run_mode_save_report_existing
run_mode_save_cancel
run_mode_save_failure
run_mode_retention_prune
run_mode_retention_prune_failure
run_mode_delete_all
run_mode_delete_all_partial
run_mode_save_failure_record

run_mode limit
LIMIT_BUNDLE=$(single_bundle "$SCRATCH/root-limit")
LIMIT_STATUS=$(manifest_field "$LIMIT_BUNDLE" status || true)
LIMIT_REASON=$(manifest_field "$LIMIT_BUNDLE" limit || true)
[ "$LIMIT_STATUS" = "stopped-at-limit" ] || fail_mode 'limit bundle is not stopped-at-limit'
[ "$LIMIT_REASON" = "duration" ] || fail_mode "limit bundle reason is $LIMIT_REASON"
[ "$(manifest_field "$LIMIT_BUNDLE" frames || true)" -gt 0 ] || fail_mode 'limit bundle captured no frames'
verify_bundle "$LIMIT_BUNDLE"

run_mode write-failure
WRITE_BUNDLE=$(single_bundle "$SCRATCH/root-write-failure")
assert_interrupted_bundle "$WRITE_BUNDLE"

# A report-write failure during finalize must leave the same interrupted shape
# (no report pair) rather than a partial report.
run_mode report-write-failure
REPORT_WRITE_BUNDLE=$(single_bundle "$SCRATCH/root-report-write-failure")
assert_interrupted_bundle "$REPORT_WRITE_BUNDLE"

run_mode interrupt
INTERRUPT_BUNDLE=$(single_bundle "$SCRATCH/root-interrupt")
assert_interrupted_bundle "$INTERRUPT_BUNDLE"

run_mode start-failure
START_COUNT=$(bundle_count "$SCRATCH/root-start-failure")
[ "$START_COUNT" -eq 0 ] || fail_mode "start-failure created $START_COUNT bundle(s)"

run_mode quit-finalize
QUIT_BUNDLE=$(single_bundle "$SCRATCH/root-quit-finalize")
assert_complete_bundle "$QUIT_BUNDLE"
[ ! -e "$QUIT_BUNDLE/INCOMPLETE" ] || fail_mode 'quit-finalize left INCOMPLETE'
verify_bundle "$QUIT_BUNDLE"

run_mode close-finalize
CLOSE_BUNDLE=$(single_bundle "$SCRATCH/root-close-finalize")
assert_complete_bundle "$CLOSE_BUNDLE"
[ ! -e "$CLOSE_BUNDLE/INCOMPLETE" ] || fail_mode 'close-finalize left INCOMPLETE'
verify_bundle "$CLOSE_BUNDLE"

run_mode open-while-recording
OPEN_ROOTS=$(bundles_under "$SCRATCH/root-open-while-recording")
OPEN_COUNT=$(printf '%s\n' "$OPEN_ROOTS" | /usr/bin/grep -c . || true)
[ "$OPEN_COUNT" -eq 2 ] || fail_mode "open-while-recording produced $OPEN_COUNT bundles"
FIRST_BUNDLE=$(printf '%s\n' "$OPEN_ROOTS" | /usr/bin/sed -n '1p')
SECOND_BUNDLE=$(printf '%s\n' "$OPEN_ROOTS" | /usr/bin/sed -n '2p')
assert_complete_bundle "$FIRST_BUNDLE"
assert_complete_bundle "$SECOND_BUNDLE"
verify_bundle "$FIRST_BUNDLE"
verify_bundle "$SECOND_BUNDLE"

# The reveal-failure journey drives two captures in one process: a user stop
# whose saved bundle cannot be revealed, then a write failure whose stopped
# alert is presented first and whose queued reveal-failure alert is presented
# after the first sheet dismisses. Assert both bundles and their distinct shapes.
run_mode reveal-failure
REVEAL_ROOT=$SCRATCH/root-reveal-failure
REVEAL_COUNT=$(bundle_count "$REVEAL_ROOT")
[ "$REVEAL_COUNT" -eq 2 ] || fail_mode "reveal-failure produced $REVEAL_COUNT bundles"
REVEAL_COMPLETE=0
REVEAL_INTERRUPTED=0
for REVEAL_BUNDLE in $(bundles_under "$REVEAL_ROOT"); do
  REVEAL_STATUS=$(manifest_field "$REVEAL_BUNDLE" status || true)
  case "$REVEAL_STATUS" in
    complete)
      REVEAL_COMPLETE=$((REVEAL_COMPLETE + 1))
      assert_complete_bundle "$REVEAL_BUNDLE"
      verify_bundle "$REVEAL_BUNDLE"
      ;;
    recording)
      REVEAL_INTERRUPTED=$((REVEAL_INTERRUPTED + 1))
      assert_interrupted_bundle "$REVEAL_BUNDLE"
      ;;
    *)
      fail_mode "reveal-failure bundle has unexpected status '$REVEAL_STATUS'"
      ;;
  esac
done
[ "$REVEAL_COMPLETE" -eq 1 ] || fail_mode "reveal-failure complete bundle count is $REVEAL_COMPLETE"
[ "$REVEAL_INTERRUPTED" -eq 1 ] || fail_mode "reveal-failure interrupted bundle count is $REVEAL_INTERRUPTED"

# A real open failure writes one session-independent failure bundle before the
# alert. The content path is never created, so the read stage fails; the bundle
# must carry stage content-read, the raw reader code, no content object, and no
# opened session.
run_mode_content failure-content-read "$MISSING_CONTENT"
FAILURE_CONTENT_READ_ROOT=$SCRATCH/root-failure-content-read
FC_BUNDLE=$(single_bundle "$FAILURE_CONTENT_READ_ROOT")
assert_failure_bundle "$FC_BUNDLE" content-read 3 no no "$MISSING_CONTENT"

# A malformed .nes is rejected before a core instance exists: profile-rejection
# records the raw session code with no core status and carries the digest-only
# content object the early read reached.
run_mode_content failure-profile-rejection "$MALFORMED_CONTENT"
FAILURE_PROFILE_ROOT=$SCRATCH/root-failure-profile-rejection
FP_BUNDLE=$(single_bundle "$FAILURE_PROFILE_ROOT")
assert_failure_bundle "$FP_BUNDLE" profile-rejection 5 yes no "$MALFORMED_CONTENT"

# An unsupported-mapper .nes creates a core and fails at load: session-create
# records the raw session code with a core status and the digest-only content.
run_mode_content failure-session-create "$UNSUPPORTED_MAPPER_CONTENT"
FAILURE_SESSION_ROOT=$SCRATCH/root-failure-session-create
FS_BUNDLE=$(single_bundle "$FAILURE_SESSION_ROOT")
assert_failure_bundle "$FS_BUNDLE" session-create 5 yes yes "$UNSUPPORTED_MAPPER_CONTENT"

# Abnormal-exit recovery. Seed an interrupted bundle, then run the first-launch
# offer and the repeat launch against the same root and one isolated preference
# suite. Recovery only reads the evidence, so the digests and mtimes must be
# identical before and after both launches; the non-existent-root probe proves
# the scan never creates the diagnostics root.
RECOVERY_SUITE="libfuturo.diagnostics.recovery.$$.$(/bin/date +%s)"
RECOVERY_ROOT=$SCRATCH/root-recovery
RECOVERY_SEED_RESULT=$SCRATCH/result-recovery-seed.txt
launch_mode interrupt "$RECOVERY_ROOT" "$RECOVERY_SEED_RESULT" "$FIXTURE"
wait_for_termination
reap_mode
RECOVERY_BUNDLE=$(single_bundle "$RECOVERY_ROOT")
assert_interrupted_bundle "$RECOVERY_BUNDLE"
RECOVERY_DIGESTS_BEFORE=$SCRATCH/recovery-digests-before.txt
RECOVERY_MTIMES_BEFORE=$SCRATCH/recovery-mtimes-before.txt
record_recovery_evidence "$RECOVERY_BUNDLE" \
  "$RECOVERY_DIGESTS_BEFORE" "$RECOVERY_MTIMES_BEFORE"

run_mode_recovery recovery "$RECOVERY_ROOT" "$RECOVERY_SUITE"
run_mode_recovery recovery-repeat "$RECOVERY_ROOT" "$RECOVERY_SUITE"

RECOVERY_DIGESTS_AFTER=$SCRATCH/recovery-digests-after.txt
RECOVERY_MTIMES_AFTER=$SCRATCH/recovery-mtimes-after.txt
record_recovery_evidence "$RECOVERY_BUNDLE" \
  "$RECOVERY_DIGESTS_AFTER" "$RECOVERY_MTIMES_AFTER"
/usr/bin/diff -u "$RECOVERY_DIGESTS_BEFORE" "$RECOVERY_DIGESTS_AFTER" >/dev/null ||
  fail_mode 'recovery changed an incomplete-evidence digest'
/usr/bin/diff -u "$RECOVERY_MTIMES_BEFORE" "$RECOVERY_MTIMES_AFTER" >/dev/null ||
  fail_mode 'recovery changed an incomplete-evidence mtime'
assert_interrupted_bundle "$RECOVERY_BUNDLE"

run_mode_recovery_absent_root "$RECOVERY_SUITE"

[ "$JOURNEYS_RUN" -eq 27 ] ||
  fail_mode "executed $JOURNEYS_RUN journeys, expected 27"
printf 'native_diagnostics: journeys=%s expected=27\n' "$JOURNEYS_RUN"
printf 'native_diagnostics: result=pass\n'

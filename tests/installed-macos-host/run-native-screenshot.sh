#!/bin/sh
# Supervised native screenshot journeys for the installed macOS host.
#
# Each mode launches one installed_macos_host instance through the exact
# native_smoke_supervisor LaunchServices protocol. The app drives the journey
# itself (menu enablement, Command-Shift-S, paused capture, pasteboard copy,
# unwritable destination) and reports a per-mode result marker. This script
# validates the observable filesystem and evidence shape after the exact
# instance terminates.
set -eu

SCRIPT_DIR=$(CDPATH='' cd "$(dirname "$0")" && pwd -P)

if [ "$#" -ne 3 ]; then
  echo "native screenshot: expected app bundle, content fixture, and supervisor path" >&2
  exit 2
fi

APP_BUNDLE=$1
CONTENT_PATH=$2
SUPERVISOR=$3

if [ ! -d "$APP_BUNDLE" ]; then
  echo "native screenshot: app bundle is missing: $APP_BUNDLE" >&2
  exit 2
fi
if [ ! -f "$CONTENT_PATH" ]; then
  echo "native screenshot: content fixture is missing: $CONTENT_PATH" >&2
  exit 2
fi
if [ ! -x "$SUPERVISOR" ]; then
  echo "native screenshot: supervisor is missing or not executable: $SUPERVISOR" >&2
  exit 2
fi

. "$SCRIPT_DIR/native-smoke-cleanup.sh"

TEMP_ROOT=${TMPDIR:-/tmp}
SCRATCH=$(/usr/bin/mktemp -d "$TEMP_ROOT/libfuturo-native-screenshot.XXXXXX")
FIFO=$SCRATCH/supervisor-control
STATUS=$SCRATCH/supervisor-status
SUPERVISOR_PID=
SUPERVISOR_SEQUENCE=0
CURRENT_MODE=
CURRENT_RESULT=
JOURNEYS_RUN=0

fail_mode() {
  printf 'native_screenshot: fail mode=%s detail=%s\n' "$CURRENT_MODE" "$1" >&2
  # The app's progress log names the failed journey phase; print it here.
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
  echo "native screenshot: supervisor exited with status $?" >&2
  return 2
}

request_test_app_termination() {
  case "${1:-}" in
    TERMINATE) ACTION=TERMINATE ;;
    FORCE_TERMINATE) ACTION=FORCE_TERMINATE ;;
    *) echo 'native screenshot: invalid termination request' >&2; return 2 ;;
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
    echo 'native screenshot: could not send a termination request' >&2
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
  echo 'native screenshot: supervisor did not acknowledge termination' >&2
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
      echo "native screenshot: preserving scratch after cleanup uncertainty: $SCRATCH" >&2
      exit "$STATUS_CODE"
    fi
    echo "native screenshot: preserving scratch for diagnosis: $SCRATCH" >&2
  else
    if ! stop_current_app; then
      echo "native screenshot: preserving scratch after cleanup uncertainty: $SCRATCH" >&2
      exit 1
    fi
    /bin/chmod -R u+rwX "$SCRATCH" 2>/dev/null || true
    case "$SCRATCH" in
      "${TEMP_ROOT%/}"/libfuturo-native-screenshot.*)
        /bin/rm -rf "$SCRATCH"
        ;;
      *)
        echo "native screenshot: refusing to remove unexpected scratch path: $SCRATCH" >&2
        exit 1
        ;;
    esac
  fi
  exec 3>&- || true
  exit "$STATUS_CODE"
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

/usr/bin/mkfifo "$FIFO"
exec 3<> "$FIFO"

launch_mode() {
  MODE=$1
  ROOT=$2
  RESULT=$3
  CURRENT_MODE=$MODE
  CURRENT_RESULT=$RESULT
  SUPERVISOR_PID=
  : > "$STATUS"
  set -- --content "$CONTENT_PATH" \
    --test-screenshot "$MODE" \
    --test-screenshot-root "$ROOT" \
    --test-result-file "$RESULT"
  if [ "$MODE" = copy ]; then
    # A run-private pasteboard keeps the user's general pasteboard untouched.
    set -- --content "$CONTENT_PATH" \
      --test-screenshot copy \
      --test-screenshot-root "$ROOT" \
      --test-pasteboard-name "libfuturo.native-screenshot.copy.$$" \
      --test-result-file "$RESULT"
  fi
  "$SUPERVISOR" "$STATUS" "$APP_BUNDLE" -- "$@" <&3 &
  SUPERVISOR_PID=$!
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
        unknown) fail_mode 'supervisor reported an unknown app state' ;;
      esac
    fi
    /bin/sleep 0.1
    ATTEMPT=$((ATTEMPT + 1))
  done
  [ -f "$RESULT" ] || fail_mode 'app produced no result within 30 seconds'
}

wait_for_termination() {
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

entry_count() {
  /usr/bin/find "$1" -mindepth 1 -maxdepth 1 | /usr/bin/grep -c . || true
}

png_names() {
  /usr/bin/find "$1" -mindepth 1 -maxdepth 1 -type f -name '*.png' | LC_ALL=C sort
}

png_count() {
  png_names "$1" | /usr/bin/grep -c . || true
}

# Leak needles. An empty pattern matches every line, so none may be empty.
ACCOUNT_NAME=$(/usr/bin/id -un)
CONTENT_NAME=$(/usr/bin/basename "$CONTENT_PATH")
for NEEDLE in "$SCRATCH" "${HOME:-}" "$ACCOUNT_NAME" \
    "$CONTENT_NAME" "${CONTENT_NAME%.*}"; do
  if [ -z "$NEEDLE" ]; then
    echo 'native screenshot: refusing to scan with an empty leak needle' >&2
    exit 2
  fi
done
LEAK_CATEGORY=

# file_holds FILE NEEDLE [word]
file_holds() {
  HOLDS_STATUS=0
  if [ "${3:-}" = word ]; then
    LC_ALL=C /usr/bin/grep -a -F -w -q -e "$2" "$1" || HOLDS_STATUS=$?
  else
    LC_ALL=C /usr/bin/grep -a -F -q -e "$2" "$1" || HOLDS_STATUS=$?
  fi
  [ "$HOLDS_STATUS" -le 1 ] || fail_mode "could not scan $(/usr/bin/basename "$1")"
  return "$HOLDS_STATUS"
}

scan_identity() {
  LEAK_CATEGORY=
  if file_holds "$1" "$SCRATCH"; then
    LEAK_CATEGORY=leak-scratch
  elif file_holds "$1" "$HOME"; then
    LEAK_CATEGORY=leak-home
  elif file_holds "$1" '/Users/'; then
    LEAK_CATEGORY=leak-users-path
  elif file_holds "$1" "$CONTENT_NAME" ||
      file_holds "$1" "${CONTENT_NAME%.*}"; then
    LEAK_CATEGORY=leak-content
  fi
  [ -z "$LEAK_CATEGORY" ]
}

# Published bytes, including textual PNG chunks. The account name is left out: a
# short user name can occur by chance in compressed pixels.
scan_artifact() {
  scan_identity "$1" || return 1
  if file_holds "$1" tEXt || file_holds "$1" iTXt || file_holds "$1" zTXt; then
    LEAK_CATEGORY=leak-chunk
  fi
  [ -z "$LEAK_CATEGORY" ]
}

# Result and progress evidence.
scan_evidence() {
  scan_identity "$1" || return 1
  if file_holds "$1" "$ACCOUNT_NAME" word; then
    LEAK_CATEGORY=leak-account
  fi
  [ -z "$LEAK_CATEGORY" ]
}

assert_artifact_clean() {
  scan_artifact "$1" ||
    fail_mode "$(/usr/bin/basename "$1"): $LEAK_CATEGORY"
}

assert_no_path_leak() {
  for EVIDENCE in "$1" "$1.progress"; do
    scan_evidence "$EVIDENCE" ||
      fail_mode "$(/usr/bin/basename "$EVIDENCE"): $LEAK_CATEGORY"
  done
}

assert_screenshot_name() {
  AS_NAME=$1
  if ! printf '%s\n' "$AS_NAME" | /usr/bin/grep -E -q \
      '^LibFuturo-[A-Za-z0-9._-]+-[0-9]{8}-[0-9]{6}(-[0-9]+)?\.png$'; then
    fail_mode "saved basename is not neutral: $AS_NAME"
  fi
}

assert_file_mode() {
  AF_PATH=$1
  AF_EXPECTED=$2
  AF_ACTUAL=$(/usr/bin/stat -f '%Lp' "$AF_PATH")
  [ "$AF_ACTUAL" = "$AF_EXPECTED" ] ||
    fail_mode "mode for $(basename "$AF_PATH") is $AF_ACTUAL, expected $AF_EXPECTED"
}

run_mode() {
  count_journey
  MODE=$1
  ROOT=$SCRATCH/root-$MODE
  RESULT=$SCRATCH/result-$MODE.txt
  /bin/mkdir -p "$ROOT"
  /bin/chmod 700 "$ROOT"
  case "$MODE" in
    save|paused)
      printf 'unrelated\n' > "$ROOT/keep.txt"
      /bin/chmod 600 "$ROOT/keep.txt"
      ;;
    unwritable)
      /bin/chmod 500 "$ROOT"
      ;;
  esac
  launch_mode "$MODE" "$ROOT" "$RESULT"
  wait_for_result "$RESULT"
  EXPECTED="installed_macos_host: native-screenshot mode=$MODE result=pass"
  if ! /usr/bin/grep -Fqx "$EXPECTED" "$RESULT"; then
    [ ! -f "$RESULT.progress" ] || /bin/cat "$RESULT.progress" >&2
    fail_mode 'app result marker is missing or unexpected'
  fi
  wait_for_termination
  reap_mode
  PROGRESS=$RESULT.progress
  assert_no_path_leak "$RESULT"
  case "$MODE" in
    disabled)
      [ "$(entry_count "$ROOT")" -eq 0 ] ||
        fail_mode 'disabled mode created a file'
      /usr/bin/grep -Fq 'disabled take=disabled copy=noop files=0' "$PROGRESS" ||
        fail_mode 'disabled evidence is missing'
      ;;
    save)
      [ "$(png_count "$ROOT")" -eq 2 ] ||
        fail_mode "save mode wrote $(png_count "$ROOT") PNG(s), expected 2"
      for NAME in $(png_names "$ROOT"); do
        assert_screenshot_name "$(basename "$NAME")"
        assert_file_mode "$NAME" 600
        assert_artifact_clean "$NAME"
      done
      assert_file_mode "$ROOT" 700
      [ -z "$(/usr/bin/find "$ROOT" -name '*.partial')" ] ||
        fail_mode 'save mode left a staging file'
      printf 'unrelated\n' | /usr/bin/diff -q - "$ROOT/keep.txt" >/dev/null ||
        fail_mode 'save mode altered the unrelated keep.txt'
      assert_file_mode "$ROOT/keep.txt" 600
      /usr/bin/grep -Fq 'save name=' "$PROGRESS" ||
        fail_mode 'save evidence is missing'
      /usr/bin/grep -Fq 'bytes=match' "$PROGRESS" ||
        fail_mode 'saved raster did not match the presented surface'
      /usr/bin/grep -Fq 'reveal=recorded' "$PROGRESS" ||
        fail_mode 'reveal recorder did not fire'
      /usr/bin/grep -Fq 'status-cleared' "$PROGRESS" ||
        fail_mode 'footer status did not clear'
      /usr/bin/grep -Eq 'frames-advanced=[2-9]|frames-advanced=[1-9][0-9]' \
        "$PROGRESS" || fail_mode 'frames did not advance across the save'
      /usr/bin/grep -Fq 'save menu-action=ok files=2' "$PROGRESS" ||
        fail_mode 'menu action save evidence is missing'
      ;;
    paused)
      [ "$(png_count "$ROOT")" -eq 1 ] ||
        fail_mode "paused mode wrote $(png_count "$ROOT") PNG(s), expected 1"
      NAME=$(png_names "$ROOT")
      assert_screenshot_name "$(basename "$NAME")"
      assert_file_mode "$NAME" 600
      assert_artifact_clean "$NAME"
      /usr/bin/grep -Fq 'paused save=file bytes=match enabled=yes' "$PROGRESS" ||
        fail_mode 'paused save evidence is missing'
      ;;
    copy)
      [ "$(entry_count "$ROOT")" -eq 0 ] ||
        fail_mode 'copy mode wrote a file'
      /usr/bin/grep -Fq 'copy pasteboard=private' "$PROGRESS" ||
        fail_mode 'copy pasteboard evidence is missing'
      /usr/bin/grep -Fq 'root-files=0' "$PROGRESS" ||
        fail_mode 'copy mode did not prove the empty root'
      ;;
    unwritable)
      [ "$(entry_count "$ROOT")" -eq 0 ] ||
        fail_mode 'unwritable mode left an entry in the root'
      [ "$(png_count "$ROOT")" -eq 0 ] ||
        fail_mode 'unwritable mode wrote a PNG'
      [ -z "$(/usr/bin/find "$ROOT" -name '*.partial')" ] ||
        fail_mode 'unwritable mode left a staging file'
      assert_file_mode "$ROOT" 500
      /usr/bin/grep -Fq 'unwritable announcement=high' "$PROGRESS" ||
        fail_mode 'unwritable failure evidence is missing'
      FAILURE_LINE=$(/usr/bin/grep -F 'screenshot-test: unwritable' "$PROGRESS")
      case "$FAILURE_LINE" in
        *"/"*|*"~"*) fail_mode 'failure message leaked a path' ;;
      esac
      /usr/bin/grep -Eq 'frames-advanced=[2-9]|frames-advanced=[1-9][0-9]' \
        "$PROGRESS" || fail_mode 'frames did not advance after the failure'
      ;;
  esac
}

# Each scan must reject a deliberate violation and accept the unmodified copy.
expect_leak() {
  if "$1" "$2"; then
    fail_mode "injected violation was accepted, expected $3"
  fi
  [ "$LEAK_CATEGORY" = "$3" ] ||
    fail_mode "injected violation reported $LEAK_CATEGORY, expected $3"
}

run_leak_controls() {
  CURRENT_MODE=leak-controls
  CONTROLS=$SCRATCH/controls
  /bin/mkdir -p "$CONTROLS"
  PUBLISHED=$(png_names "$SCRATCH/root-paused")

  /bin/cp "$PUBLISHED" "$CONTROLS/artifact.png"
  assert_artifact_clean "$CONTROLS/artifact.png"
  printf 'tEXt' >> "$CONTROLS/artifact.png"
  expect_leak scan_artifact "$CONTROLS/artifact.png" leak-chunk

  /bin/cp "$SCRATCH/result-paused.txt" "$CONTROLS/result.txt"
  scan_evidence "$CONTROLS/result.txt" ||
    fail_mode "clean result copy was rejected: $LEAK_CATEGORY"
  printf '%s\n' "$CONTENT_NAME" >> "$CONTROLS/result.txt"
  expect_leak scan_evidence "$CONTROLS/result.txt" leak-content
  printf 'native_screenshot: leak-controls=pass\n'
}

SCREENSHOT_MODES="disabled save paused copy unwritable"
for SCREENSHOT_MODE in $SCREENSHOT_MODES; do
  run_mode "$SCREENSHOT_MODE"
done
run_leak_controls

[ "$JOURNEYS_RUN" -eq 5 ] ||
  fail_mode "executed $JOURNEYS_RUN journeys, expected 5"
printf 'native_screenshot: journeys=%s expected=5\n' "$JOURNEYS_RUN"
printf 'native_screenshot: result=pass\n'

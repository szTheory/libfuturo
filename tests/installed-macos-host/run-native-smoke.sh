#!/bin/sh
set -eu

if [ "$#" -ne 3 ]; then
  echo "native host smoke: expected app bundle, fixture path, and supervisor path" >&2
  exit 2
fi

APP_BUNDLE=$1
CONTENT_PATH=$2
SUPERVISOR=$3
SCRIPT_DIR=$(CDPATH= cd "$(dirname "$0")" && pwd -P)
. "$SCRIPT_DIR/native-smoke-cleanup.sh"
APP_EXECUTABLE=$APP_BUNDLE/Contents/MacOS/installed_macos_host
if [ ! -x "$APP_EXECUTABLE" ]; then
  echo "native host smoke: app executable is missing: $APP_EXECUTABLE" >&2
  exit 2
fi
if [ ! -x "$SUPERVISOR" ]; then
  echo "native host smoke: supervisor is missing or not executable: $SUPERVISOR" >&2
  exit 2
fi
TEMP_ROOT=${TMPDIR:-/tmp}
SCRATCH=$(/usr/bin/mktemp -d "$TEMP_ROOT/libfuturo-host-smoke.XXXXXX")
RESULT_FILE=$SCRATCH/result.txt
PROGRESS_FILE=$RESULT_FILE.progress
SUPERVISOR_CONTROL=$SCRATCH/supervisor-control
SUPERVISOR_STATUS=$SCRATCH/supervisor-status
SUPERVISOR_PID=
SUPERVISOR_SEQUENCE=0
current_test_pids() {
  native_smoke_find_owned_pids /usr/bin/pgrep /bin/ps installed_macos_host "$RESULT_FILE"
}
read_supervisor_state() {
  if SUPERVISOR_LINE=$(/bin/cat "$SUPERVISOR_STATUS" 2>/dev/null); then
    :
  else
    return 2
  fi
  set -- $SUPERVISOR_LINE
  SUPERVISOR_STATE=${1:-}
  SUPERVISOR_ACK=0
  case "$SUPERVISOR_STATE" in
    running)
      [ "$#" -eq 2 ] || return 2
      SUPERVISOR_ACK=$2
      ;;
    exited)
      [ "$#" -eq 3 ] || return 2
      SUPERVISOR_ACK=$3
      ;;
    unknown)
      [ "$#" -eq 3 ] || return 2
      SUPERVISOR_ACK=$2
      ;;
    *) return 2 ;;
  esac
  case "$SUPERVISOR_ACK" in
    ''|*[!0-9]*) return 2 ;;
  esac
}
test_app_is_running() {
  read_supervisor_state || return 2
  case "$SUPERVISOR_STATE" in
    running) return 0 ;;
    exited) return 1 ;;
    *) echo 'native host smoke: supervisor could not establish app state' >&2; return 2 ;;
  esac
}
signal_test_app() {
  if test_app_is_running; then
    :
  else
    TEST_APP_STATUS=$?
    [ "$TEST_APP_STATUS" -eq 1 ] && return 0
    return 2
  fi

  SUPERVISOR_SEQUENCE=$((SUPERVISOR_SEQUENCE + 1))
  if ! printf '%s %s\n' "$1" "$SUPERVISOR_SEQUENCE" >&3; then
    echo 'native host smoke: could not send a signal request to the supervisor' >&2
    return 2
  fi

  SIGNAL_ATTEMPT=0
  while [ "$SIGNAL_ATTEMPT" -lt 20 ]; do
    if read_supervisor_state && [ "$SUPERVISOR_ACK" -ge "$SUPERVISOR_SEQUENCE" ]; then
      [ "$SUPERVISOR_STATE" != unknown ] || return 2
      return 0
    fi
    /bin/sleep 0.1
    SIGNAL_ATTEMPT=$((SIGNAL_ATTEMPT + 1))
  done
  echo 'native host smoke: supervisor did not acknowledge its signal request' >&2
  return 2
}
cleanup_sleep() {
  /bin/sleep "$1"
}
terminate_test_app() {
  native_smoke_terminate_owned_process signal_test_app test_app_is_running cleanup_sleep 50 50
}
preserve_smoke_scratch() {
  if PRESERVED_OWNED_PIDS=$(current_test_pids); then
    echo "native host smoke: cleanup could not be confirmed; preserving $1; owned PIDs: $PRESERVED_OWNED_PIDS" >&2
  else
    PRESERVE_DISCOVERY_STATUS=$?
    if [ "$PRESERVE_DISCOVERY_STATUS" -eq 1 ]; then
      echo "native host smoke: cleanup could not be confirmed; preserving $1; no matching app process remains" >&2
    else
      echo "native host smoke: process state is unknown; preserving $1" >&2
    fi
  fi
}
remove_smoke_scratch() {
  exec 3>&-
  /bin/rm -rf "$1"
}
reap_supervisor() {
  wait "$1" 2>/dev/null || true
}
stop_supervised_app() {
  if [ -z "$SUPERVISOR_PID" ]; then
    return 0
  fi

  if native_smoke_stop_owned_child \
      "$SUPERVISOR_PID" signal_test_app test_app_is_running \
      cleanup_sleep 20 10 reap_supervisor; then
    SUPERVISOR_PID=
    return 0
  else
    return $?
  fi
}
cleanup() {
  STATUS=$?
  trap - EXIT
  if [ "$STATUS" -ne 0 ]; then
    if native_smoke_cleanup_failed_run \
        stop_supervised_app terminate_test_app preserve_smoke_scratch \
        remove_smoke_scratch "$SCRATCH"; then
      :
    else
      CLEANUP_STATUS=$?
      if [ "$CLEANUP_STATUS" -eq 2 ]; then
        echo 'native host smoke: cleanup ended with unknown process state' >&2
      fi
    fi
  else
    if native_smoke_cleanup_successful_run \
        stop_supervised_app preserve_smoke_scratch remove_smoke_scratch "$SCRATCH"; then
      :
    else
      CLEANUP_STATUS=$?
      exit "$CLEANUP_STATUS"
    fi
  fi
  exit "$STATUS"
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

/bin/sh "$SCRIPT_DIR/test-native-smoke-cleanup.sh" "$SUPERVISOR"

/usr/bin/mkfifo "$SUPERVISOR_CONTROL"
exec 3<> "$SUPERVISOR_CONTROL"
"$SUPERVISOR" "$SUPERVISOR_STATUS" -- "$APP_EXECUTABLE" \
  --content "$CONTENT_PATH" \
  --test-production-view \
  --test-close-after-presentations 2 \
  --test-result-file "$RESULT_FILE" <&3 &
SUPERVISOR_PID=$!

EXPECTED='installed_macos_host: profile=muhtari-ntsc-v1 native-window=pass presentation=pass close=pass result=pass'
PRODUCTION_VIEW_EXPECTED='installed_macos_host: production-view=LFHostView input=port0-fire startup-rgb=pass geometry=320:242,fit,letterbox capture=backing-rgba controls=rgb,geometry result=pass'
ATTEMPT=0
while [ ! -f "$RESULT_FILE" ] && [ "$ATTEMPT" -lt 200 ]; do
  /bin/sleep 0.1
  ATTEMPT=$((ATTEMPT + 1))
done
if [ ! -f "$RESULT_FILE" ]; then
  echo 'native host smoke: app produced no result within 20 seconds' >&2
  if [ -f "$PROGRESS_FILE" ]; then
    /bin/cat "$PROGRESS_FILE" >&2
  fi
  exit 1
fi
if ! /usr/bin/grep -Fqx "$EXPECTED" "$RESULT_FILE"; then
  echo 'native host smoke: app produced an unexpected result' >&2
  /bin/cat "$RESULT_FILE" >&2
  exit 1
fi
if ! /usr/bin/grep -Fqx "$PRODUCTION_VIEW_EXPECTED" "$RESULT_FILE"; then
  echo 'native host smoke: production-view result marker is missing' >&2
  exit 1
fi
if native_smoke_wait_for_owned_app_exit test_app_is_running cleanup_sleep 50; then
  :
else
  APP_EXIT_STATUS=$?
  case "$APP_EXIT_STATUS" in
    1) echo 'native host smoke: app wrote success but did not exit' >&2 ;;
    *) echo 'native host smoke: app exit could not be confirmed because process inspection failed' >&2 ;;
  esac
  exit 1
fi

SMOKE_RESULT_OUTPUT=$(/bin/cat "$RESULT_FILE")
PRODUCTION_VIEW_OUTPUT=$(/usr/bin/grep '^production-view-observation ' "$PROGRESS_FILE")
if native_smoke_cleanup_successful_run \
    stop_supervised_app preserve_smoke_scratch remove_smoke_scratch "$SCRATCH"; then
  trap - EXIT
  printf '%s\n' "$SMOKE_RESULT_OUTPUT" "$PRODUCTION_VIEW_OUTPUT"
  echo 'native_window_smoke: cleanup=confirmed scratch=removed result=pass'
else
  SUCCESS_CLEANUP_STATUS=$?
  trap - EXIT
  exit "$SUCCESS_CLEANUP_STATUS"
fi

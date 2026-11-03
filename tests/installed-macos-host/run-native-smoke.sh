#!/bin/sh
set -eu

if [ "$#" -ne 2 ]; then
  echo "native host smoke: expected app bundle and fixture path" >&2
  exit 2
fi

APP_BUNDLE=$1
CONTENT_PATH=$2
SCRIPT_DIR=$(CDPATH= cd "$(dirname "$0")" && pwd -P)
. "$SCRIPT_DIR/native-smoke-cleanup.sh"
TEMP_ROOT=${TMPDIR:-/tmp}
SCRATCH=$(/usr/bin/mktemp -d "$TEMP_ROOT/libfuturo-host-smoke.XXXXXX")
RESULT_FILE=$SCRATCH/result.txt
PROGRESS_FILE=$RESULT_FILE.progress
OPEN_PID=
current_test_pids() {
  for CANDIDATE_PID in $(/usr/bin/pgrep -x installed_macos_host 2>/dev/null || true); do
    PROCESS_COMMAND=$(/bin/ps -p "$CANDIDATE_PID" -o command= 2>/dev/null || true)
    case "$PROCESS_COMMAND" in
      *"$RESULT_FILE"*) echo "$CANDIDATE_PID" ;;
    esac
  done
}
signal_test_app() {
  SIGNAL=$1
  for CANDIDATE_PID in $(current_test_pids); do
    /bin/kill "-$SIGNAL" "$CANDIDATE_PID" 2>/dev/null || true
  done
}
test_app_is_running() {
  [ -n "$(current_test_pids)" ]
}
cleanup_sleep() {
  /bin/sleep "$1"
}
terminate_test_app() {
  native_smoke_terminate_owned_app signal_test_app test_app_is_running cleanup_sleep 50 50
}
preserve_smoke_scratch() {
  echo "native host smoke: owned app did not exit after SIGKILL; preserving $1; owned PIDs: $(current_test_pids)" >&2
}
remove_smoke_scratch() {
  /bin/rm -rf "$1"
}
stop_open_launcher() {
  if [ -n "$OPEN_PID" ]; then
    /bin/kill -TERM "$OPEN_PID" 2>/dev/null || true
    wait "$OPEN_PID" 2>/dev/null || true
    OPEN_PID=
  fi
}
cleanup() {
  STATUS=$?
  trap - EXIT
  if [ "$STATUS" -ne 0 ]; then
    if ! native_smoke_cleanup_failed_run \
        stop_open_launcher terminate_test_app preserve_smoke_scratch \
        remove_smoke_scratch "$SCRATCH"; then
      exit "$STATUS"
    fi
  else
    remove_smoke_scratch "$SCRATCH"
  fi
  exit "$STATUS"
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

/bin/sh "$SCRIPT_DIR/test-native-smoke-cleanup.sh"

/usr/bin/open -W -n -a "$APP_BUNDLE" --args \
  --content "$CONTENT_PATH" \
  --test-production-view \
  --test-close-after-presentations 2 \
  --test-result-file "$RESULT_FILE" &
OPEN_PID=$!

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
ATTEMPT=0
while [ -n "$(current_test_pids)" ] && [ "$ATTEMPT" -lt 50 ]; do
  /bin/sleep 0.1
  ATTEMPT=$((ATTEMPT + 1))
done
if [ -n "$(current_test_pids)" ]; then
  echo 'native host smoke: app wrote success but did not exit' >&2
  exit 1
fi
stop_open_launcher

/bin/cat "$RESULT_FILE"
/usr/bin/grep '^production-view-observation ' "$PROGRESS_FILE"

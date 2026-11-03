#!/bin/sh
set -eu

if [ "$#" -ne 2 ]; then
  echo "native host smoke: expected app bundle and fixture path" >&2
  exit 2
fi

APP_BUNDLE=$1
CONTENT_PATH=$2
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
stop_test_app() {
  for CANDIDATE_PID in $(current_test_pids); do
    /bin/kill -TERM "$CANDIDATE_PID" 2>/dev/null || true
  done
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
    stop_test_app
    stop_open_launcher
  fi
  /bin/rm -rf "$SCRATCH"
  exit "$STATUS"
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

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

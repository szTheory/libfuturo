#!/bin/sh
set -eu

if [ "$#" -ne 3 ]; then
  echo 'native DMG app save restart: expected app bundle, fixture, evidence directory' >&2
  exit 2
fi

APP_BUNDLE=$1
CONTENT_PATH=$2
EVIDENCE_DIR=$3
if [ ! -d "$APP_BUNDLE" ] || [ ! -f "$CONTENT_PATH" ]; then
  echo 'native DMG app save restart: app bundle or fixture is missing' >&2
  exit 2
fi
EXECUTABLE_NAME=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' \
  "$APP_BUNDLE/Contents/Info.plist")
APP_EXECUTABLE=$APP_BUNDLE/Contents/MacOS/$EXECUTABLE_NAME
if [ ! -x "$APP_EXECUTABLE" ]; then
  echo 'native DMG app save restart: bundle executable is missing or not executable' >&2
  exit 2
fi

/bin/mkdir -p "$EVIDENCE_DIR"
RUN_ROOT=$(/usr/bin/mktemp -d "$EVIDENCE_DIR/native-dmg-app-save-restart.XXXXXX")
SAVE_ROOT=$RUN_ROOT/save-root
/bin/mkdir -m 700 "$SAVE_ROOT"
APP_PIDS=
OPEN_PID=
RESULT_FILE=
PROGRESS_FILE=
OPEN_LOG=

find_app_pids() {
  /bin/ps -axww -o pid= -o command= 2>/dev/null |
      /usr/bin/awk -v executable="$APP_EXECUTABLE" -v marker="$RESULT_FILE" '
        index($0, executable) > 0 && index($0, marker) > 0 {
          if ($1 ~ /^[0-9]+$/) print $1
        }'
}

process_matches_stage() {
  MATCHED_COMMAND=$(/bin/ps -ww -p "$1" -o command= 2>/dev/null || true)
  case "$MATCHED_COMMAND" in
    *"$APP_EXECUTABLE"*"$RESULT_FILE"*) return 0 ;;
    *) return 1 ;;
  esac
}

stop_exact_test_processes() {
  for PROCESS_PID in $(find_app_pids); do
    if process_matches_stage "$PROCESS_PID"; then
      /bin/kill -TERM "$PROCESS_PID" 2>/dev/null || true
    fi
  done
  STOP_ATTEMPT=0
  while [ "$STOP_ATTEMPT" -lt 30 ]; do
    APP_PIDS=$(find_app_pids)
    [ -n "$APP_PIDS" ] || break
    /bin/sleep 0.1
    STOP_ATTEMPT=$((STOP_ATTEMPT + 1))
  done
  for PROCESS_PID in $(find_app_pids); do
    if process_matches_stage "$PROCESS_PID"; then
      /bin/kill -KILL "$PROCESS_PID" 2>/dev/null || true
    fi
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
    stop_exact_test_processes
    stop_open_launcher
    echo "native DMG app save restart: preserving evidence at $RUN_ROOT" >&2
    if [ -n "$PROGRESS_FILE" ] && [ -f "$PROGRESS_FILE" ]; then
      /bin/cat "$PROGRESS_FILE" >&2
    fi
    if [ -n "$OPEN_LOG" ] && [ -f "$OPEN_LOG" ]; then
      /bin/cat "$OPEN_LOG" >&2
    fi
  else
    echo "native_dmg_save_app_restart: processes=2 hidden=pass save-recovered=pass result=pass evidence=$RUN_ROOT"
  fi
  exit "$STATUS"
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

if ! /bin/sh "$(dirname "$0")/native-app-bundle-preflight.sh" \
    "$APP_BUNDLE" "$RUN_ROOT/bundle-preflight.txt"; then
  echo 'native DMG app save restart: bundle failed its no-launch preflight' >&2
  /bin/cat "$RUN_ROOT/bundle-preflight.txt" >&2
  exit 1
fi

run_stage() {
  STAGE=$1
  APP_FLAG=$2
  EXPECTED=$3
  RESULT_FILE=$RUN_ROOT/$STAGE-result.txt
  PROGRESS_FILE=$RESULT_FILE.progress
  OPEN_LOG=$RUN_ROOT/$STAGE-open.log
  printf 'native-dmg-app-save: stage=%s launch=requested\n' "$STAGE" > "$PROGRESS_FILE"
  /usr/bin/open -g -n -a "$APP_BUNDLE" --args \
    "$APP_FLAG" "$SAVE_ROOT" --content "$CONTENT_PATH" \
    --test-result-file "$RESULT_FILE" >"$OPEN_LOG" 2>&1 &
  OPEN_PID=$!

  ATTEMPT=0
  while [ ! -f "$RESULT_FILE" ] && [ "$ATTEMPT" -lt 200 ]; do
    APP_PIDS=$(find_app_pids)
    if [ -z "$APP_PIDS" ] && [ -n "$OPEN_PID" ] &&
       ! /bin/kill -0 "$OPEN_PID" 2>/dev/null; then
      if wait "$OPEN_PID"; then
        OPEN_STATUS=0
      else
        OPEN_STATUS=$?
      fi
      OPEN_PID=
      if [ "$OPEN_STATUS" -ne 0 ]; then
        echo "native DMG app save restart: $STAGE background open failed with status $OPEN_STATUS" >&2
        /bin/cat "$OPEN_LOG" >&2
        return 1
      fi
    fi
    /bin/sleep 0.1
    ATTEMPT=$((ATTEMPT + 1))
  done
  if [ ! -f "$RESULT_FILE" ]; then
    echo "native DMG app save restart: $STAGE app produced no result within 20 seconds" >&2
    /bin/cat "$PROGRESS_FILE" >&2
    /bin/cat "$OPEN_LOG" >&2
    return 1
  fi
  if ! /usr/bin/grep -Fqx "$EXPECTED" "$RESULT_FILE" ||
     ! /usr/bin/grep -Fq 'dmg-battery-save: oracle=pass' "$PROGRESS_FILE" ||
     ! /usr/bin/grep -Fq 'dmg-battery-save: result-write=pass' "$PROGRESS_FILE"; then
    echo "native DMG app save restart: $STAGE result did not match its lifecycle oracle" >&2
    /bin/cat "$RESULT_FILE" >&2
    /bin/cat "$PROGRESS_FILE" >&2
    return 1
  fi

  TERMINATION_ATTEMPT=0
  while [ -n "$(find_app_pids)" ] && [ "$TERMINATION_ATTEMPT" -lt 200 ]; do
    /bin/sleep 0.1
    TERMINATION_ATTEMPT=$((TERMINATION_ATTEMPT + 1))
  done
  if [ -n "$(find_app_pids)" ]; then
    echo "native DMG app save restart: $STAGE app wrote success but did not exit within 20 seconds" >&2
    return 1
  fi
  if [ -n "$OPEN_PID" ]; then
    if wait "$OPEN_PID"; then
      OPEN_PID=
    else
      OPEN_STATUS=$?
      OPEN_PID=
      echo "native DMG app save restart: $STAGE open launcher exited with status $OPEN_STATUS" >&2
      /bin/cat "$OPEN_LOG" >&2
      return 1
    fi
  fi
  /bin/cat "$RESULT_FILE"
}

run_stage first --test-dmg-save-first \
  'installed_macos_host: dmg-battery-save=checkpoint-1 import=default export-before-destroy=pass callbacks=0 result=pass'
run_stage restart --test-dmg-save-restart \
  'installed_macos_host: dmg-battery-save=checkpoint-2 import-before-advance=pass export-before-destroy=pass callbacks=0 result=pass'

if [ -z "$(/bin/ls -A "$SAVE_ROOT")" ]; then
  echo 'native DMG app save restart: first app left no committed record' >&2
  exit 1
fi

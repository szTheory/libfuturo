#!/bin/sh
set -eu

if [ "$#" -ne 3 ]; then
  echo 'headless DMG save restart: expected host tracer, fixture, evidence directory' >&2
  exit 2
fi

HOST_TRACER=$1
CONTENT_PATH=$2
EVIDENCE_DIR=$3

if [ ! -x "$HOST_TRACER" ] || [ ! -f "$CONTENT_PATH" ]; then
  echo 'headless DMG save restart: tracer or fixture is missing' >&2
  exit 2
fi

/bin/mkdir -p "$EVIDENCE_DIR"
RUN_ROOT=$(/usr/bin/mktemp -d "$EVIDENCE_DIR/headless-dmg-save-restart.XXXXXX")
SAVE_ROOT=$RUN_ROOT/save-root
/bin/mkdir -m 700 "$SAVE_ROOT"
CHILD_PID=

cleanup() {
  STATUS=$?
  trap - EXIT
  if [ -n "$CHILD_PID" ]; then
    if /bin/kill -0 "$CHILD_PID" 2>/dev/null; then
      /bin/kill -TERM "$CHILD_PID" 2>/dev/null || true
      wait "$CHILD_PID" 2>/dev/null || true
    fi
    CHILD_PID=
  fi
  if [ "$STATUS" -eq 0 ]; then
    echo "native_dmg_save_restart: processes=3 headless=no-gui isolated-save-root=pass failure=old-save-preserved shutdown=pass recovery=pass result=pass evidence=$RUN_ROOT"
  else
    echo "headless DMG save restart: preserving evidence at $RUN_ROOT" >&2
  fi
  exit "$STATUS"
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

run_stage() {
  STAGE=$1
  EXPECTED=$2
  RESULT_PATH=$RUN_ROOT/$STAGE-result.txt
  LOG_PATH=$RUN_ROOT/$STAGE.log
  "$HOST_TRACER" --dmg-battery-restart-stage "$STAGE" \
    "$CONTENT_PATH" "$SAVE_ROOT" "$RESULT_PATH" >"$LOG_PATH" 2>&1 &
  CHILD_PID=$!

  ATTEMPT=0
  while [ ! -f "$RESULT_PATH" ] && [ "$ATTEMPT" -lt 150 ]; do
    if ! /bin/kill -0 "$CHILD_PID" 2>/dev/null; then
      break
    fi
    /bin/sleep 0.1
    ATTEMPT=$((ATTEMPT + 1))
  done
  if [ ! -f "$RESULT_PATH" ]; then
    if /bin/kill -0 "$CHILD_PID" 2>/dev/null; then
      /bin/kill -TERM "$CHILD_PID" 2>/dev/null || true
    fi
    if wait "$CHILD_PID"; then
      CHILD_STATUS=0
    else
      CHILD_STATUS=$?
    fi
    CHILD_PID=
    echo "headless DMG save restart: $STAGE process produced no result (status $CHILD_STATUS)" >&2
    /bin/cat "$LOG_PATH" >&2
    return 1
  fi
  if wait "$CHILD_PID"; then
    CHILD_STATUS=0
  else
    CHILD_STATUS=$?
  fi
  CHILD_PID=
  if [ "$CHILD_STATUS" -ne 0 ] || ! /usr/bin/grep -Fqx "$EXPECTED" "$RESULT_PATH"; then
    echo "headless DMG save restart: $STAGE process failed its independent checkpoint" >&2
    /bin/cat "$LOG_PATH" >&2
    /bin/cat "$RESULT_PATH" >&2
    return 1
  fi
  /bin/cat "$RESULT_PATH"
}

run_stage first \
  'host_tracer: dmg_battery_restart stage=first checkpoint=1 import=default import-before-advance=n/a export-before-destroy=pass result=pass'
if [ -z "$(/bin/ls -A "$SAVE_ROOT")" ]; then
  echo 'headless DMG save restart: first process left no committed record' >&2
  exit 1
fi
run_stage failure \
  'host_tracer: dmg_battery_restart stage=failure checkpoint=2 import=restored import-before-advance=pass export-before-destroy=failed-preserved shutdown=pass result=pass'
run_stage restart \
  'host_tracer: dmg_battery_restart stage=restart checkpoint=2 import=restored import-before-advance=pass export-before-destroy=pass result=pass'

echo 'native_dmg_save_restart: processes=3 headless=no-gui isolated-save-root=pass failure=old-save-preserved shutdown=pass recovery=pass result=pass' > "$RUN_ROOT/evidence.txt"

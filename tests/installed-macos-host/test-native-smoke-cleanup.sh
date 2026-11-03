#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH= cd "$(dirname "$0")" && pwd -P)
. "$SCRIPT_DIR/native-smoke-cleanup.sh"
if [ "$#" -ne 1 ] || [ ! -x "$1" ]; then
  echo 'native host smoke: expected executable supervisor path' >&2
  exit 2
fi
SUPERVISOR=$1
"$SUPERVISOR" --test-exit-reuse-control
CTEST_CONTROL_DIR=
SUPERVISOR_STATUS_CONTROL_FILE=
APP_EXIT_CONTROL_DIR=
APP_EXIT_SUPERVISOR_PID=
PROTOCOL_CONTROL_DIR=
PROTOCOL_SUPERVISOR_PID=
PROTOCOL_FD_OPEN=0

cleanup_ctest_control() {
  if [ -n "$CTEST_CONTROL_DIR" ]; then
    rm -f "$CTEST_CONTROL_DIR/fail-after-marker.sh" \
      "$CTEST_CONTROL_DIR/ctest-output.txt" \
      "$CTEST_CONTROL_DIR/CTestTestfile.cmake" \
      "$CTEST_CONTROL_DIR/Testing/Temporary/LastTestsFailed.log" \
      "$CTEST_CONTROL_DIR/Testing/Temporary/CTestCostData.txt" \
      "$CTEST_CONTROL_DIR/Testing/Temporary/LastTest.log"
    rmdir "$CTEST_CONTROL_DIR/Testing/Temporary" 2>/dev/null || true
    rmdir "$CTEST_CONTROL_DIR/Testing" 2>/dev/null || true
    rmdir "$CTEST_CONTROL_DIR" 2>/dev/null || true
    CTEST_CONTROL_DIR=
  fi
  if [ -n "$SUPERVISOR_STATUS_CONTROL_FILE" ]; then
    rm -f "$SUPERVISOR_STATUS_CONTROL_FILE"
    SUPERVISOR_STATUS_CONTROL_FILE=
  fi
  if [ -n "$APP_EXIT_SUPERVISOR_PID" ]; then
    kill -KILL "$APP_EXIT_SUPERVISOR_PID" 2>/dev/null || true
    wait "$APP_EXIT_SUPERVISOR_PID" 2>/dev/null || true
    APP_EXIT_SUPERVISOR_PID=
  fi
  if [ -n "$APP_EXIT_CONTROL_DIR" ]; then
    rm -f "$APP_EXIT_CONTROL_DIR/result.txt" \
      "$APP_EXIT_CONTROL_DIR/status.txt" \
      "$APP_EXIT_CONTROL_DIR/success-marker.txt" \
      "$APP_EXIT_CONTROL_DIR/control.fifo"
    rmdir "$APP_EXIT_CONTROL_DIR" 2>/dev/null || true
    APP_EXIT_CONTROL_DIR=
  fi
  if [ -n "$PROTOCOL_SUPERVISOR_PID" ]; then
    kill -KILL "$PROTOCOL_SUPERVISOR_PID" 2>/dev/null || true
    wait "$PROTOCOL_SUPERVISOR_PID" 2>/dev/null || true
    PROTOCOL_SUPERVISOR_PID=
  fi
  if [ "$PROTOCOL_FD_OPEN" -eq 1 ]; then
    exec 9>&-
    PROTOCOL_FD_OPEN=0
  fi
  if [ -n "$PROTOCOL_CONTROL_DIR" ]; then
    rm -f "$PROTOCOL_CONTROL_DIR/status.txt" \
      "$PROTOCOL_CONTROL_DIR/control.fifo" \
      "$PROTOCOL_CONTROL_DIR/ready.txt" \
      "$PROTOCOL_CONTROL_DIR/supervisor.log"
    rmdir "$PROTOCOL_CONTROL_DIR" 2>/dev/null || true
    PROTOCOL_CONTROL_DIR=
  fi
}
trap cleanup_ctest_control EXIT

SCENARIO=
SIGNAL_STAGE=
SIGNALS=
TERM_CHECKS=0
KILL_CHECKS=0
TERM_POLLS=0
KILL_POLLS=0
LAUNCHER_SCENARIO=graceful
LAUNCHER_SIGNAL_STAGE=
LAUNCHER_SIGNALS=
LAUNCHER_TERM_CHECKS=0
LAUNCHER_KILL_CHECKS=0
LAUNCHER_TERM_POLLS=0
LAUNCHER_KILL_POLLS=0
LAUNCHER_STOPPED=0
LAUNCHER_REAPED=0
APP_SIGNAL_BEFORE_CONFIRMED=0
REMOVED_SCRATCH=
PRESERVED_SCRATCH=

fake_signal_owned_app() {
  if [ "$LAUNCHER_STOPPED" -ne 1 ]; then
    APP_SIGNAL_BEFORE_CONFIRMED=1
  fi
  SIGNAL_STAGE=$1
  SIGNALS="${SIGNALS}${SIGNALS:+ }$1"
}

fake_app_is_running() {
  case "$SCENARIO:$SIGNAL_STAGE" in
    graceful:TERM)
      TERM_CHECKS=$((TERM_CHECKS + 1))
      [ "$TERM_CHECKS" -lt 3 ]
      ;;
    kill:TERM|stuck:TERM)
      TERM_CHECKS=$((TERM_CHECKS + 1))
      return 0
      ;;
    kill:KILL)
      KILL_CHECKS=$((KILL_CHECKS + 1))
      [ "$KILL_CHECKS" -lt 2 ]
      ;;
    stuck:KILL)
      KILL_CHECKS=$((KILL_CHECKS + 1))
      return 0
      ;;
    *) echo "unexpected app cleanup state: $SCENARIO/$SIGNAL_STAGE" >&2; return 2 ;;
  esac
}

fake_app_sleep() {
  case "$SIGNAL_STAGE" in
    TERM) TERM_POLLS=$((TERM_POLLS + 1)) ;;
    KILL) KILL_POLLS=$((KILL_POLLS + 1)) ;;
    *) echo "unexpected app sleep state: $SIGNAL_STAGE" >&2; return 2 ;;
  esac
}

fake_terminate_owned_app() {
  native_smoke_terminate_owned_process \
    fake_signal_owned_app fake_app_is_running fake_app_sleep 3 3
}

fake_launcher_signal() {
  LAUNCHER_SIGNAL_STAGE=$1
  LAUNCHER_SIGNALS="${LAUNCHER_SIGNALS}${LAUNCHER_SIGNALS:+ }$1"
}

fake_launcher_is_running() {
  case "$LAUNCHER_SCENARIO:$LAUNCHER_SIGNAL_STAGE" in
    graceful:TERM)
      LAUNCHER_TERM_CHECKS=$((LAUNCHER_TERM_CHECKS + 1))
      [ "$LAUNCHER_TERM_CHECKS" -lt 3 ]
      ;;
    kill:TERM|stuck:TERM)
      LAUNCHER_TERM_CHECKS=$((LAUNCHER_TERM_CHECKS + 1))
      return 0
      ;;
    kill:KILL)
      LAUNCHER_KILL_CHECKS=$((LAUNCHER_KILL_CHECKS + 1))
      [ "$LAUNCHER_KILL_CHECKS" -lt 2 ]
      ;;
    stuck:KILL)
      LAUNCHER_KILL_CHECKS=$((LAUNCHER_KILL_CHECKS + 1))
      return 0
      ;;
    unknown:TERM|unknown:KILL)
      return 2
      ;;
    *) echo "unexpected launcher cleanup state: $LAUNCHER_SCENARIO/$LAUNCHER_SIGNAL_STAGE" >&2; return 2 ;;
  esac
}

fake_launcher_sleep() {
  case "$LAUNCHER_SIGNAL_STAGE" in
    TERM) LAUNCHER_TERM_POLLS=$((LAUNCHER_TERM_POLLS + 1)) ;;
    KILL) LAUNCHER_KILL_POLLS=$((LAUNCHER_KILL_POLLS + 1)) ;;
    *) echo "unexpected launcher sleep state: $LAUNCHER_SIGNAL_STAGE" >&2; return 2 ;;
  esac
}

fake_stop_launcher() {
  if native_smoke_stop_owned_child \
      51 fake_launcher_signal fake_launcher_is_running fake_launcher_sleep \
      3 3 fake_reap_launcher; then
    LAUNCHER_STOPPED=1
    return 0
  else
    return $?
  fi
}

fake_reap_launcher() {
  LAUNCHER_REAPED=1
}

SUPERVISOR_STATUS_REAPED=0
fake_reap_status_supervisor() {
  SUPERVISOR_STATUS_REAPED=1
}

fake_preserve_scratch() {
  PRESERVED_SCRATCH=$1
}

fake_remove_scratch() {
  REMOVED_SCRATCH=$1
}

fake_remove_scratch_failure() {
  REMOVED_SCRATCH="failed:$1"
  return 1
}

reset_launcher() {
  LAUNCHER_SIGNAL_STAGE=
  LAUNCHER_SIGNALS=
  LAUNCHER_TERM_CHECKS=0
  LAUNCHER_KILL_CHECKS=0
  LAUNCHER_TERM_POLLS=0
  LAUNCHER_KILL_POLLS=0
  LAUNCHER_STOPPED=0
  LAUNCHER_REAPED=0
}

reset_app() {
  SIGNAL_STAGE=
  SIGNALS=
  TERM_CHECKS=0
  KILL_CHECKS=0
  TERM_POLLS=0
  KILL_POLLS=0
  APP_SIGNAL_BEFORE_CONFIRMED=0
  REMOVED_SCRATCH=
  PRESERVED_SCRATCH=
}

run_cleanup_case() {
  SCENARIO=$1
  LAUNCHER_SCENARIO=graceful
  reset_app
  reset_launcher

  if [ "$SCENARIO" = stuck ]; then
    if native_smoke_cleanup_failed_run \
        fake_stop_launcher fake_terminate_owned_app fake_preserve_scratch \
        fake_remove_scratch /tmp/owned-smoke-scratch; then
      echo 'cleanup incorrectly accepted an app that survived SIGKILL' >&2
      return 1
    else
      CLEANUP_STATUS=$?
      [ "$CLEANUP_STATUS" -eq 1 ]
    fi
    [ "$SIGNALS" = 'TERM KILL' ]
    [ "$TERM_POLLS" -eq 3 ]
    [ "$KILL_POLLS" -eq 3 ]
    [ "$PRESERVED_SCRATCH" = /tmp/owned-smoke-scratch ]
    [ -z "$REMOVED_SCRATCH" ]
  else
    native_smoke_cleanup_failed_run \
      fake_stop_launcher fake_terminate_owned_app fake_preserve_scratch \
      fake_remove_scratch /tmp/owned-smoke-scratch
    [ "$LAUNCHER_STOPPED" -eq 1 ]
    [ "$APP_SIGNAL_BEFORE_CONFIRMED" -eq 0 ]
    [ "$REMOVED_SCRATCH" = /tmp/owned-smoke-scratch ]
    [ -z "$PRESERVED_SCRATCH" ]
    if [ "$SCENARIO" = graceful ]; then
      [ "$SIGNALS" = TERM ]
      [ "$TERM_POLLS" -eq 2 ]
      [ "$KILL_POLLS" -eq 0 ]
    else
      [ "$SIGNALS" = 'TERM KILL' ]
      [ "$TERM_POLLS" -eq 3 ]
      [ "$KILL_POLLS" -eq 1 ]
    fi
  fi
}

run_launcher_stop_case() {
  LAUNCHER_SCENARIO=$1
  EXPECTED_STATUS=$2
  reset_launcher

  if fake_stop_launcher; then
    ACTUAL_STATUS=0
  else
    ACTUAL_STATUS=$?
  fi
  [ "$ACTUAL_STATUS" -eq "$EXPECTED_STATUS" ]

  case "$LAUNCHER_SCENARIO" in
    graceful)
      [ "$LAUNCHER_SIGNALS" = TERM ]
      [ "$LAUNCHER_TERM_POLLS" -eq 2 ]
      [ "$LAUNCHER_KILL_POLLS" -eq 0 ]
      [ "$LAUNCHER_STOPPED" -eq 1 ]
      [ "$LAUNCHER_REAPED" -eq 1 ]
      ;;
    kill)
      [ "$LAUNCHER_SIGNALS" = 'TERM KILL' ]
      [ "$LAUNCHER_TERM_POLLS" -eq 3 ]
      [ "$LAUNCHER_KILL_POLLS" -eq 1 ]
      [ "$LAUNCHER_STOPPED" -eq 1 ]
      [ "$LAUNCHER_REAPED" -eq 1 ]
      ;;
    stuck)
      [ "$LAUNCHER_SIGNALS" = 'TERM KILL' ]
      [ "$LAUNCHER_TERM_POLLS" -eq 3 ]
      [ "$LAUNCHER_KILL_POLLS" -eq 3 ]
      [ "$LAUNCHER_STOPPED" -eq 0 ]
      [ "$LAUNCHER_REAPED" -eq 0 ]
      ;;
    unknown)
      [ "$LAUNCHER_SIGNALS" = TERM ]
      [ "$LAUNCHER_TERM_POLLS" -eq 0 ]
      [ "$LAUNCHER_STOPPED" -eq 0 ]
      [ "$LAUNCHER_REAPED" -eq 0 ]
      ;;
  esac
}

DISCOVERY_SCENARIO=
DISCOVERY_RESULT_FILE=/tmp/native-smoke-test-result
fake_pgrep() {
  case "$DISCOVERY_SCENARIO" in
    pgrep-error) return 2 ;;
    no-match) return 1 ;;
    multi-disappearance) printf '41\n42\n' ;;
    *) printf '41\n' ;;
  esac
}

fake_ps() {
  case "$DISCOVERY_SCENARIO" in
    ps-error) return 2 ;;
    ps-status-one) return 1 ;;
    disappeared) return 0 ;;
    multi-disappearance)
      case "$2" in
        41) return 0 ;;
        42) printf 'installed_macos_host --test-result-file %s\n' "$DISCOVERY_RESULT_FILE" ;;
        *) return 2 ;;
      esac
      ;;
    not-owned) printf 'installed_macos_host --content fixture.nes\n' ;;
    *) printf 'installed_macos_host --test-result-file %s\n' "$DISCOVERY_RESULT_FILE" ;;
  esac
}

fake_discovery_app_state() {
  if DISCOVERED_PIDS=$(native_smoke_find_owned_pids \
      fake_pgrep fake_ps installed_macos_host "$DISCOVERY_RESULT_FILE"); then
    [ -n "$DISCOVERED_PIDS" ] || return 2
    return 0
  else
    DISCOVERY_STATUS=$?
    case "$DISCOVERY_STATUS" in
      1) return 1 ;;
      *) return 2 ;;
    esac
  fi
}

run_inspection_error_case() {
  DISCOVERY_SCENARIO=$1

  if native_smoke_find_owned_pids \
      fake_pgrep fake_ps installed_macos_host "$DISCOVERY_RESULT_FILE"; then
    echo "$DISCOVERY_SCENARIO was incorrectly treated as successful inspection" >&2
    return 1
  else
    FIND_STATUS=$?
    [ "$FIND_STATUS" -eq 2 ]
  fi

  if fake_discovery_app_state; then
    echo "$DISCOVERY_SCENARIO was incorrectly treated as running" >&2
    return 1
  else
    [ "$?" -eq 2 ]
  fi

  if native_smoke_wait_for_owned_app_exit fake_discovery_app_state fake_app_sleep 3; then
    echo "$DISCOVERY_SCENARIO incorrectly confirmed app exit" >&2
    return 1
  else
    [ "$?" -eq 2 ]
  fi

  reset_app
  reset_launcher
  LAUNCHER_SCENARIO=graceful
  if native_smoke_cleanup_failed_run \
      fake_stop_launcher fake_unknown_termination fake_preserve_scratch \
      fake_remove_scratch /tmp/inspection-error-scratch; then
    echo "$DISCOVERY_SCENARIO incorrectly allowed scratch removal" >&2
    return 1
  else
    [ "$?" -eq 2 ]
  fi
  [ "$PRESERVED_SCRATCH" = /tmp/inspection-error-scratch ]
  [ -z "$REMOVED_SCRATCH" ]
}

fake_unknown_supervisor_state() {
  return 2
}

fake_unknown_supervisor_signal() {
  return 2
}

fake_unknown_termination() {
  native_smoke_terminate_owned_process \
    fake_unknown_supervisor_signal fake_unknown_supervisor_state \
    fake_app_sleep 3 3
}

fake_supervisor_status_is_running() {
  native_smoke_supervisor_is_running "$SUPERVISOR_STATUS_CONTROL_FILE"
}

fake_supervisor_status_signal() {
  fake_supervisor_status_is_running
  SUPERVISOR_STATUS_SIGNAL=$?
  case "$SUPERVISOR_STATUS_SIGNAL" in
    1) return 0 ;;
    2) return 2 ;;
    *) return 0 ;;
  esac
}

fake_terminate_supervisor_status() {
  native_smoke_terminate_owned_process \
    fake_supervisor_status_signal fake_supervisor_status_is_running \
    fake_app_sleep 1 1
}

SUPERVISOR_STATUS_CONTROL_FILE=${TMPDIR:-/tmp}/native-smoke-status-control-$$
printf 'running 0\n' > "$SUPERVISOR_STATUS_CONTROL_FILE"
native_smoke_supervisor_is_running "$SUPERVISOR_STATUS_CONTROL_FILE"
printf 'exited 0 0\n' > "$SUPERVISOR_STATUS_CONTROL_FILE"
if native_smoke_supervisor_is_running "$SUPERVISOR_STATUS_CONTROL_FILE"; then
  echo 'a confirmed supervisor exit was incorrectly reported as running' >&2
  exit 1
else
  [ "$?" -eq 1 ]
fi
printf 'unknown 0 1\n' > "$SUPERVISOR_STATUS_CONTROL_FILE"
if native_smoke_supervisor_is_running "$SUPERVISOR_STATUS_CONTROL_FILE"; then
  echo 'unknown supervisor status was incorrectly treated as running' >&2
  exit 1
else
  [ "$?" -eq 2 ]
fi
reset_app
reset_launcher
LAUNCHER_SCENARIO=graceful
if native_smoke_cleanup_failed_run \
    fake_stop_launcher fake_terminate_supervisor_status fake_preserve_scratch \
    fake_remove_scratch /tmp/unknown-supervisor-scratch; then
  echo 'unknown supervisor status incorrectly allowed scratch removal' >&2
  exit 1
else
  [ "$?" -eq 2 ]
fi
[ "$PRESERVED_SCRATCH" = /tmp/unknown-supervisor-scratch ]
[ -z "$REMOVED_SCRATCH" ]

printf 'unknown 0 invalid\n' > "$SUPERVISOR_STATUS_CONTROL_FILE"
if native_smoke_read_supervisor_state "$SUPERVISOR_STATUS_CONTROL_FILE"; then
  echo 'malformed supervisor status was incorrectly accepted' >&2
  exit 1
else
  [ "$?" -eq 2 ]
fi

printf 'exited 0000 0\n' > "$SUPERVISOR_STATUS_CONTROL_FILE"
native_smoke_read_supervisor_state "$SUPERVISOR_STATUS_CONTROL_FILE"
[ "$smoke_supervisor_exit_status" = 0 ]

for MALFORMED_EXIT_STATUS in invalid -1 256 18446744073709551616; do
  printf 'exited %s 0\n' "$MALFORMED_EXIT_STATUS" > "$SUPERVISOR_STATUS_CONTROL_FILE"
  if native_smoke_supervisor_is_running "$SUPERVISOR_STATUS_CONTROL_FILE"; then
    echo "malformed exited status '$MALFORMED_EXIT_STATUS' was accepted" >&2
    exit 1
  else
    [ "$?" -eq 2 ]
  fi

  SUPERVISOR_STATUS_REAPED=0
  if native_smoke_stop_owned_child \
      71 fake_supervisor_status_signal fake_supervisor_status_is_running \
      fake_app_sleep 1 1 fake_reap_status_supervisor; then
    echo "malformed exited status '$MALFORMED_EXIT_STATUS' entered the reap path" >&2
    exit 1
  else
    [ "$?" -eq 2 ]
  fi
  [ "$SUPERVISOR_STATUS_REAPED" -eq 0 ]

  reset_app
  reset_launcher
  LAUNCHER_SCENARIO=graceful
  if native_smoke_cleanup_failed_run \
      fake_stop_launcher fake_terminate_supervisor_status fake_preserve_scratch \
      fake_remove_scratch /tmp/malformed-supervisor-scratch; then
    echo "malformed exited status '$MALFORMED_EXIT_STATUS' incorrectly allowed scratch removal" >&2
    exit 1
  else
    [ "$?" -eq 2 ]
  fi
  [ "$PRESERVED_SCRATCH" = /tmp/malformed-supervisor-scratch ]
  [ -z "$REMOVED_SCRATCH" ]
done

# A child may write valid smoke results and then exit unsuccessfully. Its
# supervisor records and returns that exact status; the runner's success gate
# must reject it before the CTest success marker can be printed.
APP_EXIT_CONTROL_DIR=$(/usr/bin/mktemp -d "${TMPDIR:-/tmp}/native-smoke-app-exit.XXXXXX")
APP_EXIT_RESULT_FILE=$APP_EXIT_CONTROL_DIR/result.txt
APP_EXIT_STATUS_FILE=$APP_EXIT_CONTROL_DIR/status.txt
APP_EXIT_CONTROL_FIFO=$APP_EXIT_CONTROL_DIR/control.fifo
/usr/bin/mkfifo "$APP_EXIT_CONTROL_FIFO"
exec 9<> "$APP_EXIT_CONTROL_FIFO"
"$SUPERVISOR" "$APP_EXIT_STATUS_FILE" -- /bin/sh -c \
  'printf "%s\\n" "installed_macos_host: profile=muhtari-ntsc-v1 native-window=pass presentation=pass close=pass result=pass" > "$1"; exit 23' \
  app "$APP_EXIT_RESULT_FILE" <&9 &
APP_EXIT_SUPERVISOR_PID=$!
if wait "$APP_EXIT_SUPERVISOR_PID"; then
  APP_EXIT_SUPERVISOR_STATUS=0
else
  APP_EXIT_SUPERVISOR_STATUS=$?
fi
APP_EXIT_SUPERVISOR_PID=
exec 9>&-
[ "$APP_EXIT_SUPERVISOR_STATUS" -eq 23 ]
[ "$(cat "$APP_EXIT_STATUS_FILE")" = 'exited 23 0' ]
grep -Fqx \
  'installed_macos_host: profile=muhtari-ntsc-v1 native-window=pass presentation=pass close=pass result=pass' \
  "$APP_EXIT_RESULT_FILE"
native_smoke_read_supervisor_state "$APP_EXIT_STATUS_FILE"
APP_EXIT_STATUS=$smoke_supervisor_exit_status
if native_smoke_require_successful_app_exit "$APP_EXIT_STATUS"; then
  echo 'success markers with a nonzero app exit were incorrectly accepted' >&2
  exit 1
else
  [ "$?" -eq 1 ]
fi
APP_SUCCESS_MARKER_OUTPUT=$APP_EXIT_CONTROL_DIR/success-marker.txt
if native_smoke_require_successful_app_exit "$APP_EXIT_STATUS"; then
  echo 'native_window_smoke: cleanup=confirmed scratch=removed result=pass' \
    > "$APP_SUCCESS_MARKER_OUTPUT"
fi
[ ! -s "$APP_SUCCESS_MARKER_OUTPUT" ]

# Exercise the real private control protocol without AppKit. Invalid signed,
# zero, overflowing, oversized, and malformed requests must leave the sequence
# available for a valid TERM; a duplicate stale KILL must not block later TERM
# and KILL requests.
PROTOCOL_CONTROL_DIR=$(/usr/bin/mktemp -d "${TMPDIR:-/tmp}/native-smoke-protocol.XXXXXX")
PROTOCOL_STATUS_FILE=$PROTOCOL_CONTROL_DIR/status.txt
PROTOCOL_CONTROL_FIFO=$PROTOCOL_CONTROL_DIR/control.fifo
PROTOCOL_READY_FILE=$PROTOCOL_CONTROL_DIR/ready.txt
PROTOCOL_LOG_FILE=$PROTOCOL_CONTROL_DIR/supervisor.log
/usr/bin/mkfifo "$PROTOCOL_CONTROL_FIFO"
exec 9<> "$PROTOCOL_CONTROL_FIFO"
PROTOCOL_FD_OPEN=1
"$SUPERVISOR" "$PROTOCOL_STATUS_FILE" -- /bin/sh -c \
  'trap "" TERM; printf ready > "$1"; i=0; while [ "$i" -lt 40 ]; do /bin/sleep 0.05; i=$((i + 1)); done; exit 0' \
  app "$PROTOCOL_READY_FILE" <&9 2>"$PROTOCOL_LOG_FILE" &
PROTOCOL_SUPERVISOR_PID=$!

wait_for_protocol_status() {
  PROTOCOL_EXPECTED_STATUS=$1
  PROTOCOL_ATTEMPT=0
  while [ "$PROTOCOL_ATTEMPT" -lt 100 ]; do
    if PROTOCOL_ACTUAL_STATUS=$(cat "$PROTOCOL_STATUS_FILE" 2>/dev/null); then
      if [ "$PROTOCOL_ACTUAL_STATUS" = "$PROTOCOL_EXPECTED_STATUS" ]; then
        return 0
      fi
    fi
    /bin/sleep 0.02
    PROTOCOL_ATTEMPT=$((PROTOCOL_ATTEMPT + 1))
  done
  echo "protocol control expected '$PROTOCOL_EXPECTED_STATUS', got '${PROTOCOL_ACTUAL_STATUS:-missing}'" >&2
  cat "$PROTOCOL_LOG_FILE" >&2 || true
  return 1
}

wait_for_protocol_status 'running 0'
PROTOCOL_ATTEMPT=0
while [ ! -f "$PROTOCOL_READY_FILE" ] && [ "$PROTOCOL_ATTEMPT" -lt 100 ]; do
  /bin/sleep 0.02
  PROTOCOL_ATTEMPT=$((PROTOCOL_ATTEMPT + 1))
done
[ -f "$PROTOCOL_READY_FILE" ]
{
  printf '%s\n' \
    'TERM -1' \
    'TERM +1' \
    'TERM 0' \
    'TERM 18446744073709551616' \
    'KILL 2 trailing' \
    'KILL  2'
  printf 'KILL 2\000ignored\n'
  PROTOCOL_LONG_LINE_COUNT=0
  while [ "$PROTOCOL_LONG_LINE_COUNT" -lt 512 ]; do
    printf x
    PROTOCOL_LONG_LINE_COUNT=$((PROTOCOL_LONG_LINE_COUNT + 1))
  done
  printf 'KILL 2\n'
  printf 'TERM 1\n'
} >&9
wait_for_protocol_status 'running 1'

printf 'KILL 1\n' >&9
printf 'TERM 2\n' >&9
wait_for_protocol_status 'running 2'
printf 'KILL 3\n' >&9
wait_for_protocol_status 'exited 137 3'
if wait "$PROTOCOL_SUPERVISOR_PID"; then
  PROTOCOL_SUPERVISOR_STATUS=0
else
  PROTOCOL_SUPERVISOR_STATUS=$?
fi
PROTOCOL_SUPERVISOR_PID=
exec 9>&-
PROTOCOL_FD_OPEN=0
[ "$PROTOCOL_SUPERVISOR_STATUS" -eq 137 ]

run_cleanup_case graceful
run_cleanup_case kill
run_cleanup_case stuck

run_launcher_stop_case graceful 0
run_launcher_stop_case kill 0
run_launcher_stop_case stuck 1
run_launcher_stop_case unknown 2

LAUNCHER_SCENARIO=kill
reset_launcher
PRESERVED_SCRATCH=
REMOVED_SCRATCH=
native_smoke_cleanup_successful_run \
  fake_stop_launcher fake_preserve_scratch fake_remove_scratch /tmp/success-scratch
[ "$LAUNCHER_SIGNALS" = 'TERM KILL' ]
[ "$LAUNCHER_TERM_POLLS" -eq 3 ]
[ "$LAUNCHER_KILL_POLLS" -eq 1 ]
[ "$REMOVED_SCRATCH" = /tmp/success-scratch ]
[ -z "$PRESERVED_SCRATCH" ]

LAUNCHER_SCENARIO=graceful
reset_launcher
PRESERVED_SCRATCH=
REMOVED_SCRATCH=
if native_smoke_cleanup_successful_run \
    fake_stop_launcher fake_preserve_scratch fake_remove_scratch_failure \
    /tmp/remove-failure-scratch; then
  echo 'successful cleanup accepted a scratch-removal failure' >&2
  exit 1
else
  [ "$?" -eq 1 ]
fi
[ "$REMOVED_SCRATCH" = failed:/tmp/remove-failure-scratch ]
[ "$PRESERVED_SCRATCH" = /tmp/remove-failure-scratch ]

LAUNCHER_SCENARIO=stuck
reset_launcher
reset_app
SCENARIO=graceful
if native_smoke_cleanup_failed_run \
    fake_stop_launcher fake_terminate_owned_app fake_preserve_scratch \
    fake_remove_scratch /tmp/launcher-timeout-scratch; then
  echo 'cleanup incorrectly removed scratch while the launcher remained alive' >&2
  exit 1
else
  [ "$?" -eq 1 ]
fi
[ "$APP_SIGNAL_BEFORE_CONFIRMED" -eq 1 ]
[ "$PRESERVED_SCRATCH" = /tmp/launcher-timeout-scratch ]
[ -z "$REMOVED_SCRATCH" ]

DISCOVERY_SCENARIO=no-match
if native_smoke_find_owned_pids \
    fake_pgrep fake_ps installed_macos_host "$DISCOVERY_RESULT_FILE"; then
  echo 'pgrep no-match was incorrectly reported as an owned process' >&2
  exit 1
else
  [ "$?" -eq 1 ]
fi
native_smoke_wait_for_owned_app_exit fake_discovery_app_state fake_app_sleep 3

DISCOVERY_SCENARIO=disappeared
if fake_discovery_app_state; then
  echo 'a candidate that disappeared before ps was incorrectly reported as running' >&2
  exit 1
else
  [ "$?" -eq 1 ]
fi
native_smoke_wait_for_owned_app_exit fake_discovery_app_state fake_app_sleep 3

DISCOVERY_SCENARIO=multi-disappearance
DISCOVERED_PIDS=$(native_smoke_find_owned_pids \
  fake_pgrep fake_ps installed_macos_host "$DISCOVERY_RESULT_FILE")
[ "$DISCOVERED_PIDS" = 42 ]

DISCOVERY_SCENARIO=not-owned
if native_smoke_find_owned_pids \
    fake_pgrep fake_ps installed_macos_host "$DISCOVERY_RESULT_FILE"; then
  echo 'a process without this run result path was incorrectly treated as owned' >&2
  exit 1
else
  [ "$?" -eq 1 ]
fi

run_inspection_error_case pgrep-error
run_inspection_error_case ps-error
run_inspection_error_case ps-status-one

LAUNCHER_SCENARIO=unknown
reset_launcher
PRESERVED_SCRATCH=
REMOVED_SCRATCH=
if native_smoke_cleanup_successful_run \
    fake_stop_launcher fake_preserve_scratch fake_remove_scratch /tmp/unknown-launcher-scratch; then
  echo 'unknown launcher state incorrectly allowed success cleanup' >&2
  exit 1
else
  [ "$?" -eq 2 ]
fi
[ "$PRESERVED_SCRATCH" = /tmp/unknown-launcher-scratch ]
[ -z "$REMOVED_SCRATCH" ]
[ "$LAUNCHER_REAPED" -eq 0 ]

# Exercise wait handling with a real shell child that exits before cleanup
# begins. The process-state callback confirms exit; no numeric PID is signaled.
REAL_LAUNCHER_TOKEN="native-smoke-child-$$"
REAL_LAUNCHER_PID=
REAL_LAUNCHER_SIGNALS=
REAL_LAUNCHER_REAPED=0
real_child_is_running() {
  return 1
}
real_child_signal() {
  if real_child_is_running; then
    REAL_LAUNCHER_SIGNALS="${REAL_LAUNCHER_SIGNALS}${REAL_LAUNCHER_SIGNALS:+ }$1"
    return 2
  else
    REAL_CHILD_STATUS=$?
    [ "$REAL_CHILD_STATUS" -eq 1 ] && return 0
    return 2
  fi
}
real_reap_launcher() {
  REAL_LAUNCHER_REAPED=1
  wait "$1"
}
/bin/sh -c 'exit 0' "$REAL_LAUNCHER_TOKEN" &
REAL_LAUNCHER_PID=$!
/bin/sleep 0.05
native_smoke_stop_owned_child \
  "$REAL_LAUNCHER_PID" real_child_signal real_child_is_running \
  cleanup_sleep 2 2 real_reap_launcher
[ -z "$REAL_LAUNCHER_SIGNALS" ]
[ "$REAL_LAUNCHER_REAPED" -eq 1 ]

verify_ctest_zero_exit_contract() {
  if awk '
    /set_tests_properties\(native_window_smoke PROPERTIES/ { in_block = 1 }
    in_block && /PASS_REGULAR_EXPRESSION/ { found = 1 }
    in_block && /^[[:space:]]*\)/ { in_block = 0 }
    END { exit found ? 0 : 1 }
  ' "$SCRIPT_DIR/CMakeLists.txt"; then
    echo 'native_window_smoke still uses PASS_REGULAR_EXPRESSION' >&2
    return 1
  fi

  if ! command -v ctest >/dev/null 2>&1; then
    echo 'ctest is required for the cleanup failure oracle control' >&2
    return 1
  fi

  CTEST_CONTROL_DIR=$(/usr/bin/mktemp -d "${TMPDIR:-/tmp}/native-smoke-ctest.XXXXXX")
  CTEST_CONTROL_COMMAND=$CTEST_CONTROL_DIR/fail-after-marker.sh
  CTEST_CONTROL_LOG=$CTEST_CONTROL_DIR/ctest-output.txt
  printf '%s\n' \
    '#!/bin/sh' \
    'printf "%s\n" "native_window_smoke: cleanup=confirmed scratch=removed result=pass"' \
    'exit 2' > "$CTEST_CONTROL_COMMAND"
  chmod +x "$CTEST_CONTROL_COMMAND"
  printf 'add_test(cleanup_failure_oracle "%s")\n' \
    "$CTEST_CONTROL_COMMAND" > "$CTEST_CONTROL_DIR/CTestTestfile.cmake"

  if (cd "$CTEST_CONTROL_DIR" && ctest --output-on-failure) > "$CTEST_CONTROL_LOG" 2>&1; then
    echo 'CTest accepted a command that printed the success marker and exited 2' >&2
    cat "$CTEST_CONTROL_LOG" >&2
    return 1
  fi
  if ! grep -Fq 'native_window_smoke: cleanup=confirmed scratch=removed result=pass' \
      "$CTEST_CONTROL_LOG"; then
    echo 'CTest control did not print the expected pre-failure marker' >&2
    cat "$CTEST_CONTROL_LOG" >&2
    return 1
  fi
  if ! grep -Fq '***Failed' "$CTEST_CONTROL_LOG"; then
    echo 'CTest control did not report the marker-then-failure command as failed' >&2
    cat "$CTEST_CONTROL_LOG" >&2
    return 1
  fi

  cleanup_ctest_control
}

verify_ctest_zero_exit_contract

echo 'native_smoke_cleanup: supervisor=waitid-wnowait race-control=pass protocol=signed-overflow-stale-rejected term-kill-valid unknown=preserved discovered-disappearance=confirmed stop=bounded-term-kill-poll-controls child=already-exited-waited scratch-preserved result=pass'

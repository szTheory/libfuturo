#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH= cd "$(dirname "$0")" && pwd -P)
. "$SCRIPT_DIR/native-smoke-cleanup.sh"
CTEST_CONTROL_DIR=

cleanup_ctest_control() {
  if [ -z "$CTEST_CONTROL_DIR" ]; then
    return 0
  fi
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
    *) printf '41\n' ;;
  esac
}

fake_ps() {
  case "$DISCOVERY_SCENARIO" in
    ps-error) return 2 ;;
    not-owned) printf 'installed_macos_host --content fixture.nes\n' ;;
    *) printf 'installed_macos_host --test-result-file %s\n' "$DISCOVERY_RESULT_FILE" ;;
  esac
}

fake_kill() {
  [ "$DISCOVERY_SCENARIO" != kill-error ]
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

fake_signal_discovered_app() {
  native_smoke_signal_owned_processes \
    fake_pgrep fake_ps installed_macos_host "$DISCOVERY_RESULT_FILE" fake_kill "$1"
}

fake_terminate_discovered_app() {
  native_smoke_terminate_owned_process \
    fake_signal_discovered_app fake_discovery_app_state fake_app_sleep 3 3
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

  if fake_signal_discovered_app TERM; then
    echo "$DISCOVERY_SCENARIO was incorrectly accepted during signaling" >&2
    return 1
  else
    [ "$?" -eq 2 ]
  fi

  reset_app
  reset_launcher
  LAUNCHER_SCENARIO=graceful
  if native_smoke_cleanup_failed_run \
      fake_stop_launcher fake_terminate_discovered_app fake_preserve_scratch \
      fake_remove_scratch /tmp/inspection-error-scratch; then
    echo "$DISCOVERY_SCENARIO incorrectly allowed scratch removal" >&2
    return 1
  else
    [ "$?" -eq 2 ]
  fi
  [ "$PRESERVED_SCRATCH" = /tmp/inspection-error-scratch ]
  [ -z "$REMOVED_SCRATCH" ]
}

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

LAUNCHER_IDENTITY_SCENARIO=
LAUNCHER_IDENTITY_TOKEN=/tmp/native-smoke-run-identity-token
LAUNCHER_IDENTITY_SIGNALS=
LAUNCHER_KILL_ZERO_STATUS=0
fake_launcher_identity_ps() {
  case "$LAUNCHER_IDENTITY_SCENARIO" in
    reused) printf 'S /usr/bin/unrelated --other-run\n' ;;
    disappeared) return 0 ;;
    unknown) return 2 ;;
    running) printf 'S /usr/bin/open --test-result-file %s\n' "$LAUNCHER_IDENTITY_TOKEN" ;;
    *) echo "unexpected launcher identity scenario: $LAUNCHER_IDENTITY_SCENARIO" >&2; return 2 ;;
  esac
}
fake_launcher_identity_kill() {
  case "$1" in
    -0) return "$LAUNCHER_KILL_ZERO_STATUS" ;;
    *) LAUNCHER_IDENTITY_SIGNALS="${LAUNCHER_IDENTITY_SIGNALS}${LAUNCHER_IDENTITY_SIGNALS:+ }$1 $2" ;;
  esac
}

LAUNCHER_IDENTITY_SCENARIO=reused
native_smoke_signal_launcher 91 "$LAUNCHER_IDENTITY_TOKEN" \
  fake_launcher_identity_ps fake_launcher_identity_kill TERM
[ -z "$LAUNCHER_IDENTITY_SIGNALS" ]

LAUNCHER_IDENTITY_SCENARIO=disappeared
if native_smoke_launcher_is_running 91 "$LAUNCHER_IDENTITY_TOKEN" \
    fake_launcher_identity_ps fake_launcher_identity_kill; then
  echo 'a confirmed missing launcher was incorrectly reported as running' >&2
  exit 1
else
  [ "$?" -eq 1 ]
fi
native_smoke_signal_launcher 91 "$LAUNCHER_IDENTITY_TOKEN" \
  fake_launcher_identity_ps fake_launcher_identity_kill TERM
[ -z "$LAUNCHER_IDENTITY_SIGNALS" ]

LAUNCHER_IDENTITY_SCENARIO=unknown
if native_smoke_signal_launcher 91 "$LAUNCHER_IDENTITY_TOKEN" \
    fake_launcher_identity_ps fake_launcher_identity_kill TERM; then
  echo 'launcher inspection failure was incorrectly accepted' >&2
  exit 1
else
  [ "$?" -eq 2 ]
fi
[ -z "$LAUNCHER_IDENTITY_SIGNALS" ]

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

# Exercise the same launcher-stop helper used by the wrapper with a real shell
# child that exits before cleanup begins. No signal may reach the stale PID, and
# the shell child must still be passed to wait for its saved status.
REAL_LAUNCHER_TOKEN="native-smoke-open-child-$$"
REAL_LAUNCHER_PID=
REAL_LAUNCHER_SIGNALS=
REAL_LAUNCHER_REAPED=0
real_launcher_is_running() {
  native_smoke_launcher_is_running \
    "$REAL_LAUNCHER_PID" "$REAL_LAUNCHER_TOKEN" /bin/ps real_launcher_kill
}
real_launcher_signal() {
  native_smoke_signal_launcher \
    "$REAL_LAUNCHER_PID" "$REAL_LAUNCHER_TOKEN" /bin/ps real_launcher_kill "$1"
}
real_launcher_kill() {
  case "$1" in
    -0) /bin/kill -0 "$2" 2>/dev/null ;;
    *)
      REAL_LAUNCHER_SIGNALS="${REAL_LAUNCHER_SIGNALS}${REAL_LAUNCHER_SIGNALS:+ }$1 $2"
      /bin/kill "$1" "$2" 2>/dev/null
      ;;
  esac
}
real_reap_launcher() {
  REAL_LAUNCHER_REAPED=1
  wait "$1"
}
/bin/sh -c 'exit 0' "$REAL_LAUNCHER_TOKEN" &
REAL_LAUNCHER_PID=$!
/bin/sleep 0.05
native_smoke_stop_owned_child \
  "$REAL_LAUNCHER_PID" real_launcher_signal real_launcher_is_running \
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

echo 'native_smoke_cleanup: inspection-errors=unknown launcher=bounded-term-kill-poll-controls child=already-exited-waited scratch-preserved result=pass'

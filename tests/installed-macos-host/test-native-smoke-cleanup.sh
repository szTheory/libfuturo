#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH= cd "$(dirname "$0")" && pwd -P)
. "$SCRIPT_DIR/native-smoke-cleanup.sh"

SCENARIO=
SIGNAL_STAGE=
SIGNALS=
TERM_POLLS=0
KILL_POLLS=0
LAUNCHER_STOPPED=0
REMOVED_SCRATCH=
PRESERVED_SCRATCH=

fake_signal_owned_app() {
  if [ "$LAUNCHER_STOPPED" -ne 1 ]; then
    echo 'owned app was signaled before the open launcher stopped' >&2
    return 1
  fi
  SIGNAL_STAGE=$1
  SIGNALS="${SIGNALS}${SIGNALS:+ }$1"
}

fake_app_is_running() {
  case "$SCENARIO:$SIGNAL_STAGE" in
    graceful:TERM) [ "$TERM_POLLS" -lt 2 ] ;;
    kill:TERM|stuck:TERM) return 0 ;;
    kill:KILL) [ "$KILL_POLLS" -lt 1 ] ;;
    stuck:KILL) return 0 ;;
    *) echo "unexpected cleanup state: $SCENARIO/$SIGNAL_STAGE" >&2; return 2 ;;
  esac
}

fake_sleep() {
  case "$SIGNAL_STAGE" in
    TERM) TERM_POLLS=$((TERM_POLLS + 1)) ;;
    KILL) KILL_POLLS=$((KILL_POLLS + 1)) ;;
    *) echo "unexpected sleep state: $SIGNAL_STAGE" >&2; return 2 ;;
  esac
}

fake_stop_launcher() {
  LAUNCHER_STOPPED=$((LAUNCHER_STOPPED + 1))
}

fake_terminate_owned_app() {
  native_smoke_terminate_owned_process \
    fake_signal_owned_app fake_app_is_running fake_sleep 3 3
}

fake_preserve_scratch() {
  PRESERVED_SCRATCH=$1
}

fake_remove_scratch() {
  REMOVED_SCRATCH=$1
}

run_cleanup_case() {
  SCENARIO=$1
  SIGNAL_STAGE=
  SIGNALS=
  TERM_POLLS=0
  KILL_POLLS=0
  LAUNCHER_STOPPED=0
  REMOVED_SCRATCH=
  PRESERVED_SCRATCH=

  if [ "$SCENARIO" = stuck ]; then
    if native_smoke_cleanup_failed_run \
        fake_stop_launcher fake_terminate_owned_app fake_preserve_scratch \
        fake_remove_scratch /tmp/owned-smoke-scratch; then
      echo 'cleanup incorrectly accepted an app that survived SIGKILL' >&2
      return 1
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

run_cleanup_case graceful
run_cleanup_case kill
run_cleanup_case stuck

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
  return 0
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
    fake_signal_discovered_app fake_discovery_app_state fake_sleep 3 3
}

run_inspection_error_case() {
  DISCOVERY_SCENARIO=$1

  if native_smoke_find_owned_pids \
      fake_pgrep fake_ps installed_macos_host "$DISCOVERY_RESULT_FILE"; then
    echo "$DISCOVERY_SCENARIO was incorrectly treated as successful inspection" >&2
    return 1
  else
    [ "$?" -eq 2 ]
  fi

  if fake_discovery_app_state; then
    echo "$DISCOVERY_SCENARIO was incorrectly treated as running" >&2
    return 1
  else
    [ "$?" -eq 2 ]
  fi

  if native_smoke_wait_for_owned_app_exit fake_discovery_app_state fake_sleep 3; then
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

  SIGNAL_STAGE=
  LAUNCHER_STOPPED=0
  REMOVED_SCRATCH=
  PRESERVED_SCRATCH=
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

DISCOVERY_SCENARIO=no-match
if native_smoke_find_owned_pids \
    fake_pgrep fake_ps installed_macos_host "$DISCOVERY_RESULT_FILE"; then
  echo 'pgrep no-match was incorrectly reported as an owned process' >&2
  exit 1
else
  [ "$?" -eq 1 ]
fi
native_smoke_wait_for_owned_app_exit fake_discovery_app_state fake_sleep 3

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
echo 'native_smoke_cleanup: inspection-errors=unknown exited-confirmed cleanup-preserves result=pass'

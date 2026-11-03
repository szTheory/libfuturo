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
  native_smoke_terminate_owned_app \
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
echo 'native_smoke_cleanup: term=waited escalation=kill-confirmed stuck=preserved result=pass'

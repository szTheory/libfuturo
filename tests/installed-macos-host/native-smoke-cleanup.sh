# Shared bounded cleanup helpers for the relocated native smoke and its shell test.

native_smoke_wait_for_owned_app_exit() {
  smoke_running_command=$1
  smoke_sleep_command=$2
  smoke_wait_attempts=$3
  smoke_wait_attempt=0

  while [ "$smoke_wait_attempt" -lt "$smoke_wait_attempts" ]; do
    if ! "$smoke_running_command"; then
      return 0
    fi
    "$smoke_sleep_command" 0.1 || return 1
    smoke_wait_attempt=$((smoke_wait_attempt + 1))
  done

  ! "$smoke_running_command"
}

native_smoke_terminate_owned_app() {
  smoke_signal_command=$1
  smoke_running_command=$2
  smoke_sleep_command=$3
  smoke_term_attempts=$4
  smoke_kill_attempts=$5

  "$smoke_signal_command" TERM || return 1
  if native_smoke_wait_for_owned_app_exit \
      "$smoke_running_command" "$smoke_sleep_command" "$smoke_term_attempts"; then
    return 0
  fi

  "$smoke_signal_command" KILL || return 1
  native_smoke_wait_for_owned_app_exit \
    "$smoke_running_command" "$smoke_sleep_command" "$smoke_kill_attempts"
}

native_smoke_cleanup_failed_run() {
  smoke_stop_launcher_command=$1
  smoke_terminate_owned_command=$2
  smoke_preserve_scratch_command=$3
  smoke_remove_scratch_command=$4
  smoke_scratch_path=$5

  "$smoke_stop_launcher_command" || return 1
  if "$smoke_terminate_owned_command"; then
    "$smoke_remove_scratch_command" "$smoke_scratch_path"
    return $?
  fi

  "$smoke_preserve_scratch_command" "$smoke_scratch_path" || true
  return 1
}

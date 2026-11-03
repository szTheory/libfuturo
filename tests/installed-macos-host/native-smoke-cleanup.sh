# Shared bounded cleanup helpers for the relocated native smoke and its shell test.

# Return 0 with owned PIDs on stdout, 1 only when inspection confirms there are
# no matching owned processes, and 2 when process inspection is inconclusive.
native_smoke_find_owned_pids() {
  smoke_pgrep_command=$1
  smoke_ps_command=$2
  smoke_process_name=$3
  smoke_result_file=$4

  if smoke_candidate_pids=$("$smoke_pgrep_command" -x "$smoke_process_name" 2>/dev/null); then
    if [ -z "$smoke_candidate_pids" ]; then
      echo 'native host smoke: pgrep succeeded without returning a PID' >&2
      return 2
    fi
  else
    smoke_pgrep_status=$?
    if [ "$smoke_pgrep_status" -eq 1 ]; then
      return 1
    fi
    echo "native host smoke: pgrep failed with status $smoke_pgrep_status" >&2
    return 2
  fi

  smoke_owned_pids=
  for smoke_candidate_pid in $smoke_candidate_pids; do
    case "$smoke_candidate_pid" in
      ''|*[!0-9]*)
        echo 'native host smoke: pgrep returned an invalid PID' >&2
        return 2
        ;;
    esac

    if smoke_process_command=$("$smoke_ps_command" -p "$smoke_candidate_pid" -o command= 2>/dev/null); then
      if [ -z "$smoke_process_command" ]; then
        echo "native host smoke: ps returned no command for PID $smoke_candidate_pid" >&2
        return 2
      fi
    else
      smoke_ps_status=$?
      echo "native host smoke: ps failed for PID $smoke_candidate_pid with status $smoke_ps_status" >&2
      return 2
    fi

    case "$smoke_process_command" in
      *"$smoke_result_file"*)
        smoke_owned_pids="${smoke_owned_pids}${smoke_owned_pids:+
}$smoke_candidate_pid"
        ;;
    esac
  done

  if [ -n "$smoke_owned_pids" ]; then
    printf '%s\n' "$smoke_owned_pids"
    return 0
  fi
  return 1
}

# Signal only processes whose command line still contains this run's unique
# result path. Inspection or signaling failures are unknown, never "no process".
native_smoke_signal_owned_processes() {
  smoke_pgrep_command=$1
  smoke_ps_command=$2
  smoke_process_name=$3
  smoke_result_file=$4
  smoke_kill_command=$5
  smoke_signal=$6

  if smoke_owned_pids=$(native_smoke_find_owned_pids \
      "$smoke_pgrep_command" "$smoke_ps_command" \
      "$smoke_process_name" "$smoke_result_file"); then
    :
  else
    smoke_find_status=$?
    if [ "$smoke_find_status" -eq 1 ]; then
      return 0
    fi
    return 2
  fi

  for smoke_owned_pid in $smoke_owned_pids; do
    if ! "$smoke_kill_command" "-$smoke_signal" "$smoke_owned_pid" 2>/dev/null; then
      echo "native host smoke: could not send SIG$smoke_signal to owned PID $smoke_owned_pid" >&2
      return 2
    fi
  done
}

# The running callback returns 0 for running, 1 for confirmed exit, and 2 for
# unknown. The wait helper returns 0 for confirmed exit, 1 for a bounded timeout,
# and 2 when it cannot establish process state.
native_smoke_wait_for_owned_app_exit() {
  smoke_running_command=$1
  smoke_sleep_command=$2
  smoke_wait_attempts=$3
  smoke_wait_attempt=0

  while [ "$smoke_wait_attempt" -lt "$smoke_wait_attempts" ]; do
    if "$smoke_running_command"; then
      :
    else
      smoke_running_status=$?
      case "$smoke_running_status" in
        1) return 0 ;;
        *) return 2 ;;
      esac
    fi

    if ! "$smoke_sleep_command" 0.1; then
      echo 'native host smoke: sleep failed while polling process exit' >&2
      return 2
    fi
    smoke_wait_attempt=$((smoke_wait_attempt + 1))
  done

  if "$smoke_running_command"; then
    return 1
  else
    smoke_running_status=$?
    case "$smoke_running_status" in
      1) return 0 ;;
      *) return 2 ;;
    esac
  fi
}

native_smoke_terminate_owned_process() {
  smoke_signal_command=$1
  smoke_running_command=$2
  smoke_sleep_command=$3
  smoke_term_attempts=$4
  smoke_kill_attempts=$5

  if "$smoke_signal_command" TERM; then
    :
  else
    return $?
  fi

  if native_smoke_wait_for_owned_app_exit \
      "$smoke_running_command" "$smoke_sleep_command" "$smoke_term_attempts"; then
    return 0
  else
    smoke_wait_status=$?
    if [ "$smoke_wait_status" -ne 1 ]; then
      return "$smoke_wait_status"
    fi
  fi

  if "$smoke_signal_command" KILL; then
    :
  else
    return $?
  fi

  native_smoke_wait_for_owned_app_exit \
    "$smoke_running_command" "$smoke_sleep_command" "$smoke_kill_attempts"
}

native_smoke_cleanup_failed_run() {
  smoke_stop_launcher_command=$1
  smoke_terminate_owned_command=$2
  smoke_preserve_scratch_command=$3
  smoke_remove_scratch_command=$4
  smoke_scratch_path=$5
  smoke_cleanup_status=0

  if "$smoke_stop_launcher_command"; then
    :
  else
    smoke_cleanup_status=$?
  fi

  if "$smoke_terminate_owned_command"; then
    :
  else
    smoke_terminate_status=$?
    if [ "$smoke_terminate_status" -eq 2 ] || [ "$smoke_cleanup_status" -eq 0 ]; then
      smoke_cleanup_status=$smoke_terminate_status
    fi
  fi

  if [ "$smoke_cleanup_status" -eq 0 ]; then
    "$smoke_remove_scratch_command" "$smoke_scratch_path"
    return $?
  fi

  "$smoke_preserve_scratch_command" "$smoke_scratch_path" || true
  return "$smoke_cleanup_status"
}

native_smoke_cleanup_successful_run() {
  smoke_stop_launcher_command=$1
  smoke_preserve_scratch_command=$2
  smoke_remove_scratch_command=$3
  smoke_scratch_path=$4

  if "$smoke_stop_launcher_command"; then
    "$smoke_remove_scratch_command" "$smoke_scratch_path"
    return $?
  else
    smoke_stop_status=$?
  fi

  "$smoke_preserve_scratch_command" "$smoke_scratch_path" || true
  return "$smoke_stop_status"
}

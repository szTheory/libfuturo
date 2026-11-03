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
        # pgrep and ps are separate calls. A successful empty response means
        # this candidate exited between them; continue checking other PIDs.
        continue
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

# Read the supervisor's atomically published state. Running, exited, and unknown
# remain distinct; malformed or missing status is also unknown.
native_smoke_read_supervisor_state() {
  smoke_supervisor_status_path=$1
  smoke_supervisor_exit_status=
  if smoke_supervisor_status_line=$(cat "$smoke_supervisor_status_path" 2>/dev/null); then
    :
  else
    return 2
  fi

  set -- $smoke_supervisor_status_line
  smoke_supervisor_state=${1:-}
  smoke_supervisor_ack=0
  case "$smoke_supervisor_state" in
    running)
      [ "$#" -eq 2 ] || return 2
      smoke_supervisor_ack=$2
      ;;
    exited)
      [ "$#" -eq 3 ] || return 2
      smoke_supervisor_exit_status=$2
      case "$smoke_supervisor_exit_status" in
        ''|*[!0123456789]*) return 2 ;;
      esac
      while [ "${smoke_supervisor_exit_status#0}" != "$smoke_supervisor_exit_status" ]; do
        smoke_supervisor_exit_status=${smoke_supervisor_exit_status#0}
      done
      [ -n "$smoke_supervisor_exit_status" ] || smoke_supervisor_exit_status=0
      [ "${#smoke_supervisor_exit_status}" -le 3 ] || return 2
      case "$smoke_supervisor_exit_status" in
        0|[1-9]|[1-9][0-9]|1[0-9][0-9]|2[0-4][0-9]|25[0-5]) ;;
        *) return 2 ;;
      esac
      smoke_supervisor_ack=$3
      ;;
    unknown)
      [ "$#" -eq 3 ] || return 2
      smoke_supervisor_ack=$2
      case "$3" in
        ''|*[!0-9]*) return 2 ;;
      esac
      ;;
    *) return 2 ;;
  esac
  case "$smoke_supervisor_ack" in
    ''|*[!0-9]*) return 2 ;;
  esac
}

native_smoke_require_successful_app_exit() {
  smoke_app_exit_status=$1
  case "$smoke_app_exit_status" in
    0) return 0 ;;
    ''|*[!0-9]*)
      echo 'native host smoke: app exit status is malformed' >&2
      return 1
      ;;
    *)
      echo "native host smoke: app exited with status $smoke_app_exit_status after writing success markers" >&2
      return 1
      ;;
  esac
}

# Return 0 for running, 1 only for a confirmed exit, and 2 for unknown state.
native_smoke_supervisor_is_running() {
  if native_smoke_read_supervisor_state "$1"; then
    :
  else
    return 2
  fi
  case "$smoke_supervisor_state" in
    running) return 0 ;;
    exited) return 1 ;;
    unknown)
      echo 'native host smoke: supervisor reported unknown app state' >&2
      return 2
      ;;
    *) return 2 ;;
  esac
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

# Bound TERM/KILL polling of the supervised app and reap the supervisor only
# after its status confirms that the app exited. The app result file determines
# smoke success; the app's exit status is used only to reap its supervisor.
native_smoke_stop_owned_child() {
  smoke_child_pid=$1
  smoke_child_signal_command=$2
  smoke_child_running_command=$3
  smoke_child_sleep_command=$4
  smoke_child_term_attempts=$5
  smoke_child_kill_attempts=$6
  smoke_child_reap_command=$7

  if native_smoke_terminate_owned_process \
      "$smoke_child_signal_command" "$smoke_child_running_command" \
      "$smoke_child_sleep_command" "$smoke_child_term_attempts" \
      "$smoke_child_kill_attempts"; then
    "$smoke_child_reap_command" "$smoke_child_pid" || true
    return 0
  else
    return $?
  fi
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
    if "$smoke_remove_scratch_command" "$smoke_scratch_path"; then
      return 0
    else
      smoke_remove_status=$?
      "$smoke_preserve_scratch_command" "$smoke_scratch_path" || true
      return "$smoke_remove_status"
    fi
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
    if "$smoke_remove_scratch_command" "$smoke_scratch_path"; then
      return 0
    else
      smoke_remove_status=$?
      "$smoke_preserve_scratch_command" "$smoke_scratch_path" || true
      return "$smoke_remove_status"
    fi
  else
    smoke_stop_status=$?
  fi

  "$smoke_preserve_scratch_command" "$smoke_scratch_path" || true
  return "$smoke_stop_status"
}

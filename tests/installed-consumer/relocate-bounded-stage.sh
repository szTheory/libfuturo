write_isolation_profile() {
  profile_path=$1
  root_literal=$(printf '%s' "$ROOT_DIR" | sed 's/\\/\\\\/g; s/"/\\"/g')
  build_literal=$(printf '%s' "$BUILD_DIR" | sed 's/\\/\\\\/g; s/"/\\"/g')
  cat > "$profile_path" <<EOF
(version 1)
(allow default)
(deny file-read* (subpath "$root_literal"))
(deny file-write* (subpath "$root_literal"))
(deny file-read* (subpath "$build_literal"))
(deny file-write* (subpath "$build_literal"))
EOF
}

probe_original_paths() {
  sandbox_exec=$1
  profile_path=$2
  shift 2
  "$sandbox_exec" -f "$profile_path" /bin/sh -c '
    source_dir=$1; build_dir=$2; stage_dir=$3
    source_file=$4; build_file=$5; stage_file=$6
    for path in "$source_dir" "$build_dir"; do
      if (CDPATH= cd "$path" >/dev/null 2>&1); then
        printf "original directory remained traversable: %s\n" "$path" >&2
        exit 1
      fi
    done
    for path in "$source_file" "$build_file"; do
      if [ -r "$path" ]; then
        printf "original file remained readable: %s\n" "$path" >&2
        exit 1
      fi
    done
    if [ -e "$stage_dir" ] || [ -e "$stage_file" ]; then
      printf "staging probe path was expected to be absent: %s %s\n" \
        "$stage_dir" "$stage_file" >&2
      exit 1
    fi
  ' probe "$@"
}

run_bounded() {
  label=$1
  timeout_seconds=$2
  shift 2

  LF_PROCESS_TREE_ACTIVE_PID=
  LF_PROCESS_TREE_CANCEL_SIGNAL=none
  LF_PROCESS_TREE_CLEANUP_ACTIVE=0
  LF_PROCESS_TREE_CLEANUP_FAILED=0
  bounded_cancel_handler() {
    cancel_signal=$1
    case "$label" in
      macos-host*)
        if [ -n "${CASE_ROOT:-}" ] && [ ! -f "$CASE_ROOT/cleanup-started.txt" ]; then
          printf 'reason=signal\nsignal=%s\nstarted_epoch=%s\n' \
            "$cancel_signal" "$(date +%s)" > "$CASE_ROOT/cleanup-started.txt"
        fi
        ;;
    esac
    lf_process_tree_cancel_handler "$cancel_signal"
  }
  trap 'bounded_cancel_handler HUP' HUP
  trap 'bounded_cancel_handler INT' INT
  trap 'bounded_cancel_handler TERM' TERM

  lf_process_tree_start "$@" > "$SCRATCH/$label.log" 2>&1
  command_pid=$LF_PROCESS_TREE_ROOT
  LF_PROCESS_TREE_ACTIVE_PID=$command_pid
  started_at=$(date +%s)
  timed_out=0
  cleanup_failed=0
  while kill -0 "$command_pid" 2>/dev/null; do
    [ "$LF_PROCESS_TREE_CANCEL_SIGNAL" = none ] || break
    now=$(date +%s)
    if [ $((now - started_at)) -ge "$timeout_seconds" ]; then
      timed_out=1
      LF_PROCESS_TREE_CLEANUP_ACTIVE=1
      case "$label" in
        macos-host*)
          if [ -n "${CASE_ROOT:-}" ] && [ ! -f "$CASE_ROOT/cleanup-started.txt" ]; then
            printf 'reason=timeout\ntimeout_seconds=%s\nstarted_epoch=%s\n' \
              "$timeout_seconds" "$(date +%s)" > "$CASE_ROOT/cleanup-started.txt"
          fi
          ;;
      esac
      if ! lf_process_tree_terminate "$command_pid"; then
        cleanup_failed=1
      else
        LF_PROCESS_TREE_ACTIVE_PID=
      fi
      LF_PROCESS_TREE_CLEANUP_ACTIVE=0
      break
    fi
    /bin/sleep 1 || true
  done

  if [ "$LF_PROCESS_TREE_CANCEL_SIGNAL" != none ] &&
      [ "$LF_PROCESS_TREE_ACTIVE_PID" = "$command_pid" ] &&
      [ "$LF_PROCESS_TREE_CLEANUP_FAILED" -eq 0 ] &&
      [ "$LF_PROCESS_TREE_CLEANUP_ACTIVE" -eq 0 ] &&
      kill -0 "$command_pid" 2>/dev/null; then
    LF_PROCESS_TREE_CLEANUP_ACTIVE=1
    if ! lf_process_tree_terminate "$command_pid"; then
      cleanup_failed=1
    else
      LF_PROCESS_TREE_ACTIVE_PID=
    fi
    LF_PROCESS_TREE_CLEANUP_ACTIVE=0
  fi

  if wait "$command_pid"; then
    command_status=0
  else
    command_status=$?
  fi
  LF_PROCESS_TREE_ACTIVE_PID=
  trap 'exit 129' HUP
  trap 'exit 130' INT
  trap 'exit 143' TERM
  bounded_signal=$LF_PROCESS_TREE_CANCEL_SIGNAL
  case "$label" in
    macos-host*)
    if [ -z "$bounded_signal" ]; then
      bounded_signal=none
    fi
    elapsed_seconds=$(( $(date +%s) - started_at ))
    printf 'format=libfuturo-host-ctest-process-v1\nctest_pid=%s\nexit_status=%s\nsignal=%s\ntimed_out=%s\nelapsed_seconds=%s\n' \
      "$command_pid" "$command_status" "$bounded_signal" \
      "$([ "$timed_out" -eq 1 ] && printf yes || printf no)" \
      "$elapsed_seconds" > "$SCRATCH/$label.process-facts.txt"
      ;;
  esac
  if [ "$LF_PROCESS_TREE_CLEANUP_FAILED" -ne 0 ]; then
    cleanup_failed=1
  fi
  if [ "$cleanup_failed" -ne 0 ]; then
    echo "relocation consumer: $label cleanup did not stop its process group" >&2
    return 125
  fi
  case "$bounded_signal" in
    HUP) return 129 ;;
    INT) return 130 ;;
    TERM) return 143 ;;
  esac
  if [ "$timed_out" -eq 1 ]; then
    echo "relocation consumer: $label exceeded ${timeout_seconds}s" >&2
    return 124
  fi
  if [ "$command_status" -ne 0 ]; then
    echo "relocation consumer: $label failed (exit $command_status)" >&2
    cat "$SCRATCH/$label.log" >&2
    return "$command_status"
  fi
}

run_isolated_stage() {
  stage_name=$1
  timeout_limit=$2
  shift 2
  sandbox_exec=$(command -v sandbox-exec || true)
  if [ -z "$sandbox_exec" ]; then
    echo "relocation consumer: $stage_name requires macOS sandbox-exec for safe path isolation" >&2
    return 1
  fi
  isolation_profile="$SCRATCH/$stage_name.sandbox.sb"
  if ! write_isolation_profile "$isolation_profile"; then
    echo "relocation consumer: $stage_name could not create its path-isolation profile" >&2
    return 1
  fi
  if ! [ -r "$ROOT_DIR/CMakeLists.txt" ] || ! [ -r "$BUILD_DIR/CMakeCache.txt" ]; then
    echo "relocation consumer: checkout/build must remain accessible to the host while isolating the child" >&2
    return 1
  fi
  if ! probe_original_paths "$sandbox_exec" "$isolation_profile" \
      "$ROOT_DIR" "$BUILD_DIR" "$STAGE_ROOT" \
      "$STAGE_ROOT/prefix/lib/cmake/libfuturo/libfuturoConfig.cmake"; then
    echo "relocation consumer: $stage_name sandbox did not block checkout/build paths or preserve the absent staging path" >&2
    return 1
  fi
  if run_bounded "$stage_name" "$timeout_limit" \
      "$sandbox_exec" -f "$isolation_profile" "$@"; then
    stage_status=0
  else
    stage_status=$?
  fi
  [ "$stage_status" -eq 0 ] || return "$stage_status"
  printf 'isolation_stage=%s checked_paths=checkout,build,staging availability=unavailable,unavailable,unavailable result=passed\n' \
    "$stage_name" >> "$REPORT_TMP"
}

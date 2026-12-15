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

# Linux has no sandbox-exec. Give the child a private mount namespace in which
# empty mode-000 filesystems cover the checkout and build, then return to the
# invoking user. The live tree and its permissions are never changed. Mounting
# needs passwordless sudo, which hosted Ubuntu runners provide.
write_linux_isolation_script() {
  cat > "$1" <<'EOF'
set -eu
uid=$1
gid=$2
root_dir=$3
build_dir=$4
shift 4
# Build first: it is usually inside the checkout and hidden once that is covered.
mount -t tmpfs -o mode=000,ro tmpfs "$build_dir"
mount -t tmpfs -o mode=000,ro tmpfs "$root_dir"
exec setpriv --reuid="$uid" --regid="$gid" --init-groups -- "$@"
EOF
}

# Replace the current shell with "$@", running where the checkout and build are
# unavailable. Call it in a subshell or as a background job.
exec_isolated() {
  case $ISOLATION_OS in
    Darwin)
      exec "$ISOLATION_TOOL" -f "$ISOLATION_PROFILE" "$@"
      ;;
    Linux)
      exec "$ISOLATION_TOOL" -n -E unshare --mount --propagation private \
        /bin/sh "$ISOLATION_PROFILE" "$(id -u)" "$(id -g)" \
        "$ROOT_DIR" "$BUILD_DIR" /usr/bin/env "PATH=$PATH" "HOME=$HOME" "$@"
      ;;
  esac
}

# Probe with the isolation settings currently selected by ISOLATION_*.
probe_isolation() {
  (exec_isolated /bin/sh -c '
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
  ' probe "$@")
}

# For macOS callers that bring their own sandbox-exec profile.
probe_original_paths() {
  (
    ISOLATION_OS=Darwin
    ISOLATION_TOOL=$1
    ISOLATION_PROFILE=$2
    shift 2
    probe_isolation "$@"
  )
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
  ISOLATION_OS=$(uname -s)
  ISOLATION_TOOL=
  case $ISOLATION_OS in
    Darwin)
      ISOLATION_TOOL=$(command -v sandbox-exec || true)
      ISOLATION_PROFILE="$SCRATCH/$stage_name.sandbox.sb"
      write_profile=write_isolation_profile
      ;;
    Linux)
      ISOLATION_TOOL=$(command -v sudo || true)
      ISOLATION_PROFILE="$SCRATCH/$stage_name.isolate.sh"
      write_profile=write_linux_isolation_script
      if [ -n "$ISOLATION_TOOL" ] && ! "$ISOLATION_TOOL" -n true; then
        ISOLATION_TOOL=
      fi
      ;;
  esac
  if [ -z "$ISOLATION_TOOL" ]; then
    echo "relocation consumer: $stage_name requires macOS sandbox-exec or Linux passwordless sudo for safe path isolation" >&2
    return 1
  fi
  if ! "$write_profile" "$ISOLATION_PROFILE"; then
    echo "relocation consumer: $stage_name could not create its path-isolation profile" >&2
    return 1
  fi
  if ! [ -r "$ROOT_DIR/CMakeLists.txt" ] || ! [ -r "$BUILD_DIR/CMakeCache.txt" ]; then
    echo "relocation consumer: checkout/build must remain accessible to the host while isolating the child" >&2
    return 1
  fi
  if ! probe_isolation \
      "$ROOT_DIR" "$BUILD_DIR" "$STAGE_ROOT" \
      "$STAGE_ROOT/prefix/lib/cmake/libfuturo/libfuturoConfig.cmake"; then
    echo "relocation consumer: $stage_name isolation did not block checkout/build paths or preserve the absent staging path" >&2
    return 1
  fi
  if run_bounded "$stage_name" "$timeout_limit" exec_isolated "$@"; then
    stage_status=0
  else
    stage_status=$?
  fi
  [ "$stage_status" -eq 0 ] || return "$stage_status"
  printf 'isolation_stage=%s checked_paths=checkout,build,staging availability=unavailable,unavailable,unavailable result=passed\n' \
    "$stage_name" >> "$REPORT_TMP"
}

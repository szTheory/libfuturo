#!/bin/sh
set -u

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
consumer=${1:-}
if [ -z "$consumer" ]; then
  printf '%s\n' "usage: $0 <consumer-executable>" >&2
  exit 2
fi

helper=${LF_PROCESS_TREE_HELPER:-$script_dir/../scripts/process-tree-cleanup.sh}
if [ ! -r "$helper" ]; then
  printf '%s\n' "missing process-tree helper: $helper" >&2
  exit 2
fi
. "$helper"

timeout_seconds=${LF_FRESH_PROCESS_TIMEOUT_SECONDS:-30}
case $timeout_seconds in
  ''|*[!0-9]*) printf '%s\n' 'invalid fresh-process timeout' >&2; exit 2 ;;
esac
if [ "$timeout_seconds" -lt 1 ]; then
  printf '%s\n' 'fresh-process timeout must be positive' >&2
  exit 2
fi

scratch=$(mktemp -d "${TMPDIR:-/tmp}/libfuturo-snapshot-pair.XXXXXXXX") || exit 1
checkpoint=$scratch/checkpoint.bin
events=$scratch/events.log
a_output=$scratch/a.log
b_output=$scratch/b.log
wrong_output=$scratch/wrong.log
: > "$events"
LF_PROCESS_TREE_ACTIVE_PID=
LF_PROCESS_TREE_CLEANUP_FAILED=0

finish() {
  status=$?
  trap - EXIT
  if [ -f "$events" ]; then
    cat "$events"
  fi
  rm -rf -- "$scratch"
  exit "$status"
}
trap finish EXIT

handle_signal() {
  signal=$1
  printf 'event=cancelled signal=%s\n' "$signal" >> "$events"
  lf_process_tree_cancel_handler "$signal"
  exit 130
}
trap 'handle_signal HUP' HUP
trap 'handle_signal INT' INT
trap 'handle_signal TERM' TERM

append_event() {
  printf '%s\n' "$1" >> "$events"
}

fail() {
  append_event "event=failed reason=$1"
  exit 1
}

run_child() {
  action=$1
  path=$2
  if [ -n "${LF_FRESH_PROCESS_TEST_FIXTURE:-}" ]; then
    "$LF_FRESH_PROCESS_TEST_FIXTURE" "$action" "$path" \
      "${LF_FRESH_PROCESS_TEST_MODE:-valid}"
    return $?
  fi
  case $action in
    capture) "$consumer" --snapshot-process-capture "$path" ;;
    restore) "$consumer" --snapshot-process-restore "$path" ;;
    wrong) "$consumer" --snapshot-process-restore "$path" --wrong-oracle ;;
    *) return 2 ;;
  esac
}

wait_child() {
  child_pid=$1
  child_timeout=$2
  elapsed_tenths=0
  limit_tenths=$((child_timeout * 10))
  while kill -0 "$child_pid" 2>/dev/null; do
    if [ "$elapsed_tenths" -ge "$limit_tenths" ]; then
      return 124
    fi
    sleep 0.1
    elapsed_tenths=$((elapsed_tenths + 1))
  done
  wait "$child_pid"
}

start_child() {
  child_action=$1
  child_path=$2
  child_log=$3
  lf_process_tree_start run_child "$child_action" "$child_path" \
    > "$child_log" 2>&1
  LF_PROCESS_TREE_ACTIVE_PID=$LF_PROCESS_TREE_ROOT
}

stop_active_child() {
  if [ -n "$LF_PROCESS_TREE_ACTIVE_PID" ]; then
    child_pid=$LF_PROCESS_TREE_ACTIVE_PID
    if ! lf_process_tree_terminate "$child_pid"; then
      LF_PROCESS_TREE_CLEANUP_FAILED=1
    fi
    LF_PROCESS_TREE_ACTIVE_PID=
  fi
}

exact_event_count() {
  event_file=$1
  event_pattern=$2
  awk -v pattern="$event_pattern" '$0 ~ pattern { count += 1 } END { print count + 0 }' \
    "$event_file"
}

sha256_file() {
  if command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$1" | awk '{ print $1 }'
  elif command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{ print $1 }'
  else
    return 1
  fi
}

append_event 'event=supervisor-start'
append_event 'event=a-start'
start_child capture "$checkpoint" "$a_output"
a_pid=$LF_PROCESS_TREE_ACTIVE_PID
wait_child "$a_pid" "$timeout_seconds"
a_status=$?
if [ "$a_status" -eq 124 ]; then
  append_event 'event=a-timeout'
  stop_active_child
  fail a-timeout
fi
LF_PROCESS_TREE_ACTIVE_PID=
append_event "event=a-exit status=$a_status"
if [ "$a_status" -ne 0 ]; then
  fail a-nonzero
fi

close_count=$(exact_event_count "$a_output" '^event=checkpoint-close ')
destroy_count=$(exact_event_count "$a_output" '^event=instance-destroyed$')
a_pass_count=$(exact_event_count "$a_output" '^nesturbator_snapshot_process_a: .*result=pass$')
close_line=$(awk '/^event=checkpoint-close / { print NR }' "$a_output")
destroy_line=$(awk '/^event=instance-destroyed$/ { print NR }' "$a_output")
pass_line=$(awk '/^nesturbator_snapshot_process_a: .*result=pass$/ { print NR }' "$a_output")
if [ "$close_count" -ne 1 ] || [ "$destroy_count" -ne 1 ] ||
   [ "$a_pass_count" -ne 1 ] || [ -z "$close_line" ] ||
   [ -z "$destroy_line" ] || [ -z "$pass_line" ] ||
   [ "$close_line" -ge "$destroy_line" ] ||
   [ "$destroy_line" -ge "$pass_line" ]; then
  fail a-lifecycle-evidence
fi
close_bytes=$(awk '/^event=checkpoint-close / { sub(/^bytes=/, "", $2); print $2 }' "$a_output")
close_digest=$(awk '/^event=checkpoint-close / { sub(/^sha256=/, "", $3); print $3 }' "$a_output")
case $close_bytes in ''|*[!0-9]*) fail invalid-checkpoint-length ;; esac
if [ -n "$close_digest" ]; then
  case $close_digest in *[!0-9a-f]*) fail invalid-checkpoint-digest ;; esac
  if [ "${#close_digest}" -ne 64 ]; then
    fail invalid-checkpoint-digest
  fi
fi
if [ ! -f "$checkpoint" ]; then
  fail checkpoint-missing-or-invalid
fi
actual_bytes=$(wc -c < "$checkpoint" | tr -d '[:space:]')
actual_digest=$(sha256_file "$checkpoint") || fail sha256-tool-unavailable
if [ "$actual_bytes" != "$close_bytes" ] ||
   { [ -n "$close_digest" ] && [ "$actual_digest" != "$close_digest" ]; }; then
  fail checkpoint-byte-mismatch
fi
close_digest=$actual_digest
append_event "event=checkpoint-close bytes=$close_bytes sha256=$close_digest"
append_event 'event=instance-destroyed'
append_event 'event=a-success-closed-and-destroyed'

append_event 'event=b-start'
start_child restore "$checkpoint" "$b_output"
b_pid=$LF_PROCESS_TREE_ACTIVE_PID
wait_child "$b_pid" "$timeout_seconds"
b_status=$?
if [ "$b_status" -eq 124 ]; then
  append_event 'event=b-timeout'
  stop_active_child
  fail b-timeout
fi
LF_PROCESS_TREE_ACTIVE_PID=
append_event "event=b-exit status=$b_status"
if [ "$b_status" -ne 0 ]; then
  fail b-nonzero
fi

if [ -z "${LF_FRESH_PROCESS_TEST_FIXTURE:-}" ]; then
  snapshot_cases='valid_exact_extent empty_extent truncated_header truncated_snapshot oversized_extent extent_overflow encoded_total_overflow declared_total_mismatch native_extent_mismatch bad_magic bad_header_extent unsupported_version native_state_format core_abi behavior_revision core_build libfuturo_build profile configuration options content_extent frame_overflow pending_input continuation_flags native_payload_corrupt content_digest'
  for snapshot_case in $snapshot_cases; do
    case_count=$(awk -v name="$snapshot_case" \
      '$0 ~ "^event=snapshot-case name=" name " " &&
       $0 ~ " status=(ok|invalid-argument|limit-exceeded) result=pass continuation=literal($| )" { count += 1 }
       END { print count + 0 }' "$b_output")
    if [ "$case_count" -ne 1 ]; then
      fail "b-refusal-case-$snapshot_case"
    fi
    awk -v name="$snapshot_case" \
      '$0 ~ "^event=snapshot-case name=" name " " &&
       $0 ~ " status=(ok|invalid-argument|limit-exceeded) result=pass continuation=literal($| )" { print }' \
      "$b_output" >> "$events"
  done
  content_control_count=$(exact_event_count "$b_output" \
    '^event=snapshot-content-control bytes=[0-9][0-9]* same_length=pass different_sha256=pass battery_free=pass profile=nesturbator-ntsc-v1 configuration=nesturbator-default route_eligible=pass$')
  if [ "$content_control_count" -ne 1 ]; then
    fail b-content-identity-control
  fi
  awk '/^event=snapshot-content-control / { print }' "$b_output" >> "$events"
fi
b_close_count=$(exact_event_count "$b_output" '^event=checkpoint-reopened ')
b_pass_count=$(exact_event_count "$b_output" '^nesturbator_snapshot_process_b: .*result=pass$')
b_digest=$(awk '/^event=checkpoint-reopened / { sub(/^sha256=/, "", $3); print $3 }' "$b_output")
b_bytes=$(awk '/^event=checkpoint-reopened / { sub(/^bytes=/, "", $2); print $2 }' "$b_output")
post_b_bytes=$(wc -c < "$checkpoint" | tr -d '[:space:]')
post_b_digest=$(sha256_file "$checkpoint") || fail sha256-tool-unavailable
if [ "$b_close_count" -ne 1 ] || [ "$b_pass_count" -ne 1 ] ||
   [ "$b_bytes" != "$close_bytes" ] ||
   [ "$post_b_bytes" != "$close_bytes" ] ||
   [ "$post_b_digest" != "$close_digest" ] ||
   { [ -n "$b_digest" ] && [ "$b_digest" != "$close_digest" ]; }; then
  fail b-checkpoint-oracle
fi
append_event "event=checkpoint-reopened bytes=$b_bytes sha256=$post_b_digest"
append_event 'event=b-success'

if [ "${LF_FRESH_PROCESS_SKIP_WRONG_ORACLE:-0}" != 1 ]; then
  append_event 'event=b-wrong-oracle-start'
  start_child wrong "$checkpoint" "$wrong_output"
  wrong_pid=$LF_PROCESS_TREE_ACTIVE_PID
  wait_child "$wrong_pid" "$timeout_seconds"
  wrong_status=$?
  if [ "$wrong_status" -eq 124 ]; then
    append_event 'event=b-wrong-oracle-timeout'
    stop_active_child
    fail wrong-oracle-timeout
  fi
  LF_PROCESS_TREE_ACTIVE_PID=
  wrong_rejected_count=$(exact_event_count "$wrong_output" '^event=wrong-oracle-rejected$')
  wrong_pass_count=$(exact_event_count "$wrong_output" '^nesturbator_snapshot_process_b: .*result=pass$')
  if [ "$wrong_status" -eq 0 ] || [ "$wrong_rejected_count" -ne 1 ] ||
     [ "$wrong_pass_count" -ne 0 ]; then
    fail wrong-oracle-control
  fi
  append_event "event=b-wrong-oracle-rejected status=$wrong_status"
fi

append_event 'event=supervisor-success'
exit 0

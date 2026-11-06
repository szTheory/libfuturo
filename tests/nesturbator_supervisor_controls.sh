#!/bin/sh
set -u

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
supervisor=${1:-$script_dir/nesturbator_fresh_process_supervisor.sh}
fixture_action=0
case ${1:-} in
  capture|restore|wrong) fixture_action=1 ;;
esac
if [ "$fixture_action" -eq 0 ] && [ ! -r "$supervisor" ]; then
  printf '%s\n' "missing supervisor: $supervisor" >&2
  exit 2
fi

scratch=$(mktemp -d "${TMPDIR:-/tmp}/libfuturo-supervisor-controls.XXXXXXXX") || exit 1
trap 'rm -rf -- "$scratch"' EXIT HUP INT TERM

fixture_sha256() {
  if command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$1" | awk '{ print $1 }'
  else
    sha256sum "$1" | awk '{ print $1 }'
  fi
}

write_checkpoint_field() {
  offset=$1
  encoded=$2
  printf "$encoded" | dd of="$path" bs=1 seek="$offset" conv=notrunc 2>/dev/null
}

write_valid_checkpoint() {
  path=$1
  dd if=/dev/zero of="$path" bs=389 count=1 2>/dev/null || return 2
  write_checkpoint_field 0 'LFSNAP2\000' || return 2
  write_checkpoint_field 8 '\002\000\000\000' || return 2
  write_checkpoint_field 12 '\204\001\000\000' || return 2
  write_checkpoint_field 16 '\205\001\000\000\000\000\000\000' || return 2
  write_checkpoint_field 24 '\001\000\000\000\000\000\000\000' || return 2
  write_checkpoint_field 32 '\003\000\000\000' || return 2
  write_checkpoint_field 36 '\001\000\000\000' || return 2
  write_checkpoint_field 40 '\011\000\000\000' || return 2
  write_checkpoint_field 44 'nesturbator-2338608ab184f040620a30d17756f5e06a42d4e3' || return 2
  write_checkpoint_field 108 'sha256:0000000000000000000000000000000000000000000000000000000000000000' || return 2
  write_checkpoint_field 188 'nesturbator-ntsc-v1' || return 2
  write_checkpoint_field 220 'nesturbator-default' || return 2
  write_checkpoint_field 252 'nesturbator-options-none-v1' || return 2
  write_checkpoint_field 356 '\020\140\000\000\000\000\000\000' || return 2
}

fixture_capture() {
  path=$1
  mode=$2
  if [ "$mode" = cancel ]; then
    : > "${LF_FRESH_PROCESS_TEST_MARKER:?}"
    sleep 30
    return $?
  fi
  if [ "$mode" = valid ]; then
    write_valid_checkpoint "$path" || return 2
  else
    printf 'controlled checkpoint bytes\n' > "$path" || return 2
  fi
  bytes=$(wc -c < "$path" | tr -d '[:space:]')
  digest=$(fixture_sha256 "$path") || return 2
  case $mode in
    a-timeout)
      sleep 30
      return $?
      ;;
    a-missing-close)
      printf '%s\n' 'event=instance-destroyed'
      printf '%s\n' 'nesturbator_snapshot_process_a: result=pass'
      return 0
      ;;
    a-reordered)
      printf '%s\n' 'event=instance-destroyed'
      printf 'event=checkpoint-close bytes=%s sha256=%s\n' "$bytes" "$digest"
      printf '%s\n' 'nesturbator_snapshot_process_a: result=pass'
      return 0
      ;;
    a-duplicate)
      printf 'event=checkpoint-close bytes=%s sha256=%s\n' "$bytes" "$digest"
      printf 'event=checkpoint-close bytes=%s sha256=%s\n' "$bytes" "$digest"
      printf '%s\n' 'event=instance-destroyed'
      printf '%s\n' 'nesturbator_snapshot_process_a: result=pass'
      return 0
      ;;
    a-nonzero|valid)
      printf 'event=checkpoint-close bytes=%s sha256=%s\n' "$bytes" "$digest"
      printf '%s\n' 'event=instance-destroyed'
      printf '%s\n' 'nesturbator_snapshot_process_a: result=pass'
      if [ "$mode" = a-nonzero ]; then
        return 7
      fi
      return 0
      ;;
    *) return 2 ;;
  esac
}

fixture_restore() {
  path=$1
  digest=$(fixture_sha256 "$path") || return 2
  bytes=$(wc -c < "$path" | tr -d '[:space:]')
  printf 'event=checkpoint-reopened bytes=%s sha256=%s\n' "$bytes" "$digest"
  printf '%s\n' 'nesturbator_snapshot_process_b: result=pass'
}

run_case() {
  name=$1
  expected_status=$2
  timeout=$3
  output=$scratch/$name.log
  marker=$scratch/$name.started
  if [ "$name" = cancelled ]; then
    LF_FRESH_PROCESS_TEST_FIXTURE="$script_dir/nesturbator_supervisor_controls.sh" \
      LF_FRESH_PROCESS_TEST_MODE=cancel \
      LF_FRESH_PROCESS_TEST_MARKER="$marker" \
      LF_FRESH_PROCESS_TIMEOUT_SECONDS="$timeout" \
      LF_FRESH_PROCESS_SKIP_WRONG_ORACLE=1 \
      /bin/sh "$supervisor" "$script_dir/nesturbator_supervisor_controls.sh" \
      > "$output" 2>&1 &
    supervisor_pid=$!
    attempts=0
    while [ ! -f "$marker" ] && [ "$attempts" -lt 50 ]; do
      if ! kill -0 "$supervisor_pid" 2>/dev/null; then
        break
      fi
      sleep 0.1
      attempts=$((attempts + 1))
    done
    if [ ! -f "$marker" ]; then
      kill -TERM "$supervisor_pid" 2>/dev/null || true
      wait "$supervisor_pid" 2>/dev/null || true
      printf 'supervisor cancellation fixture did not start\n' >&2
      cat "$output" >&2
      return 1
    fi
    kill -TERM "$supervisor_pid" 2>/dev/null || true
    wait "$supervisor_pid"
    actual_status=$?
  else
    LF_FRESH_PROCESS_TEST_FIXTURE="$script_dir/nesturbator_supervisor_controls.sh" \
      LF_FRESH_PROCESS_TEST_MODE="$name" \
      LF_FRESH_PROCESS_TIMEOUT_SECONDS="$timeout" \
      LF_FRESH_PROCESS_SKIP_WRONG_ORACLE=1 \
      /bin/sh "$supervisor" "$script_dir/nesturbator_supervisor_controls.sh" \
      > "$output" 2>&1
    actual_status=$?
  fi
  if [ "$actual_status" -ne "$expected_status" ]; then
    printf 'case %s returned %s, expected %s\n' \
      "$name" "$actual_status" "$expected_status" >&2
    cat "$output" >&2
    return 1
  fi
  if [ "$name" = valid ]; then
    if ! grep -q '^event=b-start$' "$output" ||
       ! grep -q '^event=supervisor-success$' "$output"; then
      printf 'valid control did not reach B\n' >&2
      cat "$output" >&2
      return 1
    fi
  else
    if grep -q '^event=b-start$' "$output"; then
      printf 'invalid A lifecycle launched B in case %s\n' "$name" >&2
      cat "$output" >&2
      return 1
    fi
    if ! grep -q '^event=a-start$' "$output"; then
      printf 'case %s did not record A start\n' "$name" >&2
      cat "$output" >&2
      return 1
    fi
  fi
  return 0
}

case ${1:-} in
  capture) fixture_capture "$2" "$3"; exit $? ;;
  restore) fixture_restore "$2"; exit $? ;;
  wrong)
    printf '%s\n' 'event=wrong-oracle-rejected'
    exit 1
    ;;
esac

if [ "$#" -gt 1 ]; then
  printf '%s\n' 'usage: nesturbator_supervisor_controls.sh [supervisor-script]' >&2
  exit 2
fi

run_case a-nonzero 1 5 || exit 1
run_case a-missing-close 1 5 || exit 1
run_case a-timeout 1 1 || exit 1
run_case cancelled 130 30 || exit 1
run_case a-reordered 1 5 || exit 1
run_case a-duplicate 1 5 || exit 1
run_case valid 0 5 || exit 1
printf '%s\n' 'nesturbator_supervisor_controls: failure-stops, valid-order-starts-b result=pass'

#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Bounded windowless repeat-and-bucket tally for the host_audio test binary.
#
# A measuring tool, not a gate: it exits 0 whenever the tally completed,
# whatever the failure count. ctest --repeat until-fail:N is the pass/fail gate.
# It refuses native_* binaries: those open real windows and are never repeated.
set -euo pipefail

WATCHDOG_S="${LF_TALLY_WATCHDOG_S:-30}"

usage() {
  cat <<'USAGE'
Usage:
  scripts/tally-host-audio.sh --binary PATH --runs N [--workers W] [--flag ARG]
  scripts/tally-host-audio.sh --self-test
USAGE
}

die_usage() {
  printf 'tally-host-audio: %s\n' "$1" >&2
  usage >&2
  exit 2
}

is_positive_int() {
  [[ "$1" =~ ^[1-9][0-9]*$ ]]
}

refuse_native() {
  local path="$1" base
  base="$(basename "$path")"
  if [[ "$base" == native_* || "$path" == *native_* ]]; then
    printf 'tally-host-audio: refusing %s: native_* journeys open real windows and are never repeated locally (WORKFLOW.md, window-opening tests are expensive)\n' "$base" >&2
    exit 2
  fi
}

# run_one BINARY FLAG OUTFILE: runs once under a watchdog, writes one bucket key
# line ("pass" or a failure key) to OUTFILE. Never leaves the child alive.
run_one() {
  local binary="$1" flag="$2" out="$3" err rc=0 pid wd line
  err="$(mktemp "${TMPDIR:-/tmp}/lf-tally-err.XXXXXX")"
  "$binary" "$flag" >/dev/null 2>"$err" &
  pid=$!
  (
    sleep "$WATCHDOG_S"
    kill -KILL "$pid" 2>/dev/null || true
    : >"$err.timeout"
  ) 2>/dev/null &
  wd=$!
  { wait "$pid"; } 2>/dev/null || rc=$?
  pkill -P "$wd" 2>/dev/null || true
  kill "$wd" 2>/dev/null || true
  { wait "$wd"; } 2>/dev/null || true
  if [[ -e "$err.timeout" ]]; then
    rm -f "$err.timeout"
    printf 'timeout\n' >"$out"
  elif ((rc == 0)); then
    printf 'pass\n' >"$out"
  else
    line="$(grep -m1 -E '^host_audio: .* failed$' "$err" || true)"
    if [[ -n "$line" ]]; then
      printf '%s\n' "$line" >"$out"
    elif ((rc > 128)); then
      printf 'signal=%s\n' "$(kill -l "$((rc - 128))" 2>/dev/null || echo "$((rc - 128))")" >"$out"
    else
      printf 'exit=%d\n' "$rc" >"$out"
    fi
  fi
  rm -f "$err" "$err.timeout"
}

# worker_loop BINARY FLAG COUNT RESULT_FILE
worker_loop() {
  local binary="$1" flag="$2" count="$3" result="$4" i one
  one="$(mktemp "${TMPDIR:-/tmp}/lf-tally-one.XXXXXX")"
  : >"$result"
  for ((i = 0; i < count; i++)); do
    run_one "$binary" "$flag" "$one"
    cat "$one" >>"$result"
  done
  rm -f "$one"
}

tally() {
  local binary="$1" flag="$2" runs="$3" workers="$4"
  local work start end elapsed pass fail per i base extra
  [[ -x "$binary" ]] || die_usage "binary not found or not executable: $binary"
  refuse_native "$binary"
  work="$(mktemp -d "${TMPDIR:-/tmp}/lf-tally.XXXXXX")"
  start="$(date +%s)"
  base=$((runs / workers))
  extra=$((runs % workers))
  local pids=()
  for ((i = 0; i < workers; i++)); do
    local n=$base
    ((i < extra)) && n=$((n + 1))
    ((n > 0)) || continue
    worker_loop "$binary" "$flag" "$n" "$work/w$i" &
    pids+=("$!")
  done
  local p
  for p in "${pids[@]}"; do
    wait "$p"
  done
  end="$(date +%s)"
  elapsed=$((end - start))
  cat "$work"/w* >"$work/all"
  pass="$(grep -cFx pass "$work/all" || true)"
  fail=$((runs - pass))
  per="$(awk -v e="$elapsed" -v r="$runs" -v w="$workers" 'BEGIN { printf "%.3f", (e * w) / r }')"
  printf 'tally: binary=%s flag=%s runs=%d workers=%d pass=%d fail=%d elapsed_s=%d per_run_s=%s\n' \
    "$(basename "$binary")" "$flag" "$runs" "$workers" "$pass" "$fail" "$elapsed" "$per"
  { grep -vFx pass "$work/all" || true; } | sort | uniq -c | sort -rn |
    while read -r count key; do
      printf 'bucket count=%d key=%s\n' "$count" "$key"
    done
  printf 'tally: result=complete\n'
  rm -rf "$work"
}

self_test() {
  local out me
  dir=""
  me="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"
  dir="$(mktemp -d "${TMPDIR:-/tmp}/lf-tally-selftest.XXXXXX")"
  trap 'rm -rf "${dir:-}"' EXIT
  printf '#!/bin/sh\nexit 0\n' >"$dir/stub_pass"
  printf '#!/bin/sh\necho "host_audio: DMG stereo mute output failed" >&2\nexit 1\n' >"$dir/stub_fail"
  printf '#!/bin/sh\nkill -SEGV $$\n' >"$dir/stub_signal"
  printf '#!/bin/sh\nexec sleep 3137\n' >"$dir/stub_hang"
  printf '#!/bin/sh\nexit 0\n' >"$dir/native_stub"
  chmod +x "$dir"/stub_* "$dir/native_stub"

  expect_has() {
    printf '%s\n' "$out" | grep -Fq -- "$1" || {
      printf 'self-test: missing %s in:\n%s\n' "$1" "$out" >&2
      exit 1
    }
  }

  out="$("$me" --binary "$dir/stub_pass" --runs 4)"
  expect_has 'runs=4 workers=1 pass=4 fail=0'
  expect_has 'tally: result=complete'

  out="$("$me" --binary "$dir/stub_fail" --runs 3 --workers 3)"
  expect_has 'pass=0 fail=3'
  expect_has 'bucket count=3 key=host_audio: DMG stereo mute output failed'

  out="$("$me" --binary "$dir/stub_signal" --runs 2)"
  expect_has 'fail=2'
  expect_has 'bucket count=2 key=signal=SEGV'

  out="$(LF_TALLY_WATCHDOG_S=1 "$me" --binary "$dir/stub_hang" --runs 2)"
  expect_has 'bucket count=2 key=timeout'
  sleep 1
  if pgrep -f 'sleep 3137' >/dev/null 2>&1; then
    printf 'self-test: hung stub left a process behind\n' >&2
    exit 1
  fi

  set +e
  "$me" --binary "$dir/native_stub" --runs 1 >/dev/null 2>"$dir/native.err"
  local rc=$?
  set -e
  if ((rc != 2)) || ! grep -Fq 'native_' "$dir/native.err"; then
    printf 'self-test: native_ refusal did not exit 2 naming the rule (rc=%d)\n' "$rc" >&2
    exit 1
  fi
  printf 'tally: self-test result=pass\n'
}

main() {
  local binary='' runs='' workers=1 flag='--dmg' do_self_test=0
  while (($#)); do
    case "$1" in
      --binary) (($# >= 2)) || die_usage '--binary needs a value'; binary="$2"; shift 2 ;;
      --runs) (($# >= 2)) || die_usage '--runs needs a value'; runs="$2"; shift 2 ;;
      --workers) (($# >= 2)) || die_usage '--workers needs a value'; workers="$2"; shift 2 ;;
      --flag) (($# >= 2)) || die_usage '--flag needs a value'; flag="$2"; shift 2 ;;
      --self-test) do_self_test=1; shift ;;
      -h | --help) usage; exit 0 ;;
      *) die_usage "unknown argument: $1" ;;
    esac
  done
  if ((do_self_test)); then
    self_test
    return
  fi
  [[ -n "$binary" ]] || die_usage '--binary is required'
  [[ -n "$runs" ]] || die_usage '--runs is required'
  refuse_native "$binary"
  is_positive_int "$runs" || die_usage '--runs must be a positive integer'
  is_positive_int "$workers" || die_usage '--workers must be a positive integer'
  ((runs <= 2000)) || die_usage '--runs is capped at 2000'
  ((workers <= runs)) || die_usage '--workers must not exceed --runs'
  tally "$binary" "$flag" "$runs" "$workers"
}

main "$@"

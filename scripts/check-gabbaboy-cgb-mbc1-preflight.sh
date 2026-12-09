#!/usr/bin/env bash
set -euo pipefail

usage() {
  printf 'Usage: %s --fixture-only [fixture-output-path] | --source <existing-build-dir> | --journey <existing-build-dir>\n' "$0" >&2
}

fail_stage() {
  printf 'gabbaboy_cgb_mbc1_preflight: first-failure-stage=%s\n' "$stage" >&2
  printf 'gabbaboy_cgb_mbc1_preflight: %s\n' "$*" >&2
  exit 1
}

mode=${1:-}
build_dir=${2:-}
case "$mode" in
  --fixture-only)
    if [[ $# -lt 1 || $# -gt 2 ]]; then usage; exit 2; fi
    ;;
  --source|--journey)
    if [[ $# -ne 2 || ! -d "$build_dir" ]]; then usage; exit 2; fi
    ;;
  *) usage; exit 2 ;;
esac

script_dir=$(cd -- "$(dirname -- "$0")" && pwd -P)
project_root=$(cd -- "$script_dir/.." && pwd -P)
tmp_root=${TMPDIR:-/tmp}
scratch_dir=$(mktemp -d "$tmp_root/libfuturo-gabbaboy-cgb-mbc1.XXXXXX") || {
  printf 'gabbaboy_cgb_mbc1_preflight: first-failure-stage=scratch\n' >&2
  exit 1
}
chmod 700 "$scratch_dir"
cleanup() { rm -rf -- "$scratch_dir"; }
trap cleanup EXIT HUP INT TERM

fixture_check="$project_root/tests/installed-consumer/gabbaboy_cgb_mbc1_fixture_check.c"
fixture_path="$scratch_dir/cgb-mbc1-battery.gb"
fixture_exe="$scratch_dir/gabbaboy_cgb_mbc1_fixture_check"
stage=fixture-compile
"${CC:-cc}" -std=c11 -Wall -Wextra -Werror -pedantic \
  -I"$project_root/tests/installed-consumer" "$fixture_check" \
  -o "$fixture_exe" || fail_stage 'independent fixture emitter did not compile'

stage=fixture-header
"$fixture_exe" "$fixture_path" || fail_stage 'fixture emitter rejected its own output'
fixture_size=$(wc -c < "$fixture_path" | tr -d '[:space:]')
[[ "$fixture_size" == 32768 ]] ||
  fail_stage "fixture size was $fixture_size, expected 32768"
fixture_digest=$(shasum -a 256 "$fixture_path" | awk '{print $1}')
# Derived independently by changing byte $143 and recomputing the checksum on
# the reviewed deterministic DMG MBC1 battery image.
expected_fixture_digest=650f7d8d7782862ea07db1bcdf0c4c48ca72c096051af3d8ef51f266473d4fc2
[[ "$fixture_digest" == "$expected_fixture_digest" ]] ||
  fail_stage "fixture digest was $fixture_digest, expected $expected_fixture_digest"
printf 'gabbaboy_cgb_mbc1_fixture_digest: sha256=%s\n' "$fixture_digest"
printf 'gabbaboy_cgb_mbc1_preflight: stage=fixture-header result=pass\n'

if [[ "$mode" == --fixture-only ]]; then
  if [[ $# -eq 2 ]]; then
    fixture_output=$2
    mkdir -p "$(dirname -- "$fixture_output")" ||
      fail_stage 'could not create fixture artifact directory'
    cp "$fixture_path" "$fixture_output" ||
      fail_stage 'could not retain generated fixture artifact'
    [[ "$(wc -c < "$fixture_output" | tr -d '[:space:]')" == 32768 ]] ||
      fail_stage 'retained fixture artifact has the wrong extent'
    [[ "$(shasum -a 256 "$fixture_output" | awk '{print $1}')" == "$expected_fixture_digest" ]] ||
      fail_stage 'retained fixture artifact digest changed during copy'
  fi
  printf 'gabbaboy_cgb_mbc1_preflight: mode=fixture-only result=pass\n'
  exit 0
fi

stage=build-identity
build_dir=$(cd -- "$build_dir" && pwd -P)
[[ -f "$build_dir/CMakeCache.txt" ]] || fail_stage 'existing CMake cache is missing'
cache_home=$(sed -n 's/^CMAKE_HOME_DIRECTORY:INTERNAL=//p' "$build_dir/CMakeCache.txt")
[[ "$cache_home" == "$project_root" ]] ||
  fail_stage "build cache home was '$cache_home', expected '$project_root'"
[[ "$(uname -s)/$(uname -m)" == Darwin/arm64 ]] ||
  fail_stage "target was $(uname -s)/$(uname -m), expected Darwin/arm64"
grep -Eq '^LIBFUTURO_ENABLE_GABBABOY:BOOL=ON$' "$build_dir/CMakeCache.txt" ||
  fail_stage 'existing build cache does not enable GabbaBoy'
grep -Eq '^LIBFUTURO_MUHTARI_API_REVISION:STRING=7$' "$build_dir/CMakeCache.txt" ||
  fail_stage 'existing build cache does not select Muhtari API 7'
core_source="$build_dir/_deps/gabbaboy-src"
[[ -d "$core_source" ]] || fail_stage 'pinned GabbaBoy source tree is missing'
expected_core_revision=a3f3390451f9a893aa47475f15a722ada86daaa6
core_revision=$(git -C "$core_source" rev-parse HEAD 2>/dev/null) ||
  fail_stage 'could not resolve the existing GabbaBoy source revision'
[[ "$core_revision" == "$expected_core_revision" ]] ||
  fail_stage "GabbaBoy revision was $core_revision, expected pinned v0.3.0"
grep -Fq "$expected_core_revision" "$project_root/cmake/GabbaBoyProbe.cmake" ||
  fail_stage 'configured source does not declare the expected GabbaBoy pin'
[[ -z "$(git -C "$core_source" status --porcelain)" ]] ||
  fail_stage 'pinned GabbaBoy source tree has local modifications'
adapter_makefile="$build_dir/CMakeFiles/libfuturo.dir/build.make"
consumer_makefile="$build_dir/CMakeFiles/gabbaboy_source_consumer.dir/build.make"
[[ -f "$adapter_makefile" && -f "$consumer_makefile" ]] ||
  fail_stage 'generated exact object build rules are missing'
printf 'gabbaboy_cgb_mbc1_preflight: stage=build-identity source=%s core=%s target=Darwin/arm64 muhtari-api=7 result=pass\n' \
  "$project_root" "$core_revision"

stage=adapter-object
make -C "$build_dir" -f CMakeFiles/libfuturo.dir/build.make \
  CMakeFiles/libfuturo.dir/src/gabbaboy_adapter.c.o ||
  fail_stage 'changed adapter object failed under its generated build rule'
printf 'gabbaboy_cgb_mbc1_preflight: stage=adapter-object result=pass\n'

stage=consumer-object
make -C "$build_dir" -f CMakeFiles/gabbaboy_source_consumer.dir/build.make \
  CMakeFiles/gabbaboy_source_consumer.dir/tests/installed-consumer/gabbaboy_session.c.o ||
  fail_stage 'changed public-consumer object failed under its generated build rule'
printf 'gabbaboy_cgb_mbc1_preflight: stage=consumer-object result=pass\n'

stage=consumer-link
cmake --build "$build_dir" --target gabbaboy_source_consumer ||
  fail_stage 'source consumer link failed after exact object checks'
consumer="$build_dir/gabbaboy_source_consumer"
[[ -x "$consumer" ]] || fail_stage 'linked source consumer is missing'

stage=native-admission
preflight_output=$("$consumer" --cgb-mbc1-preflight 2>&1) || {
  printf '%s\n' "$preflight_output" >&2
  fail_stage 'public CGB MBC1 admission/profile check failed'
}
printf '%s\n' "$preflight_output"
grep -Fq 'gabbaboy_source_cgb_mbc1_preflight: profile=api1/behavior3 native=80/03/00/02 media=8192 result=pass' <<<"$preflight_output" ||
  fail_stage 'public CGB MBC1 admission marker was missing'

stage=native-media
media_output=$("$consumer" --cgb-mbc1-media 2>&1) || {
  printf '%s\n' "$media_output" >&2
  fail_stage 'public CGB MBC1 media check failed'
}
printf '%s\n' "$media_output"
grep -Fq 'gabbaboy_source_cgb_mbc1_media: identity=gabbaboy-cgb-mbc1-battery-v1 extent=8192 generation=0,1,2,3 import=changed+1 identical=stable ownership=isolated result=pass' <<<"$media_output" ||
  fail_stage 'public CGB MBC1 media marker was missing'

if [[ "$mode" == --source ]]; then
  printf 'gabbaboy_cgb_mbc1_preflight: mode=source fixture-sha256=%s result=pass\n' "$fixture_digest"
  exit 0
fi

stage=save-directory
save_dir="$scratch_dir/storage"
mkdir -m 700 "$save_dir" || fail_stage 'owner-only save directory was not created'
stage=writer-process
writer_output=$("$consumer" --cgb-mbc1-save-writer "$save_dir" 2>&1) || {
  printf '%s\n' "$writer_output" >&2
  fail_stage 'CGB MBC1 save writer exited unsuccessfully'
}
printf '%s\n' "$writer_output"
grep -Eq '^gabbaboy_source_cgb_mbc1_save_writer: .*pid=[1-9][0-9]* result=pass$' <<<"$writer_output" ||
  fail_stage 'CGB MBC1 writer marker or positive process id was missing'
writer_pid=$(sed -nE 's/^gabbaboy_source_cgb_mbc1_save_writer: .*pid=([1-9][0-9]*) result=pass$/\1/p' <<<"$writer_output")

stage=restorer-process
restorer_output=$("$consumer" --cgb-mbc1-save-restorer "$save_dir/selected.save" 2>&1) || {
  printf '%s\n' "$restorer_output" >&2
  fail_stage 'CGB MBC1 fresh restorer exited unsuccessfully'
}
printf '%s\n' "$restorer_output"
grep -Eq '^gabbaboy_source_cgb_mbc1_save_restorer: .*pid=[1-9][0-9]* result=pass$' <<<"$restorer_output" ||
  fail_stage 'CGB MBC1 restorer marker or positive process id was missing'
restorer_pid=$(sed -nE 's/^gabbaboy_source_cgb_mbc1_save_restorer: .*pid=([1-9][0-9]*) result=pass$/\1/p' <<<"$restorer_output")
[[ -n "$writer_pid" && -n "$restorer_pid" && "$writer_pid" != "$restorer_pid" ]] ||
  fail_stage 'writer and restorer did not report distinct process ids'

printf 'gabbaboy_cgb_mbc1_preflight: mode=journey fixture-sha256=%s writer-pid=%s restorer-pid=%s result=pass\n' \
  "$fixture_digest" "$writer_pid" "$restorer_pid"

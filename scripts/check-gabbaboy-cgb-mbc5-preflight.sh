#!/usr/bin/env bash
set -euo pipefail

usage() {
  printf 'Usage: %s --fixture-only | --source <existing-build-dir> | --journey <existing-build-dir>\n' "$0" >&2
}

fail_stage() {
  printf 'gabbaboy_cgb_mbc5_preflight: first-failure-stage=%s\n' "$stage" >&2
  printf 'gabbaboy_cgb_mbc5_preflight: %s\n' "$*" >&2
  exit 1
}

mode=${1:-}
build_dir=${2:-}
case "$mode" in
  --fixture-only)
    if [[ $# -ne 1 ]]; then usage; exit 2; fi
    ;;
  --source|--journey)
    if [[ $# -ne 2 || ! -d "$build_dir" ]]; then usage; exit 2; fi
    ;;
  *) usage; exit 2 ;;
esac

script_dir=$(cd -- "$(dirname -- "$0")" && pwd -P)
project_root=$(cd -- "$script_dir/.." && pwd -P)
tmp_root=${TMPDIR:-/tmp}
scratch_dir=$(mktemp -d "$tmp_root/libfuturo-gabbaboy-cgb-mbc5.XXXXXX") || {
  printf 'gabbaboy_cgb_mbc5_preflight: first-failure-stage=scratch\n' >&2
  exit 1
}
chmod 700 "$scratch_dir"
cleanup() { rm -rf -- "$scratch_dir"; }
trap cleanup EXIT HUP INT TERM

fixture_check="$project_root/tests/installed-consumer/gabbaboy_cgb_mbc5_fixture_check.c"
fixture_path="$scratch_dir/cgb-mbc5-battery.gb"
fixture_exe="$scratch_dir/gabbaboy_cgb_mbc5_fixture_check"
stage=fixture-compile
"${CC:-cc}" -std=c11 -Wall -Wextra -Werror -pedantic \
  -I"$project_root/tests/installed-consumer" "$fixture_check" \
  -o "$fixture_exe" || fail_stage 'independent fixture emitter did not compile'

stage=fixture-header
"$fixture_exe" "$fixture_path" || fail_stage 'fixture emitter rejected its own output'
fixture_size=$(wc -c < "$fixture_path" | tr -d '[:space:]')
[[ "$fixture_size" == 32768 ]] || fail_stage "fixture size was $fixture_size, expected 32768"
fixture_digest=$(shasum -a 256 "$fixture_path" | awk '{print $1}')
expected_fixture_digest=0ae72990f785d63a4f7723edcf6c7c3833c7ffb2c4d1cf72a60c75a393537808
[[ "$fixture_digest" == "$expected_fixture_digest" ]] ||
  fail_stage "fixture digest was $fixture_digest, expected $expected_fixture_digest"
printf 'gabbaboy_cgb_mbc5_fixture_digest: sha256=%s\n' "$fixture_digest"
printf 'gabbaboy_cgb_mbc5_preflight: stage=fixture-header result=pass\n'

if [[ "$mode" == --fixture-only ]]; then
  printf 'gabbaboy_cgb_mbc5_preflight: mode=fixture-only result=pass\n'
  exit 0
fi

stage=build-identity
build_dir=$(cd -- "$build_dir" && pwd -P)
[[ -f "$build_dir/CMakeCache.txt" ]] || fail_stage 'existing CMake cache is missing'
cache_home=$(sed -n 's/^CMAKE_HOME_DIRECTORY:INTERNAL=//p' "$build_dir/CMakeCache.txt")
[[ "$cache_home" == "$project_root" ]] ||
  fail_stage "build cache home was '$cache_home', expected '$project_root'"
grep -Eq '^LIBFUTURO_ENABLE_GABBABOY:BOOL=ON$' "$build_dir/CMakeCache.txt" ||
  fail_stage 'existing build cache does not enable GabbaBoy'
core_source="$build_dir/_deps/gabbaboy-src"
[[ -d "$core_source" ]] || fail_stage 'pinned GabbaBoy source tree is missing'
core_revision=$(git -C "$core_source" rev-parse HEAD 2>/dev/null) ||
  fail_stage 'could not resolve the existing GabbaBoy source revision'
[[ "$core_revision" == a3f3390451f9a893aa47475f15a722ada86daaa6 ]] ||
  fail_stage "GabbaBoy revision was $core_revision, expected pinned v0.3.0"
adapter_makefile="$build_dir/CMakeFiles/libfuturo.dir/build.make"
consumer_makefile="$build_dir/CMakeFiles/gabbaboy_source_consumer.dir/build.make"
[[ -f "$adapter_makefile" && -f "$consumer_makefile" ]] ||
  fail_stage 'generated exact object build rules are missing'
printf 'gabbaboy_cgb_mbc5_preflight: stage=build-identity source=%s core=%s result=pass\n' \
  "$project_root" "$core_revision"

stage=adapter-object
make -C "$build_dir" -f CMakeFiles/libfuturo.dir/build.make \
  CMakeFiles/libfuturo.dir/src/gabbaboy_adapter.c.o ||
  fail_stage 'changed adapter object failed under its generated build rule'
printf 'gabbaboy_cgb_mbc5_preflight: stage=adapter-object result=pass\n'

stage=consumer-object
make -C "$build_dir" -f CMakeFiles/gabbaboy_source_consumer.dir/build.make \
  CMakeFiles/gabbaboy_source_consumer.dir/tests/installed-consumer/gabbaboy_session.c.o ||
  fail_stage 'changed public-consumer object failed under its generated build rule'
printf 'gabbaboy_cgb_mbc5_preflight: stage=consumer-object result=pass\n'

stage=consumer-link
cmake --build "$build_dir" --target gabbaboy_source_consumer ||
  fail_stage 'source consumer link failed after exact object checks'
consumer="$build_dir/gabbaboy_source_consumer"
[[ -x "$consumer" ]] || fail_stage 'linked source consumer is missing'

stage=native-admission
preflight_output=$("$consumer" --cgb-mbc5-preflight 2>&1) || {
  printf '%s\n' "$preflight_output" >&2
  fail_stage 'public CGB MBC5 admission/profile check failed'
}
printf '%s\n' "$preflight_output"
grep -Fq 'gabbaboy_source_cgb_mbc5_preflight: profile=api1/behavior3 native=80/1B/00/02 media=8192 result=pass' <<<"$preflight_output" ||
  fail_stage 'public CGB MBC5 admission marker was missing'

stage=native-media
media_output=$("$consumer" --cgb-mbc5-media 2>&1) || {
  printf '%s\n' "$media_output" >&2
  fail_stage 'public CGB MBC5 media check failed'
}
printf '%s\n' "$media_output"
grep -Fq 'gabbaboy_source_cgb_mbc5_media: identity=gabbaboy-cgb-mbc5-battery-v1 extent=8192 generation=0,1,2 import=changed+1 result=pass' <<<"$media_output" ||
  fail_stage 'public CGB MBC5 media marker was missing'

if [[ "$mode" == --source ]]; then
  printf 'gabbaboy_cgb_mbc5_preflight: mode=source fixture-sha256=%s result=pass\n' "$fixture_digest"
  exit 0
fi

stage=save-directory
save_dir="$scratch_dir/storage"
mkdir -m 700 "$save_dir" || fail_stage 'owner-only save directory was not created'
stage=writer-process
writer_output=$("$consumer" --cgb-mbc5-save-writer "$save_dir" 2>&1) || {
  printf '%s\n' "$writer_output" >&2
  fail_stage 'CGB MBC5 save writer exited unsuccessfully'
}
printf '%s\n' "$writer_output"
grep -Fq 'gabbaboy_source_cgb_mbc5_save_writer: media=gabbaboy-cgb-mbc5-battery-v1 generation=2 payload=exact idempotent=byte-identical result=pass' <<<"$writer_output" ||
  fail_stage 'CGB MBC5 writer marker was missing'
writer_pid=$(sed -n 's/.*pid=\([0-9][0-9]*\).*/\1/p' <<<"$writer_output" | tail -n 1)
[[ -n "$writer_pid" ]] || fail_stage 'CGB MBC5 writer process id was missing'

stage=restorer-process
restorer_output=$("$consumer" --cgb-mbc5-save-restorer "$save_dir/selected.save" 2>&1) || {
  printf '%s\n' "$restorer_output" >&2
  fail_stage 'CGB MBC5 fresh restorer exited unsuccessfully'
}
printf '%s\n' "$restorer_output"
grep -Fq 'gabbaboy_source_cgb_mbc5_save_restorer: imported=1 continuation=2 import-before-advance=pass result=pass' <<<"$restorer_output" ||
  fail_stage 'CGB MBC5 fresh-restorer marker was missing'
restorer_pid=$(sed -n 's/.*pid=\([0-9][0-9]*\).*/\1/p' <<<"$restorer_output" | tail -n 1)
[[ -n "$restorer_pid" && "$restorer_pid" != "$writer_pid" ]] ||
  fail_stage 'writer and restorer did not report distinct process ids'

printf 'gabbaboy_cgb_mbc5_preflight: mode=journey fixture-sha256=%s writer-pid=%s restorer-pid=%s result=pass\n' \
  "$fixture_digest" "$writer_pid" "$restorer_pid"

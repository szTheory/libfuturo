#!/bin/sh
set -eu
# Process-group cleanup needs job control without a terminal. bash provides it;
# dash, Ubuntu's /bin/sh, silently turns it off.
[ -n "${BASH_VERSION:-}" ] || exec bash "$0" "$@"

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
root_dir=$(CDPATH= cd -- "$script_dir/../.." && pwd)
. "$root_dir/scripts/source-worktree-fingerprint.sh"
ctest_result_parser() {
  python3 - "$@" <<'PY'
import json
import re
import sys
import xml.etree.ElementTree as ET

row_pattern = re.compile(
    r"^\s*(\d+)/(\d+)\s+Test\s+#\d+:\s+([A-Za-z0-9_.-]+)"
    r"\s+\.+\s*\*{0,3}\s*(Passed|Failed|Not Run)(?:\s|$)"
)

def parse_rows(text):
    total = None
    rows = {}
    indices = set()
    for line in text.splitlines():
        match = row_pattern.match(line)
        if not match:
            continue
        index, count, name, status = match.groups()
        index, count = int(index), int(count)
        if total is None:
            total = count
        if count != total or name in rows or index in indices:
            raise ValueError("inconsistent or duplicate CTest result row")
        rows[name] = (index, status)
        indices.add(index)
    return total, rows

mode = sys.argv[1]
if mode == "control":
    dotted = "  1/1 Test #1: gabbaboy_installed.cgb_mbc1 ... Passed  0.01 sec\n"
    if parse_rows(dotted) != (1, {"gabbaboy_installed.cgb_mbc1": (1, "Passed")}):
        raise SystemExit("dotted padded Passed row was not parsed exactly")
    for status in ("Failed", "Not Run"):
        sample = (
            "  1/1 Test #1: gabbaboy_installed.cgb_mbc1 ... "
            f"{status}  0.01 sec\n"
        )
        total, rows = parse_rows(sample)
        if total != 1 or rows.get("gabbaboy_installed.cgb_mbc1", (None, None))[1] == "Passed":
            raise SystemExit(f"same-name {status} row was accepted")
    print("gabbaboy_ctest_pass_parser: padded-dotted=passed same-name=failed,not-run rejected result=pass")
    raise SystemExit(0)

_, mode, inventory_path, junit_path, log_path, inventory_names_csv, result_names_csv = sys.argv
inventory_expected = set(inventory_names_csv.split(","))
results_expected = set(result_names_csv.split(","))
with open(inventory_path, encoding="utf-8") as stream:
    inventory = json.load(stream)
all_gabbaboy = [item["name"] for item in inventory.get("tests", [])
                if item.get("name", "").startswith("gabbaboy_installed_")]
if len(all_gabbaboy) != len(set(all_gabbaboy)) or set(all_gabbaboy) != inventory_expected:
    raise SystemExit("installed CTest inventory does not match the exact 41-case GabbaBoy set")

root = ET.parse(junit_path).getroot()
cases = [case.get("name", "") for case in root.iter("testcase")]
if len(cases) != len(set(cases)) or set(cases) != results_expected:
    raise SystemExit("JUnit case names do not match the exact selected installed route")
for suite in [root, *list(root.iter("testsuite"))]:
    if suite.tag in ("testsuite", "testsuites"):
        for attr in ("failures", "errors", "skipped"):
            if int(suite.get(attr, "0")) != 0:
                raise SystemExit(f"JUnit reports nonzero {attr}")

with open(log_path, encoding="utf-8", errors="replace") as stream:
    total, rows = parse_rows(stream.read())
if set(rows) != results_expected or total != len(results_expected):
    raise SystemExit("CTest result rows do not match the exact selected installed route")
if sorted(index for index, _ in rows.values()) != list(range(1, len(results_expected) + 1)):
    raise SystemExit("CTest result row indices are incomplete")
if any(status != "Passed" for _, status in rows.values()):
    raise SystemExit("CTest includes a Failed or Not Run result")
print(f"gabbaboy_ctest_results: inventory={len(inventory_expected)} selected={len(results_expected)} junit=exact log=exact result=pass")
PY
}
preflight_mbc5=0
preflight_cgb_mbc5=0
preflight_cgb_mbc1=0
if [ "${1:-}" = '--preflight-cgb-mbc1' ]; then
  preflight_cgb_mbc1=1
  build_dir=${2:-"$root_dir/build/gabbaboy"}
elif [ "${1:-}" = '--check-ctest-pass-parser' ]; then
  ctest_result_parser control
  exit $?
elif [ "${1:-}" = '--preflight-cgb-mbc5' ]; then
  preflight_cgb_mbc5=1
  build_dir=${2:-"$root_dir/build/gabbaboy"}
elif [ "${1:-}" = '--preflight-mbc5' ]; then
  preflight_mbc5=1
  build_dir=${2:-"$root_dir/build/gabbaboy-v13-phase4"}
else
  build_dir=${1:-}
fi
cmake_bin=$(command -v cmake)
if [ "$preflight_cgb_mbc1" -eq 1 ]; then
  bash "$root_dir/scripts/check-gabbaboy-cgb-mbc1-preflight.sh" --fixture-only
elif [ "$preflight_cgb_mbc5" -eq 1 ]; then
  bash "$root_dir/scripts/check-gabbaboy-cgb-mbc5-preflight.sh" --fixture-only
fi
if { [ "$preflight_mbc5" -eq 1 ] || [ "$preflight_cgb_mbc5" -eq 1 ]; } &&
   [ ! -f "$build_dir/CMakeCache.txt" ]; then
  mkdir -p "$build_dir"
  c_compiler=$(xcrun --find clang)
  osx_sysroot=$(xcrun --show-sdk-path)
  "$cmake_bin" -S "$root_dir" -B "$build_dir" \
    -DCMAKE_BUILD_TYPE=Debug \
    "-DCMAKE_C_COMPILER=$c_compiler" \
    -DCMAKE_OSX_ARCHITECTURES=arm64 \
    "-DCMAKE_OSX_SYSROOT=$osx_sysroot" \
    -DLIBFUTURO_ENABLE_MUHTARI=ON \
    -DLIBFUTURO_ENABLE_GABBABOY=ON
fi
if [ -n "$build_dir" ]; then
  case "$build_dir" in
    /*) ;;
    *) build_dir="$root_dir/$build_dir" ;;
  esac
  if [ -d "$build_dir" ]; then
    build_dir=$(CDPATH= cd -- "$build_dir" && pwd -P)
  fi
fi
if [ -z "$build_dir" ] || [ ! -f "$build_dir/CMakeCache.txt" ]; then
  echo 'gabbaboy relocation: configured source build is required' >&2
  exit 2
fi
case "$(uname -s)/$(uname -m)" in
  Darwin/arm64) ;;
  *) echo "gabbaboy relocation: unsupported native target $(uname -s)/$(uname -m)" >&2; exit 2 ;;
esac
if [ "$preflight_cgb_mbc1" -eq 1 ]; then
  if ! grep -Fqx 'LIBFUTURO_ENABLE_MUHTARI:BOOL=ON' "$build_dir/CMakeCache.txt" ||
     ! grep -Fqx 'LIBFUTURO_MUHTARI_API_REVISION:STRING=7' "$build_dir/CMakeCache.txt" ||
     ! grep -Fqx 'LIBFUTURO_ENABLE_GABBABOY:BOOL=ON' "$build_dir/CMakeCache.txt"; then
    echo 'gabbaboy relocation: CGB MBC1 preflight requires the verified configured build options' >&2
    exit 3
  fi
  bash "$root_dir/scripts/check-gabbaboy-cgb-mbc1-preflight.sh" --source "$build_dir"
elif [ "$preflight_cgb_mbc5" -eq 1 ]; then
  source_preflight_done=0
  if grep -Fqx 'LIBFUTURO_ENABLE_GABBABOY:BOOL=ON' "$build_dir/CMakeCache.txt"; then
    bash "$root_dir/scripts/check-gabbaboy-cgb-mbc5-preflight.sh" \
      --source "$build_dir"
    source_preflight_done=1
  fi
  if ! grep -Fqx 'LIBFUTURO_ENABLE_MUHTARI:BOOL=ON' "$build_dir/CMakeCache.txt" ||
     ! grep -Fqx 'LIBFUTURO_MUHTARI_API_REVISION:STRING=7' "$build_dir/CMakeCache.txt" ||
     ! grep -Fqx 'LIBFUTURO_ENABLE_GABBABOY:BOOL=ON' "$build_dir/CMakeCache.txt"; then
    "$cmake_bin" -S "$root_dir" -B "$build_dir" \
      -DLIBFUTURO_ENABLE_MUHTARI=ON \
      -DLIBFUTURO_MUHTARI_API_REVISION=7 \
      -DLIBFUTURO_ENABLE_GABBABOY=ON
    source_preflight_done=0
  fi
  if [ "$source_preflight_done" -eq 0 ]; then
    bash "$root_dir/scripts/check-gabbaboy-cgb-mbc5-preflight.sh" \
      --source "$build_dir"
  fi
fi
if [ "$preflight_mbc5" -eq 1 ] || [ "$preflight_cgb_mbc5" -eq 1 ] || [ "$preflight_cgb_mbc1" -eq 1 ]; then
  source_consumer_build_makefile="$build_dir/CMakeFiles/gabbaboy_source_consumer.dir/build.make"
  source_consumer_object='CMakeFiles/gabbaboy_source_consumer.dir/tests/installed-consumer/gabbaboy_session.c.o'
  if [ -f "$source_consumer_build_makefile" ] && command -v make >/dev/null 2>&1; then
    make -C "$build_dir" \
      -f CMakeFiles/gabbaboy_source_consumer.dir/build.make \
      "$source_consumer_object"
  fi
  "$cmake_bin" --build "$build_dir" --target gabbaboy_source_consumer --parallel 2
fi
for expected in \
  'LIBFUTURO_ENABLE_GABBABOY:BOOL=ON' \
  'LIBFUTURO_GABBABOY_CONFIGURED_VERSION:INTERNAL=0.5.0' \
  'LIBFUTURO_GABBABOY_CONFIGURED_SOURCE_REVISION:INTERNAL=c2a32389046334deaa2b3004b0bf1e2268777510' \
  'LIBFUTURO_ENABLE_MUHTARI:BOOL=ON' \
  'LIBFUTURO_MUHTARI_CONFIGURED_API_REVISION:INTERNAL=7' \
  'LIBFUTURO_MUHTARI_CONFIGURED_VERSION:INTERNAL=0.10.0' \
  'LIBFUTURO_MUHTARI_CONFIGURED_SOURCE_REVISION:INTERNAL=d5fd241e3f4d701d73867cc2e465c56a6fe6793d'; do
  if ! grep -Fqx "$expected" "$build_dir/CMakeCache.txt"; then
    echo "gabbaboy relocation: build identity mismatch: $expected" >&2
    exit 3
  fi
done

gabbaboy_source=$(sed -n 's/^GabbaBoy_SOURCE_DIR:STATIC=//p' \
  "$build_dir/CMakeCache.txt")
if [ -z "$gabbaboy_source" ] || [ ! -d "$gabbaboy_source" ]; then
  echo 'gabbaboy relocation: acquired source path is unavailable' >&2
  exit 3
fi
core_origin=$(git -C "$gabbaboy_source" remote get-url origin)
core_revision=$(git -C "$gabbaboy_source" rev-parse HEAD)
core_status=$(git -C "$gabbaboy_source" status --porcelain=v1 --untracked-files=all)
if [ "$core_origin" != 'https://github.com/szTheory/gabbaboy.git' ] ||
   [ "$core_revision" != 'c2a32389046334deaa2b3004b0bf1e2268777510' ] ||
   [ -n "$core_status" ]; then
  echo 'gabbaboy relocation: acquired GabbaBoy source identity is not exact and clean' >&2
  exit 3
fi

source_commit=$(git -C "$root_dir" rev-parse HEAD)
source_worktree=$(source_worktree_fingerprint "$root_dir")
expected_source_commit=${LIBFUTURO_EXPECTED_SOURCE_COMMIT:-$source_commit}
expected_source_worktree=${LIBFUTURO_EXPECTED_SOURCE_FINGERPRINT:-$source_worktree}
if [ "$source_commit" != "$expected_source_commit" ] ||
   [ "$source_worktree" != "$expected_source_worktree" ]; then
  echo 'gabbaboy relocation: LibFuturo source identity differs from the captured build inputs' >&2
  exit 3
fi

umask 077
scratch=$(mktemp -d /private/tmp/libfuturo-gabbaboy-relocate.XXXXXXXX)
run_id=$(basename "$scratch")
stage_prefix="$scratch/stage-prefix"
moved_prefix="$scratch/moved prefix"
consumer_source="$scratch/consumer-source"
consumer_build="$scratch/consumer-build"
ambient_prefix="$scratch/ambient"
report_tmp="$scratch/relocation-report.txt"
evidence_root="$build_dir/relocation-reports/$run_id"

ROOT_DIR=$root_dir
BUILD_DIR=$build_dir
SCRATCH=$scratch
STAGE_ROOT="$scratch/absent-isolation-stage"
REPORT_TMP=$report_tmp
HELPER_PID=
. "$root_dir/scripts/process-tree-cleanup.sh"
. "$script_dir/relocate-bounded-stage.sh"

SANDBOX_EXEC=$(command -v sandbox-exec || true)
SANDBOX_PROFILE="$scratch/gabbaboy-isolation.sb"
if [ -z "$SANDBOX_EXEC" ]; then
  echo 'gabbaboy relocation: per-process sandbox-exec is required for path isolation' >&2
  exit 4
fi
printf '(version 1)\n(allow default)\n(deny file-read* (subpath "%s"))\n(deny file-write* (subpath "%s"))\n(deny file-read* (subpath "%s"))\n(deny file-write* (subpath "%s"))\n(deny file-read* (subpath "%s"))\n(deny file-write* (subpath "%s"))\n' \
  "$ROOT_DIR" "$ROOT_DIR" "$BUILD_DIR" "$BUILD_DIR" \
  "$stage_prefix" "$stage_prefix" > "$SANDBOX_PROFILE"

# Override the legacy helper's chmod-based implementation. The downstream
# process and its children inherit this deny profile; checkout/build modes are
# never changed during this route.
run_isolated_stage() {
  stage_name=$1
  timeout_limit=$2
  shift 2
  for path in "$ROOT_DIR/CMakeLists.txt" "$BUILD_DIR/CMakeCache.txt" \
      "$stage_prefix/.libfuturo-stage-denial-probe"; do
    if ! /bin/cat "$path" >/dev/null 2>&1; then
      echo "gabbaboy relocation: $stage_name outside-policy read failed for $path" >&2
      return 1
    fi
  done
  if [ "$(/bin/cat "$stage_prefix/.libfuturo-stage-denial-probe")" != \
      'libfuturo staging denial probe' ]; then
    echo "gabbaboy relocation: $stage_name staging probe content changed" >&2
    return 1
  fi
  if ! "$SANDBOX_EXEC" -f "$SANDBOX_PROFILE" /bin/sh -c '
      for path in "$1/CMakeLists.txt" "$2/CMakeCache.txt" "$3"; do
        if /bin/cat "$path" >/dev/null 2>&1; then
          printf "isolated process can still read %s\\n" "$path" >&2
          exit 1
        fi
      done
    ' probe "$ROOT_DIR" "$BUILD_DIR" \
      "$stage_prefix/.libfuturo-stage-denial-probe"; then
    echo "gabbaboy relocation: $stage_name isolation probe did not block checkout/build/staging reads" >&2
    return 1
  fi
  if run_bounded "$stage_name" "$timeout_limit" \
      "$SANDBOX_EXEC" -f "$SANDBOX_PROFILE" "$@"; then
    stage_status=0
  else
    stage_status=$?
  fi
  [ "$stage_status" -eq 0 ] || return "$stage_status"
  printf 'isolation_stage=%s checked_paths=checkout,build,staging outside_read=passed,passed,passed child_read=denied,denied,denied availability=unavailable,unavailable,unavailable result=passed\n' \
    "$stage_name" >> "$REPORT_TMP"
}
cleanup() {
  status=$?
  trap - EXIT HUP INT TERM
  if [ -n "$HELPER_PID" ]; then
    kill -TERM "$HELPER_PID" 2>/dev/null || true
    wait "$HELPER_PID" 2>/dev/null || true
  fi
  if [ "$status" -eq 0 ]; then
    rm -rf -- "$scratch"
  else
    printf 'gabbaboy relocation: diagnostic scratch retained at %s\n' "$scratch" >&2
  fi
  exit "$status"
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

cmake_bin=$(command -v cmake)
ctest_bin=$(command -v ctest)
c_compiler=$(sed -n 's/^CMAKE_C_COMPILER:[^=]*=//p' \
  "$build_dir/CMakeCache.txt" | head -n 1)
if [ -z "$c_compiler" ]; then
  echo 'gabbaboy relocation: configured C compiler is unavailable' >&2
  exit 3
fi
osx_architectures=$(sed -n 's/^CMAKE_OSX_ARCHITECTURES:[^=]*=//p' \
  "$build_dir/CMakeCache.txt" | head -n 1)
osx_sysroot=$(sed -n 's/^CMAKE_OSX_SYSROOT:[^=]*=//p' \
  "$build_dir/CMakeCache.txt" | head -n 1)
osx_deployment_target=$(sed -n 's/^CMAKE_OSX_DEPLOYMENT_TARGET:[^=]*=//p' \
  "$build_dir/CMakeCache.txt" | head -n 1)
cogmaster_enabled=$(sed -n 's/^LIBFUTURO_ENABLE_COGMASTER:BOOL=//p' \
  "$build_dir/CMakeCache.txt")
genewhip_enabled=$(sed -n 's/^LIBFUTURO_ENABLE_GENEWHIP:BOOL=//p' \
  "$build_dir/CMakeCache.txt")
compiler_version=$("$c_compiler" --version | head -n 1)
for cache_key in CMAKE_TOOLCHAIN_FILE CMAKE_C_COMPILER_TARGET \
    CMAKE_CROSSCOMPILING_EMULATOR; do
  if grep -Eq "^${cache_key}:[^=]+=.+$" "$build_dir/CMakeCache.txt"; then
    echo "gabbaboy relocation: native route rejects nonempty $cache_key" >&2
    exit 3
  fi
done
if [ -n "$osx_sysroot" ]; then
  sdk_path=$osx_sysroot
  sdk_version=explicit-sysroot
else
  sdk_path=$(xcrun --show-sdk-path)
  sdk_version=$(xcrun --show-sdk-version)
fi

mkdir -p "$stage_prefix" "$consumer_source" \
  "$ambient_prefix/lib/cmake/libfuturo" \
  "$ambient_prefix/lib/cmake/nesturbator" \
  "$ambient_prefix/lib/cmake/GabbaBoy"
printf '%s\n' 'message(FATAL_ERROR "ambient libfuturo package selected")' \
  > "$ambient_prefix/lib/cmake/libfuturo/libfuturoConfig.cmake"
printf '%s\n' 'message(FATAL_ERROR "ambient Nesturbator package selected")' \
  > "$ambient_prefix/lib/cmake/nesturbator/nesturbatorConfig.cmake"
printf '%s\n' 'message(FATAL_ERROR "ambient GabbaBoy package selected")' \
  > "$ambient_prefix/lib/cmake/GabbaBoy/GabbaBoyConfig.cmake"

run_bounded package-install 120 "$cmake_bin" --install "$build_dir" \
  --prefix "$stage_prefix"
for artifact in \
    "$stage_prefix/lib/liblibfuturo.a" \
    "$stage_prefix/lib/libgabbaboy_core.a" \
    "$stage_prefix/include/libfuturo/libfuturo.h" \
    "$stage_prefix/include/gabbaboy/gabbaboy.h" \
    "$stage_prefix/share/licenses/gabbaboy/LICENSE" \
    "$stage_prefix/share/licenses/gabbaboy/THIRD_PARTY_NOTICES.md"; do
  if [ ! -f "$artifact" ]; then
    echo "gabbaboy relocation: required installed artifact is missing: $artifact" >&2
    exit 4
  fi
done
if [ -e "$stage_prefix/bin/gabbaboy-runner" ] ||
   [ -e "$stage_prefix/share/gabbaboy" ]; then
  echo 'gabbaboy relocation: upstream runner/demo artifacts leaked into the SDK' >&2
  exit 4
fi
mv "$stage_prefix" "$moved_prefix"
mkdir -p "$stage_prefix"
printf '%s\n' 'libfuturo staging denial probe' \
  > "$stage_prefix/.libfuturo-stage-denial-probe"
if [ "$(/bin/cat "$stage_prefix/.libfuturo-stage-denial-probe")" != \
    'libfuturo staging denial probe' ]; then
  echo 'gabbaboy relocation: staging denial sentinel is not readable outside policy' >&2
  exit 4
fi

for file in CMakeLists.txt gabbaboy_session.c gabbaboy_fixture.h \
    gabbaboy_oracle.h gabbaboy_mbc5_fixture.h \
    gabbaboy_mbc5_oracle.h gabbaboy_cgb_mbc5_fixture.h \
    gabbaboy_cgb_mbc5_oracle.h gabbaboy_cgb_mbc1_fixture.h \
    gabbaboy_cgb_mbc1_oracle.h gabbaboy_cgb_mbc1_fixture_check.c \
    nesturbator_save_fixture.h; do
  cp "$script_dir/$file" "$consumer_source/$file"
done
for supervisor in ExpectGabbaBoySnapshotFailure.cmake \
    ExpectGabbaBoySnapshotSaveRestart.cmake \
    ExpectGabbaBoySaveRestart.cmake; do
  cp "$root_dir/cmake/$supervisor" "$consumer_source/$supervisor"
done
for required_header in gabbaboy_fixture.h gabbaboy_oracle.h \
    gabbaboy_mbc5_fixture.h gabbaboy_mbc5_oracle.h \
    gabbaboy_cgb_mbc5_fixture.h gabbaboy_cgb_mbc5_oracle.h \
    gabbaboy_cgb_mbc1_fixture.h gabbaboy_cgb_mbc1_oracle.h \
    gabbaboy_cgb_mbc1_fixture_check.c \
    nesturbator_save_fixture.h ExpectGabbaBoySnapshotFailure.cmake \
    ExpectGabbaBoySnapshotSaveRestart.cmake ExpectGabbaBoySaveRestart.cmake; do
  if [ ! -s "$consumer_source/$required_header" ]; then
    echo "gabbaboy relocation: staged consumer source is missing $required_header" >&2
    exit 4
  fi
done
cp "$root_dir/cmake/ExpectGabbaBoyOracleFailure.cmake" \
  "$consumer_source/ExpectGabbaBoyOracleFailure.cmake"
cp "$root_dir/LICENSE" "$consumer_source/fixture-license.txt"
staged_consumer_preflight_log="$scratch/staged-consumer-preflight.log"
if [ -n "$osx_architectures" ]; then
  if ! "$c_compiler" -fsyntax-only -std=c17 -Wall -Wextra -Wpedantic \
      -Wconversion -Wshadow -UNDEBUG -arch "$osx_architectures" \
      -isysroot "$sdk_path" -I "$moved_prefix/include" \
      -I "$consumer_source" \
      "-DLIBFUTURO_GABBABOY_SOURCE_REVISION=\"$core_revision\"" \
      "$consumer_source/gabbaboy_session.c" \
      > "$staged_consumer_preflight_log" 2>&1; then
    cat "$staged_consumer_preflight_log" >&2
    echo 'gabbaboy relocation: staged consumer preflight failed against installed public headers' >&2
    exit 4
  fi
else
  if ! "$c_compiler" -fsyntax-only -std=c17 -Wall -Wextra -Wpedantic \
      -Wconversion -Wshadow -UNDEBUG -isysroot "$sdk_path" \
      -I "$moved_prefix/include" -I "$consumer_source" \
      "-DLIBFUTURO_GABBABOY_SOURCE_REVISION=\"$core_revision\"" \
      "$consumer_source/gabbaboy_session.c" \
      > "$staged_consumer_preflight_log" 2>&1; then
    cat "$staged_consumer_preflight_log" >&2
    echo 'gabbaboy relocation: staged consumer preflight failed against installed public headers' >&2
    exit 4
  fi
fi
if [ ! -f "$staged_consumer_preflight_log" ]; then
  echo 'gabbaboy relocation: staged consumer preflight failed against installed public headers' >&2
  exit 4
fi
cgb_mbc5_fixture_builder_sha=$(shasum -a 256 \
  "$consumer_source/gabbaboy_cgb_mbc5_fixture.h" | awk '{print $1}')
cgb_mbc5_oracle_sha=$(shasum -a 256 \
  "$consumer_source/gabbaboy_cgb_mbc5_oracle.h" | awk '{print $1}')
cgb_mbc1_fixture_builder_sha=$(shasum -a 256 \
  "$consumer_source/gabbaboy_cgb_mbc1_fixture.h" | awk '{print $1}')
cgb_mbc1_oracle_sha=$(shasum -a 256 \
  "$consumer_source/gabbaboy_cgb_mbc1_oracle.h" | awk '{print $1}')
cgb_mbc1_fixture_check_sha=$(shasum -a 256 \
  "$consumer_source/gabbaboy_cgb_mbc1_fixture_check.c" | awk '{print $1}')
cgb_mbc1_fixture_builder_source_sha=$(shasum -a 256 \
  "$script_dir/gabbaboy_cgb_mbc1_fixture.h" | awk '{print $1}')
cgb_mbc1_oracle_source_sha=$(shasum -a 256 \
  "$script_dir/gabbaboy_cgb_mbc1_oracle.h" | awk '{print $1}')
cgb_mbc1_fixture_check_source_sha=$(shasum -a 256 \
  "$script_dir/gabbaboy_cgb_mbc1_fixture_check.c" | awk '{print $1}')
cgb_mbc5_fixture_check_sha=$(shasum -a 256 \
  "$script_dir/gabbaboy_cgb_mbc5_fixture_check.c" | awk '{print $1}')
fixture_provenance_sha=$(shasum -a 256 "$consumer_source/gabbaboy_fixture.h" | awk '{print $1}')
mbc5_fixture_provenance_sha=$(shasum -a 256 "$consumer_source/gabbaboy_mbc5_fixture.h" | awk '{print $1}')
fixture_license_sha=$(shasum -a 256 "$consumer_source/fixture-license.txt" | awk '{print $1}')
if [ "$fixture_provenance_sha" != "$(shasum -a 256 "$script_dir/gabbaboy_fixture.h" | awk '{print $1}')" ] ||
   [ "$mbc5_fixture_provenance_sha" != "$(shasum -a 256 "$script_dir/gabbaboy_mbc5_fixture.h" | awk '{print $1}')" ] ||
   [ "$cgb_mbc1_fixture_builder_sha" != "$cgb_mbc1_fixture_builder_source_sha" ] ||
   [ "$cgb_mbc1_oracle_sha" != "$cgb_mbc1_oracle_source_sha" ] ||
   [ "$cgb_mbc1_fixture_check_sha" != "$cgb_mbc1_fixture_check_source_sha" ] ||
   [ "$fixture_license_sha" != "$(shasum -a 256 "$root_dir/LICENSE" | awk '{print $1}')" ]; then
  echo 'gabbaboy relocation: staged fixture provenance or license identity changed' >&2
  exit 4
fi

cat > "$scratch/fixture-emitter.c" <<'C'
#include <stdio.h>
#include <stdint.h>
#include "gabbaboy_fixture.h"
#include "gabbaboy_cgb_mbc5_fixture.h"
#include "gabbaboy_cgb_mbc1_fixture.h"

int main(int argc, char **argv) {
  uint8_t image[LF_GABBABOY_FIXTURE_ROM_BYTES];
  if (argc != 5) return 2;
  size_t bytes = lf_build_gabbaboy_fixture(image, sizeof(image));
  if (bytes != sizeof(image)) return 2;
  FILE *output = fopen(argv[1], "wb");
  if (output == NULL) return 3;
  size_t written = fwrite(image, 1U, bytes, output);
  int close_status = fclose(output);
  if (written != bytes || close_status != 0) return 4;
  bytes = lf_build_gabbaboy_cgb_fixture(image, sizeof(image));
  if (bytes != sizeof(image)) return 2;
  output = fopen(argv[2], "wb");
  if (output == NULL) return 3;
  written = fwrite(image, 1U, bytes, output);
  close_status = fclose(output);
  if (written != bytes || close_status != 0) return 4;
  bytes = lf_build_gabbaboy_cgb_mbc5_fixture(image, sizeof(image));
  if (bytes != sizeof(image)) return 2;
  output = fopen(argv[3], "wb");
  if (output == NULL) return 3;
  written = fwrite(image, 1U, bytes, output);
  close_status = fclose(output);
  if (written != bytes || close_status != 0) return 4;
  bytes = lf_build_gabbaboy_cgb_mbc1_fixture(image, sizeof(image));
  if (bytes != sizeof(image)) return 2;
  output = fopen(argv[4], "wb");
  if (output == NULL) return 3;
  written = fwrite(image, 1U, bytes, output);
  close_status = fclose(output);
  return written == bytes && close_status == 0 ? 0 : 4;
}
C
if [ -n "$osx_architectures" ]; then
  run_bounded fixture-generator-build 30 "$c_compiler" -std=c17 -Wall -Wextra \
    -Werror -arch "$osx_architectures" -isysroot "$sdk_path" \
    -I "$consumer_source" "$scratch/fixture-emitter.c" \
    -o "$scratch/fixture-emitter"
else
  run_bounded fixture-generator-build 30 "$c_compiler" -std=c17 -Wall -Wextra \
  -Werror -isysroot "$sdk_path" -I "$consumer_source" \
    "$scratch/fixture-emitter.c" -o "$scratch/fixture-emitter"
fi
run_bounded fixture-generator 15 "$scratch/fixture-emitter" \
  "$scratch/base-diagnostic.gb" "$scratch/cgb-color-input.gb" \
  "$scratch/cgb-mbc5-battery.gb" "$scratch/cgb-mbc1-battery.gb"
if [ -n "$osx_architectures" ]; then
  run_bounded cgb-mbc1-checker-build 30 "$c_compiler" -std=c17 -Wall -Wextra \
    -Werror -arch "$osx_architectures" -isysroot "$sdk_path" \
    -I "$consumer_source" "$consumer_source/gabbaboy_cgb_mbc1_fixture_check.c" \
    -o "$scratch/cgb-mbc1-checker"
else
  run_bounded cgb-mbc1-checker-build 30 "$c_compiler" -std=c17 -Wall -Wextra \
    -Werror -isysroot "$sdk_path" -I "$consumer_source" \
    "$consumer_source/gabbaboy_cgb_mbc1_fixture_check.c" \
    -o "$scratch/cgb-mbc1-checker"
fi
run_bounded cgb-mbc1-checker 15 "$scratch/cgb-mbc1-checker" \
  "$scratch/cgb-mbc1-checker.gb"
cgb_mbc1_checker_fixture_sha=$(shasum -a 256 \
  "$scratch/cgb-mbc1-checker.gb" | awk '{print $1}')
cgb_mbc1_fixture_sha=$(shasum -a 256 \
  "$scratch/cgb-mbc1-battery.gb" | awk '{print $1}')
if [ "$cgb_mbc1_checker_fixture_sha" != "$cgb_mbc1_fixture_sha" ]; then
  echo 'gabbaboy relocation: staged CGB MBC1 checker bytes differ from staged fixture builder' >&2
  exit 4
fi
fixture_bytes=$(wc -c < "$scratch/base-diagnostic.gb" | tr -d ' ')
fixture_sha=$(shasum -a 256 "$scratch/base-diagnostic.gb" | awk '{print $1}')
cgb_fixture_bytes=$(wc -c < "$scratch/cgb-color-input.gb" | tr -d ' ')
cgb_fixture_sha=$(shasum -a 256 "$scratch/cgb-color-input.gb" | awk '{print $1}')
cgb_mbc5_fixture_bytes=$(wc -c < "$scratch/cgb-mbc5-battery.gb" | tr -d ' ')
cgb_mbc5_fixture_sha=$(shasum -a 256 "$scratch/cgb-mbc5-battery.gb" | awk '{print $1}')
cgb_mbc1_fixture_bytes=$(wc -c < "$scratch/cgb-mbc1-battery.gb" | tr -d ' ')
cgb_mbc1_fixture_sha=$(shasum -a 256 "$scratch/cgb-mbc1-battery.gb" | awk '{print $1}')
if [ "$fixture_bytes" != 32768 ] ||
   [ "$fixture_sha" != 50ba02df4b36f99ace5dd1d3201110560b26e9e10b89d796300162103b46f4db ] ||
   [ "$cgb_fixture_bytes" != 32768 ] ||
   [ "$cgb_fixture_sha" != ed9bb56b9b761a48de26f7bd52d53401de28f35d3bcb894d6168ce919857c4ac ] ||
   [ "$cgb_mbc5_fixture_bytes" != 32768 ] ||
   [ "$cgb_mbc5_fixture_sha" != 0ae72990f785d63a4f7723edcf6c7c3833c7ffb2c4d1cf72a60c75a393537808 ] ||
   [ "$cgb_mbc1_fixture_bytes" != 32768 ] ||
   [ "$cgb_mbc1_fixture_sha" != 650f7d8d7782862ea07db1bcdf0c4c48ca72c096051af3d8ef51f266473d4fc2 ]; then
  echo 'gabbaboy relocation: generated base fixture identity differs from its recorded bytes/digest' >&2
  exit 4
fi

cat > "$scratch/downstream-stage.sh" <<'SH'
#!/bin/sh
set -eu
cmake_bin=$1; ctest_bin=$2; consumer_source=$3; consumer_build=$4
moved_prefix=$5; ambient_prefix=$6; c_compiler=$7
osx_architectures=$8; osx_sysroot=$9; deployment_target=${10}
route_mode=${11}
cogmaster_enabled=${12}; genewhip_enabled=${13}
"$cmake_bin" -S "$consumer_source" -B "$consumer_build" \
  -DEXPECTED_MUHTARI_ENABLED=ON \
  -DEXPECTED_MUHTARI_API_REVISION=7 \
  -DEXPECTED_MUHTARI_VERSION=0.10.0 \
  -DEXPECTED_MUHTARI_SOURCE_REVISION=d5fd241e3f4d701d73867cc2e465c56a6fe6793d \
  -DEXPECTED_GABBABOY_ENABLED=ON \
  -DEXPECTED_GABBABOY_VERSION=0.5.0 \
  -DEXPECTED_GABBABOY_SOURCE_REVISION=c2a32389046334deaa2b3004b0bf1e2268777510 \
  "-DEXPECTED_COGMASTER_ENABLED=$cogmaster_enabled" \
  "-DEXPECTED_GENEWHIP_ENABLED=$genewhip_enabled" \
  -DLIBFUTURO_CONSUMER_GABBABOY_ONLY=ON \
  "-DEXPECTED_INSTALL_PREFIX=$moved_prefix" \
  "-DLIBFUTURO_FOREIGN_GABBABOY_DIR=$ambient_prefix/lib/cmake/GabbaBoy" \
  "-DCMAKE_PREFIX_PATH=$ambient_prefix" \
  -DCMAKE_FIND_USE_PACKAGE_REGISTRY=FALSE \
  -DCMAKE_BUILD_TYPE=Debug \
  "-DCMAKE_C_COMPILER=$c_compiler" \
  "-DCMAKE_OSX_ARCHITECTURES=$osx_architectures" \
  "-DCMAKE_OSX_SYSROOT=$osx_sysroot" \
  "-DCMAKE_OSX_DEPLOYMENT_TARGET=$deployment_target" \
  > "$consumer_build.configure.log" 2>&1
"$cmake_bin" --build "$consumer_build" \
  --target gabbaboy_installed_consumer_objects \
  --parallel 2 > "$consumer_build.object-preflight.log" 2>&1
installed_consumer_object="$consumer_build/CMakeFiles/gabbaboy_installed_consumer_objects.dir/gabbaboy_session.c.o"
if [ ! -s "$installed_consumer_object" ]; then
  echo 'gabbaboy relocation: installed consumer object preflight did not produce its object' >&2
  exit 6
fi
printf 'gabbaboy_installed_object_preflight: object=%s result=pass\n' \
  "$installed_consumer_object"
"$cmake_bin" --build "$consumer_build" \
  --target gabbaboy_installed_consumer gabbaboy_installed_link_check \
  --parallel 2 >> "$consumer_build.build.log" 2>&1
consumer_before_sha=$(shasum -a 256 \
  "$consumer_build/gabbaboy_installed_consumer" | awk '{print $1}')
"$ctest_bin" --test-dir "$consumer_build" \
  --show-only=json-v1 > "$consumer_build.ctest.inventory.json"
if [ "$route_mode" = preflight-mbc5 ]; then
  test_regex='^gabbaboy_installed_mbc5_(media|save_restart)$'
elif [ "$route_mode" = preflight-cgb-mbc5 ]; then
  test_regex='^gabbaboy_installed_cgb_mbc5_'
elif [ "$route_mode" = preflight-cgb-mbc1 ]; then
  test_regex='^gabbaboy_installed_cgb_mbc1_'
else
  test_regex='^gabbaboy_installed_'
fi
"$ctest_bin" --test-dir "$consumer_build" \
  -R "$test_regex" --verbose --output-on-failure \
  --output-junit "$consumer_build.ctest.junit.xml" \
  > "$consumer_build.ctest.log" 2>&1
consumer_after_sha=$(shasum -a 256 \
  "$consumer_build/gabbaboy_installed_consumer" | awk '{print $1}')
if [ "$consumer_before_sha" != "$consumer_after_sha" ]; then
  echo 'gabbaboy relocation: installed consumer executable changed during its test route' >&2
  exit 6
fi
printf 'format=libfuturo-gabbaboy-ctest-process-v1\nexit_status=0\nsignal=none\ntimed_out=no\ngabbaboy_installed_consumer_before_sha256=sha256:%s\ngabbaboy_installed_consumer_after_sha256=sha256:%s\n' \
  "$consumer_before_sha" "$consumer_after_sha" \
  > "$consumer_build.ctest-process-facts.txt"
SH

current_source_commit=$(git -C "$root_dir" rev-parse HEAD)
current_source_worktree=$(source_worktree_fingerprint "$root_dir")
if [ "$current_source_commit" != "$expected_source_commit" ] ||
   [ "$current_source_worktree" != "$expected_source_worktree" ]; then
  echo 'gabbaboy relocation: LibFuturo source changed during package qualification' >&2
  exit 5
fi
source_commit=$expected_source_commit
source_worktree=$expected_source_worktree
core_archive_sha=$(shasum -a 256 "$moved_prefix/lib/libgabbaboy_core.a" | awk '{print $1}')
libfuturo_archive_sha=$(shasum -a 256 "$moved_prefix/lib/liblibfuturo.a" | awk '{print $1}')
printf 'format=libfuturo-gabbaboy-installed-route-v1\nrun_id=%s\n' \
  "$run_id" > "$report_tmp"
printf 'source_commit=%s\nsource_worktree_fingerprint=sha256:%s\n' \
  "$source_commit" "$source_worktree" >> "$report_tmp"
printf 'core_origin=%s\ncore_version=0.5.0\ncore_revision=%s\n' \
  "$core_origin" "$core_revision" >> "$report_tmp"
printf 'profile=gabbaboy-dmg-v1\nconfiguration=gabbaboy-dmg-default\n' \
  >> "$report_tmp"
printf 'fixture_bytes=%s\nfixture_sha256=sha256:%s\n' \
  "$fixture_bytes" "$fixture_sha" >> "$report_tmp"
printf 'cgb_profile=gabbaboy-cgb-v1\ncgb_configuration=gabbaboy-cgb-default\n' \
  >> "$report_tmp"
printf 'cgb_fixture_bytes=32768\ncgb_fixture_sha256=sha256:ed9bb56b9b761a48de26f7bd52d53401de28f35d3bcb894d6168ce919857c4ac\n' \
  >> "$report_tmp"
printf 'cgb_mbc5_api_revision=1\ncgb_mbc5_behavior_revision=3\ncgb_mbc5_profile=gabbaboy-cgb-v1\ncgb_mbc5_configuration=gabbaboy-cgb-default\n' \
  >> "$report_tmp"
printf 'cgb_mbc5_fixture_bytes=%s\ncgb_mbc5_fixture_sha256=sha256:%s\ncgb_mbc5_fixture_ref=tests/installed-consumer/gabbaboy_cgb_mbc5_fixture.h\n' \
  "$cgb_mbc5_fixture_bytes" "$cgb_mbc5_fixture_sha" >> "$report_tmp"
printf 'cgb_mbc5_fixture_builder_ref=tests/installed-consumer/gabbaboy_cgb_mbc5_fixture.h\ncgb_mbc5_fixture_builder_sha256=sha256:%s\ncgb_mbc5_fixture_check_ref=tests/installed-consumer/gabbaboy_cgb_mbc5_fixture_check.c\ncgb_mbc5_fixture_check_sha256=sha256:%s\n' \
  "$cgb_mbc5_fixture_builder_sha" "$cgb_mbc5_fixture_check_sha" \
  >> "$report_tmp"
printf 'cgb_mbc5_oracle_ref=tests/installed-consumer/gabbaboy_cgb_mbc5_oracle.h\ncgb_mbc5_oracle_sha256=sha256:%s\ncgb_mbc5_media_identity=gabbaboy-cgb-mbc5-battery-v1\ncgb_mbc5_media_extent=8192\n' \
  "$cgb_mbc5_oracle_sha" >> "$report_tmp"
printf 'cgb_mbc1_api_revision=1\ncgb_mbc1_behavior_revision=3\ncgb_mbc1_profile=gabbaboy-cgb-v1\ncgb_mbc1_configuration=gabbaboy-cgb-default\ncgb_mbc1_fixture_bytes=%s\ncgb_mbc1_fixture_sha256=sha256:%s\ncgb_mbc1_fixture_ref=tests/installed-consumer/gabbaboy_cgb_mbc1_fixture.h\ncgb_mbc1_fixture_builder_ref=tests/installed-consumer/gabbaboy_cgb_mbc1_fixture.h\ncgb_mbc1_fixture_builder_sha256=sha256:%s\ncgb_mbc1_fixture_check_ref=tests/installed-consumer/gabbaboy_cgb_mbc1_fixture_check.c\ncgb_mbc1_fixture_check_sha256=sha256:%s\ncgb_mbc1_oracle_ref=tests/installed-consumer/gabbaboy_cgb_mbc1_oracle.h\ncgb_mbc1_oracle_sha256=sha256:%s\ncgb_mbc1_media_identity=gabbaboy-cgb-mbc1-battery-v1\ncgb_mbc1_media_extent=8192\n' \
  "$cgb_mbc1_fixture_bytes" "$cgb_mbc1_fixture_sha" \
  "$cgb_mbc1_fixture_builder_sha" "$cgb_mbc1_fixture_check_sha" \
  "$cgb_mbc1_oracle_sha" >> "$report_tmp"
printf 'compatibility_fixture_bytes=32768\ncompatibility_fixture_sha256=sha256:50ba02df4b36f99ace5dd1d3201110560b26e9e10b89d796300162103b46f4db\n' \
  >> "$report_tmp"
printf 'battery_fixture_bytes=32768\nbattery_fixture_sha256=sha256:6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a\n' \
  >> "$report_tmp"
printf 'mbc5_fixture_bytes=32768\nmbc5_fixture_sha256=sha256:912d7a478e61814fee8badcb1429ad2df1c52d8b052bfc2249a81de3501ef197\n' \
  >> "$report_tmp"
printf 'mbc5_fixture_provenance_ref=tests/installed-consumer/gabbaboy_mbc5_fixture.h\nmbc5_fixture_provenance_sha256=sha256:%s\n' \
  "$mbc5_fixture_provenance_sha" >> "$report_tmp"
printf 'fixture_license=Apache-2.0\nfixture_license_sha256=sha256:%s\n' \
  "$fixture_license_sha" >> "$report_tmp"
printf 'battery_media_identity=mbc1-battery-ram-v1\nbattery_media_extent=8192\ndmg_api_revision=1\ndmg_behavior_revision=4\n' \
  >> "$report_tmp"
printf 'battery_media_marker=gabbaboy_source_battery_media: extent=8192 checkpoints=erased,0,1,restore-1,2 result=pass\n' \
  >> "$report_tmp"
printf 'battery_media_refusal_marker=gabbaboy_source_battery_refusals: copy=0,8191,8192,8193 import=identity,extent,generation,advance replacement=loaded,unloaded,topology,content result=pass\n' \
  >> "$report_tmp"
printf 'battery_restart_marker=gabbaboy_source_save_restart: fixture-digest=sha256:6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass\n' \
  >> "$report_tmp"
printf 'battery_envelope_refusal_marker=gabbaboy_source_save_envelope_refusals: mutations=magic,version,truncated,trailing,size-overflow,payload-digest,content,profile,configuration,media,extent=0,8191,8193 imports=zero selected=exact native=identity,extent continuation=pass result=pass\n' \
  >> "$report_tmp"
printf 'battery_failure_recovery_marker=gabbaboy_source_save_failure_writer: prefix-write=failed-before-rename previous-envelope=exact previous-ack=exact stage-cleanup=pass result=pass\n' \
  >> "$report_tmp"
printf 'battery_fresh_recovery_marker=gabbaboy_source_save_recovery: fresh-restorer=imported-byte-1,continuation-2 import-before-advance=pass result=pass\n' \
  >> "$report_tmp"
printf 'battery_oracle_marker=gabbaboy_installed_battery_oracle_controls: route=installed wrong=progress,tail,identity ordinary-mismatch=1\n' \
  >> "$report_tmp"
printf 'mbc5_media_identity=gabbaboy-dmg-mbc5-battery-v1\nmbc5_media_extent=8192\n' \
  >> "$report_tmp"
printf 'mbc5_media_marker=gabbaboy_source_mbc5_media: identity=gabbaboy-dmg-mbc5-battery-v1 extent=8192 generation=0,1,2 import=changed+1 result=pass\n' \
  >> "$report_tmp"
printf 'mbc5_refusal_marker=gabbaboy_source_mbc5_refusals: copy=0,8191,8192,8193 import=identity,extent,advance preservation=pass\n' \
  >> "$report_tmp"
printf 'mbc5_restart_marker=gabbaboy_source_mbc5_save_restart_result: fixture-digest=sha256:912d7a478e61814fee8badcb1429ad2df1c52d8b052bfc2249a81de3501ef197 writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass\n' \
  >> "$report_tmp"
printf 'mbc5_envelope_refusal_marker=gabbaboy_source_mbc5_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,media,extent imports=zero previous=exact result=pass\n' \
  >> "$report_tmp"
printf 'mbc5_failure_recovery_marker=gabbaboy_source_mbc5_save_failure: pre-rename=failed previous-envelope=exact previous-ack=exact stage-cleanup=pass fresh-restore=pass result=pass\n' \
  >> "$report_tmp"
printf 'mbc5_oracle_marker=gabbaboy_source_mbc5_save_oracle_controls: literal=full-span wrong=progress,tail,identity ordinary-mismatch=1 result=pass\n' \
  >> "$report_tmp"
printf 'cgb_mbc5_preflight_marker=gabbaboy_source_cgb_mbc5_preflight: profile=api1/behavior3 native=80/1B/00/02 media=8192 result=pass\n' \
  >> "$report_tmp"
printf 'cgb_mbc5_media_marker=gabbaboy_source_cgb_mbc5_media: identity=gabbaboy-cgb-mbc5-battery-v1 extent=8192 generation=0,1,2 import=changed+1 result=pass\n' \
  >> "$report_tmp"
printf 'cgb_mbc5_admission_marker=gabbaboy_source_cgb_mbc5_admission: accepted=80/1B/00/02 rejected=neighboring-topology,compatibility active=preserved result=pass\n' \
  >> "$report_tmp"
printf 'cgb_mbc5_refusal_marker=gabbaboy_source_cgb_mbc5_refusals: copy=0,8191,8192,8193 import=identity,extent,timing preservation=media,generation,outputs,continuation result=pass\n' \
  >> "$report_tmp"
printf 'cgb_mbc5_restart_marker=gabbaboy_source_cgb_mbc5_save_restart: fixture-digest=sha256:0ae72990f785d63a4f7723edcf6c7c3833c7ffb2c4d1cf72a60c75a393537808 writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass\n' \
  >> "$report_tmp"
printf 'cgb_mbc5_envelope_refusal_marker=gabbaboy_source_cgb_mbc5_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,media,extent imports=zero previous=exact result=pass\n' \
  >> "$report_tmp"
printf 'cgb_mbc5_recovery_marker=gabbaboy_source_cgb_mbc5_save_recovery: processes=distinct previous-envelope=exact previous-ack=exact stage-cleanup=pass import-before-advance=pass result=pass\n' \
  >> "$report_tmp"
printf 'cgb_mbc5_oracle_marker=gabbaboy_source_cgb_mbc5_save_oracle_controls: positive=writer,restorer wrong=progress,tail,identity ordinary-mismatch=1 refusal-helper-failures=copy-import,replacement-matrix result=pass\n' \
  >> "$report_tmp"
printf 'target=%s/%s\ncompiler=%s\ncompiler_version=%s\n' \
  "$(uname -s)" "$(uname -m)" "$c_compiler" "$compiler_version" \
  >> "$report_tmp"
printf 'sdk_path=%s\nsdk_version=%s\n' "$sdk_path" "$sdk_version" \
  >> "$report_tmp"
printf 'compiler_architectures=%s\ndeployment_target=%s\n' \
  "${osx_architectures:-default}" "${osx_deployment_target:-default}" \
  >> "$report_tmp"
printf 'libfuturo_archive_sha256=sha256:%s\ngabbaboy_archive_sha256=sha256:%s\n' \
  "$libfuturo_archive_sha" "$core_archive_sha" >> "$report_tmp"
printf 'installed_package_identity=gabbaboy-0.5.0@c2a32389046334deaa2b3004b0bf1e2268777510/archive=sha256:%s\n' \
  "$core_archive_sha" >> "$report_tmp"

cd "$scratch"
stage_started=$(date +%s)
route_mode=canonical
if [ "$preflight_mbc5" -eq 1 ]; then route_mode=preflight-mbc5; fi
if [ "$preflight_cgb_mbc5" -eq 1 ]; then route_mode=preflight-cgb-mbc5; fi
if [ "$preflight_cgb_mbc1" -eq 1 ]; then route_mode=preflight-cgb-mbc1; fi
run_isolated_stage gabbaboy-downstream 1200 /bin/sh \
  "$scratch/downstream-stage.sh" "$cmake_bin" "$ctest_bin" \
  "$consumer_source" "$consumer_build" "$moved_prefix" \
  "$ambient_prefix" "$c_compiler" "$osx_architectures" \
  "$osx_sysroot" "$osx_deployment_target" "$route_mode" \
  "${cogmaster_enabled:-OFF}" "${genewhip_enabled:-OFF}"
stage_elapsed=$(( $(date +%s) - stage_started ))

normalized_log="$scratch/normalized-ctest.log"
sed -E 's/^[[:space:]]*[0-9]+: //' "$consumer_build.ctest.log" \
  > "$normalized_log"
all_installed_tests='gabbaboy_installed_session,gabbaboy_installed_battery_media,gabbaboy_installed_battery_refusals,gabbaboy_installed_save_restart,gabbaboy_installed_save_envelope_refusals,gabbaboy_installed_cgb_session,gabbaboy_installed_cgb_refusals,gabbaboy_installed_cgb_boundaries,gabbaboy_installed_input_stop,gabbaboy_installed_refusals,gabbaboy_installed_boundaries,gabbaboy_installed_oracle_controls,gabbaboy_installed_unsanitized_link,gabbaboy_installed_battery_oracle_controls,gabbaboy_installed_snapshot_replay,gabbaboy_installed_snapshot_capture,gabbaboy_installed_snapshot_refusals,gabbaboy_installed_snapshot_oracle_controls,gabbaboy_installed_snapshot_save_restart,gabbaboy_installed_snapshot_save_oracle_controls,gabbaboy_installed_mbc5_media,gabbaboy_installed_mbc5_refusals,gabbaboy_installed_mbc5_save_restart,gabbaboy_installed_mbc5_save_envelope_refusals,gabbaboy_installed_mbc5_oracle_controls,gabbaboy_installed_cgb_mbc5_preflight,gabbaboy_installed_cgb_mbc5_media,gabbaboy_installed_cgb_mbc5_admission,gabbaboy_installed_cgb_mbc5_refusals,gabbaboy_installed_cgb_mbc5_save_restart,gabbaboy_installed_cgb_mbc5_save_envelope_refusals,gabbaboy_installed_cgb_mbc5_save_recovery,gabbaboy_installed_cgb_mbc5_save_oracle_controls,gabbaboy_installed_cgb_mbc1_preflight,gabbaboy_installed_cgb_mbc1_media,gabbaboy_installed_cgb_mbc1_admission,gabbaboy_installed_cgb_mbc1_refusals,gabbaboy_installed_cgb_mbc1_save_restart,gabbaboy_installed_cgb_mbc1_save_envelope_refusals,gabbaboy_installed_cgb_mbc1_save_recovery,gabbaboy_installed_cgb_mbc1_save_oracle_controls'
if [ "$preflight_cgb_mbc1" -eq 1 ]; then
  selected_installed_tests='gabbaboy_installed_cgb_mbc1_preflight,gabbaboy_installed_cgb_mbc1_media,gabbaboy_installed_cgb_mbc1_admission,gabbaboy_installed_cgb_mbc1_refusals,gabbaboy_installed_cgb_mbc1_save_restart,gabbaboy_installed_cgb_mbc1_save_envelope_refusals,gabbaboy_installed_cgb_mbc1_save_recovery,gabbaboy_installed_cgb_mbc1_save_oracle_controls'
elif [ "$preflight_cgb_mbc5" -eq 1 ]; then
  selected_installed_tests='gabbaboy_installed_cgb_mbc5_preflight,gabbaboy_installed_cgb_mbc5_media,gabbaboy_installed_cgb_mbc5_admission,gabbaboy_installed_cgb_mbc5_refusals,gabbaboy_installed_cgb_mbc5_save_restart,gabbaboy_installed_cgb_mbc5_save_envelope_refusals,gabbaboy_installed_cgb_mbc5_save_recovery,gabbaboy_installed_cgb_mbc5_save_oracle_controls'
else
  selected_installed_tests=$all_installed_tests
fi

append_cgb_mbc1_marker_summary() {
  cat >> "$report_tmp" <<'CGB_MBC1_MARKERS'
cgb_mbc1_preflight_marker=gabbaboy_source_cgb_mbc1_preflight: profile=api1/behavior3 native=80/03/00/02 media=8192 result=pass
cgb_mbc1_media_marker=gabbaboy_source_cgb_mbc1_media: identity=gabbaboy-cgb-mbc1-battery-v1 extent=8192 generation=0,1,2,3 import=changed+1 identical=stable ownership=isolated result=pass
cgb_mbc1_admission_marker=gabbaboy_source_cgb_mbc1_admission: accepted=80/03/00/02 rejected=compatibility,cgb-only,nonbattery,rom-64k,ram-32k,rtc,rumble,checksum,truncated,oversize active=preserved result=pass
cgb_mbc1_refusal_marker=gabbaboy_source_cgb_mbc1_refusals: copy=0,8191,8192,8193 import=identity,extent,timing preservation=media,generation,outputs,continuation zero-work=import-window-open result=pass
cgb_mbc1_restart_marker=gabbaboy_source_cgb_mbc1_save_restart: fixture-digest=sha256:650f7d8d7782862ea07db1bcdf0c4c48ca72c096051af3d8ef51f266473d4fc2 writer-restorer=distinct-process import-before-advance=pass retained-record=byte-identical idempotent=byte-identical result=pass
cgb_mbc1_envelope_refusal_marker=gabbaboy_source_cgb_mbc1_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,foreign-dmg-mbc1,foreign-cgb-mbc5,extent=0,8191,8193 imports=zero previous=exact ack=exact repeated=preserved continuation=literal result=pass
cgb_mbc1_recovery_marker=gabbaboy_source_cgb_mbc1_save_recovery: processes=distinct previous-envelope=exact previous-ack=exact stage-cleanup=pass import-before-advance=pass retained-record=byte-identical result=pass
cgb_mbc1_oracle_marker=gabbaboy_source_cgb_mbc1_save_oracle_controls: positive=writer,restorer wrong=progress,tail,identity ordinary-mismatch=1 refusal-helper-failure=selected-record result=pass
CGB_MBC1_MARKERS
  for marker in \
    'cgb_mbc1_preflight_marker=gabbaboy_source_cgb_mbc1_preflight: profile=api1/behavior3 native=80/03/00/02 media=8192 result=pass' \
    'cgb_mbc1_media_marker=gabbaboy_source_cgb_mbc1_media: identity=gabbaboy-cgb-mbc1-battery-v1 extent=8192 generation=0,1,2,3 import=changed+1 identical=stable ownership=isolated result=pass' \
    'cgb_mbc1_admission_marker=gabbaboy_source_cgb_mbc1_admission: accepted=80/03/00/02 rejected=compatibility,cgb-only,nonbattery,rom-64k,ram-32k,rtc,rumble,checksum,truncated,oversize active=preserved result=pass' \
    'cgb_mbc1_refusal_marker=gabbaboy_source_cgb_mbc1_refusals: copy=0,8191,8192,8193 import=identity,extent,timing preservation=media,generation,outputs,continuation zero-work=import-window-open result=pass' \
    'cgb_mbc1_restart_marker=gabbaboy_source_cgb_mbc1_save_restart: fixture-digest=sha256:650f7d8d7782862ea07db1bcdf0c4c48ca72c096051af3d8ef51f266473d4fc2 writer-restorer=distinct-process import-before-advance=pass retained-record=byte-identical idempotent=byte-identical result=pass' \
    'cgb_mbc1_envelope_refusal_marker=gabbaboy_source_cgb_mbc1_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,foreign-dmg-mbc1,foreign-cgb-mbc5,extent=0,8191,8193 imports=zero previous=exact ack=exact repeated=preserved continuation=literal result=pass' \
    'cgb_mbc1_recovery_marker=gabbaboy_source_cgb_mbc1_save_recovery: processes=distinct previous-envelope=exact previous-ack=exact stage-cleanup=pass import-before-advance=pass retained-record=byte-identical result=pass' \
    'cgb_mbc1_oracle_marker=gabbaboy_source_cgb_mbc1_save_oracle_controls: positive=writer,restorer wrong=progress,tail,identity ordinary-mismatch=1 refusal-helper-failure=selected-record result=pass'; do
    marker_count=$(grep -Fxc "$marker" "$report_tmp" || true)
    if [ "$marker_count" -ne 1 ]; then
      echo "gabbaboy relocation: installed report did not emit exactly one CGB MBC1 proof field: $marker" >&2
      return 1
    fi
  done
}

ctest_result_parser verify "$consumer_build.ctest.inventory.json" \
  "$consumer_build.ctest.junit.xml" "$consumer_build.ctest.log" \
  "$all_installed_tests" "$selected_installed_tests"
if [ "$preflight_cgb_mbc1" -eq 1 ]; then
  for marker in \
    'gabbaboy_source_cgb_mbc1_preflight: profile=api1/behavior3 native=80/03/00/02 media=8192 result=pass' \
    'gabbaboy_source_cgb_mbc1_media: identity=gabbaboy-cgb-mbc1-battery-v1 extent=8192 generation=0,1,2,3 import=changed+1 identical=stable ownership=isolated result=pass' \
    'gabbaboy_source_cgb_mbc1_admission: accepted=80/03/00/02 rejected=compatibility,cgb-only,nonbattery,rom-64k,ram-32k,rtc,rumble,checksum,truncated,oversize active=preserved result=pass' \
    'gabbaboy_source_cgb_mbc1_refusals: copy=0,8191,8192,8193 import=identity,extent,timing preservation=media,generation,outputs,continuation zero-work=import-window-open result=pass' \
    'gabbaboy_source_cgb_mbc1_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,foreign-dmg-mbc1,foreign-cgb-mbc5,extent=0,8191,8193 imports=zero previous=exact ack=exact repeated=preserved continuation=literal result=pass' \
    'gabbaboy_source_cgb_mbc1_save_oracle_controls: positive=writer,restorer wrong=progress,tail,identity ordinary-mismatch=1 refusal-helper-failure=selected-record result=pass'; do
    if ! grep -Fq "$marker" "$normalized_log"; then
      echo "gabbaboy relocation preflight: installed CGB MBC1 output omitted required marker: $marker" >&2
      exit 5
    fi
  done
  if ! grep -Eq 'gabbaboy_source_cgb_mbc1_save_restart: fixture-digest=sha256:650f7d8d7782862ea07db1bcdf0c4c48ca72c096051af3d8ef51f266473d4fc2 writer-pid=[0-9]+ restorer-pid=[0-9]+ writer-restorer=distinct-process import-before-advance=pass retained-record=byte-identical idempotent=byte-identical result=pass' "$normalized_log" ||
     ! grep -Eq 'gabbaboy_source_cgb_mbc1_save_recovery: writer-pid=[0-9]+ first-restorer-pid=[0-9]+ failed-writer-pid=[0-9]+ recovery-pid=[0-9]+ processes=distinct previous-envelope=exact previous-ack=exact stage-cleanup=pass import-before-advance=pass retained-record=byte-identical result=pass' "$normalized_log" ||
     ! grep -Fq 'isolation_stage=gabbaboy-downstream checked_paths=checkout,build,staging outside_read=passed,passed,passed child_read=denied,denied,denied availability=unavailable,unavailable,unavailable result=passed' "$report_tmp"; then
    echo 'gabbaboy relocation preflight: CGB MBC1 process identities or checkout/build/staging denial evidence is missing' >&2
    exit 5
  fi
  append_cgb_mbc1_marker_summary || exit 5
  mkdir -p "$evidence_root"
  cp "$normalized_log" "$evidence_root/installed-consumer.log"
  cp "$consumer_build.ctest.junit.xml" "$evidence_root/installed-consumer.junit.xml"
  cp "$consumer_build.ctest.inventory.json" "$evidence_root/installed-consumer.inventory.json"
  cp "$consumer_build.ctest-process-facts.txt" "$evidence_root/installed-consumer.process-facts.txt"
  cp "$consumer_build/package-resolution.txt" "$evidence_root/package-resolution.txt"
  cp "$consumer_build/gabbaboy_installed_consumer" "$evidence_root/gabbaboy_installed_consumer"
  cp "$consumer_build/gabbaboy_installed_link_check" "$evidence_root/gabbaboy_installed_link_check"
  cp "$moved_prefix/lib/liblibfuturo.a" "$evidence_root/liblibfuturo.a"
  cp "$moved_prefix/lib/libgabbaboy_core.a" "$evidence_root/libgabbaboy_core.a"
  cp "$moved_prefix/lib/cmake/libfuturo/libfuturoConfig.cmake" "$evidence_root/libfuturoConfig.cmake"
  cp "$moved_prefix/lib/cmake/GabbaBoy/GabbaBoyConfig.cmake" "$evidence_root/GabbaBoyConfig.cmake"
  cp "$scratch/cgb-mbc1-checker.gb" "$evidence_root/cgb-mbc1-battery.gb"
  cp "$consumer_source/gabbaboy_cgb_mbc1_fixture.h" \
    "$evidence_root/cgb-mbc1-fixture-builder.h"
  cp "$consumer_source/gabbaboy_cgb_mbc1_fixture_check.c" \
    "$evidence_root/cgb-mbc1-fixture-check.c"
  cp "$consumer_source/gabbaboy_cgb_mbc1_oracle.h" \
    "$evidence_root/cgb-mbc1-oracle.h"
  printf 'route=installed-cgb-mbc1-preflight\nroute_status=passed\ninstalled_tests=8\ntest_count=8\n' >> "$report_tmp"
  printf 'cgb_mbc1_api_revision=1\ncgb_mbc1_behavior_revision=3\ncgb_mbc1_profile=gabbaboy-cgb-v1\ncgb_mbc1_configuration=gabbaboy-cgb-default\n' >> "$report_tmp"
  printf 'cgb_mbc1_fixture_bytes=%s\ncgb_mbc1_fixture_sha256=sha256:%s\ncgb_mbc1_fixture_ref=tests/installed-consumer/gabbaboy_cgb_mbc1_fixture.h\ncgb_mbc1_fixture_builder_sha256=sha256:%s\ncgb_mbc1_fixture_builder_source_sha256=sha256:%s\ncgb_mbc1_fixture_builder_artifact_ref=cgb-mbc1-fixture-builder.h\ncgb_mbc1_fixture_builder_artifact_sha256=sha256:%s\ncgb_mbc1_fixture_check_sha256=sha256:%s\ncgb_mbc1_fixture_check_source_sha256=sha256:%s\ncgb_mbc1_fixture_check_artifact_ref=cgb-mbc1-fixture-check.c\ncgb_mbc1_fixture_check_artifact_sha256=sha256:%s\ncgb_mbc1_oracle_ref=tests/installed-consumer/gabbaboy_cgb_mbc1_oracle.h\ncgb_mbc1_oracle_sha256=sha256:%s\ncgb_mbc1_oracle_source_sha256=sha256:%s\ncgb_mbc1_oracle_artifact_ref=cgb-mbc1-oracle.h\ncgb_mbc1_oracle_artifact_sha256=sha256:%s\ncgb_mbc1_fixture_artifact_ref=cgb-mbc1-battery.gb\ncgb_mbc1_fixture_artifact_sha256=sha256:%s\ncgb_mbc1_media_identity=gabbaboy-cgb-mbc1-battery-v1\ncgb_mbc1_media_extent=8192\n' \
    "$cgb_mbc1_fixture_bytes" "$cgb_mbc1_fixture_sha" \
    "$cgb_mbc1_fixture_builder_sha" "$cgb_mbc1_fixture_builder_source_sha" \
    "$(shasum -a 256 "$evidence_root/cgb-mbc1-fixture-builder.h" | awk '{print $1}')" \
    "$cgb_mbc1_fixture_check_sha" "$cgb_mbc1_fixture_check_source_sha" \
    "$(shasum -a 256 "$evidence_root/cgb-mbc1-fixture-check.c" | awk '{print $1}')" \
    "$cgb_mbc1_oracle_sha" "$cgb_mbc1_oracle_source_sha" \
    "$(shasum -a 256 "$evidence_root/cgb-mbc1-oracle.h" | awk '{print $1}')" \
    "$cgb_mbc1_fixture_sha" >> "$report_tmp"
  printf 'consumer_test_command=ctest --test-dir consumer-build -R ^gabbaboy_installed_cgb_mbc1_ --verbose --output-on-failure --output-junit\n' >> "$report_tmp"
  printf 'installed_test_result=%s|passed\n' \
    'gabbaboy_installed_cgb_mbc1_preflight' \
    'gabbaboy_installed_cgb_mbc1_media' \
    'gabbaboy_installed_cgb_mbc1_admission' \
    'gabbaboy_installed_cgb_mbc1_refusals' \
    'gabbaboy_installed_cgb_mbc1_save_restart' \
    'gabbaboy_installed_cgb_mbc1_save_envelope_refusals' \
    'gabbaboy_installed_cgb_mbc1_save_recovery' \
    'gabbaboy_installed_cgb_mbc1_save_oracle_controls' >> "$report_tmp"
  for evidence_file in installed-consumer.log installed-consumer.junit.xml \
      installed-consumer.inventory.json installed-consumer.process-facts.txt \
      package-resolution.txt gabbaboy_installed_consumer \
      gabbaboy_installed_link_check liblibfuturo.a libgabbaboy_core.a \
      libfuturoConfig.cmake GabbaBoyConfig.cmake cgb-mbc1-battery.gb \
      cgb-mbc1-fixture-builder.h cgb-mbc1-fixture-check.c \
      cgb-mbc1-oracle.h; do
    digest=$(shasum -a 256 "$evidence_root/$evidence_file" | awk '{print $1}')
    printf 'evidence=%s|sha256:%s\n' "$evidence_file" "$digest" >> "$report_tmp"
  done
  for artifact in gabbaboy_installed_consumer gabbaboy_installed_link_check \
      liblibfuturo.a libgabbaboy_core.a libfuturoConfig.cmake GabbaBoyConfig.cmake; do
    digest=$(shasum -a 256 "$evidence_root/$artifact" | awk '{print $1}')
    printf 'artifact_sha256=%s|sha256:%s\n' "$artifact" "$digest" >> "$report_tmp"
  done
  printf 'executed_consumer_executable_path=%s/gabbaboy_installed_consumer\n' \
    "$consumer_build" >> "$report_tmp"
  consumer_sha=$(shasum -a 256 "$evidence_root/gabbaboy_installed_consumer" | awk '{print $1}')
  printf 'executed_consumer_executable_sha256=sha256:%s\n' "$consumer_sha" >> "$report_tmp"
  cp "$report_tmp" "$evidence_root/installed-route.report"
  report_sha=$(shasum -a 256 "$evidence_root/installed-route.report" | awk '{print $1}')
  printf 'report_sha256=sha256:%s\n' "$report_sha" > "$evidence_root/installed-route-report-identity.txt"
  printf 'gabbaboy_installed_consumer: route=installed-cgb-mbc1-preflight tests=8 result=pass report=%s report_sha256=sha256:%s run_id=%s\n' \
    "$evidence_root/installed-route.report" "$report_sha" "$run_id"
  exit 0
fi
if [ "$preflight_mbc5" -eq 1 ]; then
  for marker in \
    'gabbaboy_source_mbc5_media: identity=gabbaboy-dmg-mbc5-battery-v1 extent=8192 generation=0,1,2 import=changed+1 result=pass' \
    'gabbaboy_source_mbc5_save_failure: pre-rename=failed previous-envelope=exact previous-ack=exact stage-cleanup=pass fresh-restore=pass result=pass'; do
    if ! grep -Fq "$marker" "$normalized_log"; then
      echo "gabbaboy relocation preflight: missing MBC5 marker: $marker" >&2
      exit 5
    fi
  done
  if ! grep -Eq 'gabbaboy_source_mbc5_save_restart: fixture-digest=sha256:912d7a478e61814fee8badcb1429ad2df1c52d8b052bfc2249a81de3501ef197 writer-pid=[0-9]+ restorer-pid=[0-9]+ writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass' "$normalized_log" ||
     ! grep -Eq '100% tests passed(, 0 tests failed)? out of 2' "$normalized_log" ||
     ! grep -Fq 'isolation_stage=gabbaboy-downstream checked_paths=checkout,build,staging outside_read=passed,passed,passed child_read=denied,denied,denied availability=unavailable,unavailable,unavailable result=passed' "$report_tmp"; then
    echo 'gabbaboy relocation preflight: test result, fresh-process restore, or path denial evidence is missing' >&2
    exit 5
  fi
  printf 'gabbaboy_installed_mbc5_preflight: tests=media,save-restart checkout=denied build=denied result=pass\n'
  exit 0
fi
if [ "$preflight_cgb_mbc5" -eq 1 ]; then
  sh "$script_dir/collect-gabbaboy-cgb-mbc5.sh" \
    "$root_dir" "$build_dir" "$scratch" "$stage_elapsed"
  exit 0
fi
build_id=$(sed -n 's/^gabbaboy_build_id: //p' "$normalized_log" | head -n 1)
if ! printf '%s\n' "$build_id" | grep -Eq '^sha256:[0-9a-f]{64}$'; then
  echo 'gabbaboy relocation: installed consumer omitted a valid build identity' >&2
  exit 5
fi
for marker in \
  'gabbaboy_source_session: source=c2a32389046334deaa2b3004b0bf1e2268777510 profile=gabbaboy-dmg-v1 configuration=gabbaboy-dmg-default interval=140448 audio=stereo-s16 result=pass' \
  'gabbaboy_source_battery_media: extent=8192 checkpoints=erased,0,1,restore-1,2 result=pass' \
  'gabbaboy_source_battery_refusals: copy=0,8191,8192,8193 import=identity,extent,generation,advance replacement=loaded,unloaded,topology,content result=pass' \
  'gabbaboy_source_snapshot_replay: capability=default,null unloaded=invalid frame=2,3 restore=continuation stop-ceiling=restorable media-generation=changed-once,identical-stable result=pass' \
  'gabbaboy_source_snapshot_capture: size=198386 native=197874 preadvance=empty-and-imported-media-self-restore bounds=0,minus1,exact,plus1 zero-work=control-media-preserved caller-storage=overwritten result=pass' \
  'gabbaboy_source_snapshot_refusals: vectors=46 status=exact checksum-repair=independent native-domain=GBBS-ram-enabled continuation=pre-frame,running,stopped media=full-span generation=receiver-local result=pass' \
  'gabbaboy_source_snapshot_oracle_controls: wrong=status,progress,input,video,audio,media-tail,generation refusal-failures=wrapper-refusal,native-refusal ordinary-exit=1' \
  'gabbaboy_source_snapshot_save_oracle_controls: positive=writer,restorer wrong=restored-media,selected-envelope,acknowledgment,continuation ordinary-mismatch=1 positive-markers=absent result=pass' \
  'gabbaboy_source_save_restart: fixture-digest=sha256:6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass' \
  'gabbaboy_source_save_envelope_refusals: mutations=magic,version,truncated,trailing,size-overflow,payload-digest,content,profile,configuration,media,extent=0,8191,8193 imports=zero selected=exact native=identity,extent continuation=pass result=pass' \
  'gabbaboy_source_save_failure_writer: prefix-write=failed-before-rename previous-envelope=exact previous-ack=exact stage-cleanup=pass result=pass' \
  'gabbaboy_source_save_recovery: fresh-restorer=imported-byte-1,continuation-2 import-before-advance=pass result=pass' \
  'gabbaboy_source_input_stop: buttons=8 held=release=resume=stop,lockup=pass result=pass' \
  'gabbaboy_source_refusals: loaded,unloaded,content,media,snapshot=pass result=pass' \
  'gabbaboy_source_boundaries: work=0,1,2 audio=0,1606..1610 video=159,160,161 overflow=multiply,add result=pass' \
  'gabbaboy_cgb_source_session: source=c2a32389046334deaa2b3004b0bf1e2268777510 profile=gabbaboy-cgb-v1 configuration=gabbaboy-cgb-default interval=140448 fixture=sha256:ed9bb56b9b761a48de26f7bd52d53401de28f35d3bcb894d6168ce919857c4ac video=rgb24 input=A audio=stereo-s16 result=pass' \
  'gabbaboy_cgb_source_refusals: modes=native,compat pgb,content,replacement,media,snapshot=pass result=pass' \
  'gabbaboy_cgb_source_boundaries: video-stride=479,480 audio=1607,1608 extent=minus-one,exact overflow=multiply,add speed-switch=pass result=pass' \
  'gabbaboy_source_mbc5_media: identity=gabbaboy-dmg-mbc5-battery-v1 extent=8192 generation=0,1,2 import=changed+1 result=pass' \
  'gabbaboy_source_mbc5_refusals: copy=0,8191,8192,8193 import=identity,extent,advance preservation=pass' \
  'gabbaboy_source_mbc5_save_restart_result: fixture-digest=sha256:912d7a478e61814fee8badcb1429ad2df1c52d8b052bfc2249a81de3501ef197 writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass' \
  'gabbaboy_source_mbc5_save_failure: pre-rename=failed previous-envelope=exact previous-ack=exact stage-cleanup=pass fresh-restore=pass result=pass' \
  'gabbaboy_source_mbc5_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,media,extent imports=zero previous=exact result=pass' \
  'gabbaboy_source_mbc5_save_oracle_controls: literal=full-span wrong=progress,tail,identity ordinary-mismatch=1 result=pass' \
  'gabbaboy_source_cgb_mbc5_preflight: profile=api1/behavior3 native=80/1B/00/02 media=8192 result=pass' \
  'gabbaboy_source_cgb_mbc1_preflight: profile=api1/behavior3 native=80/03/00/02 media=8192 result=pass' \
  'gabbaboy_source_cgb_mbc1_media: identity=gabbaboy-cgb-mbc1-battery-v1 extent=8192 generation=0,1,2,3 import=changed+1 identical=stable ownership=isolated result=pass' \
  'gabbaboy_source_cgb_mbc1_admission: accepted=80/03/00/02 rejected=compatibility,cgb-only,nonbattery,rom-64k,ram-32k,rtc,rumble,checksum,truncated,oversize active=preserved result=pass' \
  'gabbaboy_source_cgb_mbc1_refusals: copy=0,8191,8192,8193 import=identity,extent,timing preservation=media,generation,outputs,continuation zero-work=import-window-open result=pass' \
  'gabbaboy_source_cgb_mbc1_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,foreign-dmg-mbc1,foreign-cgb-mbc5,extent=0,8191,8193 imports=zero previous=exact ack=exact repeated=preserved continuation=literal result=pass' \
  'gabbaboy_source_cgb_mbc1_save_oracle_controls: positive=writer,restorer wrong=progress,tail,identity ordinary-mismatch=1 refusal-helper-failure=selected-record result=pass' \
  'gabbaboy_source_cgb_mbc5_media: identity=gabbaboy-cgb-mbc5-battery-v1 extent=8192 generation=0,1,2 import=changed+1 result=pass' \
  'gabbaboy_source_cgb_mbc5_admission: accepted=80/1B/00/02 rejected=neighboring-topology,compatibility active=preserved result=pass' \
  'gabbaboy_source_cgb_mbc5_refusals: copy=0,8191,8192,8193 import=identity,extent,timing preservation=media,generation,outputs,continuation result=pass' \
  'gabbaboy_source_cgb_mbc5_save_restart: fixture-digest=sha256:0ae72990f785d63a4f7723edcf6c7c3833c7ffb2c4d1cf72a60c75a393537808 writer-pid=' \
  'gabbaboy_source_cgb_mbc5_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,media,extent imports=zero previous=exact result=pass' \
  'gabbaboy_source_cgb_mbc5_save_recovery: writer-pid=' \
  'gabbaboy_source_cgb_mbc5_save_oracle_controls: positive=writer,restorer wrong=progress,tail,identity ordinary-mismatch=1 refusal-helper-failures=copy-import,replacement-matrix result=pass' \
  'gabbaboy_installed_battery_oracle_controls: route=installed wrong=progress,tail,identity ordinary-mismatch=1' \
  'gabbaboy_source_oracle_controls: detected dmg=shade,channel,count,progress cgb=channel,mode,count,progress mismatches normal-exit=0 wrong-exit=1' \
  '100% tests passed out of 41'; do
  if ! grep -Fq "$marker" "$normalized_log"; then
    echo "gabbaboy relocation: installed ctest log omitted required marker: $marker" >&2
    exit 5
  fi
done
if ! grep -Eq 'gabbaboy_source_snapshot_save_restart: producer-pid=[0-9]+ restorer-pid=[0-9]+ fixture-digest=sha256:6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a import-before-advance=pass restore-before-advance=pass selected-r3=exact pre-rename=failed r3-envelope=exact r3-ack=exact live-r2=exact stage-cleanup=pass r2-restaged=pass r2-reopen-before-ack=pass continuation=literal result=pass' "$normalized_log" ||
   ! grep -Eq 'gabbaboy_source_cgb_mbc5_save_restart: fixture-digest=sha256:0ae72990f785d63a4f7723edcf6c7c3833c7ffb2c4d1cf72a60c75a393537808 writer-pid=[0-9]+ restorer-pid=[0-9]+ writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass' "$normalized_log" ||
   ! grep -Eq 'gabbaboy_source_cgb_mbc5_save_recovery: writer-pid=[0-9]+ first-restorer-pid=[0-9]+ failed-writer-pid=[0-9]+ recovery-pid=[0-9]+ processes=distinct previous-envelope=exact previous-ack=exact stage-cleanup=pass import-before-advance=pass result=pass' "$normalized_log" ||
   ! grep -Eq 'gabbaboy_source_cgb_mbc1_save_restart: fixture-digest=sha256:650f7d8d7782862ea07db1bcdf0c4c48ca72c096051af3d8ef51f266473d4fc2 writer-pid=[0-9]+ restorer-pid=[0-9]+ writer-restorer=distinct-process import-before-advance=pass retained-record=byte-identical idempotent=byte-identical result=pass' "$normalized_log" ||
   ! grep -Eq 'gabbaboy_source_cgb_mbc1_save_recovery: writer-pid=[0-9]+ first-restorer-pid=[0-9]+ failed-writer-pid=[0-9]+ recovery-pid=[0-9]+ processes=distinct previous-envelope=exact previous-ack=exact stage-cleanup=pass import-before-advance=pass retained-record=byte-identical result=pass' "$normalized_log"; then
  echo 'gabbaboy relocation: installed CGB MBC5 fresh-process identities are missing or not distinct' >&2
  exit 5
fi
append_cgb_mbc1_marker_summary || exit 5

mkdir -p "$evidence_root"
cp "$normalized_log" "$evidence_root/installed-consumer.log"
cp "$consumer_build.ctest.junit.xml" "$evidence_root/installed-consumer.junit.xml"
cp "$consumer_build.ctest.inventory.json" \
  "$evidence_root/installed-consumer.inventory.json"
cp "$consumer_build.ctest-process-facts.txt" \
  "$evidence_root/installed-consumer.process-facts.txt"
cp "$consumer_build/package-resolution.txt" "$evidence_root/package-resolution.txt"
cp "$consumer_build/gabbaboy_installed_consumer" \
  "$evidence_root/gabbaboy_installed_consumer"
cp "$consumer_build/gabbaboy_installed_link_check" \
  "$evidence_root/gabbaboy_installed_link_check"
cp "$moved_prefix/lib/liblibfuturo.a" "$evidence_root/liblibfuturo.a"
cp "$moved_prefix/lib/libgabbaboy_core.a" "$evidence_root/libgabbaboy_core.a"
cp "$moved_prefix/lib/cmake/libfuturo/libfuturoConfig.cmake" \
  "$evidence_root/libfuturoConfig.cmake"
cp "$moved_prefix/lib/cmake/GabbaBoy/GabbaBoyConfig.cmake" \
  "$evidence_root/GabbaBoyConfig.cmake"
cp "$scratch/cgb-mbc1-checker.gb" "$evidence_root/cgb-mbc1-battery.gb"
cp "$consumer_source/gabbaboy_cgb_mbc1_fixture.h" \
  "$evidence_root/cgb-mbc1-fixture-builder.h"
cp "$consumer_source/gabbaboy_cgb_mbc1_fixture_check.c" \
  "$evidence_root/cgb-mbc1-fixture-check.c"
cp "$consumer_source/gabbaboy_cgb_mbc1_oracle.h" \
  "$evidence_root/cgb-mbc1-oracle.h"
printf 'build_id=%s\n' "$build_id" >> "$report_tmp"
printf 'route=installed\nroute_status=passed\n' >> "$report_tmp"
printf 'consumer_stage_exit=0\nconsumer_stage_signal=none\nconsumer_stage_timed_out=no\nconsumer_stage_elapsed_seconds=%s\n' \
  "$stage_elapsed" >> "$report_tmp"
printf 'ctest_exit=0\nctest_signal=none\nctest_timed_out=no\n' \
  >> "$report_tmp"
printf 'suite_ctest_exit=0\nsuite_ctest_signal=none\nsuite_ctest_timed_out=no\n' \
  >> "$report_tmp"
printf 'consumer_configure_command=cmake -S consumer-source -B consumer-build with installed prefix=%s and package registries disabled\n' \
  "$moved_prefix" >> "$report_tmp"
printf 'consumer_build_command=cmake --build consumer-build --target gabbaboy_installed_consumer gabbaboy_installed_link_check --parallel 2\n' \
  >> "$report_tmp"
printf 'consumer_test_command=ctest --test-dir consumer-build -R ^gabbaboy_installed_ --verbose --output-on-failure --output-junit\n' \
  >> "$report_tmp"
printf 'installed_tests=41\n' >> "$report_tmp"
printf 'test_count=41\n' >> "$report_tmp"
printf 'installed_test_result=gabbaboy_installed_session|passed\ninstalled_test_result=gabbaboy_installed_battery_media|passed\ninstalled_test_result=gabbaboy_installed_battery_refusals|passed\ninstalled_test_result=gabbaboy_installed_save_restart|passed\ninstalled_test_result=gabbaboy_installed_save_envelope_refusals|passed\ninstalled_test_result=gabbaboy_installed_cgb_session|passed\ninstalled_test_result=gabbaboy_installed_cgb_refusals|passed\ninstalled_test_result=gabbaboy_installed_cgb_boundaries|passed\ninstalled_test_result=gabbaboy_installed_input_stop|passed\ninstalled_test_result=gabbaboy_installed_refusals|passed\ninstalled_test_result=gabbaboy_installed_boundaries|passed\ninstalled_test_result=gabbaboy_installed_oracle_controls|passed\ninstalled_test_result=gabbaboy_installed_unsanitized_link|passed\n' \
  >> "$report_tmp"
printf 'installed_test_result=gabbaboy_installed_battery_oracle_controls|passed\n' \
  >> "$report_tmp"
printf 'installed_test_result=gabbaboy_installed_snapshot_replay|passed\ninstalled_test_result=gabbaboy_installed_snapshot_capture|passed\ninstalled_test_result=gabbaboy_installed_snapshot_refusals|passed\ninstalled_test_result=gabbaboy_installed_snapshot_oracle_controls|passed\ninstalled_test_result=gabbaboy_installed_snapshot_save_restart|passed\ninstalled_test_result=gabbaboy_installed_snapshot_save_oracle_controls|passed\n' \
  >> "$report_tmp"
printf 'installed_test_result=gabbaboy_installed_mbc5_media|passed\ninstalled_test_result=gabbaboy_installed_mbc5_refusals|passed\ninstalled_test_result=gabbaboy_installed_mbc5_save_restart|passed\ninstalled_test_result=gabbaboy_installed_mbc5_save_envelope_refusals|passed\ninstalled_test_result=gabbaboy_installed_mbc5_oracle_controls|passed\n' \
  >> "$report_tmp"
printf 'installed_test_result=gabbaboy_installed_cgb_mbc5_preflight|passed\ninstalled_test_result=gabbaboy_installed_cgb_mbc5_media|passed\ninstalled_test_result=gabbaboy_installed_cgb_mbc5_admission|passed\ninstalled_test_result=gabbaboy_installed_cgb_mbc5_refusals|passed\ninstalled_test_result=gabbaboy_installed_cgb_mbc5_save_restart|passed\ninstalled_test_result=gabbaboy_installed_cgb_mbc5_save_envelope_refusals|passed\ninstalled_test_result=gabbaboy_installed_cgb_mbc5_save_recovery|passed\ninstalled_test_result=gabbaboy_installed_cgb_mbc5_save_oracle_controls|passed\n' \
  >> "$report_tmp"
printf 'installed_test_result=gabbaboy_installed_cgb_mbc1_preflight|passed\ninstalled_test_result=gabbaboy_installed_cgb_mbc1_media|passed\ninstalled_test_result=gabbaboy_installed_cgb_mbc1_admission|passed\ninstalled_test_result=gabbaboy_installed_cgb_mbc1_refusals|passed\ninstalled_test_result=gabbaboy_installed_cgb_mbc1_save_restart|passed\ninstalled_test_result=gabbaboy_installed_cgb_mbc1_save_envelope_refusals|passed\ninstalled_test_result=gabbaboy_installed_cgb_mbc1_save_recovery|passed\ninstalled_test_result=gabbaboy_installed_cgb_mbc1_save_oracle_controls|passed\n' \
  >> "$report_tmp"
printf 'cgb_mbc1_fixture_builder_artifact_ref=cgb-mbc1-fixture-builder.h\ncgb_mbc1_fixture_builder_artifact_sha256=sha256:%s\ncgb_mbc1_fixture_builder_source_sha256=sha256:%s\n' \
  "$(shasum -a 256 "$evidence_root/cgb-mbc1-fixture-builder.h" | awk '{print $1}')" \
  "$cgb_mbc1_fixture_builder_source_sha" >> "$report_tmp"
printf 'cgb_mbc1_fixture_check_artifact_ref=cgb-mbc1-fixture-check.c\ncgb_mbc1_fixture_check_artifact_sha256=sha256:%s\ncgb_mbc1_fixture_check_source_sha256=sha256:%s\n' \
  "$(shasum -a 256 "$evidence_root/cgb-mbc1-fixture-check.c" | awk '{print $1}')" \
  "$cgb_mbc1_fixture_check_source_sha" >> "$report_tmp"
printf 'cgb_mbc1_oracle_artifact_ref=cgb-mbc1-oracle.h\ncgb_mbc1_oracle_source_sha256=sha256:%s\ncgb_mbc1_oracle_artifact_sha256=sha256:%s\n' \
  "$cgb_mbc1_oracle_source_sha" \
  "$(shasum -a 256 "$evidence_root/cgb-mbc1-oracle.h" | awk '{print $1}')" \
  >> "$report_tmp"
printf 'cgb_mbc1_fixture_artifact_ref=cgb-mbc1-battery.gb\ncgb_mbc1_fixture_artifact_sha256=sha256:%s\n' \
  "$(shasum -a 256 "$evidence_root/cgb-mbc1-battery.gb" | awk '{print $1}')" \
  >> "$report_tmp"
for evidence_file in installed-consumer.log installed-consumer.junit.xml \
    installed-consumer.inventory.json installed-consumer.process-facts.txt \
    package-resolution.txt gabbaboy_installed_consumer \
    gabbaboy_installed_link_check liblibfuturo.a libgabbaboy_core.a \
    libfuturoConfig.cmake GabbaBoyConfig.cmake cgb-mbc1-battery.gb \
    cgb-mbc1-fixture-builder.h cgb-mbc1-fixture-check.c \
    cgb-mbc1-oracle.h; do
  digest=$(shasum -a 256 "$evidence_root/$evidence_file" | awk '{print $1}')
  printf 'evidence=%s|sha256:%s\n' "$evidence_file" "$digest" \
    >> "$report_tmp"
done
printf 'libfuturo_archive_ref=liblibfuturo.a\ngabbaboy_archive_ref=libgabbaboy_core.a\n' \
  >> "$report_tmp"
printf 'libfuturo_config_ref=libfuturoConfig.cmake\ngabbaboy_config_ref=GabbaBoyConfig.cmake\n' \
  >> "$report_tmp"
printf 'consumer_executable_ref=gabbaboy_installed_consumer\nunsanitized_link_executable_ref=gabbaboy_installed_link_check\n' \
  >> "$report_tmp"
printf 'ctest_log_ref=installed-consumer.log\nctest_junit_ref=installed-consumer.junit.xml\nctest_inventory_ref=installed-consumer.inventory.json\nctest_process_ref=installed-consumer.process-facts.txt\npackage_resolution_ref=package-resolution.txt\n' \
  >> "$report_tmp"
printf 'ctest_log_sha256=sha256:%s\nctest_junit_sha256=sha256:%s\nctest_inventory_sha256=sha256:%s\nctest_process_sha256=sha256:%s\npackage_resolution_sha256=sha256:%s\n' \
  "$(shasum -a 256 "$evidence_root/installed-consumer.log" | awk '{print $1}')" \
  "$(shasum -a 256 "$evidence_root/installed-consumer.junit.xml" | awk '{print $1}')" \
  "$(shasum -a 256 "$evidence_root/installed-consumer.inventory.json" | awk '{print $1}')" \
  "$(shasum -a 256 "$evidence_root/installed-consumer.process-facts.txt" | awk '{print $1}')" \
  "$(shasum -a 256 "$evidence_root/package-resolution.txt" | awk '{print $1}')" \
  >> "$report_tmp"
printf 'libfuturo_config_sha256=sha256:%s\ngabbaboy_config_sha256=sha256:%s\n' \
  "$(shasum -a 256 "$evidence_root/libfuturoConfig.cmake" | awk '{print $1}')" \
  "$(shasum -a 256 "$evidence_root/GabbaBoyConfig.cmake" | awk '{print $1}')" \
  >> "$report_tmp"
consumer_sha=$(shasum -a 256 \
  "$evidence_root/gabbaboy_installed_consumer" | awk '{print $1}')
link_sha=$(shasum -a 256 \
  "$evidence_root/gabbaboy_installed_link_check" | awk '{print $1}')
consumer_before_sha=$(sed -n \
  's/^gabbaboy_installed_consumer_before_sha256=//p' \
  "$evidence_root/installed-consumer.process-facts.txt")
consumer_after_sha=$(sed -n \
  's/^gabbaboy_installed_consumer_after_sha256=//p' \
  "$evidence_root/installed-consumer.process-facts.txt")
if [ "$consumer_before_sha" != "sha256:$consumer_sha" ] ||
   [ "$consumer_after_sha" != "sha256:$consumer_sha" ]; then
  echo 'gabbaboy relocation: retained consumer differs from the executed installed artifact' >&2
  exit 6
fi
printf 'consumer_executable_sha256=sha256:%s\nunsanitized_link_executable_sha256=sha256:%s\n' \
  "$consumer_sha" "$link_sha" >> "$report_tmp"
printf 'executed_consumer_executable_ref=gabbaboy_installed_consumer\nexecuted_consumer_executable_sha256=sha256:%s\n' \
  "$consumer_sha" >> "$report_tmp"
printf 'executed_consumer_executable_path=%s/gabbaboy_installed_consumer\n' \
  "$consumer_build" >> "$report_tmp"
cp "$report_tmp" "$evidence_root/installed-route.report"
report_sha=$(shasum -a 256 "$evidence_root/installed-route.report" | awk '{print $1}')
printf 'report_sha256=sha256:%s\n' "$report_sha" \
  > "$evidence_root/installed-route-report-identity.txt"

printf 'gabbaboy_installed_consumer: route=installed tests=41 result=pass report=%s report_sha256=sha256:%s run_id=%s\n' \
  "$evidence_root/installed-route.report" "$report_sha" "$run_id"

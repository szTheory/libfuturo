#!/usr/bin/env bash
set -euo pipefail

usage() {
  printf 'Usage: %s [--preflight-only | --focused | --fresh-process-focused | --fresh-process]\n' "$0" >&2
}

mode=${1:-full}
if [[ $# -gt 1 ]]; then usage; exit 2; fi
case "$mode" in
  full|--preflight-only|--focused|--fresh-process-focused|--fresh-process) ;;
  *) usage; exit 2 ;;
esac

script_dir=$(cd -- "$(dirname -- "$0")" && pwd -P)
ROOT_DIR=$(cd -- "$script_dir/.." && pwd -P)
cd "$ROOT_DIR"
. "$ROOT_DIR/scripts/process-tree-cleanup.sh"
. "$ROOT_DIR/scripts/source-worktree-fingerprint.sh"

OS_NAME=$(uname -s)
ARCH_NAME=$(uname -m)
if [[ "$OS_NAME" != Darwin || "$ARCH_NAME" != arm64 ]]; then
  printf 'gabbaboy_snapshot: first-failure-stage=platform target=%s/%s\n' \
    "$OS_NAME" "$ARCH_NAME" >&2
  exit 2
fi
if ! command -v xcrun >/dev/null 2>&1; then
  printf '%s\n' 'gabbaboy_snapshot: first-failure-stage=xcrun status=2' >&2
  exit 2
fi
CLANG_PATH=$(xcrun --find clang) || {
  printf '%s\n' 'gabbaboy_snapshot: first-failure-stage=xcrun-clang status=2' >&2
  exit 2
}
SDK_PATH=$(xcrun --show-sdk-path) || {
  printf '%s\n' 'gabbaboy_snapshot: first-failure-stage=xcrun-sdk status=2' >&2
  exit 2
}
SDK_VERSION=$(xcrun --show-sdk-version) || {
  printf '%s\n' 'gabbaboy_snapshot: first-failure-stage=xcrun-sdk-version status=2' >&2
  exit 2
}
if [[ -z "$CLANG_PATH" || -z "$SDK_PATH" || ! -d "$SDK_PATH" ]]; then
  printf '%s\n' 'gabbaboy_snapshot: first-failure-stage=selected-toolchain status=2' >&2
  exit 2
fi

BUILD_MAIN="$ROOT_DIR/build/gabbaboy-snapshot-phase9"
BUILD_DEFAULT="$ROOT_DIR/build/gabbaboy-snapshot-phase9-default"
BUILD_API8="$ROOT_DIR/build/gabbaboy-snapshot-phase9-api8"
mkdir -p "$BUILD_MAIN"
FINGERPRINT_LOG="$BUILD_MAIN/phase9-source-fingerprints.txt"
if [[ "$mode" == --fresh-process-focused || "$mode" == --fresh-process ]]; then
  FINGERPRINT_LOG="$BUILD_MAIN/phase10-source-fingerprints.txt"
fi
FINGERPRINT_BEFORE=$(source_worktree_fingerprint "$ROOT_DIR") || {
  printf '%s\n' 'gabbaboy_snapshot: first-failure-stage=source-fingerprint-before' >&2
  exit 1
}
printf 'before=%s\n' "$FINGERPRINT_BEFORE" > "$FINGERPRINT_LOG"
if [[ "$mode" == --fresh-process-focused || "$mode" == --fresh-process ]]; then
  PHASE10_IDENTITY_LOG="$BUILD_MAIN/phase10-source-identity.txt"
  {
    printf 'mode=%s\n' "${mode#--}"
    printf 'command=bash scripts/check-gabbaboy-snapshot.sh %s\n' "$mode"
    printf 'source_commit=%s\n' "$(git rev-parse HEAD)"
    printf 'source_worktree_fingerprint=%s\n' "$FINGERPRINT_BEFORE"
    printf 'target=%s/%s\n' "$(uname -s)" "$(uname -m)"
    printf 'clang=%s\n' "$(xcrun --find clang 2>/dev/null || true)"
    printf 'sdk=%s\n' "$(xcrun --show-sdk-path 2>/dev/null || true)"
    printf 'core_version=0.3.0\n'
    printf 'core_revision=a3f3390451f9a893aa47475f15a722ada86daaa6\n'
    printf 'build_main=%s\n' "$BUILD_MAIN"
  } > "$PHASE10_IDENTITY_LOG"
fi

stage=initialization
ACTIVE_PID=
cleanup_process() {
  if [[ -n "$ACTIVE_PID" ]]; then
    lf_process_tree_terminate "$ACTIVE_PID" || true
    ACTIVE_PID=
  fi
}
trap cleanup_process EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP

fail_stage() {
  local failed_stage=$1
  local status=${2:-1}
  local log_file=${3:-}
  printf 'gabbaboy_snapshot: first-failure-stage=%s status=%s\n' \
    "$failed_stage" "$status" >&2
  if [[ -n "$log_file" && -f "$log_file" ]]; then
    printf 'gabbaboy_snapshot: log=%s\n' "$log_file" >&2
    tail -n 80 "$log_file" >&2 || true
  fi
  exit "$status"
}

run_bounded() {
  local label=$1 timeout_seconds=$2 log_file=$3
  shift 3
  local started_at=$SECONDS status=0
  mkdir -p "$(dirname -- "$log_file")"
  : > "$log_file"
  lf_process_tree_start "$@" > "$log_file" 2>&1
  ACTIVE_PID=$LF_PROCESS_TREE_ROOT
  while kill -0 "$ACTIVE_PID" 2>/dev/null; do
    if (( SECONDS - started_at >= timeout_seconds )); then
      local timed_out_pid=$ACTIVE_PID
      if ! lf_process_tree_terminate "$timed_out_pid"; then
        ACTIVE_PID=
        printf 'gabbaboy_snapshot: process-cleanup-failed stage=%s pid=%s\n' \
          "$label" "$timed_out_pid" >&2
        return 125
      fi
      ACTIVE_PID=
      printf 'gabbaboy_snapshot: timeout stage=%s seconds=%s\n' \
        "$label" "$timeout_seconds" >&2
      return 124
    fi
    sleep 1 || true
  done
  wait "$ACTIVE_PID" || status=$?
  ACTIVE_PID=
  return "$status"
}

run_stage() {
  local label=$1 timeout_seconds=$2 log_file=$3
  shift 3
  stage=$label
  printf 'gabbaboy_snapshot: stage=%s start\n' "$label"
  if run_bounded "$label" "$timeout_seconds" "$log_file" "$@"; then
    printf 'gabbaboy_snapshot: stage=%s result=pass log=%s\n' "$label" "$log_file"
  else
    local status=$?
    fail_stage "$label" "$status" "$log_file"
  fi
}

check_source_fingerprint() {
  local label=$1 current
  stage="source-fingerprint-$label"
  current=$(source_worktree_fingerprint "$ROOT_DIR") ||
    fail_stage "$stage" 1 "$FINGERPRINT_LOG"
  printf '%s=%s\n' "$label" "$current" >> "$FINGERPRINT_LOG"
  if [[ "$current" != "$FINGERPRINT_BEFORE" ]]; then
    printf 'gabbaboy_snapshot: expected-fingerprint=%s actual-fingerprint=%s\n' \
      "$FINGERPRINT_BEFORE" "$current" >&2
    fail_stage "$stage" 1 "$FINGERPRINT_LOG"
  fi
}

printf 'gabbaboy_snapshot: target=%s/%s clang=%s sdk=%s sdk-version=%s\n' \
  "$OS_NAME" "$ARCH_NAME" "$CLANG_PATH" "$SDK_PATH" "$SDK_VERSION"

configure_main() {
  run_stage configure-main 300 "$BUILD_MAIN/phase9-configure.log" \
    cmake -S "$ROOT_DIR" -B "$BUILD_MAIN" -G 'Unix Makefiles' \
      -DCMAKE_BUILD_TYPE=Debug \
      -DCMAKE_C_COMPILER="$CLANG_PATH" \
      -DCMAKE_OSX_ARCHITECTURES=arm64 \
      -DCMAKE_OSX_SYSROOT="$SDK_PATH" \
      -DLIBFUTURO_ENABLE_GABBABOY=ON \
      -DLIBFUTURO_ENABLE_MUHTARI=ON \
      -DLIBFUTURO_MUHTARI_API_REVISION=7
  grep -Fqx 'LIBFUTURO_ENABLE_GABBABOY:BOOL=ON' "$BUILD_MAIN/CMakeCache.txt" ||
    fail_stage configure-main-cache 1 "$BUILD_MAIN/phase9-configure.log"
  grep -Fqx 'LIBFUTURO_ENABLE_MUHTARI:BOOL=ON' "$BUILD_MAIN/CMakeCache.txt" ||
    fail_stage configure-main-cache 1 "$BUILD_MAIN/phase9-configure.log"
  grep -Fqx 'LIBFUTURO_MUHTARI_API_REVISION:STRING=7' "$BUILD_MAIN/CMakeCache.txt" ||
    fail_stage configure-main-cache 1 "$BUILD_MAIN/phase9-configure.log"
  grep -Fqx \
    'LIBFUTURO_GABBABOY_CONFIGURED_VERSION:INTERNAL=0.3.0' \
    "$BUILD_MAIN/CMakeCache.txt" ||
    fail_stage configure-main-cache 1 "$BUILD_MAIN/phase9-configure.log"
  grep -Fqx \
    'LIBFUTURO_GABBABOY_CONFIGURED_SOURCE_REVISION:INTERNAL=a3f3390451f9a893aa47475f15a722ada86daaa6' \
    "$BUILD_MAIN/CMakeCache.txt" ||
    fail_stage configure-main-cache 1 "$BUILD_MAIN/phase9-configure.log"
}

preflight_main() {
  local consumer_make="$BUILD_MAIN/CMakeFiles/gabbaboy_source_consumer.dir/build.make"
  local library_make="$BUILD_MAIN/CMakeFiles/libfuturo.dir/build.make"
  [[ -f "$consumer_make" && -f "$library_make" ]] ||
    fail_stage preflight-generated-rules 1 "$BUILD_MAIN/phase9-configure.log"
  run_stage preflight-consumer-object 180 \
    "$BUILD_MAIN/phase9-preflight-consumer-object.log" \
    make -C "$BUILD_MAIN" -f CMakeFiles/gabbaboy_source_consumer.dir/build.make \
      CMakeFiles/gabbaboy_source_consumer.dir/tests/installed-consumer/gabbaboy_session.c.o
  run_stage preflight-adapter-object 180 \
    "$BUILD_MAIN/phase9-preflight-adapter-object.log" \
    make -C "$BUILD_MAIN" -f CMakeFiles/libfuturo.dir/build.make \
      CMakeFiles/libfuturo.dir/src/gabbaboy_adapter.c.o
  run_stage preflight-dispatcher-object 180 \
    "$BUILD_MAIN/phase9-preflight-dispatcher-object.log" \
    make -C "$BUILD_MAIN" -f CMakeFiles/libfuturo.dir/build.make \
      CMakeFiles/libfuturo.dir/src/synthetic.c.o
  check_source_fingerprint preflight
}

EXPECTED_MAIN_TESTS=(
  gabbaboy_source_session
  gabbaboy_source_snapshot_replay
  gabbaboy_source_snapshot_capture
  gabbaboy_source_snapshot_refusals
  gabbaboy_source_snapshot_oracle_controls
  gabbaboy_source_snapshot_save_restart
  gabbaboy_source_snapshot_save_oracle_controls
  gabbaboy_source_battery_media
  gabbaboy_source_battery_refusals
  gabbaboy_source_mbc5_profile
  gabbaboy_source_mbc5_admission
  gabbaboy_source_mbc5_media
  gabbaboy_source_mbc5_refusals
  gabbaboy_source_save_restart
  gabbaboy_source_save_envelope_refusals
  gabbaboy_source_mbc5_save_restart
  gabbaboy_source_mbc5_save_envelope_refusals
  gabbaboy_source_mbc5_save_oracle_controls
  gabbaboy_source_cgb_mbc5_preflight
  gabbaboy_source_cgb_mbc5_media
  gabbaboy_source_cgb_mbc5_admission
  gabbaboy_source_cgb_mbc5_refusals
  gabbaboy_source_cgb_mbc5_save_restart
  gabbaboy_source_cgb_mbc5_save_envelope_refusals
  gabbaboy_source_cgb_mbc5_save_recovery
  gabbaboy_source_cgb_mbc5_save_oracle_controls
  gabbaboy_cgb_source_session
  gabbaboy_cgb_source_stop_compat
  gabbaboy_cgb_source_refusals
  gabbaboy_cgb_source_boundaries
  gabbaboy_source_input_stop
  gabbaboy_source_refusals
  gabbaboy_source_boundaries
  gabbaboy_source_oracle_controls
  gabbaboy_source_battery_oracle_controls
  gabbaboy_feasibility
  gabbaboy_cumulative_overflow
  synthetic_tracer
  synthetic_session
  synthetic_boundaries
  nesturbator_session
  nesturbator_snapshot_replay
  nesturbator_snapshot_refusals
  nesturbator_snapshot_oracle_control
  nesturbator_battery_snapshot_recovery
  nesturbator_battery_snapshot_oracle_control
  muhtari_session
  muhtari_load_refusals
  muhtari_frame_boundaries
  muhtari_guest_limit
)
EXPECTED_MAIN_TARGETS=(
  gabbaboy_probe
  gabbaboy_source_consumer
  gabbaboy_cumulative_overflow
  synthetic_host
  synthetic_session
  synthetic_boundaries
  nesturbator_session
  muhtari_session
  muhtari_boundaries
)
EXPECTED_FOCUSED_TESTS=(
  gabbaboy_source_snapshot_replay
  gabbaboy_source_snapshot_capture
  gabbaboy_source_snapshot_refusals
  gabbaboy_source_snapshot_oracle_controls
)
EXPECTED_FRESH_PROCESS_TESTS=(
  gabbaboy_source_snapshot_replay
  gabbaboy_source_snapshot_capture
  gabbaboy_source_snapshot_refusals
  gabbaboy_source_snapshot_oracle_controls
  gabbaboy_source_snapshot_save_restart
  gabbaboy_source_snapshot_save_oracle_controls
  gabbaboy_source_save_restart
  gabbaboy_source_save_envelope_refusals
  gabbaboy_source_battery_media
  gabbaboy_source_battery_refusals
)
EXPECTED_DEFAULT_TESTS=(gabbaboy_disabled)
EXPECTED_API8_TESTS=(
  muhtari_api8_profile
  muhtari_api8_pal_profile
  muhtari_api8_fixture_boundary
  muhtari_api8_fixture_oracle_controls
  muhtari_api8_snapshot_contract
  gabbaboy_source_snapshot_replay
  gabbaboy_source_snapshot_capture
  gabbaboy_source_snapshot_refusals
  gabbaboy_source_snapshot_oracle_controls
)

write_expected() {
  local output=$1
  shift
  printf '%s\n' "$@" | LC_ALL=C sort > "$output"
}

capture_ctest_inventory() {
  local build_dir=$1 inventory=$2 diagnostic=$3
  stage=inventory-$(basename "$build_dir")
  if ! ctest --test-dir "$build_dir" --show-only=json-v1 \
      > "$inventory" 2> "$diagnostic"; then
    fail_stage "$stage" 1 "$diagnostic"
  fi
  python3 -m json.tool "$inventory" >/dev/null 2>> "$diagnostic" ||
    fail_stage "$stage-json" 1 "$diagnostic"
}

prepare_main_inventory() {
  local inventory=$1 output_prefix=$2
  local expected="$output_prefix.expected-tests.txt"
  local selected="$output_prefix.tests.txt"
  local targets="$output_prefix.targets.txt"
  local mapping="$BUILD_MAIN/phase9-source-test-targets.tsv"
  write_expected "$expected" "${EXPECTED_MAIN_TESTS[@]}"
  [[ -s "$mapping" ]] || fail_stage source-target-map 1 "$BUILD_MAIN/phase9-configure.log"
  python3 - "$inventory" "$mapping" "$expected" "$selected" "$targets" <<'PY'
import json
import pathlib
import sys

inventory_path, mapping_path, expected_path, selected_path, targets_path = map(pathlib.Path, sys.argv[1:])
label = "gabbaboy-snapshot-phase9-regression"
expected = expected_path.read_text().splitlines()
rows = []
for line in mapping_path.read_text().splitlines():
    fields = line.split("\t")
    if len(fields) != 2 or not all(fields):
        raise SystemExit(f"invalid CMake test/target registration row: {line!r}")
    rows.append(tuple(fields))
map_names = sorted(name for name, _ in rows)
if len(map_names) != len(set(map_names)):
    raise SystemExit("CMake test/target map contains duplicate test names")
if map_names != expected:
    raise SystemExit(f"CMake registrations differ from expected inventory: {map_names!r}")

data = json.loads(inventory_path.read_text())
all_names = [test.get("name") for test in data.get("tests", [])]
if len(all_names) != len(set(all_names)):
    raise SystemExit("CTest JSON inventory contains duplicate test names")
selected = []
for test in data.get("tests", []):
    props = {item.get("name"): item.get("value") for item in test.get("properties", [])}
    labels = props.get("LABELS", [])
    if isinstance(labels, str):
        labels = [labels]
    if label in labels:
        selected.append(test.get("name"))
selected = sorted(selected)
if selected != expected:
    raise SystemExit(f"CTest label membership differs from expected inventory: {selected!r}")
if selected != map_names:
    raise SystemExit("CTest label inventory differs from CMake test/target registrations")

target_names = sorted({target for _, target in rows})
for path, lines in ((selected_path, selected), (targets_path, target_names)):
    path.write_text("".join(name + "\n" for name in lines))
print(f"tests={len(selected)} targets={len(target_names)} label={label}")
PY
  local expected_targets="$output_prefix.expected-targets.txt"
  write_expected "$expected_targets" "${EXPECTED_MAIN_TARGETS[@]}"
  diff -u "$expected_targets" "$targets" > "$output_prefix.target-diff.txt" ||
    fail_stage source-target-inventory 1 "$output_prefix.target-diff.txt"
}

prepare_regex_inventory() {
  local inventory=$1 regex=$2 prefix=$3
  shift 3
  local expected="$prefix.expected-tests.txt"
  local selected="$prefix.tests.txt"
  write_expected "$expected" "$@"
  validate_regex_inventory "$inventory" "$expected" "$regex" "$selected"
}

validate_regex_inventory() {
  local inventory=$1 expected=$2 regex=$3 selected=$4
  python3 - "$inventory" "$expected" "$selected" "$regex" <<'PY'
import json
import pathlib
import re
import sys

inventory_path, expected_path, selected_path = map(pathlib.Path, sys.argv[1:4])
pattern = re.compile(sys.argv[4])
expected = expected_path.read_text().splitlines()
data = json.loads(inventory_path.read_text())
names = [test.get("name", "") for test in data.get("tests", [])]
selected = sorted(name for name in names if pattern.fullmatch(name))
if selected != expected:
    raise SystemExit(f"CTest regex membership differs from expected inventory: {selected!r}")
selected_path.write_text("".join(name + "\n" for name in selected))
print(f"tests={len(selected)} regex={pattern.pattern}")
PY
}

validate_fresh_process_registration() {
  local expected=$1
  local mapping="$BUILD_MAIN/phase9-source-test-targets.tsv"
  local required="$BUILD_MAIN/required-tests.txt"
  [[ -s "$mapping" ]] || fail_stage fresh-process-target-map 1 "$BUILD_MAIN/phase9-configure.log"
  [[ -s "$required" ]] || fail_stage fresh-process-required-tests 1 "$BUILD_MAIN/phase9-configure.log"
  python3 - "$expected" "$mapping" "$required" <<'PY'
import collections
import pathlib
import sys

expected_path, mapping_path, required_path = map(pathlib.Path, sys.argv[1:])
expected = expected_path.read_text().splitlines()
rows = []
for line in mapping_path.read_text().splitlines():
    fields = line.split("\t")
    if len(fields) != 2 or not all(fields):
        raise SystemExit(f"invalid CTest target-map row: {line!r}")
    rows.append(tuple(fields))
mapping = collections.defaultdict(list)
for name, target in rows:
    mapping[name].append(target)
required = required_path.read_text().splitlines()
required_counts = collections.Counter(required)
for name in expected:
    targets = mapping.get(name, [])
    if targets != ["gabbaboy_source_consumer"]:
        raise SystemExit(f"{name}: expected one source-consumer target registration, found {targets!r}")
    if required_counts[name] != 1:
        raise SystemExit(f"{name}: expected exactly one required-test registration, found {required_counts[name]}")
print(f"tests={len(expected)} targets=gabbaboy_source_consumer required=all-once")
PY
}

verify_junit() {
  local junit=$1 expected=$2 label=$3
  python3 - "$junit" "$expected" "$label" <<'PY'
import pathlib
import sys
import xml.etree.ElementTree as ET

junit_path, expected_path = map(pathlib.Path, sys.argv[1:3])
label = sys.argv[3]
root = ET.parse(junit_path).getroot()
cases = root.findall(".//testcase")
actual = sorted(case.attrib.get("name", "") for case in cases)
expected = expected_path.read_text().splitlines()
if actual != expected:
    raise SystemExit(f"{label}: JUnit membership mismatch: {actual!r}")
bad = []
for case in cases:
    for outcome in case:
        if outcome.tag in {"failure", "error", "skipped"}:
            bad.append((case.attrib.get("name", ""), outcome.tag))
if bad:
    raise SystemExit(f"{label}: failed/skipped/not-run JUnit cases: {bad!r}")
for suite in [root, *root.findall(".//testsuite")]:
    if int(suite.attrib.get("skipped", "0")) > 0:
        raise SystemExit(f"{label}: JUnit records skipped tests")
print(f"tests={len(actual)} passed=all skipped=0 label={label}")
PY
}

run_test_subset() {
  local build_dir=$1 name=$2 expected=$3 regex=$4 junit_name=$5
  shift 5
  local prefix="$build_dir/$name"
  local inventory="$prefix.inventory.json"
  local diagnostic="$prefix.inventory.log"
  local junit="$build_dir/$junit_name"
  local log="$prefix.log"
  capture_ctest_inventory "$build_dir" "$inventory" "$diagnostic"
  stage="$name-inventory-validation"
  validate_regex_inventory "$inventory" "$expected" "$regex" "$prefix.tests.txt"
  local timeout_seconds=600
  [[ "$name" == phase10-focused ]] && timeout_seconds=900
  run_stage "$name" "$timeout_seconds" "$log" \
    env "LIBFUTURO_EXPECTED_SOURCE_COMMIT=$(git rev-parse HEAD)" \
      "LIBFUTURO_EXPECTED_SOURCE_FINGERPRINT=$FINGERPRINT_BEFORE" \
      ctest --test-dir "$build_dir" --output-on-failure --no-tests=error \
        "$@" --output-junit "$junit"
  verify_junit "$junit" "$prefix.tests.txt" "$name"
  tail -n 18 "$log"
}

configure_main
preflight_main
if [[ "$mode" == --preflight-only ]]; then
  check_source_fingerprint preflight-only
  printf 'gabbaboy_snapshot: mode=preflight-only result=pass\n'
  exit 0
fi

if [[ "$mode" == --focused ]]; then
  run_stage focused-consumer-link 180 "$BUILD_MAIN/phase9-focused-link.log" \
    cmake --build "$BUILD_MAIN" --target gabbaboy_source_consumer
  write_expected "$BUILD_MAIN/phase9-focused.expected-tests.txt" \
    "${EXPECTED_FOCUSED_TESTS[@]}"
  run_test_subset "$BUILD_MAIN" phase9-focused \
    "$BUILD_MAIN/phase9-focused.expected-tests.txt" \
    '^gabbaboy_source_snapshot_(replay|capture|refusals|oracle_controls)$' \
    phase9-focused.xml \
    -R '^gabbaboy_source_snapshot_(replay|capture|refusals|oracle_controls)$'
  check_source_fingerprint focused
  printf 'gabbaboy_snapshot: mode=focused tests=4 result=pass\n'
  exit 0
fi

if [[ "$mode" == --fresh-process-focused ]]; then
  FRESH_INVENTORY="$BUILD_MAIN/phase10-source.inventory.json"
  capture_ctest_inventory "$BUILD_MAIN" "$FRESH_INVENTORY" \
    "$BUILD_MAIN/phase10-source-inventory.log"
  prepare_main_inventory "$FRESH_INVENTORY" "$BUILD_MAIN/phase10-source"
  write_expected "$BUILD_MAIN/phase10-focused.expected-tests.txt" \
    "${EXPECTED_FRESH_PROCESS_TESTS[@]}"
  validate_fresh_process_registration \
    "$BUILD_MAIN/phase10-focused.expected-tests.txt"
  run_stage fresh-process-consumer-link 180 \
    "$BUILD_MAIN/phase10-consumer-link.log" \
    cmake --build "$BUILD_MAIN" --target gabbaboy_source_consumer
  run_test_subset "$BUILD_MAIN" phase10-focused \
    "$BUILD_MAIN/phase10-focused.expected-tests.txt" \
    '^gabbaboy_source_(snapshot_(replay|capture|refusals|oracle_controls|save_restart|save_oracle_controls)|save_restart|save_envelope_refusals|battery_media|battery_refusals)$' \
    phase10-focused.xml \
    -R '^gabbaboy_source_(snapshot_(replay|capture|refusals|oracle_controls|save_restart|save_oracle_controls)|save_restart|save_envelope_refusals|battery_media|battery_refusals)$'
  check_source_fingerprint fresh-process-focused
  printf 'gabbaboy_snapshot: mode=fresh-process-focused tests=%s fingerprint=%s result=pass\n' \
    "${#EXPECTED_FRESH_PROCESS_TESTS[@]}" "$FINGERPRINT_BEFORE"
  exit 0
fi

MAIN_INVENTORY="$BUILD_MAIN/phase9-source.inventory.json"
capture_ctest_inventory "$BUILD_MAIN" "$MAIN_INVENTORY" \
  "$BUILD_MAIN/phase9-source-inventory.log"
prepare_main_inventory "$MAIN_INVENTORY" "$BUILD_MAIN/phase9-source"
  SOURCE_TARGETS=()
  while IFS= read -r target_name; do
    [[ -z "$target_name" ]] || SOURCE_TARGETS+=("$target_name")
  done < "$BUILD_MAIN/phase9-source.targets.txt"
(( ${#SOURCE_TARGETS[@]} > 0 )) || fail_stage source-target-inventory 1
run_stage build-source-regressions 300 \
  "$BUILD_MAIN/phase9-source-build.log" \
  cmake --build "$BUILD_MAIN" --target "${SOURCE_TARGETS[@]}"
run_stage source-regressions 600 "$BUILD_MAIN/phase9-source-tests.log" \
  env "LIBFUTURO_EXPECTED_SOURCE_COMMIT=$(git rev-parse HEAD)" \
    "LIBFUTURO_EXPECTED_SOURCE_FINGERPRINT=$FINGERPRINT_BEFORE" \
    ctest --test-dir "$BUILD_MAIN" --output-on-failure --no-tests=error \
      -L '^gabbaboy-snapshot-phase9-regression$' \
      --output-junit "$BUILD_MAIN/phase9-source.xml"
verify_junit "$BUILD_MAIN/phase9-source.xml" \
  "$BUILD_MAIN/phase9-source.tests.txt" source-regressions
tail -n 18 "$BUILD_MAIN/phase9-source-tests.log"
check_source_fingerprint source-regressions

run_stage configure-default-off 300 \
  "$BUILD_DEFAULT/phase9-default-configure.log" \
  cmake -S "$ROOT_DIR" -B "$BUILD_DEFAULT" -G 'Unix Makefiles' \
    -DCMAKE_BUILD_TYPE=Debug \
    -DCMAKE_C_COMPILER="$CLANG_PATH" \
    -DCMAKE_OSX_ARCHITECTURES=arm64 \
    -DCMAKE_OSX_SYSROOT="$SDK_PATH" \
    -DBUILD_TESTING=ON -U LIBFUTURO_ENABLE_GABBABOY
grep -Fqx 'LIBFUTURO_ENABLE_GABBABOY:BOOL=OFF' "$BUILD_DEFAULT/CMakeCache.txt" ||
  fail_stage default-off-cache 1 "$BUILD_DEFAULT/phase9-default-configure.log"
run_stage build-default-off 180 \
  "$BUILD_DEFAULT/phase9-default-build.log" \
  cmake --build "$BUILD_DEFAULT" --target gabbaboy_disabled
capture_ctest_inventory "$BUILD_DEFAULT" \
  "$BUILD_DEFAULT/phase9-default.inventory.json" \
  "$BUILD_DEFAULT/phase9-default-inventory.log"
write_expected "$BUILD_DEFAULT/phase9-default.expected-tests.txt" \
  "${EXPECTED_DEFAULT_TESTS[@]}"
prepare_regex_inventory "$BUILD_DEFAULT/phase9-default.inventory.json" \
  '^gabbaboy_disabled$' "$BUILD_DEFAULT/phase9-default" \
  "${EXPECTED_DEFAULT_TESTS[@]}"
run_stage default-off-test 120 "$BUILD_DEFAULT/phase9-default-tests.log" \
  env "LIBFUTURO_EXPECTED_SOURCE_COMMIT=$(git rev-parse HEAD)" \
    "LIBFUTURO_EXPECTED_SOURCE_FINGERPRINT=$FINGERPRINT_BEFORE" \
    ctest --test-dir "$BUILD_DEFAULT" --output-on-failure --no-tests=error \
      -R '^gabbaboy_disabled$' \
      --output-junit "$BUILD_DEFAULT/phase9-default-off.xml"
verify_junit "$BUILD_DEFAULT/phase9-default-off.xml" \
  "$BUILD_DEFAULT/phase9-default.tests.txt" default-off
tail -n 18 "$BUILD_DEFAULT/phase9-default-tests.log"
check_source_fingerprint default-off

run_stage configure-api8 300 "$BUILD_API8/phase9-api8-configure.log" \
  cmake -S "$ROOT_DIR" -B "$BUILD_API8" -G 'Unix Makefiles' \
    -DCMAKE_BUILD_TYPE=Debug \
    -DCMAKE_C_COMPILER="$CLANG_PATH" \
    -DCMAKE_OSX_ARCHITECTURES=arm64 \
    -DCMAKE_OSX_SYSROOT="$SDK_PATH" \
    -DLIBFUTURO_ENABLE_GABBABOY=ON \
    -DLIBFUTURO_ENABLE_MUHTARI=ON \
    -DLIBFUTURO_MUHTARI_API_REVISION=8
grep -Fqx 'LIBFUTURO_MUHTARI_API_REVISION:STRING=8' "$BUILD_API8/CMakeCache.txt" ||
  fail_stage configure-api8-cache 1 "$BUILD_API8/phase9-api8-configure.log"
[[ -f "$BUILD_API8/CMakeFiles/gabbaboy_source_consumer.dir/build.make" ]] ||
  fail_stage api8-consumer-object-rules 1 "$BUILD_API8/phase9-api8-configure.log"
run_stage api8-consumer-object 180 \
  "$BUILD_API8/phase9-api8-consumer-object.log" \
  make -C "$BUILD_API8" \
    -f CMakeFiles/gabbaboy_source_consumer.dir/build.make \
    CMakeFiles/gabbaboy_source_consumer.dir/tests/installed-consumer/gabbaboy_session.c.o
check_source_fingerprint api8-consumer-object
run_stage build-api8-regressions 300 "$BUILD_API8/phase9-api8-build.log" \
  cmake --build "$BUILD_API8" --target \
    muhtari_api8_consumer muhtari_api8_pal_consumer gabbaboy_source_consumer
capture_ctest_inventory "$BUILD_API8" \
  "$BUILD_API8/phase9-api8.inventory.json" \
  "$BUILD_API8/phase9-api8-inventory.log"
prepare_regex_inventory "$BUILD_API8/phase9-api8.inventory.json" \
  '^(muhtari_api8_(profile|pal_profile|fixture_boundary|fixture_oracle_controls|snapshot_contract)|gabbaboy_source_snapshot_(replay|capture|refusals|oracle_controls))$' \
  "$BUILD_API8/phase9-api8" "${EXPECTED_API8_TESTS[@]}"
run_stage api8-regressions 600 "$BUILD_API8/phase9-api8-tests.log" \
  env "LIBFUTURO_EXPECTED_SOURCE_COMMIT=$(git rev-parse HEAD)" \
    "LIBFUTURO_EXPECTED_SOURCE_FINGERPRINT=$FINGERPRINT_BEFORE" \
    ctest --test-dir "$BUILD_API8" --output-on-failure --no-tests=error \
      -R '^(muhtari_api8_(profile|pal_profile|fixture_boundary|fixture_oracle_controls|snapshot_contract)|gabbaboy_source_snapshot_(replay|capture|refusals|oracle_controls))$' \
      --output-junit "$BUILD_API8/phase9-api8.xml"
verify_junit "$BUILD_API8/phase9-api8.xml" \
  "$BUILD_API8/phase9-api8.tests.txt" api8-regressions
tail -n 18 "$BUILD_API8/phase9-api8-tests.log"
check_source_fingerprint api8-regressions

if [[ "$mode" == --fresh-process ]]; then
  write_expected "$BUILD_MAIN/phase10-focused.expected-tests.txt" \
    "${EXPECTED_FRESH_PROCESS_TESTS[@]}"
  validate_fresh_process_registration \
    "$BUILD_MAIN/phase10-focused.expected-tests.txt"
  run_test_subset "$BUILD_MAIN" phase10-focused \
    "$BUILD_MAIN/phase10-focused.expected-tests.txt" \
    '^gabbaboy_source_(snapshot_(replay|capture|refusals|oracle_controls|save_restart|save_oracle_controls)|save_restart|save_envelope_refusals|battery_media|battery_refusals)$' \
    phase10-focused.xml \
    -R '^gabbaboy_source_(snapshot_(replay|capture|refusals|oracle_controls|save_restart|save_oracle_controls)|save_restart|save_envelope_refusals|battery_media|battery_refusals)$'
  check_source_fingerprint final
  printf 'gabbaboy_snapshot: mode=fresh-process source-tests=%s default-off=pass api8-tests=%s focused-tests=%s fingerprint=%s result=pass\n' \
    "${#EXPECTED_MAIN_TESTS[@]}" "${#EXPECTED_API8_TESTS[@]}" \
    "${#EXPECTED_FRESH_PROCESS_TESTS[@]}" "$FINGERPRINT_BEFORE"
else
  write_expected "$BUILD_MAIN/phase9-focused.expected-tests.txt" \
    "${EXPECTED_FOCUSED_TESTS[@]}"
  run_test_subset "$BUILD_MAIN" phase9-focused \
    "$BUILD_MAIN/phase9-focused.expected-tests.txt" \
    '^gabbaboy_source_snapshot_(replay|capture|refusals|oracle_controls)$' \
    phase9-focused.xml \
    -R '^gabbaboy_source_snapshot_(replay|capture|refusals|oracle_controls)$'
  check_source_fingerprint final
  printf 'gabbaboy_snapshot: mode=full source-tests=%s default-off=pass api8-tests=%s focused-tests=4 fingerprint=%s result=pass\n' \
    "${#EXPECTED_MAIN_TESTS[@]}" "${#EXPECTED_API8_TESTS[@]}" "$FINGERPRINT_BEFORE"
fi

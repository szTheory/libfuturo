#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

usage() {
  printf '%s\n' \
    "Usage: $0 [--focus profile|fixture|snapshot|fresh-process|installed|evidence|contract]" \
    "Focused runs sample one CTest group. No argument requires the complete API 8 manifest."
}

FOCUS=
if (( $# == 0 )); then
  :
elif (( $# == 2 )) && [[ "$1" == "--focus" ]]; then
  FOCUS="$2"
  case "$FOCUS" in
    profile|fixture|snapshot|fresh-process|installed|evidence|contract) ;;
    *)
      usage >&2
      exit 2
      ;;
  esac
else
  usage >&2
  exit 2
fi

OS_NAME="$(uname -s)"
ARCH_NAME="$(uname -m)"
if [[ "$OS_NAME" != "Darwin" || "$ARCH_NAME" != "arm64" ]]; then
  printf 'error: API 8 profile requires Darwin/arm64; found %s/%s\n' \
    "$OS_NAME" "$ARCH_NAME" >&2
  exit 2
fi
if ! command -v xcrun >/dev/null 2>&1; then
  printf '%s\n' 'error: xcrun is required to select the macOS Clang and SDK' >&2
  exit 2
fi

CMAKE_BIN="$(command -v cmake)"
CTEST_BIN="$(command -v ctest)"
CLANG_PATH="$(xcrun --find clang)"
SDK_PATH="$(xcrun --show-sdk-path)"
BUILD_DIR="$ROOT_DIR/build/muhtari-api8"
INSTALL_PREFIX="$ROOT_DIR/build/muhtari-api8-prefix"
CONFIGURE_SECONDS=
BUILD_SECONDS=
INSTALL_SECONDS=
CTEST_SECONDS=

run_timed() {
  local phase="$1"
  shift
  local started_at=$SECONDS
  "$@"
  local elapsed=$((SECONDS - started_at))
  case "$phase" in
    configure) CONFIGURE_SECONDS="$elapsed" ;;
    build) BUILD_SECONDS="$elapsed" ;;
    install) INSTALL_SECONDS="$elapsed" ;;
    ctest) CTEST_SECONDS="$elapsed" ;;
  esac
}

run_timed configure "$CMAKE_BIN" -S "$ROOT_DIR" -B "$BUILD_DIR" \
  -DCMAKE_BUILD_TYPE=Debug \
  "-DCMAKE_C_COMPILER=$CLANG_PATH" \
  -DCMAKE_OSX_ARCHITECTURES=arm64 \
  "-DCMAKE_OSX_SYSROOT=$SDK_PATH" \
  "-DCMAKE_INSTALL_PREFIX=$INSTALL_PREFIX" \
  -DFETCHCONTENT_QUIET=OFF \
  -DLIBFUTURO_ENABLE_MUHTARI=ON \
  -DLIBFUTURO_MUHTARI_API_REVISION=8

if ! grep -Fqx \
    'LIBFUTURO_ENABLE_MUHTARI:BOOL=ON' "$BUILD_DIR/CMakeCache.txt" ||
   ! grep -Fqx \
    'LIBFUTURO_MUHTARI_API_REVISION:STRING=8' "$BUILD_DIR/CMakeCache.txt" ||
   ! grep -Fqx \
    'LIBFUTURO_MUHTARI_CONFIGURED_API_REVISION:INTERNAL=8' \
    "$BUILD_DIR/CMakeCache.txt" ||
   ! grep -Fqx \
    'LIBFUTURO_MUHTARI_CONFIGURED_VERSION:INTERNAL=0.11.1' \
    "$BUILD_DIR/CMakeCache.txt" ||
   ! grep -Fqx \
    'LIBFUTURO_MUHTARI_CONFIGURED_SOURCE_REVISION:INTERNAL=d58f125297c4d63a7a8108112a5eafff6f53a76a' \
    "$BUILD_DIR/CMakeCache.txt"; then
  printf '%s\n' 'error: API 8 build cache does not hold the selected profile identity' >&2
  exit 3
fi

if [[ -z "$FOCUS" ]]; then
  API8_TEST_MANIFEST="$BUILD_DIR/muhtari-api8-required-tests.txt"
  REQUIRED_API8_TESTS=(
    muhtari_api8_profile
    muhtari_api8_package_modes
    muhtari_api8_contract
    muhtari_api8_fixture_boundary
    muhtari_api8_fixture_oracle_controls
    muhtari_api8_snapshot_contract
    muhtari_api8_source_fresh_process
    muhtari_api8_source_oracle_controls
    muhtari_api8_supervisor_controls
    muhtari_api8_relocated_consumer
    muhtari_api8_installed_fresh_process
    muhtari_api8_installed_oracle_controls
    muhtari_api8_result_controls
  )
  MISSING_API8_TESTS=()
  for test_name in "${REQUIRED_API8_TESTS[@]}"; do
    if [[ ! -f "$API8_TEST_MANIFEST" ]] ||
       ! grep -Fqx "$test_name" "$API8_TEST_MANIFEST"; then
      MISSING_API8_TESTS+=("$test_name")
    fi
  done
  if (( ${#MISSING_API8_TESTS[@]} > 0 )); then
    printf 'error: complete API 8 acceptance is unavailable; missing required registrations: %s\n' \
      "${MISSING_API8_TESTS[*]}" >&2
    printf '%s\n' 'Use --focus to run an explicitly sampled group; sampling does not qualify API 8.' >&2
    exit 3
  fi
fi

BUILD_TARGETS=(libfuturo)
API8_TARGET_MANIFEST="$BUILD_DIR/muhtari-api8-required-targets.txt"
if [[ -s "$API8_TARGET_MANIFEST" ]]; then
  while IFS= read -r target_name; do
    [[ -z "$target_name" ]] || BUILD_TARGETS+=("$target_name")
  done < "$API8_TARGET_MANIFEST"
fi
run_timed build "$CMAKE_BIN" --build "$BUILD_DIR" \
  --target "${BUILD_TARGETS[@]}"
run_timed install "$CMAKE_BIN" --install "$BUILD_DIR" --prefix "$INSTALL_PREFIX"

if [[ -n "$FOCUS" ]]; then
  TEST_SELECTION=(-L "^muhtari-api8-$FOCUS$")
  MODE=sampling
else
  TEST_SELECTION=(-L '^muhtari-api8-')
  MODE=qualification
fi

run_timed ctest "$CTEST_BIN" --test-dir "$BUILD_DIR" \
  "${TEST_SELECTION[@]}" --output-on-failure --no-tests=error

if [[ -z "$FOCUS" ]]; then
  REQUIRED_RESULTS="$BUILD_DIR/required-results.tsv"
  if [[ ! -s "$REQUIRED_RESULTS" ]]; then
    printf '%s\n' 'error: complete API 8 tests ran without the required-result report manifest' >&2
    exit 4
  fi
fi

printf 'muhtari_api8_check: mode=%s focus=%s result=pass configure_seconds=%s build_seconds=%s install_seconds=%s ctest_seconds=%s\n' \
  "${MODE:-sampling}" "${FOCUS:-all}" "${CONFIGURE_SECONDS}" \
  "${BUILD_SECONDS}" "${INSTALL_SECONDS}" "${CTEST_SECONDS}"

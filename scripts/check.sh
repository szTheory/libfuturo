#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

OS_NAME="$(uname -s)"
ARCH_NAME="$(uname -m)"
if [[ "$OS_NAME" != "Darwin" || "$ARCH_NAME" != "arm64" ]]; then
  printf 'error: required profile is Darwin/arm64; found %s/%s\n' "$OS_NAME" "$ARCH_NAME" >&2
  exit 2
fi

if ! command -v xcrun >/dev/null 2>&1; then
  printf '%s\n' 'error: xcrun is required to select the macOS Clang and SDK' >&2
  exit 2
fi
CLANG_PATH="$(xcrun --find clang)"
SDK_PATH="$(xcrun --show-sdk-path)"
if [[ -z "$CLANG_PATH" || -z "$SDK_PATH" || ! -d "$SDK_PATH" ]]; then
  printf '%s\n' 'error: selected Clang or macOS SDK is unavailable' >&2
  exit 2
fi

printf 'Profile: %s/%s\n' "$OS_NAME" "$ARCH_NAME"
printf 'Clang: %s\n' "$("$CLANG_PATH" --version | head -n 1)"
printf 'CMake: %s\n' "$(cmake --version | head -n 1)"
printf 'CTest: %s\n' "$(ctest --version | head -n 1)"
printf 'SDK: %s\n' "$SDK_PATH"

BUILD_DIR="$ROOT_DIR/build/check"
cmake -S "$ROOT_DIR" -B "$BUILD_DIR" \
  -DCMAKE_BUILD_TYPE=Debug \
  -DCMAKE_C_COMPILER="$CLANG_PATH" \
  -DCMAKE_OSX_ARCHITECTURES=arm64 \
  -DCMAKE_OSX_SYSROOT="$SDK_PATH"

TEST_MANIFEST="$BUILD_DIR/required-tests.txt"
TARGET_MANIFEST="$BUILD_DIR/required-targets.txt"
if [[ ! -s "$TEST_MANIFEST" ]]; then
  printf '%s\n' 'error: CMake registered no required tests' >&2
  exit 3
fi
if [[ ! -s "$TARGET_MANIFEST" ]]; then
  printf '%s\n' 'error: CMake registered no required build targets' >&2
  exit 3
fi

REQUIRED_TESTS=()
while IFS= read -r test_name; do
  [[ -z "$test_name" ]] || REQUIRED_TESTS+=("$test_name")
done < "$TEST_MANIFEST"
REQUIRED_TARGETS=()
while IFS= read -r target_name; do
  [[ -z "$target_name" ]] || REQUIRED_TARGETS+=("$target_name")
done < "$TARGET_MANIFEST"
if (( ${#REQUIRED_TESTS[@]} == 0 || ${#REQUIRED_TARGETS[@]} == 0 )); then
  printf '%s\n' 'error: required test/target manifest is empty' >&2
  exit 3
fi

cmake --build "$BUILD_DIR" --target "${REQUIRED_TARGETS[@]}"

DISCOVERED_TESTS="$(ctest --test-dir "$BUILD_DIR" --show-only)"
for test_name in "${REQUIRED_TESTS[@]}"; do
  if ! grep -Eq "^[[:space:]]*Test #[0-9]+: ${test_name}$" <<< "$DISCOVERED_TESTS"; then
    printf 'error: required test is missing or disabled: %s\n' "$test_name" >&2
    exit 3
  fi
done

CTEST_LOG="$BUILD_DIR/ctest-output.log"
CTEST_JUNIT="$BUILD_DIR/ctest-results.junit.xml"
if ctest --test-dir "$BUILD_DIR" --output-on-failure --no-tests=error \
    --output-junit "$CTEST_JUNIT" 2>&1 | tee "$CTEST_LOG"; then
  :
else
  exit "$?"
fi

if grep -Eiq 'AddressSanitizer|UndefinedBehaviorSanitizer|runtime error:' "$CTEST_LOG"; then
  printf '%s\n' 'error: sanitizer diagnostics were reported' >&2
  exit 4
fi
for test_name in "${REQUIRED_TESTS[@]}"; do
  if ! grep -Eq "^[[:space:]]*[0-9]+/[0-9]+ Test #[0-9]+: ${test_name} .*Passed([[:space:]]|$)" "$CTEST_LOG"; then
    printf 'error: required test did not pass: %s\n' "$test_name" >&2
    exit 4
  fi
done

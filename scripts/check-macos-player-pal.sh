#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
API8_BUILD_DIR="$ROOT_DIR/build/muhtari-api8"
INSTALL_PREFIX="$ROOT_DIR/build/muhtari-api8-prefix"
PAL_BUILD_ROOT="$ROOT_DIR/build/macos-player-pal"
HOST_BUILD_DIR="$PAL_BUILD_ROOT/host"
FIXTURE_PATH="$PAL_BUILD_ROOT/muhtari-pal-diagnostic.a78"
EXPECTED_MUHTARI_REVISION="363b2e338f69ad7a71c4c7df93f76eea6e6fed0a"
RELOCATED_RUN_ROOT=""

usage() {
  printf '%s\n' \
    "Usage: $0 --configure | --prepare-ci | --build | --tests REGEX | --relocated-tests REGEX | --docs | --emit-fixture PATH"
}

if (( $# == 0 )); then
  usage >&2
  exit 2
fi
MODE="$1"
if [[ "$MODE" == "--tests" || "$MODE" == "--relocated-tests" ||
      "$MODE" == "--emit-fixture" ]]; then
  if (( $# != 2 )); then usage >&2; exit 2; fi
  ARGUMENT="$2"
elif (( $# != 1 )); then
  usage >&2
  exit 2
fi

require_tool() {
  if ! command -v "$1" >/dev/null 2>&1; then
    printf 'error: required tool is unavailable: %s\n' "$1" >&2
    exit 2
  fi
}

validate_api8_cache_identity() {
  local cache="$API8_BUILD_DIR/CMakeCache.txt"
  if [[ ! -f "$cache" ]]; then
    printf '%s\n' 'error: exact API 8 build cache is missing' >&2
    return 1
  fi
  for identity in \
      'LIBFUTURO_ENABLE_MUHTARI:BOOL=ON' \
      'LIBFUTURO_MUHTARI_API_REVISION:STRING=8' \
      'LIBFUTURO_MUHTARI_CONFIGURED_API_REVISION:INTERNAL=8' \
      'LIBFUTURO_MUHTARI_CONFIGURED_VERSION:INTERNAL=0.12.0' \
      "LIBFUTURO_MUHTARI_CONFIGURED_SOURCE_REVISION:INTERNAL=$EXPECTED_MUHTARI_REVISION"; do
    if ! grep -Fqx "$identity" "$cache"; then
      printf 'error: cached API 8 package identity mismatch: %s\n' "$identity" >&2
      return 1
    fi
  done
}

validate_cached_api8() {
  local package_config="$INSTALL_PREFIX/lib/cmake/libfuturo/libfuturoConfig.cmake"
  validate_api8_cache_identity
  if [[ ! -f "$package_config" ]]; then
    printf '%s\n' 'error: installed API 8 package config is missing from the cached prefix' >&2
    return 1
  fi
  if ! grep -Fq '0.12.0' "$package_config" ||
     ! grep -Fq "$EXPECTED_MUHTARI_REVISION" "$package_config" ||
     ! grep -Fq '"8")' "$package_config"; then
    printf '%s\n' 'error: installed libfuturo package metadata does not match Muhtari API 8 0.12.0 pin' >&2
    return 1
  fi
  for archive in liblibfuturo.a libnesturbator.a libmuhtari.a; do
    if [[ ! -f "$INSTALL_PREFIX/lib/$archive" ]]; then
      printf 'error: pinned API 8 imported archive is missing from prefix: %s\n' "$archive" >&2
      return 1
    fi
  done
}

select_native_toolchain() {
  local os_name arch_name
  os_name="$(uname -s)"
  arch_name="$(uname -m)"
  if [[ "$os_name/$arch_name" != "Darwin/arm64" ]]; then
    printf 'error: PAL macOS host requires Darwin/arm64; found %s/%s\n' "$os_name" "$arch_name" >&2
    return 1
  fi
  require_tool xcrun
  C_COMPILER_PATH="$(xcrun --find clang)"
  SDK_PATH="$(xcrun --show-sdk-path)"
  if [[ -z "$C_COMPILER_PATH" || -z "$SDK_PATH" ]]; then
    printf '%s\n' 'error: xcrun did not provide the arm64 compiler and SDK' >&2
    return 1
  fi
}

prepare_pal_fixture() {
  require_tool grep
  require_tool make
  require_tool shasum
  require_tool awk
  require_tool stat
  validate_cached_api8
  mkdir -p "$PAL_BUILD_ROOT"
  make -C "$API8_BUILD_DIR" muhtari_api8_pal_consumer/fast
  local consumer="$API8_BUILD_DIR/muhtari_api8_pal_consumer"
  if [[ ! -x "$consumer" ]]; then
    printf '%s\n' 'error: API 8 PAL fixture consumer is missing after cached-target build' >&2
    return 1
  fi
  local identity output_bytes output_digest
  identity="$("$consumer" --emit-fixture "$FIXTURE_PATH")"
  printf '%s\n' "$identity"
  output_bytes="$(stat -f '%z' "$FIXTURE_PATH")"
  output_digest="$(shasum -a 256 "$FIXTURE_PATH" | awk '{print $1}')"
  if ! printf '%s\n' "$identity" | grep -Fqx \
      "muhtari_api8_pal_fixture_identity: bytes=$output_bytes sha256=$output_digest"; then
    printf '%s\n' 'error: PAL fixture identity output does not match its generated file' >&2
    return 1
  fi
}

configure_host_at() {
  local install_prefix="$1"
  local host_build_dir="$2"
  local isolate_package_lookup="$3"
  local -a cmake_args=(
    -S "$ROOT_DIR/tests/installed-macos-host"
    -B "$host_build_dir"
    -DCMAKE_BUILD_TYPE=Debug
    "-DCMAKE_C_COMPILER=$C_COMPILER_PATH"
    "-DCMAKE_OBJC_COMPILER=$C_COMPILER_PATH"
    -DCMAKE_OSX_ARCHITECTURES=arm64
    "-DCMAKE_OSX_SYSROOT=$SDK_PATH"
    -DCMAKE_FIND_USE_PACKAGE_REGISTRY=OFF
    -DCMAKE_FIND_USE_SYSTEM_PACKAGE_REGISTRY=OFF
    "-DEXPECTED_INSTALL_PREFIX=$install_prefix"
    "-DMUHTARI_FIXTURE_PATH=$FIXTURE_PATH"
    "-DMUHTARI_ORACLE_INCLUDE_DIR=$ROOT_DIR/tests/installed-consumer"
    "-DLF_MACOS_HOST_PROJECT_ROOT=$ROOT_DIR"
    "-DLF_MACOS_HOST_SOURCE_ROOT=$ROOT_DIR/src/macos-host"
    "-DCMAKE_PREFIX_PATH=$install_prefix"
    -DLF_HOST_PAL_PROFILE=ON
  )
  if [[ "$isolate_package_lookup" == yes ]]; then
    cmake "${cmake_args[@]}" -DCMAKE_FIND_USE_CMAKE_ENVIRONMENT_PATH=OFF
  else
    cmake "${cmake_args[@]}"
  fi
}

configure_host() {
  require_tool cmake
  require_tool ctest
  select_native_toolchain
  prepare_pal_fixture
  configure_host_at "$INSTALL_PREFIX" "$HOST_BUILD_DIR" no
  cmake --build "$HOST_BUILD_DIR" --parallel 2 --target \
    host_pal_session host_pal_timing host_audio_pal
}

prepare_ci() {
  local -a cmake_args
  require_tool cmake
  require_tool grep
  select_native_toolchain
  cmake_args=(
    -S "$ROOT_DIR"
    -B "$API8_BUILD_DIR"
    -DCMAKE_BUILD_TYPE=Debug
    "-DCMAKE_C_COMPILER=$C_COMPILER_PATH"
    "-DCMAKE_INSTALL_PREFIX=$INSTALL_PREFIX"
    -DFETCHCONTENT_QUIET=OFF
    -DLIBFUTURO_ENABLE_MUHTARI=ON
    -DLIBFUTURO_MUHTARI_API_REVISION=8
    -DCMAKE_OSX_ARCHITECTURES=arm64
    "-DCMAKE_OSX_SYSROOT=$SDK_PATH"
  )
  cmake "${cmake_args[@]}"
  validate_api8_cache_identity
  cmake --build "$API8_BUILD_DIR" --parallel 2 --target \
    libfuturo muhtari_api8_pal_consumer
  cmake --install "$API8_BUILD_DIR" --prefix "$INSTALL_PREFIX"
  validate_cached_api8
  printf '%s\n' 'macos_player_pal: prepare_ci=pass canonical_api8_route=not-run reason=host-prerequisite-only'
}

require_configured_host() {
  validate_cached_api8 || return 1
  local cache="$HOST_BUILD_DIR/CMakeCache.txt"
  if [[ ! -f "$cache" ]] ||
     ! grep -Fqx "EXPECTED_INSTALL_PREFIX:UNINITIALIZED=$INSTALL_PREFIX" "$cache" ||
     ! grep -Fqx 'LF_HOST_PAL_PROFILE:BOOL=ON' "$cache" ||
     ! grep -Fqx "MUHTARI_FIXTURE_PATH:UNINITIALIZED=$FIXTURE_PATH" "$cache"; then
    printf '%s\n' 'error: PAL host configure identity is missing or stale; run --configure first' >&2
    return 1
  fi
  if [[ ! -f "$FIXTURE_PATH" ]]; then
    printf '%s\n' 'error: generated PAL fixture is missing; run --configure first' >&2
    return 1
  fi
}

build_pal_host_test_targets() {
  local host_build_dir="$1"
  cmake --build "$host_build_dir" --parallel 2 --target \
    sign_libfuturo_pal_player product_app_supervisor \
    host_pal_session host_pal_timing host_audio_pal host_display \
    host_pal_controls installed_macos_host native_smoke_supervisor
}

cmake_cache_value() {
  local cache_path="$1"
  local key="$2"
  sed -n "s/^${key}:[^=]*=//p" "$cache_path" | tail -n 1
}

reject_original_prefix() {
  local host_build_dir="$1"
  local cache="$host_build_dir/CMakeCache.txt"
  local grep_status=0
  grep -R -Fq "$INSTALL_PREFIX" "$cache" "$host_build_dir/CMakeFiles" ||
    grep_status=$?
  if [[ "$grep_status" -eq 0 ]]; then
    printf '%s\n' 'error: the original API 8 prefix appears in the fresh moved-prefix host configuration' >&2
    return 1
  fi
  if [[ "$grep_status" -ne 1 ]]; then
    printf '%s\n' 'error: could not inspect the moved-prefix host configuration for original-prefix fallback' >&2
    return 1
  fi
}

cleanup_relocated_run() {
  local exit_status="$1"
  trap - EXIT
  if [[ -z "$RELOCATED_RUN_ROOT" ]]; then
    exit "$exit_status"
  fi
  case "$RELOCATED_RUN_ROOT" in
    "$PAL_BUILD_ROOT"/relocated.*) ;;
    *)
      printf 'error: refusing cleanup outside a unique relocated build directory: %s\n' \
        "$RELOCATED_RUN_ROOT" >&2
      exit 1
      ;;
  esac
  if [[ "$exit_status" -eq 0 ]]; then
    if [[ -d "$RELOCATED_RUN_ROOT" && ! -L "$RELOCATED_RUN_ROOT" ]]; then
      /bin/rm -rf "$RELOCATED_RUN_ROOT" || exit 1
    fi
  else
    printf 'macos_player_pal: relocated_failure_scratch=%s\n' \
      "$RELOCATED_RUN_ROOT" >&2
  fi
  exit "$exit_status"
}

run_relocated_tests() {
  local test_regex="$1"
  local moved_prefix moved_host cache cached_prefix cached_expected
  require_tool cmake
  require_tool ctest
  require_tool ditto
  require_tool grep
  require_tool mktemp
  select_native_toolchain
  prepare_pal_fixture

  RELOCATED_RUN_ROOT="$(mktemp -d "$PAL_BUILD_ROOT/relocated.XXXXXXXX")"
  trap 'cleanup_relocated_run "$?"' EXIT
  moved_prefix="$RELOCATED_RUN_ROOT/prefix"
  moved_host="$RELOCATED_RUN_ROOT/host"
  ditto "$INSTALL_PREFIX" "$moved_prefix"
  if [[ ! -f "$moved_prefix/lib/cmake/libfuturo/libfuturoConfig.cmake" ]]; then
    printf '%s\n' 'error: moved API 8 package config is missing after staging' >&2
    return 1
  fi

  configure_host_at "$moved_prefix" "$moved_host" yes
  cache="$moved_host/CMakeCache.txt"
  cached_prefix="$(cmake_cache_value "$cache" CMAKE_PREFIX_PATH)"
  cached_expected="$(cmake_cache_value "$cache" EXPECTED_INSTALL_PREFIX)"
  if [[ "$cached_prefix" != "$moved_prefix" ||
        "$cached_expected" != "$moved_prefix" ||
        "$(cmake_cache_value "$cache" LF_HOST_PAL_PROFILE)" != ON ||
        "$(cmake_cache_value "$cache" CMAKE_FIND_USE_PACKAGE_REGISTRY)" != OFF ||
        "$(cmake_cache_value "$cache" CMAKE_FIND_USE_SYSTEM_PACKAGE_REGISTRY)" != OFF ||
        "$(cmake_cache_value "$cache" CMAKE_FIND_USE_CMAKE_ENVIRONMENT_PATH)" != OFF ]]; then
    printf '%s\n' 'error: moved-prefix CMake cache identity or package isolation is incorrect' >&2
    return 1
  fi
  reject_original_prefix "$moved_host"

  build_pal_host_test_targets "$moved_host"
  printf 'macos_player_pal: relocated_prefix=%s package_identity=cached-api8 canonical_api8_route=unrun source_identity=not-canonical\n' \
    "$moved_prefix"
  ctest --test-dir "$moved_host" --output-on-failure --no-tests=error \
    -R "$test_regex"
}

case "$MODE" in
  --prepare-ci)
    prepare_ci
    ;;
  --configure)
    configure_host
    printf '%s\n' 'macos_player_pal: configure=pass source_identity=existing-pinned-cache fetch=disabled'
    ;;
  --tests)
    require_configured_host
    build_pal_host_test_targets "$HOST_BUILD_DIR"
    ctest --test-dir "$HOST_BUILD_DIR" --output-on-failure --no-tests=error -R "$ARGUMENT"
    ;;
  --relocated-tests)
    run_relocated_tests "$ARGUMENT"
    ;;
  --build)
    configure_host
    printf '%s\n' 'macos_player_pal: canonical_api8_route=unrun reason=no-git-boundary'
    ctest --test-dir "$HOST_BUILD_DIR" --output-on-failure --no-tests=error \
      -R '^(host_pal_(session|timing)|host_audio_pal)$'
    ;;
  --docs)
    require_tool grep
    grep -Fq 'muhtari-pal-v1' "$ROOT_DIR/docs/muhtari-profile.md"
    grep -Fq '3,546,894/71,051' "$ROOT_DIR/docs/muhtari-profile.md"
    grep -Fq '962' "$ROOT_DIR/docs/muhtari-profile.md"
    host_doc="$ROOT_DIR/docs/native-macos-host.md"
    grep -Fq 'PAL companion' "$host_doc"
    grep -Fq 'Button 2' "$host_doc"
    grep -Fq 'console Reset' "$host_doc"
    grep -Fq 'media import' "$host_doc"
    grep -Fq 'persistent game saves' "$host_doc"
    grep -Fq 'machine snapshots' "$host_doc"
    grep -Fq 'approximate and uncalibrated' "$host_doc"
    grep -Fq 'generated diagnostic' "$host_doc"
    printf '%s\n' 'macos_player_pal: profile_documentation=pass'
    ;;
  --emit-fixture)
    validate_cached_api8
    consumer="$API8_BUILD_DIR/muhtari_api8_pal_consumer"
    if [[ ! -x "$consumer" ]]; then
      printf '%s\n' 'error: API 8 PAL fixture consumer is missing; run --configure first' >&2
      exit 1
    fi
    "$consumer" --emit-fixture "$ARGUMENT"
    ;;
  *)
    usage >&2
    exit 2
    ;;
esac

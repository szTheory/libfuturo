#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SDK_BUILD="$ROOT_DIR/build/macos-player-sdk"
PRODUCT_PREFIX="$ROOT_DIR/build/macos-player-prefix"
PRODUCT_ONLY_BUILD="$ROOT_DIR/build/macos-player-product-only"
HOST_BUILD="$ROOT_DIR/build/macos-player"
DOC_PATH="$ROOT_DIR/docs/native-macos-host.md"
FIXTURE_SHA256=783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256

usage() {
  cat <<'USAGE'
Usage:
  ./scripts/check-macos-player.sh --build
  ./scripts/check-macos-player.sh --package [--skip-launch]
  ./scripts/check-macos-player.sh --tests REGEX
  ./scripts/check-macos-player.sh --docs
USAGE
}

fail() {
  printf 'macOS player check: %s\n' "$1" >&2
  exit 1
}

require_doc_text() {
  local text="$1"
  grep -Fq -- "$text" "$DOC_PATH" ||
    fail "product documentation is missing a required instruction: $text"
}

check_docs() {
  [[ -f "$DOC_PATH" ]] || fail "product documentation is missing"
  require_doc_text './scripts/check-macos-player.sh --build'
  require_doc_text 'libfuturo_player.app'
  require_doc_text 'caller-selected local A78'
  require_doc_text 'canceling the initial picker leaves the app idle'
  require_doc_text 'canceling a replacement picker preserves the active session'
  require_doc_text 'Arrow keys'
  require_doc_text 'Space'
  require_doc_text 'W / A / S / D'
  require_doc_text 'Mute'
  require_doc_text 'Unmute'
  require_doc_text 'MUHTARI-PALETTE-NOTICES.md'
  require_doc_text 'macOS arm64'
  require_doc_text 'save-media or snapshot support'
  require_doc_text 'trusted in-process core'
  require_doc_text 'local development bundle'
  require_doc_text 'public distribution'
  require_doc_text 'signing'
  require_doc_text 'notarization'
  # shellcheck disable=SC2088 # Check the literal documentation path.
  require_doc_text '~/Applications'
  require_doc_text 'pending'
  if grep -Eq '^open .*--args.*--content|--args[[:space:]]+--content' \
      "$DOC_PATH"; then
    fail "product documentation contains a content-argument launch recipe"
  fi
  printf '%s\n' 'product_documentation: result=pass'
}

cmake_cache_value() {
  local cache_path="$1"
  local key="$2"
  sed -n "s/^${key}:[^=]*=//p" "$cache_path" | tail -n 1
}

prepare_dedicated_build() {
  local build_path="$1"
  local requires_objc="$2"
  local cache_path="$build_path/CMakeCache.txt"
  [[ -f "$cache_path" ]] || return 0
  local cached_c cached_objc cached_sdk cached_arch
  cached_c="$(cmake_cache_value "$cache_path" CMAKE_C_COMPILER)"
  cached_objc="$(cmake_cache_value "$cache_path" CMAKE_OBJC_COMPILER)"
  cached_sdk="$(cmake_cache_value "$cache_path" CMAKE_OSX_SYSROOT)"
  cached_arch="$(cmake_cache_value "$cache_path" CMAKE_OSX_ARCHITECTURES)"
  if [[ "$cached_c" != "$clang_path" ||
        "$cached_sdk" != "$sdk_path" ||
        "$cached_arch" != arm64 ||
        ( "$requires_objc" = yes && "$cached_objc" != "$clang_path" ) ]]; then
    case "$build_path" in
      "$ROOT_DIR"/build/macos-player|"$ROOT_DIR"/build/macos-player-*) ;;
      *) fail "refusing to reset a build directory outside the player build tree" ;;
    esac
    rm -rf "$build_path"
  fi
}

build_player() {
  command -v cmake >/dev/null 2>&1 || fail "cmake is unavailable"
  command -v ctest >/dev/null 2>&1 || fail "ctest is unavailable"
  command -v xcrun >/dev/null 2>&1 || fail "xcrun is unavailable"
  local clang_path sdk_path
  clang_path="$(xcrun --find clang)"
  sdk_path="$(xcrun --show-sdk-path)"
  [[ -x "$clang_path" && -d "$sdk_path" ]] ||
    fail "the selected Apple clang or macOS SDK is unavailable"
  prepare_dedicated_build "$SDK_BUILD" no
  prepare_dedicated_build "$PRODUCT_ONLY_BUILD" yes
  prepare_dedicated_build "$HOST_BUILD" yes
  case "$PRODUCT_PREFIX" in
    "$ROOT_DIR"/build/macos-player-prefix) rm -rf "$PRODUCT_PREFIX" ;;
    *) fail "refusing to reset a package prefix outside the player build tree" ;;
  esac
  cmake -S "$ROOT_DIR" -B "$SDK_BUILD" \
    -DCMAKE_BUILD_TYPE=Debug \
    -DCMAKE_C_COMPILER="$clang_path" \
    -DCMAKE_OSX_ARCHITECTURES=arm64 \
    -DCMAKE_OSX_SYSROOT="$sdk_path" \
    -DBUILD_TESTING=ON \
    -DLIBFUTURO_ENABLE_MUHTARI=ON \
    -DLIBFUTURO_MUHTARI_API_REVISION=7 \
    -DLIBFUTURO_ENABLE_GABBABOY=OFF
  grep -Fqx 'LIBFUTURO_ENABLE_MUHTARI:BOOL=ON' "$SDK_BUILD/CMakeCache.txt" ||
    fail "the SDK build did not enable the Muhtari profile"
  grep -Fqx 'LIBFUTURO_MUHTARI_API_REVISION:STRING=7' \
    "$SDK_BUILD/CMakeCache.txt" ||
    fail "the SDK build did not select Muhtari API 7"
  grep -Fqx 'LIBFUTURO_ENABLE_GABBABOY:BOOL=OFF' \
    "$SDK_BUILD/CMakeCache.txt" ||
    fail "the SDK build unexpectedly enabled GabbaBoy"
  cmake --build "$SDK_BUILD" --target libfuturo muhtari_session --parallel 2
  cmake --install "$SDK_BUILD" --prefix "$PRODUCT_PREFIX"

  local fixture fixture_log fixture_bytes fixture_digest
  fixture="$HOST_BUILD/muhtari-diagnostic.a78"
  fixture_log="$HOST_BUILD/muhtari-fixture-generation.log"
  mkdir -p "$HOST_BUILD"
  "$SDK_BUILD/muhtari_session" --emit-fixture "$fixture" > "$fixture_log"
  grep -Fqx \
    'muhtari_fixture: bytes=16512 source=project-authored-C-generator license=Apache-2.0 output=build-only result=pass' \
    "$fixture_log" || fail "generated diagnostic provenance is invalid"
  fixture_bytes="$(wc -c < "$fixture" | tr -d '[:space:]')"
  fixture_digest="$(shasum -a 256 "$fixture" | awk '{print $1}')"
  [[ "$fixture_bytes" = 16512 ]] || fail "generated diagnostic size is invalid"
  [[ "$fixture_digest" = "$FIXTURE_SHA256" ]] ||
    fail "generated diagnostic digest does not match the checked source fixture"

  cmake -S "$ROOT_DIR/src/macos-host" -B "$PRODUCT_ONLY_BUILD" \
    -DLF_MACOS_HOST_INSTALL_PREFIX="$PRODUCT_PREFIX" \
    -DCMAKE_PREFIX_PATH="$PRODUCT_PREFIX" \
    -DCMAKE_C_COMPILER="$clang_path" \
    -DCMAKE_OBJC_COMPILER="$clang_path" \
    -DCMAKE_OSX_SYSROOT="$sdk_path" \
    -DBUILD_TESTING=OFF \
    -DCMAKE_BUILD_TYPE=Debug \
    -DCMAKE_OSX_ARCHITECTURES=arm64
  cmake --build "$PRODUCT_ONLY_BUILD" --target libfuturo_player --parallel 2
  if grep -Eq '^(MUHTARI_FIXTURE_PATH|MUHTARI_ORACLE_INCLUDE_DIR):' \
      "$PRODUCT_ONLY_BUILD/CMakeCache.txt"; then
    fail "product-only configuration unexpectedly depends on test fixture inputs"
  fi

  cmake -S "$ROOT_DIR/tests/installed-macos-host" -B "$HOST_BUILD" \
    -DLF_MACOS_HOST_SOURCE_ROOT="$ROOT_DIR/src/macos-host" \
    -DLF_MACOS_HOST_PROJECT_ROOT="$ROOT_DIR" \
    -DEXPECTED_INSTALL_PREFIX="$PRODUCT_PREFIX" \
    -DMUHTARI_FIXTURE_PATH="$fixture" \
    -DMUHTARI_ORACLE_INCLUDE_DIR="$ROOT_DIR/tests/installed-consumer" \
    -DCMAKE_PREFIX_PATH="$PRODUCT_PREFIX" \
    -DCMAKE_C_COMPILER="$clang_path" \
    -DCMAKE_OBJC_COMPILER="$clang_path" \
    -DCMAKE_OSX_SYSROOT="$sdk_path" \
    -DCMAKE_BUILD_TYPE=Debug \
    -DCMAKE_OSX_ARCHITECTURES=arm64
  cmake --build "$HOST_BUILD" --parallel 2

  local app_bundle
  app_bundle="$HOST_BUILD/libfuturo_player.app"
  [[ -d "$app_bundle" ]] || fail "product app bundle was not built"
  [[ -f "$app_bundle/Contents/Resources/Notices/LibFuturo/LICENSE" ]] ||
    fail "project license is missing from the product bundle"
  [[ -f "$app_bundle/Contents/Resources/Notices/Muhtari/LICENSE" ]] ||
    fail "Muhtari license is missing from the product bundle"
  [[ -f "$app_bundle/Contents/Resources/Notices/Muhtari/THIRD-PARTY-NOTICES.md" ]] ||
    fail "Muhtari third-party notices are missing from the product bundle"
  [[ -f "$app_bundle/Contents/Resources/Notices/MUHTARI-PALETTE-NOTICES.md" ]] ||
    fail "palette provenance notice is missing from the product bundle"
  if find "$app_bundle" -type f -name '*.a78' -print -quit | grep -q .; then
    fail "generated or user A78 content entered the product bundle"
  fi
  printf '%s\n' 'macos_player_build: product-only=pass installed-consumer=pass notices=pass content-free=pass'
}

if [[ $# -lt 1 ]]; then
  usage >&2
  exit 2
fi

mode="$1"
shift
case "$mode" in
  --build)
    [[ $# -eq 0 ]] || { usage >&2; exit 2; }
    build_player
    ;;
  --package)
    [[ $# -eq 0 || ( $# -eq 1 && "$1" = --skip-launch ) ]] || { usage >&2; exit 2; }
    [[ -d "$PRODUCT_ONLY_BUILD/libfuturo_player.app" ]] ||
      fail "product app is unavailable; run --build first"
    [[ -x "$HOST_BUILD/product_app_supervisor" ]] ||
      fail "product app supervisor is unavailable; run --build first"
    "$ROOT_DIR/scripts/package-macos-player.sh" "$@"
    ;;
  --tests)
    [[ $# -eq 1 && -n "$1" ]] || { usage >&2; exit 2; }
    [[ -d "$HOST_BUILD" ]] || fail "build output is unavailable; run --build first"
    ctest --test-dir "$HOST_BUILD" --no-tests=error \
      -R "$1" --output-on-failure
    ;;
  --docs)
    [[ $# -eq 0 ]] || { usage >&2; exit 2; }
    check_docs
    ;;
  -h|--help)
    usage
    ;;
  *)
    usage >&2
    exit 2
    ;;
esac

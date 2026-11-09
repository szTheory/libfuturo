#!/usr/bin/env bash
set -euo pipefail

readonly SDK_IMAGE='emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894'
readonly SDK_PLATFORM='linux/amd64'

usage() {
  cat <<'USAGE'
Usage: scripts/check-browser-package.sh --compile-only
       scripts/check-browser-package.sh --package-only

Builds the exact Muhtari API 8 adapter and package archive with the digest-pinned
Emscripten 7.0.0 SDK image. The package mode also installs, relocates and inspects
the exported browser package.
USAGE
}

if [[ $# -ne 1 || ( "$1" != '--compile-only' && "$1" != '--package-only' ) ]]; then
  usage >&2
  exit 2
fi
PACKAGE_ONLY=false
if [[ "$1" == '--package-only' ]]; then
  PACKAGE_ONLY=true
fi
readonly PACKAGE_ONLY

readonly ROOT_DIR="$(git rev-parse --show-toplevel 2>/dev/null || true)"
if [[ -z "$ROOT_DIR" ]]; then
  printf '%s\n' 'error: could not determine the repository root' >&2
  exit 2
fi
readonly SOURCE_REVISION="$(git -C "$ROOT_DIR" rev-parse HEAD)"
if [[ -n "$(git -C "$ROOT_DIR" status --porcelain --untracked-files=all)" ]]; then
  printf '%s\n' \
    'error: browser package builds require a clean checkout so the source SHA matches the compiled files' >&2
  git -C "$ROOT_DIR" status --short >&2
  exit 2
fi

readonly RUN_ID="$(date -u +%Y%m%dT%H%M%SZ)-$$"
readonly RUN_DIR="$ROOT_DIR/build/browser-package/$RUN_ID"
readonly SOURCE_DIR="$RUN_DIR/source"
readonly EVIDENCE_DIR="$RUN_DIR/evidence"
readonly ROUTE_LOG="$EVIDENCE_DIR/compile-route.log"

if ! (cd "$ROOT_DIR" && git check-ignore -q build/browser-package/route/evidence.log); then
  printf '%s\n' 'error: build/ is not ignored; refusing to write generated browser artifacts there' >&2
  exit 2
fi
mkdir -p "$EVIDENCE_DIR" "$SOURCE_DIR"
if ! git -C "$ROOT_DIR" archive --format=tar "$SOURCE_REVISION" |
    tar -xf - -C "$SOURCE_DIR"; then
  printf '%s\n' 'error: could not materialize the committed source snapshot' >&2
  exit 1
fi

printf 'SDK image: %s\n' "$SDK_IMAGE"
printf 'Requested image platform: %s\n' "$SDK_PLATFORM"
printf 'Docker daemon platform: %s\n' "$(docker info --format '{{.OSType}}/{{.Architecture}}')"
if [[ "$(docker info --format '{{.OSType}}/{{.Architecture}}')" != "$SDK_PLATFORM" ]]; then
  printf 'Platform emulation: enabled by Docker for the %s image\n' "$SDK_PLATFORM"
fi
printf 'LibFuturo source revision: %s\n' "$SOURCE_REVISION"
printf '%s\n' 'Build source: read-only archive of that committed revision'
printf 'Run directory: %s\n' "${RUN_DIR#"$ROOT_DIR"/}"

if ! docker pull --platform "$SDK_PLATFORM" "$SDK_IMAGE" >"$EVIDENCE_DIR/image-pull.log" 2>&1; then
  cat "$EVIDENCE_DIR/image-pull.log" >&2
  printf 'error: could not pull required SDK image; diagnostics: %s\n' \
    "${EVIDENCE_DIR#"$ROOT_DIR"/}/image-pull.log" >&2
  exit 1
fi
cat "$EVIDENCE_DIR/image-pull.log"

readonly RESOLVED_IMAGE_PLATFORM="$(docker image inspect --format '{{.Os}}/{{.Architecture}}' "$SDK_IMAGE")"
if [[ "$RESOLVED_IMAGE_PLATFORM" != "$SDK_PLATFORM" ]]; then
  printf 'error: pinned image resolved to %s, expected %s\n' \
    "$RESOLVED_IMAGE_PLATFORM" "$SDK_PLATFORM" >&2
  exit 1
fi
printf 'Resolved image platform: %s\n' "$RESOLVED_IMAGE_PLATFORM"

set +e
docker run --rm --platform "$SDK_PLATFORM" \
  -e LIBFUTURO_SDK_IMAGE="$SDK_IMAGE" \
  -e LIBFUTURO_SDK_PLATFORM="$SDK_PLATFORM" \
  -e LIBFUTURO_SOURCE_REVISION="$SOURCE_REVISION" \
  -e LIBFUTURO_PACKAGE_ONLY="$PACKAGE_ONLY" \
  -v "$SOURCE_DIR:/src:ro" \
  -v "$RUN_DIR:/work" \
  -w /src \
  "$SDK_IMAGE" \
  bash -lc '
    set -euo pipefail
    printf "SDK image: %s\n" "$LIBFUTURO_SDK_IMAGE"
    printf "Requested platform: %s\n" "$LIBFUTURO_SDK_PLATFORM"
    printf "Container architecture: %s\n" "$(uname -m)"
    printf "emcc version:\n"
    emcc --version
    printf "Emscripten version: %s\n" "$(emcc --version | sed -n "1p")"
    printf "CMake version:\n"
    cmake --version | sed -n "1p"

    CONFIGURE_PACKAGE_FLAGS=()
    if [[ "$LIBFUTURO_PACKAGE_ONLY" == true ]]; then
      CONFIGURE_PACKAGE_FLAGS+=(
        -DCMAKE_INSTALL_PREFIX=/work/stage
        -DLIBFUTURO_WEB_TEST_PREFIX=/work/relocated
      )
    fi
    emcmake cmake -S /src -B /work/build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_EXPORT_COMPILE_COMMANDS=ON \
      -DBUILD_TESTING=ON \
      -DFETCHCONTENT_QUIET=OFF \
      -DLIBFUTURO_BUILD_WEB=ON \
      -DLIBFUTURO_ENABLE_MUHTARI=ON \
      -DLIBFUTURO_MUHTARI_API_REVISION=8 \
      "-DLIBFUTURO_WEB_TEST_IDENTITY=$LIBFUTURO_PACKAGE_ONLY" \
      "-DLIBFUTURO_WEB_SDK_IMAGE=$LIBFUTURO_SDK_IMAGE" \
      "-DLIBFUTURO_WEB_SDK_PLATFORM=$LIBFUTURO_SDK_PLATFORM" \
      "-DLIBFUTURO_WEB_SOURCE_REVISION=$LIBFUTURO_SOURCE_REVISION" \
      "${CONFIGURE_PACKAGE_FLAGS[@]}"

    printf "\nEffective CMake compiler and flags:\n"
    grep -E "^(CMAKE_C_COMPILER:FILEPATH|CMAKE_C_COMPILER:STRING|CMAKE_C_FLAGS(:|_)|CMAKE_EXE_LINKER_FLAGS(:|_)|CMAKE_STATIC_LINKER_FLAGS(:|_)|CMAKE_SYSTEM_NAME:|CMAKE_SYSTEM_PROCESSOR:)" /work/build/CMakeCache.txt || true
    printf "\nActual selected source compile commands:\n"
    grep -n -A 4 -E "src/(synthetic|muhtari_adapter)\\.c|muhtari-src/.*/src/.*\\.c" /work/build/compile_commands.json

    cmake --build /work/build --target libfuturo_web --verbose

    test -s /work/build/libfuturo-web.a
    find /work/build/CMakeFiles/libfuturo_web.dir -type f \
      -name "*muhtari_adapter.c.o" -print -quit | grep -q .
    grep -Fq "/src/src/muhtari_adapter.c" /work/build/compile_commands.json
    if ! grep -Eq "muhtari-src/.*/src/[^\"]+\\.c" /work/build/compile_commands.json; then
      printf "%s\n" "error: the selected Muhtari source has no actual compiler entry" >&2
      exit 3
    fi

    ctest --test-dir /work/build -R "^web_package_graph$" --output-on-failure

    if [[ "$LIBFUTURO_PACKAGE_ONLY" == true ]]; then
      cmake --build /work/build --target web_snapshot_identity_probe --verbose
      ctest --test-dir /work/build -R "^web_snapshot_cross_runtime_identity$" --output-on-failure
      cmake --install /work/build --prefix /work/stage
      test -s /work/stage/lib/libfuturo-web.a
      test -s /work/stage/lib/libmuhtari.a
      test -f /work/stage/lib/cmake/libfuturo-web/libfuturo_webConfig.cmake
      test -f /work/stage/lib/cmake/muhtari/muhtariConfig.cmake
      if find /work/stage -iname "*nesturbator*" -print -quit | grep -q .; then
        printf "%s\n" "error: browser staging prefix contains a Nesturbator artifact" >&2
        exit 4
      fi
      mv /work/stage /work/relocated
      ctest --test-dir /work/build -R "^web_package_export$" --output-on-failure
    fi

    printf "\nExact package compile result: source=%s api=8 revision=%s archive=libfuturo-web.a graph=pass\n" \
      "$LIBFUTURO_SOURCE_REVISION" \
      "d58f125297c4d63a7a8108112a5eafff6f53a76a"
    if [[ "$LIBFUTURO_PACKAGE_ONLY" == true ]]; then
      printf "Relocated package result: prefix=/work/relocated identity=pass nesturbator=absent\n"
    fi
  ' 2>&1 | tee "$ROUTE_LOG"
route_status=${PIPESTATUS[0]}
set -e

if (( route_status != 0 )); then
  printf 'error: Emscripten package compile failed (status %s); diagnostics: %s\n' \
    "$route_status" "${ROUTE_LOG#"$ROOT_DIR"/}" >&2
  exit "$route_status"
fi

printf 'Result: PASS; compile log: %s\n' "${ROUTE_LOG#"$ROOT_DIR"/}"

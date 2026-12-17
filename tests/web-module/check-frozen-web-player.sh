#!/usr/bin/env bash
# Compile-only check that the frozen API 7 web player (examples/web-player)
# still builds against the current header and adapter. Opens no browser.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
readonly ROOT_DIR
readonly WORK_DIR="$ROOT_DIR/build/frozen-web-player"
readonly SDK_IMAGE='emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894'
readonly SDK_PLATFORM='linux/amd64'
readonly CONTAINER="libfuturo-frozen-web-player-$$"

if ! docker info >/dev/null 2>&1; then
  printf '%s\n' 'error: Docker must be running for the pinned Emscripten build' >&2
  exit 2
fi
if ! docker image inspect "$SDK_IMAGE" >/dev/null 2>&1; then
  docker pull --platform "$SDK_PLATFORM" "$SDK_IMAGE"
fi

SOURCE_REVISION="$(git -C "$ROOT_DIR" rev-parse HEAD)"
readonly SOURCE_REVISION
mkdir -p "$WORK_DIR"

# Remove only the container this run created.
client=''
cleanup() {
  if [[ -n "$client" ]]; then kill -KILL "$client" 2>/dev/null || true; fi
  docker rm -f "$CONTAINER" >/dev/null 2>&1 || true
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

# In the background: bash holds traps back while a foreground command runs.
# --init passes signals on to the build inside the container.
docker run --rm --init --name "$CONTAINER" \
  --label 'com.libfuturo.project=libfuturo' \
  --label 'com.libfuturo.task=browser-player' \
  --platform "$SDK_PLATFORM" \
  --mount "type=bind,source=$ROOT_DIR,target=/src,readonly" \
  --mount "type=bind,source=$WORK_DIR,target=/work" \
  -e "SOURCE_REVISION=$SOURCE_REVISION" \
  -e "SDK_IMAGE=$SDK_IMAGE" \
  -e "SDK_PLATFORM=$SDK_PLATFORM" \
  "$SDK_IMAGE" bash -c '
    set -euo pipefail
    emcmake cmake -S /src -B /work/lib -DCMAKE_BUILD_TYPE=Release \
      -DBUILD_TESTING=OFF \
      -DLIBFUTURO_BUILD_WEB=ON \
      -DLIBFUTURO_ENABLE_MUHTARI=ON \
      -DLIBFUTURO_MUHTARI_API_REVISION=7 \
      "-DLIBFUTURO_WEB_SDK_IMAGE=$SDK_IMAGE" \
      "-DLIBFUTURO_WEB_SDK_PLATFORM=$SDK_PLATFORM" \
      "-DLIBFUTURO_WEB_SOURCE_REVISION=$SOURCE_REVISION"
    cmake --build /work/lib --parallel
    rm -rf /work/prefix /work/player
    cmake --install /work/lib --prefix /work/prefix
    emcmake cmake -S /src/examples/web-player -B /work/player \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_FIND_USE_PACKAGE_REGISTRY=OFF \
      -DCMAKE_FIND_USE_SYSTEM_PACKAGE_REGISTRY=OFF \
      -DEXPECTED_INSTALL_PREFIX=/work/prefix \
      -DEXPECTED_MUHTARI_API_REVISION=7
    cmake --build /work/player --target libfuturo_web_player
    test -s /work/player/assets/player-wasm.wasm
    test -s /work/player/assets/player-wasm.mjs
  ' &
client=$!
wait "$client"
client=''
printf '%s\n' 'frozen API 7 web player: build pass'

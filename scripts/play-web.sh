#!/usr/bin/env bash
# Build the browser player and its pinned cores (Muhtari, Nesturbator,
# GeoSatchel, GabbaBoy and Cogmaster, pinned Emscripten), add DuoSpool's
# published PC Engine provider, Genewhip and AweBird, serve it on loopback
# and open it in Google Chrome.
#   scripts/play-web.sh [--no-open | --build-only]
set -euo pipefail

usage() {
  printf '%s\n' 'Usage: scripts/play-web.sh [--no-open | --build-only]' >&2
}

MODE=open
if [[ $# -gt 1 ]]; then usage; exit 2; fi
case "${1:-}" in
  '') ;;
  --no-open) MODE=serve ;;
  --build-only) MODE=build ;;
  *) usage; exit 2 ;;
esac

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
readonly MODE ROOT_DIR
readonly WORK_DIR="$ROOT_DIR/build/browser-player"
readonly SDK_IMAGE='emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894'
readonly SDK_PLATFORM='linux/amd64'
readonly CONTAINER="libfuturo-web-player-$$"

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

# Remove only the container this run created. The third, fourth and fifth cores'
# builds remove their own when they are told to stop.
client=''
module_build=''
cleanup() {
  if [[ -n "$client" ]]; then kill -KILL "$client" 2>/dev/null || true; fi
  docker rm -f "$CONTAINER" >/dev/null 2>&1 || true
  if [[ -n "$module_build" ]]; then
    kill -TERM "$module_build" 2>/dev/null || true
    wait "$module_build" 2>/dev/null || true
    module_build=''
  fi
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
      -DLIBFUTURO_MUHTARI_API_REVISION=8 \
      -DLIBFUTURO_WEB_PLAYER_CORE=ON \
      "-DLIBFUTURO_WEB_SDK_IMAGE=$SDK_IMAGE" \
      "-DLIBFUTURO_WEB_SDK_PLATFORM=$SDK_PLATFORM" \
      "-DLIBFUTURO_WEB_SOURCE_REVISION=$SOURCE_REVISION"
    cmake --build /work/lib --parallel
    rm -rf /work/prefix
    cmake --install /work/lib --prefix /work/prefix
    emcmake cmake -S /src/examples/browser-player -B /work/player \
      -DCMAKE_BUILD_TYPE=Release -DEXPECTED_INSTALL_PREFIX=/work/prefix \
      -DLFWEB_CORE=a7800
    cmake --build /work/player --parallel

    # Second core: its own source pin, install prefix and player build.
    emcmake cmake -S /src -B /work/lib-nes -DCMAKE_BUILD_TYPE=Release \
      -DBUILD_TESTING=OFF \
      -DLIBFUTURO_BUILD_WEB=ON \
      -DLIBFUTURO_WEB_CORE=nesturbator \
      -DLIBFUTURO_ENABLE_MUHTARI=OFF \
      -DLIBFUTURO_WEB_PLAYER_CORE=OFF \
      "-DLIBFUTURO_WEB_SDK_IMAGE=$SDK_IMAGE" \
      "-DLIBFUTURO_WEB_SDK_PLATFORM=$SDK_PLATFORM" \
      "-DLIBFUTURO_WEB_SOURCE_REVISION=$SOURCE_REVISION"
    cmake --build /work/lib-nes --parallel
    rm -rf /work/prefix-nes
    cmake --install /work/lib-nes --prefix /work/prefix-nes
    emcmake cmake -S /src/examples/browser-player -B /work/player-nes \
      -DCMAKE_BUILD_TYPE=Release -DEXPECTED_INSTALL_PREFIX=/work/prefix-nes \
      -DLFWEB_CORE=nes
    cmake --build /work/player-nes --parallel

    # The same package checks, selecting the NES core and exact tuple.
    if command -v llvm-nm >/dev/null 2>&1; then
      NES_NM=$(command -v llvm-nm)
    elif [ -x /emsdk/upstream/bin/llvm-nm ]; then
      NES_NM=/emsdk/upstream/bin/llvm-nm
    else
      NES_NM=$(command -v nm)
    fi
    test -n "$NES_NM"
    printf "Checking the NES package graph with %s\n" "$NES_NM"
    cmake -S /src/tests/web-package -B /work/package-graph-nes \
      -DLIBFUTURO_WEB_GRAPH_ONLY=ON \
      -DLIBFUTURO_WEB_BUILD_DIR=/work/lib-nes \
      -DLIBFUTURO_WEB_SOURCE_DIR=/src \
      -DLIBFUTURO_WEB_ARCHIVE=/work/lib-nes/libfuturo-web.a \
      "-DLIBFUTURO_WEB_NM=$NES_NM" \
      -DLIBFUTURO_WEB_CORE=nesturbator \
      -DEXPECTED_WEB_CORE=nesturbator
    NES_BUILD_ID=$(sed -nE \
      "s/^set\\(libfuturo_web_BUILD_ID \"([^\"]+)\"\\)$/\\1/p" \
      /work/prefix-nes/lib/cmake/libfuturo-web/libfuturo_webConfig.cmake)
    test -n "$NES_BUILD_ID"
    cmake -S /src/tests/web-package -B /work/package-export-nes \
      -DEXPECTED_WEB_PREFIX=/work/prefix-nes \
      -DLIBFUTURO_WEB_CORE=nesturbator \
      -DEXPECTED_WEB_CORE=nesturbator \
      -DEXPECTED_WEB_API_REVISION=1 \
      "-DEXPECTED_WEB_BUILD_ID=$NES_BUILD_ID" \
      "-DEXPECTED_WEB_SOURCE_REVISION=$SOURCE_REVISION"

    rm -rf /work/dist
    mkdir -p /work/dist
    cp /work/player/libfuturo-a7800.mjs /work/player/libfuturo-a7800.wasm \
      /work/player/index.html /work/player/boot.mjs /work/player/page.mjs \
      /work/player/recents.mjs /work/player/home.mjs /work/player/locale.mjs /work/player/icons.mjs \
      /work/player/player.css /work/player/libfuturo-player.mjs \
      /work/player/hosted.html /work/player/hosted.mjs /work/player/hosted.css \
      /work/player/saves.mjs /work/player/states.mjs /work/player/audio-worklet.mjs \
      /work/player/core-protocol.mjs /work/player/pacing.mjs \
      /work/player/in-process-host.mjs /work/player/core-worker.mjs \
      /work/player/worker-host.mjs \
      /work/player/futuroplayer-logo-one-color-white.svg \
      /work/player/futuroplayer-symbol-one-color-white.svg \
      /work/player/NOTICE.md /work/player/LICENSE /work/dist/
    cp /work/player-nes/libfuturo-nes.mjs /work/player-nes/libfuturo-nes.wasm \
      /work/dist/
    for artifact in libfuturo-a7800.mjs libfuturo-a7800.wasm \
        libfuturo-nes.mjs libfuturo-nes.wasm index.html boot.mjs page.mjs \
        recents.mjs home.mjs locale.mjs icons.mjs \
        player.css libfuturo-player.mjs saves.mjs states.mjs audio-worklet.mjs \
        hosted.html hosted.mjs hosted.css \
        core-protocol.mjs pacing.mjs in-process-host.mjs \
        core-worker.mjs worker-host.mjs \
        futuroplayer-logo-one-color-white.svg futuroplayer-symbol-one-color-white.svg \
        NOTICE.md LICENSE; do
      test -s "/work/dist/$artifact"
    done
  ' &
client=$!
wait "$client"
client=''

# Third core: Neo Geo Pocket Color, from GeoSatchel's public tag.
NGPC_DIR="$WORK_DIR/geosatchel"
bash "$ROOT_DIR/scripts/build-web-geosatchel.sh" "$NGPC_DIR" &
module_build=$!
wait "$module_build"
module_build=''
cp "$NGPC_DIR/libfuturo-ngpc.mjs" "$NGPC_DIR/libfuturo-ngpc.wasm" "$WORK_DIR/dist/"
# The Emscripten licence in NOTICE.md names its authors file.
cp "$NGPC_DIR/licenses/emscripten/AUTHORS" "$WORK_DIR/dist/EMSCRIPTEN-AUTHORS.txt"

# Fourth core: Game Boy and Game Boy Color, from GabbaBoy's public tag.
GB_DIR="$WORK_DIR/gabbaboy"
bash "$ROOT_DIR/scripts/build-web-gabbaboy.sh" "$GB_DIR" &
module_build=$!
wait "$module_build"
module_build=''
cp "$GB_DIR/libfuturo-gb.mjs" "$GB_DIR/libfuturo-gb.wasm" "$WORK_DIR/dist/"

# Fifth core: Master System and Game Gear, from Cogmaster's public tag.
SMS_DIR="$WORK_DIR/cogmaster"
bash "$ROOT_DIR/scripts/build-web-cogmaster.sh" "$SMS_DIR" &
module_build=$!
wait "$module_build"
module_build=''
cp "$SMS_DIR/libfuturo-sms.mjs" "$SMS_DIR/libfuturo-sms.wasm" "$WORK_DIR/dist/"

# Sixth core: TurboGrafx-16 and PC Engine, DuoSpool's published provider.
PCE_DIR="$WORK_DIR/duospool"
bash "$ROOT_DIR/scripts/build-web-duospool.sh" "$PCE_DIR"
cp "$PCE_DIR/libfuturo-pce.mjs" "$PCE_DIR/libfuturo-pce.wasm" \
  "$PCE_DIR/candidate.mjs" "$PCE_DIR/facade.mjs" "$WORK_DIR/dist/"

# Seventh core: Mega Drive / Genesis, built from Genewhip's public tag.
MD_DIR="$WORK_DIR/genewhip"
bash "$ROOT_DIR/scripts/build-web-genewhip.sh" "$MD_DIR"
cp "$MD_DIR/libfuturo-md.mjs" "$MD_DIR/libfuturo-md.wasm" "$WORK_DIR/dist/"

# Eighth core: WonderSwan and Color, AweBird with the CC0 Metis boot firmware.
WS_DIR="$WORK_DIR/awebird"
bash "$ROOT_DIR/scripts/build-web-awebird.sh" "$WS_DIR"
cp "$WS_DIR/libfuturo-ws.mjs" "$WS_DIR/libfuturo-ws.wasm" "$WORK_DIR/dist/"

trap - EXIT INT TERM
cleanup

# The manifest runs on the host after the builds: the container has no Node,
# and the manifest names every shipped file with its digest and core identity.
node "$ROOT_DIR/examples/browser-player/make-manifest.mjs" --dir "$WORK_DIR/dist"

if [[ "$MODE" == build ]]; then
  printf 'Built %s\n' 'build/browser-player/dist'
  exit 0
fi
serve=(node "$ROOT_DIR/examples/browser-player/serve.mjs" --dir "$WORK_DIR/dist" --port 0)
if [[ "$MODE" == open ]]; then serve+=(--open); fi
exec "${serve[@]}"

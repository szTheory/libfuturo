#!/usr/bin/env bash
# Local browser-player extension. Build against a separate web pin.
# Native and hosted packages retain their existing versions.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd -P)
out=${1:-"$root/build/browser-player/a78"}
mkdir -p "$out"
out=$(cd "$out" && pwd -P)
pin=9a16023de2c5445653d877c4af3ca4ed051c451b
core=${MUHTARI_SOURCE:-"$out/muhtari"}
if [[ ! -d "$core" ]]; then
  git clone --branch v0.18.2 --depth 1 https://github.com/szTheory/muhtari.git "$core"
fi
test "$(git -C "$core" rev-parse HEAD)" = "$pin"
test -z "$(git -C "$core" status --porcelain --untracked-files=all)"
docker run --rm -i --platform linux/amd64 -v "$root:/src:ro" -v "$core:/core:ro" -v "$out:/out" \
  emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894 \
  bash -se <<'BUILD'
emcmake cmake -S /core -B /out/build -DCMAKE_BUILD_TYPE=Release -DMUHTARI_TESTS=OFF -DMUHTARI_BUILD_LIBRETRO=OFF -DMUHTARI_TRACE_LOOP=OFF
cmake --build /out/build --target muhtari --parallel 4
emcc -O3 -std=c17 -I/src/include -I/core/include -DLF_WEB_BUILD=1 -DLF_HAS_MUHTARI=1 \
  -DLF_MUHTARI_API_REVISION=8 -DLF_MUHTARI_BEHAVIOR_REVISION=9 '-DLF_MUHTARI_SOURCE_REVISION="9a16023de2c5445653d877c4af3ca4ed051c451b"' \
  '-DLFWEB_CORE_VERSION="0.18.2"' '-DLFWEB_PROFILE_ID="muhtari-ntsc-v2"' \
  '-DLFWEB_CONFIGURATION_ID="muhtari-ntsc-play"' '-DLF_BUILD_ID="web-muhtari-0.18.2-v1"' \
  /src/src/{synthetic,muhtari_adapter,sha256}.c /src/examples/browser-player/bridge.c \
  /out/build/libmuhtari.a -sENVIRONMENT=web,node -sMODULARIZE=1 \
  -sEXPORT_ES6=1 -sALLOW_MEMORY_GROWTH=1 -sSTACK_SIZE=262144 \
  -sEXPORTED_FUNCTIONS=_main,_malloc,_free \
  -sEXPORTED_RUNTIME_METHODS=HEAPU8,HEAP16,UTF8ToString,stringToUTF8,lengthBytesUTF8 \
  -o /out/libfuturo-a7800.mjs
BUILD
bash "$root/scripts/attach-web-core.sh" "$out" "${2:-}" a78

#!/usr/bin/env bash
# Local browser-player extension for the pinned SMS and Game Gear profiles.
# The web pin is separate from the native pin in cmake/CorePins.cmake. Game Gear
# audio is averaged to mono by the bridge; save states are not offered.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd -P)
out=${1:-"$root/build/browser-player/cogmaster"}
mkdir -p "$out"
out=$(cd "$out" && pwd -P)
core=${COGMASTER_SOURCE:-"$out/cogmaster-v0.44.1"}
if [[ ! -d "$core" ]]; then
  git clone --branch v0.44.1 --depth 1 https://github.com/szTheory/cogmaster.git "$core"
fi
test "$(git -C "$core" rev-parse HEAD)" = ce0bbf73fff659c30f5f651fee43f42b46245302
test -z "$(git -C "$core" status --porcelain --untracked-files=all)"
docker run --rm -i --name "libfuturo-web-cogmaster-$$" --platform linux/amd64 \
  -v "$root:/src:ro" -v "$core:/core:ro" -v "$out:/out" \
  emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894 \
  bash -se <<'BUILD'
emcmake cmake -S /core -B /out/build -DCMAKE_BUILD_TYPE=Release \
  -DCOGMASTER_BUILD_RUNNER=OFF -DCOGMASTER_BUILD_LIBRETRO=OFF -DCOGMASTER_BUILD_TESTS=OFF
cmake --build /out/build --target cogmaster --parallel 4
emcc -O3 -std=c17 -I/src/include -I/core/include -I/out/build/generated -DLF_WEB_BUILD=1 -DLF_HAS_COGMASTER=1 \
  -DLF_COGMASTER_PIN_LIBRARY_MAJOR=0 -DLF_COGMASTER_PIN_LIBRARY_MINOR=44 -DLF_COGMASTER_PIN_LIBRARY_PATCH=1 \
  -DLF_COGMASTER_PIN_API_VERSION=26 -DLF_COGMASTER_PIN_ABI_VERSION=1 \
  -DLF_COGMASTER_PIN_BEHAVIOUR_REVISION=34 -DLF_COGMASTER_PIN_STATE_VERSION=20 \
  '-DLFWEB_CORE_VERSION="0.44.1"' '-DLFWEB_PROFILE_ID="cogmaster-sms-ntsc-v1"' \
  '-DLFWEB_CONFIGURATION_ID="sms2-export-ntsc-fm-off"' '-DLF_BUILD_ID="web-cogmaster-0.44.1-v1"' \
  /src/src/{synthetic,cogmaster_adapter,sha256}.c /src/examples/browser-player/bridge.c /out/build/libcogmaster.a \
  -sENVIRONMENT=web,node -sMODULARIZE=1 -sEXPORT_ES6=1 -sALLOW_MEMORY_GROWTH=1 -sSTACK_SIZE=262144 \
  -sEXPORTED_FUNCTIONS=_main,_malloc,_free \
  -sEXPORTED_RUNTIME_METHODS=HEAPU8,HEAP16,UTF8ToString,stringToUTF8,lengthBytesUTF8 \
  -o /out/libfuturo-sms.mjs
BUILD
bash "$root/scripts/attach-web-core.sh" "$out" "${2:-}" sms

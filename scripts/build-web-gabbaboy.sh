#!/usr/bin/env bash
# Local browser-player extension. Build against a separate web pin.
# Native and hosted packages retain their existing versions.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd -P)
out=${1:-"$root/build/browser-player/gb"}
mkdir -p "$out"
out=$(cd "$out" && pwd -P)
pin=8125c53e39102f98e68c29974dbc8e8fb6bebae6
core=${GABBABOY_SOURCE:-"$out/gabbaboy"}
if [[ ! -d "$core" ]]; then
  git clone --branch v0.7.1 --depth 1 https://github.com/szTheory/gabbaboy.git "$core"
fi
test "$(git -C "$core" rev-parse HEAD)" = "$pin"
test -z "$(git -C "$core" status --porcelain --untracked-files=all)"
docker run --rm -i --platform linux/amd64 -v "$root:/src:ro" -v "$core:/core:ro" -v "$out:/out" \
  emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894 \
  bash -se <<'BUILD'
emcc -O3 -std=c17 -I/src/include -I/core/include -DLF_WEB_BUILD=1 -DLF_HAS_GABBABOY=1 -DLF_GABBABOY_SNAPSHOT_NATIVE_BEHAVIOR=10 \
  -DGBB_STATE_RELEASE_MAJOR=0 -DGBB_STATE_RELEASE_MINOR=7 -DGBB_STATE_RELEASE_PATCH=1 \
  '-DLF_GABBABOY_SOURCE_REVISION="8125c53e39102f98e68c29974dbc8e8fb6bebae6"' \
  '-DLF_GABBABOY_VERSION="0.7.1"' '-DLFWEB_CORE_VERSION="0.7.1"' \
  '-DLFWEB_PROFILE_ID="gabbaboy-dmg-v1"' '-DLFWEB_CONFIGURATION_ID="gabbaboy-dmg-default"' \
  '-DLF_BUILD_ID="web-gabbaboy-0.7.1-v1"' \
  /src/src/{synthetic,gabbaboy_adapter,sha256}.c /core/src/core/gabbaboy.c \
  /src/examples/browser-player/bridge.c -sENVIRONMENT=web,node -sMODULARIZE=1 \
  -sEXPORT_ES6=1 -sALLOW_MEMORY_GROWTH=1 -sSTACK_SIZE=262144 \
  -sEXPORTED_FUNCTIONS=_main,_malloc,_free \
  -sEXPORTED_RUNTIME_METHODS=HEAPU8,HEAP16,UTF8ToString,stringToUTF8,lengthBytesUTF8 \
  -o /out/libfuturo-gb.mjs
BUILD

bash "$root/scripts/attach-web-core.sh" "$out" "${2:-}" gb

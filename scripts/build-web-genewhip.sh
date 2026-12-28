#!/usr/bin/env bash
# Local browser-player extension. Build against a separate web pin.
# Native and hosted packages retain their existing versions.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd -P)
out=${1:-"$root/build/browser-player/md"}
mkdir -p "$out"
out=$(cd "$out" && pwd -P)
pin=079aabf344f2ee8124144ca47478fea3ab577e04
core=${GENEWHIP_SOURCE:-"$out/genewhip"}
if [[ ! -d "$core" ]]; then
  git clone --branch v0.9.1 --depth 1 https://github.com/szTheory/genewhip.git "$core"
fi
test "$(git -C "$core" rev-parse HEAD)" = "$pin"
test -z "$(git -C "$core" status --porcelain --untracked-files=all)"
docker run --rm -i --platform linux/amd64 -v "$root:/src:ro" -v "$core:/core:ro" -v "$out:/out" \
  emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894 \
  bash -se <<'BUILD'
emcmake cmake -S /core -B /out/build -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF -DGENEWHIP_BUILD_TOOLS=OFF
cmake --build /out/build --target genewhip_core --parallel 4
emcc -O3 -std=c17 -I/src/include -I/core/include -DLF_WEB_BUILD=1 -DLF_HAS_GENEWHIP=1 \
  -DLF_GENEWHIP_PIN_API_VERSION=12 \
  '-DLFWEB_CORE_VERSION="0.9.1"' '-DLFWEB_PROFILE_ID="genewhip-ntsc-v1"' \
  '-DLFWEB_CONFIGURATION_ID="genewhip-va3-ntsc-u-linear"' '-DLF_BUILD_ID="web-genewhip-0.9.1-v1"' \
  /src/src/{synthetic,genewhip_adapter,sha256}.c /src/examples/browser-player/bridge.c \
  /out/build/libgenewhip_core.a -sENVIRONMENT=web,node -sMODULARIZE=1 \
  -sEXPORT_ES6=1 -sALLOW_MEMORY_GROWTH=1 -sSTACK_SIZE=262144 \
  -sEXPORTED_FUNCTIONS=_main,_malloc,_free \
  -sEXPORTED_RUNTIME_METHODS=HEAPU8,HEAP16,UTF8ToString,stringToUTF8,lengthBytesUTF8 \
  -o /out/libfuturo-md.mjs
BUILD
bash "$root/scripts/attach-web-core.sh" "$out" "${2:-}" md

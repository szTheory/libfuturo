#!/usr/bin/env bash
# Local, unreleased Glueyneo (Neo Geo MVS) browser module. Reads a Glueyneo Git
# checkout, exports the pinned commit and builds only inside the output folder.
#   GLUEYNEO_REPOSITORY=<checkout> scripts/build-web-glueyneo.sh [output]
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd -P)
out=${1:-"$root/.local/glueyneo/web"}
mkdir -p "$out"
out=$(cd "$out" && pwd -P)
pin=dc81ada49db5f1b1c850e10953e0f543a6127408
repository=${GLUEYNEO_REPOSITORY:?set GLUEYNEO_REPOSITORY to a Glueyneo checkout containing $pin}
# Both folders are ours; start clean so a stale file cannot enter the module.
rm -rf "$out/source" "$out/build"
mkdir "$out/source" "$out/build"
git -C "$repository" archive "$pin" | tar -x -C "$out/source"
docker run --rm -i --platform linux/amd64 -v "$root:/src:ro" -v "$out:/out" \
  -e GLUEYNEO_PIN="$pin" \
  emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894 \
  bash -se <<'BUILD'
set -euo pipefail
# The provider only declares a shared target with native export and install
# rules. Make it static in a throwaway copy, as its own Wasm trial does.
cp -R /out/source /tmp/provider
python3 - <<'PATCH'
from pathlib import Path
path = Path("/tmp/provider/CMakeLists.txt")
text = path.read_text()
shared = "add_library(glueyneo_libfuturo SHARED"
assert text.count(shared) == 1, "unexpected provider target"
text = text.replace(shared, "add_library(glueyneo_libfuturo STATIC")
start = text.index("# Hidden visibility", text.index("add_library(glueyneo_libfuturo STATIC"))
end = text.index("add_executable(glueyneo-diagnostic", start)
assert "install(TARGETS glueyneo_libfuturo" in text[start:end], "unexpected install rules"
path.write_text(text[:start] + text[end:])
PATCH
emcmake cmake -S /tmp/provider -B /out/build -DCMAKE_BUILD_TYPE=Release \
  -DGLUEYNEO_SOURCE_COMMIT="$GLUEYNEO_PIN" -DBUILD_TESTING=OFF -DGLUEYNEO_BUILD_TESTS=OFF
cmake --build /out/build --target glueyneo_libfuturo --parallel 4
shim=/src/examples/browser-player/glueyneo-shim.c
emcc -O3 -std=c17 -Wall -Wextra -Werror -DGLUEYNEO_SHIM_PROVIDER \
  -I/tmp/provider/include -c "$shim" -o /out/build/shim-provider.o
emcc -O3 -std=c17 -Wall -Wextra -Werror -I/src/include -c "$shim" -o /out/build/shim-host.o
emcc -O3 -std=c17 -I/src/include -DLF_WEB_BUILD=1 \
  '-DLFWEB_CORE_VERSION="0.7.0"' '-DLFWEB_PROFILE_ID="glueyneo-mvs-v1"' \
  '-DLFWEB_CONFIGURATION_ID="glueyneo-mvs-v1-rgb24"' \
  '-DLF_BUILD_ID="web-glueyneo-0.7.0-v1"' \
  -c /src/examples/browser-player/bridge.c -o /out/build/bridge.o
mapfile -t archives < <(find /out/build -name '*.a' | sort)
# em++ because the YM2610 closure is C++.
em++ -O3 /out/build/bridge.o /out/build/shim-host.o /out/build/shim-provider.o \
  -Wl,--start-group "${archives[@]}" -Wl,--end-group \
  -sENVIRONMENT=web,node -sMODULARIZE=1 -sEXPORT_ES6=1 -sALLOW_MEMORY_GROWTH=1 \
  -sSTACK_SIZE=262144 -sERROR_ON_UNDEFINED_SYMBOLS=1 \
  -sEXPORTED_FUNCTIONS=_main,_malloc,_free \
  -sEXPORTED_RUNTIME_METHODS=HEAPU8,HEAP16,UTF8ToString,stringToUTF8,lengthBytesUTF8 \
  -o /out/libfuturo-neogeo.mjs
BUILD
ls -l "$out/libfuturo-neogeo.mjs" "$out/libfuturo-neogeo.wasm"

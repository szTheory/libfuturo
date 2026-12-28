#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Neo Geo Pocket Color browser module: the public GeoSatchel tag, its LibFuturo
# SDK profile and this checkout's bridge, in the pinned Emscripten image. No
# firmware and no games are read or produced; the fixtures are GeoSatchel's own
# authored test programs.
#
#   scripts/build-web-geosatchel.sh [output]     default build/geosatchel-web
#
# Writes libfuturo-ngpc.mjs and .wasm, core.json (the manifest's core identity),
# licenses/ and fixtures/ into the output folder.
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)
out=${1:-"$root/build/geosatchel-web"}
readonly root
readonly repository=https://github.com/szTheory/geosatchel.git
readonly tag=v0.23.1
readonly pin=4af406df89ce94f452360de1f8052b84606d5432
readonly version=0.23.1
readonly profile=geosatchel-ngpc-diagnostic-v1
readonly configuration=ngpc-package-boot
readonly build_id=web-geosatchel-0.23.1-v1
readonly image='emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894'
readonly platform=linux/amd64
readonly container="libfuturo-web-geosatchel-$$"

docker info >/dev/null 2>&1 || {
  echo 'error: Docker must be running for the pinned Emscripten build' >&2
  exit 2
}
mkdir -p "$out"
out=$(cd "$out" && pwd -P)
# These entries are ours; start clean so a stale file cannot enter the module.
rm -rf "$out/source" "$out/build" "$out/sdk" "$out/licenses" "$out/fixtures"
rm -f "$out/libfuturo-ngpc.mjs" "$out/libfuturo-ngpc.wasm" "$out/core.json"

git -c advice.detachedHead=false clone --quiet --depth 1 --branch "$tag" "$repository" "$out/source"
[[ "$(git -C "$out/source" rev-parse HEAD)" == "$pin" ]] || {
  echo "error: GeoSatchel $tag is not $pin" >&2
  exit 1
}

# Remove only the container this run created.
client=''
cleanup() {
  if [[ -n "$client" ]]; then kill -KILL "$client" 2>/dev/null || true; fi
  docker rm -f "$container" >/dev/null 2>&1 || true
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

# The build script goes in as an argument, and runs in the background so bash
# does not hold a signal back until the build ends.
read -r -d '' build <<'BUILD' || true
set -euo pipefail
emcmake cmake -S /out/source -B /out/build -DGS_BUILD_LIBFUTURO=ON -DBUILD_TESTING=OFF \
  -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_LIBDIR=lib
cmake --build /out/build --target libfuturo --parallel 4
cmake --install /out/build --prefix /out/sdk
# The bridge compiles against the SDK's own public header, the revision the
# profile was written for. That header predates the pixel aspect fields, and the
# save is the whole flash cartridge plus the console state.
emcc -O3 -std=c17 -I/out/sdk/include \
  "-DLFWEB_PROFILE_ID=\"$PROFILE\"" "-DLFWEB_CONFIGURATION_ID=\"$CONFIGURATION\"" \
  "-DLFWEB_CORE_VERSION=\"$VERSION\"" "-DLF_BUILD_ID=\"$BUILD_ID\"" \
  '-DLFWEB_MEDIA_CAPACITY=(4194304U + 16755U)' -DLFWEB_SQUARE_PIXELS \
  /src/examples/browser-player/bridge.c /out/sdk/lib/libfuturo.a \
  -sENVIRONMENT=web,node -sMODULARIZE=1 -sEXPORT_ES6=1 -sEXPORT_NAME=createLibFuturoNgpc \
  -sEXPORTED_FUNCTIONS=_main,_malloc,_free \
  -sEXPORTED_RUNTIME_METHODS=HEAPU8,HEAP16,UTF8ToString,stringToUTF8,lengthBytesUTF8 \
  -sALLOW_MEMORY_GROWTH=1 -sEXIT_RUNTIME=0 -sSTACK_SIZE=262144 -sERROR_ON_UNDEFINED_SYMBOLS=1 \
  -o /out/libfuturo-ngpc.mjs
emscripten=/emsdk/upstream/emscripten
mkdir -p /out/licenses/geosatchel /out/licenses/libfuturo /out/licenses/emscripten \
  /out/licenses/musl /out/licenses/compiler-rt
cp /out/sdk/share/licenses/geosatchel/LICENSE /out/licenses/geosatchel/
cp /out/sdk/share/licenses/libfuturo/LICENSE /out/licenses/libfuturo/
cp "$emscripten/LICENSE" "$emscripten/AUTHORS" /out/licenses/emscripten/
cp "$emscripten/system/lib/libc/musl/COPYRIGHT" /out/licenses/musl/
cp "$emscripten/system/lib/compiler-rt/LICENSE.TXT" \
  "$emscripten/system/lib/compiler-rt/CREDITS.TXT" /out/licenses/compiler-rt/
python3 -I /out/source/tests/make-fixtures.py /out/fixtures
BUILD

docker run --rm --init --name "$container" \
  --label 'com.libfuturo.project=libfuturo' \
  --label 'com.libfuturo.task=geosatchel-module' \
  --platform "$platform" \
  --mount "type=bind,source=$root,target=/src,readonly" \
  --mount "type=bind,source=$out,target=/out" \
  -e "PROFILE=$profile" -e "CONFIGURATION=$configuration" \
  -e "VERSION=$version" -e "BUILD_ID=$build_id" \
  "$image" bash -c "$build" &
client=$!
wait "$client"
client=''
trap - EXIT INT TERM
cleanup

for artifact in libfuturo-ngpc.mjs libfuturo-ngpc.wasm licenses/geosatchel/LICENSE \
    licenses/emscripten/AUTHORS fixtures/boot-witness.ngc; do
  [[ -s "$out/$artifact" ]] || { echo "error: the build did not write $artifact" >&2; exit 1; }
done

# The manifest's identity of this core. check-ngpc-module.mjs holds it to what
# the module itself reports.
printf '{"core":"geosatchel","version":"%s","sourceRevision":"%s","apiRevision":1,"abiRevision":1,"behaviorRevision":2,"buildId":"%s","profiles":["%s"],"configurations":["%s"]}\n' \
  "$version" "$pin" "$build_id" "$profile" "$configuration" >"$out/core.json"

printf 'Built %s\n' "$out/libfuturo-ngpc.mjs"
(cd "$out" && shasum -a 256 libfuturo-ngpc.mjs libfuturo-ngpc.wasm)

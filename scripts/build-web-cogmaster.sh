#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Master System and Game Gear browser module: the public Cogmaster tag, this
# checkout's adapter and bridge, in the pinned Emscripten image. The web pin is
# separate from the native pin in cmake/CorePins.cmake. Game Gear audio is
# averaged to mono by the bridge; save states are not offered. No firmware and no
# games are read or produced.
#
#   scripts/build-web-cogmaster.sh [output] [payload]
#
# output defaults to build/browser-player/cogmaster. Writes libfuturo-sms.mjs and
# .wasm, core.json (the manifest's core identity) and licenses/ into it. With a
# payload folder, also attaches the module to that local development payload.
# COGMASTER_SOURCE names an existing clean checkout of the pinned revision.
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)
out=${1:-"$root/build/browser-player/cogmaster"}
payload=${2:-}
readonly root payload
readonly repository=https://github.com/szTheory/cogmaster.git
readonly tag=v0.44.1
readonly pin=ce0bbf73fff659c30f5f651fee43f42b46245302
readonly version=0.44.1
readonly build_id=web-sms-0.44.1-v1
readonly image='emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894'
readonly platform=linux/amd64
readonly container="libfuturo-web-cogmaster-$$"

docker info >/dev/null 2>&1 || {
  echo 'error: Docker must be running for the pinned Emscripten build' >&2
  exit 2
}
mkdir -p "$out"
out=$(cd "$out" && pwd -P)
# These entries are ours; start clean so a stale file cannot enter the module.
rm -rf "$out/source" "$out/build" "$out/licenses"
rm -f "$out/libfuturo-sms.mjs" "$out/libfuturo-sms.wasm" "$out/core.json"

source_dir=${COGMASTER_SOURCE:-}
if [[ -z "$source_dir" ]]; then
  source_dir="$out/source"
  git -c advice.detachedHead=false clone --quiet --depth 1 --branch "$tag" "$repository" "$source_dir"
fi
[[ "$(git -C "$source_dir" rev-parse HEAD)" == "$pin" ]] || {
  echo "error: Cogmaster $tag is not $pin" >&2
  exit 1
}
[[ -z "$(git -C "$source_dir" status --porcelain --untracked-files=all)" ]] || {
  echo 'error: the Cogmaster source has local changes' >&2
  exit 1
}
source_dir=$(cd "$source_dir" && pwd -P)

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
emcmake cmake -S /core -B /out/build -DCMAKE_BUILD_TYPE=Release \
  -DCOGMASTER_BUILD_RUNNER=OFF -DCOGMASTER_BUILD_LIBRETRO=OFF -DCOGMASTER_BUILD_TESTS=OFF
cmake --build /out/build --target cogmaster --parallel 4
emcc -O3 -std=c17 -I/src/include -I/core/include -I/out/build/generated \
  -DLF_WEB_BUILD=1 -DLF_HAS_COGMASTER=1 \
  -DLF_COGMASTER_PIN_LIBRARY_MAJOR=0 -DLF_COGMASTER_PIN_LIBRARY_MINOR=44 \
  -DLF_COGMASTER_PIN_LIBRARY_PATCH=1 -DLF_COGMASTER_PIN_API_VERSION=26 \
  -DLF_COGMASTER_PIN_ABI_VERSION=1 -DLF_COGMASTER_PIN_BEHAVIOUR_REVISION=34 \
  -DLF_COGMASTER_PIN_STATE_VERSION=20 \
  "-DLFWEB_CORE_VERSION=\"$VERSION\"" "-DLF_BUILD_ID=\"$BUILD_ID\"" \
  '-DLFWEB_PROFILE_ID="sms-ntsc-v1"' '-DLFWEB_CONFIGURATION_ID="sms2-export-ntsc-fm-off"' \
  /src/src/{synthetic,cogmaster_adapter,sha256}.c /src/examples/browser-player/bridge.c \
  /out/build/libcogmaster.a \
  -sENVIRONMENT=web,node -sMODULARIZE=1 -sEXPORT_ES6=1 \
  -sEXPORTED_FUNCTIONS=_main,_malloc,_free \
  -sEXPORTED_RUNTIME_METHODS=HEAPU8,HEAP16,UTF8ToString,stringToUTF8,lengthBytesUTF8 \
  -sALLOW_MEMORY_GROWTH=1 -sSTACK_SIZE=262144 \
  -o /out/libfuturo-sms.mjs
emscripten=/emsdk/upstream/emscripten
mkdir -p /out/licenses/cogmaster /out/licenses/libfuturo /out/licenses/emscripten \
  /out/licenses/musl /out/licenses/compiler-rt
cp /core/LICENSE /core/THIRD-PARTY-NOTICES.md /out/licenses/cogmaster/
cp /src/LICENSE /out/licenses/libfuturo/
cp "$emscripten/LICENSE" "$emscripten/AUTHORS" /out/licenses/emscripten/
cp "$emscripten/system/lib/libc/musl/COPYRIGHT" /out/licenses/musl/
cp "$emscripten/system/lib/compiler-rt/LICENSE.TXT" \
  "$emscripten/system/lib/compiler-rt/CREDITS.TXT" /out/licenses/compiler-rt/
BUILD

docker run --rm --init --name "$container" \
  --label 'com.libfuturo.project=libfuturo' \
  --label 'com.libfuturo.task=cogmaster-module' \
  --platform "$platform" \
  --mount "type=bind,source=$root,target=/src,readonly" \
  --mount "type=bind,source=$source_dir,target=/core,readonly" \
  --mount "type=bind,source=$out,target=/out" \
  -e "VERSION=$version" -e "BUILD_ID=$build_id" \
  "$image" bash -c "$build" &
client=$!
wait "$client"
client=''
trap - EXIT INT TERM
cleanup

for artifact in libfuturo-sms.mjs libfuturo-sms.wasm licenses/cogmaster/LICENSE \
    licenses/cogmaster/THIRD-PARTY-NOTICES.md licenses/emscripten/AUTHORS; do
  [[ -s "$out/$artifact" ]] || { echo "error: the build did not write $artifact" >&2; exit 1; }
done

# The manifest's identity of this core. check-cogmaster-module.mjs holds it to
# what the module itself reports for both profiles.
printf '{"core":"cogmaster","version":"%s","sourceRevision":"%s","apiRevision":1,"abiRevision":1,"behaviorRevision":1,"buildId":"%s","profiles":["sms-ntsc-v1","gg-ntsc-v1"],"configurations":["sms2-export-ntsc-fm-off","gg-export-ntsc-native-fm-off"]}\n' \
  "$version" "$pin" "$build_id" >"$out/core.json"

printf 'Built %s\n' "$out/libfuturo-sms.mjs"
(cd "$out" && shasum -a 256 libfuturo-sms.mjs libfuturo-sms.wasm)

if [[ -n "$payload" ]]; then
  bash "$root/scripts/attach-web-core.sh" "$out" "$payload" sms
fi

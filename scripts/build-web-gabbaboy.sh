#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Game Boy and Game Boy Color browser module: the public GabbaBoy tag, this
# checkout's adapter and bridge, in the pinned Emscripten image. The native and
# hosted packages keep their own GabbaBoy pin. No firmware and no games are read
# or produced.
#
#   scripts/build-web-gabbaboy.sh [output] [payload]
#
# output defaults to build/browser-player/gb. Writes libfuturo-gb.mjs and .wasm,
# core.json (the manifest's core identity) and licenses/ into it. With a payload
# folder, also attaches the module to that local development payload.
# GABBABOY_SOURCE names an existing clean checkout of the pinned revision.
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)
out=${1:-"$root/build/browser-player/gb"}
payload=${2:-}
readonly root payload
readonly repository=https://github.com/szTheory/gabbaboy.git
readonly tag=v0.7.1
readonly pin=8125c53e39102f98e68c29974dbc8e8fb6bebae6
readonly version=0.7.1
readonly build_id=web-gb-0.7.1-v1
readonly image='emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894'
readonly platform=linux/amd64
readonly container="libfuturo-web-gabbaboy-$$"

docker info >/dev/null 2>&1 || {
  echo 'error: Docker must be running for the pinned Emscripten build' >&2
  exit 2
}
mkdir -p "$out"
out=$(cd "$out" && pwd -P)
# These entries are ours; start clean so a stale file cannot enter the module.
rm -rf "$out/source" "$out/licenses"
rm -f "$out/libfuturo-gb.mjs" "$out/libfuturo-gb.wasm" "$out/core.json"

source_dir=${GABBABOY_SOURCE:-}
if [[ -z "$source_dir" ]]; then
  source_dir="$out/source"
  git -c advice.detachedHead=false clone --quiet --depth 1 --branch "$tag" "$repository" "$source_dir"
fi
[[ "$(git -C "$source_dir" rev-parse HEAD)" == "$pin" ]] || {
  echo "error: GabbaBoy $tag is not $pin" >&2
  exit 1
}
[[ -z "$(git -C "$source_dir" status --porcelain --untracked-files=all)" ]] || {
  echo 'error: the GabbaBoy source has local changes' >&2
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
emcc -O3 -std=c17 -I/src/include -I/core/include \
  -DLF_WEB_BUILD=1 -DLF_HAS_GABBABOY=1 -DLF_GABBABOY_SNAPSHOT_NATIVE_BEHAVIOR=10 \
  -DGBB_STATE_RELEASE_MAJOR=0 -DGBB_STATE_RELEASE_MINOR=7 -DGBB_STATE_RELEASE_PATCH=1 \
  "-DLF_GABBABOY_SOURCE_REVISION=\"$PIN\"" "-DLF_GABBABOY_VERSION=\"$VERSION\"" \
  "-DLFWEB_CORE_VERSION=\"$VERSION\"" "-DLF_BUILD_ID=\"$BUILD_ID\"" \
  '-DLFWEB_PROFILE_ID="gb-dmg-v1"' '-DLFWEB_CONFIGURATION_ID="gb-dmg-default"' \
  -DLFWEB_SQUARE_PIXELS \
  /src/src/{synthetic,gabbaboy_adapter,sha256}.c /core/src/core/gabbaboy.c \
  /src/examples/browser-player/bridge.c \
  -sENVIRONMENT=web,node -sMODULARIZE=1 -sEXPORT_ES6=1 \
  -sEXPORTED_FUNCTIONS=_main,_malloc,_free \
  -sEXPORTED_RUNTIME_METHODS=HEAPU8,HEAP16,UTF8ToString,stringToUTF8,lengthBytesUTF8 \
  -sALLOW_MEMORY_GROWTH=1 -sSTACK_SIZE=262144 \
  -o /out/libfuturo-gb.mjs
emscripten=/emsdk/upstream/emscripten
mkdir -p /out/licenses/gabbaboy /out/licenses/libfuturo /out/licenses/emscripten \
  /out/licenses/musl /out/licenses/compiler-rt
cp /core/LICENSE /out/licenses/gabbaboy/
cp /src/LICENSE /out/licenses/libfuturo/
cp "$emscripten/LICENSE" "$emscripten/AUTHORS" /out/licenses/emscripten/
cp "$emscripten/system/lib/libc/musl/COPYRIGHT" /out/licenses/musl/
cp "$emscripten/system/lib/compiler-rt/LICENSE.TXT" \
  "$emscripten/system/lib/compiler-rt/CREDITS.TXT" /out/licenses/compiler-rt/
BUILD

docker run --rm --init --name "$container" \
  --label 'com.libfuturo.project=libfuturo' \
  --label 'com.libfuturo.task=gabbaboy-module' \
  --platform "$platform" \
  --mount "type=bind,source=$root,target=/src,readonly" \
  --mount "type=bind,source=$source_dir,target=/core,readonly" \
  --mount "type=bind,source=$out,target=/out" \
  -e "PIN=$pin" -e "VERSION=$version" -e "BUILD_ID=$build_id" \
  "$image" bash -c "$build" &
client=$!
wait "$client"
client=''
trap - EXIT INT TERM
cleanup

for artifact in libfuturo-gb.mjs libfuturo-gb.wasm licenses/gabbaboy/LICENSE \
    licenses/emscripten/AUTHORS; do
  [[ -s "$out/$artifact" ]] || { echo "error: the build did not write $artifact" >&2; exit 1; }
done

# The manifest's identity of this core. check-gb-module.mjs holds it to what the
# module itself reports: behaviour revision 4 on the DMG profile, 3 on CGB.
printf '{"core":"gabbaboy","version":"%s","sourceRevision":"%s","apiRevision":1,"abiRevision":1,"behaviorRevision":4,"buildId":"%s","profiles":["gb-dmg-v1","gb-cgb-v1"],"configurations":["gb-dmg-default","gb-cgb-default"]}\n' \
  "$version" "$pin" "$build_id" >"$out/core.json"

printf 'Built %s\n' "$out/libfuturo-gb.mjs"
(cd "$out" && shasum -a 256 libfuturo-gb.mjs libfuturo-gb.wasm)

if [[ -n "$payload" ]]; then
  bash "$root/scripts/attach-web-core.sh" "$out" "$payload" gb
fi

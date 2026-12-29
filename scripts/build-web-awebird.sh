#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# WonderSwan and WonderSwan Color browser module: a pinned AweBird commit, this
# checkout's bridge, and the CC0 Metis IPL boot firmware built from its pinned
# source, in the pinned Emscripten image. No Bandai firmware and no games are
# read or produced.
#
#   scripts/build-web-awebird.sh [output] [payload]
#
# output defaults to build/browser-player/awebird. Writes libfuturo-ws.mjs and
# .wasm, core.json (the manifest's core identity) and licenses/ into it. With a
# payload folder, also attaches the module to that local development payload.
# AWEBIRD_SOURCE names an existing clean checkout of the pinned revision.
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)
out=${1:-"$root/build/browser-player/awebird"}
payload=${2:-}
readonly root payload
readonly repository=https://github.com/szTheory/awebird.git
# AweBird's web module is newer than its latest release (v1.13), so the pin is a
# commit on its main branch.
readonly pin=f21b44715eefa70d473332cb307a0a04d80ff63b
readonly version=1.13.0
readonly build_id=web-awebird-f21b44715eef-v1
readonly metis_repository=https://github.com/asiekierka/metis-ipl.git
readonly metis_pin=2eb5a7c1d25d903e529236b463d48c3a4c761d97
readonly image='emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894'
readonly platform=linux/amd64
readonly container="libfuturo-web-awebird-$$"

docker info >/dev/null 2>&1 || {
  echo 'error: Docker must be running for the pinned Emscripten build' >&2
  exit 2
}
mkdir -p "$out"
out=$(cd "$out" && pwd -P)
# These entries are ours; start clean so a stale file cannot enter the module.
rm -rf "${out:?}/source" "${out:?}/metis" "${out:?}/build" "${out:?}/licenses"
rm -f "${out:?}/libfuturo-ws.mjs" "${out:?}/libfuturo-ws.wasm" "${out:?}/core.json"

# A shallow checkout of one commit.
checkout() { # repository commit folder
  git init --quiet "$3"
  git -C "$3" fetch --quiet --depth 1 "$1" "$2"
  git -C "$3" -c advice.detachedHead=false checkout --quiet --detach FETCH_HEAD
}

source_dir=${AWEBIRD_SOURCE:-}
if [[ -z "$source_dir" ]]; then
  source_dir="$out/source"
  checkout "$repository" "$pin" "$source_dir"
fi
[[ "$(git -C "$source_dir" rev-parse HEAD)" == "$pin" ]] || {
  echo "error: the AweBird source is not $pin" >&2
  exit 1
}
[[ -z "$(git -C "$source_dir" status --porcelain --untracked-files=all)" ]] || {
  echo 'error: the AweBird source has local changes' >&2
  exit 1
}
source_dir=$(cd "$source_dir" && pwd -P)
checkout "$metis_repository" "$metis_pin" "$out/metis"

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
apt-get update >/dev/null
apt-get install --yes --no-install-recommends nasm >/dev/null
# Build the firmware from a copy, then hold it to the digests AweBird pins.
mkdir -p /out/build/metis /out/build/gen
cp -R /out/metis/. /out/build/metis/
make -C /out/build/metis ipl_aswan.bin ipl_sphinx.bin
cd /out/build/metis
sha256sum -c - <<'SUMS'
7a091071403e97679c8a274441403194f666c9829e95f0e7940220d1f518ad45  ipl_aswan.bin
SUMS
pinned=$(sed -n 's/.*color_firmware_sha STREQUAL "\([0-9a-f]\{64\}\)".*/\1/p' /core/CMakeLists.txt)
printf '%s  ipl_sphinx.bin\n' "$pinned" | sha256sum -c -
python3 -I - /out/build/gen/firmware.h ipl_aswan.bin ipl_sphinx.bin <<'PY'
import pathlib, sys
header, *paths = sys.argv[1:]
pathlib.Path(header).write_text("".join(
    "static const uint8_t %s[] = {%s};\n" % (name, ",".join(map(str, pathlib.Path(path).read_bytes())))
    for name, path in zip(("metis_aswan", "metis_sphinx"), paths)))
PY
emcc -O3 -std=c17 -Wall -Wextra -Werror -DLF_WEB_BUILD=1 \
  '-DLFWEB_PROFILE_ID="ws-v1"' '-DLFWEB_CONFIGURATION_ID="ws-default"' \
  "-DLFWEB_CORE_VERSION=\"$VERSION\"" "-DLF_BUILD_ID=\"$BUILD_ID\"" \
  -I/core/include -I/core/src -I/src/include -I/out/build/gen \
  /core/src/*.c /core/web/adapter.c /src/examples/browser-player/bridge.c \
  -sENVIRONMENT=web,node -sMODULARIZE=1 -sEXPORT_ES6=1 \
  -sEXPORTED_FUNCTIONS=_main,_malloc,_free \
  -sEXPORTED_RUNTIME_METHODS=HEAPU8,HEAP16,UTF8ToString,stringToUTF8,lengthBytesUTF8 \
  -sALLOW_MEMORY_GROWTH=1 -sSTACK_SIZE=262144 \
  -o /out/libfuturo-ws.mjs
emscripten=/emsdk/upstream/emscripten
mkdir -p /out/licenses/awebird /out/licenses/metis-ipl /out/licenses/libfuturo \
  /out/licenses/emscripten /out/licenses/musl /out/licenses/compiler-rt
cp /core/LICENSE /core/web/NOTICES.txt /out/licenses/awebird/
cp /core/web/Metis-CC0.txt /out/licenses/metis-ipl/
cp /src/LICENSE /out/licenses/libfuturo/
cp "$emscripten/LICENSE" "$emscripten/AUTHORS" /out/licenses/emscripten/
cp "$emscripten/system/lib/libc/musl/COPYRIGHT" /out/licenses/musl/
cp "$emscripten/system/lib/compiler-rt/LICENSE.TXT" \
  "$emscripten/system/lib/compiler-rt/CREDITS.TXT" /out/licenses/compiler-rt/
BUILD

docker run --rm --init --name "$container" \
  --label 'com.libfuturo.project=libfuturo' \
  --label 'com.libfuturo.task=awebird-module' \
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

for artifact in libfuturo-ws.mjs libfuturo-ws.wasm licenses/awebird/LICENSE \
    licenses/metis-ipl/Metis-CC0.txt licenses/emscripten/AUTHORS; do
  [[ -s "$out/$artifact" ]] || { echo "error: the build did not write $artifact" >&2; exit 1; }
done

# The manifest's identity of this core. check-awebird-module.mjs holds it to
# what the module itself reports for both profiles.
printf '{"core":"awebird","version":"%s","sourceRevision":"%s","apiRevision":1,"abiRevision":1,"behaviorRevision":1,"buildId":"%s","profiles":["ws-v1","wsc-v1"],"configurations":["ws-default","wsc-default"]}\n' \
  "$version" "$pin" "$build_id" >"$out/core.json"

printf 'Built %s\n' "$out/libfuturo-ws.mjs"
(cd "$out" && shasum -a 256 libfuturo-ws.mjs libfuturo-ws.wasm)

if [[ -n "$payload" ]]; then
  bash "$root/scripts/attach-web-core.sh" "$out" "$payload" ws
fi

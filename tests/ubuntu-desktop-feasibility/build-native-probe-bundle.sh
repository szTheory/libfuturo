#!/usr/bin/env bash
# Build the exact X11 probe outside the test VM, using disposable Ubuntu 24.04.
set -euo pipefail

readonly SOURCE="$(cd -- "$(dirname -- "$0")" && pwd -P)"
readonly ROOT="$(cd -- "$SOURCE/../.." && pwd -P)"
readonly SDL_URL='https://github.com/libsdl-org/SDL/releases/download/release-3.4.20/SDL3-3.4.20.tar.gz'
# Docker Official Images ubuntu:24.04 amd64.
readonly UBUNTU_MANIFEST='docker.io/library/ubuntu@sha256:b7521181b30c566b297c6b60a0a59124213353c05552c67c76285ffef2866486'
readonly UBUNTU_IMAGE='sha256:c847a562cd51fccc7a4a756c7afe6fba01e5249a7c8d611e7501137f4bcbb7bd'

if [[ ( $# -ne 1 && $# -ne 2 ) || -e "$1" || -L "$1" ]]; then
  echo "usage: build-native-probe-bundle.sh NEW_OUTPUT_DIRECTORY [VERIFIED_RUNTIME_BUNDLE]" >&2
  exit 64
fi
output_parent="$(cd -- "$(dirname -- "$1")" && pwd -P)"
output="$output_parent/$(basename -- "$1")"
scratch="$(mktemp -d "${TMPDIR:-/tmp}/libfuturo-phase8-bundle.XXXXXXXX")"
trap 'rm -rf -- "$scratch"' EXIT
mkdir -m 700 "$scratch/out"
linker_image="$UBUNTU_IMAGE"
docker_environment=(--env LF_PHASE8_LINK_PREINSTALLED=0)
if [[ -n "${LF_PHASE8_LINKER_IMAGE:-}" ]]; then
  [[ $# -eq 2 && "$LF_PHASE8_LINKER_IMAGE" =~ ^sha256:[0-9a-f]{64}$ ]] \
    || { echo "A pinned local linker image requires a verified runtime bundle" >&2; exit 64; }
  linker_image="$LF_PHASE8_LINKER_IMAGE"
  [[ "$(docker image inspect "$linker_image" --format '{{.Os}}/{{.Architecture}} {{.Id}}')" == "linux/amd64 $linker_image" ]]
  docker_environment=(--env LF_PHASE8_LINK_PREINSTALLED=1 --network none)
fi
if [[ -n "${LF_PHASE8_SDL_ARCHIVE:-}" ]]; then
  cp -- "$LF_PHASE8_SDL_ARCHIVE" "$scratch/sdl.tar.gz"
else
  curl --fail --location --silent --show-error --proto '=https' --proto-redir '=https' \
    --retry 2 --retry-delay 1 --connect-timeout 10 --max-time 180 --max-filesize 104857600 \
    "$SDL_URL" --output "$scratch/sdl.tar.gz"
fi
python3 -B "$ROOT/scripts/check-ubuntu-desktop-feasibility.py" --check-sdl-archive "$scratch/sdl.tar.gz" >/dev/null
mounts=(--mount "type=bind,src=$SOURCE,dst=/source,readonly" --mount "type=bind,src=$scratch,dst=/artifact")
if [[ $# -eq 2 ]]; then
  reuse="$(cd -- "$2" && pwd -P)"
  mounts+=(--mount "type=bind,src=$reuse,dst=/verified,readonly")
fi
if [[ "$linker_image" == "$UBUNTU_IMAGE" ]] && ! docker image inspect "$UBUNTU_IMAGE" >/dev/null 2>&1; then
  docker pull --platform linux/amd64 "$UBUNTU_MANIFEST"
  [[ "$(docker image inspect "$UBUNTU_MANIFEST" --format '{{.Id}}')" == "$UBUNTU_IMAGE" ]]
fi
docker run --rm -i --pull never --platform linux/amd64 --name "libfuturo-phase8-build-${scratch##*.}" \
  "${mounts[@]}" "${docker_environment[@]}" "$linker_image" /bin/bash -seuo pipefail <<'GUEST'
export DEBIAN_FRONTEND=noninteractive
source /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 24.04 && "$(uname -m)" == x86_64 ]]
mkdir -m 700 /tmp/phase8-sdl
tar -xzf /artifact/sdl.tar.gz -C /tmp/phase8-sdl --strip-components=1
if [[ "${LF_PHASE8_LINK_PREINSTALLED:-}" != 1 ]]; then
  apt-get -qq update > /tmp/phase8-apt.log 2>&1 || { tail -35 /tmp/phase8-apt.log; exit 1; }
fi
if [[ -d /verified ]]; then
  (cd /verified && sha256sum --strict -c runtime-sha256.txt >/dev/null)
  LC_ALL=C grep -aFq 'org.freedesktop.portal.FileChooser' /verified/lib/libSDL3.so.0 \
    || { echo "Verified SDL runtime lacks FileChooser portal support" >&2; exit 1; }
  read -r old_digest _ < /verified/source-sha256.txt
  read -r current_digest _ < <(sha256sum /artifact/sdl.tar.gz)
  [[ "$old_digest" == "$current_digest" ]]
  if [[ "${LF_PHASE8_LINK_PREINSTALLED:-}" != 1 ]]; then
    apt-get -qq install -y --no-install-recommends gcc libc6-dev python3 \
      >> /tmp/phase8-apt.log 2>&1 || { tail -35 /tmp/phase8-apt.log; exit 1; }
  fi
  mkdir -p /artifact/out/bin
  cp -R /verified/lib /verified/python /artifact/out/
  gcc -O3 -DNDEBUG -std=c17 -Wall -Wextra -Werror -Wpedantic -pthread \
    -I /tmp/phase8-sdl/include /source/desktop_probe.c \
    /artifact/out/lib/libSDL3.so.0 -o /artifact/out/bin/ubuntu_desktop_probe
  cp /verified/build-packages.txt /artifact/out/build-packages.txt
  dpkg-query -W -f='probe-link:${Package}=${Version}\n' gcc libc6-dev >> /artifact/out/build-packages.txt
else
  apt-get -qq install -y --no-install-recommends \
    build-essential cmake pkg-config libdbus-1-dev libpulse-dev python3 python3-pyatspi \
    libx11-dev libxext-dev libxrandr-dev libxcursor-dev libxfixes-dev libxi-dev libxss-dev libxtst-dev \
    >> /tmp/phase8-apt.log 2>&1 \
    || { tail -35 /tmp/phase8-apt.log; exit 1; }
  pkg-config --exists dbus-1 x11 libpulse \
    || { echo "Required SDL build dependencies are missing" >&2; exit 1; }
  cmake -S /source -B /tmp/phase8-build -DSDL_SOURCE_DIR=/tmp/phase8-sdl   -DCMAKE_BUILD_TYPE=Release -DSDL_WAYLAND=OFF > /tmp/phase8-configure.log 2>&1   || { tail -60 /tmp/phase8-configure.log; exit 1; }
  cmake --build /tmp/phase8-build --parallel 4 > /tmp/phase8-build.log 2>&1   || { tail -60 /tmp/phase8-build.log; exit 1; }
  mkdir -p /artifact/out/bin /artifact/out/lib /artifact/out/python
  install -m 755 /tmp/phase8-build/ubuntu_desktop_probe /artifact/out/bin/
  install -m 755 "$(readlink -f /tmp/phase8-build/sdl/libSDL3.so.0)" /artifact/out/lib/libSDL3.so.0
  cp -r /usr/lib/python3/dist-packages/pyatspi /artifact/out/python/
fi
LC_ALL=C grep -aFq 'org.freedesktop.portal.FileChooser' /artifact/out/lib/libSDL3.so.0 \
  || { echo "Built SDL runtime lacks FileChooser portal support" >&2; exit 1; }
find /artifact/out/python -type d -name __pycache__ -prune -exec rm -rf {} +
(
  cd /artifact/out
  LD_LIBRARY_PATH="$PWD/lib" ldd bin/ubuntu_desktop_probe > runtime-links.txt
  grep -F 'libSDL3.so.0 => /artifact/out/lib/libSDL3.so.0' runtime-links.txt >/dev/null
  ! grep -F 'not found' runtime-links.txt
  # ldd includes randomized addresses. Preserve only resolved library names.
  awk '/=>/ {print $1}' runtime-links.txt | sort -u > runtime-libraries.txt
  rm runtime-links.txt
  probe_status=0
  LD_LIBRARY_PATH="$PWD/lib" SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy \
    bin/ubuntu_desktop_probe --native > /tmp/phase8-native-smoke.json || probe_status=$?
  [[ "$probe_status" -eq 21 ]]
  python3 - /tmp/phase8-native-smoke.json <<'PY'
import json
from pathlib import Path
import sys

result = json.loads(Path(sys.argv[1]).read_text())
assert result["stage"] == "native" and result["failure_stage"] == "preflight"
assert result["process_exit"] == 21 and result["sdl_version"] == "3.4.20"
PY
  sha256sum /artifact/sdl.tar.gz /source/desktop_probe.c /source/CMakeLists.txt |
    sed -e 's|/artifact/sdl.tar.gz|SDL3-3.4.20.tar.gz|' -e 's|/source/||' > source-sha256.txt
  if [[ ! -f build-packages.txt ]]; then
    dpkg-query -W -f='${Package}=${Version}\n' build-essential cmake pkg-config libdbus-1-dev libpulse-dev python3-pyatspi \
      libx11-dev libxext-dev libxrandr-dev libxcursor-dev libxfixes-dev libxi-dev libxss-dev libxtst-dev > build-packages.txt
  fi
  find bin lib python -type f -print0 | sort -z | xargs -0 sha256sum > runtime-sha256.txt
)
GUEST
if [[ $# -eq 2 ]]; then
  cp -- "$reuse/build-image.txt" "$scratch/out/build-image.txt"
  docker image inspect "$linker_image" --format '{{.Id}}' > "$scratch/out/probe-link-image.txt"
else
  docker image inspect "$UBUNTU_IMAGE" --format '{{.Id}}' > "$scratch/out/build-image.txt"
fi
mkdir "$output"
cp -R "$scratch/out/." "$output/"
printf 'Built Ubuntu x86_64 probe bundle in %s\n' "$output"

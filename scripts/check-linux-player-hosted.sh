#!/usr/bin/env bash
# Qualify the installed Linux player from a clean commit with source-built SDL.
set -euo pipefail

fail() { printf '%s\n' "check-linux-player-hosted: $*" >&2; exit 1; }
[[ $# -eq 1 ]] || fail 'usage: check-linux-player-hosted.sh NEW_RESULT_DIRECTORY'
[[ ! -e "$1" && ! -L "$1" ]] || fail 'result directory already exists'
result_parent=$(cd -- "$(dirname -- "$1")" && pwd -P)
result="$result_parent/$(basename -- "$1")"
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
[[ -r /etc/os-release ]] || fail 'Ubuntu 24.04 x86_64 is required'
# shellcheck disable=SC1091
source /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 24.04 && "$(uname -m)" == x86_64 ]] ||
  fail 'Ubuntu 24.04 x86_64 is required'
for tool in git curl cmake ctest cc ninja python3 sha256sum ldd; do
  command -v "$tool" >/dev/null || fail "required tool is missing: $tool"
done

configuration_is_clean() {
  [[ -z "$(git -C "$root" status --porcelain=v1 --untracked-files=all)" ]]
}
configuration_is_clean || fail 'a clean committed checkout is required'
commit=$(git -C "$root" rev-parse --verify HEAD)
if [[ "${GITHUB_ACTIONS:-}" == true ]]; then
  [[ "$commit" == "${GITHUB_SHA:-}" &&
     "$commit" == "${GITHUB_WORKFLOW_SHA:-}" &&
     -n "${GITHUB_WORKFLOW_REF:-}" &&
     -n "${GITHUB_REPOSITORY:-}" &&
     "${GITHUB_RUN_ID:-}" =~ ^[0-9]+$ &&
     "${GITHUB_RUN_ATTEMPT:-}" =~ ^[0-9]+$ ]] ||
    fail 'checkout and GitHub workflow identities do not bind to one commit'
fi

work=$(mktemp -d "${RUNNER_TEMP:-${TMPDIR:-/tmp}}/libfuturo-linux-player.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
export LC_ALL=C
mkdir -- "$work/fixtures" "$work/test-home"
exec_log() {
  local log="$work/$1.log"
  shift
  if ! "$@" >"$log" 2>&1; then
    tail -120 "$log" >&2
    fail "failed step: ${log##*/}"
  fi
}
digest() { sha256sum -- "$1" | cut -d ' ' -f1; }

readonly sdl_url='https://github.com/libsdl-org/SDL/releases/download/release-3.4.20/SDL3-3.4.20.tar.gz'
readonly sdl_sha='f3bb06f55bed9557227a700af2ea62e49497ebdf58037732a731a5fb3ef8581f'
readonly muhtari='d5fd241e3f4d701d73867cc2e465c56a6fe6793d'
readonly gabbaboy='a3f3390451f9a893aa47475f15a722ada86daaa6'
readonly nesturbator='2338608ab184f040620a30d17756f5e06a42d4e3'
archive="$work/SDL3-3.4.20.tar.gz"
curl --fail --location --silent --show-error --proto '=https' --proto-redir '=https' \
  --retry 2 --connect-timeout 10 --max-time 180 --max-filesize 104857600 \
  "$sdl_url" --output "$archive"
[[ "$(digest "$archive")" == "$sdl_sha" ]] || fail 'SDL source archive digest mismatch'

printf '%s\n' 'Building and relocating the exact installed SDK'
sdk_build="$work/sdk-build"
exec_log sdk-configure cmake -S "$root" -B "$sdk_build" -G Ninja \
  -DBUILD_TESTING=OFF -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_LIBDIR=lib \
  -DCMAKE_INSTALL_PREFIX="$work/sdk-prefix" \
  -DLIBFUTURO_ENABLE_MUHTARI=ON -DLIBFUTURO_MUHTARI_API_REVISION=7 \
  -DLIBFUTURO_ENABLE_GABBABOY=ON
for pair in "muhtari:$muhtari" "gabbaboy:$gabbaboy" "nesturbator:$nesturbator"; do
  [[ "$(git -C "$sdk_build/_deps/${pair%%:*}-src" rev-parse HEAD)" == "${pair#*:}" ]] ||
    fail "core source revision mismatch: ${pair%%:*}"
done
exec_log sdk-build cmake --build "$sdk_build" --target libfuturo --parallel 2
exec_log sdk-install cmake --install "$sdk_build"
mv -- "$work/sdk-prefix" "$work/relocated-sdk"
sdk="$work/relocated-sdk"

cat > "$work/make-fixtures.c" <<'C'
#include <stdio.h>

#include "gabbaboy_fixture.h"
#include "muhtari_fixture.h"

static int write_fixture(const char *path, const uint8_t *data, size_t size) {
  FILE *output = fopen(path, "wb");
  if (output == NULL) {
    return 0;
  }
  const size_t written = fwrite(data, 1U, size, output);
  return fclose(output) == 0 && written == size;
}

int main(int argc, char **argv) {
  uint8_t a78[LF_MUHTARI_FIXTURE_TOTAL_BYTES];
  uint8_t dmg[LF_GABBABOY_FIXTURE_ROM_BYTES];
  if (argc != 3 ||
      lf_build_muhtari_fixture(a78, sizeof(a78)) != sizeof(a78) ||
      lf_build_gabbaboy_battery_fixture(dmg, sizeof(dmg)) != sizeof(dmg)) {
    return 1;
  }
  return write_fixture(argv[1], a78, sizeof(a78)) &&
                 write_fixture(argv[2], dmg, sizeof(dmg))
             ? 0
             : 1;
}
C
exec_log fixtures-compile cc -std=c17 -Wall -Wextra -Werror \
  -I "$root/tests/installed-consumer" "$work/make-fixtures.c" -o "$work/make-fixtures"
a78="$work/fixtures/api7-a78.bin"
dmg="$work/fixtures/dmg-mbc1-battery.bin"
"$work/make-fixtures" "$a78" "$dmg"
[[ "$(digest "$a78")" == 783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256 &&
   "$(digest "$dmg")" == 6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a ]] ||
  fail 'generated fixtures do not match Phase 10 inputs'

printf '%s\n' 'Building the player and moving its installed package'
build="$work/player-build"
exec_log player-configure cmake -S "$root/src/linux-player" -B "$build" -G Ninja \
  -DBUILD_TESTING=ON -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_LIBDIR=lib \
  -DCMAKE_INSTALL_PREFIX="$work/player-prefix" -DLIBFUTURO_PACKAGE_PREFIX="$sdk" \
  -DLIBFUTURO_SDL3_BUILD_FROM_SOURCE=ON -DLIBFUTURO_SDL3_ARCHIVE="$archive" \
  -DLIBFUTURO_PLAYER_A78_FIXTURE="$a78" -DLIBFUTURO_PLAYER_DMG_FIXTURE="$dmg"
exec_log player-build cmake --build "$build" --parallel 2
exec_log player-install cmake --install "$build"
mv -- "$work/player-prefix" "$work/relocated-player"
player="$work/relocated-player/bin/libfuturo-player"
sdl="$work/relocated-player/lib/libSDL3.so.0"
"$player" --help
links=$(ldd "$player")
! grep -q 'not found' <<<"$links" || fail 'relocated player has unresolved dependencies'
resolved_sdl=$(awk '$1=="libSDL3.so.0" && $2=="=>" { print $3 }' <<<"$links")
[[ -n "$resolved_sdl" && "$(realpath "$resolved_sdl")" == "$(realpath "$sdl")" ]] ||
  fail 'relocated player did not resolve its bundled SDL'
for notice in SDL3/LICENSE.txt libfuturo/LICENSE muhtari/LICENSE muhtari/THIRD-PARTY-NOTICES.md \
  gabbaboy/LICENSE gabbaboy/THIRD_PARTY_NOTICES.md nesturbator/LICENSE \
  nesturbator/THIRD-PARTY-NOTICES.md MUHTARI-PALETTE-NOTICES.md; do
  [[ -s "$work/relocated-player/share/licenses/libfuturo-player/$notice" ]] ||
    fail "missing installed notice: $notice"
done

printf '%s\n' 'Checking headless player lifecycle and save failure boundaries'
exec_log player-ctest ctest --test-dir "$build" --output-on-failure --no-tests=error \
  -R '^linux_player_profiles$'
run_player_test() {
  local xdg="$work/test-xdg/$1"
  shift
  (umask 077; mkdir -p -- "$xdg")
  env HOME="$work/test-home" XDG_DATA_HOME="$xdg" \
    SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy \
    LD_LIBRARY_PATH="$(dirname -- "$sdl")" "$build/player_test" "$@"
}
one_save() {
  local -a matches
  mapfile -d '' matches < <(find "$work/test-xdg/$1" -type f -name '*.lfsave' -print0)
  [[ ${#matches[@]} == 1 ]] || fail "expected one isolated save for $1"
  printf '%s\n' "${matches[0]}"
}
run_player_test battery seed "$dmg"
save=$(one_save battery)
before_failure=$(digest "$save")
run_player_test battery inspect "$dmg"
run_player_test battery write-failure "$dmg"
after_failure=$(digest "$save")
[[ "$before_failure" == "$after_failure" ]] || fail 'write failure changed the save'
run_player_test battery inspect "$dmg"
run_player_test battery continue "$dmg"
run_player_test stale seed "$dmg"
run_player_test stale stale "$dmg"

run_player_test corrupt seed "$dmg"
corrupt=$(one_save corrupt)
variant="$work/fixtures/identity-variant.bin"
python3 - "$corrupt" "$dmg" "$variant" <<'PY'
from pathlib import Path
import sys

save, fixture, variant = map(Path, sys.argv[1:])
bytes_ = bytearray(save.read_bytes())
bytes_[-1] ^= 1
save.write_bytes(bytes_)
bytes_ = bytearray(fixture.read_bytes())
bytes_[0x200] ^= 1
variant.write_bytes(bytes_)
PY
run_player_test corrupt refuse "$dmg"
run_player_test identity-a seed "$dmg"
run_player_test identity-b seed "$variant"
cp -- "$(one_save identity-b)" "$(one_save identity-a)"
run_player_test identity-a refuse "$dmg"

configuration_is_clean &&
  [[ "$(git -C "$root" rev-parse --verify HEAD)" == "$commit" ]] ||
  fail 'checkout changed during the build or checks'
python3 - "$work" "$commit" "$sdl_sha" "$muhtari" "$gabbaboy" "$nesturbator" "$after_failure" <<'PY'
from pathlib import Path
import hashlib
import json
import os
import platform
import subprocess
import sys

work = Path(sys.argv[1])
commit, sdl_archive, muhtari, gabbaboy, nesturbator, preserved_save = sys.argv[2:]

def digest(file):
    with file.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()

def package_manifest(prefix):
    return {str(file.relative_to(prefix)): digest(file)
            for file in sorted(prefix.rglob("*")) if file.is_file()}

def version(*command):
    return subprocess.check_output(command, text=True).splitlines()[0]

receipt = {
    "schema": "libfuturo.phase10.source-built-linux-headless.v1",
    "result": "passed",
    "qualification": "headless",
    "source_commit": commit,
    "github_identity": {
        name.lower(): os.environ.get(name) for name in (
            "GITHUB_SERVER_URL", "GITHUB_REPOSITORY", "GITHUB_EVENT_NAME",
            "GITHUB_SHA", "GITHUB_REF", "GITHUB_WORKFLOW_REF", "GITHUB_WORKFLOW_SHA",
            "GITHUB_JOB", "GITHUB_RUN_ID", "GITHUB_RUN_ATTEMPT")
    } if os.environ.get("GITHUB_ACTIONS") == "true" else None,
    "runner": {"os": "Ubuntu 24.04", "architecture": platform.machine(),
               "kernel": platform.release(), "image_os": os.environ.get("ImageOS"),
               "image_version": os.environ.get("ImageVersion"),
               "compiler": version("cc", "--version"), "cmake": version("cmake", "--version"),
               "ninja": version("ninja", "--version")},
    "core_commits": {"muhtari": muhtari, "gabbaboy": gabbaboy, "nesturbator": nesturbator},
    "sdl_source_archive_sha256": sdl_archive,
    "fixtures_sha256": {name: digest(work / "fixtures" / name) for name in
                        ("api7-a78.bin", "dmg-mbc1-battery.bin")},
    "fixture_generator_sha256": digest(work / "make-fixtures"),
    "test_consumer_sha256": digest(work / "player-build" / "player_test"),
    "installed_sdk_sha256": package_manifest(work / "relocated-sdk"),
    "installed_player_sha256": package_manifest(work / "relocated-player"),
    "save_sha256_preserved_after_write_failure": preserved_save,
    "checks": ["installed_sdk_player_consumer", "player_relocation_and_sdl_resolution", "installed_notices",
               "dummy_driver_profiles", "save_restart", "save_write_failure_preserves_hash",
               "stale_save_refused", "corrupt_save_refused", "cross_identity_save_refused"],
}
(work / "receipt.json").write_text(json.dumps(receipt, indent=2, sort_keys=True) + "\n")
PY
mkdir -- "$result"
mv -- "$work/receipt.json" "$result/receipt.json"
printf 'Source-built installed player headless qualification passed at %s\n' "$commit"

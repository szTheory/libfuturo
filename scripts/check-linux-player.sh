#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)
IMAGE=sha256:41af4faa1fb80ece04cf401bb607c70b906f75b1bed2e04035ef57d1b7d46d91
BASE_IMAGE=sha256:7da97f743f397971f35dd21cd2d19a7da070a150e0cfa3eda559e71891ec7533
SDK_WORK=${LIBFUTURO_LINUX_PLAYER_WORKDIR:-}
SDL_ARCHIVE=${LIBFUTURO_SDL3_ARCHIVE:-/private/tmp/libfuturo-phase8-artifacts/SDL3-3.4.20.tar.gz}
SDL_RUNTIME=${LIBFUTURO_SDL3_RUNTIME:-/private/tmp/libfuturo-phase8-artifacts/probe-bundle-quit/lib/libSDL3.so.0}

if [[ -z "$SDK_WORK" || ! -f "$SDK_WORK/sdk-build/CMakeCache.txt" ]]; then
  printf '%s\n' 'check-linux-player: set LIBFUTURO_LINUX_PLAYER_WORKDIR to the existing pinned SDK source cache directory' >&2
  exit 2
fi
SDK_WORK=$(cd "$SDK_WORK" && pwd -P)
if [[ ! -f "$SDL_ARCHIVE" || ! -f "$SDL_RUNTIME" ]]; then
  printf '%s\n' 'check-linux-player: the qualified SDL 3.4.20 archive and runtime cache are required' >&2
  exit 2
fi
if [[ $(shasum -a 256 "$SDL_ARCHIVE" | awk '{print $1}') != \
  f3bb06f55bed9557227a700af2ea62e49497ebdf58037732a731a5fb3ef8581f ]]; then
  printf '%s\n' 'check-linux-player: SDL source archive hash does not match the qualified pin' >&2
  exit 2
fi
if [[ $(shasum -a 256 "$SDL_RUNTIME" | awk '{print $1}') != \
  c87da4040036abfe480f5721fb4f2b1bdbc46c98579d68dbe9410c82f1d8320e ]]; then
  printf '%s\n' 'check-linux-player: SDL runtime hash does not match the qualified build' >&2
  exit 2
fi
if [[ $(docker context show) != desktop-linux ]]; then
  printf '%s\n' 'check-linux-player: Docker context must be desktop-linux' >&2
  exit 2
fi
if [[ $(docker image inspect "$IMAGE" --format '{{.Id}} {{.Os}}/{{.Architecture}}') != \
  "$IMAGE linux/amd64" ]]; then
  printf '%s\n' 'check-linux-player: the exact local Ubuntu x86_64 toolchain image is unavailable' >&2
  exit 2
fi

source "$ROOT/scripts/source-worktree-fingerprint.sh"
source_worktree_fingerprint "$ROOT" > "$SDK_WORK/source-fingerprint-before-player.txt"
EXPECTED_FINGERPRINT=$(cat "$SDK_WORK/source-fingerprint-before-player.txt")
RUN_ID=$(date -u +%Y%m%dT%H%M%SZ)-$$
CONTAINER=libfuturo-linux-player-$RUN_ID
CONTAINER_SCRIPT="$SDK_WORK/check-linux-player-container.sh"
CONTAINER_LOG="$SDK_WORK/check-linux-player-container.log"
STATUS_FILE="$SDK_WORK/check-linux-player-container.status"
WAIT_SECONDS=${LIBFUTURO_LINUX_PLAYER_TIMEOUT_SECONDS:-900}
if [[ ! "$WAIT_SECONDS" =~ ^[0-9]+$ ]] || (( WAIT_SECONDS < 60 || WAIT_SECONDS > 1800 )); then
  printf '%s\n' 'check-linux-player: timeout must be an integer from 60 to 1800 seconds' >&2
  exit 2
fi
rm -f "$CONTAINER_LOG" "$STATUS_FILE"

cat > "$CONTAINER_SCRIPT" <<'CONTAINER_EOF'
#!/usr/bin/env bash
set -euo pipefail
export HOME=/tmp/libfuturo-home
mkdir -p "$HOME" /run/work/fixtures /run/work/test-home
chmod 700 "$HOME" /run/work/test-home
rm -rf /run/work/test-xdg

source /workspace/scripts/source-worktree-fingerprint.sh
source_worktree_fingerprint /workspace > /run/work/source-fingerprint-in-container-before.txt

cmake -S /workspace -B /run/work/sdk-build -G Ninja \
  -DBUILD_TESTING=OFF -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX=/run/work/sdk-prefix-player \
  -DFETCHCONTENT_FULLY_DISCONNECTED=ON \
  -DLIBFUTURO_ENABLE_MUHTARI=ON -DLIBFUTURO_MUHTARI_API_REVISION=7 \
  -DLIBFUTURO_ENABLE_GABBABOY=ON > /run/work/linux-player-sdk-configure.log 2>&1 || {
    tail -100 /run/work/linux-player-sdk-configure.log
    exit 1
  }
cmake --build /run/work/sdk-build --target libfuturo --parallel 2 \
  > /run/work/linux-player-sdk-build.log 2>&1 || {
    tail -100 /run/work/linux-player-sdk-build.log
    exit 1
  }
rm -rf /run/work/sdk-prefix-player
cmake --install /run/work/sdk-build --prefix /run/work/sdk-prefix-player \
  > /run/work/linux-player-sdk-install.log 2>&1 || {
    tail -100 /run/work/linux-player-sdk-install.log
    exit 1
  }
rm -rf /run/work/moved-sdk-player
mv /run/work/sdk-prefix-player /run/work/moved-sdk-player

muhtari=$(git -C /run/work/sdk-build/_deps/muhtari-src rev-parse HEAD)
gabbaboy=$(git -C /run/work/sdk-build/_deps/gabbaboy-src rev-parse HEAD)
nesturbator=$(git -C /run/work/sdk-build/_deps/nesturbator-src rev-parse HEAD)
test "$muhtari" = d5fd241e3f4d701d73867cc2e465c56a6fe6793d
test "$gabbaboy" = a3f3390451f9a893aa47475f15a722ada86daaa6
test "$nesturbator" = 2338608ab184f040620a30d17756f5e06a42d4e3
test -f /run/work/moved-sdk-player/share/licenses/nesturbator/LICENSE
test -f /run/work/moved-sdk-player/share/licenses/nesturbator/THIRD-PARTY-NOTICES.md

cmake -S /workspace/tests/installed-consumer -B /run/work/player-consumer-build -G Ninja \
  -DCMAKE_BUILD_TYPE=Release \
  -DEXPECTED_INSTALL_PREFIX=/run/work/moved-sdk-player \
  -DEXPECTED_MUHTARI_ENABLED=ON -DEXPECTED_MUHTARI_API_REVISION=7 \
  -DEXPECTED_MUHTARI_VERSION=0.10.0 \
  -DEXPECTED_MUHTARI_SOURCE_REVISION="$muhtari" \
  -DEXPECTED_GABBABOY_ENABLED=ON -DEXPECTED_GABBABOY_VERSION=0.3.0 \
  -DEXPECTED_GABBABOY_SOURCE_REVISION="$gabbaboy" \
  > /run/work/linux-player-consumer-configure.log 2>&1 || {
    tail -100 /run/work/linux-player-consumer-configure.log
    exit 1
  }
cmake --build /run/work/player-consumer-build \
  --target muhtari_installed_consumer gabbaboy_installed_consumer --parallel 2 \
  > /run/work/linux-player-consumer-build.log 2>&1 || {
    tail -100 /run/work/linux-player-consumer-build.log
    exit 1
  }
/run/work/player-consumer-build/muhtari_installed_consumer \
  --emit-fixture /run/work/fixtures/api7-a78.bin
/run/work/player-consumer-build/gabbaboy_installed_consumer \
  --emit-battery-fixture /run/work/fixtures/dmg-mbc1-battery.bin
test "$(wc -c < /run/work/fixtures/api7-a78.bin | tr -d ' ')" -eq 16512
test "$(wc -c < /run/work/fixtures/dmg-mbc1-battery.bin | tr -d ' ')" -eq 32768

cmake -S /workspace/src/linux-player -B /run/work/linux-player-build -G Ninja \
  -DBUILD_TESTING=ON -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX=/run/work/player-stage \
  -DLIBFUTURO_PACKAGE_PREFIX=/run/work/moved-sdk-player \
  -DLIBFUTURO_SDL3_ARCHIVE=/run/SDL3-3.4.20.tar.gz \
  -DLIBFUTURO_SDL3_LIBRARY=/run/libSDL3.so.0 \
  -DLIBFUTURO_PLAYER_A78_FIXTURE=/run/work/fixtures/api7-a78.bin \
  -DLIBFUTURO_PLAYER_DMG_FIXTURE=/run/work/fixtures/dmg-mbc1-battery.bin \
  > /run/work/linux-player-configure.log 2>&1 || {
    tail -100 /run/work/linux-player-configure.log
    exit 1
  }
cmake --build /run/work/linux-player-build --parallel 2 \
  > /run/work/linux-player-build.log 2>&1 || {
    tail -100 /run/work/linux-player-build.log
    exit 1
  }
rm -rf /run/work/linux-player-build/profile-xdg
ctest --test-dir /run/work/linux-player-build --output-on-failure \
  -R '^linux_player_profiles$' > /run/work/linux-player-ctest.log 2>&1 || {
    cat /run/work/linux-player-ctest.log
    exit 1
  }
cmake --install /run/work/linux-player-build --prefix /run/work/player-stage \
  > /run/work/linux-player-install.log 2>&1 || {
    tail -100 /run/work/linux-player-install.log
    exit 1
  }
rm -rf /run/work/relocated-player
mv /run/work/player-stage /run/work/relocated-player
PLAYER=/run/work/relocated-player/bin/libfuturo-player
PLAYER_TEST=/run/work/linux-player-build/player_test
SDL_LIB=/run/work/relocated-player/lib
LD_LIBRARY_PATH="$SDL_LIB" "$PLAYER" --help > /run/work/linux-player-help.txt
ldd "$PLAYER" > /run/work/linux-player-ldd.txt
if grep -q 'not found' /run/work/linux-player-ldd.txt; then
  cat /run/work/linux-player-ldd.txt >&2
  exit 1
fi
for notice in \
  share/licenses/libfuturo-player/SDL3/LICENSE.txt \
  share/licenses/libfuturo-player/libfuturo/LICENSE \
  share/licenses/libfuturo-player/muhtari/LICENSE \
  share/licenses/libfuturo-player/muhtari/THIRD-PARTY-NOTICES.md \
  share/licenses/libfuturo-player/gabbaboy/LICENSE \
  share/licenses/libfuturo-player/gabbaboy/THIRD_PARTY_NOTICES.md \
  share/licenses/libfuturo-player/nesturbator/LICENSE \
  share/licenses/libfuturo-player/nesturbator/THIRD-PARTY-NOTICES.md \
  share/licenses/libfuturo-player/MUHTARI-PALETTE-NOTICES.md; do
  test -s "/run/work/relocated-player/$notice"
done

run_player_test() {
  local xdg=$1
  shift
  mkdir -p "$xdg"
  chmod 700 "$xdg"
  env HOME=/run/work/test-home XDG_DATA_HOME="$xdg" \
    SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy \
    LD_LIBRARY_PATH="$SDL_LIB" "$PLAYER_TEST" "$@"
}
one_save() {
  local matches
  matches=$(find "$1" -type f -name '*.lfsave' -print)
  test -n "$matches"
  test "$(printf '%s\n' "$matches" | wc -l | tr -d ' ')" -eq 1
  printf '%s\n' "$matches"
}
hash_file() { sha256sum "$1" | awk '{print $1}'; }

run_player_test /run/work/test-xdg/regular profiles \
  /run/work/fixtures/api7-a78.bin /run/work/fixtures/dmg-mbc1-battery.bin
SAVE_XDG=/run/work/test-xdg/battery-sequence
run_player_test "$SAVE_XDG" seed /run/work/fixtures/dmg-mbc1-battery.bin
SAVE_FILE=$(one_save "$SAVE_XDG")
BEFORE_FAILURE=$(hash_file "$SAVE_FILE")
run_player_test "$SAVE_XDG" inspect /run/work/fixtures/dmg-mbc1-battery.bin
run_player_test "$SAVE_XDG" write-failure /run/work/fixtures/dmg-mbc1-battery.bin
AFTER_FAILURE=$(hash_file "$SAVE_FILE")
test "$BEFORE_FAILURE" = "$AFTER_FAILURE"
run_player_test "$SAVE_XDG" inspect /run/work/fixtures/dmg-mbc1-battery.bin
run_player_test "$SAVE_XDG" continue /run/work/fixtures/dmg-mbc1-battery.bin

STALE_XDG=/run/work/test-xdg/stale
run_player_test "$STALE_XDG" seed /run/work/fixtures/dmg-mbc1-battery.bin
run_player_test "$STALE_XDG" stale /run/work/fixtures/dmg-mbc1-battery.bin

CORRUPT_XDG=/run/work/test-xdg/corrupt
run_player_test "$CORRUPT_XDG" seed /run/work/fixtures/dmg-mbc1-battery.bin
CORRUPT_SAVE=$(one_save "$CORRUPT_XDG")
python3 - "$CORRUPT_SAVE" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
data = bytearray(p.read_bytes())
if not data:
    raise SystemExit("empty generated save")
data[-1] ^= 1
p.write_bytes(data)
PY
run_player_test "$CORRUPT_XDG" refuse /run/work/fixtures/dmg-mbc1-battery.bin

cp /run/work/fixtures/dmg-mbc1-battery.bin /run/work/fixtures/dmg-mbc1-battery-identity-variant.bin
python3 - /run/work/fixtures/dmg-mbc1-battery-identity-variant.bin <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
data = bytearray(p.read_bytes())
if len(data) != 32768:
    raise SystemExit("unexpected generated DMG fixture size")
data[0x200] ^= 0x01
p.write_bytes(data)
PY
IDENTITY_A=/run/work/test-xdg/identity-a
IDENTITY_B=/run/work/test-xdg/identity-b
run_player_test "$IDENTITY_A" seed /run/work/fixtures/dmg-mbc1-battery.bin
run_player_test "$IDENTITY_B" seed /run/work/fixtures/dmg-mbc1-battery-identity-variant.bin
IDENTITY_SAVE_A=$(one_save "$IDENTITY_A")
IDENTITY_SAVE_B=$(one_save "$IDENTITY_B")
cp "$IDENTITY_SAVE_B" "$IDENTITY_SAVE_A"
run_player_test "$IDENTITY_A" refuse /run/work/fixtures/dmg-mbc1-battery.bin

sha256sum /run/work/moved-sdk-player/lib/*.a > /run/work/linux-player-sdk-archives.sha256
sha256sum "$PLAYER" /run/work/relocated-player/lib/libSDL3.so.0 \
  /run/work/fixtures/api7-a78.bin /run/work/fixtures/dmg-mbc1-battery.bin \
  > /run/work/linux-player-artifacts.sha256
printf 'image=%s\nbase_image=%s\nplatform=linux/amd64\n' "$IMAGE" "$BASE_IMAGE" \
  > /run/work/linux-player-pins.txt
printf 'muhtari=%s\ngabbaboy=%s\nnesturbator=%s\n' \
  "$muhtari" "$gabbaboy" "$nesturbator" >> /run/work/linux-player-pins.txt
printf 'cmake='; cmake --version | sed -n 1p
printf 'compiler='; gcc --version | sed -n 1p
printf 'ninja='; ninja --version
printf 'sdl_archive_sha256='; sha256sum /run/SDL3-3.4.20.tar.gz | awk '{print $1}'
printf 'sdl_runtime_sha256='; sha256sum /run/work/relocated-player/lib/libSDL3.so.0 | awk '{print $1}'
cat /run/work/linux-player-pins.txt
cat /run/work/linux-player-artifacts.sha256
cat /run/work/linux-player-sdk-archives.sha256
cat /run/work/linux-player-ctest.log
printf 'save_failure_preserved_sha256=%s\n' "$AFTER_FAILURE"
source_worktree_fingerprint /workspace > /run/work/source-fingerprint-in-container-after.txt
if [[ $(cat /run/work/source-fingerprint-in-container-after.txt) != \
  $(cat /run/work/source-fingerprint-in-container-before.txt) ]]; then
  echo 'source fingerprint changed inside container during build/test' >&2
  exit 3
fi
printf 'container_fingerprint_before=%s\n' \
  "$(cat /run/work/source-fingerprint-in-container-before.txt)"
printf 'container_fingerprint_after=%s\n' \
  "$(cat /run/work/source-fingerprint-in-container-after.txt)"
echo 'Linux player installed consumer and dummy-driver controls passed.'
CONTAINER_EOF
chmod 700 "$CONTAINER_SCRIPT"

CONTAINER_CREATED=0
cleanup_container() {
  if [[ ${CONTAINER_CREATED:-0} == 1 ]]; then
    docker --context desktop-linux rm -f "$CONTAINER" > /dev/null 2>&1 || true
    CONTAINER_CREATED=0
  fi
}
trap cleanup_container EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
docker --context desktop-linux run -d --pull=never --platform=linux/amd64 \
  --network=none --read-only --cap-drop=ALL --security-opt=no-new-privileges \
  --pids-limit=128 --memory=6g --cpus=2 \
  --tmpfs /tmp:rw,exec,nosuid,nodev,size=512m \
  --mount "type=bind,source=$ROOT,target=/workspace,readonly" \
  --mount "type=bind,source=$SDK_WORK,target=/run/work" \
  --mount "type=bind,source=$SDL_ARCHIVE,target=/run/SDL3-3.4.20.tar.gz,readonly" \
  --mount "type=bind,source=$SDL_RUNTIME,target=/run/libSDL3.so.0,readonly" \
  --name "$CONTAINER" \
  --label org.libfuturo.project=libfuturo \
  --label org.libfuturo.task=macos-player-v1.3-phase9-10 \
  --label org.libfuturo.stage=installed-linux-player \
  -e "IMAGE=$IMAGE" -e "BASE_IMAGE=$BASE_IMAGE" \
  "$IMAGE" /bin/bash /run/work/check-linux-player-container.sh > /dev/null

CONTAINER_CREATED=1
STARTED_AT=$SECONDS
while [[ $(docker --context desktop-linux inspect --format '{{.State.Running}}' "$CONTAINER") == true ]]; do
  if (( SECONDS - STARTED_AT >= WAIT_SECONDS )); then
    printf 'check-linux-player: container exceeded %s seconds; stopping only %s\n' \
      "$WAIT_SECONDS" "$CONTAINER" >&2
    docker --context desktop-linux stop --time 5 "$CONTAINER" > /dev/null 2>&1 || true
    docker --context desktop-linux logs "$CONTAINER" > "$CONTAINER_LOG" 2>&1 || true
    cat "$CONTAINER_LOG" >&2
    exit 124
  fi
  sleep 2
done
docker --context desktop-linux inspect --format '{{.State.ExitCode}}' \
  "$CONTAINER" > "$STATUS_FILE"
docker --context desktop-linux logs "$CONTAINER" > "$CONTAINER_LOG" 2>&1 || true
cleanup_container
trap - EXIT INT TERM
cat "$CONTAINER_LOG"
if [[ $(cat "$STATUS_FILE") != 0 ]]; then
  printf 'check-linux-player: container failed (status=%s); logs: %s\n' \
    "$(cat "$STATUS_FILE")" "$CONTAINER_LOG" >&2
  exit 1
fi

source_worktree_fingerprint "$ROOT" > "$SDK_WORK/source-fingerprint-after-player.txt"
AFTER_FINGERPRINT=$(cat "$SDK_WORK/source-fingerprint-after-player.txt")
if [[ $AFTER_FINGERPRINT != "$EXPECTED_FINGERPRINT" ]]; then
  printf '%s\n' 'check-linux-player: source changed during the bounded build; result is not attributed to one snapshot' >&2
  exit 1
fi
cat > "$SDK_WORK/source-fingerprint-scopes.txt" <<EOF
Host before/after: $EXPECTED_FINGERPRINT / $AFTER_FINGERPRINT
Container before/after: $(cat "$SDK_WORK/source-fingerprint-in-container-before.txt") / $(cat "$SDK_WORK/source-fingerprint-in-container-after.txt")
Cross-environment values may differ because Git enumeration and executable-bit observations differ on this host bind mount; each environment is compared only with its own before/after value.
EOF
cat "$SDK_WORK/source-fingerprint-scopes.txt"
printf 'source_fingerprint=%s\n' "$EXPECTED_FINGERPRINT"
printf 'container_source_fingerprint=%s\n' \
  "$(cat "$SDK_WORK/source-fingerprint-in-container-before.txt")"
printf 'evidence_dir=%s\n' "$SDK_WORK"

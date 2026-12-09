#!/usr/bin/env bash
set -euo pipefail

readonly ROOT="$(cd "$(dirname "$0")/../.." && pwd -P)"
readonly RUNNER="$ROOT/tests/ubuntu-desktop-feasibility/run-guest.sh"
readonly TEMP="$(mktemp -d "${TMPDIR:-/tmp}/libfuturo-phase8-runner-safety.XXXXXX")"
trap 'rm -rf -- "$TEMP"' EXIT

bash -n "$RUNNER"
sed -n '/^package_plan_contains_only_requested() {$/,/^}$/p' "$RUNNER" >"$TEMP/package-plan-parser.sh"
sed -n '/^package_plan_matches_preflight() {$/,/^}$/p' "$RUNNER" >>"$TEMP/package-plan-parser.sh"
sed -n '/^compute_package_install_timeout() {$/,/^}$/p' "$RUNNER" >>"$TEMP/package-plan-parser.sh"
sed -n '/^run_bounded() {$/,/^}$/p' "$RUNNER" >>"$TEMP/package-plan-parser.sh"
sed -n '/^acquire_apt_frontend_lock() {$/,/^release_apt_frontend_lock() {$/p' "$RUNNER" | sed '$d' >>"$TEMP/package-plan-parser.sh"
sed -n '/^release_apt_frontend_lock() {$/,/^service_policy_wrapper_content() {$/p' "$RUNNER" | sed '$d' >>"$TEMP/package-plan-parser.sh"
sed -n '/^service_policy_wrapper_content() {$/,/^stop_package_process() {$/p' "$RUNNER" | sed '$d' >>"$TEMP/package-plan-parser.sh"
sed -n '/^recover_service_policy() {$/,/^install_service_policy() {$/p' "$RUNNER" | sed '$d' >>"$TEMP/package-plan-parser.sh"
sed -n '/^install_service_policy() {$/,/^emit_blocked() {$/p' "$RUNNER" | sed '$d' >>"$TEMP/package-plan-parser.sh"
[[ -s "$TEMP/package-plan-parser.sh" ]]
# shellcheck disable=SC1091
source "$TEMP/package-plan-parser.sh"

if [[ "$(uname -s)" == "Darwin" ]]; then
  mkdir -m 700 "$TEMP/bin"
  cat >"$TEMP/bin/stat" <<'EOF'
#!/usr/bin/env bash
case "${2:-}" in
  %u) id -u ;;
  %a) printf '700\n' ;;
  *) exit 64 ;;
esac
EOF
  chmod 755 "$TEMP/bin/stat"
  PATH="$TEMP/bin:$PATH"
  export PATH
fi

cat >"$TEMP/safe-plan.txt" <<'EOF'
Inst libx11-dev (2:1.8.7-1ubuntu1 Ubuntu:24.04/noble-updates [amd64])
Inst libpulse-dev (1:16.1+dfsg1-2ubuntu10.1 Ubuntu:24.04/noble-updates [amd64])
Conf libx11-dev (2:1.8.7-1ubuntu1 Ubuntu:24.04/noble-updates [amd64])
0 upgraded, 2 newly installed, 0 to remove and 0 not upgraded.
EOF
cat >"$TEMP/upgrade-plan.txt" <<'EOF'
Inst systemd [255.4-1ubuntu8] (255.4-1ubuntu8.2 Ubuntu:24.04/noble-updates [amd64])
1 upgraded, 0 newly installed, 0 to remove and 0 not upgraded.
EOF
cat >"$TEMP/remove-plan.txt" <<'EOF'
Remv obsolete-package [1.0]
0 upgraded, 0 newly installed, 1 to remove and 0 not upgraded.
EOF
cat >"$TEMP/unparseable-plan.txt" <<'EOF'
The package manager printed no recognizable transaction summary.
EOF
cat >"$TEMP/unexpected-dependency-plan.txt" <<'EOF'
Inst libx11-dev (2:1.8.7-1ubuntu1 Ubuntu:24.04/noble-updates [amd64])
Inst curl (8.5.0-2ubuntu10 Ubuntu:24.04/noble-updates [amd64])
0 upgraded, 2 newly installed, 0 to remove and 0 not upgraded.
EOF
cat >"$TEMP/virtual-plan.txt" <<'EOF'
Inst audio-client (1.0 Ubuntu:24.04/noble [amd64])
Inst audio-provider (1.0 Ubuntu:24.04/noble [amd64])
0 upgraded, 2 newly installed, 0 to remove and 0 not upgraded.
EOF
cp "$TEMP/safe-plan.txt" "$TEMP/safe-plan-recheck.txt"
sed 's/2 newly installed/1 newly installed/' "$TEMP/safe-plan.txt" >"$TEMP/drifted-plan-recheck.txt"

package_plan_contains_only_requested "$TEMP/safe-plan.txt" amd64 libx11-dev libpulse-dev
if package_plan_contains_only_requested "$TEMP/virtual-plan.txt" amd64 audio-client; then
  echo "accepted an apt dependency outside the fixed package allowlist" >&2
  exit 1
fi
package_plan_matches_preflight "$TEMP/safe-plan.txt" "$TEMP/safe-plan-recheck.txt"
if package_plan_matches_preflight "$TEMP/safe-plan.txt" "$TEMP/drifted-plan-recheck.txt"; then
  echo "accepted a package plan changed after preflight" >&2
  exit 1
fi

HARD_LIMIT=900
PACKAGE_INSTALL_LIMIT=120
PACKAGE_KILL_GRACE=5
timeout_arg=$(compute_package_install_timeout 0)
[[ "$timeout_arg" == "115" && $((timeout_arg + PACKAGE_KILL_GRACE)) -eq 120 ]]
timeout_arg=$(compute_package_install_timeout 100)
[[ "$timeout_arg" == "35" && $((timeout_arg + PACKAGE_KILL_GRACE)) -eq 40 ]]
if compute_package_install_timeout 135 >/dev/null; then
  echo "accepted an install timeout that has no room for the kill grace" >&2
  exit 1
fi
TIMEOUT_ARG_FILE="$TEMP/timeout-args"
timeout() {
  [[ "$1" == "--signal=TERM" && "$2" == "--kill-after=$PACKAGE_KILL_GRACE" ]] || return 64
  printf '%s\n%s\n' "$2" "$3" >"$TIMEOUT_ARG_FILE"
  shift 3
  "$@"
}
apt_lock_child_pid_file=
package_process_pid=
run_bounded "$timeout_arg" true
[[ "$(cat "$TIMEOUT_ARG_FILE")" == $'--kill-after=5\n35' ]]

root_temp="$TEMP/apt-lock"
mkdir -m 700 "$root_temp"
apt_frontend_lock_pid=
apt_lock_child_pid_file=
apt_lock_launch_marker=
apt_lock_wait_seconds_file=
APT_FRONTEND_LOCK="$TEMP/apt-lock-frontend"
APT_LISTS_LOCK="$TEMP/apt-lock-lists"
APT_ARCHIVES_LOCK="$TEMP/apt-lock-archives"
touch "$APT_FRONTEND_LOCK" "$APT_LISTS_LOCK" "$APT_ARCHIVES_LOCK"
chmod 600 "$APT_FRONTEND_LOCK" "$APT_LISTS_LOCK" "$APT_ARCHIVES_LOCK"
if ! acquire_apt_frontend_lock "$APT_FRONTEND_LOCK" "$APT_LISTS_LOCK" "$APT_ARCHIVES_LOCK"; then
  echo "failed to acquire the offline apt lock fixture" >&2
  exit 1
fi
python3 - "$APT_FRONTEND_LOCK" "$APT_LISTS_LOCK" "$APT_ARCHIVES_LOCK" <<'PY'
import fcntl, os, sys
for path in sys.argv[1:]:
    fd = os.open(path, os.O_RDWR)
    try:
        fcntl.lockf(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        pass
    else:
        raise SystemExit(f"package-manager lock was not held: {path}")
PY
release_apt_frontend_lock
python3 - "$APT_LISTS_LOCK" <<'PY' >"$TEMP/apt-lock-contender-ready" 2>&1 &
import fcntl, os, sys, time
fd = os.open(sys.argv[1], os.O_RDWR)
fcntl.lockf(fd, fcntl.LOCK_EX)
print("locked", flush=True)
time.sleep(0.5)
PY
apt_contender_pid=$!
for attempt in {1..30}; do
  grep -qx locked "$TEMP/apt-lock-contender-ready" 2>/dev/null && break
  sleep 0.05
done
grep -qx locked "$TEMP/apt-lock-contender-ready" || { kill "$apt_contender_pid" 2>/dev/null || true; wait "$apt_contender_pid" 2>/dev/null || true; echo "apt lock contention fixture did not start" >&2; exit 1; }
if acquire_apt_frontend_lock "$APT_FRONTEND_LOCK" "$APT_LISTS_LOCK" "$APT_ARCHIVES_LOCK"; then
  echo "acquired APT locks while an updater held the lists lock" >&2
  release_apt_frontend_lock
  exit 1
fi
wait "$apt_contender_pid"

assert_bounded_parent_death_hold() {
  local name="$1" publish_pid="$2" window_root="$TEMP/apt-kill-window-$1"
  mkdir -m 700 "$window_root"
  if (
    root_temp="$window_root"
    apt_frontend_lock_pid=
    apt_lock_child_pid_file=
    apt_lock_launch_marker=
    apt_lock_wait_seconds_file=
    apt_lock_cleanup_pending_marker=
    acquire_apt_frontend_lock "$APT_FRONTEND_LOCK" "$APT_LISTS_LOCK" "$APT_ARCHIVES_LOCK"
    printf '%s\n' "$apt_frontend_lock_pid" >"$window_root/helper.pid"
    printf '2\n' >"$apt_lock_wait_seconds_file"
    : >"$apt_lock_launch_marker"
    if [[ "$publish_pid" == "yes" ]]; then printf '%s\n' "$$" >"$apt_lock_child_pid_file"; fi
    kill -KILL "$BASHPID"
  ) >/dev/null 2>&1; then
    echo "forced-kill $name fixture unexpectedly survived" >&2
    exit 1
  fi
  python3 - "$APT_FRONTEND_LOCK" "$APT_LISTS_LOCK" "$APT_ARCHIVES_LOCK" <<'PY'
import fcntl, os, sys, time
time.sleep(0.3)
for path in sys.argv[1:]:
    fd = os.open(path, os.O_RDWR)
    try:
        fcntl.lockf(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        pass
    else:
        raise SystemExit(f"{path} unlocked before the bounded owner-death hold")
PY
  python3 - "$APT_FRONTEND_LOCK" "$APT_LISTS_LOCK" "$APT_ARCHIVES_LOCK" <<'PY'
import fcntl, os, sys, time
deadline = time.monotonic() + 5
while time.monotonic() < deadline:
    locked = False
    for path in sys.argv[1:]:
        fd = os.open(path, os.O_RDWR)
        try:
            fcntl.lockf(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
            fcntl.lockf(fd, fcntl.LOCK_UN)
        except BlockingIOError:
            locked = True
        finally:
            os.close(fd)
    if not locked:
        break
    time.sleep(0.05)
else:
    raise SystemExit("owner-death lock holder did not release after its bounded fallback")
PY
}

# Check both sides of PID publication; the PID value is intentionally live in
# the second fixture to prove cleanup does not depend on PID polling.
assert_bounded_parent_death_hold before_pid no
assert_bounded_parent_death_hold after_pid yes
if package_plan_contains_only_requested "$TEMP/upgrade-plan.txt" amd64 systemd; then
  echo "accepted an upgrade transaction" >&2
  exit 1
fi
if package_plan_contains_only_requested "$TEMP/remove-plan.txt" amd64 obsolete-package; then
  echo "accepted a removal transaction" >&2
  exit 1
fi
if package_plan_contains_only_requested "$TEMP/unparseable-plan.txt" amd64 libx11-dev; then
  echo "accepted a transaction without a summary" >&2
  exit 1
fi
if package_plan_contains_only_requested "$TEMP/unexpected-dependency-plan.txt" amd64 libx11-dev; then
  echo "accepted an apt package outside the fixed package allowlist" >&2
  exit 1
fi

POLICY_ROOT="$TEMP/policy-fixture"
POLICY_RUNTIME="$POLICY_ROOT/run"
POLICY_USR="$POLICY_ROOT/usr"
mkdir -m 700 -p "$POLICY_RUNTIME" "$POLICY_USR"
: >"$POLICY_RUNTIME/desktop-sdl.lock"
chmod 600 "$POLICY_RUNTIME/desktop-sdl.lock"
SERVICE_POLICY_PATH="$POLICY_USR/policy-rc.d"
SERVICE_POLICY_MARKER="$POLICY_RUNTIME/service-policy-owner.json"
SERVICE_POLICY_STAGE_PREFIX="$POLICY_USR/.policy-stage."
SERVICE_POLICY_ANCHOR_PREFIX="$POLICY_USR/.policy-owner."
GUEST_LOCK_DIRECTORY="$POLICY_RUNTIME"
GUEST_LOCK_PATH="$POLICY_RUNTIME/desktop-sdl.lock"
install_service_policy
[[ -f "$SERVICE_POLICY_PATH" && -f "$SERVICE_POLICY_MARKER" ]]
ANCHOR=$(compgen -G "$SERVICE_POLICY_ANCHOR_PREFIX*" | head -n 1)
[[ -n "$ANCHOR" && "$(stat -f %i "$SERVICE_POLICY_PATH" 2>/dev/null || stat -c %i "$SERVICE_POLICY_PATH")" == "$(stat -f %i "$ANCHOR" 2>/dev/null || stat -c %i "$ANCHOR")" ]]
recover_service_policy
[[ ! -e "$SERVICE_POLICY_PATH" && ! -e "$SERVICE_POLICY_MARKER" && ! -e "$ANCHOR" ]]

# A parent death cannot release the POSIX frontend lock while its forked
# install descendant still owns the inherited open-file description.
install_service_policy
python3 - "$SERVICE_POLICY_PATH" "$GUEST_LOCK_PATH" "$SERVICE_POLICY_MARKER" "$SERVICE_POLICY_ANCHOR_PREFIX" <<'PY'
import os, subprocess, sys, time
policy, lock_path, marker, anchor_prefix = sys.argv[1:]
lock_fd = os.open(lock_path, os.O_RDWR)
import fcntl
fcntl.flock(lock_fd, fcntl.LOCK_EX)
ready_r, ready_w = os.pipe()
release_r, release_w = os.pipe()
runner = os.fork()
if runner == 0:
    os.close(ready_r)
    os.close(release_w)
    descendant = os.fork()
    if descendant == 0:
        os.close(ready_w)
        os.read(release_r, 1)
        os.close(lock_fd)
        os._exit(0)
    os.close(release_r)
    os.write(ready_w, str(descendant).encode("ascii"))
    os.close(ready_w)
    os._exit(0)
os.close(ready_w)
os.close(release_r)
descendant = int(os.read(ready_r, 64).decode("ascii"))
os.close(ready_r)
os.waitpid(runner, 0)
os.close(lock_fd)
denied = subprocess.run([sys.executable, policy], check=False)
if denied.returncode != 101 or not os.path.exists(policy) or not os.path.exists(marker):
    raise SystemExit("policy wrapper did not deny during descendant-held lock")
os.write(release_w, b"x")
os.close(release_w)
deadline = time.monotonic() + 5
while time.monotonic() < deadline:
    result = subprocess.run([sys.executable, policy], check=False)
    if result.returncode == 0:
        break
    if result.returncode != 101:
        raise SystemExit(f"policy wrapper failed closed with status {result.returncode}")
    time.sleep(0.05)
else:
    raise SystemExit("policy wrapper did not self-clean after descendant exit")
PY
[[ ! -e "$SERVICE_POLICY_PATH" && ! -e "$SERVICE_POLICY_MARKER" ]]
if compgen -G "$SERVICE_POLICY_ANCHOR_PREFIX*" >/dev/null; then
  echo "left the owned inode anchor after forced-parent recovery" >&2
  exit 1
fi

# Simulate reboot clearing /run while the installed policy wrapper survives.
install_service_policy
rm -rf -- "$POLICY_RUNTIME"
python3 "$SERVICE_POLICY_PATH"
[[ ! -e "$SERVICE_POLICY_PATH" ]]
if compgen -G "$SERVICE_POLICY_ANCHOR_PREFIX*" >/dev/null; then
  echo "left the durable inode anchor after stale-/run recovery" >&2
  exit 1
fi
mkdir -m 700 "$POLICY_RUNTIME"
: >"$GUEST_LOCK_PATH"
chmod 600 "$GUEST_LOCK_PATH"

PREEXISTING_ROOT="$TEMP/preexisting"
mkdir -m 700 -p "$PREEXISTING_ROOT/usr" "$PREEXISTING_ROOT/run"
: >"$PREEXISTING_ROOT/run/desktop-sdl.lock"
chmod 600 "$PREEXISTING_ROOT/run/desktop-sdl.lock"
PREEXISTING="$PREEXISTING_ROOT/usr/policy-rc.d"
printf '#!/bin/sh\nexit 0\n' >"$PREEXISTING"
chmod 755 "$PREEXISTING"
SERVICE_POLICY_PATH="$PREEXISTING"
SERVICE_POLICY_MARKER="$PREEXISTING_ROOT/run/service-policy-owner.json"
SERVICE_POLICY_STAGE_PREFIX="$PREEXISTING_ROOT/usr/.policy-stage."
SERVICE_POLICY_ANCHOR_PREFIX="$PREEXISTING_ROOT/usr/.policy-owner."
GUEST_LOCK_DIRECTORY="$PREEXISTING_ROOT/run"
GUEST_LOCK_PATH="$PREEXISTING_ROOT/run/desktop-sdl.lock"
if install_service_policy; then
  echo "replaced a pre-existing service policy" >&2
  exit 1
fi
[[ "$(cat "$PREEXISTING")" == $'#!/bin/sh\nexit 0' && ! -e "$SERVICE_POLICY_MARKER" ]]

SERVICE_POLICY_PATH="$POLICY_USR/policy-rc.d"
SERVICE_POLICY_MARKER="$POLICY_RUNTIME/service-policy-owner.json"
SERVICE_POLICY_STAGE_PREFIX="$POLICY_USR/.policy-stage."
SERVICE_POLICY_ANCHOR_PREFIX="$POLICY_USR/.policy-owner."
GUEST_LOCK_DIRECTORY="$POLICY_RUNTIME"
GUEST_LOCK_PATH="$POLICY_RUNTIME/desktop-sdl.lock"
install_service_policy
printf '#!/bin/sh\nexit 0\n' >"$TEMP/replacement-policy"
chmod 755 "$TEMP/replacement-policy"
mv -- "$TEMP/replacement-policy" "$SERVICE_POLICY_PATH"
recover_service_policy
[[ "$(cat "$SERVICE_POLICY_PATH")" == $'#!/bin/sh\nexit 0' && ! -e "$SERVICE_POLICY_MARKER" ]]
if compgen -G "$SERVICE_POLICY_ANCHOR_PREFIX*" >/dev/null; then
  echo "left an owned anchor when preserving a replaced policy" >&2
  exit 1
fi

assert_policy_after_owner_death() {
  local label="$1" corrupt_identity="$2" root="$TEMP/policy-after-owner-death-$1"
  local runtime="$root/run" usr="$root/usr" lockroot="$root/apt-locks" owner_root="$root/owner"
  mkdir -m 700 -p "$runtime" "$usr" "$lockroot" "$owner_root"
  : >"$runtime/desktop-sdl.lock"
  chmod 600 "$runtime/desktop-sdl.lock"
  SERVICE_POLICY_PATH="$usr/policy-rc.d"
  SERVICE_POLICY_MARKER="$runtime/service-policy-owner.json"
  SERVICE_POLICY_STAGE_PREFIX="$usr/.policy-stage."
  SERVICE_POLICY_ANCHOR_PREFIX="$usr/.policy-owner."
  GUEST_LOCK_DIRECTORY="$runtime"
  GUEST_LOCK_PATH="$runtime/desktop-sdl.lock"
  install_service_policy
  if [[ "$corrupt_identity" == "yes" ]]; then
    printf '{}\n' >"$SERVICE_POLICY_MARKER"
    chmod 600 "$SERVICE_POLICY_MARKER"
  fi

  OWNER_FRONTEND_LOCK="$lockroot/frontend.lock"
  OWNER_LISTS_LOCK="$lockroot/lists.lock"
  OWNER_ARCHIVES_LOCK="$lockroot/archives.lock"
  touch "$OWNER_FRONTEND_LOCK" "$OWNER_LISTS_LOCK" "$OWNER_ARCHIVES_LOCK"
  chmod 600 "$OWNER_FRONTEND_LOCK" "$OWNER_LISTS_LOCK" "$OWNER_ARCHIVES_LOCK"
  if (
    root_temp="$owner_root"
    apt_frontend_lock_pid=
    apt_lock_child_pid_file=
    apt_lock_launch_marker=
    apt_lock_wait_seconds_file=
    apt_lock_cleanup_pending_marker=
    exec 9>>"$GUEST_LOCK_PATH"
    python3 - <<'PY'
import fcntl
fcntl.flock(9, fcntl.LOCK_EX | fcntl.LOCK_NB)
PY
    acquire_apt_frontend_lock "$OWNER_FRONTEND_LOCK" "$OWNER_LISTS_LOCK" "$OWNER_ARCHIVES_LOCK"
    printf '2\n' >"$apt_lock_wait_seconds_file"
    : >"$apt_lock_cleanup_pending_marker"
    kill -KILL "$BASHPID"
  ) >/dev/null 2>&1; then
    echo "owner-death fixture unexpectedly survived for $label" >&2
    return 1
  fi

  policy_status=0
  python3 "$SERVICE_POLICY_PATH" || policy_status=$?
  if [[ "$policy_status" != "101" ]]; then
    echo "policy did not deny with its expected status while the owner-death lock was held ($label)" >&2
    return 1
  fi
  python3 - "$OWNER_FRONTEND_LOCK" "$OWNER_LISTS_LOCK" "$OWNER_ARCHIVES_LOCK" <<'PY'
import fcntl, os, sys
for path in sys.argv[1:]:
    fd = os.open(path, os.O_RDWR)
    try:
        fcntl.lockf(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        pass
    else:
        raise SystemExit(f"owner-death fallback released a lock too early: {path}")
PY
  python3 - "$OWNER_FRONTEND_LOCK" "$OWNER_LISTS_LOCK" "$OWNER_ARCHIVES_LOCK" <<'PY'
import fcntl, os, sys, time
deadline = time.monotonic() + 5
while time.monotonic() < deadline:
    locked = False
    for path in sys.argv[1:]:
        fd = os.open(path, os.O_RDWR)
        try:
            fcntl.lockf(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
            fcntl.lockf(fd, fcntl.LOCK_UN)
        except BlockingIOError:
            locked = True
        finally:
            os.close(fd)
    if not locked:
        break
    time.sleep(0.05)
else:
    raise SystemExit("owner-death fallback did not release locks within its bound")
PY

  if [[ "$corrupt_identity" == "yes" ]]; then
    policy_status=0
    python3 "$SERVICE_POLICY_PATH" || policy_status=$?
    if [[ "$policy_status" != "101" ]]; then
      echo "policy did not deny with its expected status with a mismatched owner marker" >&2
      return 1
    fi
    [[ -f "$SERVICE_POLICY_PATH" && -f "$SERVICE_POLICY_MARKER" ]]
    if compgen -G "$SERVICE_POLICY_ANCHOR_PREFIX*" >/dev/null; then :; else
      echo "lost the owner anchor while failing closed" >&2
      return 1
    fi
  else
    python3 "$SERVICE_POLICY_PATH"
    [[ ! -e "$SERVICE_POLICY_PATH" && ! -e "$SERVICE_POLICY_MARKER" ]]
    if compgen -G "$SERVICE_POLICY_ANCHOR_PREFIX*" >/dev/null; then
      echo "did not self-recover a matching owned policy" >&2
      return 1
    fi
  fi
}

assert_policy_after_owner_death matching-identity no
assert_policy_after_owner_death mismatched-identity yes

RECOVERY_FAIL_ROOT="$TEMP/recovery-failure"
mkdir -m 700 "$RECOVERY_FAIL_ROOT"
root_temp="$RECOVERY_FAIL_ROOT/work"
mkdir -m 700 "$root_temp"
apt_frontend_lock_pid=
apt_lock_child_pid_file=
apt_lock_launch_marker=
apt_lock_wait_seconds_file=
apt_lock_cleanup_pending_marker=
FAIL_FRONTEND_LOCK="$RECOVERY_FAIL_ROOT/frontend.lock"
FAIL_LISTS_LOCK="$RECOVERY_FAIL_ROOT/lists.lock"
FAIL_ARCHIVES_LOCK="$RECOVERY_FAIL_ROOT/archives.lock"
touch "$FAIL_FRONTEND_LOCK" "$FAIL_LISTS_LOCK" "$FAIL_ARCHIVES_LOCK"
chmod 600 "$FAIL_FRONTEND_LOCK" "$FAIL_LISTS_LOCK" "$FAIL_ARCHIVES_LOCK"
if ! acquire_apt_frontend_lock "$FAIL_FRONTEND_LOCK" "$FAIL_LISTS_LOCK" "$FAIL_ARCHIVES_LOCK"; then
  echo "failed to acquire recovery-failure lock fixture" >&2
  exit 1
fi
: >"$apt_lock_cleanup_pending_marker"
recover_service_policy() { return 1; }
if restore_service_policy_before_apt_unlock "$apt_lock_cleanup_pending_marker"; then
  echo "released APT locks after service-policy recovery failed" >&2
  exit 1
fi
[[ -f "$apt_lock_cleanup_pending_marker" && -d "$root_temp" ]]
python3 - "$FAIL_FRONTEND_LOCK" "$FAIL_LISTS_LOCK" "$FAIL_ARCHIVES_LOCK" <<'PY'
import fcntl, os, sys
for path in sys.argv[1:]:
    fd = os.open(path, os.O_RDWR)
    try:
        fcntl.lockf(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        pass
    else:
        raise SystemExit(f"recovery failure released package-manager lock: {path}")
PY
release_apt_frontend_lock

python3 - "$RUNNER" "$ROOT/tests/ubuntu-desktop-feasibility/check-runner-safety.sh" <<'PY'
import re, sys
from pathlib import Path

source = Path(sys.argv[1]).read_text(encoding="utf-8")
recovery = Path(sys.argv[1]).with_name("session-recovery.py").read_text(encoding="utf-8")
unlock = Path(sys.argv[1]).with_name("session-unlock.py").read_text(encoding="utf-8")
cleanup_block = source[source.index("root_cleanup() {"):source.index("root_signal() {")]
run_bounded_block = source[source.index("run_bounded() {"):source.index("acquire_apt_frontend_lock() {")]
owner_lock_block = source[source.index("python3 - \"$apt_lock_launch_marker\""):source.index("PY\n  apt_frontend_lock_pid=$!")]
policy_unlock_block = source[source.index("restore_service_policy_before_apt_unlock() {"):source.index("emit_blocked() {")]
checks = {
    "dedicated_root_lock_precedes_package_manager": "GUEST_LOCK_DIRECTORY='/run/libfuturo-phase8-guard'" in source and 'exec 9>>"$GUEST_LOCK_PATH"' in source and source.index('exec 9>>"$GUEST_LOCK_PATH"') < source.index("apt-get -o Debug::NoLocking=1 --simulate") < source.index("apt-get -o Debug::NoLocking=1 install"),
    "lock_collision_is_fail_closed": "if ! flock -n 9" in source and "guest_run_already_active" in source,
    "cleanup_trap_precedes_package_manager": source.index("trap root_cleanup EXIT") < source.index("apt-get -o Debug::NoLocking=1 --simulate"),
    "session_gate_fails_closed_before_package_setup": source.index("trap root_cleanup EXIT") < source.index("if ! session_gate_result=") < source.index("if ! acquire_apt_frontend_lock; then") < source.index("apt-get -o Debug::NoLocking=1 --simulate"),
    "created_or_reused_session_cleaned_before_root_scratch": 'python3 "$session_gate" --cleanup --state-file "$session_state_file"' in cleanup_block and cleanup_block.index('python3 "$session_gate" --cleanup --state-file "$session_state_file"') < cleanup_block.index('rm -rf -- "$root_temp"') and "preserve_root_temp=1" in cleanup_block,
    "recovery_precedes_package_and_native_probe": source.index("--prepare --state-file \"$session_state_file\"") < source.index("if ! acquire_apt_frontend_lock; then") < source.index('bash "$source_copy/run-guest.sh"'),
    "recovery_source_is_in_root_and_unprivileged_copies": 'cp -- "$recovery_source" "$root_temp/session-recovery.py"' in source and "session-recovery.py run-guest.sh" in source,
    "session_result_is_exported_for_early_blockers": 'export LF_PHASE8_SESSION_ACTION="$session_action" LF_PHASE8_DCV_TYPE="$session_dcv_type" LF_PHASE8_XDCV="$session_xdcv"' in source,
    "guest_deadline_reserves_cleanup_budget": "readonly CLEANUP_RESERVE=45" in source and "HARD_LIMIT - (SECONDS - whole_started) - CLEANUP_RESERVE" in source,
    "guest_v2_binds_session_recovery_status": '"schema": "libfuturo.phase8.guest-result.v2"' in source and '"session_recovery": {' in source,
    "nice_xdcv_is_not_in_guest_allowlist": "nice-xdcv" not in source[source.index("readonly PACKAGE_ALLOWLIST="):source.index(")", source.index("readonly PACKAGE_ALLOWLIST="))],
    "capture_uses_root_private_directory": 'child_output="$root_temp/guest-output.json"' in source and 'child_stderr="$root_temp/guest-stderr.log"' in source,
    "desktop_owned_work_is_not_capture_parent": 'child_output="$temp/' not in source and 'child_stderr="$temp/' not in source,
    "immutable_root_source_is_separate": 'source_copy="$source_temp/source"' in source and 'chown -R "$candidate_uid"' not in source,
    "apt_transaction_cannot_add_packages_outside_allowlist": "installed_names.issubset(requested)" in source and "apt-cache depends --recurse --important" not in source,
    "apt_preflights_and_disables_upgrades_removals": source.count("apt-get -o Debug::NoLocking=1 --simulate install -y --no-install-recommends --no-upgrade --no-remove") == 2 and "apt-get -o Debug::NoLocking=1 install -y --no-install-recommends --no-upgrade --no-remove" in source,
    "service_actions_denied_while_guest_lock_held": "fcntl.flock(lock_fd, fcntl.LOCK_EX | fcntl.LOCK_NB)" in source and "return DENY" in source,
    "run_marker_records_wrapper_inode": '"device": stage_info.st_dev' in source and '"inode": stage_info.st_ino' in source and "SERVICE_POLICY_MARKER='/run/libfuturo-phase8-guard/service-policy-owner.json'" in source,
    "stale_run_state_self_recovers_by_anchor_inode": "SERVICE_POLICY_ANCHOR_PREFIX='/usr/sbin/.libfuturo-phase8-policy-rc.d.owner.'" in source and "durable hardlink anchor still proves" in source,
    "preexisting_service_policy_is_preserved": '[[ ! -e "$policy_path" && ! -L "$policy_path" ]] || return 1' in source,
    "apt_frontend_lock_covers_plan_and_install": "fcntl.lockf(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)" in source and source.index("acquire_apt_frontend_lock; then") < source.index("apt-get -o Debug::NoLocking=1 --simulate install") < source.index("apt-get -o Debug::NoLocking=1 install"),
    "apt_inputs_and_archive_locks_held": all(path in source for path in ("/var/lib/dpkg/lock-frontend", "/var/lib/apt/lists/lock", "/var/cache/apt/archives/lock")),
    "apt_plan_is_repeated_before_install": "package_plan_matches_preflight \"$package_plan\" \"$package_recheck\"" in source and "package_transaction_plan_drift" in source,
    "dpkg_knows_frontend_lock_is_held": "env DPKG_FRONTEND_LOCKED=1 apt-get -o Debug::NoLocking=1" in source,
    "pid_publication_race_has_bounded_parent_death_hold": "apt-install-launching" in source and "owner_deadline" in owner_lock_block and "os.kill(child_pid" not in owner_lock_block and run_bounded_block.rindex("rm -f -- \"$apt_lock_launch_marker\"") > run_bounded_block.index('wait "$package_process_pid" || status'),
    "cleanup_restores_policy_before_unlock": policy_unlock_block.index("if ! recover_service_policy; then") < policy_unlock_block.index("release_apt_frontend_lock") and cleanup_block.index("restore_service_policy_before_apt_unlock") < cleanup_block.index("rm -rf -- \"$root_temp\""),
    "recovery_failure_skips_immediate_unlock_and_preserves_journal": "apt-policy-cleanup-pending" in source and "root_cleanup_status=blocked" in cleanup_block and "return 1" in cleanup_block,
    "owner_death_unlock_is_bounded_and_identity_checked": "owner_deadline" in owner_lock_block and "wait_seconds = min(max(wait_seconds, 1), 120)" in owner_lock_block and "marker does not identify this wrapper" in source,
    "post_owner_death_policy_fixture_covers_both_identity_outcomes": "assert_policy_after_owner_death matching-identity no" in Path(sys.argv[2]).read_text(encoding="utf-8") and "assert_policy_after_owner_death mismatched-identity yes" in Path(sys.argv[2]).read_text(encoding="utf-8"),
    "install_timeout_recomputed_before_run": source.index('install_elapsed=$((SECONDS - whole_started))') < source.index('run_bounded "$package_timeout"') and "remaining - PACKAGE_KILL_GRACE" in source and "timeout --signal=TERM --kill-after=\"$PACKAGE_KILL_GRACE\"" in source,
    "no_index_refresh_or_service_restart": "apt-get update" not in source and "apt-get autoremove" not in source and "systemctl restart" not in source and re.search(r"^\s*reboot(?:\s|$)", source, re.M) is None,
}
recovery_checks = {
    "xdcv_check_precedes_console_close_and_virtual_create": recovery.index('xdcv = _xdcv_status(run, which)') < recovery.index('["dcv", "close-session", prior_console]') < recovery.index('[\n        "dcv", "create-session"'),
    "created_session_uses_exact_display_gate": "require_unique_created_target(run, deadline, expected_display)" in unlock,
    "existing_reuse_still_requires_remote_yes": 'or session.remote != "yes"' in unlock,
    "ambiguous_create_retains_provenance": 'if state["phase"] == "create_dispatched":' in recovery and 'raise RecoveryFailure("dcv_virtual_create_ambiguous", cleanup=True)' in recovery,
    "complete_inventory_rechecked_before_virtual_create": 'before_create = _dcv_list(run, deadline, clock, after_close=prior_console or None)' in recovery and recovery.index('before_create = _dcv_list(run, deadline, clock, after_close=prior_console or None)') < recovery.index('"dcv", "create-session"') and recovery.index('if _logind_sessions(unlock, login_run, deadline):', recovery.index('before_create = _dcv_list(run, deadline, clock, after_close=prior_console or None)')) < recovery.index('"dcv", "create-session"'),
    "created_cleanup_rejects_extra_sessions": 'or len(inventory) != 1' in recovery and "if after:" in recovery,
    "created_cleanup_rechecks_clients_after_lock_restore": recovery.index('restore_created_session(', recovery.index('def cleanup(')) < recovery.index('final_inventory = _dcv_list(run, deadline)', recovery.index('def cleanup(')) < recovery.index('["dcv", "close-session", state["session_id"]]', recovery.index('def cleanup(')) and "_check_no_clients(final_inventory)" in recovery,
    "lock_restore_requires_full_expected_identity": "session.identity != expected_identity" in unlock,
    "helper_has_no_package_or_service_mutation": re.search(r"\b(?:apt-get|apt|sudo|systemctl|reboot|shutdown)\b", recovery) is None,
}
checks.update(recovery_checks)
for label, passed in checks.items():
    print(f"{label}={'pass' if passed else 'fail'}")
if not all(checks.values()):
    raise SystemExit(1)
PY

echo "phase8_runner_safety=pass"

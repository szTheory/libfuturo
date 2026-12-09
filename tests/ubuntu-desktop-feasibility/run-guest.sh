#!/usr/bin/env bash
set -uo pipefail

readonly SDL_URL='https://github.com/libsdl-org/SDL/releases/download/release-3.4.20/SDL3-3.4.20.tar.gz'
readonly SDL_SHA256='f3bb06f55bed9557227a700af2ea62e49497ebdf58037732a731a5fb3ef8581f'
readonly HARD_LIMIT=900
readonly CLEANUP_RESERVE=45
readonly PACKAGE_INSTALL_LIMIT=120
readonly PACKAGE_PLAN_LIMIT=30
readonly PACKAGE_KILL_GRACE=5
readonly PACKAGE_INDEX_MAX_AGE=604800
readonly GUEST_LOCK_DIRECTORY='/run/libfuturo-phase8-guard'
readonly GUEST_LOCK_PATH='/run/libfuturo-phase8-guard/desktop-sdl.lock'
readonly SERVICE_POLICY_PATH='/usr/sbin/policy-rc.d'
readonly SERVICE_POLICY_MARKER='/run/libfuturo-phase8-guard/service-policy-owner.json'
readonly SERVICE_POLICY_STAGE_PREFIX='/usr/sbin/.libfuturo-phase8-policy-rc.d.stage.'
readonly SERVICE_POLICY_ANCHOR_PREFIX='/usr/sbin/.libfuturo-phase8-policy-rc.d.owner.'
readonly PACKAGE_ALLOWLIST=(
  build-essential cmake pkg-config libpulse-dev python3-gi python3-pyatspi
  gir1.2-atspi-2.0 libx11-dev libxext-dev libxrandr-dev libxcursor-dev
  libxfixes-dev libxi-dev libxss-dev
)

package_plan_contains_only_requested() {
  python3 - "$@" <<'PY'
import re, sys
from pathlib import Path

try:
    plan_path, native_arch, *requested_names = sys.argv[1:]
    lines = Path(plan_path).read_text(encoding="utf-8", errors="strict").splitlines()
except (OSError, UnicodeError):
    raise SystemExit(1)

def normalize(name):
    name = name.strip("<>")
    for suffix in (":" + native_arch, ":native", ":any"):
        if name.endswith(suffix):
            return name[:-len(suffix)]
    return name

# The user-approved package names are the complete guest mutation allowlist.
# A required dependency outside this set makes the preflight fail closed.
requested = {normalize(name) for name in requested_names}
if not requested:
    raise SystemExit(1)
installed_names = set()
configured_names = set()
installed_count = 0
planned_new_count = None

summaries = 0
for line in lines:
    if re.match(r"^(Remv|Purg)\s", line):
        raise SystemExit(1)
    if re.match(r"^The following packages will be (upgraded|downgraded|removed)", line, re.I):
        raise SystemExit(1)
    summary = re.match(r"^(\d+) upgraded, \d+ newly installed, (\d+) to remove\b", line)
    if summary:
        summaries += 1
        planned_new_count = int(re.search(r"^\d+ upgraded, (\d+) newly installed,", line).group(1))
        if int(summary.group(1)) or int(summary.group(2)):
            raise SystemExit(1)
    if line.startswith("Inst "):
        fields = line.split()
        if len(fields) < 2 or not re.fullmatch(r"[A-Za-z0-9.+:~_-]{1,128}", fields[1]):
            raise SystemExit(1)
        before_candidate = line.split("(", 1)[0]
        if re.search(r"\[[^\]]+\]", before_candidate):
            raise SystemExit(1)
        installed_names.add(normalize(fields[1]))
        installed_count += 1
    if line.startswith("Conf "):
        fields = line.split()
        if len(fields) < 2 or not re.fullmatch(r"[A-Za-z0-9.+:~_-]{1,128}", fields[1]):
            raise SystemExit(1)
        configured_names.add(normalize(fields[1]))
if summaries != 1:
    raise SystemExit(1)
if planned_new_count != installed_count or not configured_names.issubset(installed_names):
    raise SystemExit(1)
if not requested.issubset(installed_names):
    raise SystemExit(1)
if not installed_names.issubset(requested):
    raise SystemExit(1)
PY
}

package_plan_matches_preflight() {
  [[ "$#" -eq 2 ]] && cmp -s -- "$1" "$2"
}

compute_package_install_timeout() {
  local elapsed="$1" remaining
  [[ "$elapsed" =~ ^[0-9]+$ ]] || return 1
  remaining=$((HARD_LIMIT - elapsed - 760))
  ((remaining > PACKAGE_INSTALL_LIMIT)) && remaining=$PACKAGE_INSTALL_LIMIT
  ((remaining > PACKAGE_KILL_GRACE)) || return 1
  printf '%s\n' "$((remaining - PACKAGE_KILL_GRACE))"
}

run_bounded() {
  local duration="$1" status=0 fallback_hold=0
  shift
  if [[ -n "${apt_lock_child_pid_file:-}" ]]; then
    [[ "$duration" =~ ^[0-9]+$ ]] || return 1
    fallback_hold=$((duration + PACKAGE_KILL_GRACE))
    ((fallback_hold > PACKAGE_INSTALL_LIMIT)) && fallback_hold=$PACKAGE_INSTALL_LIMIT
    printf '%s\n' "$fallback_hold" >"$apt_lock_wait_seconds_file" || return 1
    : >"$apt_lock_launch_marker" || return 1
  fi
  timeout --signal=TERM --kill-after="$PACKAGE_KILL_GRACE" "$duration" "$@" &
  package_process_pid=$!
  if [[ -n "${apt_lock_child_pid_file:-}" ]]; then
    if ! printf '%s\n' "$package_process_pid" >"$apt_lock_child_pid_file"; then
      kill -TERM "$package_process_pid" 2>/dev/null || true
      wait "$package_process_pid" 2>/dev/null || true
      package_process_pid=
      : >"$apt_lock_child_pid_file"
      rm -f -- "$apt_lock_launch_marker"
      return 1
    fi
  fi
  wait "$package_process_pid" || status=$?
  package_process_pid=
  if [[ -n "${apt_lock_child_pid_file:-}" ]]; then
    : >"$apt_lock_child_pid_file"
    rm -f -- "$apt_lock_launch_marker"
  fi
  return "$status"
}

acquire_apt_frontend_lock() {
  local lock_path owner mode owner_uid owner_pid
  local -a lock_paths=()
  if (($# > 0)); then
    lock_paths=("$@")
  else
    lock_paths=(/var/lib/dpkg/lock-frontend /var/lib/apt/lists/lock /var/cache/apt/archives/lock)
  fi
  owner_uid=$(id -u) || return 1
  apt_lock_child_pid_file="$root_temp/apt-install-child.pid"
  : >"$apt_lock_child_pid_file" || return 1
  apt_lock_launch_marker="$root_temp/apt-install-launching"
  apt_lock_wait_seconds_file="$root_temp/apt-install-wait-seconds"
  apt_lock_cleanup_pending_marker="$root_temp/apt-policy-cleanup-pending"
  : >"$apt_lock_wait_seconds_file" || return 1
  apt_lock_ready_file="$root_temp/apt-frontend-lock.ready"
  : >"$apt_lock_ready_file" || return 1
  for lock_path in "${lock_paths[@]}"; do
    [[ -f "$lock_path" && ! -L "$lock_path" ]] || return 1
    owner=$(stat -c %u "$lock_path" 2>/dev/null || true)
    mode=$(stat -c %a "$lock_path" 2>/dev/null || true)
    [[ "$owner" == "$owner_uid" && "$mode" =~ ^[0-7]{3,4}$ ]] || return 1
  done
  owner_pid="$BASHPID"
  python3 - "$apt_lock_launch_marker" "$apt_lock_wait_seconds_file" "$apt_lock_cleanup_pending_marker" "$owner_pid" "$owner_uid" "${lock_paths[@]}" <<'PY' >"$apt_lock_ready_file" 2>&1 &
import fcntl, os, select, stat, sys, time
launch_marker, wait_seconds_file, cleanup_pending_marker, parent_pid_text, owner_text, *paths = sys.argv[1:]
parent_pid = int(parent_pid_text)
owner = int(owner_text)
fds = []
try:
    for path in paths:
        fd = os.open(path, os.O_RDWR | getattr(os, "O_NOFOLLOW", 0))
        info = os.fstat(fd)
        if not stat.S_ISREG(info.st_mode) or info.st_uid != owner or stat.S_IMODE(info.st_mode) & 0o022:
            raise ValueError("unsafe package-manager lock")
        fcntl.lockf(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
        fds.append(fd)
except (OSError, ValueError):
    for fd in reversed(fds):
        os.close(fd)
    raise SystemExit(1)
print("acquired", flush=True)
parent_pidfd = None
parent_pidfd_dead = False
try:
    parent_pidfd = os.pidfd_open(parent_pid, 0)
except AttributeError:
    pass
except ProcessLookupError:
    parent_pidfd_dead = True
except OSError:
    pass
parent_poller = select.poll() if parent_pidfd is not None else None
if parent_poller is not None:
    parent_poller.register(parent_pidfd, select.POLLIN | select.POLLHUP | select.POLLERR)
owner_deadline = None
while True:
    time.sleep(0.1)
    if parent_pidfd is not None:
        parent_alive = not bool(parent_poller.poll(0))
    elif parent_pidfd_dead:
        parent_alive = False
    else:
        try:
            os.kill(parent_pid, 0)
            parent_alive = True
        except ProcessLookupError:
            parent_alive = False
        except PermissionError:
            parent_alive = True
    if parent_alive:
        continue
    if os.path.exists(launch_marker) or os.path.exists(cleanup_pending_marker):
        if owner_deadline is None:
            try:
                wait_seconds = int(open(wait_seconds_file, encoding="ascii").read().strip())
            except (OSError, ValueError):
                wait_seconds = 120
            wait_seconds = min(max(wait_seconds, 1), 120)
            owner_deadline = time.monotonic() + wait_seconds
        if time.monotonic() < owner_deadline:
            continue
    break
if parent_pidfd is not None:
    os.close(parent_pidfd)
for fd in reversed(fds):
    os.close(fd)
PY
  apt_frontend_lock_pid=$!
  local attempt
  for ((attempt=0; attempt<50; attempt++)); do
    if grep -qx 'acquired' "$apt_lock_ready_file"; then return 0; fi
    if ! kill -0 "$apt_frontend_lock_pid" 2>/dev/null; then
      wait "$apt_frontend_lock_pid" 2>/dev/null || true
      apt_frontend_lock_pid=
      return 1
    fi
    sleep 0.1
  done
  release_apt_frontend_lock
  return 1
}

release_apt_frontend_lock() {
  if [[ -n "${apt_frontend_lock_pid:-}" ]] && kill -0 "$apt_frontend_lock_pid" 2>/dev/null; then
    kill -TERM "$apt_frontend_lock_pid" 2>/dev/null || true
    wait "$apt_frontend_lock_pid" 2>/dev/null || true
  fi
  apt_frontend_lock_pid=
  apt_lock_child_pid_file=
  apt_lock_launch_marker=
  apt_lock_wait_seconds_file=
  apt_lock_cleanup_pending_marker=
}

service_policy_wrapper_content() {
  python3 - "$@" <<'PY'
import json, sys
if len(sys.argv) != 8:
    raise SystemExit(1)
token, marker_path, lock_directory, lock_path, policy_path, anchor_path, owner_uid = sys.argv[1:]
if len(token) != 32 or any(char not in "0123456789abcdef" for char in token):
    raise SystemExit(1)
values = {
    "TOKEN": token,
    "MARKER_PATH": marker_path,
    "LOCK_DIRECTORY": lock_directory,
    "LOCK_PATH": lock_path,
    "POLICY_PATH": policy_path,
    "ANCHOR_PATH": anchor_path,
    "OWNER_UID": int(owner_uid),
}
script = '''#!/usr/bin/python3
import errno, fcntl, hashlib, json, os, stat, sys

TOKEN = __TOKEN__
MARKER_PATH = __MARKER_PATH__
LOCK_DIRECTORY = __LOCK_DIRECTORY__
LOCK_PATH = __LOCK_PATH__
POLICY_PATH = __POLICY_PATH__
ANCHOR_PATH = __ANCHOR_PATH__
OWNER_UID = __OWNER_UID__
SCHEMA = "libfuturo.phase8.service-policy-owner.v1"
DENY = 101

def checked(path, mode):
    info = os.lstat(path)
    if not stat.S_ISREG(info.st_mode) or info.st_uid != OWNER_UID or stat.S_IMODE(info.st_mode) != mode:
        raise ValueError("unsafe owned file")
    with open(path, "rb") as stream:
        payload = stream.read(16385)
    if len(payload) > 16384:
        raise ValueError("oversized owned file")
    return info, payload

def sync_directory(path):
    fd = os.open(path, os.O_RDONLY | getattr(os, "O_DIRECTORY", 0))
    try:
        os.fsync(fd)
    finally:
        os.close(fd)

def remove_owned_wrapper():
    policy_info, payload = checked(POLICY_PATH, 0o755)
    anchor_info, anchor_payload = checked(ANCHOR_PATH, 0o755)
    if ((policy_info.st_dev, policy_info.st_ino) != (anchor_info.st_dev, anchor_info.st_ino)
            or payload != anchor_payload or ("TOKEN = " + json.dumps(TOKEN)).encode("ascii") not in payload
            or ("ANCHOR_PATH = " + json.dumps(ANCHOR_PATH)).encode("ascii") not in payload):
        raise ValueError("policy is not this owned wrapper")
    marker_identity = None
    try:
        marker_info, marker_payload = checked(MARKER_PATH, 0o600)
        document = json.loads(marker_payload.decode("ascii"))
        if (not isinstance(document, dict)
                or set(document) != {"schema", "token", "content_sha256", "device", "inode"}
                or document.get("schema") != SCHEMA or document.get("token") != TOKEN
                or document.get("content_sha256") != hashlib.sha256(payload).hexdigest()
                or document.get("device") != policy_info.st_dev
                or document.get("inode") != policy_info.st_ino):
            raise ValueError("marker does not identify this wrapper")
        marker_identity = (marker_info.st_dev, marker_info.st_ino)
    except FileNotFoundError:
        # /run is cleared on reboot. The durable hardlink anchor still proves
        # the policy path is the inode installed by this runner.
        pass

    for path in (POLICY_PATH, ANCHOR_PATH):
        current, current_payload = checked(path, 0o755)
        if ((current.st_dev, current.st_ino) != (policy_info.st_dev, policy_info.st_ino)
                or current_payload != payload):
            raise ValueError("owned path changed during cleanup")
        os.unlink(path)
        sync_directory(os.path.dirname(path))
    if marker_identity is not None:
        current, current_payload = checked(MARKER_PATH, 0o600)
        if ((current.st_dev, current.st_ino) != marker_identity
                or current_payload != marker_payload):
            raise ValueError("marker changed during cleanup")
        os.unlink(MARKER_PATH)
        sync_directory(os.path.dirname(MARKER_PATH))

def main():
    lock_fd = None
    try:
        policy_info, payload = checked(POLICY_PATH, 0o755)
        anchor_info, anchor_payload = checked(ANCHOR_PATH, 0o755)
        if ((policy_info.st_dev, policy_info.st_ino) != (anchor_info.st_dev, anchor_info.st_ino)
                or payload != anchor_payload or ("TOKEN = " + json.dumps(TOKEN)).encode("ascii") not in payload
                or ("ANCHOR_PATH = " + json.dumps(ANCHOR_PATH)).encode("ascii") not in payload):
            return DENY
        try:
            run_info = os.lstat(LOCK_DIRECTORY)
        except FileNotFoundError:
            remove_owned_wrapper()
            return 0
        if (not stat.S_ISDIR(run_info.st_mode) or run_info.st_uid != OWNER_UID
                or stat.S_IMODE(run_info.st_mode) != 0o700):
            return DENY
        try:
            lock_info = os.lstat(LOCK_PATH)
        except FileNotFoundError:
            remove_owned_wrapper()
            return 0
        if not stat.S_ISREG(lock_info.st_mode) or lock_info.st_uid != OWNER_UID or stat.S_IMODE(lock_info.st_mode) != 0o600:
            return DENY
        lock_fd = os.open(LOCK_PATH, os.O_RDWR | getattr(os, "O_NOFOLLOW", 0))
        opened = os.fstat(lock_fd)
        if ((opened.st_dev, opened.st_ino) != (lock_info.st_dev, lock_info.st_ino)
                or not stat.S_ISREG(opened.st_mode) or opened.st_uid != OWNER_UID):
            return DENY
        try:
            fcntl.flock(lock_fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            return DENY
        remove_owned_wrapper()
        return 0
    except (OSError, ValueError, UnicodeError, TypeError, json.JSONDecodeError):
        return DENY
    finally:
        if lock_fd is not None:
            os.close(lock_fd)

raise SystemExit(main())
'''
for key, value in values.items():
    placeholder = "__" + key + "__"
    replacement = json.dumps(value, separators=(",", ":"))
    if script.count(placeholder) != 1:
        raise SystemExit(1)
    script = script.replace(placeholder, replacement)
sys.stdout.write(script)
PY
}

stop_package_process() {
  if [[ -n "${package_process_pid:-}" ]] && kill -0 "$package_process_pid" 2>/dev/null; then
    kill -TERM "$package_process_pid" 2>/dev/null || true
    wait "$package_process_pid" 2>/dev/null || true
  fi
  package_process_pid=
}

recover_service_policy() {
  local policy_path="${1:-$SERVICE_POLICY_PATH}"
  local marker_path="${2:-$SERVICE_POLICY_MARKER}"
  local stage_prefix="${3:-$SERVICE_POLICY_STAGE_PREFIX}"
  local anchor_prefix="${4:-$SERVICE_POLICY_ANCHOR_PREFIX}"
  local lock_directory="${5:-$GUEST_LOCK_DIRECTORY}"
  local lock_path="${6:-$GUEST_LOCK_PATH}"
  local owner_uid marker_token token anchor expected
  local -a tokens=()
  owner_uid=$(id -u) || return 1
  [[ -d "$(dirname "$policy_path")" && ! -L "$(dirname "$policy_path")" ]] || return 1
  marker_token=
  if [[ -e "$marker_path" || -L "$marker_path" ]]; then
    marker_token=$(python3 - "$marker_path" "$owner_uid" <<'PY'
import json, os, re, stat, sys
path, owner = sys.argv[1], int(sys.argv[2])
try:
    info = os.lstat(path)
    if not stat.S_ISREG(info.st_mode) or info.st_uid != owner or stat.S_IMODE(info.st_mode) != 0o600 or info.st_size > 1024:
        raise ValueError()
    value = json.loads(open(path, encoding="ascii").read())
    token = value.get("token") if isinstance(value, dict) else None
    if (value.get("schema") != "libfuturo.phase8.service-policy-owner.v1"
            or not isinstance(token, str) or re.fullmatch(r"[0-9a-f]{32}", token) is None):
        raise ValueError()
    print(token)
except (OSError, ValueError, TypeError, json.JSONDecodeError):
    raise SystemExit(1)
PY
) || return 1
    [[ "$marker_token" =~ ^[0-9a-f]{32}$ ]] || return 1
    tokens+=("$marker_token")
  fi
  shopt -s nullglob
  for anchor in "${anchor_prefix}"* "${stage_prefix}"*; do
    if [[ "$anchor" == "$anchor_prefix"* ]]; then
      token=${anchor#"$anchor_prefix"}
    else
      token=${anchor#"$stage_prefix"}
    fi
    [[ "$token" =~ ^[0-9a-f]{32}$ ]] || continue
    if [[ " ${tokens[*]:-} " != *" $token "* ]]; then tokens+=("$token"); fi
  done
  shopt -u nullglob
  for token in "${tokens[@]:-}"; do
    anchor="${anchor_prefix}${token}"
    anchor="${anchor_prefix}${token}"
    expected=$(service_policy_wrapper_content "$token" "$marker_path" "$lock_directory" "$lock_path" "$policy_path" "$anchor" "$owner_uid"; printf '.') || return 1
    expected=${expected%.}
    python3 - "$policy_path" "$marker_path" "${stage_prefix}${token}" "$anchor" "$owner_uid" "$token" "$expected" <<'PY' || return 1
import hashlib, json, os, stat, sys
policy, marker, stage, anchor, owner_text, token, expected_text = sys.argv[1:]
owner = int(owner_text)
expected = expected_text.encode("utf-8")
schema = "libfuturo.phase8.service-policy-owner.v1"

def checked(path, mode):
    info = os.lstat(path)
    if not stat.S_ISREG(info.st_mode) or info.st_uid != owner or stat.S_IMODE(info.st_mode) != mode:
        raise ValueError("unsafe owned file")
    with open(path, "rb") as stream:
        payload = stream.read(len(expected) + 1)
    if payload != expected:
        raise ValueError("owned file content mismatch")
    return info

def sync(path):
    fd = os.open(os.path.dirname(path), os.O_RDONLY | getattr(os, "O_DIRECTORY", 0))
    try:
        os.fsync(fd)
    finally:
        os.close(fd)

try:
    marker_identity = None
    marker_document = None
    if os.path.lexists(marker):
        marker_info = os.lstat(marker)
        if not stat.S_ISREG(marker_info.st_mode) or marker_info.st_uid != owner or stat.S_IMODE(marker_info.st_mode) != 0o600 or marker_info.st_size > 1024:
            raise ValueError("unsafe marker")
        marker_document = json.loads(open(marker, "rb").read().decode("ascii"))
        if (not isinstance(marker_document, dict)
                or set(marker_document) != {"schema", "token", "content_sha256", "device", "inode"}
                or marker_document.get("schema") != schema or marker_document.get("token") != token
                or marker_document.get("content_sha256") != hashlib.sha256(expected).hexdigest()
                or type(marker_document.get("device")) is not int or type(marker_document.get("inode")) is not int):
            # Another owner's marker is not ours; leave every file untouched.
            raise ValueError("marker identity mismatch")
        marker_identity = (marker_info.st_dev, marker_info.st_ino)

    anchor_info = None
    try:
        anchor_info = checked(anchor, 0o755)
    except FileNotFoundError:
        pass

    policy_info = None
    try:
        candidate = os.lstat(policy)
        if stat.S_ISREG(candidate.st_mode) and candidate.st_uid == owner and stat.S_IMODE(candidate.st_mode) == 0o755:
            with open(policy, "rb") as stream:
                candidate_payload = stream.read(len(expected) + 1)
            if candidate_payload == expected:
                policy_info = candidate
    except FileNotFoundError:
        pass

    recorded_identity = None
    if marker_document is not None:
        recorded_identity = (marker_document["device"], marker_document["inode"])
    if anchor_info is not None and policy_info is not None:
        same_inode = (anchor_info.st_dev, anchor_info.st_ino) == (policy_info.st_dev, policy_info.st_ino)
        recorded_matches = recorded_identity is None or recorded_identity == (policy_info.st_dev, policy_info.st_ino)
        if same_inode and recorded_matches:
            current = os.lstat(policy)
            if (current.st_dev, current.st_ino) != (policy_info.st_dev, policy_info.st_ino):
                raise ValueError("policy changed during cleanup")
            os.unlink(policy)
            sync(policy)

    for path in (anchor, stage):
        try:
            info = checked(path, 0o755)
        except FileNotFoundError:
            continue
        if recorded_identity is not None and (info.st_dev, info.st_ino) != recorded_identity:
            raise ValueError("staged inode mismatch")
        current = os.lstat(path)
        if (current.st_dev, current.st_ino) != (info.st_dev, info.st_ino):
            raise ValueError("owned path changed during cleanup")
        os.unlink(path)
        sync(path)

    if marker_identity is not None:
        current_info = os.lstat(marker)
        current_payload = open(marker, "rb").read()
        if ((current_info.st_dev, current_info.st_ino) != marker_identity
                or current_payload != json.dumps(marker_document, sort_keys=True, separators=(",", ":")).encode("ascii")):
            raise ValueError("marker changed during cleanup")
        os.unlink(marker)
        sync(marker)
except (OSError, UnicodeError, ValueError, TypeError, json.JSONDecodeError):
    raise SystemExit(1)
PY
  done
}

install_service_policy() {
  local policy_path="${1:-$SERVICE_POLICY_PATH}"
  local marker_path="${2:-$SERVICE_POLICY_MARKER}"
  local stage_prefix="${3:-$SERVICE_POLICY_STAGE_PREFIX}"
  local anchor_prefix="${4:-$SERVICE_POLICY_ANCHOR_PREFIX}"
  local lock_directory="${5:-$GUEST_LOCK_DIRECTORY}"
  local lock_path="${6:-$GUEST_LOCK_PATH}"
  local owner_uid token stage anchor wrapper directory_owner directory_mode marker_owner marker_mode
  owner_uid=$(id -u) || return 1
  directory_owner=$(stat -c %u "$(dirname "$policy_path")" 2>/dev/null || true)
  directory_mode=$(stat -c %a "$(dirname "$policy_path")" 2>/dev/null || true)
  [[ -d "$(dirname "$policy_path")" && ! -L "$(dirname "$policy_path")" ]] || return 1
  [[ "$directory_owner" == "$owner_uid" && "$directory_mode" =~ ^[0-7]{3,4}$ ]] || return 1
  (( (8#$directory_mode & 0022) == 0 )) || return 1
  [[ "$(dirname "$marker_path")" == "$lock_directory" ]] || return 1
  [[ -d "$lock_directory" && ! -L "$lock_directory" ]] || return 1
  marker_owner=$(stat -c %u "$lock_directory" 2>/dev/null || true)
  marker_mode=$(stat -c %a "$lock_directory" 2>/dev/null || true)
  [[ "$marker_owner" == "$owner_uid" && "$marker_mode" == "700" ]] || return 1
  [[ ! -e "$policy_path" && ! -L "$policy_path" ]] || return 1
  [[ ! -e "$marker_path" && ! -L "$marker_path" ]] || return 1
  if ! token=$(python3 -c 'import secrets; print(secrets.token_hex(16))'); then return 1; fi
  [[ "$token" =~ ^[0-9a-f]{32}$ ]] || return 1
  stage="${stage_prefix}${token}"
  anchor="${anchor_prefix}${token}"
  wrapper=$(service_policy_wrapper_content "$token" "$marker_path" "$lock_directory" "$lock_path" "$policy_path" "$anchor" "$owner_uid"; printf '.') || return 1
  wrapper=${wrapper%.}
  if ! python3 - "$stage" "$wrapper" "$owner_uid" <<'PY'
import os, stat, sys
path, content, owner = sys.argv[1], sys.argv[2].encode("utf-8"), int(sys.argv[3])
fd = -1
try:
    fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL | getattr(os, "O_NOFOLLOW", 0), 0o755)
    os.fchmod(fd, 0o755)
    info = os.fstat(fd)
    if not stat.S_ISREG(info.st_mode) or info.st_uid != owner:
        raise ValueError()
    with os.fdopen(fd, "wb") as stream:
        fd = -1
        stream.write(content)
        stream.flush()
        os.fsync(stream.fileno())
    directory_fd = os.open(os.path.dirname(path), os.O_RDONLY | getattr(os, "O_DIRECTORY", 0))
    try:
        os.fsync(directory_fd)
    finally:
        os.close(directory_fd)
except (OSError, ValueError):
    if fd >= 0:
        os.close(fd)
    raise SystemExit(1)
PY
  then
    return 1
  fi
  if ! python3 - "$stage" "$marker_path" "$token" "$owner_uid" <<'PY'
import hashlib, json, os, stat, sys
stage, marker, token, owner_text = sys.argv[1:]
owner = int(owner_text)
try:
    stage_info = os.lstat(stage)
    if not stat.S_ISREG(stage_info.st_mode) or stage_info.st_uid != owner or stat.S_IMODE(stage_info.st_mode) != 0o755:
        raise ValueError()
    payload = json.dumps({
        "schema": "libfuturo.phase8.service-policy-owner.v1",
        "token": token,
        "content_sha256": hashlib.sha256(open(stage, "rb").read()).hexdigest(),
        "device": stage_info.st_dev,
        "inode": stage_info.st_ino,
    }, sort_keys=True, separators=(",", ":")).encode("ascii")
    fd = os.open(marker, os.O_WRONLY | os.O_CREAT | os.O_EXCL | getattr(os, "O_NOFOLLOW", 0), 0o600)
    try:
        os.fchmod(fd, 0o600)
        if os.fstat(fd).st_uid != owner:
            raise ValueError()
        with os.fdopen(fd, "wb") as stream:
            fd = -1
            stream.write(payload)
            stream.flush()
            os.fsync(stream.fileno())
    finally:
        if fd >= 0:
            os.close(fd)
    directory_fd = os.open(os.path.dirname(marker), os.O_RDONLY | getattr(os, "O_DIRECTORY", 0))
    try:
        os.fsync(directory_fd)
    finally:
        os.close(directory_fd)
except (OSError, ValueError):
    raise SystemExit(1)
PY
  then
    return 1
  fi
  python3 - "$stage" "$anchor" "$policy_path" "$owner_uid" <<'PY'
import os, stat, sys
stage, anchor, policy, owner_text = sys.argv[1:]
owner = int(owner_text)
try:
    original = os.lstat(stage)
    if not stat.S_ISREG(original.st_mode) or original.st_uid != owner or stat.S_IMODE(original.st_mode) != 0o755:
        raise ValueError()
    for target in (anchor, policy):
        os.link(stage, target, follow_symlinks=False)
        linked = os.lstat(target)
        if (linked.st_dev, linked.st_ino) != (original.st_dev, original.st_ino):
            raise ValueError()
        directory_fd = os.open(os.path.dirname(target), os.O_RDONLY | getattr(os, "O_DIRECTORY", 0))
        try:
            os.fsync(directory_fd)
        finally:
            os.close(directory_fd)
    os.unlink(stage)
    directory_fd = os.open(os.path.dirname(stage), os.O_RDONLY | getattr(os, "O_DIRECTORY", 0))
    try:
        os.fsync(directory_fd)
    finally:
        os.close(directory_fd)
except (OSError, ValueError):
    raise SystemExit(1)
PY
}

restore_service_policy_before_apt_unlock() {
  local pending_marker="${1:-${apt_lock_cleanup_pending_marker:-}}"
  if ! recover_service_policy; then
    if [[ -n "$pending_marker" && ! -e "$pending_marker" && ! -L "$pending_marker" ]]; then
      : >"$pending_marker" 2>/dev/null || true
    fi
    return 1
  fi
  if [[ -n "$pending_marker" && ( -e "$pending_marker" || -L "$pending_marker" ) ]]; then
    rm -f -- "$pending_marker" || return 1
  fi
  release_apt_frontend_lock
}

emit_blocked() {
  local reason="$1" os="$2" session="$3" cleanup="$4"
  if [[ "${LF_PHASE8_INNER:-0}" == "1" && "${cleanup_active:-0}" == "1" ]]; then
    trap - EXIT HUP INT TERM
    cleanup
    cleanup_active=0
    [[ "$cleanup_status" == "pass" ]] || cleanup=blocked
  fi
  if [[ "${root_cleanup_active:-0}" == "1" ]]; then
    trap - EXIT HUP INT TERM
    root_cleanup
    root_cleanup_active=0
    [[ "$root_cleanup_status" == "pass" ]] || cleanup=blocked
  fi
  python3 - "$reason" "$os" "$session" "$cleanup" <<'PY'
import json, sys
reason, os_name, session_type, cleanup = sys.argv[1:]
package_state = __import__("os").environ.get("LF_PHASE8_PACKAGE_STATE", "not_run")
try:
    installed_count = int(__import__("os").environ.get("LF_PHASE8_PACKAGE_INSTALLED_COUNT", "0"))
except ValueError:
    installed_count = 0
version_digest = __import__("os").environ.get("LF_PHASE8_PACKAGE_VERSIONS_SHA256", "not_observed")
try:
    package_versions = json.loads(__import__("os").environ.get("LF_PHASE8_PACKAGE_VERSIONS_JSON", "[]"))
    if not isinstance(package_versions, list):
        package_versions = []
except (ValueError, TypeError):
    package_versions = []
record = {
    "schema": "libfuturo.phase8.guest-result.v2",
    "stage": "preflight",
    "process_exit": 22,
    "target": {"os": os_name, "architecture": "x86_64", "session_type": session_type, "portal": "not_observed", "video_driver": "unknown", "audio_driver": "unknown"},
    "sdl": {"version": "not_built", "archive_sha256": "not_built", "binary_sha256": "not_built"},
    "probe": None,
    "package_setup": {"state": package_state, "installed_count": installed_count, "versions_sha256": version_digest},
    "toolchain": {"packages": package_versions},
    "session_recovery": {
        "action": __import__("os").environ.get("LF_PHASE8_SESSION_ACTION", "blocked"),
        "type": __import__("os").environ.get("LF_PHASE8_DCV_TYPE", "unknown"),
        "xdcv": __import__("os").environ.get("LF_PHASE8_XDCV", "unknown"),
    },
    "cleanup": cleanup,
    "blocker": reason,
}
print(json.dumps(record, sort_keys=True, separators=(",", ":")))
PY
}

emit_inconclusive() {
  local os="$1" session="$2"
  python3 - "$os" "$session" <<'PY'
import json, os, sys
os_name, session_type = sys.argv[1:]
print(json.dumps({
    "schema": "libfuturo.phase8.guest-result.v2",
    "stage": "attempt_inconclusive",
    "process_exit": 22,
    "target": {"os": os_name, "architecture": "x86_64", "session_type": session_type, "portal": "not_observed", "video_driver": "unknown", "audio_driver": "unknown"},
    "sdl": {"version": "not_observed", "archive_sha256": "not_observed", "binary_sha256": "not_observed"},
    "probe": None,
    "package_setup": {"state": os.environ.get("LF_PHASE8_PACKAGE_STATE", "not_run"), "installed_count": int(os.environ.get("LF_PHASE8_PACKAGE_INSTALLED_COUNT", "0")), "versions_sha256": os.environ.get("LF_PHASE8_PACKAGE_VERSIONS_SHA256", "not_observed")},
    "toolchain": {"packages": json.loads(os.environ.get("LF_PHASE8_PACKAGE_VERSIONS_JSON", "[]"))},
    "session_recovery": {
        "action": os.environ.get("LF_PHASE8_SESSION_ACTION", "blocked"),
        "type": os.environ.get("LF_PHASE8_DCV_TYPE", "unknown"),
        "xdcv": os.environ.get("LF_PHASE8_XDCV", "unknown"),
    },
    "cleanup": "blocked",
    "blocker": "guest_outer_timeout",
}, sort_keys=True, separators=(",", ":")))
PY
}

if [[ "$#" -ne 0 ]]; then
  exit 64
fi
whole_started=$SECONDS

# The SSM document runs as root so it can inspect logind. SDL and the portal
# controller must run inside the single already-unlocked graphical user session.
if [[ "${LF_PHASE8_INNER:-0}" != "1" ]]; then
  if [[ "$(id -u)" -ne 0 ]]; then
    emit_blocked "runner_requires_ssm_root" "unknown" "unknown" "pass"
    exit 22
  fi
  if [[ ! -r /etc/os-release ]]; then
    emit_blocked "target_os_unavailable" "unknown" "unknown" "pass"
    exit 22
  fi
  # shellcheck disable=SC1091
  . /etc/os-release
  target_os="Ubuntu ${VERSION_ID:-unknown}"
  if [[ "${ID:-}" != "ubuntu" || "${VERSION_ID:-}" != "24.04" || "$(uname -m)" != "x86_64" ]]; then
    emit_blocked "wrong_ubuntu_target" "$target_os" "unknown" "pass"
    exit 22
  fi
  command -v loginctl >/dev/null 2>&1 || { emit_blocked "loginctl_missing" "$target_os" "unknown" "pass"; exit 22; }

  # A dedicated private runtime directory avoids sharing lock state with
  # unrelated desktop processes and makes the lock parent unmodifiable by the
  # desktop account. Never repair or chmod a pre-existing unsafe directory.
  if ! command -v flock >/dev/null 2>&1 || [[ ! -d /run || -L /run ]]; then
    emit_blocked "guest_lock_unavailable" "$target_os" "unknown" "pass"
    exit 22
  fi
  run_owner=$(stat -c %u /run 2>/dev/null || true)
  run_mode=$(stat -c %a /run 2>/dev/null || true)
  if [[ "$run_owner" != "0" || ! "$run_mode" =~ ^[0-7]{3,4}$ ]] || (( (8#$run_mode & 0022) != 0 )); then
    emit_blocked "guest_lock_unavailable" "$target_os" "unknown" "pass"
    exit 22
  fi
  if [[ ! -e "$GUEST_LOCK_DIRECTORY" && ! -L "$GUEST_LOCK_DIRECTORY" ]]; then
    mkdir -m 700 -- "$GUEST_LOCK_DIRECTORY" 2>/dev/null || { emit_blocked "guest_lock_unavailable" "$target_os" "unknown" "pass"; exit 22; }
  fi
  if [[ ! -d "$GUEST_LOCK_DIRECTORY" || -L "$GUEST_LOCK_DIRECTORY" ]]; then
    emit_blocked "guest_lock_invalid" "$target_os" "unknown" "pass"
    exit 22
  fi
  lock_dir_owner=$(stat -c %u "$GUEST_LOCK_DIRECTORY" 2>/dev/null || true)
  lock_dir_mode=$(stat -c %a "$GUEST_LOCK_DIRECTORY" 2>/dev/null || true)
  if [[ "$lock_dir_owner" != "0" || "$lock_dir_mode" != "700" ]]; then
    emit_blocked "guest_lock_invalid" "$target_os" "unknown" "pass"
    exit 22
  fi
  if [[ -L "$GUEST_LOCK_PATH" || ( -e "$GUEST_LOCK_PATH" && ! -f "$GUEST_LOCK_PATH" ) ]]; then
    emit_blocked "guest_lock_invalid" "$target_os" "unknown" "pass"
    exit 22
  fi
  umask 077
  exec 9>>"$GUEST_LOCK_PATH" || { emit_blocked "guest_lock_unavailable" "$target_os" "unknown" "pass"; exit 22; }
  chmod 600 "$GUEST_LOCK_PATH" 2>/dev/null || { emit_blocked "guest_lock_unavailable" "$target_os" "unknown" "pass"; exit 22; }
  lock_owner=$(stat -c %u "$GUEST_LOCK_PATH" 2>/dev/null || true)
  [[ "$lock_owner" == "0" ]] || { emit_blocked "guest_lock_invalid" "$target_os" "unknown" "pass"; exit 22; }
  if ! flock -n 9; then
    emit_blocked "guest_run_already_active" "$target_os" "unknown" "pass"
    exit 22
  fi
  if ! recover_service_policy; then
    emit_blocked "service_policy_recovery_failed" "$target_os" "unknown" "blocked"
    exit 22
  fi
  command -v python3 >/dev/null 2>&1 || { emit_blocked "python3_missing" "$target_os" "unknown" "pass"; exit 22; }
  if ! command -v runuser >/dev/null 2>&1; then
    emit_blocked "runuser_missing" "$target_os" "unknown" "pass"
    exit 22
  fi
  command -v timeout >/dev/null 2>&1 || { emit_blocked "timeout_missing" "$target_os" "unknown" "pass"; exit 22; }
  root_temp=$(mktemp -d /run/libfuturo-phase8-root.XXXXXX) || { emit_blocked "private_scratch_unavailable" "$target_os" "unknown" "blocked"; exit 22; }
  chmod 700 "$root_temp" || { rm -rf -- "$root_temp"; root_temp=; emit_blocked "private_scratch_unavailable" "$target_os" "unknown" "blocked"; exit 22; }
  temp=$(mktemp -d /tmp/libfuturo-phase8-runner.XXXXXX) || { rm -rf -- "$root_temp"; root_temp=; emit_blocked "private_scratch_unavailable" "$target_os" "unknown" "blocked"; exit 22; }
  chmod 700 "$temp" || { rm -rf -- "$temp" "$root_temp"; temp=; root_temp=; emit_blocked "private_scratch_unavailable" "$target_os" "unknown" "blocked"; exit 22; }
  session_source="$(dirname -- "$0")/session-unlock.py"
  if [[ ! -f "$session_source" || -L "$session_source" ]] || ! cp -- "$session_source" "$root_temp/session-unlock.py" || ! chmod 500 "$root_temp/session-unlock.py"; then
    rm -rf -- "$temp" "$root_temp"
    temp=; root_temp=
    emit_blocked "session_gate_unavailable" "$target_os" "unknown" "pass"
    exit 22
  fi
  recovery_source="$(dirname -- "$0")/session-recovery.py"
  if [[ ! -f "$recovery_source" || -L "$recovery_source" ]] || ! cp -- "$recovery_source" "$root_temp/session-recovery.py" || ! chmod 500 "$root_temp/session-recovery.py"; then
    rm -rf -- "$temp" "$root_temp"
    temp=; root_temp=
    emit_blocked "session_recovery_unavailable" "$target_os" "unknown" "pass"
    exit 22
  fi
  session_gate="$root_temp/session-recovery.py"
  session_state_file="$root_temp/session-state.json"
  candidate_user= candidate_uid= candidate_display= candidate_type= candidate_remote=
  session_action=blocked session_dcv_type=unknown session_xdcv=unknown
  child_pid=
  root_cleanup_status=pass
  root_cleanup_active=1
  preserve_root_temp=0
  package_process_pid=
  apt_frontend_lock_pid=
  apt_lock_child_pid_file=
  apt_lock_launch_marker=
  apt_lock_wait_seconds_file=
  apt_lock_cleanup_pending_marker=
  root_cleanup() {
    local cleanup_code=0
    stop_package_process || cleanup_code=1
    if [[ -n "${child_pid:-}" ]] && kill -0 "$child_pid" 2>/dev/null; then
      kill -TERM "$child_pid" 2>/dev/null || cleanup_code=1
      wait "$child_pid" 2>/dev/null || true
      child_pid=
    fi
    if [[ -e "${session_state_file:-}" || -L "${session_state_file:-}" ]]; then
      if [[ -f "$session_state_file" && ! -L "$session_state_file" ]] \
          && timeout --signal=TERM --kill-after=2 30s python3 "$session_gate" --cleanup --state-file "$session_state_file" >/dev/null 2>&1; then
        :
      else
        root_cleanup_status=blocked
        preserve_root_temp=1
        cleanup_code=1
      fi
    fi
    if ! restore_service_policy_before_apt_unlock; then
      root_cleanup_status=blocked
      return 1
    fi
    [[ -z "${temp:-}" ]] || { rm -rf -- "$temp" || cleanup_code=1; temp=; }
    [[ -z "${source_temp:-}" ]] || { rm -rf -- "$source_temp" || cleanup_code=1; source_temp=; }
    if [[ "${preserve_root_temp:-0}" != "1" ]]; then
      [[ -z "${root_temp:-}" ]] || { rm -rf -- "$root_temp" || cleanup_code=1; root_temp=; }
    fi
    [[ "$cleanup_code" == "0" ]] || root_cleanup_status=blocked
    return "$cleanup_code"
  }
  root_signal() {
    local signal_status="$1"
    stop_package_process
    exit "$signal_status"
  }
  trap root_cleanup EXIT
  trap 'root_signal 143' TERM
  trap 'root_signal 129' HUP
  trap 'root_signal 130' INT
  package_state=already_present
  package_installed_count=0
  prepare_args=(--prepare --state-file "$session_state_file")
  if [[ "${LF_PHASE8_REPLACE_IDLE_CONSOLE:-0}" == "1" ]]; then
    prepare_args+=(--replace-idle-console)
  fi
  if ! session_gate_result=$(timeout --signal=TERM --kill-after=2 65s python3 "$session_gate" "${prepare_args[@]}" 2>/dev/null); then
    mapfile -t session_result_fields < <(python3 - "$session_gate_result" <<'PY'
import json, sys
try:
    value = json.loads(sys.argv[1], object_pairs_hook=lambda pairs: dict(pairs) if len({key for key, _ in pairs}) == len(pairs) else (_ for _ in ()).throw(ValueError()))
    assert isinstance(value, dict)
    assert set(value) == {"schema", "action", "type", "xdcv", "blocker", "cleanup"}
    assert value["schema"] == "libfuturo.phase8.session-recovery.v1"
    assert value["action"] == "blocked" and value["type"] == "unknown"
    assert value["xdcv"] in {"missing", "unknown", "not_required"}
    assert isinstance(value["blocker"], str) and value["blocker"].isascii()
    assert value["cleanup"] in {"pass", "blocked"}
    print(value["action"])
    print(value["type"])
    print(value["xdcv"])
    print(value["blocker"])
    print(value["cleanup"])
except Exception:
    raise SystemExit(1)
PY
    )
    if ((${#session_result_fields[@]} != 5)); then
      root_cleanup_status=blocked
      preserve_root_temp=1
      emit_blocked "session_recovery_result_invalid" "$target_os" "unknown" "blocked"
      exit 22
    fi
    session_action=${session_result_fields[0]}
    session_dcv_type=${session_result_fields[1]}
    session_xdcv=${session_result_fields[2]}
    export LF_PHASE8_SESSION_ACTION="$session_action" LF_PHASE8_DCV_TYPE="$session_dcv_type" LF_PHASE8_XDCV="$session_xdcv"
    gate_blocker=${session_result_fields[3]}
    gate_cleanup=${session_result_fields[4]}
    if [[ "$gate_cleanup" == "blocked" ]]; then root_cleanup_status=blocked; fi
    emit_blocked "$gate_blocker" "$target_os" "unknown" "$gate_cleanup"
    exit 22
  fi
  mapfile -t session_result_fields < <(python3 - "$session_gate_result" <<'PY'
import json, sys
try:
    value = json.loads(sys.argv[1], object_pairs_hook=lambda pairs: dict(pairs) if len({key for key, _ in pairs}) == len(pairs) else (_ for _ in ()).throw(ValueError()))
    assert isinstance(value, dict) and set(value) == {"schema", "action", "type", "xdcv"}
    assert value["schema"] == "libfuturo.phase8.session-recovery.v1"
    assert value["action"] in {"reused", "created"}
    assert value["type"] in {"console", "virtual"}
    assert value["xdcv"] in {"present", "not_required"}
    print(value["action"])
    print(value["type"])
    print(value["xdcv"])
except Exception:
    raise SystemExit(1)
PY
  )
  if ((${#session_result_fields[@]} != 3)); then
    root_cleanup_status=blocked
    preserve_root_temp=1
    emit_blocked "session_recovery_result_invalid" "$target_os" "unknown" "blocked"
    exit 22
  fi
  session_action=${session_result_fields[0]}
  session_dcv_type=${session_result_fields[1]}
  session_xdcv=${session_result_fields[2]}
  export LF_PHASE8_SESSION_ACTION="$session_action" LF_PHASE8_DCV_TYPE="$session_dcv_type" LF_PHASE8_XDCV="$session_xdcv"
  mapfile -t session_values < <(python3 - "$session_state_file" <<'PY'
import json, re, sys

def unique_object(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError("duplicate key")
        result[key] = value
    return result

try:
    with open(sys.argv[1], encoding="utf-8") as stream:
        value = json.load(stream, object_pairs_hook=unique_object)
    assert isinstance(value, dict) and set(value) == {
        "schema", "phase", "action", "session_id", "dcv_type", "logind_session_id",
        "uid", "display", "remote", "was_locked", "xdcv", "prior_console_id",
    }
    assert value["schema"] == "libfuturo.phase8.session-recovery-state.v1"
    assert value["phase"] == "prepared" and value["action"] in {"reused", "created"}
    assert re.fullmatch(r"[A-Za-z0-9_-]{1,64}", value["session_id"])
    assert re.fullmatch(r"[A-Za-z0-9]+", value["logind_session_id"])
    assert value["dcv_type"] in {"console", "virtual"}
    assert value["uid"].isdecimal() and re.fullmatch(r":[0-9]+(?:\.[0-9]+)?", value["display"])
    assert value["remote"] in {"yes", "no"} and type(value["was_locked"]) is bool
    assert value["xdcv"] in {"present", "not_required"}
    assert value["prior_console_id"] == "" or re.fullmatch(r"[A-Za-z0-9_-]{1,64}", value["prior_console_id"])
    print("ubuntu")
    print(value["uid"])
    print(value["display"])
    print(value["remote"])
except Exception:
    raise SystemExit(1)
PY
  )
  if ((${#session_values[@]} != 4)); then
    root_cleanup_status=blocked
    emit_blocked "session_state_record_invalid" "$target_os" "unknown" "blocked"
    exit 22
  fi
  candidate_user=${session_values[0]}
  candidate_uid=${session_values[1]}
  candidate_display=${session_values[2]}
  candidate_remote=${session_values[3]}
  candidate_type=x11
  if [[ "$candidate_user" != "ubuntu" || ( "$candidate_remote" != "yes" && "$candidate_remote" != "no" ) || -z "$candidate_display" ]]; then
    emit_blocked "desktop_session_changed" "$target_os" "$candidate_type" "pass"
    exit 22
  fi
  package_log="$root_temp/apt-install.log"
  package_plan="$root_temp/apt-plan.log"
  package_virtual_names=()
  package_versions="$root_temp/package-versions.txt"
  package_index_now=$(date +%s)
  package_index_latest=0
  for index_file in /var/lib/apt/lists/*_Packages /var/lib/apt/lists/*_Packages.lz4 /var/lib/apt/lists/*_Packages.gz; do
    [[ -f "$index_file" ]] || continue
    index_mtime=$(stat -c %Y "$index_file" 2>/dev/null) || continue
    [[ "$index_mtime" =~ ^[0-9]+$ ]] || continue
    ((index_mtime > package_index_latest)) && package_index_latest=$index_mtime
  done
  if ((package_index_latest == 0 || package_index_now - package_index_latest > PACKAGE_INDEX_MAX_AGE)); then
    LF_PHASE8_PACKAGE_STATE=not_run emit_blocked "package_index_unavailable_or_stale" "$target_os" "$candidate_type" "pass"
    exit 22
  fi
  if ! command -v apt-cache >/dev/null 2>&1 || ! command -v dpkg-query >/dev/null 2>&1 || ! command -v apt-get >/dev/null 2>&1; then
    LF_PHASE8_PACKAGE_STATE=not_run emit_blocked "package_tools_unavailable" "$target_os" "$candidate_type" "pass"
    exit 22
  fi
  missing_packages=()
  for package in "${PACKAGE_ALLOWLIST[@]}"; do
    candidate=$(apt-cache policy "$package" 2>/dev/null | awk '/Candidate:/ {print $2; exit}')
    if [[ -z "$candidate" || "$candidate" == "(none)" ]]; then
      LF_PHASE8_PACKAGE_STATE=not_run emit_blocked "package_index_missing_candidate" "$target_os" "$candidate_type" "pass"
      exit 22
    fi
    installed=$(dpkg-query -W -f='${db:Status-Status}' "$package" 2>/dev/null || true)
    [[ "$installed" == "installed" ]] || missing_packages+=("$package")
  done
  if ((${#missing_packages[@]} > 0)); then
    if ! acquire_apt_frontend_lock; then
      LF_PHASE8_PACKAGE_STATE=not_run emit_blocked "package_manager_lock_unavailable" "$target_os" "$candidate_type" "pass"
      exit 22
    fi
    # Recompute package state while holding apt's frontend lock so another
    # package transaction cannot invalidate the dependency plan before install.
    package_index_now=$(date +%s)
    package_index_latest=0
    for index_file in /var/lib/apt/lists/*_Packages /var/lib/apt/lists/*_Packages.lz4 /var/lib/apt/lists/*_Packages.gz; do
      [[ -f "$index_file" ]] || continue
      index_mtime=$(stat -c %Y "$index_file" 2>/dev/null) || continue
      [[ "$index_mtime" =~ ^[0-9]+$ ]] || continue
      ((index_mtime > package_index_latest)) && package_index_latest=$index_mtime
    done
    if ((package_index_latest == 0 || package_index_now - package_index_latest > PACKAGE_INDEX_MAX_AGE)); then
      LF_PHASE8_PACKAGE_STATE=not_run emit_blocked "package_index_unavailable_or_stale" "$target_os" "$candidate_type" "pass"
      exit 22
    fi
    missing_packages=()
    for package in "${PACKAGE_ALLOWLIST[@]}"; do
      candidate=$(apt-cache policy "$package" 2>/dev/null | awk '/Candidate:/ {print $2; exit}')
      if [[ -z "$candidate" || "$candidate" == "(none)" ]]; then
        LF_PHASE8_PACKAGE_STATE=not_run emit_blocked "package_index_missing_candidate" "$target_os" "$candidate_type" "pass"
        exit 22
      fi
      installed=$(dpkg-query -W -f='${db:Status-Status}' "$package" 2>/dev/null || true)
      [[ "$installed" == "installed" ]] || missing_packages+=("$package")
    done
    if ((${#missing_packages[@]} == 0)); then
      release_apt_frontend_lock || { emit_blocked "package_manager_lock_release_failed" "$target_os" "$candidate_type" "blocked"; exit 22; }
    fi
  fi
  if ((${#missing_packages[@]} > 0)); then
    package_elapsed=$((SECONDS - whole_started))
    package_timeout=$((HARD_LIMIT - package_elapsed - 760))
    ((package_timeout > PACKAGE_INSTALL_LIMIT)) && package_timeout=$PACKAGE_INSTALL_LIMIT
    if ((package_timeout <= 0)); then
      LF_PHASE8_PACKAGE_STATE=not_run emit_blocked "package_install_deadline_exhausted" "$target_os" "$candidate_type" "pass"
      exit 22
    fi
    plan_timeout=$package_timeout
    ((plan_timeout > PACKAGE_PLAN_LIMIT)) && plan_timeout=PACKAGE_PLAN_LIMIT
    if ! LC_ALL=C DEBIAN_FRONTEND=noninteractive timeout --signal=TERM --kill-after=5 "$plan_timeout" \
      apt-get -o Debug::NoLocking=1 --simulate install -y --no-install-recommends --no-upgrade --no-remove -- \
      "${missing_packages[@]}" >"$package_plan" 2>&1; then
      LF_PHASE8_PACKAGE_STATE=not_run emit_blocked "package_transaction_plan_failed" "$target_os" "$candidate_type" "pass"
      exit 22
    fi
    native_arch=$(dpkg --print-architecture 2>/dev/null || true)
    if [[ ! "$native_arch" =~ ^[a-z0-9-]{1,32}$ ]] || ! package_plan_contains_only_requested \
      "$package_plan" "$native_arch" "${missing_packages[@]}"; then
      LF_PHASE8_PACKAGE_STATE=not_run emit_blocked "package_transaction_scope_rejected" "$target_os" "$candidate_type" "pass"
      exit 22
    fi
    if ! install_service_policy; then
      LF_PHASE8_PACKAGE_STATE=not_run emit_blocked "service_policy_install_failed" "$target_os" "$candidate_type" "pass"
      exit 22
    fi
    if ! : >"$apt_lock_cleanup_pending_marker"; then
      LF_PHASE8_PACKAGE_STATE=not_run emit_blocked "service_policy_cleanup_journal_unavailable" "$target_os" "$candidate_type" "blocked"
      exit 22
    fi
    package_recheck="$root_temp/apt-plan-recheck.log"
    if ! LC_ALL=C DEBIAN_FRONTEND=noninteractive timeout --signal=TERM --kill-after=5 "$plan_timeout" \
      apt-get -o Debug::NoLocking=1 --simulate install -y --no-install-recommends --no-upgrade --no-remove -- \
      "${missing_packages[@]}" >"$package_recheck" 2>&1 \
      || ! package_plan_matches_preflight "$package_plan" "$package_recheck" \
      || ! package_plan_contains_only_requested \
        "$package_recheck" "$native_arch" "${missing_packages[@]}"; then
      LF_PHASE8_PACKAGE_STATE=not_run emit_blocked "package_transaction_plan_drift" "$target_os" "$candidate_type" "pass"
      exit 22
    fi
    install_elapsed=$((SECONDS - whole_started))
    if ! package_timeout=$(compute_package_install_timeout "$install_elapsed"); then
      LF_PHASE8_PACKAGE_STATE=not_run emit_blocked "package_install_deadline_exhausted" "$target_os" "$candidate_type" "pass"
      exit 22
    fi
    LC_ALL=C DEBIAN_FRONTEND=noninteractive run_bounded "$package_timeout" \
      env DPKG_FRONTEND_LOCKED=1 apt-get -o Debug::NoLocking=1 install -y --no-install-recommends --no-upgrade --no-remove -- \
      "${missing_packages[@]}" >"$package_log" 2>&1
    apt_status=$?
    if ((apt_status != 0)); then
      if grep -Eqi 'could not get lock|unable to acquire.*lock|is another process using it' "$package_log"; then
        package_blocker=apt_lock_unavailable
      elif grep -Eqi 'temporary failure resolving|failed to fetch|no longer has a release file|does not have a release file' "$package_log"; then
        package_blocker=package_index_unavailable_or_stale
      elif [[ "$apt_status" == "124" || "$apt_status" == "137" ]]; then
        package_blocker=package_install_timeout
      else
        package_blocker=allowlist_install_failed
      fi
      LF_PHASE8_PACKAGE_STATE=install_failed emit_blocked "$package_blocker" "$target_os" "$candidate_type" "pass"
      exit 22
    fi
    if ! restore_service_policy_before_apt_unlock; then
      LF_PHASE8_PACKAGE_STATE=install_failed emit_blocked "service_policy_cleanup_failed" "$target_os" "$candidate_type" "blocked"
      exit 22
    fi
    package_state=installed_allowlist
    package_installed_count=${#missing_packages[@]}
  fi
  if ! dpkg-query -W -f='${Package}=${Version}\n' "${PACKAGE_ALLOWLIST[@]}" >"$package_versions" 2>/dev/null; then
    LF_PHASE8_PACKAGE_STATE=version_check_failed emit_blocked "package_version_check_failed" "$target_os" "$candidate_type" "pass"
    exit 22
  fi
  package_versions_hash=$(sha256sum "$package_versions" | awk '{print $1}')
  [[ "$package_versions_hash" =~ ^[0-9a-f]{64}$ ]] || { LF_PHASE8_PACKAGE_STATE=version_check_failed emit_blocked "package_version_check_failed" "$target_os" "$candidate_type" "pass"; exit 22; }
  package_versions_json=$(python3 - "$package_versions" "${PACKAGE_ALLOWLIST[@]}" <<'PY'
import json, pathlib, re, sys
lines = pathlib.Path(sys.argv[1]).read_text(encoding="utf-8").splitlines()
expected = sys.argv[2:]
if len(lines) != len(expected):
    raise SystemExit(1)
packages = []
for line, name in zip(lines, expected):
    package, separator, version = line.partition("=")
    if not separator or package != name or not re.fullmatch(r"[A-Za-z0-9.+:~_-]{1,64}", version):
        raise SystemExit(1)
    packages.append({"name": package, "version": version})
print(json.dumps(packages, sort_keys=True, separators=(",", ":")))
PY
  ) || { LF_PHASE8_PACKAGE_STATE=version_check_failed emit_blocked "package_version_check_failed" "$target_os" "$candidate_type" "pass"; exit 22; }
  export LF_PHASE8_PACKAGE_STATE="$package_state" LF_PHASE8_PACKAGE_INSTALLED_COUNT="$package_installed_count" LF_PHASE8_PACKAGE_VERSIONS_SHA256="$package_versions_hash" LF_PHASE8_PACKAGE_VERSIONS_JSON="$package_versions_json"
  chown "$candidate_uid":"$candidate_uid" "$temp"
  source_dir=$(cd "$(dirname "$0")" && pwd -P)
  source_temp=$(mktemp -d /tmp/libfuturo-phase8-source.XXXXXX) || { emit_blocked "private_source_copy_failed" "$target_os" "$candidate_type" "pass"; exit 22; }
  chmod 755 "$source_temp" || { emit_blocked "private_source_copy_failed" "$target_os" "$candidate_type" "pass"; exit 22; }
  source_copy="$source_temp/source"
  mkdir -m 755 "$source_copy" || { emit_blocked "private_source_copy_failed" "$target_os" "$candidate_type" "pass"; exit 22; }
  for source_file in CMakeLists.txt desktop_probe.c portal-control.py session-unlock.py session-recovery.py run-guest.sh; do
    if [[ ! -f "$source_dir/$source_file" || -L "$source_dir/$source_file" ]] || ! cp -- "$source_dir/$source_file" "$source_copy/$source_file" || ! cmp -s -- "$source_dir/$source_file" "$source_copy/$source_file"; then
      emit_blocked "private_source_copy_failed" "$target_os" "$candidate_type" "pass"
      exit 22
    fi
  done
  chmod 444 "$source_copy"/*
  chmod 555 "$source_copy"
  child_status=0
  cleanup_status=pass
  child_output="$root_temp/guest-output.json"
  child_stderr="$root_temp/guest-stderr.log"

  session_runtime="/run/user/$candidate_uid"
  user_home=$(getent passwd "$candidate_user" | awk -F: 'NR==1 {print $6}')
  env_args=(
    "LF_PHASE8_INNER=1"
    "LF_PHASE8_TMP=$temp"
    "LF_PHASE8_OS=$target_os"
    "LF_PHASE8_SESSION_TYPE=$candidate_type"
    "LF_PHASE8_SESSION_ACTION=$session_action"
    "LF_PHASE8_DCV_TYPE=$session_dcv_type"
    "LF_PHASE8_XDCV=$session_xdcv"
    "LF_PHASE8_PACKAGE_STATE=$package_state"
    "LF_PHASE8_PACKAGE_INSTALLED_COUNT=$package_installed_count"
    "LF_PHASE8_PACKAGE_VERSIONS_SHA256=$package_versions_hash"
    "LF_PHASE8_PACKAGE_VERSIONS_JSON=$package_versions_json"
    "XDG_RUNTIME_DIR=$session_runtime"
    "DBUS_SESSION_BUS_ADDRESS=unix:path=$session_runtime/bus"
    "XDG_SESSION_TYPE=$candidate_type"
    "XDG_CURRENT_DESKTOP=ubuntu:GNOME"
  )
  if [[ -n "$candidate_display" ]]; then env_args+=("DISPLAY=$candidate_display"); fi
  if [[ -n "$user_home" && -f "$user_home/.Xauthority" ]]; then env_args+=("XAUTHORITY=$user_home/.Xauthority"); fi
  if [[ "$candidate_type" == "wayland" ]]; then
    mapfile -t wayland_sockets < <(find "$session_runtime" -maxdepth 1 -type s -name 'wayland-*' -printf '%f\n' 2>/dev/null)
    if ((${#wayland_sockets[@]} != 1)); then emit_blocked "unique_wayland_socket_missing" "$target_os" "$candidate_type" "pass"; exit 22; fi
    env_args+=("WAYLAND_DISPLAY=${wayland_sockets[0]}")
  fi
  remaining=$((HARD_LIMIT - (SECONDS - whole_started) - CLEANUP_RESERVE))
  if ((remaining <= 0)); then emit_blocked "operation_deadline_exhausted" "$target_os" "$candidate_type" "pass"; exit 22; fi
  timeout --signal=TERM --kill-after=5 "$remaining" runuser -u "$candidate_user" -- env "${env_args[@]}" bash "$source_copy/run-guest.sh" >"$child_output" 2>"$child_stderr" &
  child_pid=$!
  wait "$child_pid" || child_status=$?
  child_pid=
  child_json=
  if [[ "$child_status" == "124" || "$child_status" == "137" || "$child_status" == "143" ]]; then
    child_json=$(emit_inconclusive "$target_os" "$candidate_type")
    child_status=22
  fi
  if [[ -s "$child_output" ]]; then
    if [[ "$(wc -c <"$child_output")" -le 4096 ]] && python3 - "$child_output" <<'PY'
import json, sys
try:
    value = json.load(open(sys.argv[1], encoding="utf-8"))
    assert isinstance(value, dict) and value.get("schema") == "libfuturo.phase8.guest-result.v2"
except Exception:
    raise SystemExit(1)
PY
    then
      [[ "$child_status" == "22" && "$child_json" == *'"stage":"attempt_inconclusive"'* ]] || child_json=$(cat "$child_output")
    else
      child_json=$(emit_blocked "guest_result_invalid" "$target_os" "$candidate_type" "pass")
      child_status=22
    fi
  else
    child_json=$(emit_blocked "guest_result_missing" "$target_os" "$candidate_type" "pass")
    child_status=22
  fi
  trap - EXIT HUP INT TERM
  root_cleanup
  root_cleanup_active=0
  if [[ "$root_cleanup_status" == "pass" ]]; then
    trap - EXIT HUP INT TERM
  else
    child_status=22
    child_json=$(python3 - "$child_json" <<'PY'
import json, sys
value = json.loads(sys.argv[1])
value["cleanup"] = "blocked"
print(json.dumps(value, sort_keys=True, separators=(",", ":")))
PY
)
  fi
  printf '%s\n' "$child_json"
  exit "$child_status"
fi

# From this point onward the process is the unprivileged session user.
cd -- "$(dirname "$0")" || { emit_blocked "fixed_source_cwd_unavailable" "${LF_PHASE8_OS:-unknown}" "${LF_PHASE8_SESSION_TYPE:-unknown}" "pass"; exit 22; }
if [[ "$(id -u)" -eq 0 || "$(uname -m)" != "x86_64" ]]; then
  emit_blocked "unprivileged_guest_context_invalid" "${LF_PHASE8_OS:-unknown}" "${LF_PHASE8_SESSION_TYPE:-unknown}" "pass"
  exit 22
fi

readonly RESULT_DIR="$LF_PHASE8_TMP"
readonly SCRATCH="$RESULT_DIR/work"
cleanup_active=0
if ! mkdir -m 700 "$SCRATCH" 2>/dev/null; then
  emit_blocked "private_scratch_unavailable" "${LF_PHASE8_OS:-unknown}" "${LF_PHASE8_SESSION_TYPE:-unknown}" "blocked"
  exit 22
fi
cleanup_status=pass
controller_pid=
probe_pid=
audio_module_id=
audio_sink_name=
audio_sink_description=
default_sink_before=
audio_default_restored() {
  local attempt current
  for ((attempt=0; attempt<5; attempt++)); do
    current=$(timeout 1 pactl get-default-sink 2>/dev/null || true)
    [[ "$current" == "$default_sink_before" ]] && return 0
    sleep 0.1
  done
  return 1
}
cleanup() {
  local had_error=0 sinks
  stop_process() {
    local pid="$1" i
    [[ "$pid" =~ ^[0-9]+$ ]] || return 0
    if kill -0 "$pid" 2>/dev/null; then
      kill -TERM "$pid" 2>/dev/null || had_error=1
      for ((i=0; i<20; i++)); do
        kill -0 "$pid" 2>/dev/null || break
        sleep 0.1
      done
      if kill -0 "$pid" 2>/dev/null; then kill -KILL "$pid" 2>/dev/null || had_error=1; fi
    fi
    wait "$pid" 2>/dev/null || true
  }
  stop_process "$probe_pid"
  stop_process "$controller_pid"
  if [[ "$audio_module_id" =~ ^[0-9]+$ ]]; then
    timeout --signal=TERM --kill-after=2 5 pactl unload-module "$audio_module_id" >/dev/null 2>&1 || had_error=1
    audio_module_id=
  fi
  if [[ -n "$default_sink_before" ]]; then
    audio_default_restored || had_error=1
  fi
  if [[ -n "$audio_sink_name" ]]; then
    if ! sinks=$(timeout 2 pactl list short sinks 2>/dev/null) ||
      awk -v name="$audio_sink_name" '$2 == name {found=1} END {exit found ? 0 : 1}' <<< "$sinks"; then
      had_error=1
    fi
  fi
  if [[ -f "$SCRATCH/fixture.bin" || -L "$SCRATCH/fixture.bin" ]]; then rm -f -- "$SCRATCH/fixture.bin" || had_error=1; fi
  rm -rf -- "$SCRATCH" || had_error=1
  if ((had_error)); then cleanup_status=blocked; fi
}
trap cleanup EXIT
trap 'cleanup; exit 143' TERM
trap 'cleanup; exit 129' HUP
trap 'cleanup; exit 130' INT
cleanup_active=1

blocker=
bundle=${LF_PHASE8_PREBUILT_BUNDLE:-}
tools=(python3 sha256sum timeout pactl pgrep gdbus)
if [[ -n "$bundle" ]]; then
  export PYTHONPATH="$bundle/python" LD_LIBRARY_PATH="$bundle/lib"
else
  tools+=(cmake cc make curl tar pkg-config)
fi
for tool in "${tools[@]}"; do
  command -v "$tool" >/dev/null 2>&1 || blocker="missing_$tool"
done
if [[ -z "$blocker" ]]; then
  python3 - <<'PY' >/dev/null 2>&1 || blocker=missing_atspi_bindings
import gi
import pyatspi
PY
fi
if [[ -z "$blocker" ]]; then
  python3 - <<'PY' >/dev/null 2>&1 || blocker=session_dbus_unavailable
import os, subprocess
address = os.environ.get("DBUS_SESSION_BUS_ADDRESS", "")
if not address:
    raise SystemExit(1)
subprocess.run([
    "gdbus", "call", "--session", "--dest", "org.freedesktop.DBus",
    "--object-path", "/org/freedesktop/DBus", "--method",
    "org.freedesktop.DBus.ListNames"], check=True, stdout=subprocess.DEVNULL,
    stderr=subprocess.DEVNULL)
PY
fi
if [[ -z "$blocker" ]] && ! pgrep -u "$(id -u)" -x gnome-shell >/dev/null 2>&1; then blocker=compositor_unavailable; fi
if [[ -z "$blocker" ]]; then
  owner=$(timeout 5 gdbus call --session --dest org.freedesktop.DBus \
    --object-path /org/freedesktop/DBus --method org.freedesktop.DBus.NameHasOwner \
    org.freedesktop.portal.Desktop 2>/dev/null || true)
  [[ "$owner" == "(true,)" ]] || blocker=portal_unavailable
fi
if [[ -z "$blocker" ]]; then
  pactl info >/dev/null 2>&1 || blocker=audio_server_unavailable
fi
if [[ -z "$blocker" ]]; then
  sink_count=$(pactl list short sinks 2>/dev/null | awk 'END { print NR+0 }')
  [[ "$sink_count" =~ ^[0-9]+$ && "$sink_count" -ge 1 ]] || blocker=audio_route_unavailable
fi

if [[ -n "$blocker" ]]; then
  emit_blocked "$blocker" "${LF_PHASE8_OS:-unknown}" "${LF_PHASE8_SESSION_TYPE:-unknown}" "$cleanup_status"
  exit 22
fi

if [[ -n "$bundle" ]]; then
  binary="$bundle/bin/ubuntu_desktop_probe"
  archive_hash="$SDL_SHA256"
  if ! (cd "$bundle" && sha256sum --strict -c runtime-sha256.txt >/dev/null) \
      || [[ ! -x "$binary" || -L "$binary" ]]; then
    emit_blocked "prebuilt_bundle_identity_invalid" "$LF_PHASE8_OS" "$LF_PHASE8_SESSION_TYPE" pass
    exit 22
  fi
else
if [[ "$LF_PHASE8_SESSION_TYPE" == "x11" ]]; then
  for module in libpulse x11 xext xrandr xcursor xfixes xi xss; do
    pkg-config --exists "$module" || blocker="missing_development_headers_$module"
  done
elif [[ "$LF_PHASE8_SESSION_TYPE" == "wayland" ]]; then
  for module in libpulse wayland-client wayland-egl xkbcommon; do
    pkg-config --exists "$module" || blocker="missing_development_headers_$module"
  done
fi
if [[ -n "$blocker" ]]; then
  emit_blocked "$blocker" "$LF_PHASE8_OS" "$LF_PHASE8_SESSION_TYPE" "$cleanup_status"
  exit 22
fi

archive="$SCRATCH/SDL3-3.4.20.tar.gz"
if [[ -n "${LF_PHASE8_SDL_ARCHIVE:-}" && -f "$LF_PHASE8_SDL_ARCHIVE" && ! -L "$LF_PHASE8_SDL_ARCHIVE" ]]; then
  cp -- "$LF_PHASE8_SDL_ARCHIVE" "$archive" || { emit_blocked "archive_copy_failed" "$LF_PHASE8_OS" "$LF_PHASE8_SESSION_TYPE" pass; exit 22; }
else
  if ! timeout --signal=TERM --kill-after=3 60 curl --fail --location --silent --show-error --proto '=https' --proto-redir '=https' --tlsv1.2 --connect-timeout 10 --max-time 60 --max-filesize 104857600 "$SDL_URL" --output "$archive" 2>"$SCRATCH/download.log"; then
    emit_blocked "archive_download_failed" "$LF_PHASE8_OS" "$LF_PHASE8_SESSION_TYPE" pass
    exit 22
  fi
fi
archive_hash=$(sha256sum "$archive" | awk '{print $1}')
if [[ "$archive_hash" != "$SDL_SHA256" ]]; then
  emit_blocked "archive_identity_mismatch" "$LF_PHASE8_OS" "$LF_PHASE8_SESSION_TYPE" pass
  exit 22
fi

if ! python3 - "$archive" <<'PY' >/dev/null 2>&1
import pathlib, sys, tarfile
path = pathlib.Path(sys.argv[1])
seen = set()
total = 0
with tarfile.open(path, "r:gz") as stream:
    for member in stream:
        p = pathlib.PurePosixPath(member.name)
        if p.is_absolute() or ".." in p.parts or not p.parts or p.parts[0] != "SDL3-3.4.20":
            raise SystemExit(1)
        if member.name in seen or member.issym() or member.islnk() or member.isdev() or member.isfifo():
            raise SystemExit(1)
        seen.add(member.name)
        if member.isfile():
            total += member.size
            if member.size < 0 or member.size > 64 * 1024 * 1024 or total > 1024 * 1024 * 1024:
                raise SystemExit(1)
if "SDL3-3.4.20/CMakeLists.txt" not in seen:
    raise SystemExit(1)
PY
then
  emit_blocked "archive_members_unsafe" "$LF_PHASE8_OS" "$LF_PHASE8_SESSION_TYPE" pass
  exit 22
fi

mkdir "$SCRATCH/sdl"
if ! tar --no-same-owner --no-same-permissions -xzf "$archive" -C "$SCRATCH/sdl" 2>"$SCRATCH/extract.log"; then
  emit_blocked "archive_extract_failed" "$LF_PHASE8_OS" "$LF_PHASE8_SESSION_TYPE" pass
  exit 22
fi
started=$SECONDS
build_dir="$SCRATCH/build"
if ! timeout --signal=TERM --kill-after=8 600 cmake -S "$PWD" -B "$build_dir" -DCMAKE_BUILD_TYPE=Release -DSDL_SOURCE_DIR="$SCRATCH/sdl/SDL3-3.4.20" >"$SCRATCH/configure.log" 2>&1; then
  emit_blocked "sdl_configure_failed" "$LF_PHASE8_OS" "$LF_PHASE8_SESSION_TYPE" pass
  exit 22
fi
remaining=$((600 - (SECONDS - started)))
if ((remaining <= 0)) || ! timeout --signal=TERM --kill-after=8 "$remaining" cmake --build "$build_dir" --parallel 2 >"$SCRATCH/build.log" 2>&1; then
  emit_blocked "sdl_build_failed" "$LF_PHASE8_OS" "$LF_PHASE8_SESSION_TYPE" pass
  exit 22
fi
binary="$build_dir/ubuntu_desktop_probe"
if [[ ! -x "$binary" || -L "$binary" ]]; then
  emit_blocked "probe_binary_missing" "$LF_PHASE8_OS" "$LF_PHASE8_SESSION_TYPE" pass
  exit 22
fi
fi
binary_hash=$(sha256sum "$binary" | awk '{print $1}')

marker=$(od -An -N8 -tx1 /dev/urandom | tr -d ' \n')
[[ "$marker" =~ ^[0-9a-f]{16}$ ]] || { emit_blocked "run_marker_failed" "$LF_PHASE8_OS" "$LF_PHASE8_SESSION_TYPE" pass; exit 22; }
export LF_PHASE8_RUN_MARKER="$marker"
export LF_PHASE8_TMP="$SCRATCH"
if ! (umask 077; printf '%s\n' 'libfuturo-desktop-probe' > "$SCRATCH/fixture.bin"); then
  emit_blocked "picker_fixture_creation_failed" "$LF_PHASE8_OS" "$LF_PHASE8_SESSION_TYPE" pass
  exit 22
fi
default_sink_before=$(pactl get-default-sink 2>/dev/null || true)
audio_sink_name="lfp8_$marker"
audio_sink_description="LFPhase8-$marker"
export LF_PHASE8_PULSE_SINK_DESCRIPTION="$audio_sink_description"
audio_fixture_prepare() {
  local current sinks inputs fallback_only=0
  current=$(timeout 2 pactl get-default-sink 2>/dev/null) || return 1
  [[ -n "$default_sink_before" && "$current" == "$default_sink_before" ]] || return 1
  if [[ "$current" == auto_null ]]; then
    sinks=$(timeout 2 pactl list short sinks 2>/dev/null) || return 1
    inputs=$(timeout 2 pactl list short sink-inputs 2>/dev/null) || return 1
    [[ "$(awk '{print $2}' <<< "$sinks")" == auto_null && -z "$inputs" ]] || return 1
    fallback_only=1
  fi
  audio_module_id=$(timeout --signal=TERM --kill-after=2 5 pactl load-module module-null-sink \
    "sink_name=$audio_sink_name" "sink_properties=device.description=$audio_sink_description" 2>/dev/null || true)
  if [[ ! "$audio_module_id" =~ ^[0-9]+$ ]]; then
    # Reconcile a lost load response by the unique name for cleanup only.
    audio_module_id=$(timeout 2 pactl list short modules 2>/dev/null |
      awk -v key="sink_name=$audio_sink_name" '
        $2 == "module-null-sink" { for (i = 3; i <= NF; i++) if ($i == key) print $1 }' || true)
    return 1
  fi
  sinks=$(timeout 2 pactl list short sinks 2>/dev/null) || return 1
  current=$(timeout 2 pactl get-default-sink 2>/dev/null) || return 1
  [[ "$(awk -v name="$audio_sink_name" '$2 == name {n++} END {print n+0}' <<< "$sinks")" == 1 ]] || return 1
  if [[ "$fallback_only" == 1 ]]; then
    inputs=$(timeout 2 pactl list short sink-inputs 2>/dev/null) || return 1
    [[ -z "$inputs" && ( "$current" == auto_null || "$current" == "$audio_sink_name" ) ]] &&
      awk -v name="$audio_sink_name" '$2 != name && $2 != "auto_null" { bad=1 } END { exit bad }' <<< "$sinks"
  else
    [[ "$current" == "$default_sink_before" ]]
  fi
}
audio_fixture_remove() {
  local sinks
  [[ "$audio_module_id" =~ ^[0-9]+$ ]] || return 1
  timeout --signal=TERM --kill-after=2 5 pactl unload-module "$audio_module_id" >/dev/null 2>&1 || return 1
  audio_module_id=
  audio_default_restored || return 1
  sinks=$(timeout 2 pactl list short sinks 2>/dev/null) || return 1
  ! awk -v name="$audio_sink_name" '$2 == name {found=1} END {exit found ? 0 : 1}' <<< "$sinks"
}
python3 ./portal-control.py >"$SCRATCH/controller.log" 2>&1 &
controller_pid=$!
sleep 0.1
if ! kill -0 "$controller_pid" 2>/dev/null; then
  emit_blocked "portal_controller_failed" "$LF_PHASE8_OS" "$LF_PHASE8_SESSION_TYPE" pass
  exit 22
fi
probe_output="$SCRATCH/probe-result.json"
probe_status=0
audio_fixture_state=prepare
timeout --signal=TERM --kill-after=5 90 "$binary" --native >"$probe_output" 2>"$SCRATCH/probe.log" &
probe_pid=$!
loss_request="$SCRATCH/audio-loss-request"
loss_result="$SCRATCH/audio-loss-result"
while kill -0 "$probe_pid" 2>/dev/null; do
  if [[ -e "$loss_request" && "$audio_fixture_state" != done ]]; then
    if [[ ! -f "$loss_request" || -L "$loss_request" || "$(wc -c <"$loss_request")" -gt 32 ]]; then
      audio_fixture_state=done
      loss_response=blocked:loss_request_invalid
    else
      request_value=$(cat "$loss_request" 2>/dev/null || true)
      loss_response=
      case "$audio_fixture_state:$request_value" in
        prepare:prepare)
          if audio_fixture_prepare; then
            audio_fixture_state=remove
            loss_response=ready
          else
            audio_fixture_state=done
            loss_response=blocked:fixture_setup
          fi
          ;;
        remove:prepare) ;;
        remove:remove)
          audio_fixture_state=done
          if audio_fixture_remove; then
            loss_response=removed
          else
            loss_response=blocked:route_or_sink_mismatch
          fi
          ;;
        *)
          audio_fixture_state=done
          loss_response=blocked:loss_request_invalid
          ;;
      esac
    fi
    if [[ -n "$loss_response" ]]; then
      (umask 077; printf '%s\n' "$loss_response" >"$SCRATCH/audio-loss-result.tmp")
      mv -f -- "$SCRATCH/audio-loss-result.tmp" "$loss_result"
    fi
  fi
  sleep 0.03
done
wait "$probe_pid" || probe_status=$?
probe_pid=

# Stop the controller and remove only this operation's sink before producing
# the final compact evidence record. Keep the probe JSON until it is wrapped.
if [[ -f "$probe_output" && ! -L "$probe_output" ]]; then
  cp -- "$probe_output" "$RESULT_DIR/final-probe.json" || cleanup_status=blocked
fi
for diagnostic_file in controller-first-error audio-loss-diagnostic picker-quit-diagnostic; do
  if [[ -f "$SCRATCH/$diagnostic_file" && ! -L "$SCRATCH/$diagnostic_file" ]]; then
    cp -- "$SCRATCH/$diagnostic_file" "$RESULT_DIR/$diagnostic_file" || cleanup_status=blocked
  fi
done
cleanup
trap - EXIT HUP INT TERM
cleanup_active=0
probe_output="$RESULT_DIR/final-probe.json"

python3 - "$probe_output" "$probe_status" "$archive_hash" "$binary_hash" "$LF_PHASE8_OS" "$LF_PHASE8_SESSION_TYPE" "$cleanup_status" "${LF_PHASE8_PACKAGE_STATE:-not_run}" "${LF_PHASE8_PACKAGE_INSTALLED_COUNT:-0}" "${LF_PHASE8_PACKAGE_VERSIONS_SHA256:-not_observed}" "${LF_PHASE8_PACKAGE_VERSIONS_JSON:-[]}" <<'PY'
import json, os, pathlib, re, sys
result_path = pathlib.Path(sys.argv[1])
probe_status = int(sys.argv[2])
archive_hash, binary_hash, os_name, session_type, cleanup = sys.argv[3:8]
package_state, package_installed_count, package_versions_hash = sys.argv[8:11]
package_versions = json.loads(sys.argv[11])
try:
    text = result_path.read_text(encoding="utf-8")
    if len(text.encode("utf-8")) > 4096 or len(text.splitlines()) != 1:
        raise ValueError("shape")
    probe = json.loads(text)
    if set(probe) != {"schema", "stage", "process_exit", "failure_stage", "frames", "sdl_version", "video_driver", "audio_driver", "audio_profiles", "scenarios", "cleanup"}:
        raise ValueError("keys")
    if probe["schema"] != 1 or probe["stage"] != "native":
        raise ValueError("schema")
    if type(probe["process_exit"]) is not int or probe["process_exit"] not in (0, 20, 21):
        raise ValueError("exit")
    if type(probe["frames"]) is not int or probe["frames"] < 0:
        raise ValueError("frames")
    if not isinstance(probe["sdl_version"], str) or not re.fullmatch(r"(?:[0-9]+\.[0-9]+\.[0-9]+|unknown)", probe["sdl_version"]):
        raise ValueError("sdl_version")
    if probe["video_driver"] not in {"wayland", "x11", "other", "unknown"} or probe["audio_driver"] not in {"pulseaudio", "other", "unknown"}:
        raise ValueError("driver_category")
    profiles = probe["audio_profiles"]
    if not isinstance(profiles, dict) or set(profiles) != {"a78", "dmg"}:
        raise ValueError("audio_profiles")
    profile_fields = {"requested_format", "requested_rate_hz", "requested_channels", "requested_interleaved", "queried_format", "queried_rate_hz", "queried_channels", "queried_interleaved", "query_succeeded", "initially_paused", "progress_drained"}
    for key, channels in (("a78", 1), ("dmg", 2)):
        audio = profiles[key]
        if not isinstance(audio, dict) or set(audio) != profile_fields:
            raise ValueError("audio_profile_fields")
        if audio["requested_format"] != "s16" or audio["requested_rate_hz"] != 48000 or audio["requested_channels"] != channels or audio["requested_interleaved"] is not True:
            raise ValueError("requested_audio_tuple")
        if audio["queried_format"] not in {"s16", "unknown", "other"} or type(audio["queried_rate_hz"]) is not int or type(audio["queried_channels"]) is not int:
            raise ValueError("queried_audio_fields")
        if any(type(audio[name]) is not bool for name in ("queried_interleaved", "query_succeeded", "initially_paused", "progress_drained")):
            raise ValueError("queried_audio_flags")
    if probe_status != probe["process_exit"]:
        raise ValueError("process_status")
    scenarios = probe["scenarios"]
    required = {"window_shown", "window_resize", "fullscreen_enter", "fullscreen_exit", "portal_cancel", "portal_accept", "portal_quit", "callback_copy", "event_loop_progress", "a78_audio", "dmg_audio", "device_loss", "device_unavailable"}
    if not isinstance(scenarios, dict) or set(scenarios) != required or any(v not in {"pass", "fail", "not_run"} for v in scenarios.values()):
        raise ValueError("scenarios")
    if probe["failure_stage"] not in {"none", "preflight", "window_shown", "window_resize", "fullscreen_enter", "fullscreen_exit", "portal_cancel", "portal_accept", "callback_copy", "portal_quit", "audio_a78", "audio_dmg", "audio_loss_unavailable"}:
        raise ValueError("failure_stage")
    if probe["cleanup"] not in {"pass", "blocked"}:
        raise ValueError("cleanup")
    process_exit = probe["process_exit"]
    stage = "native"
    rejection = None
    if probe["failure_stage"] in {"portal_cancel", "portal_accept", "portal_quit"}:
        controller_error = result_path.with_name("controller-first-error")
        allowed = {"tree_limit", "ambiguous_dialog", "dialog_timeout", "fixture_missing", "fixture_not_unique",
                   "fixture_not_selectable", "accept_action_unavailable", "cancel_action_unavailable",
                   "accessibility_error", "control_failed"}
        if controller_error.is_file() and not controller_error.is_symlink() and controller_error.stat().st_size <= 64:
            reason = controller_error.read_text(encoding="ascii").strip()
            if reason in allowed:
                rejection = f"portal_controller_{reason}"
    if probe["failure_stage"] == "portal_quit" and rejection is None:
        quit_error = result_path.with_name("picker-quit-diagnostic")
        if quit_error.is_file() and not quit_error.is_symlink() and quit_error.stat().st_size <= 64:
            reason = quit_error.read_text(encoding="ascii").strip()
            if reason in {"open", "quit_event", "teardown", "callback"}:
                rejection = f"portal_quit_{reason}"
    if probe["failure_stage"] == "audio_loss_unavailable":
        diagnostic = result_path.with_name("audio-loss-diagnostic")
        allowed = {"fixture_setup", "sink_enumeration", "stream_open", "stream_state",
                   "removal_request", "logical_removal", "explicit_reopen"}
        if diagnostic.is_file() and not diagnostic.is_symlink() and diagnostic.stat().st_size <= 64:
            reason = diagnostic.read_text(encoding="ascii").strip()
            if reason in allowed:
                rejection = f"audio_loss_{reason}"
except (OSError, ValueError, KeyError, TypeError) as error:
    probe = None
    process_exit = 22
    stage = "attempt_inconclusive"
    safe_checks = {
        "shape", "keys", "schema", "exit", "frames", "sdl_version", "driver_category",
        "audio_profiles", "audio_profile_fields", "requested_audio_tuple", "queried_audio_fields",
        "queried_audio_flags", "process_status", "scenarios", "failure_stage", "cleanup",
    }
    if probe_status == 124:
        rejection = "native_probe_timed_out"
    elif probe_status >= 128:
        rejection = "native_probe_terminated"
    elif isinstance(error, OSError):
        rejection = "native_probe_output_unavailable"
    elif isinstance(error, json.JSONDecodeError):
        rejection = "native_probe_json_invalid"
    elif len(error.args) == 1 and isinstance(error.args[0], str) and error.args[0] in safe_checks:
        rejection = f"native_probe_invalid_{error.args[0]}"
    else:
        rejection = "native_probe_inconclusive"
target = {
    "os": os_name,
    "architecture": "x86_64",
    "session_type": session_type,
    "portal": "available" if stage == "native" else "not_observed",
    "video_driver": probe["video_driver"] if probe is not None else "unknown",
    "audio_driver": probe["audio_driver"] if probe is not None else "unknown",
}
record = {
    "schema": "libfuturo.phase8.guest-result.v2",
    "stage": stage,
    "process_exit": process_exit,
    "target": target,
    "sdl": {"version": probe["sdl_version"] if probe is not None else "not_observed", "archive_sha256": archive_hash, "binary_sha256": binary_hash},
    "probe": probe,
    "package_setup": {"state": package_state, "installed_count": int(package_installed_count), "versions_sha256": package_versions_hash},
    "toolchain": {"packages": package_versions},
    "session_recovery": {
        "action": os.environ.get("LF_PHASE8_SESSION_ACTION", "blocked"),
        "type": os.environ.get("LF_PHASE8_DCV_TYPE", "unknown"),
        "xdcv": os.environ.get("LF_PHASE8_XDCV", "unknown"),
    },
    "cleanup": "pass" if cleanup == "pass" and probe is not None and probe["cleanup"] == "pass" else "blocked",
    "blocker": rejection,
}
if record["process_exit"] == 0 and record["cleanup"] != "pass":
    record.update(process_exit=22, blocker="native_probe_cleanup_unverified")
encoded = json.dumps(record, sort_keys=True, separators=(",", ":"))
if len(encoded.encode("utf-8")) > 4096:
    record["process_exit"] = 22
    encoded = json.dumps({"schema": "libfuturo.phase8.guest-result.v2", "stage": "attempt_inconclusive", "process_exit": 22, "target": target, "sdl": {"version": "not_observed", "archive_sha256": archive_hash, "binary_sha256": binary_hash}, "probe": None, "package_setup": {"state": package_state, "installed_count": int(package_installed_count), "versions_sha256": package_versions_hash}, "toolchain": {"packages": package_versions}, "session_recovery": {"action": os.environ.get("LF_PHASE8_SESSION_ACTION", "blocked"), "type": os.environ.get("LF_PHASE8_DCV_TYPE", "unknown"), "xdcv": os.environ.get("LF_PHASE8_XDCV", "unknown")}, "cleanup": "blocked", "blocker": "result_too_large"}, sort_keys=True, separators=(",", ":"))
print(encoded)
raise SystemExit(record["process_exit"])
PY
result_status=$?
case "$result_status" in
  0|20|21|22) exit "$result_status" ;;
  *) emit_inconclusive "$LF_PHASE8_OS" "$LF_PHASE8_SESSION_TYPE"; exit 22 ;;
esac

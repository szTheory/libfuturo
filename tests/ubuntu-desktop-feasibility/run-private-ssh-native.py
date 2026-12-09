#!/usr/bin/env python3
"""Guest entry point for the fixed Phase 8 SSH payload."""

import base64
import configparser
import fcntl
import hashlib
import importlib.util
import json
import os
import shutil
import signal
import socket
import struct
from pathlib import Path
import re
import stat
import subprocess
import sys
import tempfile


def _load_recovery(path):
    spec = importlib.util.spec_from_file_location("phase8_native_recovery", path)
    if spec is None or spec.loader is None:
        raise OSError("recovery unavailable")
    module = importlib.util.module_from_spec(spec)
    sys.modules[spec.name] = module
    spec.loader.exec_module(module)
    return module


def _matches_console_profile():
    path = Path("/etc/dcv/dcv.conf")
    info = path.lstat()
    if (not stat.S_ISREG(info.st_mode) or info.st_uid != 0
            or info.st_mode & 0o022 or info.st_size > 65536):
        return False
    config = configparser.ConfigParser(interpolation=None, strict=True)
    config.read_string(path.read_text(encoding="utf-8"))
    return (not config.defaults()
            and config.get("session-management", "create-session") == "true"
            and dict(config["session-management/automatic-console-session"])
            == {"owner": '"ubuntu"', "max-concurrent-clients": "1"})


def _canonical_console_idle(recovery):
    deadline = recovery._deadline()
    inventory = recovery._dcv_list(recovery.run_command, deadline)
    if len(inventory) != 1:
        return False
    console = inventory[0]
    if (console["id"] != "console" or console["type"] != "console"
            or console["owner"] != "ubuntu" or console["connections"] != 0
            or not console["storage_empty"]):
        return False
    login_run = recovery._loginctl_runner(recovery.run_command)
    return not recovery._logind_sessions(recovery._load_unlock_module(), login_run, deadline)


def _corroborated_inventory_runner(recovery, virtual_id):
    """Recognize a successful blank list only after the journaled virtual close."""
    def run(argv, timeout):
        if argv[:2] == ["dcv", "close-session"]:
            raise recovery.RecoveryFailure("dcv_virtual_close_refused", cleanup=True)
        status, output = recovery.run_command(argv, timeout)
        if argv != ["dcv", "list-sessions"] or status != 0 or output not in {"", "\n"}:
            return status, output
        for session_id in (virtual_id, "console"):
            code, body = recovery.run_command(["dcv", "describe-session", session_id, "--json"], 6.0)
            if code == 0 or body.strip():
                return status, output
        code, endpoints = recovery.run_command(["dcv", "list-endpoints"], 6.0)
        if code != 0 or re.search(r"(?<![0-9])8443(?![0-9])", endpoints) is None:
            return status, output
        second_status, second_output = recovery.run_command(argv, timeout)
        if second_status == 0 and second_output == output:
            return 0, "There are no sessions available.\n"
        return status, output
    return run


def _recover_console(recovery, previous_recovery_sha, restore_virtual, resume_after_close):
    result = {"schema": "libfuturo.phase8.private-native-console-recovery.v1",
              "status": "blocked", "blocker": "recovery_unverified"}
    try:
        result["blocker"] = "runner_lock_unavailable"
        lock = Path("/run/libfuturo-phase8-guard/desktop-sdl.lock")
        parent_info = lock.parent.lstat()
        if (not stat.S_ISDIR(parent_info.st_mode) or parent_info.st_uid != 0
                or stat.S_IMODE(parent_info.st_mode) != 0o700):
            return result
        with os.fdopen(os.open(lock, os.O_RDONLY | os.O_NOFOLLOW), "rb") as control:
            info = os.fstat(control.fileno())
            if not stat.S_ISREG(info.st_mode) or info.st_uid != 0 or info.st_mode & 0o022:
                return result
            fcntl.flock(control, fcntl.LOCK_EX | fcntl.LOCK_NB)
            result["blocker"] = "recovery_journal_invalid"
            journals = []
            for prior in Path("/run").glob("libfuturo-phase8-root.*"):
                info = prior.lstat()
                if (not stat.S_ISDIR(info.st_mode) or info.st_uid != 0
                        or stat.S_IMODE(info.st_mode) != 0o700):
                    return result
                state_path = prior / "session-state.json"
                if os.path.lexists(state_path):
                    journals.append(state_path)
            if len(journals) != 1:
                return {**result, "blocker": "recovery_journal_count_invalid"}
            if not _matches_console_profile():
                return {**result, "blocker": "console_profile_changed"}
            state_path = journals[0]
            original_source = state_path.with_name("session-recovery.py")
            info = original_source.lstat()
            if (not stat.S_ISREG(info.st_mode) or info.st_uid != 0
                    or info.st_mode & 0o022 or info.st_size > 2000000
                    or hashlib.sha256(original_source.read_bytes()).hexdigest() != previous_recovery_sha):
                return result
            state = recovery._read_state(state_path)
            expected_phase = "create_dispatched" if restore_virtual else "created_intent"
            if resume_after_close:
                expected_phase = "virtual_close_dispatched"
            if (state["phase"] != expected_phase or state["action"] != "created"
                    or state["prior_console_id"] != "console" or state["dcv_type"] != "virtual"
                    or state["xdcv"] != "present" or not state["session_id"].startswith("lfp8-")
                    or any(state[key] for key in ("logind_session_id", "uid", "display", "remote", "was_locked"))):
                return result
            if restore_virtual:
                result["blocker"] = "inventory_still_unverified"
                live = recovery._dcv_list(recovery.run_command, recovery._deadline())
                if (len(live) != 1 or live[0]["id"] != state["session_id"]
                        or live[0]["type"] != "virtual" or live[0]["owner"] != "ubuntu"
                        or live[0]["connections"] != 0):
                    return result
            result["blocker"] = "console_restore_unverified"
            control_runner = recovery.run_command
            if resume_after_close:
                control_runner = _corroborated_inventory_runner(recovery, state["session_id"])
                live = recovery._dcv_list(control_runner, recovery._deadline())
                if live:
                    return {**result, "blocker": "inventory_still_unverified"}
            if not recovery.cleanup(str(state_path), run=control_runner) or not _canonical_console_idle(recovery):
                return result
            result["blocker"] = "recovery_scratch_cleanup_failed"
            shutil.rmtree(state_path.parent)
            return {**result, "status": "restored", "blocker": "none"}
    except (OSError, ValueError, KeyError, configparser.Error, recovery.RecoveryFailure):
        return result


def _diagnose_console_recovery(recovery, previous_recovery_sha):
    result = {"schema": "libfuturo.phase8.private-native-console-diagnostic.v1",
              "directory": "unknown", "journal": "unknown", "source": "unknown",
              "phase": "unknown", "identity": "unknown", "inventory": "unknown",
              "inventory_detail": "unknown", "display": "unknown", "clients": "unknown",
              "graphical": "unknown"}
    safe_journals = []
    result["directory"] = "trusted"
    for prior in Path("/run").glob("libfuturo-phase8-root.*"):
        try:
            info = prior.lstat()
            if (not stat.S_ISDIR(info.st_mode) or info.st_uid != 0
                    or stat.S_IMODE(info.st_mode) != 0o700):
                result["directory"] = "untrusted"
                continue
            state_path = prior / "session-state.json"
            if os.path.lexists(state_path):
                safe_journals.append(state_path)
        except OSError:
            result["directory"] = "untrusted"
    result["journal"] = "one" if len(safe_journals) == 1 else (
        "multiple" if safe_journals else "absent"
    )
    state = None
    if len(safe_journals) == 1:
        path = safe_journals[0]
        try:
            source = path.with_name("session-recovery.py")
            info = source.lstat()
            if (stat.S_ISREG(info.st_mode) and info.st_uid == 0
                    and not info.st_mode & 0o022 and info.st_size <= 2000000):
                result["source"] = ("match" if hashlib.sha256(source.read_bytes()).hexdigest()
                                    == previous_recovery_sha else "different")
        except OSError:
            pass
        try:
            state = recovery._read_state(path)
            result["phase"] = state["phase"]
            result["identity"] = "match" if (
                state["action"] == "created" and state["prior_console_id"] == "console"
                and state["dcv_type"] == "virtual" and state["xdcv"] == "present"
                and state["session_id"].startswith("lfp8-")
            ) else "different"
        except recovery.RecoveryFailure:
            result["journal"] = "invalid"
    try:
        live = recovery._dcv_list(recovery.run_command, recovery._deadline())
        result["inventory"] = "empty" if not live else "other"
        if len(live) == 1:
            session = live[0]
            result["display"] = "present" if session["display"] else "absent"
            result["clients"] = "present" if session["connections"] else "none"
            if session["id"] == "console" and session["type"] == "console":
                result["inventory"] = "console"
            elif state is not None and session["id"] == state["session_id"] and session["type"] == "virtual":
                result["inventory"] = "journal_virtual"
    except recovery.RecoveryFailure as error:
        result["inventory"] = "invalid"
        if error.detail in recovery.DCV_INVENTORY_DIAGNOSTIC_DETAILS:
            result["inventory_detail"] = error.detail
    try:
        sessions = recovery._logind_sessions(
            recovery._load_unlock_module(), recovery._loginctl_runner(recovery.run_command),
            recovery._deadline(),
        )
        result["graphical"] = "none" if not sessions else ("one" if len(sessions) == 1 else "multiple")
    except Exception:
        pass
    return result


def _desktop_process_state(recovery, display):
    """Check only fixed desktop process types bound to this user's X display."""
    result = {"desktop": "unknown", "bus_socket": "unknown", "login": "unknown"}
    if not recovery.DISPLAY_RE.fullmatch(display):
        return result
    import pwd
    uid = pwd.getpwnam("ubuntu").pw_uid
    bus = Path(f"/run/user/{uid}/bus")
    try:
        info = bus.lstat()
        result["bus_socket"] = "present" if info.st_uid == uid and stat.S_ISSOCK(info.st_mode) else "different"
    except FileNotFoundError:
        result["bus_socket"] = "absent"
    names = {"gnome-shell", "gnome-session-b", "xfce4-session", "plasmashell", "mate-session"}
    result["desktop"] = "absent"
    for path in Path("/proc").iterdir():
        if not path.name.isdecimal():
            continue
        try:
            if path.stat().st_uid != uid:
                continue
            if (path / "comm").read_text(encoding="utf-8").strip() not in names:
                continue
            with open(path / "environ", "rb") as process_environment:
                variables = process_environment.read(65537)
            if len(variables) <= 65536 and ("DISPLAY=" + display).encode() in variables.split(b"\0"):
                result["desktop"] = "matching_x11"
                break
        except (OSError, UnicodeError):
            continue

    unlock = recovery._load_unlock_module()
    deadline = recovery._deadline()
    login_run = recovery._loginctl_runner(recovery.run_command)
    status, listing = login_run(["list-sessions", "--no-legend"], 5.0)
    if status != 0:
        return result
    matching_display = []
    for line in listing.splitlines():
        fields = line.split()
        if not fields or not recovery.SESSION_ID_RE.fullmatch(fields[0]):
            continue
        session = unlock.read_session(fields[0], login_run, deadline)
        if session.name == "ubuntu" and session.display == display:
            matching_display.append(session)
    if len(matching_display) != 1:
        result["login"] = "multiple" if matching_display else "absent"
        return result
    session = matching_display[0]
    if session.session_type != "x11":
        result["login"] = "different_type"
    elif session.session_class != "user":
        result["login"] = "different_class"
    elif session.active != "yes" or session.state != "active":
        result["login"] = "inactive"
    else:
        result["login"] = "matching_active"
    return result


def _verified_desktop_bus(uid, display, runtime):
    """Read the bus address from a compositor on this exact display."""
    addresses = set()
    for process in Path("/proc").iterdir():
        if not process.name.isdecimal():
            continue
        try:
            if process.stat().st_uid != uid:
                continue
            if (process / "comm").read_text(encoding="utf-8").strip() != "gnome-shell":
                continue
            with (process / "environ").open("rb") as stream:
                content = stream.read(65537)
            entries = content.split(b"\0")
            if len(content) > 65536 or ("DISPLAY=" + display).encode() not in entries:
                continue
            for entry in entries:
                if entry.startswith(b"DBUS_SESSION_BUS_ADDRESS="):
                    addresses.add(entry.split(b"=", 1)[1].decode("ascii"))
        except (OSError, UnicodeError):
            continue
    if not addresses:
        addresses.add(f"unix:path={runtime / 'bus'}")
    if len(addresses) != 1:
        raise BundleGateFailure("bundle_desktop_bus_unverified")
    address = next(iter(addresses))
    match = re.fullmatch(
        r"unix:(path|abstract)=([A-Za-z0-9/_.-]{1,103})(?:,guid=[0-9a-f]{32})?", address,
    )
    if match is None:
        raise BundleGateFailure("bundle_desktop_bus_unverified")
    namespace, name = match.groups()
    path = Path(name)
    if not path.is_absolute() or ".." in path.parts:
        raise BundleGateFailure("bundle_desktop_bus_unverified")
    if namespace == "path":
        info = path.lstat()
        if not stat.S_ISSOCK(info.st_mode) or info.st_uid != uid:
            raise BundleGateFailure("bundle_desktop_bus_unverified")
    socket_name = name if namespace == "path" else "\0" + name
    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as connection:
        connection.settimeout(2)
        connection.connect(socket_name)
        credentials = connection.getsockopt(socket.SOL_SOCKET, socket.SO_PEERCRED, 12)
        _, owner_uid, _ = struct.unpack("3i", credentials)
        if owner_uid != uid:
            raise BundleGateFailure("bundle_desktop_bus_unverified")
    return address


class BundleGateFailure(Exception):
    """A fixed reason that prevents executing the prebuilt probe."""


def _managed_console(recovery):
    """Bind the one active GDM login to Xorg and GNOME without DCV streaming."""
    import pwd
    account = pwd.getpwnam("ubuntu")
    deadline = recovery._deadline()
    inventory = recovery._dcv_list(recovery.run_command, deadline)
    if (len(inventory) != 1 or inventory[0]["id"] != "console"
            or inventory[0]["type"] != "console" or inventory[0]["owner"] != account.pw_name
            or inventory[0]["connections"] != 0):
        raise BundleGateFailure("bundle_dcv_identity_unverified")

    call = recovery._loginctl_runner(recovery.run_command)
    rc, listing = call(["list-sessions", "--no-legend"], 5)
    if rc != 0:
        raise BundleGateFailure("bundle_desktop_identity_unverified")
    graphical = []
    ids = set()
    for line in listing.splitlines():
        fields = line.split()
        if not fields:
            continue
        key = fields[0]
        if not recovery.SESSION_ID_RE.fullmatch(key) or key in ids:
            raise BundleGateFailure("bundle_desktop_identity_unverified")
        ids.add(key)
        fields = ("Name", "User", "Type", "Class", "Active", "LockedHint", "Display",
                  "Service", "Seat", "VTNr", "Remote")
        rc, text = call(["show-session", key, *[arg for field in fields for arg in ("-p", field)]], 5)
        pairs = [line.split("=", 1) for line in text.splitlines() if "=" in line]
        props = dict(pairs)
        if rc != 0 or set(props) != set(fields) or len(pairs) != len(fields):
            raise BundleGateFailure("bundle_desktop_identity_unverified")
        if props["Type"] in {"x11", "wayland", "mir"} and props["Active"] == "yes":
            graphical.append((key, props))
    if len(graphical) != 1:
        raise BundleGateFailure("bundle_desktop_identity_unverified")
    key, session = graphical[0]
    if (session["Name"] != account.pw_name or session["User"] != str(account.pw_uid)
            or session["Type"] != "x11" or session["Class"] != "user"
            or session["Remote"] != "no" or session["Seat"] != "seat0"
            or session["Service"] not in {"gdm-autologin", "gdm-password"}
            or not re.fullmatch(r"[1-9][0-9]{0,2}", session["VTNr"])):
        raise BundleGateFailure("bundle_desktop_identity_unverified")
    if session["LockedHint"] == "yes":
        raise BundleGateFailure("bundle_screen_locked")
    if session["LockedHint"] != "no":
        raise BundleGateFailure("bundle_screen_not_confirmed_unlocked")

    composers = []
    x_servers = []
    expected_vt = ("vt" + session["VTNr"]).encode()
    for proc in Path("/proc").iterdir():
        if not proc.name.isdecimal():
            continue
        try:
            name = (proc / "comm").read_text(encoding="ascii").strip()
            if name == "gnome-shell" and proc.stat().st_uid == account.pw_uid:
                with (proc / "environ").open("rb") as stream:
                    raw = stream.read(65537)
                if len(raw) > 65536:
                    raise BundleGateFailure("bundle_desktop_identity_unverified")
                entries = dict(entry.split(b"=", 1) for entry in raw.split(b"\0") if b"=" in entry)
                display = os.fsdecode(entries.get(b"DISPLAY", b""))
                authority = os.fsdecode(entries.get(b"XAUTHORITY", b""))
                if recovery.DISPLAY_RE.fullmatch(display):
                    composers.append((proc.name, display, authority))
            elif name in {"Xorg", "Xdcv-console"}:
                executable = (proc / "exe").resolve(strict=True)
                if executable.name not in {"Xorg", "Xdcv-console"}:
                    continue
                with (proc / "cmdline").open("rb") as stream:
                    raw = stream.read(16385)
                args = raw.split(b"\0")
                if len(raw) <= 16384 and expected_vt in args and b"-auth" in args:
                    x_servers.append((proc.name, os.fsdecode(args[args.index(b"-auth") + 1])))
        except (OSError, UnicodeError, IndexError):
            continue
    if len(composers) != 1 or len(x_servers) != 1:
        raise BundleGateFailure("bundle_desktop_identity_unverified")
    shell_pid, display, authority = composers[0]
    xorg_pid, server_authority = x_servers[0]
    if (not authority or authority != server_authority
            or any(value and value != display for value in (session["Display"], inventory[0]["display"]))):
        raise BundleGateFailure("bundle_desktop_identity_unverified")
    return {"session": key, "vt": session["VTNr"], "display": display,
            "authority": authority, "shell_pid": shell_pid, "xorg_pid": xorg_pid}


def _run_bundled_probe(recovery, state, source_dir, bundle_dir, *, managed=False):
    import pwd
    account = pwd.getpwnam("ubuntu")
    if managed:
        if _managed_console(recovery) != state:
            raise BundleGateFailure("bundle_desktop_identity_unverified")
        session = state
    else:
        deadline = recovery._deadline()
        inventory = recovery._dcv_list(recovery.run_command, deadline)
        if len(inventory) != 1:
            raise BundleGateFailure("bundle_dcv_identity_unverified")
        session = inventory[0]
        if (session["id"] != state["session_id"] or session["owner"] != account.pw_name
                or session["type"] != "virtual" or session["connections"] != 0
                or session["display"] != state["display"]):
            raise BundleGateFailure("bundle_dcv_identity_unverified")
        identity = _desktop_process_state(recovery, session["display"])
        if identity != {"desktop": "matching_x11", "bus_socket": "present", "login": "absent"}:
            raise BundleGateFailure("bundle_desktop_identity_unverified")
    runtime = Path(f"/run/user/{account.pw_uid}")
    authority = Path(session["authority"])
    if not authority.is_absolute():
        raise BundleGateFailure("bundle_xauthority_invalid")
    try:
        resolved = authority.resolve(strict=True)
        if resolved != authority or not resolved.is_relative_to(runtime):
            raise BundleGateFailure("bundle_xauthority_location")
        info = resolved.lstat()
        if (not stat.S_ISREG(info.st_mode) or info.st_uid != account.pw_uid
                or stat.S_IMODE(info.st_mode) & 0o077):
            raise BundleGateFailure("bundle_xauthority_mode")
    except OSError:
        raise BundleGateFailure("bundle_xauthority_missing")

    if not managed and recovery._logind_sessions(
        recovery._load_unlock_module(), recovery._loginctl_runner(recovery.run_command), recovery._deadline(),
    ):
        raise BundleGateFailure("bundle_conflicting_logind")
    env = {
        "PATH": "/usr/bin:/bin", "LANG": "C.UTF-8", "HOME": account.pw_dir,
        "USER": account.pw_name, "LOGNAME": account.pw_name,
        "DISPLAY": session["display"], "XAUTHORITY": str(authority),
        "XDG_RUNTIME_DIR": str(runtime),
        "DBUS_SESSION_BUS_ADDRESS": _verified_desktop_bus(account.pw_uid, session["display"], runtime),
        "XDG_SESSION_TYPE": "x11", "XDG_CURRENT_DESKTOP": "ubuntu:GNOME",
    }
    as_user = ["/usr/sbin/runuser", "-u", account.pw_name, "--", "/usr/bin/env", "-i"]

    def user_call(argv, timeout):
        command = [*as_user, *(f"{key}={value}" for key, value in env.items()), *argv]
        with subprocess.Popen(command, start_new_session=True, stdin=subprocess.DEVNULL,
                              stdout=subprocess.PIPE, stderr=subprocess.DEVNULL) as child:
            try:
                stdout, _ = child.communicate(timeout=timeout)
            except (InterruptedError, subprocess.TimeoutExpired):
                try:
                    os.killpg(child.pid, signal.SIGTERM)
                except ProcessLookupError:
                    pass
                try:
                    child.communicate(timeout=15)
                except subprocess.TimeoutExpired:
                    try:
                        os.killpg(child.pid, signal.SIGKILL)
                    except ProcessLookupError:
                        pass
                    child.communicate(timeout=5)
                raise
            return subprocess.CompletedProcess(command, child.returncode, stdout)

    if managed:
        # The active local GDM login is the authoritative lock-state source.
        # Verify that Xauthority works and the live bus responds before running the probe.
        x11 = user_call(
            ["/usr/bin/python3", "-B", "-c",
             "import ctypes as c;x=c.CDLL('libX11.so.6');x.XOpenDisplay.restype=c.c_void_p;"
             "x.XCloseDisplay.argtypes=[c.c_void_p];d=x.XOpenDisplay(None);"
             "raise SystemExit(x.XCloseDisplay(d) if d else 1)"], 6,
        )
        if x11.returncode != 0:
            raise BundleGateFailure("bundle_xauthority_invalid")
        bus = user_call(
            ["/usr/bin/gdbus", "call", "--session", "--dest", "org.freedesktop.DBus",
             "--object-path", "/org/freedesktop/DBus", "--method", "org.freedesktop.DBus.ListNames"], 6,
        )
        if bus.returncode != 0 or _managed_console(recovery) != state:
            raise BundleGateFailure("bundle_desktop_identity_unverified")
    else:
        screen = user_call(
            ["/usr/bin/gdbus", "call", "--session", "--dest", "org.gnome.ScreenSaver",
             "--object-path", "/org/gnome/ScreenSaver", "--method", "org.gnome.ScreenSaver.GetActive"], 6,
        )
        if screen.returncode != 0:
            raise BundleGateFailure("bundle_screen_api_unavailable")
        if screen.stdout.strip() == b"(true,)":
            raise BundleGateFailure("bundle_screen_locked")
        if screen.stdout.strip() != b"(false,)":
            raise BundleGateFailure("bundle_screen_not_confirmed_unlocked")
        if recovery._dcv_list(recovery.run_command, recovery._deadline()) != inventory:
            raise BundleGateFailure("bundle_dcv_identity_changed")

    with tempfile.TemporaryDirectory(prefix="libfuturo-phase8-bundle-runtime-") as scratch:
        os.chown(scratch, account.pw_uid, account.pw_gid)
        env.update(
            LF_PHASE8_INNER="1", LF_PHASE8_TMP=scratch, LF_PHASE8_OS="Ubuntu 24.04",
            LF_PHASE8_SESSION_TYPE="x11", LF_PHASE8_SESSION_ACTION="reused" if managed else "created",
            LF_PHASE8_DCV_TYPE="console" if managed else "virtual",
            LF_PHASE8_XDCV="not_required" if managed else "present",
            LF_PHASE8_PREBUILT_BUNDLE=str(bundle_dir),
        )
        child = user_call(
            ["/usr/bin/timeout", "--foreground", "--signal=TERM", "--kill-after=8", "130",
             "/usr/bin/bash", str(source_dir / "run-guest.sh")], 145,
        )
        if child.returncode in {0, 20, 21, 22} and len(child.stdout) <= 16384:
            guest = json.loads(child.stdout, object_pairs_hook=recovery._unique_object)
            return child.returncode, guest
    raise BundleGateFailure("bundle_runner_result_invalid")


def _observe_live_startup(recovery, bundle_dir=None):
    result = {"schema": "libfuturo.phase8.private-native-live-startup.v1",
              "stage": "readiness", "blocker": "observation_unavailable",
              "desktop": "unknown", "bus_socket": "unknown", "login": "unknown", "console": "unknown"}
    def finish():
        if bundle_dir is None:
            return result
        guest = result.get("guest")
        return {
            "schema": "libfuturo.phase8.private-native-guest.v1",
            "blocker": ("none" if guest is not None
                        else result.get("bundle_blocker", "runner_result_unavailable")),
            "console": result["console"],
            "runner_exit": result.get("runner_exit"),
            "guest": guest,
        }

    try:
        lock = Path("/run/libfuturo-phase8-guard/desktop-sdl.lock")
        parent_info = lock.parent.lstat()
        if (not stat.S_ISDIR(parent_info.st_mode) or parent_info.st_uid != 0
                or stat.S_IMODE(parent_info.st_mode) != 0o700):
            return result
        with os.fdopen(os.open(lock, os.O_RDONLY | os.O_NOFOLLOW), "rb") as control:
            info = os.fstat(control.fileno())
            if not stat.S_ISREG(info.st_mode) or info.st_uid != 0 or info.st_mode & 0o022:
                return finish()
            fcntl.flock(control, fcntl.LOCK_EX | fcntl.LOCK_NB)
            if not _matches_console_profile() or not _canonical_console_idle(recovery):
                return finish()
            status, version = recovery.run_command(
                ["dpkg-query", "-W", "-f=${Version}", "nice-xdcv"], 8.0,
            )
            if status != 0 or version.strip() != "2026.0.715-1":
                return finish()
            signals = (signal.SIGTERM, signal.SIGINT, signal.SIGHUP)

            def interrupt(_signum, _frame):
                raise InterruptedError("startup observation interrupted")

            scratch = Path(tempfile.mkdtemp(prefix="libfuturo-phase8-root.", dir="/run"))
            state_file = scratch / "session-state.json"
            original = Path(recovery.__file__)
            shutil.copyfile(original, scratch / "session-recovery.py")
            try:
                for number in signals:
                    signal.signal(number, interrupt)
                result["stage"] = "prepare"
                try:
                    recovery.prepare(str(state_file), replace_idle_console=True)
                    result["blocker"] = "none"
                except recovery.RecoveryFailure as error:
                    if error.blocker in {"desktop_session_start_timeout", "desktop_session_ambiguous",
                                         "desktop_session_not_accepted", "dcv_virtual_start_timeout"}:
                        result["blocker"] = error.blocker
                if state_file.exists():
                    state = recovery._read_state(state_file)
                    if state["display"]:
                        result.update(_desktop_process_state(recovery, state["display"]))
                        result["stage"] = "observed"
                    if (bundle_dir is not None and state["phase"] == "created"
                            and state["prior_console_id"] == "console" and not state["logind_session_id"]
                            and result["blocker"] == "desktop_session_start_timeout"):
                        try:
                            result["runner_exit"], result["guest"] = _run_bundled_probe(
                                recovery, state, Path(recovery.__file__).parent, bundle_dir,
                            )
                        except BundleGateFailure as error:
                            result["bundle_blocker"] = str(error)
                        except (OSError, ValueError, subprocess.SubprocessError):
                            result["bundle_blocker"] = "bundle_child_execution_failed"
            finally:
                for number in signals:
                    signal.signal(number, signal.SIG_IGN)
                if state_file.exists():
                    recovery.cleanup(str(state_file))
                if _canonical_console_idle(recovery):
                    result["console"] = "verified"
                    shutil.rmtree(scratch)
                else:
                    result["console"] = "unverified"
    except Exception:
        if result["stage"] != "readiness" and result["console"] != "verified":
            result["console"] = "unverified"
    return finish()


def _run_managed_console(recovery, directory, bundle_dir):
    result = {"schema": "libfuturo.phase8.private-native-guest.v1",
              "blocker": "readiness_changed", "console": "unknown", "runner_exit": None, "guest": None}
    lock = Path("/run/libfuturo-phase8-guard/desktop-sdl.lock")
    try:
        parent = lock.parent.lstat()
        if not stat.S_ISDIR(parent.st_mode) or parent.st_uid != 0 or parent.st_mode & 0o077:
            return result
        with os.fdopen(os.open(lock, os.O_RDONLY | os.O_NOFOLLOW), "rb") as control:
            info = os.fstat(control.fileno())
            if not stat.S_ISREG(info.st_mode) or info.st_uid != 0 or info.st_mode & 0o022:
                return result
            fcntl.flock(control, fcntl.LOCK_EX | fcntl.LOCK_NB)
            state = _managed_console(recovery)

            def interrupt(_number, _frame):
                raise InterruptedError("managed-console probe interrupted")

            signals = (signal.SIGTERM, signal.SIGINT, signal.SIGHUP)
            for number in signals:
                signal.signal(number, interrupt)
            try:
                result["runner_exit"], result["guest"] = _run_bundled_probe(
                    recovery, state, directory, bundle_dir, managed=True,
                )
                result["blocker"] = "none"
            except BundleGateFailure as error:
                result["blocker"] = str(error)
            except (OSError, ValueError, subprocess.SubprocessError):
                result["blocker"] = "bundle_child_execution_failed"
            finally:
                for number in signals:
                    signal.signal(number, signal.SIG_IGN)
                result["console"] = "unverified"
                if _managed_console(recovery) == state:
                    result["console"] = "verified"
    except BundleGateFailure as error:
        if result["guest"] is None:
            result["blocker"] = str(error)
    except (OSError, ValueError, recovery.RecoveryFailure):
        pass
    return result


def run(sources, previous_recovery_sha=None, diagnose=False, restore_virtual=False,
        resume_after_close=False, observe_startup=False, bundle=None, managed_console=False):
    result = {"schema": "libfuturo.phase8.private-native-guest.v1",
              "blocker": "readiness_changed", "console": "unknown",
              "runner_exit": None, "guest": None}
    os.environ["PATH"] = "/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
    sys.dont_write_bytecode = True
    with tempfile.TemporaryDirectory(prefix="libfuturo-phase8-native-payload-", dir="/run") as raw:
        directory = Path(raw)
        for name, data in sources.items():
            (directory / name).write_bytes(base64.b64decode(data, validate=True))
        recovery = _load_recovery(directory / "session-recovery.py")
        if bundle is not None:
            bundle_dir = directory / "bundle"
            bundle_dir.mkdir(mode=0o755)
            for name, data in bundle.items():
                target = bundle_dir / name
                target.parent.mkdir(parents=True, exist_ok=True)
                target.write_bytes(base64.b64decode(data, validate=True))
                target.chmod(0o555 if name == "bin/ubuntu_desktop_probe" else 0o444)
            for name in sources:
                (directory / name).chmod(0o444)
            for parent, _, _ in os.walk(bundle_dir):
                Path(parent).chmod(0o755)
            directory.chmod(0o755)
            if managed_console:
                return _run_managed_console(recovery, directory, bundle_dir)
            return _observe_live_startup(recovery, bundle_dir)
        if observe_startup:
            return _observe_live_startup(recovery)
        if diagnose:
            return _diagnose_console_recovery(recovery, previous_recovery_sha)
        if previous_recovery_sha is not None:
            return _recover_console(recovery, previous_recovery_sha, restore_virtual, resume_after_close)
        try:
            if not _matches_console_profile() or not _canonical_console_idle(recovery):
                return result
            status, version = recovery.run_command(
                ["dpkg-query", "-W", "-f=${Version}", "nice-xdcv"], 8.0,
            )
            if status != 0 or version.strip() != "2026.0.715-1":
                return result
        except (OSError, ValueError, KeyError, configparser.Error, recovery.RecoveryFailure):
            return result

        result["blocker"] = "runner_result_unavailable"
        environment = {
            "PATH": os.environ["PATH"], "LANG": "C.UTF-8",
            "LF_PHASE8_REPLACE_IDLE_CONSOLE": "1",
        }
        try:
            process = subprocess.run(
                ["/usr/bin/bash", str(directory / "run-guest.sh")],
                stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                stderr=subprocess.DEVNULL, env=environment, timeout=950, check=False,
            )
            if len(process.stdout) <= 16384 and process.returncode in {0, 20, 21, 22}:
                guest = json.loads(process.stdout, object_pairs_hook=recovery._unique_object)
                result.update(guest=guest, runner_exit=process.returncode, blocker="none")
        except (OSError, ValueError, subprocess.SubprocessError):
            pass
        try:
            result["console"] = "verified" if _canonical_console_idle(recovery) else "unverified"
        except (OSError, ValueError, recovery.RecoveryFailure):
            result["console"] = "unverified"
        return result

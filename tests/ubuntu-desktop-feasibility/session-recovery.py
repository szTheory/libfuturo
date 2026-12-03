#!/usr/bin/env python3
"""Fail-closed DCV/logind session setup and cleanup for Phase 8 attempt 3."""

from __future__ import annotations

import argparse
import importlib.util
import json
import os
from pathlib import Path
import re
import secrets
import shutil
import signal
import stat
import subprocess
import sys
import time
from typing import Any, Callable
import unittest.mock


STATE_SCHEMA = "libfuturo.phase8.session-recovery-state.v1"
RESULT_SCHEMA = "libfuturo.phase8.session-recovery.v1"
MAX_CONTROL_OUTPUT_BYTES = 64 * 1024
SESSION_ID_RE = re.compile(r"^[A-Za-z0-9_-]{1,64}$")
DISPLAY_RE = re.compile(r"^:[0-9]+(?:\.[0-9]+)?$")
LIST_RE = re.compile(
    r"^Session: ([A-Za-z0-9_-]{1,64}) \(owner:([^\s()]{1,64}) "
    r"type:(console|virtual) name:'([^'\r\n]{0,256})'\)$"
)
STATE_KEYS = {
    "schema", "phase", "action", "session_id", "dcv_type", "logind_session_id",
    "uid", "display", "remote", "was_locked", "xdcv", "prior_console_id",
}
PHASES = {
    "reuse_intent", "created_intent", "create_dispatched", "created",
    "prepared", "cleanup_blocked",
}
RUNNER = Callable[[list[str], float], tuple[int, str]]


class RecoveryFailure(Exception):
    def __init__(self, blocker: str, *, cleanup: bool = False) -> None:
        super().__init__(blocker)
        self.blocker = blocker
        self.cleanup = cleanup


def run_command(argv: list[str], timeout: float) -> tuple[int, str]:
    try:
        result = subprocess.run(
            argv, check=False, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
            text=True, timeout=timeout,
        )
    except (OSError, subprocess.SubprocessError, UnicodeError):
        raise RecoveryFailure("session_control_unavailable") from None
    if len(result.stdout.encode("utf-8")) > MAX_CONTROL_OUTPUT_BYTES:
        raise RecoveryFailure("session_control_output_too_large")
    return result.returncode, result.stdout


def _unique_object(pairs: list[tuple[str, Any]]) -> dict[str, Any]:
    result: dict[str, Any] = {}
    for key, value in pairs:
        if key in result:
            raise ValueError("duplicate JSON key")
        result[key] = value
    return result


def _safe_state_path(path_text: str, owner_uid: int) -> Path:
    path = Path(path_text)
    if not path.is_absolute() or path.name in {"", ".", ".."}:
        raise RecoveryFailure("session_state_path_invalid")
    parent = path.parent
    try:
        parent_info = os.lstat(parent)
    except OSError:
        raise RecoveryFailure("session_state_path_invalid") from None
    if (not stat.S_ISDIR(parent_info.st_mode) or stat.S_ISLNK(parent_info.st_mode)
            or parent_info.st_uid != owner_uid or stat.S_IMODE(parent_info.st_mode) != 0o700):
        raise RecoveryFailure("session_state_path_invalid")
    return path


def _write_state(path: Path, value: dict[str, Any], *, create: bool = False,
                 owner_uid: int = 0) -> None:
    if set(value) != STATE_KEYS or value.get("schema") != STATE_SCHEMA:
        raise RecoveryFailure("session_state_record_invalid", cleanup=True)
    if value.get("phase") not in PHASES or value.get("action") not in {"created", "reused"}:
        raise RecoveryFailure("session_state_record_invalid", cleanup=True)
    temporary = path.with_name(f".{path.name}.{secrets.token_hex(8)}.tmp")
    flags = os.O_WRONLY | os.O_CREAT | os.O_EXCL | getattr(os, "O_NOFOLLOW", 0)
    fd = -1
    try:
        if create:
            fd = os.open(path, flags, 0o600)
            os.fchmod(fd, 0o600)
            if os.fstat(fd).st_uid != owner_uid:
                raise OSError("state owner mismatch")
            with os.fdopen(fd, "wb") as stream:
                fd = -1
                stream.write(json.dumps(value, sort_keys=True, separators=(",", ":")).encode() + b"\n")
                stream.flush()
                os.fsync(stream.fileno())
        else:
            current = _read_state(path, owner_uid=owner_uid)
            if current.get("session_id") != value.get("session_id"):
                raise OSError("state identity changed")
            fd = os.open(temporary, flags, 0o600)
            os.fchmod(fd, 0o600)
            if os.fstat(fd).st_uid != owner_uid:
                raise OSError("state owner mismatch")
            with os.fdopen(fd, "wb") as stream:
                fd = -1
                stream.write(json.dumps(value, sort_keys=True, separators=(",", ":")).encode() + b"\n")
                stream.flush()
                os.fsync(stream.fileno())
            os.replace(temporary, path)
        directory_fd = os.open(path.parent, os.O_RDONLY | getattr(os, "O_DIRECTORY", 0))
        try:
            os.fsync(directory_fd)
        finally:
            os.close(directory_fd)
    except (OSError, ValueError):
        raise RecoveryFailure("session_state_record_failed", cleanup=True) from None
    finally:
        if fd >= 0:
            os.close(fd)
        try:
            temporary.unlink()
        except FileNotFoundError:
            pass
        except OSError:
            pass


def _read_state(path: Path, *, owner_uid: int = 0) -> dict[str, Any]:
    try:
        info = os.lstat(path)
        if (not stat.S_ISREG(info.st_mode) or stat.S_ISLNK(info.st_mode)
                or info.st_uid != owner_uid or stat.S_IMODE(info.st_mode) != 0o600):
            raise ValueError()
        value = json.loads(path.read_text(encoding="utf-8"), object_pairs_hook=_unique_object)
    except (OSError, ValueError, json.JSONDecodeError):
        raise RecoveryFailure("session_state_record_invalid", cleanup=True) from None
    if (not isinstance(value, dict) or set(value) != STATE_KEYS
            or value.get("schema") != STATE_SCHEMA or value.get("phase") not in PHASES
            or value.get("action") not in {"created", "reused"}
            or not isinstance(value.get("session_id"), str)
            or not SESSION_ID_RE.fullmatch(value["session_id"])
            or value.get("dcv_type") not in {"console", "virtual", "unknown"}
            or not isinstance(value.get("logind_session_id"), str)
            or (value["logind_session_id"] and not SESSION_ID_RE.fullmatch(value["logind_session_id"]))
            or not isinstance(value.get("uid"), str)
            or (value["uid"] and not value["uid"].isdecimal())
            or not isinstance(value.get("display"), str)
            or (value["display"] and not DISPLAY_RE.fullmatch(value["display"]))
            or value.get("remote") not in {"yes", "no", ""}
            or type(value.get("was_locked")) is not bool
            or value.get("xdcv") not in {"present", "missing", "unknown", "not_required"}
            or not isinstance(value.get("prior_console_id"), str)
            or (value["prior_console_id"] and not SESSION_ID_RE.fullmatch(value["prior_console_id"]))):
        raise RecoveryFailure("session_state_record_invalid", cleanup=True)
    return value


def _initial_state(*, action: str, session_id: str, dcv_type: str,
                   xdcv: str, prior_console_id: str = "") -> dict[str, Any]:
    return {
        "schema": STATE_SCHEMA,
        "phase": "created_intent" if action == "created" else "reuse_intent",
        "action": action,
        "session_id": session_id,
        "dcv_type": dcv_type,
        "logind_session_id": "",
        "uid": "",
        "display": "",
        "remote": "",
        "was_locked": False,
        "xdcv": xdcv,
        "prior_console_id": prior_console_id,
    }


def _load_unlock_module():
    source = Path(__file__).with_name("session-unlock.py")
    if not source.is_file() or source.is_symlink():
        raise RecoveryFailure("session_gate_unavailable")
    spec = importlib.util.spec_from_file_location("libfuturo_phase8_session_unlock", source)
    if spec is None or spec.loader is None:
        raise RecoveryFailure("session_gate_unavailable")
    module = importlib.util.module_from_spec(spec)
    sys.modules[spec.name] = module
    try:
        spec.loader.exec_module(module)
    except Exception:
        sys.modules.pop(spec.name, None)
        raise RecoveryFailure("session_gate_unavailable") from None
    return module


def _deadline(now: Callable[[], float] = time.monotonic) -> float:
    return now() + 45.0


def _dcv_list(run: RUNNER, deadline: float,
              now: Callable[[], float] = time.monotonic) -> list[dict[str, Any]]:
    remaining = deadline - now()
    if remaining <= 0:
        raise RecoveryFailure("dcv_inventory_timeout")
    rc, output = run(["dcv", "list-sessions"], min(8.0, remaining))
    if rc != 0:
        raise RecoveryFailure("dcv_inventory_unavailable")
    if len(output.encode("utf-8")) > MAX_CONTROL_OUTPUT_BYTES:
        raise RecoveryFailure("dcv_inventory_too_large")
    if output == "":
        return []
    lines = output.splitlines()
    if not lines or any(not line for line in lines):
        raise RecoveryFailure("dcv_inventory_invalid")
    entries: list[dict[str, str]] = []
    seen: set[str] = set()
    for line in lines:
        match = LIST_RE.fullmatch(line)
        if match is None:
            raise RecoveryFailure("dcv_inventory_invalid")
        session_id, owner, session_type, name = match.groups()
        if session_id in seen:
            raise RecoveryFailure("dcv_inventory_invalid")
        seen.add(session_id)
        entries.append({"id": session_id, "owner": owner, "type": session_type, "name": name})
    described: list[dict[str, Any]] = []
    for listed in entries:
        remaining = deadline - now()
        if remaining <= 0:
            raise RecoveryFailure("dcv_inventory_timeout")
        rc, raw = run(["dcv", "describe-session", listed["id"], "--json"], min(8.0, remaining))
        if rc != 0:
            raise RecoveryFailure("dcv_inventory_unavailable")
        if len(raw.encode("utf-8")) > 16 * 1024:
            raise RecoveryFailure("dcv_inventory_invalid")
        try:
            value = json.loads(raw, object_pairs_hook=_unique_object)
        except (ValueError, TypeError):
            raise RecoveryFailure("dcv_inventory_invalid") from None
        if (not isinstance(value, dict)
                or value.get("id") != listed["id"]
                or not isinstance(value.get("owner"), str)
                or value.get("owner") != listed["owner"]
                or value.get("type") not in {"console", "virtual"}
                or value.get("type") != listed["type"]
                or type(value.get("num-of-connections")) is not int
                or value["num-of-connections"] < 0):
            raise RecoveryFailure("dcv_inventory_invalid")
        display = value.get("x11-display", "")
        if display and (not isinstance(display, str) or not DISPLAY_RE.fullmatch(display)):
            raise RecoveryFailure("dcv_inventory_invalid")
        authority = value.get("x11-authority", "")
        if authority and not isinstance(authority, str):
            raise RecoveryFailure("dcv_inventory_invalid")
        described.append({
            "id": listed["id"], "owner": value["owner"], "type": value["type"],
            "connections": value["num-of-connections"], "display": display,
            "authority": authority,
        })
    return described


def _logind_sessions(unlock: Any, run: RUNNER, deadline: float) -> list[Any]:
    return unlock.active_graphical_sessions(run, deadline)


def _target_session(sessions: list[Any]) -> Any:
    if not sessions:
        raise RecoveryFailure("desktop_session_missing")
    if len(sessions) != 1:
        raise RecoveryFailure("desktop_session_ambiguous")
    session = sessions[0]
    if (session.name != "ubuntu" or not session.uid.isdecimal()
            or session.session_type != "x11" or session.remote != "yes"
            or not DISPLAY_RE.fullmatch(session.display)):
        raise RecoveryFailure("desktop_session_not_accepted")
    if session.locked not in {"yes", "no"}:
        raise RecoveryFailure("desktop_session_lock_state_unknown")
    return session


def _check_no_clients(sessions: list[dict[str, Any]]) -> None:
    if any(item["connections"] > 0 for item in sessions):
        raise RecoveryFailure("dcv_client_connected")


def _require_single_matching_dcv(session: Any, dcv_sessions: list[dict[str, Any]]) -> dict[str, Any]:
    if len(dcv_sessions) != 1:
        raise RecoveryFailure("dcv_session_ambiguous")
    item = dcv_sessions[0]
    if (item["owner"] != "ubuntu" or item["type"] not in {"console", "virtual"}
            or item["display"] != session.display):
        raise RecoveryFailure("dcv_session_not_accepted")
    if item["connections"] != 0:
        raise RecoveryFailure("dcv_client_connected")
    return item


def _xdcv_status(run: RUNNER, which: Callable[[str], str | None]) -> str:
    try:
        rc, output = run(["dpkg-query", "-W", "-f=${Status}", "nice-xdcv"], 5.0)
    except RecoveryFailure:
        return "unknown"
    status = output.strip()
    if rc == 0 and status == "install ok installed":
        try:
            return "present" if which("Xdcv") is not None else "missing"
        except Exception:
            return "unknown"
    if status == "unknown ok not-installed":
        return "missing"
    return "unknown"


def _inventory_matches(before: list[dict[str, Any]], after: list[dict[str, Any]]) -> bool:
    return before == after


def _write_result(action: str, dcv_type: str, xdcv: str) -> None:
    print(json.dumps({
        "schema": RESULT_SCHEMA,
        "action": action,
        "type": dcv_type,
        "xdcv": xdcv,
    }, sort_keys=True, separators=(",", ":")))


def prepare(state_path_text: str, run: RUNNER = run_command,
            which: Callable[[str], str | None] = shutil.which,
            sleeper: Callable[[float], None] = time.sleep,
            clock: Callable[[], float] = time.monotonic,
            *, test_owner_uid: int | None = None) -> dict[str, Any]:
    if os.geteuid() != 0 and test_owner_uid is None:
        raise RecoveryFailure("session_recovery_requires_root")
    owner_uid = 0 if test_owner_uid is None else test_owner_uid
    state_path = _safe_state_path(state_path_text, owner_uid)
    if os.path.lexists(state_path):
        raise RecoveryFailure("session_state_already_exists")
    unlock = _load_unlock_module()
    deadline = _deadline(clock)
    dcv_sessions = _dcv_list(run, deadline, clock)
    _check_no_clients(dcv_sessions)
    active = _logind_sessions(unlock, run, deadline)
    if active:
        session = _target_session(active)
        dcv = _require_single_matching_dcv(session, dcv_sessions)
        if session.locked not in {"yes", "no"}:
            raise RecoveryFailure("desktop_session_lock_state_unknown")
        state = _initial_state(
            action="reused", session_id=dcv["id"], dcv_type=dcv["type"],
            xdcv="not_required" if dcv["type"] == "console" else "present",
        )
        state.update({
            "logind_session_id": session.session_id,
            "uid": session.uid,
            "display": session.display,
            "remote": session.remote,
            "was_locked": session.locked == "yes",
        })
        _write_state(state_path, state, create=True, owner_uid=owner_uid)
        try:
            unlocked = unlock.ensure_unlocked(run)
            if (unlocked.get("session_id") != session.session_id
                    or unlocked.get("display") != session.display):
                raise RecoveryFailure("desktop_session_changed")
            state["phase"] = "prepared"
            _write_state(state_path, state, owner_uid=owner_uid)
        except RecoveryFailure:
            raise
        except Exception:
            raise RecoveryFailure("desktop_session_unlock_failed") from None
        return {"action": "reused", "type": dcv["type"], "xdcv": state["xdcv"]}

    if len(dcv_sessions) > 1:
        raise RecoveryFailure("dcv_session_ambiguous")
    prior_console = ""
    if dcv_sessions:
        console = dcv_sessions[0]
        if console["owner"] != "ubuntu" or console["type"] != "console":
            raise RecoveryFailure("dcv_session_not_accepted")
        prior_console = console["id"]

    # Xdcv is optional for a server installation, but required for the
    # virtual-session path. Check package and executable before closing even
    # the one console session that is eligible for disposal.
    xdcv = _xdcv_status(run, which)
    if xdcv != "present":
        raise RecoveryFailure(
            "virtual_session_support_unavailable" if xdcv == "missing"
            else "virtual_session_support_unknown",
        )

    session_id = f"lfp8-{secrets.token_hex(16)}"
    if not SESSION_ID_RE.fullmatch(session_id) or any(item["id"] == session_id for item in dcv_sessions):
        raise RecoveryFailure("dcv_session_id_unavailable")
    state = _initial_state(
        action="created", session_id=session_id, dcv_type="virtual",
        xdcv=xdcv, prior_console_id=prior_console,
    )
    _write_state(state_path, state, create=True, owner_uid=owner_uid)

    if prior_console:
        # Reconfirm the full inventory and the lack of a login session directly
        # before closing the pre-existing console.
        current = _dcv_list(run, deadline, clock)
        current_active = _logind_sessions(unlock, run, deadline)
        if current_active or not _inventory_matches(dcv_sessions, current):
            raise RecoveryFailure("dcv_console_state_changed")
        console = current[0]
        if (console["id"] != prior_console or console["owner"] != "ubuntu"
                or console["type"] != "console" or console["connections"] != 0):
            raise RecoveryFailure("dcv_console_state_changed")
        remaining = deadline - clock()
        if remaining <= 0:
            raise RecoveryFailure("dcv_console_close_timeout")
        rc, _ = run(["dcv", "close-session", prior_console], min(10.0, remaining))
        after = _dcv_list(run, deadline, clock)
        if any(item["id"] == prior_console for item in after) or after:
            raise RecoveryFailure("dcv_console_close_failed")
        if _logind_sessions(unlock, run, deadline):
            raise RecoveryFailure("desktop_session_changed")
        # A nonzero close result is acceptable only when exact readback proves
        # the expected console is gone and the complete inventory is empty.
        del rc

    # Recheck the full DCV and logind inventories immediately before the
    # virtual create request, including after an eligible console disposal.
    before_create = _dcv_list(run, deadline, clock)
    if before_create:
        raise RecoveryFailure("dcv_session_state_changed")
    if _logind_sessions(unlock, run, deadline):
        raise RecoveryFailure("desktop_session_changed")
    state["phase"] = "created_intent"
    _write_state(state_path, state, owner_uid=owner_uid)
    remaining = deadline - clock()
    if remaining <= 0:
        raise RecoveryFailure("dcv_virtual_create_timeout")
    # Persist that the one create request is about to be issued. If the CLI
    # response or subsequent readback is ambiguous, cleanup keeps this record
    # instead of treating an empty immediate inventory as proof of no create.
    state["phase"] = "create_dispatched"
    _write_state(state_path, state, owner_uid=owner_uid)
    rc, _ = run([
        "dcv", "create-session", "--type", "virtual", "--owner", "ubuntu",
        "--user", "ubuntu", "--name", "libfuturo-phase8-attempt-3",
        "--max-concurrent-clients", "1", session_id,
    ], min(15.0, remaining))

    observed: dict[str, Any] | None = None
    while clock() < deadline:
        current = _dcv_list(run, deadline, clock)
        matches = [item for item in current if item["id"] == session_id]
        if matches:
            if len(matches) != 1 or len(current) != 1:
                raise RecoveryFailure("dcv_virtual_create_ambiguous")
            observed = matches[0]
            break
        if rc != 0:
            raise RecoveryFailure("dcv_virtual_create_failed")
        sleeper(0.25)
    if observed is None:
        raise RecoveryFailure("dcv_virtual_start_timeout")
    if (observed["owner"] != "ubuntu" or observed["type"] != "virtual"
            or observed["connections"] != 0 or not DISPLAY_RE.fullmatch(observed["display"])):
        raise RecoveryFailure("dcv_virtual_session_not_accepted")
    state["phase"] = "created"
    state["display"] = observed["display"]
    _write_state(state_path, state, owner_uid=owner_uid)

    # The DCV X11 display must map to exactly one active Ubuntu user session.
    # Do not choose by list order or accept a session on another display.
    logind_deadline = min(deadline, clock() + 25.0)
    logind_session = None
    while clock() < logind_deadline:
        active = _logind_sessions(unlock, run, logind_deadline)
        matches = [item for item in active if item.name == "ubuntu" and item.session_type == "x11"
                   and item.display == observed["display"]]
        if len(matches) == 1 and len(active) == 1:
            logind_session = matches[0]
            break
        if len(matches) > 1 or (active and not matches):
            raise RecoveryFailure("desktop_session_ambiguous")
        sleeper(0.25)
    if logind_session is None:
        raise RecoveryFailure("desktop_session_start_timeout")
    if (logind_session.uid == "" or not logind_session.uid.isdecimal()
            or logind_session.remote not in {"yes", "no"}
            or logind_session.locked not in {"yes", "no"}):
        raise RecoveryFailure("desktop_session_not_accepted")
    state.update({
        "logind_session_id": logind_session.session_id,
        "uid": logind_session.uid,
        "remote": logind_session.remote,
        "was_locked": logind_session.locked == "yes",
    })
    _write_state(state_path, state, owner_uid=owner_uid)
    try:
        unlocked = unlock.ensure_unlocked_created(run, observed["display"])
        if (unlocked.get("session_id") != logind_session.session_id
                or unlocked.get("display") != observed["display"]
                or unlocked.get("remote") != logind_session.remote):
            raise RecoveryFailure("desktop_session_changed")
    except RecoveryFailure:
        raise
    except Exception:
        raise RecoveryFailure("desktop_session_unlock_failed") from None
    state["phase"] = "prepared"
    _write_state(state_path, state, owner_uid=owner_uid)
    return {"action": "created", "type": "virtual", "xdcv": "present"}


def cleanup(state_path_text: str, run: RUNNER = run_command,
            *, test_owner_uid: int | None = None) -> bool:
    if os.geteuid() != 0 and test_owner_uid is None:
        raise RecoveryFailure("session_recovery_requires_root", cleanup=True)
    owner_uid = 0 if test_owner_uid is None else test_owner_uid
    state_path = _safe_state_path(state_path_text, owner_uid)
    state = _read_state(state_path, owner_uid=owner_uid)
    unlock = _load_unlock_module()
    deadline = _deadline()
    if state["action"] == "reused":
        if state["was_locked"]:
            expected_identity = (
                state["logind_session_id"], "ubuntu", state["uid"], "x11",
                state["display"], "user", "yes",
            )
            ok = unlock.restore_locked_session(
                state["logind_session_id"], run, expected_identity,
            )
            if not ok:
                raise RecoveryFailure("desktop_session_lock_restore_failed", cleanup=True)
        sessions = _logind_sessions(unlock, run, deadline)
        matches = [item for item in sessions if item.session_id == state["logind_session_id"]]
        expected_locked = "yes" if state["was_locked"] else "no"
        if (len(matches) != 1 or len(sessions) != 1
                or matches[0].name != "ubuntu" or matches[0].uid != state["uid"]
                or matches[0].session_type != "x11" or matches[0].display != state["display"]
                or matches[0].remote != "yes" or matches[0].active != "yes"
                or matches[0].state != "active" or matches[0].locked != expected_locked):
            raise RecoveryFailure("desktop_session_cleanup_unverified", cleanup=True)
        inventory = _dcv_list(run, deadline)
        dcv = next((item for item in inventory if item["id"] == state["session_id"]), None)
        if (len(inventory) != 1 or dcv is None
                or dcv["owner"] != "ubuntu" or dcv["type"] != state["dcv_type"]
                or dcv["display"] != state["display"]):
            raise RecoveryFailure("dcv_session_cleanup_unverified", cleanup=True)
        _check_no_clients(inventory)
        state_path.unlink()
        return True

    # Only an identifier recorded before this operation's create request can
    # be closed. For an ambiguous create result, first prove the generated ID
    # is the exact Ubuntu-owned virtual session with no client connection.
    inventory = _dcv_list(run, deadline)
    matches = [item for item in inventory if item["id"] == state["session_id"]]
    if not matches:
        if state["phase"] == "created_intent":
            # The create request was not issued. Accept only the exact untouched
            # prior console, or an empty inventory after its approved close.
            prior_console_untouched = (
                bool(state["prior_console_id"])
                and len(inventory) == 1
                and inventory[0]["id"] == state["prior_console_id"]
                and inventory[0]["owner"] == "ubuntu"
                and inventory[0]["type"] == "console"
                and inventory[0]["connections"] == 0
            )
            if inventory and not prior_console_untouched:
                raise RecoveryFailure("dcv_virtual_cleanup_ambiguous", cleanup=True)
            state_path.unlink()
            return True
        if state["phase"] == "create_dispatched":
            # The request may still complete after this readback. Preserve the
            # root-only provenance and make cleanup failure explicit.
            raise RecoveryFailure("dcv_virtual_create_ambiguous", cleanup=True)
        raise RecoveryFailure("dcv_virtual_session_missing", cleanup=True)
    if len(matches) != 1:
        raise RecoveryFailure("dcv_virtual_cleanup_ambiguous", cleanup=True)
    dcv = matches[0]
    if (dcv["owner"] != "ubuntu" or dcv["type"] != "virtual"
            or (state["display"] and dcv["display"] != state["display"])
            or len(inventory) != 1):
        raise RecoveryFailure("dcv_virtual_cleanup_identity_changed", cleanup=True)
    _check_no_clients(inventory)
    active = _logind_sessions(unlock, run, deadline)
    expected_display = state["display"] or dcv["display"]
    if not DISPLAY_RE.fullmatch(expected_display):
        raise RecoveryFailure("desktop_session_cleanup_unverified", cleanup=True)
    logind_matches = [item for item in active if item.session_id == state["logind_session_id"]]
    inferred_session = None
    if state["logind_session_id"]:
        if len(active) != 1 or len(logind_matches) != 1:
            raise RecoveryFailure("desktop_session_cleanup_unverified", cleanup=True)
        logind_session = logind_matches[0]
        # The recorded lock state is the user's pre-probe state. If it was
        # locked, the preparation path may already have unlocked it; an
        # interrupted cleanup may also have restored it before stopping.
        # Accept either exact state here, then restore and verify below.
        allowed_locked = {"yes", "no"} if state["was_locked"] else {"no"}
        if (logind_session.name != "ubuntu" or logind_session.uid != state["uid"]
                or logind_session.session_type != "x11"
                or logind_session.display != expected_display
                or logind_session.remote != state["remote"]
                or logind_session.active != "yes" or logind_session.state != "active"
                or logind_session.locked not in allowed_locked):
            raise RecoveryFailure("desktop_session_cleanup_unverified", cleanup=True)
        inferred_session = logind_session
    elif active:
        # A signal may arrive after DCV creation but before the matching
        # logind ID is durably written. The exact DCV display is still enough
        # to attribute one active Ubuntu X11 user session for teardown.
        matches_by_display = [item for item in active if item.display == expected_display]
        if (len(active) != 1 or len(matches_by_display) != 1
                or matches_by_display[0].name != "ubuntu"
                or not matches_by_display[0].uid.isdecimal()
                or matches_by_display[0].session_type != "x11"
                or matches_by_display[0].remote not in {"yes", "no"}
                or matches_by_display[0].locked not in {"yes", "no"}):
            raise RecoveryFailure("desktop_session_cleanup_unverified", cleanup=True)
        inferred_session = matches_by_display[0]
    if state["was_locked"]:
        if not unlock.restore_created_session(
                state["logind_session_id"], state["display"], state["remote"],
                run, state["uid"]):
            raise RecoveryFailure("desktop_session_lock_restore_failed", cleanup=True)
    # The initial client check above protects the logind work. Re-read the
    # complete DCV inventory after lock restoration and immediately before
    # close so a client arriving during restoration prevents teardown.
    final_inventory = _dcv_list(run, deadline)
    final_matches = [item for item in final_inventory if item["id"] == state["session_id"]]
    if (len(final_inventory) != 1 or len(final_matches) != 1
            or final_matches[0]["owner"] != dcv["owner"]
            or final_matches[0]["type"] != dcv["type"]
            or final_matches[0]["display"] != expected_display):
        raise RecoveryFailure("dcv_virtual_cleanup_identity_changed", cleanup=True)
    _check_no_clients(final_inventory)
    rc, _ = run(["dcv", "close-session", state["session_id"]], 12.0)
    after = _dcv_list(run, deadline)
    if after:
        raise RecoveryFailure("dcv_virtual_close_failed", cleanup=True)
    after_logind = _logind_sessions(unlock, run, deadline)
    if (inferred_session is not None
            and any(item.session_id == inferred_session.session_id for item in after_logind)):
        raise RecoveryFailure("desktop_session_close_unverified", cleanup=True)
    if (inferred_session is None
            and any(item.display == expected_display for item in after_logind)):
        raise RecoveryFailure("desktop_session_close_unverified", cleanup=True)
    del rc
    state_path.unlink()
    return True


class FakeWorld:
    def __init__(self, *, sessions: list[dict[str, Any]] | None = None,
                 login_records: dict[str, dict[str, str]] | None = None,
                 xdcv: bool = True, connect_before_cleanup: bool = False,
                 create_error: bool = False, close_error: bool = False,
                 malformed_list: bool = False, close_noop: bool = False,
                 created_remote: str = "yes", duplicate_list: bool = False,
                 malformed_describe: bool = False, dpkg_state: str = "present",
                 create_visible: bool = True, extra_on_create: bool = False,
                 created_owner: str = "ubuntu", created_type: str = "virtual",
                 created_display: str = ":2", create_logind: bool = True,
                 created_locked: str = "no",
                 connect_after_lock_restore: bool = False) -> None:
        self.dcv = list(sessions or [])
        self.login_records = dict(login_records or {})
        self.xdcv = xdcv
        self.connect_before_cleanup = connect_before_cleanup
        self.create_error = create_error
        self.close_error = close_error
        self.close_noop = close_noop
        self.malformed_list = malformed_list
        self.created_remote = created_remote
        self.duplicate_list = duplicate_list
        self.malformed_describe = malformed_describe
        self.dpkg_state = dpkg_state
        self.create_visible = create_visible
        self.extra_on_create = extra_on_create
        self.created_owner = created_owner
        self.created_type = created_type
        self.created_display = created_display
        self.create_logind = create_logind
        self.created_locked = created_locked
        self.connect_after_lock_restore = connect_after_lock_restore
        self.lock_restored = False
        self.client_injected_after_lock_restore = False
        self.calls: list[list[str]] = []
        self.created = 0
        self.closed: list[str] = []
        self.state_path: Path | None = None
        self.create_state_snapshot: dict[str, Any] | None = None
        self.create_state_mode: int | None = None
        self.activate_before_create = False
        self.activate_after_close = False

    def __call__(self, argv: list[str], _timeout: float) -> tuple[int, str]:
        self.calls.append(list(argv))
        if argv[:1] == ["dpkg-query"]:
            if self.activate_before_create:
                self.login_records["9"] = _login_record(display=":5")
            if self.dpkg_state == "error":
                return (2, "")
            if self.dpkg_state == "unknown":
                return (0, "unexpected status")
            present = self.xdcv and self.dpkg_state == "present"
            return (0, "install ok installed" if present else "unknown ok not-installed")
        if argv[:2] == ["dcv", "list-sessions"]:
            if (self.connect_after_lock_restore and self.lock_restored
                    and not self.client_injected_after_lock_restore and self.dcv):
                self.dcv[0]["connections"] = 1
                self.client_injected_after_lock_restore = True
            if self.malformed_list:
                return 0, "unexpected output\n"
            output = "".join(
                f"Session: {item['id']} (owner:{item['owner']} type:{item['type']} name:'{item.get('name', 'x')}')\n"
                for item in self.dcv
            )
            return 0, output + (output.splitlines(keepends=True)[0] if self.duplicate_list and output else "")
        if argv[:2] == ["dcv", "describe-session"] and argv[-1:] == ["--json"]:
            item = next((value for value in self.dcv if value["id"] == argv[2]), None)
            if item is None:
                return 1, ""
            if self.malformed_describe:
                return 0, '{"id":"duplicate","id":"duplicate"}'
            return 0, json.dumps({
                "id": item["id"], "owner": item["owner"], "type": item["type"],
                "num-of-connections": item["connections"], "x11-display": item["display"],
                "x11-authority": "/run/user/1000/dcv/session.xauth",
            })
        if argv[:2] == ["dcv", "close-session"] and len(argv) == 3:
            if self.close_noop:
                return 0, ""
            self.dcv = [item for item in self.dcv if item["id"] != argv[2]]
            self.login_records.clear()
            if self.activate_after_close:
                self.login_records["9"] = _login_record(display=":5")
            self.closed.append(argv[2])
            return (1 if self.close_error else 0), ""
        if argv[:2] == ["dcv", "create-session"]:
            self.created += 1
            session_id = argv[-1]
            if self.state_path is not None:
                self.create_state_snapshot = _read_state(
                    self.state_path, owner_uid=os.getuid(),
                )
                self.create_state_mode = stat.S_IMODE(os.stat(self.state_path).st_mode)
            if self.create_visible:
                self.dcv.append({
                    "id": session_id, "owner": self.created_owner, "type": self.created_type,
                    "connections": 0, "display": self.created_display,
                    "name": "libfuturo-phase8-attempt-3",
                })
                if self.extra_on_create:
                    self.dcv.append(_dcv_record(session_id="unexpected", display=":4"))
            if self.create_logind:
                self.login_records["11"] = _login_record(
                    display=self.created_display, remote=self.created_remote,
                    locked=self.created_locked,
                )
            return (1 if self.create_error else 0), ""
        if argv[:1] == ["list-sessions"]:
            return 0, "".join(f"{session_id} 1000 ubuntu seat0\n" for session_id in self.login_records)
        if argv[:1] == ["show-session"]:
            session_id = argv[1]
            record = self.login_records.get(session_id)
            if record is None:
                return 1, ""
            props = [argv[i + 1] for i, arg in enumerate(argv[:-1]) if arg == "-p"]
            return 0, "".join(record.get(prop, "") + "\n" for prop in props)
        if argv[:1] == ["unlock-session"]:
            self.login_records[argv[1]]["LockedHint"] = "no"
            return 0, ""
        if argv[:1] == ["lock-session"]:
            self.login_records[argv[1]]["LockedHint"] = "yes"
            self.lock_restored = True
            return 0, ""
        return 1, ""

    def which(self, value: str) -> str | None:
        return "/usr/bin/Xdcv" if self.xdcv and value == "Xdcv" else None


def _login_record(*, display: str = ":0", locked: str = "no",
                  name: str = "ubuntu", remote: str = "yes") -> dict[str, str]:
    return {
        "Name": name, "User": "1000", "Active": "yes", "State": "active",
        "Type": "x11", "Display": display, "LockedHint": locked,
        "Class": "user", "Remote": remote,
    }


def _dcv_record(*, session_id: str = "console", owner: str = "ubuntu",
                session_type: str = "console", display: str = ":0",
                connections: int = 0) -> dict[str, Any]:
    return {"id": session_id, "owner": owner, "type": session_type,
            "connections": connections, "display": display, "name": "desktop"}


class FakeClock:
    def __init__(self) -> None:
        self.value = time.monotonic()

    def now(self) -> float:
        return self.value

    def sleep(self, seconds: float) -> None:
        self.value += max(seconds, 1.0)


def self_test() -> None:
    from tempfile import TemporaryDirectory

    unlock = _load_unlock_module()

    def invoke(world: FakeWorld, *, login_records: dict[str, dict[str, str]] | None = None,
               expect: str | None = None, cleanup_after: bool = True,
               clock: FakeClock | None = None) -> tuple[dict[str, Any] | None, Path | None]:
        with TemporaryDirectory() as raw:
            directory = Path(raw)
            os.chmod(directory, 0o700)
            state_path = directory / "session.json"
            world.state_path = state_path
            fake_clock = clock or FakeClock()
            try:
                result = prepare(
                    str(state_path), world, world.which, fake_clock.sleep, fake_clock.now,
                    test_owner_uid=os.getuid(),
                )
                if login_records is not None:
                    world.login_records = login_records
                if expect is not None:
                    raise AssertionError(f"expected {expect}, got prepared")
                state = _read_state(state_path, owner_uid=os.getuid())
                assert result["action"] in {"created", "reused"}
                if cleanup_after:
                    cleanup(str(state_path), world, test_owner_uid=os.getuid())
                    assert not state_path.exists()
                return result, None
            except RecoveryFailure as error:
                if expect is None:
                    raise
                assert error.blocker == expect, (error.blocker, expect)
                return None, state_path if state_path.exists() else None

    try:
        empty = FakeWorld()
        result, _ = invoke(empty)
        assert result == {"action": "created", "type": "virtual", "xdcv": "present"}
        assert empty.created == 1 and len(empty.closed) == 1
        assert empty.create_state_snapshot is not None
        assert empty.create_state_snapshot["phase"] == "create_dispatched"
        assert empty.create_state_mode == 0o600
        create_command = next(call for call in empty.calls if call[:2] == ["dcv", "create-session"])
        assert create_command[-1].startswith("lfp8-")
        assert "--max-concurrent-clients" in create_command and create_command[create_command.index("--max-concurrent-clients") + 1] == "1"
        assert empty.created == 1

        locked_created = FakeWorld(created_locked="yes")
        locked_result, _ = invoke(locked_created)
        assert locked_result is not None and locked_result["action"] == "created"
        assert any(call == ["lock-session", "11"] for call in locked_created.calls)
        assert locked_created.login_records == {} and len(locked_created.closed) == 1

        remote_no_virtual = FakeWorld(created_remote="no")
        result, _ = invoke(remote_no_virtual)
        assert result is not None and result["action"] == "created"
        assert remote_no_virtual.login_records == {}

        reuse = FakeWorld(
            sessions=[_dcv_record()], login_records={"1": _login_record(locked="yes")},
        )
        result, _ = invoke(reuse)
        assert result == {"action": "reused", "type": "console", "xdcv": "not_required"}
        assert reuse.created == 0 and reuse.login_records["1"]["LockedHint"] == "yes"

        reuse_unlocked = FakeWorld(
            sessions=[_dcv_record()], login_records={"1": _login_record(locked="no")},
        )
        result, _ = invoke(reuse_unlocked)
        assert result is not None and result["action"] == "reused"
        assert not any(call[0] in {"unlock-session", "lock-session"} for call in reuse_unlocked.calls)

        reuse_remote_no = FakeWorld(
            sessions=[_dcv_record()], login_records={"1": _login_record(remote="no")},
        )
        invoke(reuse_remote_no, expect="desktop_session_not_accepted")
        assert reuse_remote_no.created == 0 and reuse_remote_no.closed == []

        idle_console = FakeWorld(sessions=[_dcv_record()])
        result, _ = invoke(idle_console)
        assert (result is not None and idle_console.closed[0] == "console"
                and len(idle_console.closed) == 2 and idle_console.created == 1)

        readback_close = FakeWorld(sessions=[_dcv_record()], close_error=True)
        result, _ = invoke(readback_close)
        assert result is not None and readback_close.created == 1
        assert readback_close.closed[0] == "console"

        active_before_create = FakeWorld()
        active_before_create.activate_before_create = True
        invoke(active_before_create, expect="desktop_session_changed")
        assert active_before_create.created == 0 and active_before_create.closed == []

        active_after_close = FakeWorld(sessions=[_dcv_record()])
        active_after_close.activate_after_close = True
        invoke(active_after_close, expect="desktop_session_changed")
        assert active_after_close.created == 0 and active_after_close.closed == ["console"]

        no_xdcv = FakeWorld(sessions=[_dcv_record()], xdcv=False)
        invoke(no_xdcv, expect="virtual_session_support_unavailable")
        assert no_xdcv.closed == [] and no_xdcv.created == 0
        assert not any(call[:2] in (["dcv", "close-session"], ["dcv", "create-session"]) for call in no_xdcv.calls)

        xdcv_unknown = FakeWorld(sessions=[_dcv_record()], dpkg_state="error")
        invoke(xdcv_unknown, expect="virtual_session_support_unknown")
        assert xdcv_unknown.closed == [] and xdcv_unknown.created == 0

        connected = FakeWorld(sessions=[_dcv_record(connections=1)])
        invoke(connected, expect="dcv_client_connected")
        assert connected.closed == [] and connected.created == 0

        ambiguous = FakeWorld(sessions=[_dcv_record(), _dcv_record(session_id="other", display=":1")])
        invoke(ambiguous, expect="dcv_session_ambiguous")
        assert ambiguous.closed == [] and ambiguous.created == 0

        many_logind = FakeWorld(
            login_records={"1": _login_record(), "2": _login_record(display=":1")},
        )
        invoke(many_logind, expect="desktop_session_ambiguous")
        assert many_logind.created == 0 and many_logind.closed == []

        no_dcv_for_active = FakeWorld(login_records={"1": _login_record()})
        invoke(no_dcv_for_active, expect="dcv_session_ambiguous")
        assert no_dcv_for_active.created == 0 and no_dcv_for_active.closed == []

        collision = FakeWorld(sessions=[_dcv_record(session_id="lfp8-" + "0" * 32)])
        with unittest.mock.patch.object(secrets, "token_hex", return_value="0" * 32):
            invoke(collision, expect="dcv_session_id_unavailable")
        assert collision.created == 0 and collision.closed == []

        wrong_owner = FakeWorld(sessions=[_dcv_record(owner="other")])
        invoke(wrong_owner, expect="dcv_session_not_accepted")
        assert wrong_owner.closed == [] and wrong_owner.created == 0

        mismatch = FakeWorld(
            sessions=[_dcv_record()], login_records={"1": _login_record(display=":1")},
        )
        invoke(mismatch, expect="dcv_session_not_accepted")

        malformed = FakeWorld(malformed_list=True)
        invoke(malformed, expect="dcv_inventory_invalid")
        assert malformed.created == 0 and malformed.closed == []

        duplicate = FakeWorld(sessions=[_dcv_record()], duplicate_list=True)
        invoke(duplicate, expect="dcv_inventory_invalid")
        assert duplicate.created == 0 and duplicate.closed == []

        malformed_describe = FakeWorld(sessions=[_dcv_record()], malformed_describe=True)
        invoke(malformed_describe, expect="dcv_inventory_invalid")
        assert malformed_describe.created == 0 and malformed_describe.closed == []

        wrong_type = FakeWorld(sessions=[_dcv_record(session_type="unexpected")])
        invoke(wrong_type, expect="dcv_inventory_invalid")
        assert wrong_type.created == 0 and wrong_type.closed == []

        create_error = FakeWorld(create_error=True)
        result, _ = invoke(create_error)
        assert result is not None and create_error.created == 1

        # A nonzero create response is usable only when exact readback finds
        # the one expected session; an absent session keeps the provenance.
        ambiguous_create = FakeWorld(create_error=True, create_visible=False)
        clock = FakeClock()
        with TemporaryDirectory() as raw:
            state_path = Path(raw) / "session.json"
            os.chmod(Path(raw), 0o700)
            ambiguous_create.state_path = state_path
            try:
                prepare(str(state_path), ambiguous_create, ambiguous_create.which,
                        clock.sleep, clock.now, test_owner_uid=os.getuid())
            except RecoveryFailure as error:
                assert error.blocker == "dcv_virtual_create_failed"
            else:
                raise AssertionError("ambiguous create response was accepted without a session")
            assert ambiguous_create.created == 1
            try:
                cleanup(str(state_path), ambiguous_create, test_owner_uid=os.getuid())
            except RecoveryFailure as error:
                assert error.blocker == "dcv_virtual_create_ambiguous"
            else:
                raise AssertionError("ambiguous create provenance was discarded")
            assert state_path.exists() and ambiguous_create.closed == []

        timed_out_create = FakeWorld(create_visible=False)
        clock = FakeClock()
        with TemporaryDirectory() as raw:
            state_path = Path(raw) / "session.json"
            os.chmod(Path(raw), 0o700)
            timed_out_create.state_path = state_path
            try:
                prepare(str(state_path), timed_out_create, timed_out_create.which,
                        clock.sleep, clock.now, test_owner_uid=os.getuid())
            except RecoveryFailure as error:
                assert error.blocker == "dcv_virtual_start_timeout"
            else:
                raise AssertionError("missing session did not time out")
            assert timed_out_create.created == 1
            try:
                cleanup(str(state_path), timed_out_create, test_owner_uid=os.getuid())
            except RecoveryFailure as error:
                assert error.blocker == "dcv_virtual_create_ambiguous"
            else:
                raise AssertionError("timed-out create was not retained as ambiguous")
            assert state_path.exists() and timed_out_create.closed == []

        extra_created = FakeWorld(extra_on_create=True)
        invoke(extra_created, expect="dcv_virtual_create_ambiguous")
        assert extra_created.created == 1 and extra_created.closed == []

        unexpected_owner = FakeWorld(created_owner="other")
        invoke(unexpected_owner, expect="dcv_virtual_session_not_accepted")
        assert unexpected_owner.created == 1 and unexpected_owner.closed == []

        unexpected_type = FakeWorld(created_type="console")
        invoke(unexpected_type, expect="dcv_virtual_session_not_accepted")
        assert unexpected_type.created == 1 and unexpected_type.closed == []

        close_noop = FakeWorld(sessions=[_dcv_record()], close_noop=True)
        invoke(close_noop, expect="dcv_console_close_failed")
        assert close_noop.created == 0 and close_noop.closed == []

        cleanup_connected = FakeWorld(connect_before_cleanup=False)
        with TemporaryDirectory() as raw:
            state_path = Path(raw) / "session.json"
            os.chmod(Path(raw), 0o700)
            result = prepare(
                str(state_path), cleanup_connected, cleanup_connected.which,
                lambda _seconds: None, test_owner_uid=os.getuid(),
            )
            own = cleanup_connected.dcv[0]
            own["connections"] = 1
            try:
                cleanup(str(state_path), cleanup_connected, test_owner_uid=os.getuid())
            except RecoveryFailure as error:
                assert error.blocker == "dcv_client_connected"
                assert state_path.exists() and cleanup_connected.closed == []
            else:
                raise AssertionError("connected created session was closed")
            assert result["action"] == "created"

        connect_after_restore = FakeWorld(
            created_locked="yes", connect_after_lock_restore=True,
        )
        with TemporaryDirectory() as raw:
            state_path = Path(raw) / "session.json"
            os.chmod(Path(raw), 0o700)
            prepare(str(state_path), connect_after_restore, connect_after_restore.which,
                    lambda _seconds: None, test_owner_uid=os.getuid())
            assert connect_after_restore.login_records["11"]["LockedHint"] == "no"
            try:
                cleanup(str(state_path), connect_after_restore, test_owner_uid=os.getuid())
            except RecoveryFailure as error:
                assert error.blocker == "dcv_client_connected"
                assert state_path.exists() and connect_after_restore.closed == []
                assert connect_after_restore.client_injected_after_lock_restore
                assert connect_after_restore.login_records["11"]["LockedHint"] == "yes"
            else:
                raise AssertionError("client arriving after lock restoration was closed")

        disappeared = FakeWorld()
        with TemporaryDirectory() as raw:
            state_path = Path(raw) / "session.json"
            os.chmod(Path(raw), 0o700)
            prepare(str(state_path), disappeared, disappeared.which,
                    lambda _seconds: None, test_owner_uid=os.getuid())
            disappeared.dcv.clear()
            try:
                cleanup(str(state_path), disappeared, test_owner_uid=os.getuid())
            except RecoveryFailure as error:
                assert error.blocker == "dcv_virtual_session_missing"
            else:
                raise AssertionError("disappearing session was treated as a clean close")
            assert state_path.exists() and disappeared.closed == []

        extra_before_cleanup = FakeWorld()
        with TemporaryDirectory() as raw:
            state_path = Path(raw) / "session.json"
            os.chmod(Path(raw), 0o700)
            prepare(str(state_path), extra_before_cleanup, extra_before_cleanup.which,
                    lambda _seconds: None, test_owner_uid=os.getuid())
            extra_before_cleanup.dcv.append(_dcv_record(session_id="unexpected", display=":7"))
            try:
                cleanup(str(state_path), extra_before_cleanup, test_owner_uid=os.getuid())
            except RecoveryFailure as error:
                assert error.blocker == "dcv_virtual_cleanup_identity_changed"
            else:
                raise AssertionError("unexpected session appeared before cleanup")
            assert state_path.exists() and extra_before_cleanup.closed == []

        extra_login_before_cleanup = FakeWorld()
        with TemporaryDirectory() as raw:
            state_path = Path(raw) / "session.json"
            os.chmod(Path(raw), 0o700)
            prepare(str(state_path), extra_login_before_cleanup, extra_login_before_cleanup.which,
                    lambda _seconds: None, test_owner_uid=os.getuid())
            extra_login_before_cleanup.login_records["12"] = _login_record(display=":8")
            try:
                cleanup(str(state_path), extra_login_before_cleanup, test_owner_uid=os.getuid())
            except RecoveryFailure as error:
                assert error.blocker == "desktop_session_cleanup_unverified"
            else:
                raise AssertionError("unexpected active session appeared before cleanup")
            assert state_path.exists() and extra_login_before_cleanup.closed == []

        cleanup_close_failure = FakeWorld(close_noop=True)
        with TemporaryDirectory() as raw:
            state_path = Path(raw) / "session.json"
            os.chmod(Path(raw), 0o700)
            prepare(str(state_path), cleanup_close_failure, cleanup_close_failure.which,
                    lambda _seconds: None, test_owner_uid=os.getuid())
            try:
                cleanup(str(state_path), cleanup_close_failure, test_owner_uid=os.getuid())
            except RecoveryFailure as error:
                assert error.blocker == "dcv_virtual_close_failed"
            else:
                raise AssertionError("failed close reported clean cleanup")
            assert state_path.exists() and cleanup_close_failure.closed == []

        interrupted_before_logind_record = FakeWorld()
        with TemporaryDirectory() as raw:
            state_path = Path(raw) / "session.json"
            os.chmod(Path(raw), 0o700)
            prepare(str(state_path), interrupted_before_logind_record,
                    interrupted_before_logind_record.which, lambda _seconds: None,
                    test_owner_uid=os.getuid())
            state = _read_state(state_path, owner_uid=os.getuid())
            state.update({"logind_session_id": "", "uid": "", "remote": ""})
            _write_state(state_path, state, owner_uid=os.getuid())
            cleanup(str(state_path), interrupted_before_logind_record,
                    test_owner_uid=os.getuid())
            assert not state_path.exists() and interrupted_before_logind_record.closed == [state["session_id"]]

        replaced_login = FakeWorld()
        with TemporaryDirectory() as raw:
            state_path = Path(raw) / "session.json"
            os.chmod(Path(raw), 0o700)
            prepare(str(state_path), replaced_login, replaced_login.which,
                    lambda _seconds: None, test_owner_uid=os.getuid())
            replaced_login.login_records["11"]["Display"] = ":9"
            try:
                cleanup(str(state_path), replaced_login, test_owner_uid=os.getuid())
            except RecoveryFailure as error:
                assert error.blocker == "desktop_session_cleanup_unverified"
            else:
                raise AssertionError("replaced logind session was accepted")
            assert state_path.exists() and replaced_login.closed == []

        expired_calls: list[list[str]] = []
        try:
            _dcv_list(lambda argv, _timeout: (expired_calls.append(argv) or (0, "")),
                      time.monotonic() - 1)
        except RecoveryFailure as error:
            assert error.blocker == "dcv_inventory_timeout"
        else:
            raise AssertionError("expired inventory deadline was accepted")
        assert expired_calls == []

        class SignalExit(Exception):
            pass

        try:
            with unittest.mock.patch.object(os, "write", lambda *_args: 1), \
                    unittest.mock.patch.object(os, "_exit", lambda status: (_ for _ in ()).throw(SignalExit(status))):
                handle_signal(signal.SIGTERM, None)
        except SignalExit as error:
            assert error.args == (22,)
        else:
            raise AssertionError("signal handler did not exit with the bounded failure code")
    finally:
        pass
    print("session recovery controls: pass (all DCV/logind operations injected)")


def _emit_blocked(blocker: str, *, xdcv: str = "unknown", action: str = "blocked",
                  dcv_type: str = "unknown", cleanup_state: str = "pass") -> None:
    print(json.dumps({
        "schema": RESULT_SCHEMA, "action": action, "type": dcv_type,
        "xdcv": xdcv, "blocker": blocker, "cleanup": cleanup_state,
    }, sort_keys=True, separators=(",", ":")))


def handle_signal(_signum: int, _frame: object) -> None:
    os.write(1, b"session_recovery_interrupted\n")
    os._exit(22)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(add_help=False)
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--prepare", action="store_true")
    group.add_argument("--cleanup", action="store_true")
    group.add_argument("--self-test", action="store_true")
    parser.add_argument("--state-file")
    args = parser.parse_args(argv)
    if args.self_test:
        self_test()
        return 0
    if not args.state_file:
        print("session recovery state file required", file=sys.stderr)
        return 22
    try:
        for number in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP):
            signal.signal(number, handle_signal)
        if args.cleanup:
            cleanup(args.state_file)
            return 0
        outcome = prepare(args.state_file)
        _write_result(outcome["action"], outcome["type"], outcome["xdcv"])
        return 0
    except RecoveryFailure as error:
        _emit_blocked(
            error.blocker,
            xdcv="missing" if error.blocker == "virtual_session_support_unavailable" else "unknown",
            cleanup_state="blocked" if error.cleanup else "pass",
        )
        return 22


if __name__ == "__main__":
    raise SystemExit(main())

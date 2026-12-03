#!/usr/bin/env python3
"""Bounded, fail-closed gate for the existing Phase 8 desktop session."""

from __future__ import annotations

import argparse
import json
import os
import re
import signal
import subprocess
import sys
import tempfile
import time
from dataclasses import dataclass
from typing import Callable


SESSION_FIELDS = (
    "Name", "User", "Active", "State", "Type", "Display",
    "LockedHint", "Class", "Remote",
)
GRAPHICAL_TYPES = {"x11", "wayland"}
SESSION_ID = re.compile(r"^[A-Za-z0-9]+$")
ACTIVE_SESSION_FOR_RESTORE: tuple[str, bool] | None = None


class GateFailure(Exception):
    def __init__(self, blocker: str) -> None:
        super().__init__(blocker)
        self.blocker = blocker


@dataclass(frozen=True)
class Session:
    session_id: str
    name: str
    uid: str
    active: str
    state: str
    session_type: str
    display: str
    locked: str
    session_class: str
    remote: str

    @property
    def identity(self) -> tuple[str, ...]:
        return (
            self.session_id, self.name, self.uid, self.session_type,
            self.display, self.session_class, self.remote,
        )


Runner = Callable[[list[str], float], tuple[int, str]]


def loginctl(args: list[str], timeout: float) -> tuple[int, str]:
    try:
        result = subprocess.run(
            ["loginctl", *args],
            check=False,
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            text=True,
            timeout=timeout,
        )
    except (OSError, subprocess.SubprocessError):
        raise GateFailure("session_control_unavailable") from None
    return result.returncode, result.stdout


def read_session(session_id: str, run: Runner, deadline: float) -> Session:
    if not SESSION_ID.fullmatch(session_id):
        raise GateFailure("session_inventory_invalid")
    remaining = deadline - time.monotonic()
    if remaining <= 0:
        raise GateFailure("session_inventory_timeout")
    rc, output = run(
        ["show-session", session_id,
         *[item for field in SESSION_FIELDS for item in ("-p", field)], "--value"],
        min(5.0, remaining),
    )
    if rc != 0:
        raise GateFailure("session_inventory_unavailable")
    values = output.rstrip("\n").split("\n")
    if len(values) != len(SESSION_FIELDS):
        raise GateFailure("session_inventory_invalid")
    return Session(session_id, *values)


def active_graphical_sessions(run: Runner, deadline: float) -> list[Session]:
    remaining = deadline - time.monotonic()
    if remaining <= 0:
        raise GateFailure("session_inventory_timeout")
    rc, output = run(["list-sessions", "--no-legend"], min(5.0, remaining))
    if rc != 0:
        raise GateFailure("session_inventory_unavailable")
    session_ids: list[str] = []
    for line in output.splitlines():
        fields = line.split()
        if not fields:
            continue
        if not SESSION_ID.fullmatch(fields[0]):
            raise GateFailure("session_inventory_invalid")
        if fields[0] in session_ids:
            raise GateFailure("session_inventory_invalid")
        session_ids.append(fields[0])

    graphical: list[Session] = []
    for session_id in session_ids:
        session = read_session(session_id, run, deadline)
        if (session.active == "yes" and session.state == "active"
                and session.session_class == "user"
                and session.session_type in GRAPHICAL_TYPES):
            graphical.append(session)
    return graphical


def require_unique_target(run: Runner, deadline: float) -> Session:
    sessions = active_graphical_sessions(run, deadline)
    if not sessions:
        raise GateFailure("desktop_session_missing")
    if len(sessions) != 1:
        raise GateFailure("desktop_session_ambiguous")
    session = sessions[0]
    if (session.name != "ubuntu" or session.uid == ""
            or not session.uid.isdecimal() or session.session_type != "x11"
            or session.remote != "yes" or session.display == ""):
        raise GateFailure("desktop_session_not_accepted")
    if session.locked not in {"yes", "no"}:
        raise GateFailure("desktop_session_lock_state_unknown")
    return session


def require_unique_created_target(
    run: Runner, deadline: float, expected_display: str,
) -> Session:
    """Accept a new DCV X11 session only by its exact display binding.

    Unlike reuse of the existing remote desktop, a DCV virtual session may be
    reported by logind with Remote=no. This separate path still requires one
    active Ubuntu user X11 session and an exact display match; it does not
    synthesize or rewrite the Remote property.
    """
    if not expected_display or not re.fullmatch(r":[0-9]+(?:\.[0-9]+)?", expected_display):
        raise GateFailure("desktop_session_display_invalid")
    sessions = active_graphical_sessions(run, deadline)
    if not sessions:
        raise GateFailure("desktop_session_missing")
    if len(sessions) != 1:
        raise GateFailure("desktop_session_ambiguous")
    session = sessions[0]
    if (session.name != "ubuntu" or not session.uid.isdecimal()
            or session.session_type != "x11" or session.display != expected_display
            or session.remote not in {"yes", "no"}):
        raise GateFailure("desktop_session_not_accepted")
    if session.locked not in {"yes", "no"}:
        raise GateFailure("desktop_session_lock_state_unknown")
    return session


def restore_locked_session(
    session_id: str, run: Runner, expected_identity: tuple[str, ...] | None = None,
) -> bool:
    deadline = time.monotonic() + 12.0
    try:
        session = read_session(session_id, run, deadline)
        if session.name != "ubuntu" or session.session_type != "x11" or session.remote != "yes":
            return False
        if expected_identity is not None and session.identity != expected_identity:
            return False
        if session.locked == "yes":
            return True
        if session.locked != "no":
            return False
        rc, _ = run(["lock-session", session_id], 5.0)
        if rc != 0:
            return False
        restored = read_session(session_id, run, deadline)
        return (restored.identity == session.identity and restored.active == "yes"
                and restored.state == "active" and restored.locked == "yes")
    except GateFailure:
        return False


def ensure_unlocked(run: Runner = loginctl) -> dict[str, object]:
    global ACTIVE_SESSION_FOR_RESTORE
    deadline = time.monotonic() + 20.0
    session = require_unique_target(run, deadline)
    was_locked = session.locked == "yes"
    ACTIVE_SESSION_FOR_RESTORE = (session.session_id, was_locked)
    if was_locked:
        remaining = deadline - time.monotonic()
        if remaining <= 0:
            ACTIVE_SESSION_FOR_RESTORE = None
            raise GateFailure("desktop_session_unlock_timeout")
        rc, _ = run(["unlock-session", session.session_id], min(5.0, remaining))
        if rc != 0:
            try:
                current = read_session(session.session_id, run, deadline)
            except GateFailure:
                current = None
            if current is None:
                if not restore_locked_session(session.session_id, run, session.identity):
                    ACTIVE_SESSION_FOR_RESTORE = None
                    raise GateFailure("desktop_session_lock_restore_failed")
            elif current.locked not in {"yes", "no"}:
                if not restore_locked_session(session.session_id, run, session.identity):
                    ACTIVE_SESSION_FOR_RESTORE = None
                    raise GateFailure("desktop_session_lock_restore_failed")
            elif current.locked == "no" and not restore_locked_session(
                    session.session_id, run, session.identity):
                ACTIVE_SESSION_FOR_RESTORE = None
                raise GateFailure("desktop_session_lock_restore_failed")
            ACTIVE_SESSION_FOR_RESTORE = None
            raise GateFailure("desktop_session_unlock_failed")

    verified: Session | None = None
    while time.monotonic() < deadline:
        try:
            current = require_unique_target(run, deadline)
            if current.identity != session.identity:
                raise GateFailure("desktop_session_changed")
            if current.active != "yes" or current.state != "active":
                raise GateFailure("desktop_session_changed")
            if current.locked == "no":
                verified = current
                break
        except GateFailure:
            if was_locked and not restore_locked_session(session.session_id, run, session.identity):
                ACTIVE_SESSION_FOR_RESTORE = None
                raise GateFailure("desktop_session_lock_restore_failed") from None
            ACTIVE_SESSION_FOR_RESTORE = None
            raise
        time.sleep(0.25)

    if verified is None:
        if was_locked and not restore_locked_session(session.session_id, run, session.identity):
            ACTIVE_SESSION_FOR_RESTORE = None
            raise GateFailure("desktop_session_lock_restore_failed")
        ACTIVE_SESSION_FOR_RESTORE = None
        raise GateFailure("desktop_session_unlock_unverified")
    return {
        "session_id": verified.session_id,
        "name": verified.name,
        "uid": verified.uid,
        "display": verified.display,
        "type": verified.session_type,
        "remote": verified.remote,
        "was_locked": was_locked,
    }


def ensure_unlocked_created(run: Runner, expected_display: str) -> dict[str, object]:
    """Unlock one newly-created session matched to its DCV X11 display."""
    global ACTIVE_SESSION_FOR_RESTORE
    deadline = time.monotonic() + 20.0
    session = require_unique_created_target(run, deadline, expected_display)
    was_locked = session.locked == "yes"
    ACTIVE_SESSION_FOR_RESTORE = (session.session_id, was_locked)
    if was_locked:
        remaining = deadline - time.monotonic()
        if remaining <= 0:
            ACTIVE_SESSION_FOR_RESTORE = None
            raise GateFailure("desktop_session_unlock_timeout")
        rc, _ = run(["unlock-session", session.session_id], min(5.0, remaining))
        if rc != 0:
            if not restore_created_session(
                    session.session_id, expected_display, session.remote,
                    run, session.uid):
                ACTIVE_SESSION_FOR_RESTORE = None
                raise GateFailure("desktop_session_lock_restore_failed")
            ACTIVE_SESSION_FOR_RESTORE = None
            raise GateFailure("desktop_session_unlock_failed")

    verified: Session | None = None
    while time.monotonic() < deadline:
        current = require_unique_created_target(run, deadline, expected_display)
        if current.identity != session.identity:
            if was_locked and not restore_created_session(
                    session.session_id, expected_display, session.remote,
                    run, session.uid):
                ACTIVE_SESSION_FOR_RESTORE = None
                raise GateFailure("desktop_session_lock_restore_failed")
            ACTIVE_SESSION_FOR_RESTORE = None
            raise GateFailure("desktop_session_changed")
        if current.active == "yes" and current.state == "active" and current.locked == "no":
            verified = current
            break
        time.sleep(0.25)
    if verified is None:
        if was_locked and not restore_created_session(
                session.session_id, expected_display, session.remote,
                run, session.uid):
            ACTIVE_SESSION_FOR_RESTORE = None
            raise GateFailure("desktop_session_lock_restore_failed")
        ACTIVE_SESSION_FOR_RESTORE = None
        raise GateFailure("desktop_session_unlock_unverified")
    return {
        "session_id": verified.session_id,
        "name": verified.name,
        "uid": verified.uid,
        "display": verified.display,
        "type": verified.session_type,
        "remote": verified.remote,
        "was_locked": was_locked,
    }


def restore_created_session(
    session_id: str, expected_display: str, expected_remote: str,
    run: Runner = loginctl, expected_uid: str | None = None,
) -> bool:
    """Restore lock state for an owned DCV-created X11 session only."""
    if (not SESSION_ID.fullmatch(session_id)
            or not re.fullmatch(r":[0-9]+(?:\.[0-9]+)?", expected_display)
            or expected_remote not in {"yes", "no"}):
        return False
    deadline = time.monotonic() + 12.0
    try:
        sessions = active_graphical_sessions(run, deadline)
        matches = [session for session in sessions if session.session_id == session_id]
        if len(matches) != 1 or len(sessions) != 1:
            return False
        session = matches[0]
        if (session.name != "ubuntu" or session.session_type != "x11"
                or session.display != expected_display
                or session.remote != expected_remote
                or (expected_uid is not None and session.uid != expected_uid)):
            return False
        if session.locked == "yes":
            return True
        if session.locked != "no":
            return False
        rc, _ = run(["lock-session", session_id], 5.0)
        if rc != 0:
            return False
        restored = read_session(session_id, run, deadline)
        return (restored.identity == session.identity and restored.active == "yes"
                and restored.state == "active" and restored.locked == "yes")
    except GateFailure:
        return False


class FakeLoginctl:
    def __init__(self, sessions: dict[str, dict[str, str]], *, fail_unlock: bool = False,
                 change_identity_on_unlock: bool = False,
                 fail_unlock_after_change: bool = False,
                 fail_lock: bool = False) -> None:
        self.sessions = sessions
        self.fail_unlock = fail_unlock
        self.change_identity_on_unlock = change_identity_on_unlock
        self.fail_unlock_after_change = fail_unlock_after_change
        self.fail_lock = fail_lock
        self.calls: list[list[str]] = []

    def __call__(self, args: list[str], _timeout: float) -> tuple[int, str]:
        self.calls.append(args)
        if args[:1] == ["list-sessions"]:
            return 0, "".join(f"{session_id} 1000 ubuntu seat0\n" for session_id in self.sessions)
        if args[:1] == ["show-session"] and len(args) >= 2:
            session_id = args[1]
            record = self.sessions.get(session_id)
            if record is None:
                return 1, ""
            properties = [args[i + 1] for i, arg in enumerate(args[:-1]) if arg == "-p"]
            return 0, "".join(f"{record.get(key, '')}\n" for key in properties)
        if args[:1] == ["unlock-session"] and len(args) == 2:
            if self.fail_unlock and not self.fail_unlock_after_change:
                return 1, ""
            self.sessions[args[1]]["LockedHint"] = "no"
            if self.change_identity_on_unlock:
                self.sessions[args[1]]["Display"] = ":9"
            return (1 if self.fail_unlock_after_change else 0), ""
        if args[:1] == ["lock-session"] and len(args) == 2:
            if self.fail_lock:
                return 1, ""
            self.sessions[args[1]]["LockedHint"] = "yes"
            return 0, ""
        return 1, ""


def _record(*, locked: str = "no", name: str = "ubuntu", active: str = "yes",
            state: str = "active", session_type: str = "x11", display: str = ":0",
            remote: str = "yes", session_class: str = "user") -> dict[str, str]:
    return {
        "Name": name, "User": "1000", "Active": active, "State": state,
        "Type": session_type, "Display": display, "LockedHint": locked,
        "Class": session_class, "Remote": remote,
    }


def self_test() -> None:
    def expect(blocker: str, action: Callable[[], object]) -> None:
        try:
            action()
        except GateFailure as exc:
            assert exc.blocker == blocker, (exc.blocker, blocker)
        else:
            raise AssertionError(f"expected {blocker}")

    expect("desktop_session_missing", lambda: ensure_unlocked(FakeLoginctl({})))
    expect("desktop_session_ambiguous", lambda: ensure_unlocked(FakeLoginctl({
        "a1": _record(), "a2": _record(display=":1"),
    })))
    expect("desktop_session_not_accepted", lambda: ensure_unlocked(FakeLoginctl({
        "a1": _record(name="other"),
    })))
    expect("desktop_session_lock_state_unknown", lambda: ensure_unlocked(FakeLoginctl({
        "a1": _record(locked="unknown"),
    })))
    already_unlocked = FakeLoginctl({"a1": _record()})
    assert ensure_unlocked(already_unlocked)["was_locked"] is False
    assert not any(call[0] == "unlock-session" for call in already_unlocked.calls)

    locked = FakeLoginctl({"a1": _record(locked="yes")})
    result = ensure_unlocked(locked)
    assert result["was_locked"] is True
    assert any(call == ["unlock-session", "a1"] for call in locked.calls)
    assert restore_locked_session("a1", locked)
    assert locked.sessions["a1"]["LockedHint"] == "yes"

    failed_unlock = FakeLoginctl({"a1": _record(locked="yes")}, fail_unlock=True)
    expect("desktop_session_unlock_failed", lambda: ensure_unlocked(failed_unlock))
    assert failed_unlock.sessions["a1"]["LockedHint"] == "yes"
    failed_after_change = FakeLoginctl(
        {"a1": _record(locked="yes")}, fail_unlock=True, fail_unlock_after_change=True,
    )
    expect("desktop_session_unlock_failed", lambda: ensure_unlocked(failed_after_change))
    assert failed_after_change.sessions["a1"]["LockedHint"] == "yes"
    changed = FakeLoginctl({"a1": _record(locked="yes")}, change_identity_on_unlock=True)
    expect("desktop_session_lock_restore_failed", lambda: ensure_unlocked(changed))
    assert not any(call == ["lock-session", "a1"] for call in changed.calls)
    assert changed.sessions["a1"]["Display"] == ":9"
    assert not restore_locked_session("a1", FakeLoginctl(
        {"a1": _record(locked="no")}, fail_lock=True,
    ))
    display_mismatch_restore = FakeLoginctl({"a1": _record(locked="no")})
    expected_other_display = ("a1", "ubuntu", "1000", "x11", ":9", "user", "yes")
    assert not restore_locked_session(
        "a1", display_mismatch_restore, expected_other_display,
    )
    assert not any(call[0] == "lock-session" for call in display_mismatch_restore.calls)

    # A new DCV virtual session may be reported Remote=no. Only the distinct
    # creation path accepts it, and only when its display is the exact DCV
    # display; the existing reuse path stays strict.
    created_remote_no = FakeLoginctl({"a1": _record(locked="yes", remote="no")})
    created_record = ensure_unlocked_created(created_remote_no, ":0")
    assert created_record["remote"] == "no" and created_record["was_locked"] is True
    assert created_remote_no.sessions["a1"]["LockedHint"] == "no"
    assert restore_created_session("a1", ":0", "no", created_remote_no, "1000")
    assert created_remote_no.sessions["a1"]["LockedHint"] == "yes"
    mismatch_display = FakeLoginctl({"a1": _record(remote="no")})
    expect("desktop_session_not_accepted", lambda: ensure_unlocked_created(mismatch_display, ":1"))
    expect("desktop_session_not_accepted", lambda: ensure_unlocked(mismatch_display))
    print("session unlock controls: pass (no live loginctl calls)")


def write_private_state(path: str, record: dict[str, object], run: Runner) -> None:
    global ACTIVE_SESSION_FOR_RESTORE
    state_path = os.path.abspath(path)
    temporary = state_path + ".tmp"
    payload = json.dumps(record, sort_keys=True, separators=(",", ":")).encode() + b"\n"
    fd = -1
    try:
        if os.path.lexists(state_path):
            raise OSError("state file already exists")
        fd = os.open(temporary, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
        with os.fdopen(fd, "wb") as stream:
            fd = -1
            stream.write(payload)
            stream.flush()
            os.fsync(stream.fileno())
        os.replace(temporary, state_path)
        ACTIVE_SESSION_FOR_RESTORE = None
    except OSError:
        if record.get("was_locked") is True:
            if not restore_locked_session(str(record.get("session_id", "")), run):
                ACTIVE_SESSION_FOR_RESTORE = None
                raise GateFailure("desktop_session_lock_restore_failed") from None
        ACTIVE_SESSION_FOR_RESTORE = None
        raise GateFailure("session_state_record_failed") from None
    finally:
        if fd >= 0:
            os.close(fd)
        try:
            os.unlink(temporary)
        except FileNotFoundError:
            pass


def handle_signal(signum: int, _frame: object) -> None:
    active = ACTIVE_SESSION_FOR_RESTORE
    if active is not None and active[1] and not restore_locked_session(active[0], loginctl):
        os.write(1, b"desktop_session_lock_restore_failed\n")
    else:
        os.write(1, b"desktop_session_gate_interrupted\n")
    os._exit(22)


def main() -> int:
    parser = argparse.ArgumentParser(add_help=False)
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--ensure-unlocked", action="store_true")
    group.add_argument("--restore-session")
    group.add_argument("--self-test", action="store_true")
    parser.add_argument("--state-file")
    args = parser.parse_args()
    if args.self_test:
        self_test()
        return 0
    if os.geteuid() != 0:
        print("session gate requires root", file=sys.stderr)
        return 22
    if args.restore_session:
        if not SESSION_ID.fullmatch(args.restore_session):
            print("session state restoration failed", file=sys.stderr)
            return 22
        if not restore_locked_session(args.restore_session, loginctl):
            print("session state restoration failed", file=sys.stderr)
            return 22
        return 0
    if not args.state_file:
        print("session state file required", file=sys.stderr)
        return 22
    try:
        for signal_number in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP):
            signal.signal(signal_number, handle_signal)
        record = ensure_unlocked()
        write_private_state(args.state_file, record, loginctl)
        print('{"ready":true}')
        return 0
    except GateFailure as exc:
        print(exc.blocker)
        return 22


if __name__ == "__main__":
    raise SystemExit(main())

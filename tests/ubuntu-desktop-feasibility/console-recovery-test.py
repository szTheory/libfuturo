#!/usr/bin/env python3
"""Offline checks for the original-VM console replacement and recovery."""

import json
import os
from pathlib import Path
import runpy
from tempfile import TemporaryDirectory

recovery = runpy.run_path(str(Path(__file__).with_name("session-recovery.py")))
_dcv_list = recovery["_dcv_list"]
_deadline = recovery["_deadline"]
RecoveryFailure = recovery["RecoveryFailure"]
LIST_RE = recovery["LIST_RE"]
FakeWorld = recovery["FakeWorld"]
_dcv_record = recovery["_dcv_record"]
_initial_state = recovery["_initial_state"]
_write_state = recovery["_write_state"]
_read_state = recovery["_read_state"]
cleanup = recovery["cleanup"]


def main():
    no_sessions = "There are no sessions available."
    for output in (no_sessions, no_sessions + "\n"):
        assert _dcv_list(lambda _argv, _timeout: (0, output), _deadline()) == []
    for output in ("", no_sessions + "\nwarning", " " + no_sessions):
        try:
            _dcv_list(lambda _argv, _timeout: (0, output), _deadline())
        except RecoveryFailure as error:
            assert error.blocker == "dcv_inventory_invalid"
        else:
            raise AssertionError("noncanonical inventory was accepted")
    for line in (
        "Session: 'lfp8-example'  (owner: ubuntu  type: virtual name: 'probe')",
        'Session: "lfp8-example"(owner:ubuntu type:virtual name: "test probe")',
    ):
        assert LIST_RE.fullmatch(line)
        assert not LIST_RE.fullmatch(line + " unexpected")
    for original_present in (False, True):
        with TemporaryDirectory() as raw:
            state_file = Path(raw) / "session.json"
            sandbox = FakeWorld(sessions=[_dcv_record()] if original_present else [])
            state = _initial_state(
                action="created", session_id="lfp8-test", dcv_type="virtual",
                xdcv="present", prior_console_id="console",
            )
            _write_state(state_file, state, create=True, owner_uid=os.getuid())
            assert cleanup(str(state_file), sandbox, test_owner_uid=os.getuid())
            assert not state_file.exists()
            assert [item["id"] for item in sandbox.dcv] == ["console"]
            assert sum(call[:2] == ["dcv", "create-session"] for call in sandbox.calls) == int(not original_present)

    with TemporaryDirectory() as raw:
        state_file = Path(raw) / "session.json"
        sandbox = FakeWorld()
        state = _initial_state(
            action="created", session_id="lfp8-test", dcv_type="virtual",
            xdcv="present", prior_console_id="console",
        )
        _write_state(state_file, state, create=True, owner_uid=os.getuid())

        def invisible_restore(argv: list[str], timeout: float) -> tuple[int, str]:
            if argv[:2] == ["dcv", "create-session"]:
                sandbox.calls.append(argv)
                return 1, ""
            return sandbox(argv, timeout)

        for blocker in ("dcv_console_restore_unverified", "dcv_console_restore_ambiguous"):
            try:
                cleanup(str(state_file), invisible_restore, test_owner_uid=os.getuid())
            except RecoveryFailure as error:
                assert error.cleanup and error.blocker == blocker
            else:
                raise AssertionError("unverified restore passed")
            assert _read_state(state_file, owner_uid=os.getuid())["phase"] == "console_restore_dispatched"
        assert sum(call[:2] == ["dcv", "create-session"] for call in sandbox.calls) == 1

    with TemporaryDirectory() as raw:
        state_file = Path(raw) / "session.json"
        world = FakeWorld(sessions=[_dcv_record(session_id="lfp8-test", session_type="virtual", display=":2")])
        state = _initial_state(
            action="created", session_id="lfp8-test", dcv_type="virtual",
            xdcv="present", prior_console_id="console",
        )
        state["phase"] = "create_dispatched"
        _write_state(state_file, state, create=True, owner_uid=os.getuid())
        assert cleanup(str(state_file), world, test_owner_uid=os.getuid())
        assert world.closed == ["lfp8-test"] and [item["id"] for item in world.dcv] == ["console"]
        assert not state_file.exists()

    def corroborate(argv, _timeout):
        if argv == ["dcv", "list-sessions"]:
            return 0, ""
        if argv[:2] == ["dcv", "describe-session"]:
            return 1, ""
        if argv == ["dcv", "list-endpoints"]:
            return 0, "TCP 8443"
        raise AssertionError(argv)

    assert _dcv_list(corroborate, _deadline(), after_close="lfp8-test") == []

    def conflicting_console(argv, timeout):
        if argv == ["dcv", "describe-session", "console", "--json"]:
            return 0, "{}"
        return corroborate(argv, timeout)

    try:
        _dcv_list(conflicting_console, _deadline(), after_close="lfp8-test")
    except RecoveryFailure as error:
        assert error.blocker == "dcv_inventory_invalid"
    else:
        raise AssertionError("conflicting describe did not block")
    with TemporaryDirectory() as raw:
        directory = Path(raw)
        state_file = directory / "session.json"
        world = FakeWorld(sessions=[_dcv_record()])
        clock = recovery["FakeClock"]()
        described_without_display = False

        def startup(argv, timeout):
            nonlocal described_without_display
            status, output = world(argv, timeout)
            if (argv[:2] == ["dcv", "describe-session"] and argv[2].startswith("lfp8-")
                    and status == 0 and not described_without_display):
                described_without_display = True
                value = json.loads(output)
                value["x11-display"] = ""
                return status, json.dumps(value)
            return status, output

        result = recovery["prepare"](
            str(state_file), startup, world.which, clock.sleep, clock.now,
            replace_idle_console=True, test_owner_uid=os.getuid(),
        )
        assert described_without_display and result["action"] == "created"
        assert cleanup(str(state_file), world, test_owner_uid=os.getuid())
        assert [item["id"] for item in world.dcv] == ["console"]

    with TemporaryDirectory() as raw:
        world = FakeWorld(sessions=[_dcv_record()])
        clock = recovery["FakeClock"]()
        state_path = Path(raw) / "session.json"
        try:
            recovery["prepare"](str(state_path), world, world.which, clock.sleep, clock.now,
                                test_owner_uid=os.getuid())
        except RecoveryFailure as error:
            assert error.blocker == "dcv_console_replacement_not_enabled"
        else:
            raise AssertionError("the runner can replace a console without opt-in")
        assert not world.closed and not world.created
    print("Console parser and verified restoration controls passed.")


if __name__ == "__main__":
    main()

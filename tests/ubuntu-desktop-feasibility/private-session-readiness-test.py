#!/usr/bin/env python3
"""Read-only readiness and privacy controls for the Phase 8 desktop probe."""
from __future__ import annotations

from datetime import datetime
import json
from pathlib import Path
import runpy
import re
import unittest


RECOVERY_PATH = Path(__file__).with_name("session-recovery.py")
recovery = runpy.run_path(str(RECOVERY_PATH), run_name="libfuturo_readiness_tests")
checker = runpy.run_path(
    str(RECOVERY_PATH.parents[2] / "scripts/check-ubuntu-desktop-feasibility.py"),
    run_name="libfuturo_readiness_checker_tests",
)


FIELDS = {
    "schema", "observed_at", "status", "blocker", "dcv_inventory",
    "dcv_session_count", "dcv_console_count", "dcv_virtual_count",
    "dcv_owner_state", "connected_clients", "active_graphical_sessions",
    "x11_session", "desktop_lock_state", "display_match", "xdcv",
    "candidate_branch",
}


def validate(record: object) -> dict[str, object]:
    if not isinstance(record, dict) or set(record) != FIELDS:
        raise ValueError("readiness schema mismatch")
    if record["schema"] != recovery["READINESS_SCHEMA"]:
        raise ValueError("readiness schema mismatch")
    if not isinstance(record["observed_at"], str) or re.fullmatch(
        r"[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z",
        record["observed_at"],
    ) is None:
        raise ValueError("readiness timestamp invalid")
    datetime.strptime(record["observed_at"], "%Y-%m-%dT%H:%M:%SZ")
    for key in ("dcv_session_count", "dcv_console_count", "dcv_virtual_count",
                "active_graphical_sessions"):
        if type(record[key]) is not int or not 0 <= record[key] <= 512:
            raise ValueError("readiness count invalid")
    enums = {
        "status": {"ready", "blocked"},
        "blocker": recovery["READINESS_BLOCKERS"],
        "dcv_inventory": {"valid", "empty", "invalid", "unavailable", "unknown"},
        "dcv_owner_state": {"none", "ubuntu_only", "other", "mixed", "unknown"},
        "connected_clients": {"none", "present", "unknown"},
        "x11_session": {"active", "absent", "ambiguous", "unsupported", "unknown"},
        "desktop_lock_state": {"locked", "unlocked", "unknown"},
        "display_match": {"yes", "no", "not_applicable", "unknown"},
        "xdcv": {"present", "missing", "not_required", "unknown"},
        "candidate_branch": {"reuse_existing", "create_virtual",
                             "close_idle_console_create_virtual", "stop"},
    }
    if any(record[key] not in accepted for key, accepted in enums.items()):
        raise ValueError("readiness enum invalid")
    if ((record["status"] == "ready") != (record["blocker"] == "none")
            or (record["status"] == "ready") == (record["candidate_branch"] == "stop")):
        raise ValueError("readiness decision inconsistent")
    if record["dcv_session_count"] != record["dcv_console_count"] + record["dcv_virtual_count"]:
        raise ValueError("readiness DCV counts inconsistent")
    if record["dcv_inventory"] == "empty" and record["dcv_session_count"] != 0:
        raise ValueError("empty DCV inventory has sessions")
    if record["dcv_inventory"] == "valid" and record["dcv_session_count"] == 0:
        raise ValueError("valid DCV inventory is empty")
    return checker["validate_private_session_readiness_record"](record)


def validate_diagnostic(record: object) -> dict[str, object]:
    return checker["validate_private_dcv_inventory_diagnostic_record"](record)


class ReadinessTests(unittest.TestCase):
    def inspect(self, world):
        return validate(recovery["inspect_readiness"](
            world, world.which, recovery["FakeClock"]().now,
        ))

    @staticmethod
    def assert_read_only(test: unittest.TestCase, world) -> None:
        mutating = {"close-session", "create-session", "lock-session", "unlock-session"}
        test.assertFalse(any(len(call) > 1 and call[1] in mutating for call in world.calls))

    def test_reports_one_exact_idle_console_for_reuse_without_disclosing_identity(self) -> None:
        world = recovery["FakeWorld"](
            sessions=[recovery["_dcv_record"]()],
            login_records={"1": recovery["_login_record"](locked="yes")},
        )
        record = self.inspect(world)
        self.assertEqual(record["status"], "ready")
        self.assertEqual(record["candidate_branch"], "reuse_existing")
        self.assertEqual(record["desktop_lock_state"], "locked")
        self.assertEqual(record["display_match"], "yes")
        self.assertEqual(record["dcv_owner_state"], "ubuntu_only")
        self.assertNotIn("session_id", record)
        self.assertNotIn("display", record)
        self.assertNotIn("owner", record)
        self.assert_read_only(self, world)

    def test_empty_guest_is_ready_for_virtual_session_only_when_xdcv_exists(self) -> None:
        ready = recovery["FakeWorld"]()
        record = self.inspect(ready)
        self.assertEqual(record["candidate_branch"], "create_virtual")
        self.assertEqual(record["xdcv"], "present")
        self.assert_read_only(self, ready)

        missing = recovery["FakeWorld"](xdcv=False)
        blocked = self.inspect(missing)
        self.assertEqual(blocked["blocker"], "virtual_session_support_unavailable")
        self.assertEqual(blocked["candidate_branch"], "stop")
        self.assert_read_only(self, missing)

    def test_only_one_idle_ubuntu_console_can_select_close_then_create(self) -> None:
        world = recovery["FakeWorld"](sessions=[recovery["_dcv_record"]()])
        record = self.inspect(world)
        self.assertEqual(record["status"], "ready")
        self.assertEqual(record["candidate_branch"], "close_idle_console_create_virtual")
        self.assertEqual(record["connected_clients"], "none")
        self.assert_read_only(self, world)

    def test_strict_parser_refuses_bad_duplicate_connected_and_ambiguous_state(self) -> None:
        cases = (
            (recovery["FakeWorld"](malformed_list=True), "dcv_inventory_invalid"),
            (recovery["FakeWorld"](
                sessions=[recovery["_dcv_record"]()], duplicate_list=True,
            ), "dcv_inventory_invalid"),
            (recovery["FakeWorld"](
                sessions=[recovery["_dcv_record"](connections=1)],
            ), "dcv_client_connected"),
            (recovery["FakeWorld"](
                sessions=[recovery["_dcv_record"](), recovery["_dcv_record"](session_id="other")],
            ), "dcv_session_ambiguous"),
        )
        for world, blocker in cases:
            with self.subTest(blocker=blocker):
                record = self.inspect(world)
                self.assertEqual(record["status"], "blocked")
                self.assertEqual(record["blocker"], blocker)
                self.assertEqual(record["candidate_branch"], "stop")
                self.assert_read_only(self, world)

    def test_strict_parser_rejects_falsey_non_string_x11_fields(self) -> None:
        for field in ("display", "authority"):
            for malformed in (0, False, None):
                session = recovery["_dcv_record"]()
                session[field] = malformed
                world = recovery["FakeWorld"](sessions=[session])
                with self.subTest(field=field, malformed=malformed):
                    record = self.inspect(world)
                    self.assertEqual(record["status"], "blocked")
                    self.assertEqual(record["blocker"], "dcv_inventory_invalid")
                    self.assertEqual(record["dcv_inventory"], "invalid")
                    self.assertEqual(record["candidate_branch"], "stop")
                    self.assert_read_only(self, world)

    def test_inventory_diagnostic_reports_only_fixed_parser_stages(self) -> None:
        base_line = "Session: console (owner:ubuntu type:console name:'desktop')\n"
        base_description = {
            "id": "console", "owner": "ubuntu", "type": "console",
            "num-of-connections": 0, "x11-display": ":0",
            "x11-authority": "/run/user/1000/dcv/session.xauth",
        }

        class Runner:
            def __init__(self, lines=base_line, list_rc=0, describe=base_description,
                         describe_rc=0, raised=None):
                self.lines = lines
                self.list_rc = list_rc
                self.describe = describe
                self.describe_rc = describe_rc
                self.raised = raised
                self.calls = []

            def __call__(self, argv, _timeout):
                self.calls.append(list(argv))
                if self.raised is not None:
                    raise self.raised
                if argv == ["dcv", "list-sessions"]:
                    return self.list_rc, self.lines
                if argv[:2] == ["dcv", "describe-session"]:
                    if self.describe_rc != 0:
                        return self.describe_rc, ""
                    if isinstance(self.describe, str):
                        return 0, self.describe
                    return 0, json.dumps(self.describe)
                raise AssertionError(argv)

        def inspect(runner, clock=None):
            now = recovery["FakeClock"]().now if clock is None else clock
            record = validate_diagnostic(recovery["inspect_dcv_inventory_diagnostic"](
                runner, now,
            ))
            self.assertNotIn("console", json.dumps(record))
            self.assertNotIn("desktop", json.dumps(record))
            return record

        valid = inspect(Runner())
        self.assertEqual((valid["status"], valid["detail"], valid["session_count"]),
                         ("valid", "none", 1))
        unnamed_line = "Session: console (owner:ubuntu type:console)\n"
        unnamed = inspect(Runner(lines=unnamed_line))
        self.assertEqual((unnamed["status"], unnamed["detail"], unnamed["session_count"]),
                         ("valid", "none", 1))
        for quote in ("'", '"'):
            quoted_line = (
                f"Session: {quote}console{quote} "
                "(owner:ubuntu type:console name:'desktop')\n"
            )
            quoted = inspect(Runner(lines=quoted_line))
            self.assertEqual((quoted["status"], quoted["detail"], quoted["session_count"]),
                             ("valid", "none", 1))
        cases = (
            (Runner(list_rc=1), "dcv_inventory_unavailable", "list_command_failed"),
            (Runner(describe_rc=1), "dcv_inventory_unavailable", "describe_command_failed"),
            (Runner(lines="bad line\n"), "dcv_inventory_invalid", "list_prefix_variant"),
            (Runner(lines=base_line + base_line), "dcv_inventory_invalid", "duplicate_session_id"),
            (Runner(describe="{"), "dcv_inventory_invalid", "describe_json_invalid"),
            (Runner(describe={**base_description, "id": "other"}),
             "dcv_inventory_invalid", "describe_fields_invalid"),
            (Runner(describe={**base_description, "x11-display": False}),
             "dcv_inventory_invalid", "display_type_invalid"),
            (Runner(describe={**base_description, "x11-display": "bad"}),
             "dcv_inventory_invalid", "display_format_invalid"),
            (Runner(describe={**base_description, "x11-authority": None}),
             "dcv_inventory_invalid", "authority_type_invalid"),
            (Runner(lines="x" * (recovery["MAX_CONTROL_OUTPUT_BYTES"] + 1)),
             "dcv_inventory_too_large", "list_output_too_large"),
            (Runner(describe="x" * 16385),
             "dcv_inventory_invalid", "describe_output_too_large"),
            (Runner(raised=recovery["RecoveryFailure"]("session_control_unavailable")),
             "session_control_unavailable", "unknown"),
        )
        for runner, blocker, detail in cases:
            with self.subTest(blocker=blocker, detail=detail):
                record = inspect(runner)
                self.assertEqual(record["status"], "blocked")
                self.assertEqual(record["blocker"], blocker)
                self.assertEqual(record["detail"], detail)
                self.assertEqual(record["session_count"], 0)

        line_cases = (
            ("\n", "list_line_blank"),
            ("Session:console (owner:ubuntu type:console name:'')\n", "list_prefix_spacing"),
            ("Processing command 'list-sessions'\n", "list_command_banner"),
            ('{"sessions":[]}\n', "list_json_text"),
            ("Session: 'bad/id' (owner:ubuntu type:console name:'')\n",
             "list_session_id_shape_invalid"),
            ("Session: 'console (owner:ubuntu type:console name:'')\n",
             "list_session_id_quoted"),
            ('Session: \'console" (owner:ubuntu type:console name:\'\')\n',
             "list_session_id_quoted"),
            ("Session: 'console'(owner:ubuntu type:console name:'')\n",
             "list_field_spacing"),
            ("Session: 'console'\n", "list_owner_field_missing"),
            ("Session:  console (owner:ubuntu type:console name:'')\n", "list_field_spacing"),
            ("Session: bad/id (owner:ubuntu type:console name:'')\n",
             "list_session_id_shape_invalid"),
            ("Session: console\n", "list_owner_field_missing"),
            ("Session: console (owner: ubuntu type:console name:'')\n",
             "list_owner_spacing"),
            ("Session: console (owner:ubuntu)\n", "list_type_field_missing"),
            ("Session: console (owner:ubuntu type:other name:'')\n",
             "list_session_type_invalid"),
            ("Session: console (owner:ubuntu type:console name:'open\n",
             "list_name_terminator_invalid"),
            ("Session: console (owner:ubuntu type:console name:'owner's')\n",
             "list_name_quote_variant"),
            ("Session: console (owner:ubuntu type:console name:'" + "x" * 257 + "')\n",
             "list_name_too_long"),
        )
        for line, detail in line_cases:
            with self.subTest(detail=detail):
                record = inspect(Runner(lines=line))
                self.assertEqual((record["blocker"], record["detail"]),
                                 ("dcv_inventory_invalid", detail))

        ticks = iter((0.0, 46.0))
        timeout = inspect(Runner(), lambda: next(ticks))
        self.assertEqual((timeout["blocker"], timeout["detail"]),
                         ("dcv_inventory_timeout", "timeout"))

        with self.assertRaises(Exception):
            validate_diagnostic({**valid, "instance_id": "private"})
        with self.assertRaises(Exception):
            validate_diagnostic({**valid, "detail": "raw command output"})
        for blocker in ("eic_push_failed", "ssh_transport_failed", "ssm_heartbeat_stale"):
            blocked = {**valid, "status": "blocked", "blocker": blocker,
                       "detail": "unknown", "session_count": 0}
            self.assertEqual(validate_diagnostic(blocked), blocked)

    def test_logind_ambiguity_and_display_mismatch_are_blocked(self) -> None:
        ambiguous = recovery["FakeWorld"](
            sessions=[recovery["_dcv_record"]()],
            login_records={
                "1": recovery["_login_record"](),
                "2": recovery["_login_record"](display=":1"),
            },
        )
        self.assertEqual(self.inspect(ambiguous)["blocker"], "desktop_session_ambiguous")
        self.assert_read_only(self, ambiguous)

        mismatch = recovery["FakeWorld"](
            sessions=[recovery["_dcv_record"]()],
            login_records={"1": recovery["_login_record"](display=":1")},
        )
        self.assertEqual(self.inspect(mismatch)["blocker"], "dcv_session_not_accepted")
        self.assert_read_only(self, mismatch)

    def test_loose_json_shape_does_not_explain_strict_inventory_failure(self) -> None:
        class MismatchWorld:
            def __init__(self):
                self.calls = []
                self.xdcv = True

            def __call__(self, argv, _timeout):
                self.calls.append(list(argv))
                if argv == ["dcv", "list-sessions", "--json"]:
                    return 0, json.dumps({"Sessions": [{"id": "console"}]})
                if argv == ["dcv", "list-sessions"]:
                    return 0, "unexpected format\n"
                return 1, ""

            def which(self, name):
                return "/usr/bin/Xdcv" if name == "Xdcv" and self.xdcv else None

        world = MismatchWorld()
        loose = json.loads(world(["dcv", "list-sessions", "--json"], 8)[1])
        sessions = loose.get("Sessions")
        self.assertEqual("valid" if isinstance(sessions, list) and sessions else "empty", "valid")
        record = validate(recovery["inspect_readiness"](
            world, world.which, recovery["FakeClock"]().now,
        ))
        self.assertEqual(record["dcv_inventory"], "invalid")
        self.assertEqual(record["blocker"], "dcv_inventory_invalid")
        self.assertEqual(record["candidate_branch"], "stop")

    def test_validator_rejects_raw_identity_and_inconsistent_counts(self) -> None:
        base = self.inspect(recovery["FakeWorld"]())
        self.assertEqual(checker["validate_private_session_readiness_record"](base), base)
        with self.assertRaises(ValueError):
            validate({**base, "instance_id": "i-0123456789abcdef0"})
        with self.assertRaises(ValueError):
            validate({**base, "dcv_console_count": 1})

    def test_validator_rejects_impossible_ready_branch_combinations(self) -> None:
        reuse = self.inspect(recovery["FakeWorld"](
            sessions=[recovery["_dcv_record"]()],
            login_records={"1": recovery["_login_record"](locked="yes")},
        ))
        empty = self.inspect(recovery["FakeWorld"]())
        close = self.inspect(recovery["FakeWorld"](
            sessions=[recovery["_dcv_record"]()],
        ))
        invalid = (
            {**reuse, "active_graphical_sessions": 0},
            {**reuse, "dcv_owner_state": "other"},
            {**reuse, "dcv_console_count": 0, "dcv_virtual_count": 1,
             "xdcv": "not_required"},
            {**empty, "active_graphical_sessions": 1},
            {**empty, "x11_session": "active"},
            {**empty, "dcv_owner_state": "ubuntu_only"},
            {**close, "active_graphical_sessions": 1},
            {**close, "x11_session": "active", "display_match": "yes"},
            {**close, "dcv_console_count": 0, "dcv_virtual_count": 1},
        )
        for record in invalid:
            with self.subTest(branch=record["candidate_branch"], record=record):
                with self.assertRaises(Exception):
                    checker["validate_private_session_readiness_record"](record)
                with self.assertRaises(Exception):
                    validate(record)

    def test_xdcv_diagnostic_sanitizes_package_and_executable_checks(self) -> None:
        class Runner:
            def __init__(self, rc=0, output="install ok installed", raised=None):
                self.rc = rc
                self.output = output
                self.raised = raised
                self.calls = []

            def __call__(self, argv, timeout):
                self.calls.append((list(argv), timeout))
                if self.raised is not None:
                    raise self.raised
                return self.rc, self.output

        cases = (
            (Runner(), lambda _name: "/usr/bin/Xdcv", "installed", "present"),
            (Runner(), lambda _name: None, "installed", "missing"),
            (Runner(output="deinstall ok config-files"), lambda _name: None,
             "not_installed", "missing"),
            (Runner(rc=1, output=""), lambda _name: None, "no_record", "missing"),
            (Runner(output="unrecognized package output"), lambda _name: None,
             "unexpected", "missing"),
            (Runner(raised=recovery["RecoveryFailure"]("session_control_unavailable")),
             lambda _name: None, "unavailable", "missing"),
            (Runner(), lambda _name: (_ for _ in ()).throw(RuntimeError()),
             "installed", "unknown"),
        )
        for runner, which, expected_package, expected_executable in cases:
            with self.subTest(package=expected_package, executable=expected_executable):
                record = recovery["inspect_xdcv_support_diagnostic"](
                    runner, which, observed_at="2026-12-05T00:00:00Z",
                )
                self.assertEqual(record["package_query"], expected_package)
                self.assertEqual(record["xdcv_executable"], expected_executable)
                self.assertEqual(checker["validate_private_xdcv_diagnostic_record"](record), record)
                self.assertNotIn("nice-xdcv", json.dumps(record))
                self.assertEqual(runner.calls,
                                 [(["dpkg-query", "-W", "-f=${Status}", "nice-xdcv"], 5.0)])
        invalid = {
            "schema": recovery["XDCV_SUPPORT_DIAGNOSTIC_SCHEMA"],
            "observed_at": "2026-12-05T00:00:00Z",
            "package_query": "raw-output", "xdcv_executable": "present",
        }
        with self.assertRaises(Exception):
            checker["validate_private_xdcv_diagnostic_record"](invalid)

if __name__ == "__main__":
    unittest.main()

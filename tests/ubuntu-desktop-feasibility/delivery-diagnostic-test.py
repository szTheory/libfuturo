#!/usr/bin/env python3
"""Exercise Phase 8 delivery diagnostics in disposable checkouts."""

from __future__ import annotations

import argparse
import copy
import hashlib
import importlib.util
import io
import json
import os
from pathlib import Path
import socket
import shutil
import subprocess
import sys
import tempfile
import unittest
from contextlib import redirect_stdout
from unittest.mock import patch


ROOT = Path(__file__).resolve().parents[2]
SCRIPT = ROOT / "scripts/check-ubuntu-desktop-feasibility.py"
PHASE = ROOT / ".planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility"
ATTEMPT3_SHA256 = "9c3bf461f26573ede372ba727d52c6ce3dc06fd67a5a17c8f67bc05531b97433"
PRIOR_EVIDENCE_SHA256 = {
    "desktop-feasibility.json": "2040ded31f602861da2286df6cc38f3fb23d621b37095983512078c8ad0a1f6a",
    "desktop-feasibility-replacement.json": "cb3e241c57152b3f5f7b3de53664a692b226dd9f7cc6c6a8d795fd6f3918b7fb",
    "desktop-feasibility-replacement-attempt-2.json": "fdd16eb8ead779c3d5cc634a3b479d4f5735bcdf3096dd8a65ffb2149293930c",
    "desktop-feasibility-replacement-attempt-3.json": ATTEMPT3_SHA256,
}
DIAGNOSTIC_RELATIVE = Path(
    ".planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility"
    "/evidence/desktop-feasibility-delivery-diagnostic.json"
)


def diagnostic_fixture(*, heartbeat_state: str = "verified") -> dict[str, object]:
    """Return one bounded synthetic result; no live service data is used."""
    heartbeat_fields: dict[str, object] = {
        "state": heartbeat_state,
        "ping_status": "Online" if heartbeat_state == "verified" else None,
        "last_ping_at": "2026-12-03T22:58:00Z" if heartbeat_state == "verified" else None,
    }
    return {
        "schema": "libfuturo.phase8.delivery-diagnostic.v1",
        "observed_at": "2026-12-03T23:00:00Z",
        "attempt_3_evidence_sha256": ATTEMPT3_SHA256,
        "invocation": {
            "state": "verified",
            "status": "Failed",
            "status_details": "Delivery Timed Out",
            "response_code": -1,
        },
        "ec2": {
            "state": "verified",
            "lifecycle": "running",
            "system_status": "ok",
            "instance_status": "ok",
        },
        "heartbeat": heartbeat_fields,
        "console": {
            "state": "not_observed",
            "buffer_observed_at": None,
            "marker": None,
        },
        "outcome": "eligible" if heartbeat_state == "verified" else "blocked",
        "blocker": None if heartbeat_state == "verified" else "heartbeat.unavailable",
        "send_count": 0,
        "candidate_selected": False,
    }


def disposable_checkout(path: Path) -> Path:
    checkout = path / "checkout"
    (checkout / "scripts").mkdir(parents=True)
    shutil.copy2(SCRIPT, checkout / "scripts/check-ubuntu-desktop-feasibility.py")
    shutil.copytree(ROOT / "tests/ubuntu-desktop-feasibility", checkout / "tests/ubuntu-desktop-feasibility")

    evidence_dir = checkout / DIAGNOSTIC_RELATIVE.parent
    evidence_dir.mkdir(parents=True)
    source_evidence_dir = PHASE / "evidence"
    for filename in (
        "desktop-feasibility.json",
        "desktop-feasibility-replacement.json",
        "desktop-feasibility-replacement-attempt-2.json",
        "desktop-feasibility-replacement-attempt-3.json",
    ):
        shutil.copy2(source_evidence_dir / filename, evidence_dir / filename)
    return checkout


def run_cli(
    checkout: Path,
    mode: str,
    value: dict[str, object] | str | None = None,
) -> subprocess.CompletedProcess[str]:
    command = [sys.executable, str(checkout / "scripts/check-ubuntu-desktop-feasibility.py"), mode]
    environment = {**os.environ, "PYTHONDONTWRITEBYTECODE": "1"}
    return subprocess.run(
        command,
        cwd=checkout,
        input=None if value is None else value if isinstance(value, str) else json.dumps(value),
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        env=environment,
        check=False,
    )


def load_checker(checkout: Path):
    path = checkout / "scripts/check-ubuntu-desktop-feasibility.py"
    spec = importlib.util.spec_from_file_location("phase8_delivery_diagnostic_checker", path)
    if spec is None or spec.loader is None:
        raise AssertionError("could not load disposable checker")
    module = importlib.util.module_from_spec(spec)
    sys.modules[spec.name] = module
    spec.loader.exec_module(module)
    return module


class DeliveryDiagnosticRoundTripTests(unittest.TestCase):
    def _round_trip(self, fixture: dict[str, object], expected_outcome: str) -> None:
        with tempfile.TemporaryDirectory(prefix="libfuturo-phase8-diagnostic-") as temporary:
            checkout = disposable_checkout(Path(temporary))
            evidence_path = checkout / DIAGNOSTIC_RELATIVE
            self.assertFalse(evidence_path.exists())

            recorded = run_cli(checkout, "--record-delivery-diagnostic-evidence", fixture)
            self.assertEqual(recorded.returncode, 0, recorded.stderr)
            record_result = json.loads(recorded.stdout)
            self.assertEqual(record_result["status"], expected_outcome)
            self.assertEqual(record_result["send_count"], 0)
            self.assertIs(record_result["candidate_selected"], False)

            self.assertTrue(evidence_path.is_file())
            saved = json.loads(evidence_path.read_text(encoding="utf-8"))
            self.assertEqual(saved["outcome"], expected_outcome)
            self.assertEqual(saved["send_count"], 0)
            self.assertIs(saved["candidate_selected"], False)
            self.assertEqual(saved["attempt_3_evidence_sha256"], ATTEMPT3_SHA256)

            validated = run_cli(checkout, "--validate-delivery-diagnostic-evidence")
            self.assertEqual(validated.returncode, 0, validated.stderr)
            validation_result = json.loads(validated.stdout)
            self.assertEqual(validation_result["status"], expected_outcome)
            self.assertEqual(validation_result["send_count"], 0)
            self.assertIs(validation_result["candidate_selected"], False)

    def test_round_trip_synthetic_eligible_and_blocked_diagnostics(self) -> None:
        self._round_trip(diagnostic_fixture(), "eligible")
        self._round_trip(diagnostic_fixture(heartbeat_state="unavailable"), "blocked")

    def test_round_trip_preserves_all_four_prior_evidence_digests(self) -> None:
        with tempfile.TemporaryDirectory(prefix="libfuturo-phase8-evidence-hashes-") as temporary:
            checkout = disposable_checkout(Path(temporary))
            evidence_dir = checkout / DIAGNOSTIC_RELATIVE.parent

            def digests() -> dict[str, str]:
                return {
                    name: hashlib.sha256((evidence_dir / name).read_bytes()).hexdigest()
                    for name in PRIOR_EVIDENCE_SHA256
                }

            before = digests()
            self.assertEqual(before, PRIOR_EVIDENCE_SHA256)
            recorded = run_cli(checkout, "--record-delivery-diagnostic-evidence", diagnostic_fixture())
            self.assertEqual(recorded.returncode, 0, recorded.stderr)
            validated = run_cli(checkout, "--validate-delivery-diagnostic-evidence")
            self.assertEqual(validated.returncode, 0, validated.stderr)
            self.assertEqual(digests(), before)


class DeliveryDiagnosticRefusalTests(unittest.TestCase):
    """Refusal and fixed-marker controls for the local diagnostic contract."""

    def _with_checkout(self, callback):
        with tempfile.TemporaryDirectory(prefix="libfuturo-phase8-diagnostic-controls-") as temporary:
            checkout = disposable_checkout(Path(temporary))
            return callback(checkout)

    def _record_in_checkout(
        self,
        checkout: Path,
        fixture: dict[str, object],
        expected_status: str,
    ) -> dict[str, object]:
        result = run_cli(checkout, "--record-delivery-diagnostic-evidence", fixture)
        self.assertEqual(result.returncode, 0, result.stderr)
        saved = json.loads((checkout / DIAGNOSTIC_RELATIVE).read_text(encoding="utf-8"))
        self.assertEqual(saved["outcome"], expected_status)
        self.assertEqual(saved["send_count"], 0)
        self.assertIs(saved["candidate_selected"], False)
        return saved

    def test_heartbeat_age_is_full_precision_and_closed_at_300_seconds(self) -> None:
        def check(checkout: Path) -> None:
            checker = load_checker(checkout)
            exact = diagnostic_fixture()
            exact["heartbeat"]["last_ping_at"] = "2026-12-03T22:55:00Z"
            self.assertEqual(checker.validate_delivery_diagnostic_record(exact)["status"], "eligible")

            stale = copy.deepcopy(exact)
            stale["heartbeat"]["last_ping_at"] = "2026-12-03T22:54:59.999999Z"
            stale["outcome"] = "blocked"
            stale["blocker"] = "heartbeat.stale"
            self.assertEqual(checker.validate_delivery_diagnostic_record(stale)["blocker"], "heartbeat.stale")

            future = copy.deepcopy(exact)
            future["heartbeat"]["last_ping_at"] = "2026-12-03T23:00:00.000001Z"
            with self.assertRaises(checker.ValidationError):
                checker.validate_delivery_diagnostic_record(future)

        self._with_checkout(check)

    def test_stale_snapshot_cannot_keep_a_submitted_eligible_outcome(self) -> None:
        def check(checkout: Path) -> None:
            stale = diagnostic_fixture()
            stale["heartbeat"]["last_ping_at"] = "2026-12-03T22:54:59.999999Z"
            result = run_cli(checkout, "--record-delivery-diagnostic-evidence", stale)
            self.assertNotEqual(result.returncode, 0)
            self.assertFalse((checkout / DIAGNOSTIC_RELATIVE).exists())

        self._with_checkout(check)

    def test_mismatched_invocation_and_unbound_history_are_refused(self) -> None:
        def check(checkout: Path) -> None:
            for field, value in (
                ("status", "Success"),
                ("response_code", 0),
                ("status_details", "Execution Timed Out"),
            ):
                mismatch = diagnostic_fixture()
                mismatch["invocation"][field] = value
                result = run_cli(checkout, "--record-delivery-diagnostic-evidence", mismatch)
                self.assertNotEqual(result.returncode, 0)
                self.assertFalse((checkout / DIAGNOSTIC_RELATIVE).exists())

            guest_result = diagnostic_fixture()
            guest_result["invocation"]["guest_result"] = {"raw": "must not be accepted"}
            result = run_cli(checkout, "--record-delivery-diagnostic-evidence", guest_result)
            self.assertNotEqual(result.returncode, 0)
            self.assertNotIn("must not be accepted", result.stdout + result.stderr)
            self.assertFalse((checkout / DIAGNOSTIC_RELATIVE).exists())

            unbound = diagnostic_fixture()
            unbound["attempt_3_evidence_sha256"] = "0" * 64
            result = run_cli(checkout, "--record-delivery-diagnostic-evidence", unbound)
            self.assertNotEqual(result.returncode, 0)
            self.assertFalse((checkout / DIAGNOSTIC_RELATIVE).exists())

        self._with_checkout(check)

    def test_duplicate_json_keys_extra_fields_and_raw_marker_text_are_refused(self) -> None:
        def check(checkout: Path) -> None:
            duplicate = '{"schema":"wrong","schema":"wrong"}'
            result = run_cli(checkout, "--record-delivery-diagnostic-evidence", duplicate)
            self.assertNotEqual(result.returncode, 0)
            self.assertFalse((checkout / DIAGNOSTIC_RELATIVE).exists())

            extra = diagnostic_fixture()
            extra["invocation"]["command_id"] = "do-not-retain"
            result = run_cli(checkout, "--record-delivery-diagnostic-evidence", extra)
            self.assertNotEqual(result.returncode, 0)
            self.assertNotIn("do-not-retain", result.stdout + result.stderr)
            self.assertFalse((checkout / DIAGNOSTIC_RELATIVE).exists())

            raw_marker = diagnostic_fixture()
            raw_marker["console"] = {
                "state": "inconclusive",
                "buffer_observed_at": "2026-12-03T22:59:00Z",
                "marker": {
                    "phase": "apt_update", "state": "ok", "exit": 0,
                    "raw": "private console text",
                },
            }
            result = run_cli(checkout, "--record-delivery-diagnostic-evidence", raw_marker)
            self.assertNotEqual(result.returncode, 0)
            self.assertNotIn("private console text", result.stdout + result.stderr)
            self.assertFalse((checkout / DIAGNOSTIC_RELATIVE).exists())

        self._with_checkout(check)

    def test_console_markers_are_exact_allowlisted_and_non_authorizing(self) -> None:
        def check(checkout: Path) -> None:
            checker = load_checker(checkout)
            parser = getattr(checker, "parse_console_marker_buffer", None)
            self.assertTrue(callable(parser), "fixed marker parser must exist")
            observed_at = "2026-12-03T23:00:00Z"
            cases = (
                ("LIBFUTURO_BOOTSTRAP phase=apt_update state=start", {"phase": "apt_update", "state": "start", "exit": None}),
                ("LIBFUTURO_BOOTSTRAP phase=apt_update state=ok exit=0", {"phase": "apt_update", "state": "ok", "exit": 0}),
                ("LIBFUTURO_BOOTSTRAP phase=dcv_install state=failed exit=7", {"phase": "dcv_install", "state": "failed", "exit": 7}),
                ("LIBFUTURO_BOOTSTRAP phase=desktop_ready state=ready", {"phase": "desktop_ready", "state": "ready", "exit": None}),
            )
            for line, marker in cases:
                result = parser(line, buffer_observed_at=observed_at, freshness_proven=True)
                self.assertEqual(result, {
                    "state": "verified", "buffer_observed_at": observed_at, "marker": marker,
                })

            malformed = (
                "prefix LIBFUTURO_BOOTSTRAP phase=desktop_ready state=ready",
                "LIBFUTURO_BOOTSTRAP phase=apt_update state=start exit=0",
                "LIBFUTURO_BOOTSTRAP phase=desktop_ready state=ready exit=0",
                "LIBFUTURO_BOOTSTRAP phase=dcv_install state=failed exit=0",
                "LIBFUTURO_BOOTSTRAP phase=apt_update state=ok exit=256",
                "LIBFUTURO_BOOTSTRAP phase=apt_update state=ok exit=0 extra=secret",
                "LIBFUTURO_BOOTSTRAP phase=unknown state=ok exit=0",
            )
            for line in malformed:
                result = parser(line, buffer_observed_at=observed_at, freshness_proven=True)
                self.assertEqual(result["state"], "inconclusive")
                self.assertIsNone(result["marker"])

            duplicate = cases[0][0] + "\n" + cases[1][0]
            result = parser(duplicate, buffer_observed_at=observed_at, freshness_proven=True)
            self.assertEqual(result["state"], "inconclusive")
            self.assertIsNone(result["marker"])

            freshness_unproven = parser(cases[1][0], buffer_observed_at=observed_at, freshness_proven=False)
            self.assertEqual(freshness_unproven["state"], "inconclusive")
            self.assertEqual(freshness_unproven["marker"], cases[1][1])
            self.assertEqual(set(freshness_unproven["marker"]), {"phase", "state", "exit"})

            absent = parser("ordinary boot text", buffer_observed_at=None, freshness_proven=False)
            self.assertEqual(absent, {"state": "inconclusive", "buffer_observed_at": None, "marker": None})
            for invalid_buffer in (b"\xff", "x" * (checker.MAX_CONSOLE_MARKER_BUFFER_BYTES + 1), 17):
                invalid = parser(invalid_buffer, buffer_observed_at=None, freshness_proven=False)
                self.assertEqual(invalid, {"state": "inconclusive", "buffer_observed_at": None, "marker": None})

        self._with_checkout(check)

    def test_console_record_states_and_marker_shapes_are_strict(self) -> None:
        def check(checkout: Path) -> None:
            checker = load_checker(checkout)
            valid_marker = {"phase": "desktop_ready", "state": "ready", "exit": None}
            for console in (
                {"state": "not_observed", "buffer_observed_at": None, "marker": None},
                {"state": "unavailable", "buffer_observed_at": None, "marker": None},
                {"state": "denied", "buffer_observed_at": None, "marker": None},
                {"state": "not_permitted", "buffer_observed_at": None, "marker": None},
                {"state": "inconclusive", "buffer_observed_at": None, "marker": None},
                {
                    "state": "inconclusive", "buffer_observed_at": "2026-12-03T22:59:00Z",
                    "marker": valid_marker,
                },
                {
                    "state": "verified", "buffer_observed_at": "2026-12-03T22:59:00Z",
                    "marker": valid_marker,
                },
            ):
                fixture = diagnostic_fixture()
                fixture["console"] = console
                self.assertEqual(checker.validate_delivery_diagnostic_record(fixture)["status"], "eligible")

            malformed = (
                {"state": "denied", "buffer_observed_at": None, "marker": valid_marker},
                {"state": "verified", "buffer_observed_at": None, "marker": valid_marker},
                {"state": "verified", "buffer_observed_at": "2026-12-03T22:59:00Z", "marker": None},
                {
                    "state": "verified", "buffer_observed_at": "2026-12-03T22:59:00Z",
                    "marker": {"phase": "desktop_ready", "state": "ready", "exit": False},
                },
                {
                    "state": "inconclusive", "buffer_observed_at": "not-a-date", "marker": valid_marker,
                },
                {
                    "state": "inconclusive", "buffer_observed_at": "2026-12-03T22:59:00Z",
                    "marker": {**valid_marker, "raw": "must not be retained"},
                },
            )
            for console in malformed:
                fixture = diagnostic_fixture()
                fixture["console"] = console
                with self.assertRaises(checker.ValidationError):
                    checker.validate_delivery_diagnostic_record(fixture)

            blocked = diagnostic_fixture()
            blocked["heartbeat"]["last_ping_at"] = "2026-12-03T22:54:59.999999Z"
            blocked["outcome"] = "blocked"
            blocked["blocker"] = "heartbeat.stale"
            blocked["console"] = {
                "state": "verified", "buffer_observed_at": "2026-12-03T22:59:00Z",
                "marker": valid_marker,
            }
            self.assertEqual(checker.validate_delivery_diagnostic_record(blocked)["blocker"], "heartbeat.stale")

        self._with_checkout(check)

    def test_unhashable_validation_fields_return_fixed_cli_blocker(self) -> None:
        def check(checkout: Path) -> None:
            invalid_fields = (
                (("invocation", "state"), "delivery diagnostic invocation.state is invalid"),
                (("ec2", "state"), "delivery diagnostic ec2.state is invalid"),
                (("heartbeat", "state"), "delivery diagnostic heartbeat.state is invalid"),
                (("console", "state"), "delivery diagnostic console.state is invalid"),
                (("console", "marker", "phase"), "delivery diagnostic console.marker is invalid"),
                (("outcome",), "delivery diagnostic outcome is invalid"),
            )
            evidence_path = checkout / DIAGNOSTIC_RELATIVE
            for path, reason in invalid_fields:
                for invalid_value in ([], {}):
                    fixture = diagnostic_fixture()
                    if path == ("console", "marker", "phase"):
                        fixture["console"] = {
                            "state": "inconclusive",
                            "buffer_observed_at": "2026-12-03T22:59:00Z",
                            "marker": {"phase": "desktop_ready", "state": "ready", "exit": None},
                        }
                    target = fixture
                    for key in path[:-1]:
                        next_value = target[key]
                        self.assertIsInstance(next_value, dict)
                        target = next_value
                    target[path[-1]] = invalid_value

                    result = run_cli(checkout, "--record-delivery-diagnostic-evidence", fixture)
                    self.assertEqual(result.returncode, 2)
                    self.assertEqual(result.stdout, "")
                    self.assertEqual(
                        result.stderr,
                        json.dumps({"status": "blocked", "reason": reason}, sort_keys=True) + "\n",
                    )
                    self.assertNotIn("Traceback", result.stderr)
                    self.assertFalse(evidence_path.exists())

        self._with_checkout(check)

    def test_required_observation_failures_report_the_first_fixed_blocker(self) -> None:
        def check(checkout: Path) -> None:
            checker = load_checker(checkout)
            cases = (
                ("invocation", "status_details", None, "invocation.status_details_missing"),
                ("invocation", "status_details", "In Progress", "invocation.status_details_conflict"),
                ("invocation", "state", "timeout", "invocation.timeout"),
                ("ec2", "lifecycle", "stopped", "ec2.not_running"),
                ("ec2", "system_status", "impaired", "ec2.system_status"),
                ("ec2", "instance_status", "impaired", "ec2.instance_status"),
                ("heartbeat", "state", "denied", "heartbeat.denied"),
                ("heartbeat", "state", "not_observed", "heartbeat.not_observed"),
                ("heartbeat", "ping_status", "Offline", "heartbeat.not_online"),
                ("heartbeat", "ping_status", "Unknown", "heartbeat.not_online"),
            )
            for section, field, value, expected_blocker in cases:
                fixture = diagnostic_fixture()
                fixture[section][field] = value
                fixture["outcome"] = "blocked"
                fixture["blocker"] = expected_blocker
                result = checker.validate_delivery_diagnostic_record(fixture)
                self.assertEqual(result["status"], "blocked")
                self.assertEqual(result["blocker"], expected_blocker)

            extra_rows = diagnostic_fixture()
            extra_rows["heartbeat"]["target_rows"] = ["duplicate", "duplicate"]
            with self.assertRaises(checker.ValidationError):
                checker.validate_delivery_diagnostic_record(extra_rows)

        self._with_checkout(check)

    def test_malformed_or_future_heartbeat_time_is_rejected_even_for_blocked_reads(self) -> None:
        def check(checkout: Path) -> None:
            checker = load_checker(checkout)
            malformed = diagnostic_fixture(heartbeat_state="unavailable")
            malformed["heartbeat"]["last_ping_at"] = "yesterday-ish"
            with self.assertRaises(checker.ValidationError):
                checker.validate_delivery_diagnostic_record(malformed)

            future = diagnostic_fixture(heartbeat_state="unavailable")
            future["heartbeat"]["last_ping_at"] = "2026-12-03T23:00:00.000001Z"
            with self.assertRaises(checker.ValidationError):
                checker.validate_delivery_diagnostic_record(future)

            earlier_gate = diagnostic_fixture(heartbeat_state="unavailable")
            earlier_gate["invocation"] = {
                "state": "timeout", "status": None, "status_details": None, "response_code": None,
            }
            earlier_gate["heartbeat"]["last_ping_at"] = "2026-12-03T23:00:00.000001Z"
            earlier_gate["outcome"] = "blocked"
            earlier_gate["blocker"] = "invocation.timeout"
            with self.assertRaises(checker.ValidationError):
                checker.validate_delivery_diagnostic_record(earlier_gate)

        self._with_checkout(check)

    def test_optional_console_never_rescues_a_missing_heartbeat(self) -> None:
        def check(checkout: Path) -> None:
            fixture = diagnostic_fixture(heartbeat_state="unavailable")
            fixture["console"] = {
                "state": "inconclusive",
                "buffer_observed_at": "2026-12-03T22:59:00Z",
                "marker": {"phase": "desktop_ready", "state": "ready", "exit": None},
            }
            saved = self._record_in_checkout(checkout, fixture, "blocked")
            self.assertEqual(saved["blocker"], "heartbeat.unavailable")
            self.assertEqual(saved["console"]["marker"]["phase"], "desktop_ready")

        self._with_checkout(check)

    def test_offline_cli_has_no_process_or_network_entry_point(self) -> None:
        def check(checkout: Path) -> None:
            checker = load_checker(checkout)
            stream = io.TextIOWrapper(io.BytesIO(json.dumps(diagnostic_fixture()).encode("utf-8")), encoding="utf-8")
            original_stdin = sys.stdin
            sys.stdin = stream
            try:
                with (
                    patch.object(checker.subprocess, "run", side_effect=AssertionError("process call")),
                    patch.object(checker.subprocess, "Popen", side_effect=AssertionError("process call")),
                    patch.object(socket, "create_connection", side_effect=AssertionError("network call")),
                    redirect_stdout(io.StringIO()),
                ):
                    self.assertEqual(checker.main(["--record-delivery-diagnostic-evidence"]), 0)
                    self.assertEqual(checker.main(["--validate-delivery-diagnostic-evidence"]), 0)
            finally:
                sys.stdin = original_stdin

        self._with_checkout(check)

    def test_writer_refuses_overwrite_symlink_and_unsafe_mode(self) -> None:
        def check(checkout: Path) -> None:
            path = checkout / DIAGNOSTIC_RELATIVE
            self._record_in_checkout(checkout, diagnostic_fixture(), "eligible")
            original = path.read_bytes()
            overwritten = run_cli(checkout, "--record-delivery-diagnostic-evidence", diagnostic_fixture())
            self.assertNotEqual(overwritten.returncode, 0)
            self.assertEqual(path.read_bytes(), original)
            path.unlink()
            path.symlink_to(checkout / DIAGNOSTIC_RELATIVE.parent / "desktop-feasibility-replacement-attempt-3.json")
            linked = run_cli(checkout, "--validate-delivery-diagnostic-evidence")
            self.assertNotEqual(linked.returncode, 0)
            path.unlink()
            self._record_in_checkout(checkout, diagnostic_fixture(), "eligible")
            path.chmod(0o644)
            unsafe = run_cli(checkout, "--validate-delivery-diagnostic-evidence")
            self.assertNotEqual(unsafe.returncode, 0)

        self._with_checkout(check)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--round-trip", action="store_true", help="Run only the Task 1 round-trip tracer")
    parser.add_argument("--marker-controls", action="store_true", help="Run only the Task 2 marker parser controls")
    parser.add_argument("--timestamp-controls", action="store_true", help="Run only blocked timestamp refusal controls")
    args = parser.parse_args(argv)
    loader = unittest.TestLoader()
    if args.round_trip:
        suite = loader.loadTestsFromName(
            "test_round_trip_synthetic_eligible_and_blocked_diagnostics",
            DeliveryDiagnosticRoundTripTests,
        )
    elif args.marker_controls:
        suite = loader.loadTestsFromName(
            "test_console_markers_are_exact_allowlisted_and_non_authorizing",
            DeliveryDiagnosticRefusalTests,
        )
    elif args.timestamp_controls:
        suite = loader.loadTestsFromName(
            "test_malformed_or_future_heartbeat_time_is_rejected_even_for_blocked_reads",
            DeliveryDiagnosticRefusalTests,
        )
    else:
        suite = loader.loadTestsFromTestCase(DeliveryDiagnosticRoundTripTests)
        suite.addTests(loader.loadTestsFromTestCase(DeliveryDiagnosticRefusalTests))
    result = unittest.TextTestRunner(verbosity=2).run(suite)
    return 0 if result.wasSuccessful() else 1


if __name__ == "__main__":
    raise SystemExit(main())

#!/usr/bin/env python3
"""Exercise Phase 8 delivery diagnostics in disposable checkouts."""

from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[2]
SCRIPT = ROOT / "scripts/check-ubuntu-desktop-feasibility.py"
PHASE = ROOT / ".planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility"
ATTEMPT3_SHA256 = "9c3bf461f26573ede372ba727d52c6ce3dc06fd67a5a17c8f67bc05531b97433"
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


def run_cli(checkout: Path, mode: str, value: dict[str, object] | None = None) -> subprocess.CompletedProcess[str]:
    command = [sys.executable, str(checkout / "scripts/check-ubuntu-desktop-feasibility.py"), mode]
    environment = {**os.environ, "PYTHONDONTWRITEBYTECODE": "1"}
    return subprocess.run(
        command,
        cwd=checkout,
        input=None if value is None else json.dumps(value),
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        env=environment,
        check=False,
    )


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


class DeliveryDiagnosticRefusalTests(unittest.TestCase):
    """Task 2 adds refusal and parser controls after the round-trip tracer."""


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--round-trip", action="store_true", help="Run only the Task 1 round-trip tracer")
    args = parser.parse_args(argv)
    test_case = DeliveryDiagnosticRoundTripTests if args.round_trip else unittest.TestCase
    loader = unittest.TestLoader()
    if args.round_trip:
        suite = loader.loadTestsFromName(
            "test_round_trip_synthetic_eligible_and_blocked_diagnostics",
            DeliveryDiagnosticRoundTripTests,
        )
    else:
        suite = loader.loadTestsFromTestCase(DeliveryDiagnosticRoundTripTests)
        suite.addTests(loader.loadTestsFromTestCase(DeliveryDiagnosticRefusalTests))
    result = unittest.TextTestRunner(verbosity=2).run(suite)
    return 0 if result.wasSuccessful() else 1


if __name__ == "__main__":
    raise SystemExit(main())

#!/usr/bin/env python3
"""Exercise the fixed authorized-read observation to evidence boundary offline."""

from __future__ import annotations

import hashlib
import importlib.util
import io
import json
import os
from pathlib import Path
import shutil
import socket
import subprocess
import sys
import tempfile
import unittest
from contextlib import redirect_stderr, redirect_stdout
from unittest.mock import patch


ROOT = Path(__file__).resolve().parents[2]
SCRIPT = ROOT / "scripts/check-ubuntu-desktop-feasibility.py"
PHASE = ROOT / ".planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility"
EVIDENCE_RELATIVE = Path(
    ".planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility"
    "/evidence/desktop-feasibility-delivery-diagnostic-authorized-read.json"
)
RETRY_2_EVIDENCE_RELATIVE = EVIDENCE_RELATIVE.with_name(
    "desktop-feasibility-delivery-diagnostic-authorized-read-retry-2.json"
)
DIAGNOSTIC_08_08_RELATIVE = EVIDENCE_RELATIVE.with_name(
    "desktop-feasibility-delivery-diagnostic-08-08.json"
)
DIAGNOSTIC_08_08_FOLLOW_UP_PREFIX = "desktop-feasibility-delivery-diagnostic-08-08-follow-up-"
OLD_EVIDENCE_RELATIVE = EVIDENCE_RELATIVE.with_name("desktop-feasibility-delivery-diagnostic.json")
OLD_EVIDENCE_SHA256 = "2677ebae9a6ea9d16a0e3bb6dc433e834b8a4bbd21463f185064c2dbeac16dd6"
ATTEMPT3_SHA256 = "9c3bf461f26573ede372ba727d52c6ce3dc06fd67a5a17c8f67bc05531b97433"


def authorized_observation() -> dict[str, object]:
    """One synthetic helper stdout envelope; it contains no target identifiers."""
    return {
        "schema": "libfuturo.phase8.authorized-delivery-diagnostic.v1",
        "observed_at": "2026-12-04T01:00:00Z",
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
        "heartbeat": {
            "state": "verified",
            "ping_status": "Online",
            "last_ping_at": "2026-12-04T00:57:00Z",
        },
    }


def disposable_checkout(path: Path) -> Path:
    checkout = path / "checkout"
    (checkout / "scripts").mkdir(parents=True)
    shutil.copy2(SCRIPT, checkout / "scripts/check-ubuntu-desktop-feasibility.py")
    shutil.copytree(ROOT / "tests/ubuntu-desktop-feasibility", checkout / "tests/ubuntu-desktop-feasibility")

    evidence_dir = checkout / EVIDENCE_RELATIVE.parent
    evidence_dir.mkdir(parents=True)
    source_evidence_dir = PHASE / "evidence"
    for filename in (
        "desktop-feasibility.json",
        "desktop-feasibility-replacement.json",
        "desktop-feasibility-replacement-attempt-2.json",
        "desktop-feasibility-replacement-attempt-3.json",
        "desktop-feasibility-delivery-diagnostic.json",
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
    spec = importlib.util.spec_from_file_location("phase8_authorized_delivery_checker", path)
    if spec is None or spec.loader is None:
        raise AssertionError("could not load disposable checker")
    module = importlib.util.module_from_spec(spec)
    sys.modules[spec.name] = module
    spec.loader.exec_module(module)
    return module


class AuthorizedDeliveryDiagnosticRoundTripTests(unittest.TestCase):
    def test_recording_binds_local_attempt3_and_preserves_08_05_bytes(self) -> None:
        with tempfile.TemporaryDirectory(prefix="libfuturo-phase8-authorized-read-") as temporary:
            checkout = disposable_checkout(Path(temporary))
            evidence_path = checkout / EVIDENCE_RELATIVE
            old_path = checkout / OLD_EVIDENCE_RELATIVE
            old_bytes = old_path.read_bytes()
            self.assertEqual(hashlib.sha256(old_bytes).hexdigest(), OLD_EVIDENCE_SHA256)
            self.assertFalse(evidence_path.exists())

            recorded = run_cli(
                checkout, "--record-authorized-delivery-diagnostic-evidence", authorized_observation(),
            )
            self.assertEqual(recorded.returncode, 0, recorded.stderr)
            self.assertEqual(json.loads(recorded.stdout), {
                "blocker": None,
                "candidate_selected": False,
                "send_count": 0,
                "status": "eligible",
            })
            saved = json.loads(evidence_path.read_text(encoding="utf-8"))
            self.assertEqual(saved["attempt_3_evidence_sha256"], ATTEMPT3_SHA256)
            self.assertEqual(saved["schema"], "libfuturo.phase8.authorized-delivery-diagnostic.v1")
            self.assertEqual(saved["outcome"], "eligible")
            self.assertIsNone(saved["blocker"])
            self.assertEqual(saved["send_count"], 0)
            self.assertIs(saved["candidate_selected"], False)
            self.assertEqual(set(saved), {
                "schema", "observed_at", "attempt_3_evidence_sha256", "invocation", "ec2",
                "heartbeat", "outcome", "blocker", "send_count", "candidate_selected",
            })

            validated = run_cli(checkout, "--validate-authorized-delivery-diagnostic-evidence")
            self.assertEqual(validated.returncode, 0, validated.stderr)
            self.assertEqual(json.loads(validated.stdout)["status"], "eligible")
            self.assertEqual(old_path.read_bytes(), old_bytes)
            old_validation = run_cli(checkout, "--validate-delivery-diagnostic-evidence")
            self.assertEqual(old_validation.returncode, 0, old_validation.stderr)
            self.assertEqual(json.loads(old_validation.stdout)["status"], "blocked")

    def test_corrected_retry_uses_a_new_path_and_preserves_the_first_snapshot(self) -> None:
        with tempfile.TemporaryDirectory(prefix="libfuturo-phase8-authorized-read-retry-2-") as temporary:
            checkout = disposable_checkout(Path(temporary))
            first = authorized_observation()
            first["ec2"]["state"] = "unavailable"
            first["ec2"]["lifecycle"] = "running"
            first["ec2"]["system_status"] = None
            first["ec2"]["instance_status"] = None
            first_recorded = run_cli(
                checkout, "--record-authorized-delivery-diagnostic-evidence", first,
            )
            self.assertEqual(first_recorded.returncode, 0, first_recorded.stderr)
            first_path = checkout / EVIDENCE_RELATIVE
            first_bytes = first_path.read_bytes()
            self.assertEqual(json.loads(first_recorded.stdout)["blocker"], "ec2.unavailable")

            retry_recorded = run_cli(
                checkout,
                "--record-authorized-delivery-diagnostic-retry-2-evidence",
                authorized_observation(),
            )
            self.assertEqual(retry_recorded.returncode, 0, retry_recorded.stderr)
            retry_path = checkout / RETRY_2_EVIDENCE_RELATIVE
            self.assertTrue(retry_path.is_file())
            retry_bytes = retry_path.read_bytes()
            self.assertEqual(json.loads(retry_recorded.stdout)["status"], "eligible")
            self.assertEqual(first_path.read_bytes(), first_bytes)

            first_validated = run_cli(checkout, "--validate-authorized-delivery-diagnostic-evidence")
            retry_validated = run_cli(checkout, "--validate-authorized-delivery-diagnostic-retry-2-evidence")
            self.assertEqual(first_validated.returncode, 0, first_validated.stderr)
            self.assertEqual(retry_validated.returncode, 0, retry_validated.stderr)
            self.assertEqual(json.loads(first_validated.stdout)["blocker"], "ec2.unavailable")
            self.assertEqual(json.loads(retry_validated.stdout)["status"], "eligible")

            duplicate = run_cli(
                checkout,
                "--record-authorized-delivery-diagnostic-retry-2-evidence",
                authorized_observation(),
            )
            self.assertEqual(duplicate.returncode, 2)
            self.assertEqual(retry_path.read_bytes(), retry_bytes)

    def test_recorder_derives_first_blocker_and_rejects_stale_eligible_claim(self) -> None:
        with tempfile.TemporaryDirectory(prefix="libfuturo-phase8-authorized-blocker-") as temporary:
            checkout = disposable_checkout(Path(temporary))
            stale = authorized_observation()
            stale["heartbeat"]["last_ping_at"] = "2026-12-04T00:54:59.999999Z"
            recorded = run_cli(checkout, "--record-authorized-delivery-diagnostic-evidence", stale)
            self.assertEqual(recorded.returncode, 0, recorded.stderr)
            result = json.loads(recorded.stdout)
            self.assertEqual(result["status"], "blocked")
            self.assertEqual(result["blocker"], "heartbeat.stale")
            saved = json.loads((checkout / EVIDENCE_RELATIVE).read_text(encoding="utf-8"))
            self.assertEqual(saved["outcome"], "blocked")
            self.assertEqual(saved["blocker"], "heartbeat.stale")
            self.assertEqual(saved["send_count"], 0)
            self.assertIs(saved["candidate_selected"], False)

    def test_heartbeat_age_boundary_and_unexpected_known_invocation_status(self) -> None:
        with tempfile.TemporaryDirectory(prefix="libfuturo-phase8-heartbeat-boundary-") as temporary:
            checkout = disposable_checkout(Path(temporary))
            boundary = authorized_observation()
            boundary["heartbeat"]["last_ping_at"] = "2026-12-04T00:55:00Z"
            recorded = run_cli(
                checkout, "--record-authorized-delivery-diagnostic-evidence", boundary,
            )
            self.assertEqual(recorded.returncode, 0, recorded.stderr)
            self.assertEqual(json.loads(recorded.stdout)["status"], "eligible")

        with tempfile.TemporaryDirectory(prefix="libfuturo-phase8-status-mismatch-") as temporary:
            checkout = disposable_checkout(Path(temporary))
            mismatch = authorized_observation()
            mismatch["invocation"]["status"] = "Success"
            recorded = run_cli(
                checkout, "--record-authorized-delivery-diagnostic-evidence", mismatch,
            )
            self.assertEqual(recorded.returncode, 0, recorded.stderr)
            self.assertEqual(json.loads(recorded.stdout)["blocker"], "invocation.status_mismatch")

    def test_signal_mismatches_are_blocked_by_the_recorder(self) -> None:
        cases = (
            (("invocation", "status"), "Success", "invocation.status_mismatch"),
            (("invocation", "response_code"), 0, "invocation.response_code_mismatch"),
            (("ec2", "system_status"), "impaired", "ec2.system_status"),
            (("heartbeat", "ping_status"), "Inactive", "heartbeat.not_online"),
        )
        for path, value, blocker in cases:
            with self.subTest(path=path), tempfile.TemporaryDirectory(
                prefix="libfuturo-phase8-authorized-mismatch-",
            ) as temporary:
                checkout = disposable_checkout(Path(temporary))
                observation = authorized_observation()
                target = observation
                for key in path[:-1]:
                    target = target[key]
                target[path[-1]] = value
                recorded = run_cli(
                    checkout, "--record-authorized-delivery-diagnostic-evidence", observation,
                )
                self.assertEqual(recorded.returncode, 0, recorded.stderr)
                result = json.loads(recorded.stdout)
                self.assertEqual((result["status"], result["blocker"]), ("blocked", blocker))


class AuthorizedDeliveryDiagnosticRefusalTests(unittest.TestCase):
    def test_old_08_05_schema_is_not_accepted_by_new_route(self) -> None:
        with tempfile.TemporaryDirectory(prefix="libfuturo-phase8-distinct-evidence-") as temporary:
            checkout = disposable_checkout(Path(temporary))
            old = json.loads((checkout / OLD_EVIDENCE_RELATIVE).read_text(encoding="utf-8"))
            original = (checkout / OLD_EVIDENCE_RELATIVE).read_bytes()
            rejected = run_cli(
                checkout, "--record-authorized-delivery-diagnostic-evidence", old,
            )
            self.assertEqual(rejected.returncode, 2)
            self.assertEqual(rejected.stdout, "")
            self.assertFalse((checkout / EVIDENCE_RELATIVE).exists())
            self.assertEqual((checkout / OLD_EVIDENCE_RELATIVE).read_bytes(), original)
            old_validation = run_cli(checkout, "--validate-delivery-diagnostic-evidence")
            self.assertEqual(old_validation.returncode, 0, old_validation.stderr)

    def test_identifiers_raw_output_and_unknown_rows_never_reach_capture_or_evidence(self) -> None:
        with tempfile.TemporaryDirectory(prefix="libfuturo-phase8-redaction-") as temporary:
            checkout = disposable_checkout(Path(temporary))
            observation = authorized_observation()
            observation.update({
                "command_id": "SYNTHETIC-COMMAND-ID-MARKER",
                "instance_id": "SYNTHETIC-INSTANCE-ID-MARKER",
                "stdout": "SYNTHETIC-STDOUT-MARKER",
                "stderr": "SYNTHETIC-STDERR-MARKER",
                "target_rows": ["duplicate", "duplicate"],
            })
            result = run_cli(
                checkout, "--record-authorized-delivery-diagnostic-evidence", observation,
            )
            captured = result.stdout + result.stderr
            self.assertEqual(result.returncode, 2)
            self.assertEqual(result.stdout, "")
            for marker in (
                "SYNTHETIC-COMMAND-ID-MARKER", "SYNTHETIC-INSTANCE-ID-MARKER",
                "SYNTHETIC-STDOUT-MARKER", "SYNTHETIC-STDERR-MARKER", "duplicate",
            ):
                self.assertNotIn(marker, captured)
            self.assertFalse((checkout / EVIDENCE_RELATIVE).exists())

    def test_invalid_status_and_duplicate_json_key_fail_with_fixed_errors(self) -> None:
        with tempfile.TemporaryDirectory(prefix="libfuturo-phase8-invalid-envelope-") as temporary:
            checkout = disposable_checkout(Path(temporary))
            invalid = authorized_observation()
            invalid["heartbeat"]["ping_status"] = "SYNTHETIC-RAW-STATUS-MARKER"
            result = run_cli(
                checkout, "--record-authorized-delivery-diagnostic-evidence", invalid,
            )
            self.assertEqual(result.returncode, 2)
            self.assertNotIn("SYNTHETIC-RAW-STATUS-MARKER", result.stdout + result.stderr)
            self.assertFalse((checkout / EVIDENCE_RELATIVE).exists())

            duplicate = '{"schema":"first","schema":"second"}'
            result = run_cli(
                checkout, "--record-authorized-delivery-diagnostic-evidence", duplicate,
            )
            self.assertEqual(result.returncode, 2)
            self.assertNotIn("first", result.stdout + result.stderr)
            self.assertNotIn("second", result.stdout + result.stderr)

    def test_schema_refuses_send_candidate_hash_console_and_extra_fields(self) -> None:
        for key, value in (
            ("send_count", 1),
            ("candidate_selected", True),
            ("attempt_3_evidence_sha256", "0" * 64),
            ("console", {"raw": "SYNTHETIC-CONSOLE-MARKER"}),
            ("stdout", "SYNTHETIC-STDOUT-MARKER"),
        ):
            with self.subTest(key=key), tempfile.TemporaryDirectory(
                prefix="libfuturo-phase8-extra-field-",
            ) as temporary:
                checkout = disposable_checkout(Path(temporary))
                observation = authorized_observation()
                observation[key] = value
                result = run_cli(
                    checkout, "--record-authorized-delivery-diagnostic-evidence", observation,
                )
                self.assertEqual(result.returncode, 2)
                self.assertNotIn("SYNTHETIC-", result.stdout + result.stderr)
                self.assertFalse((checkout / EVIDENCE_RELATIVE).exists())

    def test_private_modes_are_offline_and_writer_is_exclusive(self) -> None:
        with tempfile.TemporaryDirectory(prefix="libfuturo-phase8-offline-read-route-") as temporary:
            checkout = disposable_checkout(Path(temporary))
            checker = load_checker(checkout)
            stdin = io.TextIOWrapper(io.BytesIO(json.dumps(authorized_observation()).encode("utf-8")), encoding="utf-8")
            original_stdin = sys.stdin
            output = io.StringIO()
            errors = io.StringIO()
            sys.stdin = stdin
            try:
                with (
                    patch.object(checker.subprocess, "run", side_effect=AssertionError("process call")),
                    patch.object(checker.subprocess, "Popen", side_effect=AssertionError("process call")),
                    patch.object(socket, "create_connection", side_effect=AssertionError("network call")),
                    redirect_stdout(output),
                    redirect_stderr(errors),
                ):
                    self.assertEqual(checker.main(["--record-authorized-delivery-diagnostic-evidence"]), 0)
                    self.assertEqual(checker.main(["--validate-authorized-delivery-diagnostic-evidence"]), 0)
                    sys.stdin = io.TextIOWrapper(
                        io.BytesIO(json.dumps(authorized_observation()).encode("utf-8")),
                        encoding="utf-8",
                    )
                    self.assertEqual(checker.main(["--record-authorized-delivery-diagnostic-retry-2-evidence"]), 0)
                    self.assertEqual(checker.main(["--validate-authorized-delivery-diagnostic-retry-2-evidence"]), 0)
            finally:
                sys.stdin = original_stdin

            evidence_path = checkout / EVIDENCE_RELATIVE
            original = evidence_path.read_bytes()
            overwritten = run_cli(
                checkout, "--record-authorized-delivery-diagnostic-evidence", authorized_observation(),
            )
            self.assertEqual(overwritten.returncode, 2)
            self.assertEqual(evidence_path.read_bytes(), original)
            evidence_path.unlink()
            evidence_path.symlink_to(checkout / OLD_EVIDENCE_RELATIVE)
            linked = run_cli(checkout, "--validate-authorized-delivery-diagnostic-evidence")
            self.assertEqual(linked.returncode, 2)
            evidence_path.unlink()


class DeliveryDiagnostic0808SequenceTests(unittest.TestCase):
    def test_base_and_followups_are_write_once_and_preserve_history(self) -> None:
        with tempfile.TemporaryDirectory(prefix="libfuturo-phase8-0808-sequence-") as temporary:
            checkout = disposable_checkout(Path(temporary))
            source_evidence = PHASE / "evidence"
            preserved_names = (
                "desktop-feasibility-delivery-diagnostic.json",
                "desktop-feasibility-delivery-diagnostic-authorized-read.json",
                "desktop-feasibility-delivery-diagnostic-authorized-read-retry-2.json",
                "desktop-feasibility-replacement-attempt-3.json",
            )
            preserved = {name: (source_evidence / name).read_bytes() for name in preserved_names}

            non_ok = authorized_observation()
            non_ok["ec2"]["system_status"] = "impaired"
            recorded = run_cli(
                checkout, "--record-authorized-delivery-diagnostic-08-08-evidence", non_ok,
            )
            self.assertEqual(recorded.returncode, 0, recorded.stderr)
            self.assertEqual(json.loads(recorded.stdout)["status"], "blocked")
            base_path = checkout / DIAGNOSTIC_08_08_RELATIVE
            self.assertEqual(base_path.stat().st_mode & 0o777, 0o600)
            saved = json.loads(base_path.read_text(encoding="utf-8"))
            self.assertEqual(saved["ec2"]["state"], "verified")
            self.assertEqual(saved["ec2"]["system_status"], "impaired")
            self.assertEqual(saved["outcome"], "blocked")
            self.assertEqual(saved["send_count"], 0)
            self.assertIs(saved["candidate_selected"], False)
            base_bytes = base_path.read_bytes()

            duplicate = run_cli(
                checkout, "--record-authorized-delivery-diagnostic-08-08-evidence", authorized_observation(),
            )
            self.assertEqual(duplicate.returncode, 2)
            self.assertEqual(base_path.read_bytes(), base_bytes)

            for index in (1, 2):
                follow_up = run_cli(
                    checkout,
                    "--record-authorized-delivery-diagnostic-08-08-follow-up-evidence",
                    authorized_observation(),
                )
                self.assertEqual(follow_up.returncode, 0, follow_up.stderr)
                path = checkout / DIAGNOSTIC_08_08_RELATIVE.with_name(
                    f"{DIAGNOSTIC_08_08_FOLLOW_UP_PREFIX}{index:02}.json"
                )
                self.assertEqual(path.stat().st_mode & 0o777, 0o600)

            validated = run_cli(checkout, "--validate-authorized-delivery-diagnostic-08-08-follow-ups")
            self.assertEqual(validated.returncode, 0, validated.stderr)
            self.assertEqual(json.loads(validated.stdout)["count"], 2)
            self.assertEqual(json.loads(validated.stdout)["status"], "pass")

            for name, payload in preserved.items():
                self.assertEqual((source_evidence / name).read_bytes(), payload)

    def test_base_and_followup_validators_reject_symlinked_ancestor(self) -> None:
        with tempfile.TemporaryDirectory(prefix="libfuturo-phase8-0808-ancestor-") as temporary:
            temporary_path = Path(temporary)
            checkout = disposable_checkout(temporary_path)
            recorded = run_cli(
                checkout,
                "--record-authorized-delivery-diagnostic-08-08-evidence",
                authorized_observation(),
            )
            self.assertEqual(recorded.returncode, 0, recorded.stderr)

            phases = checkout / ".planning/workstreams/macos-player/phases"
            outside = temporary_path / "outside-checkout"
            shutil.copytree(phases / "08-ubuntu-window-picker-audio-feasibility", outside / "08-ubuntu-window-picker-audio-feasibility")
            shutil.rmtree(phases)
            phases.symlink_to(outside, target_is_directory=True)

            base = run_cli(checkout, "--validate-authorized-delivery-diagnostic-08-08-evidence")
            followups = run_cli(checkout, "--validate-authorized-delivery-diagnostic-08-08-follow-ups")
            self.assertEqual(base.returncode, 2)
            self.assertEqual(followups.returncode, 2)

    def test_followup_validator_rejects_gaps_symlinks_and_invalid_records(self) -> None:
        with tempfile.TemporaryDirectory(prefix="libfuturo-phase8-0808-invalid-") as temporary:
            checkout = disposable_checkout(Path(temporary))
            base = run_cli(
                checkout,
                "--record-authorized-delivery-diagnostic-08-08-evidence",
                authorized_observation(),
            )
            self.assertEqual(base.returncode, 0, base.stderr)
            sequence = checkout / DIAGNOSTIC_08_08_RELATIVE.parent
            second = sequence / f"{DIAGNOSTIC_08_08_FOLLOW_UP_PREFIX}02.json"
            second.write_text("{}\n", encoding="utf-8")
            second.chmod(0o600)
            gap = run_cli(checkout, "--validate-authorized-delivery-diagnostic-08-08-follow-ups")
            self.assertEqual(gap.returncode, 2)
            second.unlink()

            first = sequence / f"{DIAGNOSTIC_08_08_FOLLOW_UP_PREFIX}01.json"
            first.symlink_to(sequence / "missing.json")
            symlink = run_cli(checkout, "--validate-authorized-delivery-diagnostic-08-08-follow-ups")
            self.assertEqual(symlink.returncode, 2)
            first.unlink()

            (checkout / DIAGNOSTIC_08_08_RELATIVE).unlink()
            invalid = authorized_observation()
            invalid["ec2"]["instance_status"] = "raw-service-text"
            rejected = run_cli(
                checkout,
                "--record-authorized-delivery-diagnostic-08-08-evidence",
                invalid,
            )
            self.assertEqual(rejected.returncode, 2)
            self.assertFalse((checkout / DIAGNOSTIC_08_08_RELATIVE).exists())


def main() -> int:
    suite = unittest.defaultTestLoader.loadTestsFromModule(sys.modules[__name__])
    result = unittest.TextTestRunner(verbosity=2).run(suite)
    return 0 if result.wasSuccessful() else 1


if __name__ == "__main__":
    raise SystemExit(main())

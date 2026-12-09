#!/usr/bin/env python3
"""Exercise the fixed attempt-4 evidence path in disposable checkouts."""

from __future__ import annotations

import copy
import io
import importlib.util
import json
import os
from pathlib import Path
import shutil
import tempfile
import unittest
from contextlib import redirect_stdout
from unittest.mock import patch


ROOT = Path(__file__).resolve().parents[2]
SCRIPT = ROOT / "scripts/check-ubuntu-desktop-feasibility.py"
PHASE = ROOT / ".planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility"
EVIDENCE_NAMES = (
    "desktop-feasibility.json",
    "desktop-feasibility-replacement.json",
    "desktop-feasibility-replacement-attempt-2.json",
    "desktop-feasibility-replacement-attempt-3.json",
    "desktop-feasibility-delivery-diagnostic.json",
    "desktop-feasibility-delivery-diagnostic-08-08.json",
    "desktop-feasibility-delivery-diagnostic-08-08-follow-up-01.json",
    "desktop-feasibility-delivery-diagnostic-08-08-follow-up-02.json",
    "desktop-feasibility-delivery-diagnostic-08-08-follow-up-03.json",
)
PAYLOAD_NAMES = (
    "CMakeLists.txt", "desktop_probe.c", "portal-control.py", "session-unlock.py",
    "run-guest.sh", "session-recovery.py",
)


def _copy(source: Path, destination: Path) -> None:
    destination.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(source, destination)


def disposable_checkout(directory: Path) -> Path:
    checkout = directory / "checkout"
    _copy(SCRIPT, checkout / "scripts/check-ubuntu-desktop-feasibility.py")
    for name in PAYLOAD_NAMES:
        _copy(ROOT / "tests/ubuntu-desktop-feasibility" / name,
              checkout / "tests/ubuntu-desktop-feasibility" / name)
    _copy(Path(__file__), checkout / "tests/ubuntu-desktop-feasibility/attempt-4-evidence-test.py")
    evidence_dir = checkout / ".planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/evidence"
    for name in EVIDENCE_NAMES:
        _copy(PHASE / "evidence" / name, evidence_dir / name)
    # The final slot is a synthetic but byte-preserved eligible copy of the
    # previous fixed observation. No AWS or guest operation is involved.
    _copy(
        PHASE / "evidence/desktop-feasibility-delivery-diagnostic-08-08-follow-up-03.json",
        evidence_dir / "desktop-feasibility-delivery-diagnostic-08-08-follow-up-04.json",
    )
    aws = directory / "aws-personal"
    _copy(Path(__file__), aws / "tests/test_phase8_attempt4.py")
    _copy(Path(__file__), aws / "scripts/libfuturo-rolesanywhere.py")
    _copy(Path(__file__), aws / "scripts/libfuturo-aws")
    _copy(Path(__file__), aws / "infra/libfuturo-desktop-sdl-feasibility.json")
    _copy(Path(__file__), aws / "infra/libfuturo-provisioner-policy.json")
    wrapper = aws / "scripts/libfuturo-desktop-sdl-feasibility-attempt-4-readback"
    wrapper.parent.mkdir(parents=True, exist_ok=True)
    wrapper.write_text(
        "#!/usr/bin/env bash\n"
        "# fixed test double; real invocation is mocked in-process\n"
        "exec python3 libfuturo-rolesanywhere.py --desktop-sdl-feasibility-attempt-4-readback\n",
        encoding="utf-8",
    )
    os.chmod(wrapper, 0o700)
    return checkout


def load_checker(checkout: Path):
    path = checkout / "scripts/check-ubuntu-desktop-feasibility.py"
    spec = importlib.util.spec_from_file_location("phase8_attempt4_checker", path)
    if spec is None or spec.loader is None:
        raise AssertionError("could not load disposable checker")
    module = importlib.util.module_from_spec(spec)
    import sys

    sys.modules[spec.name] = module
    spec.loader.exec_module(module)
    return module


def passing_guest(checker: object) -> dict[str, object]:
    audio = lambda channels: {
        "requested_format": "s16", "requested_rate_hz": 48000,
        "requested_channels": channels, "requested_interleaved": True,
        "queried_format": "s16", "queried_rate_hz": 48000,
        "queried_channels": channels, "queried_interleaved": True,
        "query_succeeded": True, "initially_paused": True,
        "progress_drained": True,
    }
    probe = {
        "schema": 1, "stage": "native", "process_exit": 0,
        "failure_stage": "none", "frames": 180,
        "sdl_version": "3.4.20", "video_driver": "x11",
        "audio_driver": "pulseaudio",
        "audio_profiles": {"a78": audio(1), "dmg": audio(2)},
        "scenarios": {key: "pass" for key in checker.SCENARIO_KEYS},
        "cleanup": "pass",
    }
    return {
        "schema": checker.GUEST_SCHEMA,
        "stage": "native", "process_exit": 0,
        "target": {
            "os": "Ubuntu 24.04", "architecture": "x86_64",
            "session_type": "x11", "portal": "available",
            "video_driver": "x11", "audio_driver": "pulseaudio",
        },
        "sdl": {
            "version": "3.4.20", "archive_sha256": checker.SDL_SHA256,
            "binary_sha256": "a" * 64,
        },
        "probe": probe,
        "package_setup": {
            "state": "already_present", "installed_count": 0,
            "versions_sha256": "b" * 64,
        },
        "toolchain": {"packages": []},
        "session_recovery": {"action": "created", "type": "virtual", "xdcv": "present"},
        "cleanup": "pass", "blocker": None,
    }


def private_envelope(checker: object, *, sent: bool = True) -> dict[str, object]:
    document_hash = checker.canonical_document_digest(checker.fixed_document())
    review_sha, operation_review = checker._attempt4_operation_binding()
    guest = passing_guest(checker) if sent else None
    return {
        "contract": checker.ATTEMPT4_PRIVATE_SCHEMA,
        "attempt_number": 4,
        "outcome": "attempt_4_sent" if sent else "preflight_blocked",
        "document_name": checker.DOCUMENT_NAME,
        "document_sha256": document_hash,
        "document_service_sha256": checker.ATTEMPT3_SERVICE_SHA256,
        "send_document_hash_sha256": checker.ATTEMPT3_SERVICE_SHA256 if sent else None,
        "document_hash_type": "Sha256", "document_version": 3,
        "readback_step_name": "fixedDesktopSDLFeasibility",
        "target_scope": "original-desktop-instance",
        "request_sha256": "d" * 64, "reservation_sha256": "c" * 64,
        "diagnostic_sha256": "e" * 64, "review_sha256": review_sha,
        "operation_fingerprint": operation_review["operation_fingerprint"],
        "source_sha256": operation_review["source_sha256"],
        "package_allowlist_sha256": operation_review["package_allowlist_sha256"],
        "dispatch_state": "reconciled" if sent else "reserved",
        "send_count": 1 if sent else 0,
        "terminal_status": "Success" if sent else "not_observed",
        "readback_status": "complete" if sent else "not_attempted",
        "response_code": 0 if sent else None, "guest_result": guest,
        "candidate_selected": sent,
        "blocker": None if sent else "post_reservation_preflight_blocked",
    }


def write_operation_review(checker: object) -> dict[str, object]:
    checker.ATTEMPT4_REVIEW_PATH.write_text(
        "# Independent Phase 8 attempt-4 review\n\nVerdict: PASS\n",
        encoding="utf-8",
    )
    source = checker.attempt4_source_hashes()
    document_hash = checker.canonical_document_digest(checker.fixed_document())
    package_hash = checker.sha256_bytes(checker.canonical_json(list(checker.PACKAGE_ALLOWLIST)))
    block: dict[str, object] = {
        "schema": checker.ATTEMPT4_OPERATION_REVIEW_SCHEMA,
        "verdict": "pass", "authorization": "recorded",
        "operation_fingerprint": checker.attempt4_operation_fingerprint(
            source, document_hash, package_hash,
        ),
        "independent_review_sha256": checker.sha256_file(checker.ATTEMPT4_REVIEW_PATH),
        "source_sha256": source, "document_sha256": document_hash,
        "target_scope": "original-desktop-instance",
        "package_allowlist_sha256": package_hash, "one_shot_limit": 1,
    }
    content = (
        "# Attempt-4 operation review\n\n"
        f"{checker.ATTEMPT4_OPERATION_REVIEW_BEGIN}\n"
        f"{json.dumps(block, sort_keys=True, separators=(',', ':'))}\n"
        f"{checker.ATTEMPT4_OPERATION_REVIEW_END}\n"
    )
    checker.ATTEMPT4_OPERATION_REVIEW_PATH.write_text(content, encoding="utf-8")
    os.chmod(checker.ATTEMPT4_REVIEW_PATH, 0o600)
    os.chmod(checker.ATTEMPT4_OPERATION_REVIEW_PATH, 0o600)
    return block


class Attempt4EvidenceTests(unittest.TestCase):
    def _fixture(self, callback):
        with tempfile.TemporaryDirectory(prefix="libfuturo-phase8-attempt4-") as temporary:
            checkout = disposable_checkout(Path(temporary))
            checker = load_checker(checkout)
            write_operation_review(checker)
            callback(checkout, checker)

    def test_private_envelope_round_trip_and_full_candidate_selection(self) -> None:
        def check(checkout: Path, checker: object) -> None:
            review_sha, operation_review = checker._attempt4_operation_binding()
            envelope = checker.normalize_attempt4_private_envelope(
                private_envelope(checker), operation_review, review_sha,
            )
            records = checker._validate_authorized_delivery_diagnostic_08_08_follow_up_sequence()
            diagnostic = checker._authorized_delivery_diagnostic_08_08_follow_up_paths()[3]
            review_sha, _ = checker._attempt4_operation_binding()
            record = checker._attempt4_evidence_record(
                envelope, checker.sha256_file(diagnostic), review_sha,
                checker.attempt4_source_hashes(),
                checker.canonical_document_digest(checker.fixed_document()),
                0,
            )
            self.assertEqual(len(records), 4)
            self.assertIs(record["candidate_selected"], True)
            self.assertEqual(checker.validate_attempt4_evidence_record(record), {
                "status": "pass", "candidate_selected": True,
            })
            checker._write_evidence(record, checker.ATTEMPT4_EVIDENCE_PATH)
            self.assertEqual(checker.validate_attempt4_evidence_file(), {
                "status": "pass", "candidate_selected": True,
            })
            with redirect_stdout(io.StringIO()):
                self.assertEqual(checker.main(["--validate-native-attempt-4-evidence"]), 0)
            self.assertEqual(checker.ATTEMPT4_EVIDENCE_PATH.stat().st_mode & 0o777, 0o600)

        self._fixture(check)

    def test_capture_uses_only_fixed_readback_wrapper_without_arguments(self) -> None:
        def check(checkout: Path, checker: object) -> None:
            envelope = private_envelope(checker)
            stdout = json.dumps(envelope, sort_keys=True, separators=(",", ":")).encode() + b"\n"

            class FakeProcess:
                returncode = 37

                def communicate(self, timeout=None):
                    self_test.assertGreater(timeout, 0)
                    return stdout, b""

            self_test = self
            with patch.object(checker.subprocess, "Popen", return_value=FakeProcess()) as popen:
                # Preflight runs local validation only; the patched process is
                # the one fixed readback wrapper, never a dispatcher.
                with patch.object(checker, "run_preflight", return_value={"status": "pass"}), \
                     patch.object(checker, "verify_historical_attempt_records", return_value=({}, {})), \
                     patch.object(checker, "validate_attempt3_evidence_file", return_value={"status": "blocked", "candidate_selected": False}):
                    result = checker.run_native_attempt_4_readback()
            self.assertEqual(result, {"status": "blocked", "candidate_selected": False})
            args, kwargs = popen.call_args
            self.assertEqual(args[0], [str(checker.ATTEMPT4_READBACK_WRAPPER)])
            self.assertEqual(kwargs["env"][checker.REPLACEMENT_EXPECTED_HASH_ENV],
                             checker.canonical_document_digest(checker.fixed_document()))
            self.assertTrue(kwargs["start_new_session"])
            self.assertTrue(checker.ATTEMPT4_EVIDENCE_PATH.is_file())
            saved = json.loads(checker.ATTEMPT4_EVIDENCE_PATH.read_text(encoding="utf-8"))
            self.assertEqual(saved["runner_process_exit"], 37)
            self.assertIs(saved["candidate_selected"], False)
            self.assertEqual(saved["blocker"], "readback_wrapper_exit_nonzero")

        self._fixture(check)

    def test_zero_send_reservation_is_persisted_as_blocked(self) -> None:
        def check(_checkout: Path, checker: object) -> None:
            review_sha, operation_review = checker._attempt4_operation_binding()
            envelope = checker.normalize_attempt4_private_envelope(
                private_envelope(checker, sent=False), operation_review, review_sha,
            )
            diagnostic = checker._authorized_delivery_diagnostic_08_08_follow_up_paths()[3]
            review_sha, _ = checker._attempt4_operation_binding()
            record = checker._attempt4_evidence_record(
                envelope, checker.sha256_file(diagnostic), review_sha,
                checker.attempt4_source_hashes(),
                checker.canonical_document_digest(checker.fixed_document()),
                0,
            )
            self.assertEqual(record["send_count"], 0)
            self.assertIs(record["candidate_selected"], False)
            self.assertEqual(checker.validate_attempt4_evidence_record(record), {
                "status": "blocked", "candidate_selected": False,
            })

        self._fixture(check)

    def test_follow_up_four_must_record_eligible_outcome(self) -> None:
        def check(_checkout: Path, checker: object) -> None:
            review_sha, operation_review = checker._attempt4_operation_binding()
            envelope = checker.normalize_attempt4_private_envelope(
                private_envelope(checker), operation_review, review_sha,
            )
            diagnostic = checker._authorized_delivery_diagnostic_08_08_follow_up_paths()[3]
            record = checker._attempt4_evidence_record(
                envelope, checker.sha256_file(diagnostic), review_sha,
                checker.attempt4_source_hashes(),
                checker.canonical_document_digest(checker.fixed_document()),
                0,
            )
            changed = json.loads(diagnostic.read_text(encoding="utf-8"))
            changed["outcome"] = "blocked"
            diagnostic.write_text(json.dumps(changed), encoding="utf-8")
            os.chmod(diagnostic, 0o600)
            # The sequence validator exposes a derived `status` summary. The
            # authoritative trigger is the immutable file's `outcome` field.
            with patch.object(checker, "_validate_authorized_delivery_diagnostic_08_08_follow_up_sequence",
                              return_value=[{"status": "eligible"}] * 4):
                with self.assertRaises(checker.ValidationError):
                    checker.validate_attempt4_evidence_record(record)

        self._fixture(check)

    def test_invalid_and_incomplete_readbacks_remain_unselected(self) -> None:
        def check(_checkout: Path, checker: object) -> None:
            review_sha, operation_review = checker._attempt4_operation_binding()
            for readback_status, terminal_status, response_code, blocker in (
                ("invalid", "not_observed", None, "readback_invalid"),
                ("complete", "Failed", None, "response_code_missing"),
            ):
                envelope = private_envelope(checker)
                envelope.update({
                    "dispatch_state": "uncertain",
                    "readback_status": readback_status,
                    "terminal_status": terminal_status,
                    "response_code": response_code,
                    "guest_result": None,
                    "candidate_selected": False,
                    "blocker": blocker,
                })
                normalized = checker.normalize_attempt4_private_envelope(
                    envelope, operation_review, review_sha,
                )
                diagnostic = checker._authorized_delivery_diagnostic_08_08_follow_up_paths()[3]
                record = checker._attempt4_evidence_record(
                    normalized, checker.sha256_file(diagnostic), review_sha,
                    checker.attempt4_source_hashes(),
                    checker.canonical_document_digest(checker.fixed_document()),
                    1,
                )
                self.assertIs(record["candidate_selected"], False)
                self.assertEqual(record["readback_status"], readback_status)
                self.assertIsNone(record["response_code"])
                self.assertEqual(checker.validate_attempt4_evidence_record(record), {
                    "status": "blocked", "candidate_selected": False,
                })

        self._fixture(check)

    def test_tampering_and_scope_drift_are_rejected(self) -> None:
        def check(_checkout: Path, checker: object) -> None:
            envelope = private_envelope(checker)
            review_sha, operation_review = checker._attempt4_operation_binding()
            for field, value in (
                ("attempt_number", 3),
                ("request_sha256", "not-a-digest"),
                ("target_scope", "other-instance"),
                ("send_count", 2),
                ("send_document_hash_sha256", "0" * 64),
                ("document_version", 3.0),
            ):
                changed = copy.deepcopy(envelope)
                changed[field] = value
                with self.assertRaises(checker.ValidationError, msg=field):
                    checker.normalize_attempt4_private_envelope(changed, operation_review, review_sha)
            extra = copy.deepcopy(envelope)
            extra["instance_id"] = "must-not-be-retained"
            with self.assertRaises(checker.ValidationError):
                checker.normalize_attempt4_private_envelope(extra, operation_review, review_sha)

            saved = checker._attempt4_evidence_record(
                checker.normalize_attempt4_private_envelope(envelope, operation_review, review_sha),
                checker.sha256_file(checker._authorized_delivery_diagnostic_08_08_follow_up_paths()[3]),
                review_sha, checker.attempt4_source_hashes(),
                checker.canonical_document_digest(checker.fixed_document()),
                0,
            )
            for field, value in (
                ("candidate_selected", False),
                ("request_sha256", "not-a-digest"),
                ("package_allowlist_sha256", "0" * 64),
                ("target_scope", "other-instance"),
                ("diagnostic_sha256", "0" * 64),
            ):
                changed = copy.deepcopy(saved)
                changed[field] = value
                with self.assertRaises(checker.ValidationError, msg=field):
                    checker.validate_attempt4_evidence_record(changed)
            changed = copy.deepcopy(saved)
            changed["document"]["version"] = 3.0
            with self.assertRaises(checker.ValidationError, msg="document.version float"):
                checker.validate_attempt4_evidence_record(changed)

        self._fixture(check)

    def test_review_block_source_and_authorization_are_required(self) -> None:
        def check(_checkout: Path, checker: object) -> None:
            original = checker.ATTEMPT4_OPERATION_REVIEW_PATH.read_text(encoding="utf-8")
            block = json.loads(original.split(checker.ATTEMPT4_OPERATION_REVIEW_BEGIN, 1)[1].split(
                checker.ATTEMPT4_OPERATION_REVIEW_END, 1,
            )[0])
            for field, value in (("authorization", "missing"), ("verdict", "fail"),
                                 ("one_shot_limit", 2), ("operation_fingerprint", "0" * 64)):
                changed = {**block, field: value}
                checker.ATTEMPT4_OPERATION_REVIEW_PATH.write_text(
                    "# Review\n" + checker.ATTEMPT4_OPERATION_REVIEW_BEGIN + "\n"
                    + json.dumps(changed, sort_keys=True, separators=(",", ":")) + "\n"
                    + checker.ATTEMPT4_OPERATION_REVIEW_END + "\n",
                    encoding="utf-8",
                )
                os.chmod(checker.ATTEMPT4_OPERATION_REVIEW_PATH, 0o600)
                with self.assertRaises(checker.ValidationError, msg=field):
                    checker._attempt4_operation_binding()
            checker.ATTEMPT4_OPERATION_REVIEW_PATH.write_text(original, encoding="utf-8")
            os.chmod(checker.ATTEMPT4_OPERATION_REVIEW_PATH, 0o600)
            for review_text in (
                "Verdict: FAIL\n", "verdict: PASS\n", "Independent Verdict: PASS\n",
                "## Verdict: PASS\n", "Verdict: PASS\nVerdict: PASS\n",
                "Verdict: PASS\nVerdict: FAIL\n",
                "Verdict: PASS\n# Verdict: FAIL\n",
                "Verdict: PASS\n- Verdict: FAIL\n",
                "Verdict: PASS\n> Verdict: FAIL\n",
                "Verdict: PASS\n**Verdict:** FAIL\n",
                "Verdict: PASS\n*Verdict:* FAIL\n",
                "Verdict: PASS\n`Verdict:` FAIL\n",
            ):
                checker.ATTEMPT4_REVIEW_PATH.write_text(review_text, encoding="utf-8")
                os.chmod(checker.ATTEMPT4_REVIEW_PATH, 0o600)
                changed = {
                    **block,
                    "independent_review_sha256": checker.sha256_file(checker.ATTEMPT4_REVIEW_PATH),
                }
                checker.ATTEMPT4_OPERATION_REVIEW_PATH.write_text(
                    "# Review\n" + checker.ATTEMPT4_OPERATION_REVIEW_BEGIN + "\n"
                    + json.dumps(changed, sort_keys=True, separators=(",", ":")) + "\n"
                    + checker.ATTEMPT4_OPERATION_REVIEW_END + "\n",
                    encoding="utf-8",
                )
                os.chmod(checker.ATTEMPT4_OPERATION_REVIEW_PATH, 0o600)
                with self.assertRaises(checker.ValidationError, msg=review_text):
                    checker._attempt4_operation_binding()

        self._fixture(check)

    def test_duplicate_json_fields_are_refused(self) -> None:
        def check(_checkout: Path, checker: object) -> None:
            raw = '{"schema":"x","schema":"y"}'
            with self.assertRaises(ValueError):
                json.loads(raw, object_pairs_hook=checker._unique_json_object)

        self._fixture(check)


if __name__ == "__main__":
    unittest.main(verbosity=2)

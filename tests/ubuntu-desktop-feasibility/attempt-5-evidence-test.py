#!/usr/bin/env python3
"""Offline controls for the strict, readback-only Phase 8 attempt-5 evidence path."""

from __future__ import annotations

import copy
import importlib.util
import io
import json
import os
from pathlib import Path
import shutil
import tempfile
import unittest
from contextlib import redirect_stderr, redirect_stdout
from unittest.mock import patch


ROOT = Path(__file__).resolve().parents[2]
SCRIPT = ROOT / "scripts/check-ubuntu-desktop-feasibility.py"
PROBE = ROOT / "tests/ubuntu-desktop-feasibility"
PAYLOAD_NAMES = (
    "CMakeLists.txt", "desktop_probe.c", "portal-control.py", "session-recovery.py",
    "session-unlock.py", "run-guest.sh",
)


def _copy(source: Path, destination: Path) -> None:
    destination.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(source, destination)


def load_checker(directory: Path):
    checkout = directory / "checkout"
    _copy(SCRIPT, checkout / "scripts/check-ubuntu-desktop-feasibility.py")
    for name in PAYLOAD_NAMES:
        _copy(PROBE / name, checkout / "tests/ubuntu-desktop-feasibility" / name)
    phase = checkout / ".planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility"
    evidence = phase / "evidence"
    evidence.mkdir(parents=True)
    spec = importlib.util.spec_from_file_location("phase8_attempt5_checker", checkout / "scripts/check-ubuntu-desktop-feasibility.py")
    if spec is None or spec.loader is None:
        raise AssertionError("could not load disposable checker")
    import sys

    module = importlib.util.module_from_spec(spec)
    sys.modules[spec.name] = module
    spec.loader.exec_module(module)
    preserved = {}
    real_evidence = ROOT / ".planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/evidence"
    source_names = {
        "attempt4_result": "desktop-feasibility-replacement-attempt-4.json",
        "delivery_follow_up_01": "desktop-feasibility-delivery-diagnostic-08-08-follow-up-01.json",
        "delivery_follow_up_02": "desktop-feasibility-delivery-diagnostic-08-08-follow-up-02.json",
        "delivery_follow_up_03": "desktop-feasibility-delivery-diagnostic-08-08-follow-up-03.json",
        "delivery_follow_up_04": "desktop-feasibility-delivery-diagnostic-08-08-follow-up-04.json",
    }
    for name, source_name in source_names.items():
        path = evidence / source_name
        source_path = real_evidence / source_name
        if source_path.is_file() and not source_path.is_symlink():
            _copy(source_path, path)
        preserved[name] = path
    module.ATTEMPT5_PRESERVED_EVIDENCE_PATHS = preserved
    wrapper = directory / "libfuturo-aws"
    wrapper.write_text(
        "#!/bin/sh\n"
        "case \"${1:-}\" in desktop-sdl-feasibility-attempt-5-readback) exit 0 ;; esac\n",
        encoding="utf-8",
    )
    os.chmod(wrapper, 0o700)
    module.ATTEMPT5_PRIVATE_WRAPPER = wrapper
    return module, preserved


def fixture_binding(checker):
    source = {"fixed-source": "a" * 64}
    doc_sha = "b" * 64
    packages_sha = checker.sha256_bytes(checker.canonical_json(list(checker.PACKAGE_ALLOWLIST)))
    operation = {
        "schema": checker.ATTEMPT5_OPERATION_REVIEW_SCHEMA,
        "verdict": "pass",
        "authorization": "recorded",
        "operation_fingerprint": checker.attempt5_operation_fingerprint(source, doc_sha, packages_sha),
        "independent_review_sha256": "9" * 64,
        "source_sha256": source,
        "document_sha256": doc_sha,
        "target_scope": "original-desktop-instance",
        "package_allowlist_sha256": packages_sha,
        "one_shot_limit": 1,
    }
    return source, operation


def write_operation_review(checker, operation):
    review_text = "# Independent source review\n\nVerdict: PASS\n"
    review_raw = review_text.encode("utf-8")
    operation["independent_review_sha256"] = checker.sha256_bytes(review_raw)
    checker.ATTEMPT5_REVIEW_PATH.write_bytes(review_raw)
    os.chmod(checker.ATTEMPT5_REVIEW_PATH, 0o600)
    review_text = (
        f"{checker.ATTEMPT5_OPERATION_REVIEW_BEGIN}\n"
        f"{json.dumps(operation, sort_keys=True, separators=(',', ':'))}\n"
        f"{checker.ATTEMPT5_OPERATION_REVIEW_END}\n"
    )
    checker.ATTEMPT5_OPERATION_REVIEW_PATH.write_text(review_text, encoding="utf-8")
    os.chmod(checker.ATTEMPT5_OPERATION_REVIEW_PATH, 0o600)


def private_envelope(checker, *, sent=False, guest=None):
    source, operation = fixture_binding(checker)
    return {
        "contract": checker.ATTEMPT5_PRIVATE_SCHEMA,
        "attempt_number": 5,
        "outcome": "attempt_5_sent" if sent else "preflight_blocked",
        "document_name": checker.DOCUMENT_NAME,
        "document_sha256": operation["document_sha256"],
        "document_service_sha256": checker.ATTEMPT3_SERVICE_SHA256 if sent else None,
        "send_document_hash_sha256": checker.ATTEMPT3_SERVICE_SHA256 if sent else None,
        "document_hash_type": "Sha256",
        "document_version": 3 if sent else None,
        "readback_step_name": "fixedDesktopSDLFeasibility",
        "target_scope": "original-desktop-instance" if sent else "unresolved",
        "request_sha256": "d" * 64 if sent else None,
        "reservation_sha256": "e" * 64 if sent else None,
        "diagnostic_sha256": "f" * 64,
        "review_sha256": operation["independent_review_sha256"],
        "operation_fingerprint": operation["operation_fingerprint"],
        "source_sha256": source,
        "package_allowlist_sha256": operation["package_allowlist_sha256"],
        "dispatch_state": "reconciled" if sent else "not_sent",
        "send_count": 1 if sent else 0,
        "readback_status": "complete" if sent else "not_attempted",
        "terminal_status": "Success" if sent else "not_observed",
        "response_code": 0 if sent else None,
        "guest_result": guest,
        "candidate_selected": bool(sent and guest is not None),
        "blocker": None if sent and guest is not None else "heartbeat-blocked",
    }


def passing_guest(checker):
    def audio(channels: int):
        return {
            "requested_format": "s16", "requested_rate_hz": 48000,
            "requested_channels": channels, "requested_interleaved": True,
            "queried_format": "s16", "queried_rate_hz": 48000,
            "queried_channels": channels, "queried_interleaved": True,
            "query_succeeded": True, "initially_paused": True,
            "progress_drained": True,
        }

    return {
        "schema": checker.GUEST_SCHEMA,
        "stage": "native", "process_exit": 0,
        "target": {
            "os": "Ubuntu 24.04", "architecture": "x86_64", "session_type": "x11",
            "portal": "available", "video_driver": "x11", "audio_driver": "pulseaudio",
        },
        "sdl": {
            "version": "3.4.20", "archive_sha256": checker.SDL_SHA256,
            "binary_sha256": "2" * 64,
        },
        "probe": {
            "schema": 1, "stage": "native", "process_exit": 0,
            "failure_stage": "none", "frames": 180, "sdl_version": "3.4.20",
            "video_driver": "x11", "audio_driver": "pulseaudio",
            "audio_profiles": {"a78": audio(1), "dmg": audio(2)},
            "scenarios": {key: "pass" for key in checker.SCENARIO_KEYS},
            "cleanup": "pass",
        },
        "package_setup": {"state": "already_present", "installed_count": 0,
                          "versions_sha256": "3" * 64},
        "toolchain": {"packages": []},
        "cleanup": "pass", "blocker": None,
        "session_recovery": {"action": "created", "type": "virtual", "xdcv": "present"},
    }


class Attempt5EvidenceTests(unittest.TestCase):
    def _patched_bindings(self, checker):
        source, operation = fixture_binding(checker)
        return (
            patch.object(checker, "attempt5_source_hashes", return_value=source),
            patch.object(checker, "_attempt5_operation_binding", return_value=("1" * 64, operation)),
            patch.object(checker, "fixed_document", return_value={"fixed": True}),
            patch.object(checker, "canonical_document_digest", return_value=operation["document_sha256"]),
        )

    def test_zero_send_capture_uses_only_fixed_readback_and_preserves_attempt4(self):
        with tempfile.TemporaryDirectory(prefix="libfuturo-phase8-attempt5-") as directory:
            checker, preserved = load_checker(Path(directory))
            before = {key: path.read_bytes() if path.exists() else None for key, path in preserved.items()}
            envelope = private_envelope(checker)
            stdout = json.dumps(envelope, sort_keys=True, separators=(",", ":")).encode() + b"\n"

            class FakeProcess:
                returncode = 0

                def communicate(self, timeout=None):
                    self_test.assertGreater(timeout, 0)
                    return stdout, b""

            self_test = self
            with patch.object(checker, "run_preflight", return_value={"status": "pass"}), \
                 patch.object(checker, "verify_historical_attempt_records", return_value=({}, {})), \
                 patch.object(checker.subprocess, "Popen", return_value=FakeProcess()) as popen, \
                 self._patched_bindings(checker)[0], self._patched_bindings(checker)[1], \
                 self._patched_bindings(checker)[2], self._patched_bindings(checker)[3]:
                result = checker.run_native_attempt_5_readback()
            self.assertEqual(result, {"status": "blocked", "candidate_selected": False})
            args, kwargs = popen.call_args
            self.assertEqual(args[0], [str(checker.ATTEMPT5_PRIVATE_WRAPPER), "desktop-sdl-feasibility-attempt-5-readback"])
            self.assertEqual(kwargs["stderr"], checker.subprocess.DEVNULL)
            self.assertEqual({key: path.read_bytes() if path.exists() else None for key, path in preserved.items()}, before)
            self.assertTrue(checker.ATTEMPT5_EVIDENCE_PATH.is_file())
            evidence = json.loads(checker.ATTEMPT5_EVIDENCE_PATH.read_text(encoding="utf-8"))
            self.assertEqual(evidence["send_count"], 0)
            self.assertFalse(evidence["candidate_selected"])
            self.assertEqual(checker.ATTEMPT5_EVIDENCE_PATH.stat().st_mode & 0o777, 0o600)

    def test_attempt4_public_bytes_are_checked_after_readback_before_attempt5_publish(self):
        with tempfile.TemporaryDirectory(prefix="libfuturo-phase8-attempt5-mutation-") as directory:
            checker, preserved = load_checker(Path(directory))
            envelope = private_envelope(checker)
            stdout = json.dumps(envelope, sort_keys=True, separators=(",", ":")).encode() + b"\n"

            class MutatingProcess:
                returncode = 0

                def communicate(self, timeout=None):
                    preserved["attempt4_result"].write_bytes(b"changed by fixture\n")
                    return stdout, b""

            with patch.object(checker, "run_preflight", return_value={"status": "pass"}), \
                 patch.object(checker, "verify_historical_attempt_records", return_value=({}, {})), \
                 patch.object(checker.subprocess, "Popen", return_value=MutatingProcess()), \
                 self._patched_bindings(checker)[0], self._patched_bindings(checker)[1], \
                 self._patched_bindings(checker)[2], self._patched_bindings(checker)[3]:
                with self.assertRaises(checker.ValidationError):
                    checker.run_native_attempt_5_readback()
            self.assertFalse(checker.ATTEMPT5_EVIDENCE_PATH.exists())

    def test_exact_schema_rejects_account_arn_principal_profile_credentials_raw_and_pii_fields(self):
        with tempfile.TemporaryDirectory(prefix="libfuturo-phase8-attempt5-private-fields-") as directory:
            checker, _ = load_checker(Path(directory))
            source, operation = fixture_binding(checker)
            base = private_envelope(checker)
            fields = {
                "account_id": "not-retained", "instance_id": "not-retained",
                "principal_arn": "not-retained", "profile_name": "not-retained",
                "credentials": "not-retained", "raw_response": "not-retained",
                "email": "not-retained", "user_name": "not-retained",
            }
            for key, value in fields.items():
                with self.subTest(field=key), self.assertRaises(checker.ValidationError):
                    checker._attempt5_normalize_private_envelope(
                        {**base, key: value}, operation, "1" * 64,
                    )
            for key, value in (("outcome", []), ("document_service_sha256", []),
                               ("target_scope", []), ("dispatch_state", []),
                               ("readback_status", []), ("terminal_status", [])):
                with self.subTest(malformed=key), self.assertRaises(checker.ValidationError):
                    checker._attempt5_normalize_private_envelope({**base, key: value}, operation, "1" * 64)
            sanitized = checker._attempt5_normalize_private_envelope(
                {**base, "blocker": ["private"]}, operation, "1" * 64,
            )
            self.assertEqual(sanitized["blocker"], "other")
            for private_text in (
                "account arn:aws:iam::123456789012:role/example",
                "target i-0123456789abcdef0",
                "account number 123456789012",
                "operator user@example.com",
                "AWS_PROFILE=personal",
                "principal_arn=private",
                "session_token=private",
            ):
                with self.subTest(private_text=private_text), self.assertRaises(checker.ValidationError):
                    checker._reject_attempt5_private_text(private_text, label="test")
            guest_envelope = private_envelope(
                checker, sent=True, guest=passing_guest(checker),
            )
            for field in ("raw_response", "account_id", "principal_arn", "email"):
                changed_guest = copy.deepcopy(guest_envelope)
                changed_guest["guest_result"][field] = "do-not-print"
                with self.subTest(guest_field=field), self.assertRaises(checker.ValidationError):
                    checker._attempt5_normalize_private_envelope(changed_guest, operation, "1" * 64)
            self.assertEqual(set(source), {"fixed-source"})

    def test_private_review_digest_binds_the_independent_review_not_operation_record(self):
        with tempfile.TemporaryDirectory(prefix="libfuturo-phase8-attempt5-review-binding-") as directory:
            checker, _ = load_checker(Path(directory))
            envelope = private_envelope(checker)
            _, operation = fixture_binding(checker)
            normalized = checker._attempt5_normalize_private_envelope(
                envelope, operation, "1" * 64,
            )
            self.assertEqual(normalized["review_sha256"], operation["independent_review_sha256"])
            with self.assertRaises(checker.ValidationError):
                checker._attempt5_normalize_private_envelope(
                    {**envelope, "review_sha256": "1" * 64}, operation, "1" * 64,
                )

    def test_saved_evidence_uses_frozen_send_source_map_after_local_capture_fix(self):
        with tempfile.TemporaryDirectory(prefix="libfuturo-phase8-attempt5-frozen-source-") as directory:
            checker, _ = load_checker(Path(directory))
            sent_guest = {
                "schema": checker.GUEST_SCHEMA,
                "stage": "preflight",
                "process_exit": 22,
                "target": {"architecture": "x86_64", "audio_driver": "unknown",
                           "os": "Ubuntu 24.04", "portal": "not_observed",
                           "session_type": "unknown", "video_driver": "unknown"},
                "sdl": {"archive_sha256": "not_built", "binary_sha256": "not_built",
                        "version": "not_built"},
                "probe": None,
                "package_setup": {"installed_count": 0, "state": "not_run",
                                  "versions_sha256": "not_observed"},
                "toolchain": {"packages": []}, "cleanup": "pass",
                "blocker": "dcv_inventory_invalid",
                "session_recovery": {"action": "blocked", "type": "unknown", "xdcv": "unknown"},
            }
            envelope = private_envelope(checker, sent=True, guest=sent_guest)
            envelope.update({
                "terminal_status": "Failed", "response_code": 22,
                "blocker": "native_contract_not_passed",
                "send_count": 1, "dispatch_state": "dispatched",
            })
            source, operation = fixture_binding(checker)
            expected_doc = operation["document_sha256"]
            write_operation_review(checker, operation)
            envelope["review_sha256"] = operation["independent_review_sha256"]
            evidence = checker._attempt5_evidence_record(
                envelope, checker.sha256_bytes(checker.ATTEMPT5_OPERATION_REVIEW_PATH.read_bytes()),
                source, expected_doc, 0,
                checker._attempt5_preserved_public_evidence_snapshot(),
            )
            with patch.object(checker, "attempt5_source_hashes", return_value={"fixed-source": "z" * 64}), \
                 patch.object(checker, "fixed_document", return_value={"fixed": True}), \
                 patch.object(checker, "canonical_document_digest", return_value=expected_doc):
                with self.assertRaises(checker.ValidationError):
                    checker._attempt5_operation_binding()
                _, historical_operation = checker._attempt5_operation_binding(require_current_sources=False)
                self.assertEqual(historical_operation["source_sha256"], source)
                result = checker.validate_attempt5_evidence_record(evidence)
            self.assertEqual(result["status"], "blocked")
            self.assertFalse(result["candidate_selected"])

    def test_raw_private_readback_text_is_not_printed_on_refusal(self):
        with tempfile.TemporaryDirectory(prefix="libfuturo-phase8-attempt5-redaction-") as directory:
            checker, _ = load_checker(Path(directory))
            envelope = {**private_envelope(checker), "raw_response": "private-secret-must-not-escape"}
            stdout = json.dumps(envelope, sort_keys=True, separators=(",", ":")).encode() + b"\n"

            class FakeProcess:
                returncode = 0

                def communicate(self, timeout=None):
                    return stdout, b"private-stderr-must-not-escape"

            output, errors = io.StringIO(), io.StringIO()
            patches = self._patched_bindings(checker)
            with patch.object(checker, "run_preflight", return_value={"status": "pass"}), \
                 patch.object(checker, "verify_historical_attempt_records", return_value=({}, {})), \
                 patch.object(checker.subprocess, "Popen", return_value=FakeProcess()), \
                 patches[0], patches[1], patches[2], patches[3], \
                 redirect_stdout(output), redirect_stderr(errors):
                exit_code = checker.main(["--capture-native-attempt-5-evidence"])
            self.assertEqual(exit_code, 2)
            self.assertNotIn("private-secret-must-not-escape", output.getvalue() + errors.getvalue())
            self.assertNotIn("private-stderr-must-not-escape", output.getvalue() + errors.getvalue())
            self.assertFalse(checker.ATTEMPT5_EVIDENCE_PATH.exists())

    def test_all_native_criteria_are_required_for_candidate_selection(self):
        with tempfile.TemporaryDirectory(prefix="libfuturo-phase8-attempt5-native-") as directory:
            checker, preserved = load_checker(Path(directory))
            guest = passing_guest(checker)
            envelope = private_envelope(checker, sent=True, guest=guest)
            source, operation = fixture_binding(checker)
            normalized = checker._attempt5_normalize_private_envelope(envelope, operation, "1" * 64)
            self.assertTrue(checker._attempt5_candidate(normalized))
            for scenario in checker.SCENARIO_KEYS:
                changed = copy.deepcopy(normalized)
                changed["guest_result"]["probe"]["scenarios"][scenario] = "fail"
                self.assertFalse(checker._attempt5_candidate(changed), scenario)
            changed_target = copy.deepcopy(normalized)
            changed_target["guest_result"]["target"]["session_type"] = "wayland"
            self.assertFalse(checker._attempt5_candidate(changed_target), "X11 target")
            self.assertEqual(set(preserved), set(checker.ATTEMPT5_PRESERVED_EVIDENCE_PATHS))

    def test_attempt5_evidence_file_is_exclusive_and_duplicate_json_is_refused(self):
        with tempfile.TemporaryDirectory(prefix="libfuturo-phase8-attempt5-exclusive-") as directory:
            checker, _ = load_checker(Path(directory))
            checker.ATTEMPT5_EVIDENCE_PATH.write_bytes(b"first immutable result\n")
            os.chmod(checker.ATTEMPT5_EVIDENCE_PATH, 0o600)
            with self.assertRaises(checker.ValidationError):
                checker._write_attempt5_evidence({})
            self.assertEqual(checker.ATTEMPT5_EVIDENCE_PATH.read_bytes(), b"first immutable result\n")
            with self.assertRaises(ValueError):
                json.loads('{"schema":"a","schema":"b"}', object_pairs_hook=checker._unique_json_object)


if __name__ == "__main__":
    unittest.main(verbosity=2)

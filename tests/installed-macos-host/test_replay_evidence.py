#!/usr/bin/env python3
"""Regression checks for the versioned installed-app replay report."""

from __future__ import annotations

from copy import deepcopy
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import signal
import struct
import subprocess
import sys
from contextlib import redirect_stderr
from io import StringIO
from tempfile import TemporaryDirectory
import unittest
import zlib
from unittest.mock import patch

import replay_evidence


RELEASE = {
    "package_asset_sha256": "a" * 64,
    "receipt_sha256": "b" * 64,
    "release_tag": "v0.1.20",
    "core_build_id": "nesturbator-939bfbed1c72586fa101959794b60039f31754e8",
    "profile_id": "nesturbator-ntsc-v1",
}
CONSUMER_RUN_ID = "consumer:unit-001"
APP_RUN_ID = "app:unit-001"
DEFAULT = object()


ISOLATION = {
    "checkout": "denied", "build": "denied", "original_stage": "absent",
    "moved_prefix": "used", "replay_stage": "passed",
}


def consumer_boundary(run_id=CONSUMER_RUN_ID, definition=None):
    definition = replay_evidence.default_definition() if definition is None else definition
    return {
        "run_id": run_id,
        "proof": "fixed-guest-replay",
        "status": "pass",
        "package_verification": "exact-package-moved-consumer-pass",
        "isolation": deepcopy(ISOLATION),
        "observations": {
            "scenario_sha256": replay_evidence.scenario_sha256(definition),
            "fixture_id": definition["fixture"]["id"],
            "fixture_bytes": definition["fixture"]["bytes"],
            "fixture_sha256": definition["fixture"]["sha256"],
            "profile_id": definition["profile_id"],
            "core_build_id": RELEASE["core_build_id"],
            "video_format": "rgb24",
            "audio_format": "pcm_s16le",
            "checkpoints": [
                {
                    "advance": step["through_advance"],
                    "buttons": step["buttons"],
                    "rgb": step["expected"]["rgb"],
                    "pcm_count": 798,
                    "pcm_signal": "silence",
                }
                for step in definition["steps"]
            ],
        },
        "artifact": {
            "evidence_sha256": "c" * 64,
            "executable_sha256": "d" * 64,
            "installed_build_id": "sha256:" + "e" * 64,
        },
    }


def app_boundary(bundle_id=replay_evidence.TEST_APP_BUNDLE_ID,
                 run_id=APP_RUN_ID, definition=None):
    definition = replay_evidence.default_definition() if definition is None else definition
    return {
        "run_id": run_id,
        "proof": "nes-replay",
        "status": "pass",
        "observations": {
            "profile_id": definition["profile_id"],
            "core_build_id": RELEASE["core_build_id"],
            "generation": 1,
            "video_format": "rgb24",
            "audio_format": "pcm_s16le",
            "checkpoints": [
                {
                    "advance": step["through_advance"],
                    "buttons": step["buttons"],
                    "rgb": step["expected"]["rgb"],
                    "pcm_count": 798,
                    "pcm_signal": "silence",
                }
                for step in definition["steps"]
            ],
        },
        "artifact": {
            "bundle_id": bundle_id,
            "executable_sha256_before": "f" * 64,
            "executable_sha256_after": "f" * 64,
        },
        "clean_exit": {
            "app_result": "pass",
            "supervisor_status": 0,
            "termination": "confirmed",
        },
    }


def make_report(consumer=DEFAULT, app=DEFAULT, failure_stage=None, definition=None):
    definition = replay_evidence.default_definition() if definition is None else definition
    if consumer is DEFAULT:
        consumer = consumer_boundary(definition=definition)
    if app is DEFAULT:
        app = app_boundary(definition=definition)
    capture, _ = complete_capture_evidence(definition)
    return replay_evidence.prepare_replay(
        definition=definition,
        release=deepcopy(RELEASE),
        consumer=consumer,
        app=app,
        expected_consumer_run_id=CONSUMER_RUN_ID,
        expected_app_run_id=APP_RUN_ID,
        failure_stage=failure_stage,
        events=capture["events"],
        frames=capture["frames"],
        capture_status=capture["capture_status"],
    )


def consumer_evidence_record():
    definition = replay_evidence.default_definition()
    boundary = consumer_boundary()
    return {
        "schema_version": 1,
        "status": "exact-package-moved-consumer-pass",
        "artifact": {
            "sha256": RELEASE["package_asset_sha256"],
            "tag": RELEASE["release_tag"],
            "provider_receipt": {"sha256": RELEASE["receipt_sha256"]},
        },
        "provider_package": {
            "profile_id": RELEASE["profile_id"],
            "libfuturo_build_id": "sha256:" + "e" * 64,
        },
        "consumer": {
            "result": "pass",
            "fixture": {
                "id": replay_evidence.FIXTURE_ID,
                "bytes": replay_evidence.FIXTURE_BYTES,
                "sha256": replay_evidence.FIXTURE_SHA256,
            },
            "profile_observation": (
                "id=nesturbator-ntsc-v1 "
                "core_build_id=nesturbator-939bfbed1c72586fa101959794b60039f31754e8"
            ),
            "buffer_observation": (
                "video=RGB24/256x240 "
                "audio=s16-native-mono/48000/1 capacity=799"
            ),
            "frame_observation": (
                "neutral_rgb=ba3100 pressed_rgb=690a00 "
                "audio_oracle=silence result=pass"
            ),
            "executable_sha256": "d" * 64,
            "replay": {
                "status": "fixed-guest-replay-pass",
                "run_id": CONSUMER_RUN_ID,
                "scenario_sha256": replay_evidence.scenario_sha256(definition),
                "fixture": deepcopy(definition["fixture"]),
                "profile_id": definition["profile_id"],
                "core_build_id": RELEASE["core_build_id"],
                "video_format": "rgb24",
                "audio_format": "pcm_s16le",
                "checkpoints": deepcopy(boundary["observations"]["checkpoints"]),
                "isolation": deepcopy(ISOLATION),
            },
        },
    }


def scenario_with_steps(count):
    definition = replay_evidence.default_definition()
    template = definition["steps"][0]
    definition["steps"] = []
    for index in range(count):
        step = deepcopy(template)
        step["through_advance"] = index + 1
        step["buttons"] = index % 2
        definition["steps"].append(step)
    return definition


def report_for(definition, consumer_id, app_id):
    capture, _ = complete_capture_evidence(definition)
    return replay_evidence.prepare_replay(
        definition=definition,
        release=deepcopy(RELEASE),
        consumer=consumer_boundary(consumer_id, definition),
        app=app_boundary(run_id=app_id, definition=definition),
        expected_consumer_run_id=consumer_id,
        expected_app_run_id=app_id,
        events=capture["events"],
        frames=capture["frames"],
        capture_status=capture["capture_status"],
    )


def partial_frame_capture(definition):
    advance = definition["steps"][0]["through_advance"]
    complete, _ = complete_capture_evidence(definition)
    last_event = next(
        index for index, event in enumerate(complete["events"])
        if event["event_type"] == "frame-output"
        and event["guest_advance_id"] == advance
    )
    return {
        "schema_version": 1,
        "events": complete["events"][:last_event + 1],
        "frames": [{
            "artifact_id": "core-01",
            "file": "core-frame-01.png",
            "boundary": "core",
            "monotonic_ns": 1,
            "guest_advance_id": advance,
            "guest_frame_sequence": advance,
            "host_callback_id": None,
            "width": 256,
            "height": 240,
            "pixel_format": "rgba8",
            "byte_length": 45,
            "sha256": "a" * 64,
        }],
        "capture_status": "incomplete",
    }


def _png_chunk(kind, data):
    return (
        len(data).to_bytes(4, "big") + kind + data
        + (zlib.crc32(kind + data) & 0xFFFFFFFF).to_bytes(4, "big")
    )


def _png_image(width, height, *, metadata=False):
    header = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    scanline = b"\0" + bytes(width * 4)
    pixels = zlib.compress(scanline * height)
    chunks = [_png_chunk(b"IHDR", header)]
    if metadata:
        chunks.append(_png_chunk(b"tEXt", b"Comment\0fixture metadata"))
    chunks.extend((_png_chunk(b"IDAT", pixels), _png_chunk(b"IEND", b"")))
    return b"\x89PNG\r\n\x1a\n" + b"".join(chunks)


def complete_capture_evidence(definition):
    events = []
    frames = []
    artifacts = {}
    current_ns = 0
    callback_id = 0
    checkpoint_numbers = {
        step["through_advance"]: index + 1
        for index, step in enumerate(definition["steps"])
    }

    def add_event(event_type, advance, frame=None, callback=None):
        nonlocal current_ns
        current_ns += 1000
        event = {
            "event_seq": len(events) + 1,
            "event_type": event_type,
            "monotonic_ns": current_ns,
            "guest_advance_id": advance,
            "guest_frame_sequence": frame,
            "host_callback_id": callback,
        }
        events.append(event)
        return event

    for advance in range(1, definition["steps"][-1]["through_advance"] + 1):
        add_event("advance-started", advance)
        add_event("input-received", advance)
        add_event("input-sampled", advance)
        add_event("core-advance-started", advance)
        add_event("audio-output", advance, advance)
        callback_id += 1
        add_event("audio-submitted", advance, advance, callback_id)
        frame_output = add_event("advance-completed", advance, advance)
        frame_output = add_event("frame-output", advance, advance)
        callback_id += 1
        add_event("invalidation-scheduled", advance, advance, callback_id)

        checkpoint = checkpoint_numbers.get(advance)
        if checkpoint is None:
            continue
        callback_id += 1
        render_callback = callback_id
        add_event("render-started", advance, advance, render_callback)
        render_completed = add_event(
            "render-completed", advance, advance, render_callback
        )
        for boundary, width, height, timestamp, host_callback in (
            ("core", 256, 240, frame_output["monotonic_ns"], None),
            ("app", 320, 300, render_completed["monotonic_ns"], render_callback),
        ):
            file_name = f"{boundary}-frame-{checkpoint:02d}.png"
            data = _png_image(width, height)
            artifacts[file_name] = data
            frames.append({
                "artifact_id": f"{boundary}-{checkpoint:02d}",
                "file": file_name,
                "boundary": boundary,
                "monotonic_ns": timestamp,
                "guest_advance_id": advance,
                "guest_frame_sequence": advance,
                "host_callback_id": host_callback,
                "width": width,
                "height": height,
                "pixel_format": "rgba8",
                "byte_length": len(data),
                "sha256": hashlib.sha256(data).hexdigest(),
            })
    return {
        "schema_version": 1,
        "events": events,
        "frames": frames,
        "capture_status": "complete",
    }, artifacts


def report_with_capture(definition, capture, consumer=DEFAULT, app=DEFAULT,
                        failure_stage=None):
    if consumer is DEFAULT:
        consumer = consumer_boundary(definition=definition)
    if app is DEFAULT:
        app = app_boundary(definition=definition)
    return replay_evidence.prepare_replay(
        definition=definition,
        release=deepcopy(RELEASE),
        consumer=consumer,
        app=app,
        expected_consumer_run_id=CONSUMER_RUN_ID,
        expected_app_run_id=APP_RUN_ID,
        failure_stage=failure_stage,
        events=capture["events"],
        frames=capture["frames"],
        capture_status=capture["capture_status"],
    )


def write_capture_source(root, artifacts):
    root.mkdir(mode=0o700)
    for name, data in artifacts.items():
        path = root / name
        path.write_bytes(data)
        path.chmod(0o600)


def _mutate_app_checkpoint_output(text):
    expected_markers = {"native_replay_evidence: ", "nes-replay-result: "}
    seen_markers = set()
    rewritten = []
    for line in text.splitlines(keepends=True):
        for marker in expected_markers:
            offset = line.find(marker)
            if offset < 0:
                continue
            prefix = line[:offset]
            if prefix and re.fullmatch(r"\s*[0-9]+:\s*", prefix) is None:
                continue
            if marker in seen_markers:
                raise RuntimeError("app replay marker was duplicated")
            payload = json.loads(line[offset + len(marker):])
            observations = payload.get("observations", {})
            checkpoints = observations.get("checkpoints", [])
            if not checkpoints:
                raise RuntimeError("app replay checkpoints were missing")
            checkpoints[0]["rgb"] = [0, 0, 0]
            newline = "\n" if line.endswith("\n") else ""
            line = prefix + marker + json.dumps(payload, separators=(",", ":")) + newline
            seen_markers.add(marker)
            break
        rewritten.append(line)
    if seen_markers != expected_markers:
        raise RuntimeError("CTest output did not contain both app replay records")
    return "".join(rewritten)


class ReplayDiagnosticBundleTests(unittest.TestCase):
    def test_app_checkpoint_mismatch_control_rewrites_both_correlated_records(self):
        observations = {
            "checkpoints": [{"advance": 8, "rgb": [186, 49, 0]}]
        }
        native_record = {"run_id": "app:test", "observations": observations}
        result_record = {"run_id": "app:test", "observations": deepcopy(observations)}
        output = (
            "1: native_replay_evidence: " + json.dumps(native_record) + "\n"
            "1: nes-replay-result: " + json.dumps(result_record) + "\n"
        )

        mutated = _mutate_app_checkpoint_output(output)
        native_line, result_line = mutated.splitlines()
        self.assertEqual(
            [0, 0, 0],
            json.loads(native_line.split("native_replay_evidence: ", 1)[1])
            ["observations"]["checkpoints"][0]["rgb"],
        )
        self.assertEqual(
            [0, 0, 0],
            json.loads(result_line.split("nes-replay-result: ", 1)[1])
            ["observations"]["checkpoints"][0]["rgb"],
        )

    def create_failure_inputs(self, root):
        definition = replay_evidence.default_definition()
        capture, artifacts = complete_capture_evidence(definition)
        report = report_with_capture(
            definition, capture, consumer=None, failure_stage="consumer"
        )
        report_root = root / "report"
        report_root.mkdir(mode=0o700)
        source = root / "frame-source"
        write_capture_source(source, artifacts)
        report_path = report_root / "replay.json"
        replay_evidence.write_replay_report(report_path, report, source)

        scratch = root / "private-scratch"
        scratch.mkdir(mode=0o700)
        (scratch / "consumer.log").write_text(
            "nesturbator_exact_package: mode=replay result=fail "
            "/private/test/project/build/macos-player-nes/replay.log\n"
            "unrecognized diagnostic with /private/other/host/path\n"
            "replay_report: host=192.0.2.1 user=alex@example.test account_id=123456789012\n"
            "ROM bytes=private-content\n"
        )
        (scratch / "consumer.log").chmod(0o600)
        (scratch / "app.log").write_text(
            "replay_report: status=fail stage=consumer\n"
        )
        (scratch / "app.log").chmod(0o600)
        (scratch / "generated-nrom.nes").write_bytes(b"must never be retained")
        (scratch / "generated-nrom.nes").chmod(0o600)
        return report_path, scratch, report_root

    def test_installed_player_checkpoint_mismatch_is_retained_as_failed_evidence(self):
        with TemporaryDirectory(prefix="libfuturo-replay-bundle-test-") as temporary:
            root = Path(temporary)
            definition = replay_evidence.default_definition()
            capture, artifacts = complete_capture_evidence(definition)
            app = app_boundary(definition=definition)
            app["observations"]["checkpoints"][0]["rgb"] = [0, 0, 0]
            report = report_with_capture(
                definition,
                capture,
                app=app,
                failure_stage="app-check",
            )
            report_root = root / "report"
            report_root.mkdir(mode=0o700)
            source = root / "frame-source"
            write_capture_source(source, artifacts)
            report_path = report_root / "replay.json"
            replay_evidence.write_replay_report(report_path, report, source)
            scratch = root / "private-scratch"
            scratch.mkdir(mode=0o700)

            diagnostics = replay_evidence.write_failure_bundle(report_path, scratch)
            retained = replay_evidence.verify_failure_bundle(diagnostics)
            self.assertEqual("fail", retained["outcome"])
            self.assertEqual("app-check", retained["failure_stage"])
            self.assertEqual(
                [0, 0, 0], retained["app"]["observations"]["checkpoints"][0]["rgb"]
            )
            self.assertFalse(replay_evidence._boundary_valid(
                retained["app"], "app", definition, retained["release"]
            ))
            self.assertTrue(replay_evidence._boundary_evidence_valid(
                retained["app"], "app", definition, retained["release"]
            ))

            malformed = deepcopy(retained["app"])
            malformed["observations"]["checkpoints"][0]["rgb"] = "unbounded"
            self.assertFalse(replay_evidence._boundary_evidence_valid(
                malformed, "app", definition, retained["release"]
            ))

    def test_incomplete_capture_retains_valid_partial_events_and_frames(self):
        with TemporaryDirectory(prefix="libfuturo-replay-partial-bundle-test-") as temporary:
            root = Path(temporary)
            definition = replay_evidence.default_definition()
            capture, artifacts = complete_capture_evidence(definition)
            first_checkpoint = definition["steps"][0]["through_advance"]
            render_completion = next(
                index for index, event in enumerate(capture["events"])
                if event["event_type"] == "render-completed"
                and event["guest_advance_id"] == first_checkpoint
            )
            partial_capture = {
                **capture,
                "events": capture["events"][:render_completion + 1],
                "frames": capture["frames"][:2],
                "capture_status": "incomplete",
            }
            replay_evidence.validate_capture_evidence(partial_capture, definition)
            report = report_with_capture(
                definition,
                partial_capture,
                consumer=None,
                app=None,
                failure_stage="app-check",
            )
            report_root = root / "report"
            report_root.mkdir(mode=0o700)
            frame_source = root / "frame-source"
            write_capture_source(frame_source, artifacts)
            report_path = report_root / "replay.json"
            replay_evidence.write_replay_report(report_path, report, frame_source)
            scratch = root / "private-scratch"
            scratch.mkdir(mode=0o700)
            (scratch / "app.log").write_text(
                "nes-replay: checkpoint=20 result=fail\n"
            )
            (scratch / "app.log").chmod(0o600)

            diagnostics = replay_evidence.write_failure_bundle(report_path, scratch)
            retained = replay_evidence.verify_failure_bundle(diagnostics)
            self.assertEqual("incomplete", retained["capture_status"])
            self.assertEqual(2, len(retained["frames"]))
            self.assertGreater(len(retained["events"]), 0)
            self.assertEqual(
                {"report.json", "app.log", "core-frame-01.png", "app-frame-01.png"},
                {entry.name for entry in diagnostics.iterdir()},
            )

    def test_failure_bundle_contains_only_validated_report_frames_and_redacted_logs(self):
        with TemporaryDirectory(prefix="libfuturo-replay-bundle-test-") as temporary:
            root = Path(temporary)
            report_path, scratch, report_root = self.create_failure_inputs(root)
            diagnostics = replay_evidence.write_failure_bundle(
                report_path,
                scratch,
                path_labels={"/private/test/project": "[checkout]"},
            )

            report = replay_evidence.verify_failure_bundle(diagnostics)
            self.assertEqual("fail", report["outcome"])
            self.assertEqual("consumer", report["failure_stage"])
            allowed = {"report.json", "consumer.log", "app.log"} | {
                frame["file"] for frame in report["frames"]
            }
            self.assertEqual(allowed, {path.name for path in diagnostics.iterdir()})
            consumer_log = (diagnostics / "consumer.log").read_text()
            self.assertIn("[checkout]/build/macos-player-nes/replay.log", consumer_log)
            self.assertNotIn("/private/", consumer_log)
            self.assertNotIn("ROM bytes", consumer_log)
            self.assertNotIn("192.0.2.1", consumer_log)
            self.assertNotIn("alex@example.test", consumer_log)
            self.assertNotIn("123456789012", consumer_log)
            self.assertNotIn("generated-nrom.nes", " ".join(allowed))
            self.assertEqual(report_root / "replay.diagnostics", diagnostics)
            self.assertEqual(0o700, diagnostics.stat().st_mode & 0o777)

    def test_success_report_cannot_be_packaged(self):
        with TemporaryDirectory(prefix="libfuturo-replay-bundle-test-") as temporary:
            root = Path(temporary)
            definition = replay_evidence.default_definition()
            report = make_report()
            capture, artifacts = complete_capture_evidence(definition)
            report_root = root / "report"
            report_root.mkdir(mode=0o700)
            report_path = report_root / "replay.json"
            source = root / "frame-source"
            write_capture_source(source, artifacts)
            replay_evidence.write_replay_report(report_path, report, source)
            scratch = root / "private-scratch"
            scratch.mkdir(mode=0o700)

            with self.assertRaisesRegex(ValueError, "diagnostic-report-not-failed"):
                replay_evidence.write_failure_bundle(report_path, scratch)
            self.assertEqual("pass", replay_evidence.verify_report(report_path)["outcome"])

    def test_existing_destination_is_preserved(self):
        with TemporaryDirectory(prefix="libfuturo-replay-bundle-test-") as temporary:
            root = Path(temporary)
            report_path, scratch, report_root = self.create_failure_inputs(root)
            destination = report_root / "replay.diagnostics"
            destination.mkdir(mode=0o700)
            marker = destination / "owner-file"
            marker.write_text("preserve")
            marker.chmod(0o600)

            with self.assertRaisesRegex(ValueError, "diagnostic-destination-exists"):
                replay_evidence.write_failure_bundle(report_path, scratch)
            self.assertEqual("preserve", marker.read_text())

    def test_oversized_log_is_refused_without_publishing_a_partial_bundle(self):
        with TemporaryDirectory(prefix="libfuturo-replay-bundle-test-") as temporary:
            root = Path(temporary)
            report_path, scratch, report_root = self.create_failure_inputs(root)
            oversized = scratch / "consumer.log"
            oversized.write_bytes(b"x" * (replay_evidence.MAX_DIAGNOSTIC_LOG_BYTES + 1))
            oversized.chmod(0o600)

            with self.assertRaisesRegex(ValueError, "diagnostic-log-too-large"):
                replay_evidence.write_failure_bundle(report_path, scratch)
            self.assertFalse((report_root / "replay.diagnostics").exists())
            self.assertEqual("fail", replay_evidence.verify_report(report_path)["outcome"])

    def test_unexpected_bundle_entry_fails_verification(self):
        with TemporaryDirectory(prefix="libfuturo-replay-bundle-test-") as temporary:
            root = Path(temporary)
            report_path, scratch, report_root = self.create_failure_inputs(root)
            diagnostics = replay_evidence.write_failure_bundle(report_path, scratch)
            unexpected = diagnostics / "generated-nrom.nes"
            unexpected.write_bytes(b"not allowed")
            unexpected.chmod(0o600)

            with self.assertRaisesRegex(ValueError, "diagnostic-entry-allowlist"):
                replay_evidence.verify_failure_bundle(diagnostics)


class ReplayEvidenceContractTests(unittest.TestCase):
    def assert_report_fails_closed(self, *, consumer=DEFAULT, app=DEFAULT):
        report = make_report(consumer=consumer, app=app)
        self.assertEqual("fail", report["outcome"])
        self.assertIsNotNone(report["failure_stage"])
        replay_evidence.validate_report(report)

    def test_default_report_passes_with_both_distinct_boundaries(self):
        report = make_report()
        self.assertEqual("pass", report["outcome"])
        self.assertIsNone(report["failure_stage"])
        replay_evidence.validate_report(report, expect_app_checkpoints=3)

    def test_consumer_evidence_is_projected_from_its_actual_observation_fields(self):
        release, boundary = replay_evidence.consumer_boundary_from_evidence(
            consumer_evidence_record(),
            "c" * 64,
            CONSUMER_RUN_ID,
            RELEASE,
        )
        self.assertEqual(RELEASE, release)
        self.assertEqual("pass", boundary["status"])
        self.assertEqual("fixed-guest-replay", boundary["proof"])
        self.assertTrue(
            replay_evidence._boundary_valid(
                boundary, "consumer", replay_evidence.default_definition(), RELEASE
            )
        )

        for field, marker in (
            ("profile_observation", "core_build_id=nesturbator-939bfbed1c72586fa101959794b60039f31754e8"),
            ("buffer_observation", "video=RGB24/256x240"),
            ("buffer_observation", "audio=s16-native-mono/48000/1 capacity=799"),
            ("frame_observation", "audio_oracle=silence"),
        ):
            with self.subTest(field=field, marker=marker):
                evidence = consumer_evidence_record()
                evidence["consumer"][field] = evidence["consumer"][field].replace(marker, "missing")
                projected = replay_evidence.consumer_boundary_from_evidence(
                    evidence, "c" * 64, CONSUMER_RUN_ID, RELEASE
                )
                self.assertIsNone(projected)

    def test_either_missing_boundary_is_never_reported_as_pass(self):
        self.assert_report_fails_closed(consumer=None)
        self.assert_report_fails_closed(app=None)

    def test_missing_required_consumer_evidence_is_rejected(self):
        for field in ("proof", "status", "observations", "artifact",
                      "package_verification", "isolation"):
            with self.subTest(field=field):
                boundary = consumer_boundary()
                boundary.pop(field)
                self.assert_report_fails_closed(consumer=boundary)

    def test_missing_required_app_evidence_is_rejected(self):
        for field in ("proof", "status", "observations", "artifact", "clean_exit"):
            with self.subTest(field=field):
                boundary = app_boundary()
                boundary.pop(field)
                self.assert_report_fails_closed(app=boundary)

    def test_corrupt_boundary_identity_or_status_is_rejected(self):
        consumer_mutations = [
            lambda value: value.update(proof="nes-replay"),
            lambda value: value.update(status="fail"),
            lambda value: value["observations"].update(profile_id="other-profile"),
            lambda value: value["observations"].update(fixture_sha256="0" * 64),
            lambda value: value["artifact"].update(executable_sha256="not-a-digest"),
        ]
        app_mutations = [
            lambda value: value.update(proof="package-oracle"),
            lambda value: value.update(status="fail"),
            lambda value: value["observations"].update(profile_id="other-profile"),
            lambda value: value["observations"].update(core_build_id="other-build"),
            lambda value: value["artifact"].update(bundle_id="org.libfuturo.player"),
        ]
        for mutation in consumer_mutations:
            with self.subTest(boundary="consumer", mutation=mutation):
                boundary = consumer_boundary()
                mutation(boundary)
                self.assert_report_fails_closed(consumer=boundary)
        for mutation in app_mutations:
            with self.subTest(boundary="app", mutation=mutation):
                boundary = app_boundary()
                mutation(boundary)
                self.assert_report_fails_closed(app=boundary)

    def test_missing_duplicate_and_corrupt_checkpoints_are_rejected(self):
        missing = app_boundary()
        missing["observations"]["checkpoints"].pop()
        self.assert_report_fails_closed(app=missing)

        duplicate = app_boundary()
        points = duplicate["observations"]["checkpoints"]
        points[1] = deepcopy(points[0])
        self.assert_report_fails_closed(app=duplicate)

        wrong_output = app_boundary()
        wrong_output["observations"]["checkpoints"][1]["rgb"] = [0, 0, 0]
        self.assert_report_fails_closed(app=wrong_output)

    def test_wrong_or_stale_run_id_is_rejected_at_both_boundaries(self):
        self.assert_report_fails_closed(
            consumer=consumer_boundary(run_id="consumer:stale-run")
        )
        self.assert_report_fails_closed(
            app=app_boundary(run_id="app:stale-run")
        )

    def test_expected_run_ids_must_be_valid_and_distinct(self):
        with self.assertRaisesRegex(ValueError, "expected-run-ids"):
            replay_evidence.prepare_replay(
                release=deepcopy(RELEASE),
                consumer=consumer_boundary(),
                app=app_boundary(),
                expected_consumer_run_id=APP_RUN_ID,
                expected_app_run_id=APP_RUN_ID,
            )

    def test_app_executable_digest_must_be_valid_and_unchanged(self):
        invalid_digest = app_boundary()
        invalid_digest["artifact"]["executable_sha256_before"] = "not-a-digest"
        self.assert_report_fails_closed(app=invalid_digest)

        changed_digest = app_boundary()
        changed_digest["artifact"]["executable_sha256_after"] = "0" * 64
        self.assert_report_fails_closed(app=changed_digest)

    def test_app_cleanup_must_be_confirmed(self):
        for key, value in (("app_result", "fail"),
                           ("supervisor_status", 1),
                           ("termination", "unknown")):
            with self.subTest(field=key):
                app = app_boundary()
                app["clean_exit"][key] = value
                self.assert_report_fails_closed(app=app)

    def test_report_scenario_digest_and_release_profile_must_match(self):
        report = make_report()
        report["scenario_sha256"] = "0" * 64
        with self.assertRaisesRegex(ValueError, "scenario-digest"):
            replay_evidence.validate_report(report)

        report = make_report()
        report["release"]["profile_id"] = "other-profile"
        with self.assertRaisesRegex(ValueError, "release-identity"):
            replay_evidence.validate_report(report)

    def test_report_reader_rejects_duplicate_top_level_and_nested_json_keys(self):
        encoded = replay_evidence.canonical_json_bytes(make_report())
        consumer_id = b'"run_id":"consumer:unit-001"'
        status = b'"status":"pass"'
        cases = (
            b'{"outcome":"fail",' + encoded[1:],
            encoded.replace(consumer_id,
                            b'"run_id":"consumer:conflict",' + consumer_id,
                            1),
            encoded.replace(status, b'"status":"fail",' + status, 1),
        )
        with TemporaryDirectory() as directory:
            path = Path(directory) / "report.json"
            for index, payload in enumerate(cases):
                with self.subTest(index=index):
                    path.write_bytes(payload)
                    with self.assertRaisesRegex(ValueError, "json-duplicate-key"):
                        replay_evidence.read_report(path)

    def test_checkpoint_count_cli_fails_cleanly_for_malformed_failed_report(self):
        report = make_report()
        report["app"] = []
        report["outcome"] = "fail"
        report["failure_stage"] = "app-check"
        with TemporaryDirectory() as directory:
            path = Path(directory) / "failed-report.json"
            path.write_text(json.dumps(report), encoding="utf-8")
            stderr = StringIO()
            with redirect_stderr(stderr):
                result = replay_evidence.main([
                    "verify", str(path), "--expect-app-checkpoints", "3"
                ])
            self.assertEqual(1, result)
            self.assertIn("stage=checkpoint-app", stderr.getvalue())

    def test_duplicate_boundary_run_ids_cannot_produce_a_passing_report(self):
        app = app_boundary(run_id=CONSUMER_RUN_ID)
        report = make_report(app=app)
        self.assertEqual("fail", report["outcome"])
        self.assertEqual("evidence", report["failure_stage"])

    def test_invalid_integer_types_are_rejected(self):
        app = app_boundary()
        app["observations"]["checkpoints"][1]["buttons"] = True
        self.assert_report_fails_closed(app=app)

        report = make_report()
        report["schema_version"] = True
        with self.assertRaisesRegex(ValueError, "report-version"):
            replay_evidence.validate_report(report)

    def test_frame_sequence_rejects_boolean_alias_for_guest_advance(self):
        definition = scenario_with_steps(3)
        capture = partial_frame_capture(definition)
        capture["frames"][0]["guest_frame_sequence"] = True
        with self.assertRaisesRegex(ValueError, "frame-metadata"):
            replay_evidence.validate_capture_evidence(capture, definition)

    def test_complete_capture_has_three_linked_private_frame_pairs(self):
        definition = replay_evidence.default_definition()
        capture, _ = complete_capture_evidence(definition)
        replay_evidence.validate_capture_evidence(capture, definition)
        self.assertEqual(222, len(capture["events"]))
        self.assertEqual(6, len(capture["frames"]))
        for frame in capture["frames"]:
            self.assertEqual(Path(frame["file"]).name, frame["file"])
            self.assertNotIn("/", frame["file"])
            self.assertNotIn("\\", frame["file"])

    def test_event_timestamps_must_be_monotonic(self):
        definition = replay_evidence.default_definition()
        capture, _ = complete_capture_evidence(definition)
        capture["events"][1]["monotonic_ns"] = capture["events"][0]["monotonic_ns"] - 1
        with self.assertRaisesRegex(ValueError, "event-time-order"):
            replay_evidence.validate_capture_evidence(capture, definition)

    def test_guest_event_lifecycle_rejects_reordering_and_duplicates(self):
        definition = replay_evidence.default_definition()
        capture, _ = complete_capture_evidence(definition)
        capture["events"][0]["event_type"], capture["events"][2]["event_type"] = (
            capture["events"][2]["event_type"], capture["events"][0]["event_type"]
        )
        with self.assertRaisesRegex(ValueError, "event-lifecycle-order"):
            replay_evidence.validate_capture_evidence(capture, definition)

        capture, _ = complete_capture_evidence(definition)
        duplicate = deepcopy(capture["events"][2])
        duplicate["event_seq"] = len(capture["events"]) + 1
        duplicate["monotonic_ns"] = capture["events"][-1]["monotonic_ns"] + 1000
        capture["events"].append(duplicate)
        with self.assertRaisesRegex(ValueError, "event-lifecycle-duplicate"):
            replay_evidence.validate_capture_evidence(capture, definition)

    def test_guest_advances_cannot_overlap(self):
        definition = replay_evidence.default_definition()
        events = []
        for event_type, advance in (
            ("advance-started", 1),
            ("input-received", 1),
            ("input-sampled", 1),
            ("core-advance-started", 1),
            ("advance-started", 2),
        ):
            events.append({
                "event_seq": len(events) + 1,
                "event_type": event_type,
                "monotonic_ns": (len(events) + 1) * 1000,
                "guest_advance_id": advance,
                "guest_frame_sequence": None,
                "host_callback_id": None,
            })
        capture = {
            "schema_version": replay_evidence.SCHEMA_VERSION,
            "events": events,
            "frames": [],
            "capture_status": "incomplete",
        }
        with self.assertRaisesRegex(ValueError, "event-lifecycle-overlap"):
            replay_evidence.validate_capture_evidence(capture, definition)

    def test_next_advance_requires_prior_frame_output(self):
        definition = replay_evidence.default_definition()
        events = []
        for event_type, advance, frame in (
            ("advance-started", 1, None),
            ("input-received", 1, None),
            ("input-sampled", 1, None),
            ("core-advance-started", 1, None),
            ("advance-completed", 1, 1),
            ("advance-started", 2, None),
        ):
            events.append({
                "event_seq": len(events) + 1,
                "event_type": event_type,
                "monotonic_ns": (len(events) + 1) * 1000,
                "guest_advance_id": advance,
                "guest_frame_sequence": frame,
                "host_callback_id": None,
            })
        capture = {
            "schema_version": replay_evidence.SCHEMA_VERSION,
            "events": events,
            "frames": [],
            "capture_status": "incomplete",
        }
        with self.assertRaisesRegex(ValueError, "event-lifecycle-overlap"):
            replay_evidence.validate_capture_evidence(capture, definition)

    def test_incomplete_event_capture_still_obeys_duration_limit(self):
        definition = replay_evidence.default_definition()
        capture, _ = complete_capture_evidence(definition)
        capture["capture_status"] = "incomplete"
        capture["events"][-1]["monotonic_ns"] = (
            capture["events"][0]["monotonic_ns"]
            + replay_evidence.MAX_REPLAY_DURATION_SECONDS * 1_000_000_000 + 1
        )
        with self.assertRaisesRegex(ValueError, "event-duration"):
            replay_evidence.validate_capture_evidence(capture, definition)

    def test_png_decompression_is_bounded_and_rejects_trailing_stream_data(self):
        header = struct.pack(">IIBBBBB", 1, 1, 8, 6, 0, 0, 0)

        def png_for(compressed):
            chunks = [
                _png_chunk(b"IHDR", header),
                _png_chunk(b"IDAT", compressed),
                _png_chunk(b"IEND", b""),
            ]
            return b"\x89PNG\r\n\x1a\n" + b"".join(chunks)

        expansion = zlib.compress(b"\0" + bytes(4) + bytes(1024 * 1024))
        with self.assertRaisesRegex(ValueError, "frame-png-image-extent"):
            replay_evidence._png_dimensions_and_metadata_free(png_for(expansion))

        trailing = zlib.compress(b"\0" + bytes(4)) + b"trailing"
        with self.assertRaisesRegex(ValueError, "frame-png-image-data"):
            replay_evidence._png_dimensions_and_metadata_free(png_for(trailing))

        truncated = zlib.compress(b"\0" + bytes(4))[:-1]
        with self.assertRaisesRegex(ValueError, "frame-png-image-data"):
            replay_evidence._png_dimensions_and_metadata_free(png_for(truncated))

    def test_event_guest_advance_identity_must_be_positive(self):
        definition = replay_evidence.default_definition()
        capture, _ = complete_capture_evidence(definition)
        capture["events"][0]["guest_advance_id"] = 0
        with self.assertRaisesRegex(ValueError, "event-guest_advance_id"):
            replay_evidence.validate_capture_evidence(capture, definition)

    def test_late_invalidation_rejects_advance_past_final_checkpoint(self):
        definition = replay_evidence.default_definition()
        capture, _ = complete_capture_evidence(definition)
        replay_evidence.validate_capture_evidence(capture, definition)
        last = capture["events"][-1]
        final_advance = definition["steps"][-1]["through_advance"]
        late = {
            "event_type": "invalidation-scheduled",
            "event_seq": last["event_seq"] + 1,
            "monotonic_ns": last["monotonic_ns"] + 1,
            "guest_advance_id": final_advance + 1,
            "guest_frame_sequence": final_advance + 1,
            "host_callback_id": last["host_callback_id"] + 1,
        }
        capture["events"].append(late)
        with self.assertRaisesRegex(
            replay_evidence.ReplayAdvanceOutOfRange, "event-guest_advance_id"
        ) as rejected:
            replay_evidence.validate_capture_evidence(capture, definition)
        self.assertEqual(
            rejected.exception.diagnostic,
            f"event_type=invalidation-scheduled event_seq={late['event_seq']} "
            f"guest_advance_id={final_advance + 1} final_advance={final_advance}",
        )
        late["guest_advance_id"] = 10**30
        with self.assertRaises(replay_evidence.ReplayAdvanceOutOfRange) as oversized:
            replay_evidence.validate_capture_evidence(capture, definition)
        self.assertIn("guest_advance_id=over-limit", oversized.exception.diagnostic)

    def test_duplicate_event_sequence_is_rejected(self):
        definition = replay_evidence.default_definition()
        capture, _ = complete_capture_evidence(definition)
        capture["events"][1]["event_seq"] = capture["events"][0]["event_seq"]
        with self.assertRaisesRegex(ValueError, "event-sequence"):
            replay_evidence.validate_capture_evidence(capture, definition)

    def test_guest_frame_links_and_host_callbacks_cannot_claim_guest_progress(self):
        definition = replay_evidence.default_definition()
        capture, _ = complete_capture_evidence(definition)
        sampled = next(e for e in capture["events"] if e["event_type"] == "input-sampled")
        sampled["guest_frame_sequence"] = sampled["guest_advance_id"] + 1
        with self.assertRaisesRegex(ValueError, "event-guest-identity"):
            replay_evidence.validate_capture_evidence(capture, definition)

        capture, _ = complete_capture_evidence(definition)
        completed = next(e for e in capture["events"] if e["event_type"] == "advance-completed")
        completed["host_callback_id"] = 900
        with self.assertRaisesRegex(ValueError, "event-guest-has-host-callback"):
            replay_evidence.validate_capture_evidence(capture, definition)

    def test_capture_schema_event_count_and_duration_limits_are_enforced(self):
        definition = replay_evidence.default_definition()
        capture, _ = complete_capture_evidence(definition)
        capture["schema_version"] = 2
        with self.assertRaisesRegex(ValueError, "capture-evidence-version"):
            replay_evidence.validate_capture_evidence(capture, definition)

        capture, _ = complete_capture_evidence(definition)
        last = capture["events"][-1]
        while len(capture["events"]) <= replay_evidence.MAX_EVENT_COUNT:
            capture["events"].append({
                "event_seq": len(capture["events"]) + 1,
                "event_type": "input-received",
                "monotonic_ns": last["monotonic_ns"] + 1000,
                "guest_advance_id": 1,
                "guest_frame_sequence": None,
                "host_callback_id": None,
            })
            last = capture["events"][-1]
        with self.assertRaisesRegex(ValueError, "event-count"):
            replay_evidence.validate_capture_evidence(capture, definition)

        capture, _ = complete_capture_evidence(definition)
        capture["events"][-1]["monotonic_ns"] = (
            capture["events"][0]["monotonic_ns"]
            + replay_evidence.MAX_REPLAY_DURATION_SECONDS * 1_000_000_000 + 1
        )
        with self.assertRaisesRegex(ValueError, "event-duration"):
            replay_evidence.validate_capture_evidence(capture, definition)

    def test_selected_frame_pairs_and_dimension_limits_are_enforced(self):
        definition = replay_evidence.default_definition()
        capture, _ = complete_capture_evidence(definition)
        capture["frames"].pop()
        with self.assertRaisesRegex(ValueError, "frame-pair-count"):
            replay_evidence.validate_capture_evidence(capture, definition)

        capture, _ = complete_capture_evidence(definition)
        capture["frames"][1]["width"] = replay_evidence.MAX_IMAGE_DIMENSION + 1
        with self.assertRaisesRegex(ValueError, "frame-limits"):
            replay_evidence.validate_capture_evidence(capture, definition)

    def test_png_metadata_digest_file_and_bundle_limits_are_rejected(self):
        definition = replay_evidence.default_definition()
        capture, artifacts = complete_capture_evidence(definition)
        with TemporaryDirectory() as directory:
            root = Path(directory)
            source = root / "source"
            write_capture_source(source, artifacts)

            metadata_frame = deepcopy(capture["frames"][0])
            metadata_png = _png_image(256, 240, metadata=True)
            (source / metadata_frame["file"]).write_bytes(metadata_png)
            (source / metadata_frame["file"]).chmod(0o600)
            metadata_frame["byte_length"] = len(metadata_png)
            metadata_frame["sha256"] = hashlib.sha256(metadata_png).hexdigest()
            with self.assertRaisesRegex(ValueError, "frame-png-metadata-or-unsupported-chunk"):
                replay_evidence.validate_capture_artifacts(source, [metadata_frame])

            write_capture_source(root / "digest-source", artifacts)
            digest_frame = deepcopy(capture["frames"][0])
            digest_frame["sha256"] = "0" * 64
            with self.assertRaisesRegex(ValueError, "frame-file-integrity"):
                replay_evidence.validate_capture_artifacts(root / "digest-source", [digest_frame])

            size_source = root / "size-source"
            write_capture_source(size_source, artifacts)
            size_frame = deepcopy(capture["frames"][0])
            oversized = size_source / size_frame["file"]
            oversized.write_bytes(b"x" * (replay_evidence.MAX_IMAGE_BYTES + 1))
            oversized.chmod(0o600)
            with self.assertRaisesRegex(ValueError, "frame-file-type-or-size"):
                replay_evidence.validate_capture_artifacts(size_source, [size_frame])

            bundle_source = root / "bundle-source"
            write_capture_source(bundle_source, artifacts)
            total_bytes = sum(len(data) for data in artifacts.values())
            with patch.object(replay_evidence, "MAX_EVIDENCE_BYTES", total_bytes - 1):
                with self.assertRaisesRegex(ValueError, "evidence-bundle-too-large"):
                    replay_evidence.validate_capture_artifacts(bundle_source, capture["frames"])

    def test_report_version_and_private_fields_are_refused(self):
        report = make_report()
        report["schema_version"] = replay_evidence.SCHEMA_VERSION
        with self.assertRaisesRegex(ValueError, "report-version"):
            replay_evidence.validate_report(report)

        private_fields = {
            "raw_content": "generated-fixture-bytes",
            "save_bytes": "synthetic-save-bytes",
            "capture_directory": "/private/tmp/diagnostic",
            "credential": "redacted-test-token",
            "machine_identifier": "synthetic-device-id",
        }
        for field, value in private_fields.items():
            with self.subTest(field=field):
                report = make_report()
                report[field] = value
                with self.assertRaisesRegex(ValueError, "report-fields"):
                    replay_evidence.validate_report(report)

    def test_consumer_and_app_mismatches_stay_failed_with_valid_pngs(self):
        definition = replay_evidence.default_definition()
        capture, artifacts = complete_capture_evidence(definition)

        wrong_consumer = consumer_boundary(definition=definition)
        wrong_consumer["observations"]["checkpoints"][0]["rgb"] = [0, 0, 0]
        consumer_report = report_with_capture(
            definition, capture, consumer=wrong_consumer, failure_stage="consumer"
        )
        self.assertEqual("fail", consumer_report["outcome"])
        self.assertEqual("consumer", consumer_report["failure_stage"])

        wrong_app = app_boundary(definition=definition)
        wrong_app["observations"]["checkpoints"][1]["rgb"] = [0, 0, 0]
        app_report = report_with_capture(
            definition, capture, app=wrong_app, failure_stage="app-check"
        )
        self.assertEqual("fail", app_report["outcome"])
        self.assertEqual("app-check", app_report["failure_stage"])

        skipped_report = report_with_capture(
            definition, capture, app=None, failure_stage="app-check"
        )
        self.assertEqual("fail", skipped_report["outcome"])
        self.assertEqual("app-check", skipped_report["failure_stage"])

        absent_capture_report = replay_evidence.prepare_replay(
            definition=definition,
            release=deepcopy(RELEASE),
            consumer=consumer_boundary(definition=definition),
            app=app_boundary(definition=definition),
            expected_consumer_run_id=CONSUMER_RUN_ID,
            expected_app_run_id=APP_RUN_ID,
        )
        self.assertEqual("fail", absent_capture_report["outcome"])
        self.assertEqual("capture", absent_capture_report["failure_stage"])

        with TemporaryDirectory() as directory:
            root = Path(directory)
            source = root / "source"
            write_capture_source(source, artifacts)
            destination = root / "consumer-failure.json"
            replay_evidence.write_replay_report(destination, consumer_report, source)
            verified = replay_evidence.verify_report(destination, 3)
            self.assertEqual("fail", verified["outcome"])
            self.assertEqual("consumer", verified["failure_stage"])
            self.assertEqual(6, len(list(root.glob("*-frame-*.png"))))

    def test_report_and_combined_evidence_byte_limits_are_enforced(self):
        definition = replay_evidence.default_definition()
        capture, artifacts = complete_capture_evidence(definition)
        report = report_with_capture(definition, capture)
        payload_size = len(replay_evidence.canonical_json_bytes(report)) + 1
        frame_size = sum(len(data) for data in artifacts.values())
        with TemporaryDirectory() as directory:
            root = Path(directory)
            source = root / "source"
            write_capture_source(source, artifacts)
            destination = root / "report.json"
            with patch.object(replay_evidence, "MAX_REPORT_BYTES", payload_size - 1):
                with self.assertRaisesRegex(ValueError, "report-too-large"):
                    replay_evidence.write_replay_report(destination, report, source)
            self.assertFalse(destination.exists())
            self.assertEqual([], list(root.glob("*-frame-*.png")))

            combined_limit = payload_size + frame_size - 1
            with patch.object(replay_evidence, "MAX_EVIDENCE_BYTES", combined_limit):
                with self.assertRaisesRegex(ValueError, "evidence-bundle-too-large"):
                    replay_evidence.write_replay_report(destination, report, source)
            self.assertFalse(destination.exists())
            self.assertEqual([], list(root.glob("*-frame-*.png")))

        for name, expected in (
            ("MAX_REPLAY_DURATION_SECONDS", 15),
            ("MAX_EVENT_COUNT", 2048),
            ("MAX_FRAME_PAIRS", 3),
            ("MAX_IMAGE_DIMENSION", 1024),
            ("MAX_IMAGE_BYTES", 2 * 1024 * 1024),
            ("MAX_REPORT_BYTES", 512 * 1024),
            ("MAX_EVIDENCE_BYTES", 16 * 1024 * 1024),
        ):
            with self.subTest(limit=name):
                self.assertEqual(expected, getattr(replay_evidence, name))

    def test_scenario_byte_limit_is_inclusive_and_rejects_the_next_byte(self):
        payload = replay_evidence.canonical_json_bytes(
            replay_evidence.default_definition()
        )
        self.assertLess(len(payload), replay_evidence.MAX_SCENARIO_BYTES)
        with TemporaryDirectory() as directory:
            path = Path(directory) / "scenario.json"
            path.write_bytes(payload + b" " * (replay_evidence.MAX_SCENARIO_BYTES - len(payload)))
            self.assertEqual(
                replay_evidence.default_definition(), replay_evidence.load_definition(path)
            )
            path.write_bytes(path.read_bytes() + b" ")
            with self.assertRaisesRegex(ValueError, "scenario-file-type-or-size|scenario-too-large"):
                replay_evidence.load_definition(path)

    def test_scenario_step_count_bounds_are_inclusive(self):
        for count in (1, 16):
            with self.subTest(count=count):
                replay_evidence.validate_definition(scenario_with_steps(count))
        for count in (0, 17):
            with self.subTest(count=count), self.assertRaisesRegex(ValueError, "scenario-steps"):
                replay_evidence.validate_definition(scenario_with_steps(count))

    def test_prepare_replay_requires_exactly_three_checkpoints(self):
        # The schema accepts 1-16 steps for forward compatibility, but the
        # installed-app capture contract can only publish and verify the
        # three checkpoint pairs it produces. A schema-valid count must be
        # refused with a typed error, never an unhandled frame-record error.
        for count in (1, 2, 4, 16):
            with self.subTest(count=count), self.assertRaisesRegex(
                    ValueError, "scenario-step-count"):
                replay_evidence.prepare_replay(definition=scenario_with_steps(count))
        with self.assertRaisesRegex(ValueError, "release-required"):
            replay_evidence.prepare_replay(definition=scenario_with_steps(3))

    def test_scenario_advance_bounds_and_order_are_exact(self):
        for advance in (1, 120):
            definition = scenario_with_steps(1)
            definition["steps"][0]["through_advance"] = advance
            replay_evidence.validate_definition(definition)
        for advance in (0, 121):
            definition = scenario_with_steps(1)
            definition["steps"][0]["through_advance"] = advance
            with self.subTest(advance=advance), self.assertRaisesRegex(ValueError, "scenario-advance"):
                replay_evidence.validate_definition(definition)
        definition = scenario_with_steps(2)
        definition["steps"][1]["through_advance"] = definition["steps"][0]["through_advance"]
        with self.assertRaisesRegex(ValueError, "scenario-advance"):
            replay_evidence.validate_definition(definition)

    def test_rgb_bounds_and_integer_input_masks_are_exact(self):
        for component in (0, 255):
            definition = scenario_with_steps(1)
            definition["steps"][0]["expected"]["rgb"] = [component] * 3
            replay_evidence.validate_definition(definition)
        for component in (-1, 256):
            definition = scenario_with_steps(1)
            definition["steps"][0]["expected"]["rgb"] = [component, 0, 0]
            with self.subTest(component=component), self.assertRaisesRegex(ValueError, "scenario-output"):
                replay_evidence.validate_definition(definition)

        for buttons in (0, 1):
            definition = scenario_with_steps(1)
            definition["steps"][0]["buttons"] = buttons
            replay_evidence.validate_definition(definition)
        for buttons in ("0", True, 0.5, -1, 2, 2**64):
            definition = scenario_with_steps(1)
            definition["steps"][0]["buttons"] = buttons
            with self.subTest(buttons=buttons), self.assertRaisesRegex(ValueError, "scenario-buttons"):
                replay_evidence.validate_definition(definition)

    def test_scenario_reader_rejects_duplicate_and_overflowing_json_numbers(self):
        default = replay_evidence.canonical_json_bytes(replay_evidence.default_definition())
        duplicate = default.replace(b'"buttons":0', b'"buttons":0,"buttons":1', 1)
        with TemporaryDirectory() as directory:
            path = Path(directory) / "scenario.json"
            path.write_bytes(duplicate)
            with self.assertRaisesRegex(ValueError, "json-duplicate-key"):
                replay_evidence.load_definition(path)
            too_wide = default.replace(b'"buttons":0', b'"buttons":18446744073709551615', 1)
            path.write_bytes(too_wide)
            with self.assertRaisesRegex(ValueError, "scenario-buttons"):
                replay_evidence.load_definition(path)
            overflow = default.replace(b'"buttons":0', b'"buttons":999999999999999999999', 1)
            path.write_bytes(overflow)
            with self.assertRaisesRegex(ValueError, "scenario-number-overflow"):
                replay_evidence.load_definition(path)

    def test_scenario_reader_rejects_symlink_and_nonregular_inputs(self):
        with TemporaryDirectory() as directory:
            root = Path(directory)
            target = root / "target.json"
            target.write_bytes(replay_evidence.canonical_json_bytes(
                replay_evidence.default_definition()
            ))
            link = root / "scenario-link.json"
            link.symlink_to(target)
            with self.assertRaises(OSError):
                replay_evidence.load_definition(link)
            with self.assertRaisesRegex(ValueError, "scenario-file-type-or-size"):
                replay_evidence.load_definition(root)

    def test_consumer_arguments_are_primitive_tokens_from_the_canonical_context(self):
        definition = replay_evidence.default_definition()
        with TemporaryDirectory() as directory:
            root = Path(directory)
            context = root / "consumer-context.json"
            arguments = root / "consumer-arguments.txt"
            replay_evidence.write_replay_context_for_definition(
                context, CONSUMER_RUN_ID, definition
            )
            replay_evidence.write_consumer_arguments(context, arguments)
            tokens = arguments.read_text(encoding="ascii").splitlines()
            self.assertEqual(9 + 8 * len(definition["steps"]), len(tokens))
            self.assertEqual("--replay", tokens[0])
            self.assertEqual(CONSUMER_RUN_ID, tokens[1])
            self.assertEqual(replay_evidence.scenario_sha256(definition), tokens[2])
            self.assertTrue(all("/" not in token and " " not in token for token in tokens))

    def test_durations_and_scenario_identity_can_vary_in_the_same_profile(self):
        definition = scenario_with_steps(3)
        definition["scenario_id"] = "repeat-at-10-20-30"
        definition["steps"][0]["through_advance"] = 10
        definition["steps"][1]["through_advance"] = 20
        definition["steps"][2]["through_advance"] = 30
        replay_evidence.validate_definition(definition)

    def test_unknown_profile_and_fixture_have_explicit_refusals(self):
        definition = replay_evidence.default_definition()
        definition["profile_id"] = "unknown-profile"
        with self.assertRaisesRegex(ValueError, "unsupported-scenario-profile"):
            replay_evidence.validate_definition(definition)
        definition = replay_evidence.default_definition()
        definition["fixture"]["id"] = "foreign-fixture"
        with self.assertRaisesRegex(ValueError, "unsupported-scenario-fixture"):
            replay_evidence.validate_definition(definition)

    def test_changed_expectation_does_not_relabel_old_guest_observation_as_pass(self):
        definition = replay_evidence.default_definition()
        expected_guest = replay_evidence.default_definition()
        definition["steps"][1]["expected"]["rgb"] = [0, 0, 0]
        capture, _ = complete_capture_evidence(definition)
        report = replay_evidence.prepare_replay(
            definition=definition,
            release=deepcopy(RELEASE),
            consumer=consumer_boundary(definition=expected_guest),
            app=app_boundary(definition=expected_guest),
            expected_consumer_run_id=CONSUMER_RUN_ID,
            expected_app_run_id=APP_RUN_ID,
            events=capture["events"],
            frames=capture["frames"],
            capture_status=capture["capture_status"],
        )
        self.assertEqual("fail", report["outcome"])
        self.assertEqual("evidence", report["failure_stage"])

    def test_compare_requires_same_guest_facts_and_fresh_boundary_ids(self):
        first = report_for(replay_evidence.default_definition(),
                           "consumer:unit-001", "app:unit-001")
        same = report_for(replay_evidence.default_definition(),
                          "consumer:unit-002", "app:unit-002")
        replay_evidence.compare_reports(first, same)

        changed = replay_evidence.default_definition()
        changed["scenario_id"] = "different-expected-output"
        changed["steps"][0]["expected"]["rgb"] = [0, 0, 0]
        changed_report = report_for(changed, "consumer:unit-003", "app:unit-003")
        with self.assertRaisesRegex(ValueError, "compare-guest-observations-differ"):
            replay_evidence.compare_reports(first, changed_report)

        reused = report_for(replay_evidence.default_definition(),
                            "consumer:unit-001", "app:unit-004")
        with self.assertRaisesRegex(ValueError, "compare-reused-consumer-run-id"):
            replay_evidence.compare_reports(first, reused)

    def test_writer_refuses_existing_regular_file_and_symlink(self):
        report = make_report()
        with TemporaryDirectory() as directory:
            root = Path(directory)
            regular = root / "existing.json"
            regular.write_text("keep me", encoding="utf-8")
            with self.assertRaises(FileExistsError):
                replay_evidence.write_replay_report(regular, report)
            self.assertEqual("keep me", regular.read_text(encoding="utf-8"))

            target = root / "target.json"
            target.write_text("target stays", encoding="utf-8")
            symlink = root / "link.json"
            symlink.symlink_to(target)
            with self.assertRaises(FileExistsError):
                replay_evidence.write_replay_report(symlink, report)
            self.assertTrue(symlink.is_symlink())
            self.assertEqual("target stays", target.read_text(encoding="utf-8"))

    def test_reader_requires_a_regular_file_within_the_byte_limit(self):
        with TemporaryDirectory() as directory:
            root = Path(directory)
            with self.assertRaisesRegex(ValueError, "report-file-type-or-size"):
                replay_evidence.read_report(root)

            oversized = root / "oversized.json"
            oversized.write_bytes(b"x" * (replay_evidence.MAX_REPORT_BYTES + 1))
            with self.assertRaisesRegex(ValueError, "report-file-type-or-size"):
                replay_evidence.read_report(oversized)

            target = root / "valid-target.json"
            target.write_text("{}", encoding="utf-8")
            link = root / "report-link.json"
            link.symlink_to(target)
            with self.assertRaises(OSError):
                replay_evidence.read_report(link)

    def test_writer_publishes_a_private_verifiable_report_once(self):
        report = make_report()
        _, artifacts = complete_capture_evidence(report["scenario"])
        with TemporaryDirectory() as directory:
            root = Path(directory)
            destination = root / "replay.json"
            source = root / "source"
            write_capture_source(source, artifacts)
            replay_evidence.write_replay_report(destination, report, source)
            self.assertEqual(0o600, destination.stat().st_mode & 0o777)
            loaded = replay_evidence.verify_report(destination, 3)
            self.assertEqual("pass", loaded["outcome"])


def _run_canonical_replay(root: Path, report: Path, scenario: Path,
                          log_path: Path, timeout_seconds: int = 900,
                          extra_environment=None) -> int:
    command = [
        str(root / "scripts/check-macos-player.sh"), "--replay", str(report),
        "--scenario", str(scenario),
    ]
    environment = os.environ.copy()
    environment["LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES"] = "1"
    environment["LIBFUTURO_SKIP_LOCAL_PLAYER_INSTALL"] = "1"
    if extra_environment:
        environment.update(extra_environment)
    with log_path.open("wb") as log:
        process = subprocess.Popen(
            command, cwd=root, env=environment, stdout=log, stderr=subprocess.STDOUT,
            start_new_session=True,
        )
        try:
            return_code = process.wait(timeout=timeout_seconds)
        except subprocess.TimeoutExpired:
            os.killpg(process.pid, signal.SIGTERM)
            try:
                process.wait(timeout=35)
            except subprocess.TimeoutExpired:
                os.killpg(process.pid, signal.SIGKILL)
                process.wait()
            raise RuntimeError(f"canonical replay exceeded {timeout_seconds}s; log={log_path}")
    return return_code


def _verify_and_remove_reported_replay_diagnostics(
    report_path: Path, log_path: Path
) -> dict | None:
    log = log_path.read_text(errors="replace")
    if "replay_diagnostics: status=preserved location=report-directory" not in log:
        if "replay_diagnostics: status=refused stage=retention" in log:
            return None
        if (report_path.parent / "replay.diagnostics").exists():
            raise RuntimeError("canonical replay left an unreported diagnostics bundle")
        return None
    diagnostics = report_path.parent / "replay.diagnostics"
    report = replay_evidence.verify_failure_bundle(diagnostics)
    if report["failure_stage"] == "app-check" and not (
            diagnostics / "app.log").is_file():
        raise RuntimeError("installed-player failure bundle omitted app.log")
    shutil.rmtree(diagnostics)
    if diagnostics.exists():
        raise RuntimeError("canonical replay diagnostics were not removed")
    return report


def _make_app_checkpoint_mismatch_wrapper(root: Path, destination: Path) -> Path:
    ctest = shutil.which("ctest")
    if ctest is None:
        raise RuntimeError("ctest is unavailable for app-checkpoint mismatch control")
    wrapper = destination / "ctest"
    wrapper.write_text(
        "#!/usr/bin/env python3\n"
        "import subprocess, sys\n"
        f"sys.path.insert(0, {str(Path(__file__).resolve().parent)!r})\n"
        "sys.dont_write_bytecode = True\n"
        "from test_replay_evidence import _mutate_app_checkpoint_output\n"
        f"result = subprocess.run([{ctest!r}, *sys.argv[1:]], "
        "text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)\n"
        "sys.stdout.write(_mutate_app_checkpoint_output(result.stdout))\n"
        "raise SystemExit(result.returncode or 8)\n"
    )
    wrapper.chmod(0o700)
    return wrapper


def _make_app_partial_capture_failure_wrapper(root: Path, destination: Path) -> Path:
    ctest = shutil.which("ctest")
    if ctest is None:
        raise RuntimeError("ctest is unavailable for partial app-capture control")
    wrapper = destination / "ctest"
    wrapper.write_text(
        "#!/usr/bin/env python3\n"
        "import os, subprocess, sys\n"
        "from pathlib import Path\n"
        f"sys.path.insert(0, {str(Path(__file__).resolve().parent)!r})\n"
        "sys.dont_write_bytecode = True\n"
        "import replay_evidence\n"
        "if 'LIBFUTURO_REPLAY_CONTEXT' in os.environ:\n"
        "    context_path = Path(os.environ['LIBFUTURO_REPLAY_CONTEXT'])\n"
        "    context = replay_evidence.read_replay_context(context_path)\n"
        "    expected = context['scenario']['steps'][1]['expected']\n"
        "    expected['rgb'] = [0, 0, 0] if expected['rgb'] != [0, 0, 0] else [255, 255, 255]\n"
        "    context['scenario_sha256'] = replay_evidence.scenario_sha256(context['scenario'])\n"
        "    context_path.write_bytes(replay_evidence.canonical_json_bytes(context) + b'\\n')\n"
        "    context_path.chmod(0o600)\n"
        f"result = subprocess.run([{ctest!r}, *sys.argv[1:]], "
        "text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)\n"
        "sys.stdout.write(result.stdout)\n"
        "raise SystemExit(result.returncode or 8)\n"
    )
    wrapper.chmod(0o700)
    return wrapper


def run_integration() -> int:
    root = Path(__file__).resolve().parents[2]
    helper = replay_evidence
    try:
        with TemporaryDirectory(prefix="libfuturo-replay-integration-") as temporary:
            scratch = Path(temporary)
            scenario = helper.default_definition()
            scenario["scenario_id"] = "nes-generated-nrom-10-20-30"
            for step, advance in zip(scenario["steps"], (10, 20, 30)):
                step["through_advance"] = advance
            scenario_path = scratch / "scenario.json"
            scenario_path.write_bytes(helper.canonical_json_bytes(scenario) + b"\n")

            reports = []
            logs = []
            for index in (1, 2):
                report_root = scratch / f"passing-{index}"
                report_root.mkdir(mode=0o700)
                report_path = report_root / "replay.json"
                log_path = scratch / f"passing-{index}.log"
                status = _run_canonical_replay(root, report_path, scenario_path, log_path)
                if status != 0:
                    tail = "\n".join(log_path.read_text(errors="replace").splitlines()[-80:])
                    raise RuntimeError(f"canonical passing run {index} exited {status}:\n{tail}")
                report = helper.verify_report(report_path, expect_app_checkpoints=3)
                if report["outcome"] != "pass" or \
                   report["consumer"].get("proof") != "fixed-guest-replay" or \
                   report["app"].get("clean_exit", {}).get("termination") != "confirmed":
                    raise RuntimeError(f"canonical passing run {index} lacks both fixed proofs or shutdown")
                if (report_path.parent / "replay.diagnostics").exists() or \
                   "replay_scratch: removed" not in log_path.read_text(errors="replace"):
                    raise RuntimeError(f"successful replay {index} left scratch or diagnostics")
                reports.append(report)
                logs.append(log_path)
            helper.compare_reports(*reports)
            for key in ("bundle_id", "executable_sha256_before", "executable_sha256_after"):
                if reports[0]["app"]["artifact"][key] != reports[1]["app"]["artifact"][key]:
                    raise RuntimeError(f"app artifact identity changed between runs: {key}")
            if reports[0]["app"]["artifact"]["executable_sha256_before"] != \
               reports[0]["app"]["artifact"]["executable_sha256_after"]:
                raise RuntimeError("app executable changed during the first replay")
            if reports[1]["app"]["artifact"]["executable_sha256_before"] != \
               reports[1]["app"]["artifact"]["executable_sha256_after"]:
                raise RuntimeError("app executable changed during the second replay")

            wrong = deepcopy(scenario)
            wrong["scenario_id"] = "nes-generated-nrom-wrong-checkpoint"
            wrong["steps"][1]["expected"]["rgb"] = [0, 0, 0]
            wrong_path = scratch / "wrong-output.json"
            wrong_path.write_bytes(helper.canonical_json_bytes(wrong) + b"\n")
            wrong_report_root = scratch / "wrong-output"
            wrong_report_root.mkdir(mode=0o700)
            wrong_report_path = wrong_report_root / "replay.json"
            wrong_log_path = scratch / "wrong-output.log"
            wrong_status = _run_canonical_replay(
                root, wrong_report_path, wrong_path, wrong_log_path
            )
            wrong_diagnostics = _verify_and_remove_reported_replay_diagnostics(
                wrong_report_path, wrong_log_path
            )
            wrong_log = wrong_log_path.read_text(errors="replace")
            wrong_report = helper.verify_report(wrong_report_path)
            if wrong_status == 0 or wrong_report["outcome"] != "fail" or \
               wrong_report["failure_stage"] != "consumer" or \
               wrong_report["consumer"] is not None or wrong_report["app"] is not None or \
               "checkpoint=1 app=skipped" not in wrong_log or \
               wrong_diagnostics is None or \
               wrong_diagnostics["failure_stage"] != "consumer":
                tail = "\n".join(wrong_log.splitlines()[-80:])
                raise RuntimeError(f"wrong RGB control did not fail at checkpoint 1 and skip app:\n{tail}")

            mismatch_wrapper_root = scratch / "app-mismatch-bin"
            mismatch_wrapper_root.mkdir(mode=0o700)
            _make_app_checkpoint_mismatch_wrapper(root, mismatch_wrapper_root)
            mismatch_report_root = scratch / "app-mismatch"
            mismatch_report_root.mkdir(mode=0o700)
            mismatch_report_path = mismatch_report_root / "replay.json"
            mismatch_log_path = scratch / "app-mismatch.log"
            mismatch_status = _run_canonical_replay(
                root, mismatch_report_path, scenario_path, mismatch_log_path,
                extra_environment={
                    "PATH": str(mismatch_wrapper_root) + os.pathsep + os.environ["PATH"]
                },
            )
            mismatch_diagnostics = _verify_and_remove_reported_replay_diagnostics(
                mismatch_report_path, mismatch_log_path
            )
            mismatch_report = helper.verify_report(mismatch_report_path)
            if mismatch_status == 0 or mismatch_report["outcome"] != "fail" or \
               mismatch_report["failure_stage"] != "app-check" or \
               not isinstance(mismatch_report["consumer"], dict) or \
               mismatch_report["consumer"].get("proof") != "fixed-guest-replay" or \
               not isinstance(mismatch_report["app"], dict) or \
               replay_evidence._boundary_valid(
                   mismatch_report["app"], "app", scenario, mismatch_report["release"]
               ) or mismatch_diagnostics is None or \
               mismatch_diagnostics["failure_stage"] != "app-check":
                tail = "\n".join(mismatch_log_path.read_text(errors="replace").splitlines()[-80:])
                raise RuntimeError(
                    "consumer-pass/installed-player-checkpoint mismatch was not retained as failure:\n"
                    + tail
                )

            partial_wrapper_root = scratch / "app-partial-bin"
            partial_wrapper_root.mkdir(mode=0o700)
            _make_app_partial_capture_failure_wrapper(root, partial_wrapper_root)
            partial_report_root = scratch / "app-partial"
            partial_report_root.mkdir(mode=0o700)
            partial_report_path = partial_report_root / "replay.json"
            partial_log_path = scratch / "app-partial.log"
            partial_status = _run_canonical_replay(
                root, partial_report_path, scenario_path, partial_log_path,
                extra_environment={
                    "PATH": str(partial_wrapper_root) + os.pathsep + os.environ["PATH"]
                },
            )
            partial_diagnostics = _verify_and_remove_reported_replay_diagnostics(
                partial_report_path, partial_log_path
            )
            partial_report = helper.verify_report(partial_report_path)
            if partial_status == 0 or partial_report["outcome"] != "fail" or \
               partial_report["failure_stage"] != "app-check" or \
               partial_report["capture_status"] != "incomplete" or \
               not isinstance(partial_report["consumer"], dict) or \
               partial_report["consumer"].get("proof") != "fixed-guest-replay" or \
               len(partial_report["frames"]) < 2 or \
               partial_diagnostics is None or \
               partial_diagnostics["capture_status"] != "incomplete" or \
               len(partial_diagnostics["frames"]) < 2:
                tail = "\n".join(partial_log_path.read_text(errors="replace").splitlines()[-80:])
                raise RuntimeError(
                    "failed installed-player replay did not retain its earlier frames and events:\n"
                    + tail
                )

            invalid = deepcopy(scenario)
            invalid["profile_id"] = "unsupported-profile"
            invalid_path = scratch / "invalid-scenario.json"
            invalid_path.write_bytes(helper.canonical_json_bytes(invalid) + b"\n")
            invalid_report_root = scratch / "invalid"
            invalid_report_root.mkdir(mode=0o700)
            invalid_report = invalid_report_root / "replay.json"
            invalid_log_path = scratch / "invalid-scenario.log"
            invalid_status = _run_canonical_replay(
                root, invalid_report, invalid_path, invalid_log_path
            )
            invalid_log = invalid_log_path.read_text(errors="replace")
            if invalid_status == 0 or invalid_report.exists() or \
               "replay_scenario: status=refused stage=definition" not in invalid_log or \
               "nesturbator_exact_package:" in invalid_log or \
               "native_smoke:" in invalid_log:
                raise RuntimeError("invalid scenario was not refused before package/app work")

        if scratch.exists():
            raise RuntimeError(f"integration scratch remains after cleanup: {scratch}")
        print(
            "macos_replay_integration: repeated=2 compare=pass app-shutdown=confirmed "
            "wrong-checkpoint=1 app=skipped app-checkpoint-mismatch=failed "
            "app-partial-evidence=retained "
            "failure-bundles=validated success-scratch=removed invalid=refused result=pass"
        )
        return 0
    except (OSError, ValueError, RuntimeError) as error:
        print(f"macos_replay_integration: result=fail reason={error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    if sys.argv[1:] == ["--integration"]:
        raise SystemExit(run_integration())
    unittest.main()

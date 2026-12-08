#!/usr/bin/env python3
"""Regression checks for the versioned installed-app replay report."""

from copy import deepcopy
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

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


def consumer_boundary(run_id=CONSUMER_RUN_ID):
    definition = replay_evidence.default_definition()
    return {
        "run_id": run_id,
        "proof": "package-oracle",
        "status": "pass",
        "observations": {
            "fixture_id": definition["fixture"]["id"],
            "fixture_bytes": definition["fixture"]["bytes"],
            "fixture_sha256": definition["fixture"]["sha256"],
            "profile_id": definition["profile_id"],
            "video_format": "rgb24",
            "audio_format": "pcm_s16le",
            "checkpoints": ["relocated-package-oracle"],
        },
        "artifact": {
            "evidence_sha256": "c" * 64,
            "executable_sha256": "d" * 64,
            "installed_build_id": "sha256:" + "e" * 64,
        },
    }


def app_boundary(bundle_id=replay_evidence.TEST_APP_BUNDLE_ID,
                 run_id=APP_RUN_ID):
    definition = replay_evidence.default_definition()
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


def make_report(consumer=DEFAULT, app=DEFAULT, failure_stage=None):
    if consumer is DEFAULT:
        consumer = consumer_boundary()
    if app is DEFAULT:
        app = app_boundary()
    return replay_evidence.prepare_replay(
        release=deepcopy(RELEASE),
        consumer=consumer,
        app=app,
        expected_consumer_run_id=CONSUMER_RUN_ID,
        expected_app_run_id=APP_RUN_ID,
        failure_stage=failure_stage,
    )


def consumer_evidence_record():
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
        },
    }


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
        self.assertEqual("package-oracle", boundary["proof"])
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
        for field in ("proof", "status", "observations", "artifact"):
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
        with TemporaryDirectory() as directory:
            destination = Path(directory) / "replay.json"
            replay_evidence.write_replay_report(destination, report)
            self.assertEqual(0o600, destination.stat().st_mode & 0o777)
            loaded = replay_evidence.verify_report(destination, 3)
            self.assertEqual("pass", loaded["outcome"])


if __name__ == "__main__":
    unittest.main()

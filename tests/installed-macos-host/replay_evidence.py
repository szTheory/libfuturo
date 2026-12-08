#!/usr/bin/env python3
"""Build and verify bounded, local NES replay evidence."""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import stat
import sys
import tempfile
from pathlib import Path
from typing import Any


SCHEMA_VERSION = 1
PROFILE_ID = "nesturbator-ntsc-v1"
TEST_APP_BUNDLE_ID = "org.libfuturo.installed-host"
FIXTURE_ID = "generated-project-nrom"
FIXTURE_BYTES = 24592
FIXTURE_SHA256 = "e74fae7b6d5d8438e7f0c36f3b86f52eab426166b521bb923a8d93bf6d628235"
MAX_REPORT_BYTES = 64 * 1024
MAX_CONTEXT_BYTES = 16 * 1024
MAX_SCENARIO_BYTES = 16 * 1024
MAX_SCENARIO_STEPS = 16
MAX_SCENARIO_ADVANCE = 120
_SHA256 = re.compile(r"^[0-9a-f]{64}$")
_IDENTIFIER = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._:-]{0,127}$")
_SCENARIO_ID = re.compile(r"^[a-z0-9-]{1,64}$")
_FAILURE_STAGE = re.compile(r"^[a-z0-9][a-z0-9_-]{0,47}$")


def default_definition() -> dict[str, Any]:
    """Return the fixture-owned deterministic NROM scenario."""
    return {
        "schema_version": SCHEMA_VERSION,
        "scenario_id": "nes-generated-nrom-a-button",
        "profile_id": PROFILE_ID,
        "fixture": {
            "id": FIXTURE_ID,
            "bytes": FIXTURE_BYTES,
            "sha256": FIXTURE_SHA256,
        },
        "steps": [
            {
                "through_advance": 8,
                "buttons": 0,
                "expected": {
                    "rgb": [186, 49, 0],
                    "pcm_capacity": 799,
                    "pcm_produced": [798, 799],
                    "pcm_signal": "silence",
                },
            },
            {
                "through_advance": 16,
                "buttons": 1,
                "expected": {
                    "rgb": [105, 10, 0],
                    "pcm_capacity": 799,
                    "pcm_produced": [798, 799],
                    "pcm_signal": "silence",
                },
            },
            {
                "through_advance": 24,
                "buttons": 0,
                "expected": {
                    "rgb": [186, 49, 0],
                    "pcm_capacity": 799,
                    "pcm_produced": [798, 799],
                    "pcm_signal": "silence",
                },
            },
        ],
    }


def canonical_json_bytes(value: Any) -> bytes:
    return json.dumps(
        value, sort_keys=True, separators=(",", ":"), ensure_ascii=False
    ).encode("utf-8")


def scenario_sha256(definition: dict[str, Any]) -> str:
    return hashlib.sha256(canonical_json_bytes(definition)).hexdigest()


def _is_int(value: Any) -> bool:
    return isinstance(value, int) and not isinstance(value, bool)


def _sha256(value: Any) -> bool:
    return isinstance(value, str) and _SHA256.fullmatch(value) is not None


def _identifier(value: Any) -> bool:
    return isinstance(value, str) and _IDENTIFIER.fullmatch(value) is not None


def _safe_stage(value: Any) -> bool:
    return value is None or (
        isinstance(value, str) and _FAILURE_STAGE.fullmatch(value) is not None
    )


def unique_json_object(pairs: list[tuple[str, Any]]) -> dict[str, Any]:
    value: dict[str, Any] = {}
    for key, item in pairs:
        if key in value:
            raise ValueError("json-duplicate-key")
        value[key] = item
    return value


def _scenario_integer(token: str) -> int:
    digits = token[1:] if token.startswith("-") else token
    if len(digits) > 20:
        raise ValueError("scenario-number-overflow")
    return int(token, 10)


def _scenario_fraction(_token: str) -> Any:
    raise ValueError("scenario-number-fraction")


def load_definition(path: str | os.PathLike[str]) -> dict[str, Any]:
    """Read one bounded scenario from a nonsymlink regular file."""
    flags = os.O_RDONLY | getattr(os, "O_NOFOLLOW", 0) | getattr(os, "O_CLOEXEC", 0)
    descriptor = os.open(path, flags)
    try:
        info = os.fstat(descriptor)
        if not stat.S_ISREG(info.st_mode) or info.st_size > MAX_SCENARIO_BYTES:
            raise ValueError("scenario-file-type-or-size")
        chunks: list[bytes] = []
        remaining = MAX_SCENARIO_BYTES + 1
        while remaining:
            block = os.read(descriptor, min(remaining, 8192))
            if not block:
                break
            chunks.append(block)
            remaining -= len(block)
        content = b"".join(chunks)
        if len(content) > MAX_SCENARIO_BYTES:
            raise ValueError("scenario-too-large")
    finally:
        os.close(descriptor)
    definition = json.loads(
        content.decode("utf-8"), object_pairs_hook=unique_json_object,
        parse_int=_scenario_integer, parse_float=_scenario_fraction,
        parse_constant=_scenario_fraction,
    )
    validate_definition(definition)
    return definition


def validate_definition(definition: Any) -> None:
    """Reject unbounded or unsupported scenario descriptors."""
    if not isinstance(definition, dict):
        raise ValueError("scenario-type")
    if set(definition) != {
        "schema_version",
        "scenario_id",
        "profile_id",
        "fixture",
        "steps",
    }:
        raise ValueError("scenario-fields")
    if not _is_int(definition["schema_version"]) or definition["schema_version"] != SCHEMA_VERSION:
        raise ValueError("scenario-version")
    if (not isinstance(definition["scenario_id"], str)
            or _SCENARIO_ID.fullmatch(definition["scenario_id"]) is None):
        raise ValueError("scenario-id")
    if definition["profile_id"] != PROFILE_ID:
        raise ValueError("unsupported-scenario-profile")
    fixture = definition["fixture"]
    if not isinstance(fixture, dict) or fixture != {
        "id": FIXTURE_ID,
        "bytes": FIXTURE_BYTES,
        "sha256": FIXTURE_SHA256,
    }:
        raise ValueError("unsupported-scenario-fixture")
    steps = definition["steps"]
    if not isinstance(steps, list) or not 1 <= len(steps) <= MAX_SCENARIO_STEPS:
        raise ValueError("scenario-steps")
    previous = 0
    for step in steps:
        if not isinstance(step, dict) or set(step) != {
            "through_advance",
            "buttons",
            "expected",
        }:
            raise ValueError("scenario-step-fields")
        advance, buttons = step["through_advance"], step["buttons"]
        if not _is_int(advance) or not previous < advance <= MAX_SCENARIO_ADVANCE:
            raise ValueError("scenario-advance")
        if not _is_int(buttons) or buttons not in (0, 1):
            raise ValueError("scenario-buttons")
        expected = step["expected"]
        if not isinstance(expected, dict) or set(expected) != {
            "rgb",
            "pcm_capacity",
            "pcm_produced",
            "pcm_signal",
        }:
            raise ValueError("scenario-expected-fields")
        if (
            not isinstance(expected["rgb"], list)
            or len(expected["rgb"]) != 3
            or not all(_is_int(component) and 0 <= component <= 255
                       for component in expected["rgb"])
            or not _is_int(expected["pcm_capacity"])
            or expected["pcm_capacity"] != 799
            or not isinstance(expected["pcm_produced"], list)
            or expected["pcm_produced"] != [798, 799]
            or expected["pcm_signal"] != "silence"
        ):
            raise ValueError("scenario-output")
        previous = advance


def _boundary_valid(boundary: Any, kind: str, definition: dict[str, Any],
                    release: dict[str, Any]) -> bool:
    if not isinstance(boundary, dict):
        return False
    required = {"run_id", "proof", "status", "observations", "artifact"}
    if kind == "app":
        required.add("clean_exit")
    else:
        required.update({"package_verification", "isolation"})
    if set(boundary) != required:
        return False
    if not _identifier(boundary["run_id"]):
        return False
    if boundary["status"] != "pass":
        return False
    observations, artifact = boundary["observations"], boundary["artifact"]
    if not isinstance(observations, dict) or not isinstance(artifact, dict):
        return False
    if kind == "consumer":
        if boundary["proof"] != "fixed-guest-replay":
            return False
        if set(observations) != {
            "scenario_sha256", "fixture_id", "fixture_bytes", "fixture_sha256",
            "profile_id", "core_build_id", "video_format", "audio_format",
            "checkpoints",
        }:
            return False
        if set(artifact) != {"evidence_sha256", "executable_sha256",
                            "installed_build_id"}:
            return False
        if (
            boundary["package_verification"] != "exact-package-moved-consumer-pass"
            or boundary["isolation"] != {
                "checkout": "denied", "build": "denied",
                "original_stage": "absent", "moved_prefix": "used",
                "replay_stage": "passed",
            }
            or observations.get("scenario_sha256") != scenario_sha256(definition)
            or observations.get("fixture_id") != definition["fixture"]["id"]
            or observations.get("fixture_bytes") != definition["fixture"]["bytes"]
            or observations.get("fixture_sha256") != definition["fixture"]["sha256"]
            or observations.get("profile_id") != release.get("profile_id")
            or observations.get("core_build_id") != release.get("core_build_id")
            or observations.get("video_format") != "rgb24"
            or observations.get("audio_format") != "pcm_s16le"
            or not _sha256(artifact.get("evidence_sha256"))
            or not _sha256(artifact.get("executable_sha256"))
            or not _identifier(artifact.get("installed_build_id"))
        ):
            return False
        checkpoints = observations.get("checkpoints")
        if not isinstance(checkpoints, list) or len(checkpoints) != len(definition["steps"]):
            return False
        for record, step in zip(checkpoints, definition["steps"]):
            expected = step["expected"]
            if not isinstance(record, dict) or set(record) != {
                "advance", "buttons", "rgb", "pcm_count", "pcm_signal"
            }:
                return False
            if (
                not _is_int(record.get("advance"))
                or not _is_int(record.get("buttons"))
                or not isinstance(record.get("rgb"), list)
                or len(record["rgb"]) != 3
                or not all(_is_int(component) and 0 <= component <= 255
                           for component in record["rgb"])
                or not _is_int(record.get("pcm_count"))
                or record.get("advance") != step["through_advance"]
                or record.get("buttons") != step["buttons"]
                or record.get("rgb") != expected["rgb"]
                or record.get("pcm_count") not in expected["pcm_produced"]
                or record.get("pcm_signal") != expected["pcm_signal"]
            ):
                return False
        return True

    if boundary["proof"] != "nes-replay":
        return False
    if set(observations) != {"profile_id", "core_build_id", "generation",
                            "video_format", "audio_format", "checkpoints"}:
        return False
    if set(artifact) != {"bundle_id", "executable_sha256_before",
                        "executable_sha256_after"}:
        return False
    if (
        observations.get("profile_id") != release.get("profile_id")
        or observations.get("core_build_id") != release.get("core_build_id")
        or not _is_int(observations.get("generation"))
        or observations["generation"] <= 0
        or observations.get("video_format") != "rgb24"
        or observations.get("audio_format") != "pcm_s16le"
        or artifact.get("bundle_id") != TEST_APP_BUNDLE_ID
        or not _sha256(artifact.get("executable_sha256_before"))
        or artifact.get("executable_sha256_before") !=
           artifact.get("executable_sha256_after")
        or not isinstance(boundary["clean_exit"], dict)
        or set(boundary["clean_exit"]) != {
            "app_result", "supervisor_status", "termination"
        }
        or boundary["clean_exit"].get("app_result") != "pass"
        or not _is_int(boundary["clean_exit"].get("supervisor_status"))
        or boundary["clean_exit"].get("supervisor_status") != 0
        or boundary["clean_exit"].get("termination") != "confirmed"
    ):
        return False
    records = observations.get("checkpoints")
    if not isinstance(records, list) or len(records) != len(definition["steps"]):
        return False
    for record, step in zip(records, definition["steps"]):
        expected = step["expected"]
        if not isinstance(record, dict) or set(record) != {
            "advance", "buttons", "rgb", "pcm_count", "pcm_signal"
        }:
            return False
        if (
            not _is_int(record.get("advance"))
            or not _is_int(record.get("buttons"))
            or not isinstance(record.get("rgb"), list)
            or len(record["rgb"]) != 3
            or not all(_is_int(component) and 0 <= component <= 255
                       for component in record["rgb"])
            or not _is_int(record.get("pcm_count"))
            or record.get("advance") != step["through_advance"]
            or record.get("buttons") != step["buttons"]
            or record.get("rgb") != expected["rgb"]
            or record.get("pcm_count") not in expected["pcm_produced"]
            or record.get("pcm_signal") != expected["pcm_signal"]
        ):
            return False
    return True


def consumer_boundary_from_evidence(
    evidence: Any,
    evidence_sha256: str,
    run_id: str,
    expected_release: dict[str, Any],
    definition: dict[str, Any] | None = None,
) -> tuple[dict[str, Any], dict[str, Any]] | None:
    """Project only verified consumer facts into the bounded replay contract."""
    if (
        not isinstance(evidence, dict)
        or not _is_int(evidence.get("schema_version"))
        or evidence.get("schema_version") != SCHEMA_VERSION
        or evidence.get("status") != "exact-package-moved-consumer-pass"
        or not _sha256(evidence_sha256)
        or not _identifier(run_id)
        or not isinstance(expected_release, dict)
    ):
        return None
    package = evidence.get("artifact")
    receipt = package.get("provider_receipt") if isinstance(package, dict) else None
    provider = evidence.get("provider_package")
    result = evidence.get("consumer")
    if not isinstance(package, dict) or not isinstance(receipt, dict):
        return None
    if not isinstance(provider, dict) or not isinstance(result, dict):
        return None
    definition = default_definition() if definition is None else definition
    try:
        validate_definition(definition)
    except ValueError:
        return None
    fixture = result.get("fixture")
    profile = result.get("profile_observation")
    media = result.get("buffer_observation")
    frame = result.get("frame_observation")
    expected_profile = expected_release.get("profile_id")
    expected_core = expected_release.get("core_build_id")
    if not isinstance(fixture, dict) or not all(
        isinstance(value, str) for value in (profile, media, frame)
    ):
        return None
    if (
        result.get("result") != "pass"
        or fixture.get("id") != FIXTURE_ID
        or fixture.get("bytes") != FIXTURE_BYTES
        or fixture.get("sha256") != FIXTURE_SHA256
        or provider.get("profile_id") != expected_profile
        or not isinstance(expected_profile, str)
        or not isinstance(expected_core, str)
        or f"id={expected_profile}" not in profile
        or f"core_build_id={expected_core}" not in profile
        or "video=RGB24/256x240" not in media
        or "audio=s16-native-mono/48000/1 capacity=799" not in media
        or "neutral_rgb=ba3100 pressed_rgb=690a00 audio_oracle=silence result=pass"
        not in frame
        or package.get("sha256") != expected_release.get("package_asset_sha256")
        or package.get("tag") != expected_release.get("release_tag")
        or receipt.get("sha256") != expected_release.get("receipt_sha256")
        or not _sha256(expected_release.get("package_asset_sha256"))
        or not _sha256(expected_release.get("receipt_sha256"))
        or not _identifier(expected_release.get("release_tag"))
        or not _identifier(expected_core)
        or not _sha256(result.get("executable_sha256"))
        or not _identifier(provider.get("libfuturo_build_id"))
    ):
        return None

    release = dict(expected_release)
    replay = result.get("replay")
    if not isinstance(replay, dict) or set(replay) != {
        "status", "run_id", "scenario_sha256", "fixture", "profile_id",
        "core_build_id", "video_format", "audio_format", "checkpoints",
        "isolation",
    }:
        return None
    replay_fixture = replay.get("fixture")
    if (
        replay.get("status") != "fixed-guest-replay-pass"
        or replay.get("run_id") != run_id
        or replay.get("scenario_sha256") != scenario_sha256(definition)
        or not isinstance(replay_fixture, dict)
        or replay_fixture != definition["fixture"]
        or replay.get("profile_id") != expected_profile
        or replay.get("core_build_id") != expected_core
        or replay.get("video_format") != "rgb24"
        or replay.get("audio_format") != "pcm_s16le"
        or replay.get("isolation") != {
            "checkout": "denied", "build": "denied",
            "original_stage": "absent", "moved_prefix": "used",
            "replay_stage": "passed",
        }
    ):
        return None
    boundary = {
        "run_id": run_id,
        "proof": "fixed-guest-replay",
        "status": "pass",
        "package_verification": "exact-package-moved-consumer-pass",
        "isolation": replay["isolation"],
        "observations": {
            "scenario_sha256": replay["scenario_sha256"],
            "fixture_id": replay_fixture["id"],
            "fixture_bytes": replay_fixture["bytes"],
            "fixture_sha256": replay_fixture["sha256"],
            "profile_id": replay["profile_id"],
            "core_build_id": replay["core_build_id"],
            "video_format": replay["video_format"],
            "audio_format": replay["audio_format"],
            "checkpoints": replay["checkpoints"],
        },
        "artifact": {
            "evidence_sha256": evidence_sha256,
            "executable_sha256": result["executable_sha256"],
            "installed_build_id": provider["libfuturo_build_id"],
        },
    }
    if not _boundary_valid(boundary, "consumer", definition, release):
        return None
    return release, boundary


def validate_report(report: Any, expect_app_checkpoints: int | None = None) -> None:
    if not isinstance(report, dict) or set(report) != {
        "schema_version", "scenario_sha256", "scenario", "release",
        "consumer", "app", "outcome", "failure_stage",
    }:
        raise ValueError("report-fields")
    if not _is_int(report["schema_version"]) or report["schema_version"] != SCHEMA_VERSION:
        raise ValueError("report-version")
    definition = report["scenario"]
    validate_definition(definition)
    if report["scenario_sha256"] != scenario_sha256(definition):
        raise ValueError("scenario-digest")
    release = report["release"]
    if not isinstance(release, dict) or set(release) != {
        "package_asset_sha256", "receipt_sha256", "release_tag",
        "core_build_id", "profile_id",
    }:
        raise ValueError("release-fields")
    if (
        not _sha256(release.get("package_asset_sha256"))
        or not _sha256(release.get("receipt_sha256"))
        or not _identifier(release.get("release_tag"))
        or not _identifier(release.get("core_build_id"))
        or release.get("profile_id") != definition["profile_id"]
    ):
        raise ValueError("release-identity")
    if not _safe_stage(report["failure_stage"]):
        raise ValueError("failure-stage")
    consumer_ok = _boundary_valid(report["consumer"], "consumer", definition, release)
    app_ok = _boundary_valid(report["app"], "app", definition, release)
    if consumer_ok and app_ok and report["outcome"] == "pass":
        if report["consumer"]["run_id"] == report["app"]["run_id"]:
            raise ValueError("duplicate-run-id")
    expected_outcome = "pass" if consumer_ok and app_ok and report["failure_stage"] is None else "fail"
    if report["outcome"] != expected_outcome:
        raise ValueError("report-outcome")
    if expect_app_checkpoints is not None:
        if not _is_int(expect_app_checkpoints) or expect_app_checkpoints < 0:
            raise ValueError("checkpoint-limit")
        app = report.get("app")
        if not isinstance(app, dict):
            raise ValueError("checkpoint-app")
        observations = app.get("observations")
        if not isinstance(observations, dict):
            raise ValueError("checkpoint-observations")
        records = observations.get("checkpoints")
        if not isinstance(records, list):
            raise ValueError("checkpoint-records")
        if len(records) != expect_app_checkpoints:
            raise ValueError("checkpoint-count")


def prepare_replay(
    definition: dict[str, Any] | None = None,
    release: dict[str, Any] | None = None,
    consumer: dict[str, Any] | None = None,
    app: dict[str, Any] | None = None,
    expected_consumer_run_id: str | None = None,
    expected_app_run_id: str | None = None,
    failure_stage: str | None = None,
) -> dict[str, Any]:
    """Assemble a report whose outcome is derived from both proof boundaries."""
    scenario = default_definition() if definition is None else definition
    validate_definition(scenario)
    if release is None:
        raise ValueError("release-required")
    if (
        not _identifier(expected_consumer_run_id)
        or not _identifier(expected_app_run_id)
        or expected_consumer_run_id == expected_app_run_id
    ):
        raise ValueError("expected-run-ids")
    if not _safe_stage(failure_stage):
        raise ValueError("failure-stage")
    report: dict[str, Any] = {
        "schema_version": SCHEMA_VERSION,
        "scenario_sha256": scenario_sha256(scenario),
        "scenario": scenario,
        "release": release,
        "consumer": consumer,
        "app": app,
        "outcome": "fail",
        "failure_stage": failure_stage,
    }
    try:
        validate_report({**report, "outcome": "pass", "failure_stage": None})
        if consumer["run_id"] != expected_consumer_run_id:
            raise ValueError("consumer-run-id")
        if app["run_id"] != expected_app_run_id:
            raise ValueError("app-run-id")
    except (ValueError, TypeError, KeyError):
        report["outcome"] = "fail"
        report["failure_stage"] = failure_stage or "evidence"
    else:
        report["outcome"] = "pass"
        report["failure_stage"] = None
    validate_report(report)
    return report


def write_replay_report(path: str | os.PathLike[str], report: dict[str, Any]) -> None:
    """Atomically publish a validated report without following a destination link."""
    validate_report(report)
    destination = Path(path)
    parent = destination.parent
    parent_info = os.lstat(parent)
    if (
        not stat.S_ISDIR(parent_info.st_mode)
        or parent_info.st_uid != os.getuid()
        or parent_info.st_mode & 0o077
    ):
        raise ValueError("report-parent-not-private")
    if destination.exists() or destination.is_symlink():
        raise FileExistsError("report-destination-exists")
    payload = canonical_json_bytes(report) + b"\n"
    if len(payload) > MAX_REPORT_BYTES:
        raise ValueError("report-too-large")
    fd, temporary = tempfile.mkstemp(prefix=".replay-report.", dir=parent)
    try:
        os.fchmod(fd, 0o600)
        with os.fdopen(fd, "wb", closefd=True) as output:
            output.write(payload)
            output.flush()
            os.fsync(output.fileno())
        # link() is an atomic no-replace publication, including for symlinks.
        os.link(temporary, destination, follow_symlinks=False)
        os.unlink(temporary)
        directory_fd = os.open(parent, os.O_RDONLY | getattr(os, "O_DIRECTORY", 0))
        try:
            os.fsync(directory_fd)
        finally:
            os.close(directory_fd)
    except Exception:
        try:
            os.close(fd)
        except OSError:
            pass
        try:
            os.unlink(temporary)
        except FileNotFoundError:
            pass
        raise


def validate_report_destination(path: str | os.PathLike[str]) -> None:
    """Fail before an app launch unless output can be privately published."""
    destination = Path(path)
    parent = destination.parent
    parent_info = os.lstat(parent)
    if (
        not stat.S_ISDIR(parent_info.st_mode)
        or parent_info.st_uid != os.getuid()
        or parent_info.st_mode & 0o077
    ):
        raise ValueError("report-parent-not-private")
    if destination.exists() or destination.is_symlink():
        raise FileExistsError("report-destination-exists")


def write_replay_context(path: str | os.PathLike[str], run_id: str) -> str:
    """Write a private context file for one supervised app instance."""
    return write_replay_context_for_definition(path, run_id, default_definition())


def write_replay_context_for_definition(
    path: str | os.PathLike[str], run_id: str, definition: dict[str, Any]
) -> str:
    """Write a private app context for one validated scenario snapshot."""
    validate_definition(definition)
    if not _identifier(run_id):
        raise ValueError("run-id")
    destination = Path(path)
    validate_report_destination(destination)
    context = {
        "schema_version": SCHEMA_VERSION,
        "scenario_sha256": scenario_sha256(definition),
        "run_id": run_id,
        "scenario": definition,
    }
    payload = canonical_json_bytes(context) + b"\n"
    if len(payload) > MAX_CONTEXT_BYTES:
        raise ValueError("context-too-large")
    descriptor = os.open(
        destination,
        os.O_WRONLY | os.O_CREAT | os.O_EXCL | getattr(os, "O_CLOEXEC", 0),
        0o600,
    )
    try:
        with os.fdopen(descriptor, "wb", closefd=True) as output:
            output.write(payload)
            output.flush()
            os.fsync(output.fileno())
    except Exception:
        try:
            os.unlink(destination)
        except FileNotFoundError:
            pass
        raise
    return context["scenario_sha256"]


def write_consumer_arguments(
    context_path: str | os.PathLike[str],
    destination_path: str | os.PathLike[str],
) -> None:
    """Materialize only validated primitive argv for the relocated consumer."""
    context = read_replay_context(context_path)
    definition = context["scenario"]
    fixture = definition["fixture"]
    argv = [
        "--replay", context["run_id"], context["scenario_sha256"],
        definition["profile_id"],
        "nesturbator-939bfbed1c72586fa101959794b60039f31754e8",
        fixture["id"], str(fixture["bytes"]), fixture["sha256"],
        str(len(definition["steps"])),
    ]
    for step in definition["steps"]:
        expected = step["expected"]
        argv.extend([
            str(step["through_advance"]), str(step["buttons"]),
            *(str(component) for component in expected["rgb"]),
            str(expected["pcm_capacity"]),
            *(str(count) for count in expected["pcm_produced"]),
        ])
    destination = Path(destination_path)
    descriptor = os.open(
        destination,
        os.O_WRONLY | os.O_CREAT | os.O_EXCL | getattr(os, "O_CLOEXEC", 0),
        0o600,
    )
    try:
        with os.fdopen(descriptor, "w", encoding="ascii", closefd=True) as output:
            output.write("".join(value + "\n" for value in argv))
            output.flush()
            os.fsync(output.fileno())
    except Exception:
        try:
            os.unlink(destination)
        except FileNotFoundError:
            pass
        raise


def read_replay_context(path: str | os.PathLike[str]) -> dict[str, Any]:
    flags = os.O_RDONLY | getattr(os, "O_NOFOLLOW", 0) | getattr(os, "O_CLOEXEC", 0)
    descriptor = os.open(path, flags)
    try:
        info = os.fstat(descriptor)
        if (
            not stat.S_ISREG(info.st_mode)
            or info.st_uid != os.getuid()
            or info.st_mode & 0o077
            or info.st_size <= 0
            or info.st_size > MAX_CONTEXT_BYTES
        ):
            raise ValueError("context-file-type-or-size")
        chunks: list[bytes] = []
        remaining = MAX_CONTEXT_BYTES + 1
        while remaining:
            block = os.read(descriptor, min(remaining, 8192))
            if not block:
                break
            chunks.append(block)
            remaining -= len(block)
        content = b"".join(chunks)
        if len(content) > MAX_CONTEXT_BYTES:
            raise ValueError("context-too-large")
    finally:
        os.close(descriptor)
    context = json.loads(content.decode("utf-8"), object_pairs_hook=unique_json_object,
                         parse_int=_scenario_integer, parse_float=_scenario_fraction,
                         parse_constant=_scenario_fraction)
    if not isinstance(context, dict) or set(context) != {
        "schema_version", "scenario_sha256", "run_id", "scenario"
    }:
        raise ValueError("context-fields")
    validate_definition(context["scenario"])
    if (
        not _is_int(context["schema_version"])
        or context["schema_version"] != SCHEMA_VERSION
        or not _identifier(context["run_id"])
        or context["scenario_sha256"] != scenario_sha256(context["scenario"])
    ):
        raise ValueError("context-identity")
    return context


def read_report(path: str | os.PathLike[str]) -> dict[str, Any]:
    flags = os.O_RDONLY | getattr(os, "O_NOFOLLOW", 0) | getattr(os, "O_CLOEXEC", 0)
    descriptor = os.open(path, flags)
    try:
        info = os.fstat(descriptor)
        if not stat.S_ISREG(info.st_mode) or info.st_size > MAX_REPORT_BYTES:
            raise ValueError("report-file-type-or-size")
        chunks: list[bytes] = []
        remaining = MAX_REPORT_BYTES + 1
        while remaining:
            block = os.read(descriptor, min(remaining, 8192))
            if not block:
                break
            chunks.append(block)
            remaining -= len(block)
        content = b"".join(chunks)
        if len(content) > MAX_REPORT_BYTES:
            raise ValueError("report-too-large")
    finally:
        os.close(descriptor)
    value = json.loads(content.decode("utf-8"), object_pairs_hook=unique_json_object)
    validate_report(value)
    return value


def verify_report(path: str | os.PathLike[str],
                  expect_app_checkpoints: int | None = None) -> dict[str, Any]:
    report = read_report(path)
    validate_report(report, expect_app_checkpoints)
    return report


def _guest_observations(report: dict[str, Any]) -> dict[str, Any]:
    consumer = report["consumer"]
    app = report["app"]
    return {
        "scenario_sha256": report["scenario_sha256"],
        "scenario": report["scenario"],
        "consumer": consumer["observations"],
        "app": {
            key: value for key, value in app["observations"].items()
            if key != "generation"
        },
    }


def compare_reports(first: dict[str, Any], second: dict[str, Any]) -> None:
    """Require equivalent passing guest outcomes and fresh boundary IDs."""
    validate_report(first)
    validate_report(second)
    if first["outcome"] != "pass" or second["outcome"] != "pass":
        raise ValueError("compare-requires-passing-reports")
    if _guest_observations(first) != _guest_observations(second):
        raise ValueError("compare-guest-observations-differ")
    for kind in ("consumer", "app"):
        if first[kind]["run_id"] == second[kind]["run_id"]:
            raise ValueError(f"compare-reused-{kind}-run-id")


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    verify = commands.add_parser("verify", help="validate an existing report")
    verify.add_argument("report")
    verify.add_argument("--expect-app-checkpoints", type=int)
    verify.add_argument("--require-fixed-consumer", action="store_true")
    compare = commands.add_parser("compare", help="compare two passing replay reports")
    compare.add_argument("first")
    compare.add_argument("second")
    args = parser.parse_args(argv)
    if args.command == "verify":
        try:
            report = verify_report(args.report, args.expect_app_checkpoints)
        except (OSError, ValueError, UnicodeError, json.JSONDecodeError) as error:
            stage = str(error).split(":", 1)[0].replace(" ", "-")[:48]
            print(f"replay_evidence: status=fail stage={stage}", file=sys.stderr)
            return 1
        consumer = report.get("consumer")
        if args.require_fixed_consumer and (
            not isinstance(consumer, dict)
            or consumer.get("proof") != "fixed-guest-replay"
        ):
            print("replay_evidence: status=fail stage=fixed-consumer-required", file=sys.stderr)
            return 1
        print(f"replay_evidence: status={report['outcome']} schema={SCHEMA_VERSION}")
        return 0 if report["outcome"] == "pass" else 1
    if args.command == "compare":
        try:
            compare_reports(read_report(args.first), read_report(args.second))
        except (OSError, ValueError, UnicodeError, json.JSONDecodeError) as error:
            stage = str(error).split(":", 1)[0].replace(" ", "-")[:48]
            print(f"replay_evidence: status=fail stage={stage}", file=sys.stderr)
            return 1
        print(f"replay_evidence: status=pass comparison=guest-observations schema={SCHEMA_VERSION}")
        return 0
    return 2


if __name__ == "__main__":
    raise SystemExit(main())

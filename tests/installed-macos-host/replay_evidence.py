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
import zlib
from pathlib import Path
from typing import Any


SCHEMA_VERSION = 1
REPORT_SCHEMA_VERSION = 2
PROFILE_ID = "nesturbator-ntsc-v1"
TEST_APP_BUNDLE_ID = "org.libfuturo.installed-host"
FIXTURE_ID = "generated-project-nrom"
FIXTURE_BYTES = 24592
FIXTURE_SHA256 = "e74fae7b6d5d8438e7f0c36f3b86f52eab426166b521bb923a8d93bf6d628235"
MAX_REPORT_BYTES = 512 * 1024
MAX_CONSUMER_EVIDENCE_BYTES = 64 * 1024
MAX_CONTEXT_BYTES = 16 * 1024
MAX_SCENARIO_BYTES = 16 * 1024
MAX_SCENARIO_STEPS = 16
MAX_SCENARIO_ADVANCE = 120
MAX_REPLAY_DURATION_SECONDS = 15
MAX_EVENT_COUNT = 2048
MAX_FRAME_PAIRS = 3
MAX_IMAGE_DIMENSION = 1024
MAX_IMAGE_BYTES = 2 * 1024 * 1024
MAX_EVIDENCE_BYTES = 16 * 1024 * 1024
MAX_DIAGNOSTIC_LOG_BYTES = 128 * 1024
_DIAGNOSTIC_LOG_PREFIX = re.compile(
    r"^(?:nesturbator_(?:exact_package|public_consumer|replay_result|profile|media|frame_result)|"
    r"consumer\.positive|replay_(?:report|evidence|diagnostics)|"
    r"native_replay_evidence|nes-replay-result|nes-replay:|"
    r"installed_macos_host:|native host smoke:|Test #[0-9]+:|Start [0-9]+:|"
    r"[0-9]+/[0-9]+ Test #[0-9]+|[0-9]+% tests passed|"
    r"The following tests FAILED|Errors while running CTest|"
    r"macos_player_[a-z_]+:|[0-9]+: )"
)
_DIAGNOSTIC_SENSITIVE = re.compile(
    r"(?i)\b(?:password|token|secret|credential|authorization|cookie|"
    r"rom|save|cartridge|filename|hostname|serial|mac address|content bytes|"
    r"username|account[_ -]?id|machine[_ -]?id|device[_ -]?id)\b"
)
_DIAGNOSTIC_ABSOLUTE_PATH = re.compile(
    r"(?<![A-Za-z0-9_\[\]])\/(?:[A-Za-z0-9._ -]+\/)+[A-Za-z0-9._ -]+"
)
_DIAGNOSTIC_HOME_PATH = re.compile(r"(?<![A-Za-z0-9_])~(?:/|\\)")
_DIAGNOSTIC_PRIVATE_IDENTIFIER = re.compile(
    r"(?i)(?<!\d)\d{12}(?!\d)|\b[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}\b|"
    r"\b(?:\d{1,3}\.){3}\d{1,3}\b|"
    r"\b(?:[0-9a-f]{2}:){5}[0-9a-f]{2}\b"
)
_DIAGNOSTIC_ANSI = re.compile(r"\x1b(?:\[[0-?]*[ -/]*[@-~]|\][^\x07]*(?:\x07|\x1b\\))")
_SHA256 = re.compile(r"^[0-9a-f]{64}$")
_IDENTIFIER = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._:-]{0,127}$")
_SCENARIO_ID = re.compile(r"^[a-z0-9-]{1,64}$")
_FAILURE_STAGE = re.compile(r"^[a-z0-9][a-z0-9_-]{0,47}$")
_EVENT_TYPES = {
    "input-received", "input-sampled", "advance-started",
    "core-advance-started", "audio-output", "audio-submitted",
    "advance-completed", "frame-output", "invalidation-scheduled",
    "render-started", "render-completed",
}
_PNG_SIGNATURE = b"\x89PNG\r\n\x1a\n"


class ReplayAdvanceOutOfRange(ValueError):
    """Expose only validated, bounded fields from a rejected event."""

    def __init__(self, event_type: str, event_seq: int,
                 advance: int, final_advance: int) -> None:
        super().__init__("event-guest_advance_id")
        safe_advance = str(advance) if advance <= MAX_EVENT_COUNT else "over-limit"
        self.diagnostic = (
            f"event_type={event_type} event_seq={event_seq} "
            f"guest_advance_id={safe_advance} final_advance={final_advance}"
        )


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


def _png_dimensions_and_metadata_free(data: bytes) -> tuple[int, int]:
    if len(data) < 45 or not data.startswith(_PNG_SIGNATURE):
        raise ValueError("frame-png-signature")
    offset = len(_PNG_SIGNATURE)
    width = height = 0
    saw_idat = False
    saw_iend = False
    compressed = bytearray()
    while offset < len(data):
        if len(data) - offset < 12:
            raise ValueError("frame-png-truncated-chunk")
        length = int.from_bytes(data[offset:offset + 4], "big")
        chunk_type = data[offset + 4:offset + 8]
        end = offset + 12 + length
        if length > len(data) or end > len(data):
            raise ValueError("frame-png-truncated-chunk")
        chunk_data = data[offset + 8:offset + 8 + length]
        crc = int.from_bytes(data[offset + 8 + length:end], "big")
        if zlib.crc32(chunk_type + chunk_data) & 0xFFFFFFFF != crc:
            raise ValueError("frame-png-crc")
        if chunk_type == b"IHDR":
            if width or length != 13 or offset != len(_PNG_SIGNATURE):
                raise ValueError("frame-png-ihdr")
            width = int.from_bytes(chunk_data[0:4], "big")
            height = int.from_bytes(chunk_data[4:8], "big")
            if (
                not 1 <= width <= MAX_IMAGE_DIMENSION
                or not 1 <= height <= MAX_IMAGE_DIMENSION
                or chunk_data[8:] != b"\x08\x06\x00\x00\x00"
            ):
                raise ValueError("frame-png-format-or-dimensions")
        elif chunk_type == b"IDAT":
            if not width or saw_iend:
                raise ValueError("frame-png-order")
            saw_idat = True
            compressed.extend(chunk_data)
        elif chunk_type == b"IEND":
            if length != 0 or not saw_idat or end != len(data):
                raise ValueError("frame-png-iend")
            saw_iend = True
        else:
            raise ValueError("frame-png-metadata-or-unsupported-chunk")
        offset = end
    if not saw_iend:
        raise ValueError("frame-png-missing-iend")
    expected_size = (width * 4 + 1) * height
    try:
        decoder = zlib.decompressobj()
        decoded = decoder.decompress(compressed, expected_size + 1)
    except zlib.error as error:
        raise ValueError("frame-png-image-data") from error
    if len(decoded) > expected_size or decoder.unconsumed_tail:
        raise ValueError("frame-png-image-extent")
    if not decoder.eof or decoder.unused_data:
        raise ValueError("frame-png-image-data")
    if len(decoded) != expected_size:
        raise ValueError("frame-png-image-extent")
    return width, height


def _validate_event_stream(events: Any, scenario: dict[str, Any],
                           capture_status: str) -> None:
    if (not isinstance(events, list) or len(events) > MAX_EVENT_COUNT
            or (capture_status == "complete" and not events)):
        raise ValueError("event-count")
    if not events:
        return
    required = {
        "event_seq", "event_type", "monotonic_ns", "guest_advance_id",
        "guest_frame_sequence", "host_callback_id",
    }
    previous_time = -1
    seen_host_callbacks: set[int] = set()
    advances: dict[int, set[str]] = {}
    advance_ranks: dict[int, int] = {}
    last_started_advance = 0
    render_started: dict[int, tuple[int, int]] = {}
    render_completed: set[int] = set()
    invalidation_seen = False
    final_advance = scenario["steps"][-1]["through_advance"]
    lifecycle_rank = {
        "advance-started": 1,
        "input-received": 2,
        "input-sampled": 3,
        "core-advance-started": 4,
        "audio-output": 5,
        "audio-submitted": 6,
        "advance-completed": 7,
        "frame-output": 8,
    }
    lifecycle_predecessor = {
        "input-received": "advance-started",
        "input-sampled": "input-received",
        "core-advance-started": "input-sampled",
        "audio-output": "core-advance-started",
        "audio-submitted": "audio-output",
        # A failed input or core advance may complete with no audio event.
        "advance-completed": "input-sampled",
        "frame-output": "advance-completed",
    }
    for expected_seq, event in enumerate(events, 1):
        if not isinstance(event, dict) or set(event) != required:
            raise ValueError("event-fields")
        if type(event["event_seq"]) is not int or event["event_seq"] != expected_seq:
            raise ValueError("event-sequence")
        event_type = event["event_type"]
        if not isinstance(event_type, str) or event_type not in _EVENT_TYPES:
            raise ValueError("event-type")
        timestamp = event["monotonic_ns"]
        if type(timestamp) is not int or timestamp <= 0 or timestamp < previous_time:
            raise ValueError("event-time-order")
        previous_time = timestamp
        guest = event["guest_advance_id"]
        frame = event["guest_frame_sequence"]
        callback = event["host_callback_id"]
        for value, field in ((guest, "guest_advance_id"),
                             (frame, "guest_frame_sequence"),
                             (callback, "host_callback_id")):
            if value is not None and (type(value) is not int or value <= 0):
                raise ValueError("event-" + field)
        if guest is not None and guest > final_advance:
            raise ReplayAdvanceOutOfRange(event_type, expected_seq, guest, final_advance)
        if event_type.startswith("render-"):
            if guest is None or frame != guest or callback is None:
                raise ValueError("event-render-identity")
            if (advances.get(guest) is None
                    or "frame-output" not in advances[guest]
                    or not invalidation_seen):
                raise ValueError(f"event-lifecycle-order-render-{event_type}-{guest}")
            pair = (guest, callback)
            if event_type == "render-started":
                if callback in render_started or callback in seen_host_callbacks:
                    raise ValueError("event-render-callback-duplicate")
                render_started[callback] = pair
                seen_host_callbacks.add(callback)
            else:
                if callback not in render_started or render_started[callback] != pair:
                    raise ValueError("event-render-callback-link")
                if callback in render_completed:
                    raise ValueError("event-render-callback-duplicate")
                render_completed.add(callback)
        elif event_type == "invalidation-scheduled":
            if guest is None or frame != guest or callback is None:
                raise ValueError("event-invalidation-identity")
            if "frame-output" not in advances.get(guest, set()):
                raise ValueError(f"event-lifecycle-order-invalidation-{guest}")
            if callback in seen_host_callbacks:
                raise ValueError("event-host-callback-duplicate")
            seen_host_callbacks.add(callback)
            invalidation_seen = True
        elif event_type == "audio-submitted":
            if guest is None or frame != guest or callback is None:
                raise ValueError("event-audio-callback-identity")
            if callback in seen_host_callbacks:
                raise ValueError("event-host-callback-duplicate")
            seen_host_callbacks.add(callback)
        else:
            if callback is not None:
                raise ValueError("event-guest-has-host-callback")
            if guest is None or (frame is not None and frame != guest):
                raise ValueError("event-guest-identity")
        if guest is not None:
            seen = advances.setdefault(guest, set())
            rank = lifecycle_rank.get(event_type)
            if rank is not None:
                if event_type in seen:
                    raise ValueError("event-lifecycle-duplicate")
                if event_type == "advance-started":
                    if (last_started_advance > 0 and
                            not {"advance-completed", "frame-output"}.issubset(
                                advances.get(last_started_advance, set()))):
                        raise ValueError("event-lifecycle-overlap")
                    if guest != last_started_advance + 1:
                        raise ValueError(f"event-lifecycle-order-start-{guest}")
                    last_started_advance = guest
                elif "advance-started" not in seen:
                    raise ValueError(f"event-lifecycle-order-before-start-{event_type}-{guest}")
                predecessor = lifecycle_predecessor.get(event_type)
                if predecessor is not None and predecessor not in seen:
                    raise ValueError(f"event-lifecycle-order-missing-{event_type}-{guest}")
                if rank <= advance_ranks.get(guest, 0):
                    raise ValueError(f"event-lifecycle-order-rank-{event_type}-{guest}")
                advance_ranks[guest] = rank
            seen.add(event_type)
    if (capture_status == "complete" and
            (not invalidation_seen or set(render_started) != render_completed)):
        raise ValueError("event-render-evidence")
    required_types = {
        "input-received", "input-sampled", "advance-started",
        "core-advance-started", "audio-output", "audio-submitted",
        "advance-completed", "frame-output",
    }
    if capture_status == "complete" and any(
            not required_types.issubset(advances.get(advance, set()))
            for advance in range(1, final_advance + 1)):
        raise ValueError("event-missing-guest-progress")
    if previous_time - events[0]["monotonic_ns"] > \
            MAX_REPLAY_DURATION_SECONDS * 1_000_000_000:
        raise ValueError("event-duration")


def _validate_frame_records(frames: Any, scenario: dict[str, Any],
                            capture_status: Any) -> None:
    if capture_status not in {"complete", "incomplete"}:
        raise ValueError("capture-status")
    if not isinstance(frames, list) or len(frames) > MAX_FRAME_PAIRS * 2:
        raise ValueError("frame-count")
    if capture_status == "complete" and len(frames) != MAX_FRAME_PAIRS * 2:
        raise ValueError("frame-pair-count")
    expected_advances = [step["through_advance"] for step in scenario["steps"]]
    if len(expected_advances) != MAX_FRAME_PAIRS:
        raise ValueError("frame-scenario-checkpoints")
    required = {
        "artifact_id", "file", "boundary", "monotonic_ns",
        "guest_advance_id", "guest_frame_sequence", "host_callback_id",
        "width", "height", "pixel_format", "byte_length", "sha256",
    }
    seen: set[tuple[str, int]] = set()
    for item in frames:
        if not isinstance(item, dict) or set(item) != required:
            raise ValueError("frame-fields")
        boundary = item["boundary"]
        advance = item["guest_advance_id"]
        if boundary not in {"core", "app"} or type(advance) is not int:
            raise ValueError("frame-identity")
        pair = (boundary, advance)
        if pair in seen or advance not in expected_advances:
            raise ValueError("frame-duplicate-or-unselected")
        seen.add(pair)
        index = expected_advances.index(advance) + 1
        expected_name = f"{boundary}-frame-{index:02d}.png"
        if item["file"] != expected_name or item["artifact_id"] != f"{boundary}-{index:02d}":
            raise ValueError("frame-file-identity")
        if (type(item["monotonic_ns"]) is not int or item["monotonic_ns"] <= 0
                or type(item["guest_frame_sequence"]) is not int
                or item["guest_frame_sequence"] != advance
                or item["pixel_format"] != "rgba8"
                or not _sha256(item["sha256"])):
            raise ValueError("frame-metadata")
        if (type(item["width"]) is not int or type(item["height"]) is not int
                or not 1 <= item["width"] <= MAX_IMAGE_DIMENSION
                or not 1 <= item["height"] <= MAX_IMAGE_DIMENSION
                or type(item["byte_length"]) is not int
                or not 45 <= item["byte_length"] <= MAX_IMAGE_BYTES):
            raise ValueError("frame-limits")
        callback = item["host_callback_id"]
        if boundary == "core":
            if callback is not None or (item["width"], item["height"]) != (256, 240):
                raise ValueError("frame-core-identity")
        elif type(callback) is not int or callback <= 0:
            raise ValueError("frame-app-callback")
    if capture_status == "complete" and seen != {
        (boundary, advance)
        for advance in expected_advances for boundary in ("core", "app")
    }:
        raise ValueError("frame-pairs-incomplete")


def _validate_frame_event_links(events: list[dict[str, Any]],
                                frames: list[dict[str, Any]]) -> None:
    event_index = {
        (event["event_type"], event["guest_advance_id"],
         event["guest_frame_sequence"], event["host_callback_id"]): event
        for event in events
    }
    for frame in frames:
        if frame["boundary"] == "core":
            event = event_index.get(("frame-output", frame["guest_advance_id"],
                                     frame["guest_frame_sequence"], None))
        else:
            event = event_index.get(("render-completed", frame["guest_advance_id"],
                                     frame["guest_frame_sequence"],
                                     frame["host_callback_id"]))
        if event is None or event["monotonic_ns"] != frame["monotonic_ns"]:
            raise ValueError("frame-event-link")


def _validate_png_artifacts(report: dict[str, Any], root: Path) -> int:
    total = 0
    for frame in report["frames"]:
        name = frame["file"]
        if (not isinstance(name, str) or Path(name).name != name
                or "/" in name or "\\" in name):
            raise ValueError("frame-path")
        path = root / name
        try:
            info = os.lstat(path)
        except OSError as error:
            raise ValueError("frame-missing") from error
        if not stat.S_ISREG(info.st_mode) or info.st_size > MAX_IMAGE_BYTES:
            raise ValueError("frame-file-type-or-size")
        if info.st_uid != os.getuid() or info.st_mode & 0o077:
            raise ValueError("frame-file-permissions")
        data = path.read_bytes()
        if (len(data) != frame["byte_length"]
                or hashlib.sha256(data).hexdigest() != frame["sha256"]
                or _png_dimensions_and_metadata_free(data) !=
                    (frame["width"], frame["height"])):
            raise ValueError("frame-file-integrity")
        total += len(data)
    return total


def _publish_frame_artifacts(
    source_root: Path | None, destination_root: Path, frames: list[dict[str, Any]]
) -> list[Path]:
    if not frames:
        return []
    if source_root is None:
        raise ValueError("frame-source-required")
    source_info = os.lstat(source_root)
    if (not stat.S_ISDIR(source_info.st_mode) or source_info.st_uid != os.getuid()
            or source_info.st_mode & 0o077):
        raise ValueError("frame-source-not-private")
    created: list[Path] = []
    try:
        for frame in frames:
            name = frame["file"]
            if not isinstance(name, str) or Path(name).name != name:
                raise ValueError("frame-path")
            source = source_root / name
            descriptor = os.open(
                source, os.O_RDONLY | getattr(os, "O_NOFOLLOW", 0)
                | getattr(os, "O_CLOEXEC", 0),
            )
            try:
                info = os.fstat(descriptor)
                if (not stat.S_ISREG(info.st_mode) or info.st_uid != os.getuid()
                        or info.st_mode & 0o077 or info.st_size > MAX_IMAGE_BYTES):
                    raise ValueError("frame-source-file-type-or-size")
                chunks: list[bytes] = []
                remaining = MAX_IMAGE_BYTES + 1
                while remaining:
                    block = os.read(descriptor, min(remaining, 65536))
                    if not block:
                        break
                    chunks.append(block)
                    remaining -= len(block)
                data = b"".join(chunks)
            finally:
                os.close(descriptor)
            if (len(data) != frame["byte_length"]
                    or len(data) > MAX_IMAGE_BYTES
                    or hashlib.sha256(data).hexdigest() != frame["sha256"]
                    or _png_dimensions_and_metadata_free(data) !=
                        (frame["width"], frame["height"])):
                raise ValueError("frame-source-integrity")
            destination = destination_root / name
            out = os.open(
                destination,
                os.O_WRONLY | os.O_CREAT | os.O_EXCL
                | getattr(os, "O_NOFOLLOW", 0)
                | getattr(os, "O_CLOEXEC", 0),
                0o600,
            )
            created.append(destination)
            try:
                view = memoryview(data)
                offset = 0
                while offset < len(data):
                    offset += os.write(out, view[offset:])
                os.fsync(out)
            finally:
                os.close(out)
        if sum(frame["byte_length"] for frame in frames) > MAX_EVIDENCE_BYTES:
            raise ValueError("evidence-bundle-too-large")
        return created
    except Exception:
        for path in created:
            try:
                path.unlink()
            except FileNotFoundError:
                pass
        raise


def validate_capture_evidence(evidence: Any, scenario: dict[str, Any]) -> None:
    if not isinstance(evidence, dict) or set(evidence) != {
        "schema_version", "events", "frames", "capture_status"
    }:
        raise ValueError("capture-evidence-fields")
    if not _is_int(evidence["schema_version"]) or evidence["schema_version"] != 1:
        raise ValueError("capture-evidence-version")
    status = evidence["capture_status"]
    if not isinstance(status, str) or status not in {"complete", "incomplete"}:
        raise ValueError("capture-status")
    _validate_event_stream(evidence["events"], scenario, status)
    _validate_frame_records(evidence["frames"], scenario, status)
    _validate_frame_event_links(evidence["events"], evidence["frames"])


def validate_capture_artifacts(
    source_root: str | os.PathLike[str], frames: list[dict[str, Any]]
) -> None:
    root = Path(source_root)
    info = os.lstat(root)
    if (not stat.S_ISDIR(info.st_mode) or info.st_uid != os.getuid()
            or info.st_mode & 0o077):
        raise ValueError("frame-source-not-private")
    total = 0
    for frame in frames:
        name = frame["file"]
        if not isinstance(name, str) or Path(name).name != name:
            raise ValueError("frame-path")
        descriptor = os.open(
            root / name, os.O_RDONLY | getattr(os, "O_NOFOLLOW", 0)
            | getattr(os, "O_CLOEXEC", 0),
        )
        try:
            file_info = os.fstat(descriptor)
            if (not stat.S_ISREG(file_info.st_mode)
                    or file_info.st_uid != os.getuid()
                    or file_info.st_mode & 0o077
                    or file_info.st_size > MAX_IMAGE_BYTES):
                raise ValueError("frame-file-type-or-size")
            chunks: list[bytes] = []
            remaining = MAX_IMAGE_BYTES + 1
            while remaining:
                chunk = os.read(descriptor, min(remaining, 65536))
                if not chunk:
                    break
                chunks.append(chunk)
                remaining -= len(chunk)
            data = b"".join(chunks)
        finally:
            os.close(descriptor)
        if (len(data) != frame["byte_length"]
                or hashlib.sha256(data).hexdigest() != frame["sha256"]
                or _png_dimensions_and_metadata_free(data) !=
                    (frame["width"], frame["height"])):
            raise ValueError("frame-file-integrity")
        total += len(data)
    if total > MAX_EVIDENCE_BYTES:
        raise ValueError("evidence-bundle-too-large")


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


def _boundary_evidence_valid(boundary: Any, kind: str,
                             definition: dict[str, Any],
                             release: dict[str, Any]) -> bool:
    """Accept valid failure observations while allowing bounded oracle mismatches."""
    if _boundary_valid(boundary, kind, definition, release):
        return True
    if not isinstance(boundary, dict):
        return False
    observations = boundary.get("observations")
    records = observations.get("checkpoints") if isinstance(observations, dict) else None
    if not isinstance(records, list) or len(records) != len(definition["steps"]):
        return False
    candidate = dict(boundary)
    candidate_observations = dict(observations)
    normalized_records = []
    for record, step in zip(records, definition["steps"]):
        if not isinstance(record, dict) or set(record) != {
                "advance", "buttons", "rgb", "pcm_count", "pcm_signal"}:
            return False
        rgb = record.get("rgb")
        pcm_count = record.get("pcm_count")
        if (not isinstance(rgb, list) or len(rgb) != 3
                or not all(_is_int(component) and 0 <= component <= 255
                           for component in rgb)
                or not _is_int(pcm_count)
                or not 0 <= pcm_count <= step["expected"]["pcm_capacity"]
                or record.get("pcm_signal") not in {"silence", "non-silence"}):
            return False
        normalized = dict(record)
        normalized["rgb"] = step["expected"]["rgb"]
        normalized["pcm_count"] = step["expected"]["pcm_produced"][0]
        normalized["pcm_signal"] = step["expected"]["pcm_signal"]
        normalized_records.append(normalized)
    candidate_observations["checkpoints"] = normalized_records
    candidate["observations"] = candidate_observations
    return _boundary_valid(candidate, kind, definition, release)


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
        "schema_version", "monotonic_time_unit", "scenario_sha256",
        "scenario", "release", "consumer", "app", "events", "frames",
        "capture_status", "outcome", "failure_stage",
    }:
        raise ValueError("report-fields")
    if (not _is_int(report["schema_version"])
            or report["schema_version"] != REPORT_SCHEMA_VERSION
            or report["monotonic_time_unit"] != "ns"):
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
    capture_status = report["capture_status"]
    _validate_event_stream(report["events"], definition, capture_status)
    _validate_frame_records(report["frames"], definition, capture_status)
    _validate_frame_event_links(report["events"], report["frames"])
    consumer_ok = _boundary_valid(report["consumer"], "consumer", definition, release)
    app_ok = _boundary_valid(report["app"], "app", definition, release)
    if consumer_ok and app_ok and report["outcome"] == "pass":
        if report["consumer"]["run_id"] == report["app"]["run_id"]:
            raise ValueError("duplicate-run-id")
    expected_outcome = "pass" if (
        consumer_ok and app_ok and capture_status == "complete"
        and report["failure_stage"] is None
    ) else "fail"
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
    events: list[dict[str, Any]] | None = None,
    frames: list[dict[str, Any]] | None = None,
    capture_status: str = "incomplete",
) -> dict[str, Any]:
    """Assemble a report whose outcome is derived from both proof boundaries."""
    scenario = default_definition() if definition is None else definition
    validate_definition(scenario)
    # The installed-app capture contract publishes exactly MAX_FRAME_PAIRS
    # checkpoint pairs. A schema-valid definition with any other count can
    # never produce or verify a report, so refuse it here rather than failing
    # deep in the frame-record validation after guest work has run.
    if len(scenario["steps"]) != MAX_FRAME_PAIRS:
        raise ValueError("scenario-step-count")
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
        "schema_version": REPORT_SCHEMA_VERSION,
        "monotonic_time_unit": "ns",
        "scenario_sha256": scenario_sha256(scenario),
        "scenario": scenario,
        "release": release,
        "consumer": consumer,
        "app": app,
        "events": [] if events is None else events,
        "frames": [] if frames is None else frames,
        "capture_status": capture_status,
        "outcome": "fail",
        "failure_stage": failure_stage,
    }
    try:
        if capture_status != "complete":
            raise ValueError("capture-incomplete")
        validate_report({**report, "outcome": "pass", "failure_stage": None})
        if consumer["run_id"] != expected_consumer_run_id:
            raise ValueError("consumer-run-id")
        if app["run_id"] != expected_app_run_id:
            raise ValueError("app-run-id")
    except (ValueError, TypeError, KeyError):
        report["outcome"] = "fail"
        report["failure_stage"] = failure_stage or (
            "capture" if capture_status != "complete" else "evidence"
        )
    else:
        report["outcome"] = "pass"
        report["failure_stage"] = None
    validate_report(report)
    return report


def write_replay_report(
    path: str | os.PathLike[str], report: dict[str, Any],
    frame_source_dir: str | os.PathLike[str] | None = None,
) -> None:
    """Publish a private report and its validated selected PNG artifacts."""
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
    created_frames: list[Path] = []
    published_report = False
    temporary: str | None = None
    fd: int | None = None
    try:
        validate_report(report)
        created_frames = _publish_frame_artifacts(
            None if frame_source_dir is None else Path(frame_source_dir),
            parent, report["frames"],
        )
        frame_bytes = _validate_png_artifacts(report, parent)
        payload = canonical_json_bytes(report) + b"\n"
        if len(payload) > MAX_REPORT_BYTES:
            raise ValueError("report-too-large")
        if frame_bytes + len(payload) > MAX_EVIDENCE_BYTES:
            raise ValueError("evidence-bundle-too-large")
        fd, temporary = tempfile.mkstemp(prefix=".replay-report.", dir=parent)
        os.fchmod(fd, 0o600)
        with os.fdopen(fd, "wb", closefd=True) as output:
            fd = None  # ownership transferred to the file object
            output.write(payload)
            output.flush()
            os.fsync(output.fileno())
        # link() is an atomic no-replace publication, including for symlinks.
        os.link(temporary, destination, follow_symlinks=False)
        published_report = True
        os.unlink(temporary)
        temporary = None
        directory_fd = os.open(parent, os.O_RDONLY | getattr(os, "O_DIRECTORY", 0))
        try:
            os.fsync(directory_fd)
        finally:
            os.close(directory_fd)
    except Exception:
        if fd is not None:
            try:
                os.close(fd)
            except OSError:
                pass
        if temporary is not None:
            try:
                os.unlink(temporary)
            except FileNotFoundError:
                pass
        if published_report:
            try:
                destination.unlink()
            except FileNotFoundError:
                pass
        for frame_path in created_frames:
            try:
                frame_path.unlink()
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
    path: str | os.PathLike[str], run_id: str, definition: dict[str, Any],
    capture_directory: str | os.PathLike[str] | None = None,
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
    if capture_directory is not None:
        capture_root = Path(capture_directory)
        capture_info = os.lstat(capture_root)
        if (not capture_root.is_absolute() or not stat.S_ISDIR(capture_info.st_mode)
                or capture_info.st_uid != os.getuid() or capture_info.st_mode & 0o077):
            raise ValueError("capture-directory-not-private")
        context["capture_directory"] = str(capture_root)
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
        "nesturbator-08333b81439d586cb9ca24863fcd955123831d1f",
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
    if not isinstance(context, dict) or set(context) not in ({
        "schema_version", "scenario_sha256", "run_id", "scenario"
    }, {
        "schema_version", "scenario_sha256", "run_id", "scenario",
        "capture_directory",
    }):
        raise ValueError("context-fields")
    validate_definition(context["scenario"])
    if (
        not _is_int(context["schema_version"])
        or context["schema_version"] != SCHEMA_VERSION
        or not _identifier(context["run_id"])
        or context["scenario_sha256"] != scenario_sha256(context["scenario"])
    ):
        raise ValueError("context-identity")
    if "capture_directory" in context:
        capture_root = Path(context["capture_directory"])
        try:
            info = os.lstat(capture_root)
        except OSError as error:
            raise ValueError("capture-directory-invalid") from error
        if (not capture_root.is_absolute() or not stat.S_ISDIR(info.st_mode)
                or info.st_uid != os.getuid() or info.st_mode & 0o077):
            raise ValueError("capture-directory-not-private")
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
    frame_bytes = _validate_png_artifacts(report, Path(path).parent)
    report_bytes = Path(path).stat().st_size
    if report_bytes + frame_bytes > MAX_EVIDENCE_BYTES:
        raise ValueError("evidence-bundle-too-large")
    return report


def _read_private_regular_file(path: Path, maximum: int, reason: str) -> bytes:
    flags = os.O_RDONLY | getattr(os, "O_NOFOLLOW", 0) | getattr(os, "O_CLOEXEC", 0)
    descriptor = os.open(path, flags)
    try:
        info = os.fstat(descriptor)
        if (not stat.S_ISREG(info.st_mode) or info.st_uid != os.getuid()
                or info.st_mode & 0o077 or info.st_size > maximum):
            raise ValueError(reason)
        chunks: list[bytes] = []
        remaining = maximum + 1
        while remaining:
            chunk = os.read(descriptor, min(remaining, 65536))
            if not chunk:
                break
            chunks.append(chunk)
            remaining -= len(chunk)
        data = b"".join(chunks)
        if len(data) > maximum:
            raise ValueError(reason)
        return data
    finally:
        os.close(descriptor)


def _diagnostic_path_labels(path_labels: dict[str, str] | None) -> dict[str, str]:
    if path_labels is None:
        root = Path(__file__).resolve().parents[2]
        path_labels = {
            str(Path.home()): "[home]",
            str(root): "[checkout]",
            str(root / "build"): "[build]",
        }
    labels: dict[str, str] = {}
    for prefix, label in path_labels.items():
        if (not isinstance(prefix, str) or not Path(prefix).is_absolute()
                or not isinstance(label, str)
                or re.fullmatch(r"\[[a-z-]{1,24}\]", label) is None):
            raise ValueError("diagnostic-path-label")
        labels[prefix.rstrip("/")] = label
    return labels


def _sanitize_diagnostic_log(data: bytes, path_labels: dict[str, str]) -> bytes:
    if len(data) > MAX_DIAGNOSTIC_LOG_BYTES:
        raise ValueError("diagnostic-log-too-large")
    try:
        text = data.decode("utf-8")
    except UnicodeDecodeError as error:
        raise ValueError("diagnostic-log-not-utf8") from error
    output: list[str] = []
    labels = sorted(path_labels.items(), key=lambda item: len(item[0]), reverse=True)
    for raw_line in text.splitlines():
        line = _DIAGNOSTIC_ANSI.sub("", raw_line).rstrip()
        if not line or len(line.encode("utf-8")) > 4096:
            continue
        for prefix, label in labels:
            line = line.replace(prefix, label)
        if (not _DIAGNOSTIC_LOG_PREFIX.match(line)
                or _DIAGNOSTIC_SENSITIVE.search(line)
                or _DIAGNOSTIC_ABSOLUTE_PATH.search(line)
                or _DIAGNOSTIC_HOME_PATH.search(line)
                or _DIAGNOSTIC_PRIVATE_IDENTIFIER.search(line)
                or any(ord(character) < 32 and character not in "\t" for character in line)):
            continue
        output.append(line)
    sanitized = ("\n".join(output) + ("\n" if output else "")).encode("utf-8")
    if len(sanitized) > MAX_DIAGNOSTIC_LOG_BYTES:
        raise ValueError("diagnostic-log-too-large")
    return sanitized


def _diagnostic_expected_entries(report: dict[str, Any]) -> set[str]:
    entries = {"report.json"}
    entries.update(frame["file"] for frame in report["frames"])
    return entries


def _validate_failed_report(report: dict[str, Any]) -> None:
    if report["outcome"] != "fail" or not report["failure_stage"]:
        raise ValueError("diagnostic-report-not-failed")
    for kind in ("consumer", "app"):
        boundary = report[kind]
        if boundary is not None and not _boundary_evidence_valid(
                boundary, kind, report["scenario"], report["release"]):
            raise ValueError("diagnostic-boundary-invalid")
    if (isinstance(report["consumer"], dict) and isinstance(report["app"], dict)
            and report["consumer"]["run_id"] == report["app"]["run_id"]):
        raise ValueError("diagnostic-run-identity")


def verify_failure_bundle(path: str | os.PathLike[str]) -> dict[str, Any]:
    """Verify the exact allowlist and all report/frame/privacy bounds in a bundle."""
    root = Path(path)
    info = os.lstat(root)
    if (not stat.S_ISDIR(info.st_mode) or info.st_uid != os.getuid()
            or info.st_mode & 0o077):
        raise ValueError("diagnostic-directory-not-private")
    report_path = root / "report.json"
    report = verify_report(report_path)
    _validate_failed_report(report)

    expected = _diagnostic_expected_entries(report)
    allowed = expected | {"consumer.log", "app.log"}
    entries = {item.name for item in root.iterdir()}
    if "report.json" not in entries or not entries <= allowed:
        raise ValueError("diagnostic-entry-allowlist")
    total = 0
    path_labels = _diagnostic_path_labels({})
    for item in root.iterdir():
        data = _read_private_regular_file(
            item, MAX_REPORT_BYTES if item.name == "report.json" else
            MAX_DIAGNOSTIC_LOG_BYTES if item.name in {"consumer.log", "app.log"}
            else MAX_IMAGE_BYTES,
            "diagnostic-file-type-or-size",
        )
        if item.name in {"consumer.log", "app.log"}:
            if not data or _sanitize_diagnostic_log(data, path_labels) != data:
                raise ValueError("diagnostic-log-redaction")
        total += len(data)
    if total > MAX_EVIDENCE_BYTES:
        raise ValueError("diagnostic-bundle-too-large")
    validate_capture_artifacts(root, report["frames"])
    return report


def write_failure_bundle(
    report_path: str | os.PathLike[str],
    scratch_path: str | os.PathLike[str],
    *,
    destination: str | os.PathLike[str] | None = None,
    path_labels: dict[str, str] | None = None,
) -> Path:
    """Atomically retain only a failed report, verified frames, and redacted logs."""
    source_report = Path(report_path)
    report = verify_report(source_report)
    _validate_failed_report(report)
    source_root = source_report.parent
    validate_capture_artifacts(source_root, report["frames"])
    scratch = Path(scratch_path)
    scratch_info = os.lstat(scratch)
    if (not stat.S_ISDIR(scratch_info.st_mode) or scratch_info.st_uid != os.getuid()
            or scratch_info.st_mode & 0o077):
        raise ValueError("diagnostic-scratch-not-private")

    target = (Path(destination) if destination is not None
              else source_root / "replay.diagnostics")
    if os.path.lexists(target):
        raise ValueError("diagnostic-destination-exists")
    parent_info = os.lstat(target.parent)
    if (not stat.S_ISDIR(parent_info.st_mode) or parent_info.st_uid != os.getuid()
            or parent_info.st_mode & 0o077):
        raise ValueError("diagnostic-parent-not-private")
    labels = _diagnostic_path_labels(path_labels)

    report_data = _read_private_regular_file(source_report, MAX_REPORT_BYTES,
                                             "diagnostic-report-file")
    selected_files: dict[str, bytes] = {"report.json": report_data}
    for frame in report["frames"]:
        name = frame["file"]
        selected_files[name] = _read_private_regular_file(
            source_root / name, MAX_IMAGE_BYTES, "diagnostic-frame-file"
        )
    for name in ("consumer.log", "app.log"):
        candidate = scratch / name
        if not os.path.lexists(candidate):
            continue
        raw = _read_private_regular_file(candidate, MAX_DIAGNOSTIC_LOG_BYTES,
                                         "diagnostic-log-too-large")
        sanitized = _sanitize_diagnostic_log(raw, labels)
        if sanitized:
            selected_files[name] = sanitized
    if sum(map(len, selected_files.values())) > MAX_EVIDENCE_BYTES:
        raise ValueError("diagnostic-bundle-too-large")

    temporary = Path(tempfile.mkdtemp(prefix=".replay.diagnostics.", dir=target.parent))
    os.chmod(temporary, 0o700)
    try:
        for name, data in selected_files.items():
            output = temporary / name
            descriptor = os.open(
                output, os.O_WRONLY | os.O_CREAT | os.O_EXCL
                | getattr(os, "O_NOFOLLOW", 0), 0o600,
            )
            with os.fdopen(descriptor, "wb") as stream:
                stream.write(data)
                stream.flush()
                os.fsync(stream.fileno())
        verify_failure_bundle(temporary)
        if os.path.lexists(target):
            raise ValueError("diagnostic-destination-exists")
        os.rename(temporary, target)
        temporary = Path()
        return target
    finally:
        if temporary != Path() and temporary.exists():
            import shutil
            shutil.rmtree(temporary)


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
    retain = commands.add_parser(
        "retain-failure", help="retain a validated redacted failure bundle"
    )
    retain.add_argument("report")
    retain.add_argument("scratch")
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
    if args.command == "retain-failure":
        try:
            write_failure_bundle(args.report, args.scratch)
        except (OSError, ValueError, UnicodeError, json.JSONDecodeError):
            print("replay_diagnostics: status=refused stage=retention", file=sys.stderr)
            return 1
        print("replay_diagnostics: status=preserved location=report-directory")
        return 0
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

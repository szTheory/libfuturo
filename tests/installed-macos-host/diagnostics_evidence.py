#!/usr/bin/env python3
"""Verify a bounded, private, local player diagnostics bundle.

The bundle is produced by ``LFHostDiagnostics`` in the installed macOS host
(``src/macos-host/LFHostDiagnostics.m``). This module is the automated oracle
that decides whether a folder a user could open in Finder is a usable evidence
bundle: the manifest schema, the fixed ``summary.txt`` template, the versioned
event/frame records, every bound, private file modes, and the complete versus
interrupted distinction.

It deliberately does not reuse the scenario-specific replay report validator
(``replay_evidence.validate_report``): a user session is arbitrary and has no
fixed scenario checkpoints, so projecting it through schema 2 would require
fabricated evidence. Only the PNG integrity helper's approach is reused.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import stat
import sys
import zlib
from pathlib import Path
from typing import Any

MANIFEST_SCHEMA_VERSION = 1
MAX_DURATION_SECONDS = 15
MAX_EVENT_COUNT = 2048
MAX_FRAME_PAIRS = 3
MAX_IMAGE_DIMENSION = 1024
MAX_IMAGE_BYTES = 2 * 1024 * 1024
MAX_EVENTS_BYTES = 512 * 1024
MAX_BUNDLE_BYTES = 16 * 1024 * 1024

COMPLETE_STATUSES = {"complete", "stopped-at-limit"}
INTERRUPTED_STATUSES = {"recording", "write-failure"}
LIMIT_NAMES = {"duration", "events", "frames", "size"}

SUMMARY_HEADER = "LibFuturo Diagnostics"
SUMMARY_STATUS_COMPLETE = "Status: Complete"
SUMMARY_STATUS_STOPPED = "Status: Stopped at limit"
SUMMARY_NO_EVENTS = (
    "No diagnostics events were recorded before the session ended."
)
SUMMARY_NO_FRAMES = "No frames were captured in this session."
SUMMARY_PRIVACY = (
    "This bundle contains no ROM or save bytes, content filenames or paths, "
    "credentials, or unrelated machine identifiers. It stays on this Mac "
    "until you choose to share it."
)
SUMMARY_SHARE = "To share, attach this folder to your report."
SUMMARY_WRAP_COLUMNS = 80

# Support-report contract (report.json + report.txt) for newly finalized bundles.
MAX_REPORT_BYTES = 512 * 1024
REPORT_SCHEMA_VERSION = 1
MAX_REPORT_EVENTS = 20
MAX_REPORT_FRAMES = 6
REPORT_HEADER = "LibFuturo Support Report"
REPORT_TIMING_HEADER = (
    "Timing (milliseconds; host monotonic timestamps; excludes "
    "physical-display and input-to-photon latency):"
)
REPORT_BOUNDARY = (
    "host monotonic timestamps from recorded diagnostics events; excludes "
    "physical-display and input-to-photon latency"
)
REPORT_INPUT_NOTE = (
    "Input-to-sample delay is input receipt to the next host sample, not to "
    "display."
)
REPORT_PRIVACY = SUMMARY_PRIVACY
REPORT_SHARE = "To share, choose Game > Copy Support Report."
REPORT_METRIC_FIELDS = (
    ("Frame interval", "frame_interval"),
    ("Advance duration", "advance_duration"),
    ("Render latency", "render_latency"),
    ("Input-to-sample delay", "input_to_sample_delay"),
)
REPORT_KEYS_REQUIRED = {
    "report_schema", "kind", "status", "generated", "app", "profile",
    "bounds", "timing", "events",
}
REPORT_KEYS_OPTIONAL = {"content", "failure"}
REPORT_BOUNDS_KEYS = {
    "duration_seconds", "max_duration_seconds", "events_recorded",
    "events_included", "max_events", "frames_recorded", "max_frames",
}
REPORT_TIMING_KEYS = {
    "units", "boundary", "frame_total", "frame_interval", "advance_duration",
    "render_latency", "input_to_sample_delay", "dropped_audio_intervals",
}
REPORT_METRIC_KEYS = {"mean_ms", "p95_ms", "max_ms", "sample_count"}
_METRIC_STRING = re.compile(r"^\d+\.\d{3}$")


def _wrap_line(line: str, width: int = SUMMARY_WRAP_COLUMNS) -> list[str]:
    """Reproduce LFHostDiagnostics' 80-column summary wrapping exactly."""
    if len(line) <= width:
        return [line]
    wrapped: list[str] = []
    rest = line
    while len(rest) > width:
        space = rest.rfind(" ", 0, width + 1)
        if space <= 0:
            wrapped.append(rest[:width])
            rest = rest[width:]
        else:
            wrapped.append(rest[:space])
            rest = rest[space + 1:]
    if rest:
        wrapped.append(rest)
    return wrapped

FRAME_SELECTION_RULE = (
    "first pair immediately, then the first pair at or after ~5 s and ~10 s "
    "elapsed, capped at three pairs"
)

MANIFEST_FILES = {"manifest.json", "summary.txt", "events.json"}
INTERRUPTED_FILES = {"manifest.json", "INCOMPLETE", "events.jsonl"}
FAILURE_FILES = {"manifest.json", "failure.json", "summary.txt"}
UNIVERSAL_FILES = (
    MANIFEST_FILES | INTERRUPTED_FILES
    | {"frames", "failure.json", "report.json", "report.txt"}
)
EVENT_TYPES = {
    "input-received", "input-sampled", "advance-started",
    "core-advance-started", "audio-output", "audio-submitted",
    "advance-completed", "frame-output", "invalidation-scheduled",
    "render-started", "render-completed",
}
EVENT_KEYS = {
    "event_seq", "event_type", "monotonic_ns", "guest_advance_id",
    "guest_frame_sequence", "host_callback_id",
}
FRAME_KEYS = {
    "artifact_id", "file", "boundary", "monotonic_ns", "guest_advance_id",
    "guest_frame_sequence", "host_callback_id", "width", "height",
    "pixel_format", "byte_length", "sha256",
}
CONTENT_KEYS = {"kind", "sha256", "byte_length"}
APP_KEYS = {"version", "build_revision"}
FRAME_SELECTION_KEYS = {"rule", "elapsed_seconds"}
EVENTS_DOCUMENT_KEYS = {"schema_version", "events", "frames", "capture_status"}

# Failure-bundle contract (manifest kind "failure"). The record is bounded and
# path-free; content identity is optional and digest-only.
MANIFEST_KINDS = {"capture", "failure"}
FAILURE_STAGES = {"content-read", "profile-rejection", "session-create"}
FAILURE_EVENT_TYPES = {
    "open-requested", "instance-created", "load-started", "load-finished",
    "load-accepted", "content-released", "open-failed",
}
FAILURE_EVENT_KEYS = {"event_seq", "event_type", "monotonic_ns"}
FAILURE_ERROR_KEYS = {"code", "underlying_code", "core_status"}
FAILURE_KEYS_REQUIRED = {
    "schema_version", "kind", "stage", "stage_description", "error", "profile",
    "app", "events",
}
FAILURE_KEYS_OPTIONAL = {"content", "core_message"}
FAILURE_SUMMARY_HEADER = "LibFuturo Diagnostics — Failure"
FAILURE_SUMMARY_STATUS = "Status: Complete"
FAILURE_SUMMARY_NOTICE = (
    "This is in-app failure evidence; it is not a crash report."
)
MAX_FAILURE_EVENT_COUNT = 32
MAX_FAILURE_MESSAGE_BYTES = 512

_SHA256 = re.compile(r"^[0-9a-f]{64}$")
# A bare lowercase 64-hex token in free text is a SHA-256 digest (the content
# digest and every frame digest). Its hex digits can contain a maximal run of
# twelve decimal digits, which would otherwise trip the machine-identifier
# regex below; mask digest-shaped tokens before scanning for identifiers.
_SHA256_TOKEN = re.compile(r"\b[0-9a-fA-F]{64}\b")
# Core build ids carry a full git commit id, which can contain a 12-digit run.
_GIT_COMMIT_TOKEN = re.compile(r"\b[0-9a-f]{40}\b")
# An event's absolute CLOCK_MONOTONIC timestamp is a plain integer that grows
# into twelve digits after about 100 s of host uptime, and the writer records it
# verbatim under `monotonic_ns` in events.json, failure.json, report.json, and
# the events.jsonl sidecar. That is timing data, not a machine identifier; mask
# the structured field value before scanning so a freshly booted host is not
# rejected.
_MONOTONIC_NS_TOKEN = re.compile(r'("monotonic_ns"\s*:\s*)\d+')
_FRAME_FILE = re.compile(r"^frames/(core|app)-frame-(0[1-3])\.png$")
_ISO8601 = re.compile(
    r"^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:[+-]\d{2}:\d{2}|Z)$"
)
# Adapted from the replay diagnostic log redaction set. ROM/save are handled by
# the raw-content sentinel and binary checks because the fixed privacy line
# legitimately uses those words.
_SENSITIVE = re.compile(
    r"(?i)\b(?:password|passwd|token|secret|credential|authorization|bearer|"
    r"cookie|api[_-]?key|private[_-]?key|hostname|serial(?:[_-]?number)?|"
    r"mac[ _-]?address|machine[ _-]?id|device[ _-]?id|username|"
    r"account[ _-]?id)\b"
)
_ABSOLUTE_PATH = re.compile(
    r"(?<![A-Za-z0-9_\[\]])\/(?:[A-Za-z0-9._ -]+\/)+[A-Za-z0-9._ -]+"
)
_HOME_PATH = re.compile(r"(?<![A-Za-z0-9_])~(?:/|\\)")
_ANSI = re.compile(r"\x1b(?:\[[0-?]*[ -/]*[@-~]|\][^\x07]*(?:\x07|\x1b\\))")
_PRIVATE_IDENTIFIER = re.compile(
    r"(?i)(?<!\d)\d{12}(?!\d)|\b[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}\b|"
    r"\b(?:\d{1,3}\.){3}\d{1,3}\b|\b(?:[0-9a-f]{2}:){5}[0-9a-f]{2}\b"
)
_RAW_CONTENT_SENTINELS = (b"NES\x1a",)
_PNG_SIGNATURE = b"\x89PNG\r\n\x1a\n"
_TRUSTED_SUMMARY_LINES = frozenset(
    {SUMMARY_PRIVACY, SUMMARY_SHARE, SUMMARY_NO_EVENTS, SUMMARY_NO_FRAMES}
)
_TRUSTED_FAILURE_LINES = frozenset({SUMMARY_PRIVACY, FAILURE_SUMMARY_NOTICE})
_TRUSTED_REPORT_LINES = frozenset({REPORT_PRIVACY, REPORT_SHARE})


def _is_int(value: Any) -> bool:
    return isinstance(value, int) and not isinstance(value, bool)


def _is_number(value: Any) -> bool:
    return _is_int(value) or (isinstance(value, float) and value == value
                              and value not in (float("inf"), float("-inf")))


def _sha256(value: Any) -> bool:
    return isinstance(value, str) and _SHA256.fullmatch(value) is not None


def _bounded_identity(value: Any, maximum: int) -> bool:
    return (
        isinstance(value, str)
        and 0 < len(value) <= maximum
        and "/" not in value
        and "\\" not in value
        and "\n" not in value
        and "\r" not in value
        and all(ord(character) >= 32 for character in value)
    )


def _unique_object(pairs: list[tuple[str, Any]]) -> dict[str, Any]:
    value: dict[str, Any] = {}
    for key, item in pairs:
        if key in value:
            raise ValueError("duplicate-json-key")
        value[key] = item
    return value


def _reject_constant(token: str) -> Any:
    raise ValueError("non-finite-number")


def _load_json(content: bytes, reason: str) -> Any:
    try:
        text = content.decode("utf-8")
        return json.loads(
            text,
            object_pairs_hook=_unique_object,
            parse_constant=_reject_constant,
        )
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise ValueError(reason) from error


def _read_private_regular_file(path: Path, maximum: int, reason: str) -> bytes:
    flags = os.O_RDONLY | getattr(os, "O_NOFOLLOW", 0) | getattr(os, "O_CLOEXEC", 0)
    descriptor = os.open(path, flags)
    try:
        info = os.fstat(descriptor)
        if (
            not stat.S_ISREG(info.st_mode)
            or info.st_uid != os.getuid()
            or info.st_mode & 0o077
            or info.st_size > maximum
        ):
            raise ValueError(reason)
        chunks: list[bytes] = []
        remaining = maximum + 1
        while remaining:
            block = os.read(descriptor, min(remaining, 65536))
            if not block:
                break
            chunks.append(block)
            remaining -= len(block)
        data = b"".join(chunks)
        if len(data) > maximum:
            raise ValueError(reason)
        return data
    finally:
        os.close(descriptor)


def _png_dimensions(data: bytes) -> tuple[int, int]:
    """Reopen a metadata-free 8-bit RGBA PNG and return its dimensions."""
    if len(data) < 45 or not data.startswith(_PNG_SIGNATURE):
        raise ValueError("frame-png-signature")
    offset = len(_PNG_SIGNATURE)
    width = height = 0
    saw_image_data = False
    saw_end = False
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
            if not width or saw_end:
                raise ValueError("frame-png-order")
            saw_image_data = True
            compressed.extend(chunk_data)
        elif chunk_type == b"IEND":
            if length != 0 or not saw_image_data or end != len(data):
                raise ValueError("frame-png-iend")
            saw_end = True
        else:
            raise ValueError("frame-png-metadata-or-unsupported-chunk")
        offset = end
    if not saw_end:
        raise ValueError("frame-png-missing-iend")
    expected = (width * 4 + 1) * height
    try:
        decoder = zlib.decompressobj()
        decoded = decoder.decompress(compressed, expected + 1)
    except zlib.error as error:
        raise ValueError("frame-png-image-data") from error
    if (len(decoded) != expected or decoder.unconsumed_tail
            or not decoder.eof or decoder.unused_data):
        raise ValueError("frame-png-image-extent")
    return width, height


def _root_entries(root: Path) -> dict[str, os.stat_result]:
    info = os.lstat(root)
    if (not stat.S_ISDIR(info.st_mode) or info.st_uid != os.getuid()
            or info.st_mode & 0o077):
        raise ValueError("bundle-directory-not-private")
    entries: dict[str, os.stat_result] = {}
    for item in root.iterdir():
        if item.name.startswith("."):
            raise ValueError("bundle-hidden-entry")
        item_info = os.lstat(item)
        if stat.S_ISLNK(item_info.st_mode):
            raise ValueError("bundle-symlink")
        if item.name == "frames":
            if (not stat.S_ISDIR(item_info.st_mode)
                    or item_info.st_uid != os.getuid()
                    or item_info.st_mode & 0o077):
                raise ValueError("bundle-frames-directory-not-private")
        elif not stat.S_ISREG(item_info.st_mode):
            raise ValueError("bundle-entry-not-regular")
        else:
            if item_info.st_uid != os.getuid() or item_info.st_mode & 0o077:
                raise ValueError("bundle-entry-not-private")
        entries[item.name] = item_info
    unknown = set(entries) - UNIVERSAL_FILES
    if unknown:
        raise ValueError("bundle-unexpected-entry")
    return entries


def _validate_manifest_base(manifest: Any) -> dict[str, Any]:
    if not isinstance(manifest, dict):
        raise ValueError("manifest-fields")
    if "kind" not in manifest:
        raise ValueError("manifest-kind")
    allowed = {
        "schema_version", "kind", "status", "started", "ended", "duration",
        "app", "profile", "content", "events", "frames", "limit",
        "frame_selection", "report_schema",
    }
    required = allowed - {"limit", "frame_selection", "content",
                          "report_schema"}
    if not required <= set(manifest) or set(manifest) - allowed:
        raise ValueError("manifest-fields")
    kind = manifest["kind"]
    if kind not in MANIFEST_KINDS:
        raise ValueError("manifest-kind")
    if kind == "capture" and "content" not in manifest:
        raise ValueError("manifest-content")
    if (not _is_int(manifest["schema_version"])
            or manifest["schema_version"] != MANIFEST_SCHEMA_VERSION):
        raise ValueError("manifest-version")
    if "report_schema" in manifest and (
            not _is_int(manifest["report_schema"])
            or manifest["report_schema"] != REPORT_SCHEMA_VERSION):
        raise ValueError("manifest-report-schema")
    status = manifest["status"]
    if kind == "failure":
        if status != "complete":
            raise ValueError("manifest-status")
    elif status not in COMPLETE_STATUSES | INTERRUPTED_STATUSES:
        raise ValueError("manifest-status")
    if not isinstance(manifest["started"], str) or not _ISO8601.match(
            manifest["started"]):
        raise ValueError("manifest-started")
    ended = manifest["ended"]
    if status in INTERRUPTED_STATUSES:
        if ended != "unknown":
            raise ValueError("manifest-ended")
    elif not isinstance(ended, str) or not _ISO8601.match(ended):
        raise ValueError("manifest-ended")
    duration = manifest["duration"]
    if (not _is_number(duration) or duration < 0
            or duration > MAX_DURATION_SECONDS):
        raise ValueError("manifest-duration")
    app = manifest["app"]
    if (not isinstance(app, dict) or set(app) != APP_KEYS
            or not _bounded_identity(app["version"], 128)
            or not _bounded_identity(app["build_revision"], 128)):
        raise ValueError("manifest-app")
    if not _bounded_identity(manifest["profile"], 256):
        raise ValueError("manifest-profile")
    if "content" in manifest:
        content = manifest["content"]
        if (not isinstance(content, dict) or set(content) != CONTENT_KEYS
                or not _bounded_identity(content["kind"], 64)
                or not _sha256(content["sha256"])
                or not _is_int(content["byte_length"])
                or not 0 < content["byte_length"] <= 64 * 1024 * 1024):
            raise ValueError("manifest-content")
    for name in ("events", "frames"):
        if not _is_int(manifest[name]) or manifest[name] < 0:
            raise ValueError("manifest-counts")
    if kind == "failure":
        if "limit" in manifest or "frame_selection" in manifest:
            raise ValueError("manifest-fields")
    else:
        if "limit" in manifest:
            if status != "stopped-at-limit" or manifest["limit"] not in LIMIT_NAMES:
                raise ValueError("manifest-limit")
        elif status == "stopped-at-limit":
            raise ValueError("manifest-limit-missing")
        if status in INTERRUPTED_STATUSES and "frame_selection" in manifest:
            raise ValueError("manifest-frame-selection-unexpected")
    return manifest


def _validate_event_records(events: Any) -> None:
    if not isinstance(events, list) or len(events) > MAX_EVENT_COUNT:
        raise ValueError("event-count")
    # The eight ordered lifecycle types mirror replay_evidence.py: each may
    # occur at most once per guest advance. A second frame-output for the same
    # advance (the pre-fix presentation-handler duplicate) is rejected here.
    lifecycle_types = {
        "advance-started", "input-received", "input-sampled",
        "core-advance-started", "audio-output", "audio-submitted",
        "advance-completed", "frame-output",
    }
    seen_lifecycle: set[tuple[int, str]] = set()
    previous_time = 0
    previous_seq = 0
    for event in events:
        if not isinstance(event, dict) or set(event) != EVENT_KEYS:
            raise ValueError("event-fields")
        if (not _is_int(event["event_seq"]) or event["event_seq"] <= 0
                or not _is_int(event["monotonic_ns"])
                or event["monotonic_ns"] <= 0
                or event["event_type"] not in EVENT_TYPES):
            raise ValueError("event-record")
        # File order must agree with sequence order and non-decreasing time.
        if event["event_seq"] <= previous_seq:
            raise ValueError("event-sequence")
        if event["monotonic_ns"] < previous_time:
            raise ValueError("event-time-order")
        previous_seq = event["event_seq"]
        previous_time = event["monotonic_ns"]
        for name in ("guest_advance_id", "guest_frame_sequence",
                     "host_callback_id"):
            value = event[name]
            if value is not None and (not _is_int(value) or value <= 0):
                raise ValueError("event-" + name)
        # Pinned Phase 14 derivation (Plan 15-01): audio events set
        # guest_frame_sequence equal to guest_advance_id; audio-submitted and
        # invalidation-scheduled carry a host callback id; invalidation-
        # scheduled uses the same frame sequence for both ids; and the
        # render-started/render-completed pair carries a non-null host
        # callback id with the same guest identity on both events.
        event_type = event["event_type"]
        advance = event["guest_advance_id"]
        frame_sequence = event["guest_frame_sequence"]
        callback = event["host_callback_id"]
        if event_type in {"audio-output", "audio-submitted"}:
            if advance is None or frame_sequence != advance:
                raise ValueError("event-audio-frame-sequence")
        if event_type in {"render-started", "render-completed"}:
            if advance is None or frame_sequence != advance or callback is None:
                raise ValueError("event-render-identity")
        if event_type in {"audio-submitted", "invalidation-scheduled"}:
            if callback is None:
                raise ValueError("event-host-callback-id")
        if (event_type == "invalidation-scheduled"
                and frame_sequence is not None
                and advance != frame_sequence):
            raise ValueError("event-invalidation-frame-sequence")
        if event_type in lifecycle_types and advance is not None:
            key = (advance, event_type)
            if key in seen_lifecycle:
                raise ValueError("event-lifecycle-duplicate")
            seen_lifecycle.add(key)


def _validate_frame_record_shapes(frames: Any) -> list[dict[str, Any]]:
    if not isinstance(frames, list) or len(frames) > MAX_FRAME_PAIRS * 2:
        raise ValueError("frame-count")
    seen: set[tuple[str, str]] = set()
    checkpoints: set[str] = set()
    records: list[dict[str, Any]] = []
    for frame in frames:
        if not isinstance(frame, dict) or set(frame) != FRAME_KEYS:
            raise ValueError("frame-fields")
        boundary = frame["boundary"]
        if boundary not in ("core", "app"):
            raise ValueError("frame-boundary")
        name = frame["file"]
        match = _FRAME_FILE.fullmatch(name) if isinstance(name, str) else None
        if match is None or match.group(1) != boundary:
            raise ValueError("frame-file")
        checkpoint = match.group(2)
        if frame["artifact_id"] != f"{boundary}-{checkpoint}":
            raise ValueError("frame-artifact-id")
        if (not _is_int(frame["monotonic_ns"]) or frame["monotonic_ns"] <= 0
                or not _is_int(frame["guest_advance_id"])
                or frame["guest_advance_id"] <= 0
                or frame["guest_frame_sequence"] != frame["guest_advance_id"]
                or frame["pixel_format"] != "rgba8"
                or not _is_int(frame["width"]) or not _is_int(frame["height"])
                or not 1 <= frame["width"] <= MAX_IMAGE_DIMENSION
                or not 1 <= frame["height"] <= MAX_IMAGE_DIMENSION
                or not _is_int(frame["byte_length"])
                or not 45 <= frame["byte_length"] <= MAX_IMAGE_BYTES
                or not _sha256(frame["sha256"])):
            raise ValueError("frame-metadata")
        callback = frame["host_callback_id"]
        if boundary == "app":
            # The app frame must carry the positive host callback id shared
            # with its render-started/render-completed pair.
            if not _is_int(callback) or callback <= 0:
                raise ValueError("frame-app-callback")
        elif callback is not None and (not _is_int(callback) or callback <= 0):
            raise ValueError("frame-host-callback")
        key = (boundary, checkpoint)
        if key in seen:
            raise ValueError("frame-duplicate")
        seen.add(key)
        checkpoints.add(checkpoint)
        records.append(frame)
    if len(checkpoints) > MAX_FRAME_PAIRS:
        raise ValueError("frame-pair-count")
    return records


def _validate_frame_event_links(events: list[dict[str, Any]],
                                frames: list[dict[str, Any]]) -> None:
    """Each app frame must match a render-completed event exactly.

    Phase 14 links an app frame to its render-completed event by
    (guest_advance_id, guest_frame_sequence, host_callback_id, monotonic_ns).
    The diagnostics writer shares one timestamp and callback id across both.
    """
    completed = {
        (event["guest_advance_id"], event["guest_frame_sequence"],
         event["host_callback_id"], event["monotonic_ns"])
        for event in events
        if event["event_type"] == "render-completed"
    }
    for frame in frames:
        if frame["boundary"] != "app":
            continue
        key = (frame["guest_advance_id"], frame["guest_frame_sequence"],
               frame["host_callback_id"], frame["monotonic_ns"])
        if key not in completed:
            raise ValueError("frame-event-link")


def _verify_frame_files(root: Path, records: list[dict[str, Any]]) -> int:
    frames_root = root / "frames"
    expected = {record["file"] for record in records}
    actual = {f"frames/{item.name}" for item in frames_root.iterdir()}
    if expected != actual:
        raise ValueError("frame-file-set")
    total = 0
    for record in records:
        path = root / record["file"]
        data = _read_private_regular_file(path, MAX_IMAGE_BYTES, "frame-file")
        if (len(data) != record["byte_length"]
                or hashlib.sha256(data).hexdigest() != record["sha256"]):
            raise ValueError("frame-file-integrity")
        if _png_dimensions(data) != (record["width"], record["height"]):
            raise ValueError("frame-file-dimensions")
        total += len(data)
    return total


def _verify_interrupted_frames(root: Path) -> int:
    frames_root = root / "frames"
    total = 0
    for item in frames_root.iterdir():
        if _FRAME_FILE.fullmatch(f"frames/{item.name}") is None:
            raise ValueError("frame-file")
        data = _read_private_regular_file(item, MAX_IMAGE_BYTES, "frame-file")
        _png_dimensions(data)
        total += len(data)
    return total


def _validate_frame_selection(manifest: dict[str, Any],
                              records: list[dict[str, Any]]) -> None:
    selection = manifest.get("frame_selection")
    if not records:
        if selection is not None:
            raise ValueError("frame-selection-unexpected")
        return
    if not isinstance(selection, dict) or set(selection) != FRAME_SELECTION_KEYS:
        raise ValueError("frame-selection-fields")
    if selection["rule"] != FRAME_SELECTION_RULE:
        raise ValueError("frame-selection-rule")
    elapsed = selection["elapsed_seconds"]
    checkpoints = {record["file"].rsplit("-", 1)[1][:2] for record in records}
    if not isinstance(elapsed, list) or len(elapsed) != len(checkpoints):
        raise ValueError("frame-selection-elapsed")
    previous = -1.0
    for value in elapsed:
        if (not _is_number(value) or value < 0
                or value > MAX_DURATION_SECONDS or value < previous):
            raise ValueError("frame-selection-elapsed")
        previous = float(value)


def _validate_summary(text: str, manifest: dict[str, Any],
                      event_count: int, frame_count: int) -> None:
    lines = text.splitlines()
    index = 0

    def take(expected: str, reason: str) -> None:
        nonlocal index
        physical = _wrap_line(expected)
        if lines[index:index + len(physical)] != physical:
            raise ValueError(reason)
        index += len(physical)

    take(SUMMARY_HEADER, "summary-header")
    status = manifest["status"]
    if status == "stopped-at-limit":
        take(SUMMARY_STATUS_STOPPED, "summary-status")
        take(f"Limit: {manifest['limit']} reached", "summary-limit")
    else:
        take(SUMMARY_STATUS_COMPLETE, "summary-status")
    take(f"Started: {manifest['started']}", "summary-started")
    take(f"Ended: {manifest['ended']}", "summary-ended")
    take(f"Duration: {int(manifest['duration'])}s", "summary-duration")
    app = manifest["app"]
    take(f"App: LibFuturo {app['version']} ({app['build_revision']})",
         "summary-app")
    take(f"Profile: {manifest['profile']}", "summary-profile")
    take(f"Content: user-selected file · SHA-256 "
         f"{manifest['content']['sha256']}", "summary-content")
    take(f"Events: {event_count}", "summary-events")
    take(f"Frames: {frame_count} (core-output, app-rendered)", "summary-frames")
    if event_count == 0:
        take(SUMMARY_NO_EVENTS, "summary-empty-events")
    if frame_count == 0:
        take(SUMMARY_NO_FRAMES, "summary-empty-frames")
    take(SUMMARY_PRIVACY, "summary-privacy")
    take(SUMMARY_SHARE, "summary-share")
    if index != len(lines):
        raise ValueError("summary-unexpected-line")


def _format_us(microseconds: int) -> str:
    return "%d.%03d" % (microseconds // 1000, microseconds % 1000)


def _metric_from_samples(samples: list[int]) -> dict[str, Any]:
    count = len(samples)
    if count == 0:
        return {"mean_ms": None, "p95_ms": None, "max_ms": None,
                "sample_count": 0}
    ordered = sorted(samples)
    total = sum(ordered)
    mean_us = (total + 500 * count) // (1000 * count)
    max_us = (ordered[-1] + 500) // 1000
    rank = (95 * count + 99) // 100
    index = rank - 1 if rank >= 1 else 0
    if index >= count:
        index = count - 1
    p95_us = (ordered[index] + 500) // 1000
    return {
        "mean_ms": _format_us(mean_us),
        "p95_ms": _format_us(p95_us),
        "max_ms": _format_us(max_us),
        "sample_count": count,
    }


def compute_timing(events: list[dict[str, Any]]) -> dict[str, Any]:
    """Recompute the report timing summary from the bundle's own events.

    Mirrors LFHostDiagnostics' pairing rules and integer-microsecond statistics
    so a writer bug or a tampered report cannot pass.
    """
    frame_total = 0
    frame_intervals: list[int] = []
    advance_durations: list[int] = []
    render_latencies: list[int] = []
    input_delays: list[int] = []
    last_frame: int | None = None
    advance_started: dict[int, int] = {}
    render_started: dict[int, dict[int, int]] = {}
    pending_input: int | None = None
    submitted: set[int] = set()
    output_advances: list[int] = []

    def positive(value: Any) -> int | None:
        return value if _is_int(value) and value > 0 else None

    for event in events:
        event_type = event.get("event_type")
        monotonic = event.get("monotonic_ns")
        if not _is_int(monotonic):
            continue
        advance = positive(event.get("guest_advance_id"))
        callback = positive(event.get("host_callback_id"))
        if event_type == "frame-output":
            frame_total += 1
            if last_frame is not None and monotonic > last_frame:
                frame_intervals.append(monotonic - last_frame)
            last_frame = monotonic
        elif event_type == "advance-started":
            if advance is not None:
                advance_started[advance] = monotonic
        elif event_type == "advance-completed":
            start = advance_started.get(advance) if advance is not None else None
            if start is not None and monotonic >= start:
                advance_durations.append(monotonic - start)
        elif event_type == "render-started":
            if advance is not None and callback is not None:
                render_started.setdefault(advance, {})[callback] = monotonic
        elif event_type == "render-completed":
            if advance is not None and callback is not None:
                start = render_started.get(advance, {}).get(callback)
                if start is not None and monotonic >= start:
                    render_latencies.append(monotonic - start)
        elif event_type == "input-received":
            pending_input = monotonic
        elif event_type == "input-sampled":
            if pending_input is not None and monotonic >= pending_input:
                input_delays.append(monotonic - pending_input)
                pending_input = None
        elif event_type == "audio-submitted":
            if advance is not None:
                submitted.add(advance)
        elif event_type == "audio-output":
            if advance is not None:
                output_advances.append(advance)

    dropped = sum(1 for advance in output_advances if advance not in submitted)
    return {
        "units": "milliseconds",
        "boundary": REPORT_BOUNDARY,
        "frame_total": frame_total,
        "frame_interval": _metric_from_samples(frame_intervals),
        "advance_duration": _metric_from_samples(advance_durations),
        "render_latency": _metric_from_samples(render_latencies),
        "input_to_sample_delay": _metric_from_samples(input_delays),
        "dropped_audio_intervals": dropped,
    }


def _validate_metric(metric: Any) -> None:
    if not isinstance(metric, dict) or set(metric) != REPORT_METRIC_KEYS:
        raise ValueError("report-metric-fields")
    count = metric["sample_count"]
    if not _is_int(count) or count < 0:
        raise ValueError("report-metric-count")
    for field in ("mean_ms", "p95_ms", "max_ms"):
        value = metric[field]
        if count == 0:
            if value is not None:
                raise ValueError("report-metric-null")
        else:
            if not isinstance(value, str) or _METRIC_STRING.fullmatch(
                    value) is None:
                raise ValueError("report-metric-value")


def _validate_metric_ordering(metric: dict[str, Any]) -> None:
    """Check the statistic invariants the writer guarantees.

    ``max_ms`` is the largest sample rounded to milliseconds, so it is never
    below ``mean_ms`` or ``p95_ms``. ``mean_ms`` may exceed ``p95_ms`` for a
    distribution whose top 5 percent is far above the rest (nearest-rank p95),
    so that ordering is not required.
    """
    if metric["sample_count"] == 0:
        return
    mean = float(metric["mean_ms"])
    p95 = float(metric["p95_ms"])
    maximum = float(metric["max_ms"])
    if maximum < p95 or maximum < mean:
        raise ValueError("report-timing-mismatch")


def _metric_line(prefix: str, metric: dict[str, Any]) -> str:
    if metric["sample_count"] == 0:
        return "%s: no samples" % prefix
    return "%s: mean %s ms · p95 %s ms · max %s ms (%d samples)" % (
        prefix, metric["mean_ms"], metric["p95_ms"], metric["max_ms"],
        metric["sample_count"])


def _expected_report_text(report: dict[str, Any]) -> str:
    lines = [REPORT_HEADER]
    lines.append("Kind: %s" % report["kind"])
    lines.append("Status: Stopped at limit"
                 if report["status"] == "stopped-at-limit"
                 else "Status: Complete")
    lines.append("Generated: %s" % report["generated"])
    app = report["app"]
    lines.append("App: LibFuturo %s (%s)"
                 % (app["version"], app["build_revision"]))
    lines.append("Profile: %s" % report["profile"])
    content = report.get("content")
    if content is not None:
        lines.append("Content: %s file · SHA-256 %s · %d bytes"
                     % (content["kind"], content["sha256"],
                        content["byte_length"]))
    failure = report.get("failure")
    if failure is not None:
        lines.append("Stage: %s" % failure["stage"])
        error = failure["error"]
        error_line = "Error: session code %d" % error["code"]
        if "underlying_code" in error:
            error_line += " (underlying %d)" % error["underlying_code"]
        if "core_status" in error:
            error_line += " (core status %d)" % error["core_status"]
        lines.append(error_line)
        if "core_message" in failure:
            lines.append("Message: %s" % failure["core_message"])
    timing = report["timing"]
    lines.append(REPORT_TIMING_HEADER)
    lines.append("Frames: %d" % timing["frame_total"])
    for prefix, key in REPORT_METRIC_FIELDS:
        lines.append(_metric_line(prefix, timing[key]))
    lines.append("Dropped audio intervals: %d"
                 % timing["dropped_audio_intervals"])
    lines.append(REPORT_INPUT_NOTE)
    events = report["events"]
    lines.append("Recent events (last %d):" % len(events))
    if not events:
        lines.append("No events were recorded.")
    else:
        first_ns = events[0]["monotonic_ns"]
        for event in events:
            ns = event["monotonic_ns"]
            delta_us = (ns - first_ns + 500) // 1000 if ns > first_ns else 0
            lines.append("#%d %s +%s ms (since the first included event)"
                         % (event["event_seq"], event["event_type"],
                            _format_us(delta_us)))
    lines.append(REPORT_PRIVACY)
    lines.append(REPORT_SHARE)
    physical: list[str] = []
    for line in lines:
        physical.extend(_wrap_line(line))
    return "\n".join(physical) + "\n"


def _validate_report_document(report: Any, manifest: dict[str, Any],
                              events: list[dict[str, Any]],
                              failure: dict[str, Any] | None = None) -> None:
    if not isinstance(report, dict):
        raise ValueError("report-fields")
    allowed = REPORT_KEYS_REQUIRED | REPORT_KEYS_OPTIONAL
    if not REPORT_KEYS_REQUIRED <= set(report) or set(report) - allowed:
        raise ValueError("report-fields")
    if (not _is_int(report["report_schema"])
            or report["report_schema"] != REPORT_SCHEMA_VERSION):
        raise ValueError("report-schema")
    if report["kind"] != manifest["kind"]:
        raise ValueError("report-kind")
    if report["status"] != manifest["status"]:
        raise ValueError("report-status")
    if report["generated"] != manifest["ended"]:
        raise ValueError("report-generated")
    if report["app"] != manifest["app"]:
        raise ValueError("report-app")
    if report["profile"] != manifest["profile"]:
        raise ValueError("report-profile")

    manifest_content = manifest.get("content")
    report_content = report.get("content")
    if (manifest_content is None) != (report_content is None):
        raise ValueError("report-content")
    if manifest_content is not None and manifest_content != report_content:
        raise ValueError("report-content")

    if failure is not None:
        report_failure = report.get("failure")
        if not isinstance(report_failure, dict):
            raise ValueError("report-failure")
        if report_failure.get("stage") != failure.get("stage"):
            raise ValueError("report-failure")
        if report_failure.get("stage_description") != failure.get(
                "stage_description"):
            raise ValueError("report-failure")
        if report_failure.get("error") != failure.get("error"):
            raise ValueError("report-failure")
        if report_failure.get("core_message") != failure.get("core_message"):
            raise ValueError("report-failure")
    elif "failure" in report:
        raise ValueError("report-failure")

    bounds = report["bounds"]
    if not isinstance(bounds, dict) or set(bounds) != REPORT_BOUNDS_KEYS:
        raise ValueError("report-bounds")
    recorded = manifest["events"]
    included = min(recorded, MAX_REPORT_EVENTS)
    expected_bounds = {
        "duration_seconds": int(manifest["duration"]),
        "max_duration_seconds": MAX_DURATION_SECONDS,
        "events_recorded": recorded,
        "events_included": included,
        "max_events": MAX_REPORT_EVENTS,
        "frames_recorded": manifest["frames"],
        "max_frames": MAX_REPORT_FRAMES,
    }
    for key, value in expected_bounds.items():
        if not _is_int(bounds[key]) or bounds[key] != value:
            raise ValueError("report-bounds")

    timing = report["timing"]
    if not isinstance(timing, dict) or set(timing) != REPORT_TIMING_KEYS:
        raise ValueError("report-timing")
    if timing["units"] != "milliseconds" or timing["boundary"] != REPORT_BOUNDARY:
        raise ValueError("report-timing")
    if not _is_int(timing["frame_total"]) or timing["frame_total"] < 0:
        raise ValueError("report-timing")
    for _, key in REPORT_METRIC_FIELDS:
        _validate_metric(timing[key])
    if (not _is_int(timing["dropped_audio_intervals"])
            or timing["dropped_audio_intervals"] < 0):
        raise ValueError("report-timing")

    expected_timing = compute_timing(events)
    if timing != expected_timing:
        raise ValueError("report-timing-mismatch")

    expected_tail = events[-MAX_REPORT_EVENTS:] if len(events) > MAX_REPORT_EVENTS \
        else list(events)
    if report["events"] != expected_tail:
        raise ValueError("report-events")


def _validate_report_text(text: str, report: dict[str, Any]) -> None:
    if text != _expected_report_text(report):
        raise ValueError("report-text")


# Standalone saved-pair contract. A save destination holds report.txt and
# report.json directly (no manifest, summary, or bundle markers). Unrelated
# files the user already had in the folder are allowed; any additional report
# artifact, hidden staging/backup entry, or bundle marker is rejected.
SAVED_PAIR_FILES = {"report.txt", "report.json"}
SAVED_BUNDLE_ARTIFACTS = {
    "manifest.json", "summary.txt", "events.json", "events.jsonl",
    "INCOMPLETE", "failure.json", "frames",
}
SAVED_REPORT_STATUSES = COMPLETE_STATUSES | {"complete"}
SAVED_FAILURE_KEYS = {
    "stage", "stage_description", "error", "core_message",
}


def _validate_report_tail_events(events: Any) -> list[dict[str, Any]]:
    """Validate the report's included event tail without requiring global
    sequence continuity: the saved report carries only the last N events, so
    the first event_seq may be greater than one."""
    if not isinstance(events, list) or len(events) > MAX_REPORT_EVENTS:
        raise ValueError("report-events")
    previous_time = 0
    previous_seq = 0
    for event in events:
        if not isinstance(event, dict) or set(event) != EVENT_KEYS:
            raise ValueError("event-fields")
        if (not _is_int(event["event_seq"]) or event["event_seq"] <= 0
                or not _is_int(event["monotonic_ns"])
                or event["monotonic_ns"] <= 0
                or event["event_type"] not in EVENT_TYPES):
            raise ValueError("event-record")
        if event["event_seq"] <= previous_seq:
            raise ValueError("event-sequence")
        if event["monotonic_ns"] < previous_time:
            raise ValueError("event-time-order")
        previous_seq = event["event_seq"]
        previous_time = event["monotonic_ns"]
        for name in ("guest_advance_id", "guest_frame_sequence",
                     "host_callback_id"):
            value = event[name]
            if value is not None and (not _is_int(value) or value <= 0):
                raise ValueError("event-" + name)
        event_type = event["event_type"]
        advance = event["guest_advance_id"]
        frame_sequence = event["guest_frame_sequence"]
        callback = event["host_callback_id"]
        if event_type in {"audio-output", "audio-submitted"}:
            if advance is None or frame_sequence != advance:
                raise ValueError("event-audio-frame-sequence")
        if event_type in {"render-started", "render-completed"}:
            if advance is None or frame_sequence != advance or callback is None:
                raise ValueError("event-render-identity")
        if event_type in {"audio-submitted", "invalidation-scheduled"}:
            if callback is None:
                raise ValueError("event-host-callback-id")
        if (event_type == "invalidation-scheduled"
                and frame_sequence is not None
                and advance != frame_sequence):
            raise ValueError("event-invalidation-frame-sequence")
    return events


def _validate_standalone_failure(failure: Any) -> None:
    if not isinstance(failure, dict):
        raise ValueError("failure-fields")
    if "stage" not in failure or "error" not in failure:
        raise ValueError("failure-fields")
    # stage_description is required by the saved-failure schema; reading it
    # unconditionally below must not raise KeyError on malformed input.
    if "stage_description" not in failure:
        raise ValueError("failure-fields")
    if not set(failure) <= SAVED_FAILURE_KEYS:
        raise ValueError("failure-fields")
    if failure["stage"] not in FAILURE_STAGES:
        raise ValueError("failure-stage")
    if not _bounded_identity(failure["stage_description"], 256):
        raise ValueError("failure-stage-description")
    error = failure["error"]
    if not isinstance(error, dict) or not set(error) <= FAILURE_ERROR_KEYS:
        raise ValueError("failure-error")
    if not _is_int(error.get("code")) or error["code"] <= 0:
        raise ValueError("failure-error")
    for key in ("underlying_code", "core_status"):
        if key in error and (not _is_int(error[key]) or error[key] <= 0):
            raise ValueError("failure-error")
    if "core_message" in failure:
        message = failure["core_message"]
        if (not isinstance(message, str) or not message
                or len(message.encode("utf-8")) > MAX_FAILURE_MESSAGE_BYTES):
            raise ValueError("failure-message")


def _validate_standalone_report(report: Any) -> None:
    """Validate a report.json copied out of a bundle into a user folder."""
    if not isinstance(report, dict):
        raise ValueError("report-fields")
    allowed = REPORT_KEYS_REQUIRED | REPORT_KEYS_OPTIONAL
    if not REPORT_KEYS_REQUIRED <= set(report) or set(report) - allowed:
        raise ValueError("report-fields")
    if (not _is_int(report["report_schema"])
            or report["report_schema"] != REPORT_SCHEMA_VERSION):
        raise ValueError("report-schema")
    kind = report["kind"]
    if kind not in MANIFEST_KINDS:
        raise ValueError("report-kind")
    status = report["status"]
    if not isinstance(status, str) or status not in SAVED_REPORT_STATUSES:
        raise ValueError("report-status")
    if kind == "failure" and status != "complete":
        raise ValueError("report-status")
    if not isinstance(report["generated"], str) or not _ISO8601.match(
            report["generated"]):
        raise ValueError("report-generated")
    app = report["app"]
    if (not isinstance(app, dict) or set(app) != APP_KEYS
            or not _bounded_identity(app["version"], 128)
            or not _bounded_identity(app["build_revision"], 128)):
        raise ValueError("report-app")
    if not _bounded_identity(report["profile"], 256):
        raise ValueError("report-profile")
    if "content" in report:
        content = report["content"]
        if (not isinstance(content, dict) or set(content) != CONTENT_KEYS
                or not _bounded_identity(content["kind"], 64)
                or not _sha256(content["sha256"])
                or not _is_int(content["byte_length"])
                or not 0 < content["byte_length"] <= 64 * 1024 * 1024):
            raise ValueError("report-content")
    if "failure" in report:
        if kind != "failure":
            raise ValueError("report-failure")
        _validate_standalone_failure(report["failure"])
    elif kind == "failure":
        raise ValueError("report-failure")

    bounds = report["bounds"]
    if not isinstance(bounds, dict) or set(bounds) != REPORT_BOUNDS_KEYS:
        raise ValueError("report-bounds")
    for key in REPORT_BOUNDS_KEYS:
        if not _is_int(bounds[key]) or bounds[key] < 0:
            raise ValueError("report-bounds")
    if (bounds["max_duration_seconds"] != MAX_DURATION_SECONDS
            or bounds["max_events"] != MAX_REPORT_EVENTS
            or bounds["max_frames"] != MAX_REPORT_FRAMES):
        raise ValueError("report-bounds")
    if bounds["duration_seconds"] > MAX_DURATION_SECONDS:
        raise ValueError("report-bounds")
    if bounds["events_included"] > bounds["events_recorded"]:
        raise ValueError("report-bounds")
    if bounds["events_included"] > MAX_REPORT_EVENTS:
        raise ValueError("report-bounds")
    if bounds["frames_recorded"] > MAX_FRAME_PAIRS * 2:
        raise ValueError("report-bounds")

    timing = report["timing"]
    if not isinstance(timing, dict) or set(timing) != REPORT_TIMING_KEYS:
        raise ValueError("report-timing")
    if timing["units"] != "milliseconds" or timing["boundary"] != REPORT_BOUNDARY:
        raise ValueError("report-timing")
    if not _is_int(timing["frame_total"]) or timing["frame_total"] < 0:
        raise ValueError("report-timing")
    for _, key in REPORT_METRIC_FIELDS:
        _validate_metric(timing[key])
    if (not _is_int(timing["dropped_audio_intervals"])
            or timing["dropped_audio_intervals"] < 0):
        raise ValueError("report-timing")

    if kind == "failure":
        # A failure report carries the bounded failure-event shape (event_seq,
        # event_type, monotonic_ns), not the full capture-event shape.
        _validate_failure_event_records(report["events"])
        events = report["events"]
    else:
        events = _validate_report_tail_events(report["events"])
    if len(events) != bounds["events_included"]:
        raise ValueError("report-events")
    # The writer includes min(recorded, MAX_REPORT_EVENTS) events, so a saved
    # pair must carry exactly that many; an inconsistent pair could otherwise
    # masquerade as a truncated tail and bypass every event-derived check.
    if bounds["events_included"] != min(bounds["events_recorded"],
                                        MAX_REPORT_EVENTS):
        raise ValueError("report-bounds")
    if bounds["events_recorded"] == bounds["events_included"]:
        # Every recorded event is present, so the summary is reproducible
        # exactly.
        if timing != compute_timing(events):
            raise ValueError("report-timing-mismatch")
    else:
        # The writer summarises every recorded event, but a saved pair keeps
        # only the trailing MAX_REPORT_EVENTS events, so the excluded prefix is
        # not recoverable from the pair. Recompute over the included suffix and
        # bound the excluded prefix's contribution: each excluded event can add
        # at most one frame total, one sample per metric, or one dropped-audio
        # interval, and can remove at most one dropped-audio interval by
        # carrying the matching audio-submitted event before a retained
        # audio-output. The reported figure must lie in that sound interval;
        # anything outside is a tamper. Metric values are additionally checked
        # against the suffix: the full max cannot be below the suffix max, and
        # max_ms is the largest of the three reported values. The exact mean and
        # p95 of a truncated metric are inherently unverifiable from the pair
        # alone, because the excluded samples are not saved.
        tail_timing = compute_timing(events)
        excluded = bounds["events_recorded"] - bounds["events_included"]
        if not (tail_timing["frame_total"] <= timing["frame_total"]
                <= tail_timing["frame_total"] + excluded):
            raise ValueError("report-timing-mismatch")
        if not (max(0, tail_timing["dropped_audio_intervals"] - excluded)
                <= timing["dropped_audio_intervals"]
                <= tail_timing["dropped_audio_intervals"] + excluded):
            raise ValueError("report-timing-mismatch")
        for _, key in REPORT_METRIC_FIELDS:
            tail_metric = tail_timing[key]
            metric = timing[key]
            if not (tail_metric["sample_count"]
                    <= metric["sample_count"]
                    <= tail_metric["sample_count"] + excluded):
                raise ValueError("report-timing-mismatch")
            _validate_metric_ordering(metric)
            if (tail_metric["sample_count"] > 0
                    and float(metric["max_ms"])
                    < float(tail_metric["max_ms"])):
                raise ValueError("report-timing-mismatch")


def verify_saved_pair(directory: str | os.PathLike[str], *,
                      content_sentinel: str | None = None) -> dict[str, Any]:
    """Validate a standalone saved report pair and return bounded facts."""
    root = Path(directory)
    info = os.lstat(root)
    if stat.S_ISLNK(info.st_mode) or not stat.S_ISDIR(info.st_mode):
        raise ValueError("saved-directory")
    entries = set(os.listdir(root))
    missing = SAVED_PAIR_FILES - entries
    if missing:
        raise ValueError("saved-missing-report")
    for name in entries:
        if name.startswith("."):
            raise ValueError("saved-hidden-entry")
        if name in SAVED_BUNDLE_ARTIFACTS:
            raise ValueError("saved-extra-report-artifact")
        if name not in SAVED_PAIR_FILES and name.startswith("report"):
            raise ValueError("saved-extra-report-artifact")
    sentinels = _sentinel_tokens(content_sentinel)
    report_json = _read_private_regular_file(
        root / "report.json", MAX_REPORT_BYTES, "report-file")
    report_text_bytes = _read_private_regular_file(
        root / "report.txt", MAX_REPORT_BYTES, "report-file")
    _scan_raw("report.json", report_json, sentinels, False)
    _scan_raw("report.txt", report_text_bytes, sentinels, False)
    try:
        report_json_text = report_json.decode("utf-8")
        report_text = report_text_bytes.decode("utf-8")
    except UnicodeDecodeError as error:
        raise ValueError("privacy-binary-content") from error
    _scan_text(report_json_text, sentinels, _TRUSTED_REPORT_LINES)
    _scan_text(report_text, sentinels, _TRUSTED_REPORT_LINES)
    report = _load_json(report_json, "report-json")
    _validate_standalone_report(report)
    _validate_report_text(report_text, report)
    return {
        "status": report["status"],
        "kind": report["kind"],
        "events": len(report["events"]),
    }



def _sentinel_tokens(content_sentinel: str | None) -> set[str]:
    if content_sentinel is None:
        return set()
    if not isinstance(content_sentinel, str) or not content_sentinel:
        raise ValueError("content-sentinel")
    tokens = {content_sentinel, os.path.basename(content_sentinel)}
    tokens.discard("")
    return tokens


def _scan_names(names: set[str], sentinels: set[str]) -> None:
    for name in names:
        if any(ord(character) < 32 for character in name):
            raise ValueError("privacy-control-character")
        if any(token in name for token in sentinels):
            raise ValueError("privacy-content-sentinel")


def _scan_text(text: str, sentinels: set[str],
               skip_lines: frozenset[str] = frozenset()) -> None:
    for token in sentinels:
        if token in text:
            raise ValueError("privacy-content-sentinel")
    for line in text.splitlines():
        if line in skip_lines:
            continue
        if _ANSI.search(line):
            raise ValueError("privacy-ansi")
        if _HOME_PATH.search(line):
            raise ValueError("privacy-home-path")
        if _ABSOLUTE_PATH.search(line):
            raise ValueError("privacy-absolute-path")
        # Mask SHA-256 digests and structured monotonic timestamps before the
        # machine-identifier/mac/ipv4 regex so a 12-digit run inside a
        # legitimate digest or `monotonic_ns` value is not a false reject.
        masked = _SHA256_TOKEN.sub("<digest>", line)
        masked = _GIT_COMMIT_TOKEN.sub("<commit>", masked)
        masked = _MONOTONIC_NS_TOKEN.sub(r"\1<monotonic>", masked)
        if _PRIVATE_IDENTIFIER.search(masked):
            raise ValueError("privacy-machine-identifier")
        if _SENSITIVE.search(line):
            raise ValueError("privacy-credential")
        for character in line:
            if (ord(character) < 32 and character != "\t") or ord(character) == 127:
                raise ValueError("privacy-control-character")


def _scan_raw(name: str, data: bytes, sentinels: set[str],
              textual: bool) -> None:
    for token in sentinels:
        if token.encode("utf-8") in data:
            raise ValueError("privacy-content-sentinel")
    for raw in _RAW_CONTENT_SENTINELS:
        if raw in data:
            raise ValueError("privacy-raw-content")
    if textual:
        try:
            data.decode("utf-8")
        except UnicodeDecodeError as error:
            raise ValueError("privacy-binary-content") from error


def _validate_failure_event_records(events: Any) -> None:
    if not isinstance(events, list) or len(events) > MAX_FAILURE_EVENT_COUNT:
        raise ValueError("failure-event-count")
    previous_sequence = 0
    previous_time = 0
    for event in events:
        if not isinstance(event, dict) or set(event) != FAILURE_EVENT_KEYS:
            raise ValueError("failure-event-fields")
        if (not _is_int(event["event_seq"]) or event["event_seq"] <= 0
                or not _is_int(event["monotonic_ns"])
                or event["monotonic_ns"] <= 0
                or event["event_type"] not in FAILURE_EVENT_TYPES):
            raise ValueError("failure-event-record")
        if event["event_seq"] <= previous_sequence:
            raise ValueError("failure-event-sequence")
        if event["monotonic_ns"] < previous_time:
            raise ValueError("failure-event-time-order")
        previous_sequence = event["event_seq"]
        previous_time = event["monotonic_ns"]


def _validate_failure_document(failure: Any) -> dict[str, Any]:
    if not isinstance(failure, dict):
        raise ValueError("failure-fields")
    # Name the missing contract field explicitly so a caller sees whether the
    # stage or the error chain is absent.
    if "stage" not in failure:
        raise ValueError("failure-stage")
    if "error" not in failure or not isinstance(failure["error"], dict):
        raise ValueError("failure-error")
    allowed = FAILURE_KEYS_REQUIRED | FAILURE_KEYS_OPTIONAL
    if not FAILURE_KEYS_REQUIRED <= set(failure) or set(failure) - allowed:
        raise ValueError("failure-fields")
    if (not _is_int(failure["schema_version"])
            or failure["schema_version"] != MANIFEST_SCHEMA_VERSION):
        raise ValueError("failure-version")
    if failure["kind"] != "failure":
        raise ValueError("failure-kind")
    if failure["stage"] not in FAILURE_STAGES:
        raise ValueError("failure-stage")
    if not _bounded_identity(failure["stage_description"], 256):
        raise ValueError("failure-stage-description")
    error = failure["error"]
    if not set(error) <= FAILURE_ERROR_KEYS or "code" not in error:
        raise ValueError("failure-error")
    if not _is_int(error["code"]) or error["code"] <= 0:
        raise ValueError("failure-error")
    for key in ("underlying_code", "core_status"):
        if key in error and (not _is_int(error[key]) or error[key] <= 0):
            raise ValueError("failure-error")
    if not _bounded_identity(failure["profile"], 256):
        raise ValueError("failure-profile")
    app = failure["app"]
    if (not isinstance(app, dict) or set(app) != APP_KEYS
            or not _bounded_identity(app["version"], 128)
            or not _bounded_identity(app["build_revision"], 128)):
        raise ValueError("failure-app")
    if "content" in failure:
        content = failure["content"]
        if (not isinstance(content, dict) or set(content) != CONTENT_KEYS
                or not _bounded_identity(content["kind"], 64)
                or not _sha256(content["sha256"])
                or not _is_int(content["byte_length"])
                or not 0 < content["byte_length"] <= 64 * 1024 * 1024):
            raise ValueError("failure-content")
    if "core_message" in failure:
        message = failure["core_message"]
        if (not isinstance(message, str) or not message
                or len(message.encode("utf-8")) > MAX_FAILURE_MESSAGE_BYTES):
            raise ValueError("failure-message")
    _validate_failure_event_records(failure["events"])
    return failure


def _validate_failure_summary(text: str, manifest: dict[str, Any],
                              failure: dict[str, Any]) -> None:
    lines = text.splitlines()
    index = 0

    def take(expected: str, reason: str) -> None:
        nonlocal index
        physical = _wrap_line(expected)
        if lines[index:index + len(physical)] != physical:
            raise ValueError(reason)
        index += len(physical)

    take(FAILURE_SUMMARY_HEADER, "failure-summary-header")
    take(FAILURE_SUMMARY_STATUS, "failure-summary-status")
    take(f"Started: {manifest['started']}", "failure-summary-started")
    take(f"Ended: {manifest['ended']}", "failure-summary-ended")
    take(f"Duration: {int(manifest['duration'])}s", "failure-summary-duration")
    app = manifest["app"]
    take(f"App: LibFuturo {app['version']} ({app['build_revision']})",
         "failure-summary-app")
    take(f"Profile: {failure['profile']}", "failure-summary-profile")
    if "content" in failure:
        take(f"Content: user-selected file · SHA-256 "
             f"{failure['content']['sha256']}", "failure-summary-content")
    take(f"Stage: {failure['stage']}", "failure-summary-stage")
    error = failure["error"]
    error_line = f"Error: session code {error['code']}"
    if "underlying_code" in error:
        error_line += f" (underlying {error['underlying_code']})"
    if "core_status" in error:
        error_line += f" (core status {error['core_status']})"
    take(error_line, "failure-summary-error")
    count = len(failure["events"])
    take(f"Events: {count} (last {count} before the failure)",
         "failure-summary-events")
    if "core_message" in failure:
        take(f"Message: {failure['core_message']}", "failure-summary-message")
    take(SUMMARY_PRIVACY, "failure-summary-privacy")
    take(FAILURE_SUMMARY_NOTICE, "failure-summary-notice")
    if index != len(lines):
        raise ValueError("failure-summary-unexpected-line")


def _verify_report(root: Path, manifest: dict[str, Any],
                   events: list[dict[str, Any]], sentinels: set[str],
                   failure: dict[str, Any] | None = None) -> int:
    report_json = _read_private_regular_file(
        root / "report.json", MAX_REPORT_BYTES, "report-file")
    report_text_bytes = _read_private_regular_file(
        root / "report.txt", MAX_REPORT_BYTES, "report-file")
    # Scan the raw bytes first so a raw ROM/save sentinel reports
    # privacy-raw-content rather than a generic control-character rejection.
    _scan_raw("report.json", report_json, sentinels, False)
    _scan_raw("report.txt", report_text_bytes, sentinels, False)
    try:
        report_json_text = report_json.decode("utf-8")
        report_text = report_text_bytes.decode("utf-8")
    except UnicodeDecodeError as error:
        raise ValueError("privacy-binary-content") from error
    _scan_text(report_json_text, sentinels, _TRUSTED_REPORT_LINES)
    _scan_text(report_text, sentinels, _TRUSTED_REPORT_LINES)
    report = _load_json(report_json, "report-json")
    _validate_report_document(report, manifest, events, failure)
    _validate_report_text(report_text, report)
    return len(report_json) + len(report_text_bytes)


def _verify_failure_bundle(root: Path, entries: dict[str, os.stat_result],
                           manifest: dict[str, Any], sentinels: set[str],
                           total: int) -> dict[str, Any]:
    has_report = "report_schema" in manifest
    expected = set(FAILURE_FILES)
    if has_report:
        expected |= {"report.json", "report.txt"}
    if set(entries) != expected:
        raise ValueError("bundle-entry-allowlist")
    failure_text = _read_private_regular_file(
        root / "failure.json", MAX_EVENTS_BYTES, "failure-file"
    ).decode("utf-8")
    _scan_text(failure_text, sentinels)
    _scan_raw("failure.json", failure_text.encode("utf-8"), sentinels, False)
    failure = _load_json(failure_text.encode("utf-8"), "failure-json")
    _validate_failure_document(failure)
    manifest_content = manifest.get("content")
    failure_content = failure.get("content")
    if (manifest_content is None) != (failure_content is None):
        raise ValueError("failure-content")
    if manifest_content is not None and manifest_content != failure_content:
        raise ValueError("failure-content")
    if (manifest["events"] != len(failure["events"])
            or manifest["frames"] != 0):
        raise ValueError("manifest-counts-mismatch")
    summary_text = _read_private_regular_file(
        root / "summary.txt", MAX_EVENTS_BYTES, "summary-file"
    ).decode("utf-8")
    _scan_raw("summary.txt", summary_text.encode("utf-8"), sentinels, False)
    _scan_text(summary_text, sentinels, _TRUSTED_FAILURE_LINES)
    _validate_failure_summary(summary_text, manifest, failure)
    total += len(failure_text.encode("utf-8")) + len(
        summary_text.encode("utf-8"))
    if has_report:
        total += _verify_report(root, manifest, failure["events"], sentinels,
                                failure=failure)
    if total > MAX_BUNDLE_BYTES:
        raise ValueError("bundle-too-large")
    return {
        "status": manifest["status"],
        "complete": True,
        "events": len(failure["events"]),
        "frames": 0,
        "kind": "failure",
    }


def verify_bundle(root: str | os.PathLike[str], *,
                  content_sentinel: str | None = None) -> dict[str, Any]:
    """Validate one diagnostics bundle and return its bounded summary facts."""
    bundle = Path(root)
    entries = _root_entries(bundle)
    manifest = _validate_manifest_base(
        _load_json(_read_private_regular_file(
            bundle / "manifest.json", MAX_EVENTS_BYTES, "manifest-file"),
            "manifest-json")
    )
    status = manifest["status"]
    sentinels = _sentinel_tokens(content_sentinel)
    _scan_names(set(entries), sentinels)
    manifest_text = _read_private_regular_file(
        bundle / "manifest.json", MAX_EVENTS_BYTES, "manifest-file"
    ).decode("utf-8")
    _scan_text(manifest_text, sentinels)
    _scan_raw("manifest.json", manifest_text.encode("utf-8"), sentinels, False)

    total = len(manifest_text.encode("utf-8"))

    if manifest["kind"] == "failure":
        return _verify_failure_bundle(bundle, entries, manifest, sentinels,
                                      total)

    if status in COMPLETE_STATUSES:
        expected = set(MANIFEST_FILES)
        if "INCOMPLETE" in entries or "events.jsonl" in entries:
            raise ValueError("bundle-incomplete-marker-on-complete")
        if manifest["frames"] > 0:
            expected.add("frames")
        has_report = "report_schema" in manifest
        if has_report:
            expected |= {"report.json", "report.txt"}
        if set(entries) != expected:
            raise ValueError("bundle-entry-allowlist")

        events_text = _read_private_regular_file(
            bundle / "events.json", MAX_EVENTS_BYTES, "events-file"
        ).decode("utf-8")
        _scan_text(events_text, sentinels)
        _scan_raw("events.json", events_text.encode("utf-8"), sentinels, False)
        document = _load_json(events_text.encode("utf-8"), "events-json")
        if (not isinstance(document, dict)
                or set(document) != EVENTS_DOCUMENT_KEYS
                or document["schema_version"] != MANIFEST_SCHEMA_VERSION
                or document["capture_status"] not in COMPLETE_STATUSES
                or document["capture_status"] != status):
            raise ValueError("events-document")
        _validate_event_records(document["events"])
        records = _validate_frame_record_shapes(document["frames"])
        _validate_frame_event_links(document["events"], records)
        if (manifest["events"] != len(document["events"])
                or manifest["frames"] != len(records)):
            raise ValueError("manifest-counts-mismatch")
        _validate_frame_selection(manifest, records)
        if records:
            total += _verify_frame_files(bundle, records)
        summary_text = _read_private_regular_file(
            bundle / "summary.txt", MAX_EVENTS_BYTES, "summary-file"
        ).decode("utf-8")
        _scan_raw("summary.txt", summary_text.encode("utf-8"), sentinels, False)
        _scan_text(summary_text, sentinels, _TRUSTED_SUMMARY_LINES)
        _validate_summary(summary_text, manifest, len(document["events"]),
                          len(records))
        total += len(events_text.encode("utf-8")) + len(
            summary_text.encode("utf-8"))
        if has_report:
            total += _verify_report(bundle, manifest, document["events"],
                                    sentinels)
        if total > MAX_BUNDLE_BYTES:
            raise ValueError("bundle-too-large")
        return {
            "status": status,
            "complete": True,
            "events": len(document["events"]),
            "frames": len(records),
        }

    # Interrupted branch: status recording / write-failure with INCOMPLETE and
    # the append-only sidecar; no summary, no finalized events document.
    if "INCOMPLETE" not in entries:
        raise ValueError("bundle-missing-incomplete-marker")
    expected = {"manifest.json", "INCOMPLETE", "events.jsonl"}
    if "frames" in entries:
        expected.add("frames")
    if set(entries) != expected:
        raise ValueError("bundle-entry-allowlist")
    marker = _read_private_regular_file(
        bundle / "INCOMPLETE", 64, "incomplete-marker"
    )
    if marker.strip() != b"incomplete":
        raise ValueError("incomplete-marker")
    sidecar = _read_private_regular_file(
        bundle / "events.jsonl", MAX_EVENTS_BYTES, "events-sidecar")
    total += len(marker) + len(sidecar)
    try:
        sidecar_text = sidecar.decode("utf-8")
    except UnicodeDecodeError as error:
        raise ValueError("privacy-binary-content") from error
    _scan_text(sidecar_text, sentinels)
    _scan_raw("events.jsonl", sidecar, sentinels, False)
    events = _parse_jsonl(sidecar_text)
    _validate_event_records(events)
    if "frames" in entries:
        total += _verify_interrupted_frames(bundle)
    if total > MAX_BUNDLE_BYTES:
        raise ValueError("bundle-too-large")
    return {
        "status": status,
        "complete": False,
        "events": len(events),
        "frames": len({item.name for item in (bundle / "frames").iterdir()})
        if "frames" in entries else 0,
    }


def _parse_jsonl(text: str) -> list[Any]:
    events: list[Any] = []
    if not text:
        return events
    terminated = text.endswith("\n")
    lines = text.split("\n")
    if terminated:
        lines = lines[:-1]
    else:
        # Tolerate exactly one trailing partial line from an interrupted append.
        lines = lines[:-1]
    for line in lines:
        if not line:
            raise ValueError("events-sidecar-blank-line")
        try:
            events.append(json.loads(
                line, object_pairs_hook=_unique_object,
                parse_constant=_reject_constant))
        except json.JSONDecodeError as error:
            raise ValueError("events-sidecar-record") from error
    return events


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    verify = commands.add_parser("verify", help="validate a diagnostics bundle")
    verify.add_argument("bundle")
    verify.add_argument("--content-sentinel")
    verify_save = commands.add_parser(
        "verify-save", help="validate a standalone saved report pair")
    verify_save.add_argument("directory")
    verify_save.add_argument("--content-sentinel")
    args = parser.parse_args(argv)
    if args.command == "verify":
        try:
            result = verify_bundle(
                args.bundle, content_sentinel=args.content_sentinel)
        except (OSError, ValueError, UnicodeError) as error:
            stage = str(error).split(":", 1)[0].replace(" ", "-")[:64]
            print(f"diagnostics_evidence: status=fail stage={stage}",
                  file=sys.stderr)
            return 1
        state = "complete" if result["complete"] else "incomplete"
        print(
            f"diagnostics_evidence: status=pass shape={state} "
            f"events={result['events']} frames={result['frames']}")
        return 0
    if args.command == "verify-save":
        try:
            result = verify_saved_pair(
                args.directory, content_sentinel=args.content_sentinel)
        except (OSError, ValueError, UnicodeError) as error:
            stage = str(error).split(":", 1)[0].replace(" ", "-")[:64]
            print(f"diagnostics_evidence: status=fail stage={stage}",
                  file=sys.stderr)
            return 1
        print(
            f"diagnostics_evidence: status=pass shape=saved "
            f"kind={result['kind']} events={result['events']}")
        return 0
    return 2


if __name__ == "__main__":
    raise SystemExit(main())

#!/usr/bin/env python3
"""Regression contract for the local player diagnostics bundle verifier."""

from __future__ import annotations

import copy
import hashlib
import json
import os
import re
import shutil
import struct
import tempfile
import unittest
import zlib
from pathlib import Path

import diagnostics_evidence as de

STARTED = "2026-12-09T10:00:00-08:00"
ENDED = "2026-12-09T10:00:05-08:00"
PROFILE = "Experimental NES · nesturbator-ntsc-v1 · Nesturbator v0.1.35"
CONTENT_SHA = "a" * 64
WIDTH = 4
HEIGHT = 3
DIGIT_RUN = re.compile(r"(?<!\d)\d{12}(?!\d)")


def png_image(width=WIDTH, height=HEIGHT, seed=0):
    def chunk(kind, data):
        return (len(data).to_bytes(4, "big") + kind + data
                + (zlib.crc32(kind + data) & 0xFFFFFFFF).to_bytes(4, "big"))

    header = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    pixels = bytearray(width * 4)
    if seed:
        pixels[0] = seed & 0xFF
        pixels[1] = (seed >> 8) & 0xFF
    scanline = b"\0" + bytes(pixels)
    compressed = zlib.compress(scanline * height)
    return b"\x89PNG\r\n\x1a\n" + b"".join((
        chunk(b"IHDR", header), chunk(b"IDAT", compressed),
        chunk(b"IEND", b"")))


def event(seq, event_type, advance=1, frame=1, callback=None,
          monotonic_ns=None):
    return {
        "event_seq": seq,
        "event_type": event_type,
        "monotonic_ns": seq * 1000 if monotonic_ns is None else monotonic_ns,
        "guest_advance_id": advance,
        "guest_frame_sequence": frame,
        "host_callback_id": callback,
    }


def frame_record(boundary, checkpoint, png, advance=1, callback=None,
                 monotonic_ns=None):
    if monotonic_ns is None:
        monotonic_ns = 1000 if boundary == "core" else 2000
    return {
        "artifact_id": "%s-%02d" % (boundary, checkpoint),
        "file": "frames/%s-frame-%02d.png" % (boundary, checkpoint),
        "boundary": boundary,
        "monotonic_ns": monotonic_ns,
        "guest_advance_id": advance,
        "guest_frame_sequence": advance,
        "host_callback_id": callback,
        "width": WIDTH,
        "height": HEIGHT,
        "pixel_format": "rgba8",
        "byte_length": len(png),
        "sha256": hashlib.sha256(png).hexdigest(),
    }


def manifest(status="complete", events=2, frames=2,
             limit=None, frame_selection=True, report_schema=True):
    value = {
        "schema_version": 1,
        "kind": "capture",
        "status": status,
        "started": STARTED,
        "ended": "unknown" if status == "recording" else ENDED,
        "duration": 0.0 if status == "recording" else 5.0,
        "app": {"version": "1.0", "build_revision": "abc1234"},
        "profile": PROFILE,
        "content": {"kind": "user-selected-file", "sha256": CONTENT_SHA,
                    "byte_length": 24592},
        "events": 0 if status == "recording" else events,
        "frames": 0 if status == "recording" else frames,
    }
    if report_schema:
        value["report_schema"] = 1
    if limit is not None:
        value["limit"] = limit
    if frame_selection and frames > 0 and status != "recording":
        value["frame_selection"] = {
            "rule": de.FRAME_SELECTION_RULE,
            "elapsed_seconds": [0.0],
        }
    return value


def summary(manifest_value, events, frames):
    lines = [de.SUMMARY_HEADER]
    if manifest_value["status"] == "stopped-at-limit":
        lines.append(de.SUMMARY_STATUS_STOPPED)
        lines.append("Limit: %s reached" % manifest_value["limit"])
    else:
        lines.append(de.SUMMARY_STATUS_COMPLETE)
    lines.extend((
        "Started: %s" % manifest_value["started"],
        "Ended: %s" % manifest_value["ended"],
        "Duration: %ds" % int(manifest_value["duration"]),
        "App: LibFuturo %s (%s)" % (manifest_value["app"]["version"],
                                    manifest_value["app"]["build_revision"]),
        "Profile: %s" % manifest_value["profile"],
        "Content: user-selected file · SHA-256 %s"
        % manifest_value["content"]["sha256"],
        "Events: %d" % events,
        "Frames: %d (core-output, app-rendered)" % frames,
    ))
    if events == 0:
        lines.append(de.SUMMARY_NO_EVENTS)
    if frames == 0:
        lines.append(de.SUMMARY_NO_FRAMES)
    lines.extend((de.SUMMARY_PRIVACY, de.SUMMARY_SHARE))
    physical = []
    for line in lines:
        physical.extend(de._wrap_line(line))
    return "\n".join(physical) + "\n"


def report_document(manifest_value, events, kind="capture", failure=None):
    timing = de.compute_timing(events)
    total = len(events)
    included = min(total, de.MAX_REPORT_EVENTS)
    tail = events[total - included:] if included else []
    document = {
        "report_schema": de.REPORT_SCHEMA_VERSION,
        "kind": kind,
        "status": manifest_value["status"],
        "generated": manifest_value["ended"],
        "app": manifest_value["app"],
        "profile": manifest_value["profile"],
        "bounds": {
            "duration_seconds": int(manifest_value["duration"]),
            "max_duration_seconds": de.MAX_DURATION_SECONDS,
            "events_recorded": total,
            "events_included": included,
            "max_events": de.MAX_REPORT_EVENTS,
            "frames_recorded": manifest_value["frames"],
            "max_frames": 6,
        },
        "timing": timing,
        "events": list(tail),
    }
    content = manifest_value.get("content")
    if content is not None:
        document["content"] = content
    if failure is not None:
        document["failure"] = failure
    return document


def report_pair(manifest_value, events, kind="capture", failure=None):
    document = report_document(manifest_value, events, kind=kind,
                               failure=failure)
    return {
        "report.json": json.dumps(document).encode("utf-8"),
        "report.txt": de._expected_report_text(document).encode("utf-8"),
    }


def apply_report(files, manifest_value, events, kind="capture",
                 failure=None):
    files.update(report_pair(manifest_value, events, kind=kind,
                             failure=failure))


def complete_with_frames():
    core_png = png_image()
    app_png = png_image()
    events = [
        event(1, "input-received"),
        event(2, "frame-output"),
        event(3, "render-started", callback=7),
        event(4, "render-completed", callback=7, monotonic_ns=4000),
    ]
    records = [
        frame_record("core", 1, core_png),
        frame_record("app", 1, app_png, callback=7, monotonic_ns=4000),
    ]
    value = manifest(events=4)
    document = {
        "schema_version": 1,
        "events": events,
        "frames": records,
        "capture_status": "complete",
    }
    files = {
        "manifest.json": json.dumps(value).encode("utf-8"),
        "summary.txt": summary(value, 4, 2).encode("utf-8"),
        "events.json": json.dumps(document).encode("utf-8"),
        "frames/core-frame-01.png": core_png,
        "frames/app-frame-01.png": app_png,
    }
    apply_report(files, value, events)
    return files


def complete_with_twelve_digit_monotonic():
    """A valid complete bundle whose absolute monotonic timestamps are twelve
    digits, as on a host that has been up for 100-1000 s."""
    base = 300_000_000_000
    core_png = png_image()
    app_png = png_image()
    events = [
        event(1, "input-received", monotonic_ns=base + 1000),
        event(2, "frame-output", monotonic_ns=base + 2000),
        event(3, "render-started", callback=7, monotonic_ns=base + 3000),
        event(4, "render-completed", callback=7, monotonic_ns=base + 4000),
    ]
    records = [
        frame_record("core", 1, core_png, monotonic_ns=base + 1000),
        frame_record("app", 1, app_png, callback=7, monotonic_ns=base + 4000),
    ]
    value = manifest(events=4)
    document = {
        "schema_version": 1,
        "events": events,
        "frames": records,
        "capture_status": "complete",
    }
    files = {
        "manifest.json": json.dumps(value).encode("utf-8"),
        "summary.txt": summary(value, 4, 2).encode("utf-8"),
        "events.json": json.dumps(document).encode("utf-8"),
        "frames/core-frame-01.png": core_png,
        "frames/app-frame-01.png": app_png,
    }
    apply_report(files, value, events)
    return files


def png_with_digit_run():
    """Return a valid PNG whose SHA-256 contains a maximal 12-digit run."""
    for seed in range(1, 5001):
        candidate = png_image(seed=seed)
        digest = hashlib.sha256(candidate).hexdigest()
        if DIGIT_RUN.search(digest) is not None:
            return candidate, digest
    raise AssertionError("no PNG digest with a 12-digit run was found")


def complete_zero_frames():
    value = manifest(events=0, frames=0, frame_selection=False)
    document = {
        "schema_version": 1,
        "events": [],
        "frames": [],
        "capture_status": "complete",
    }
    files = {
        "manifest.json": json.dumps(value).encode("utf-8"),
        "summary.txt": summary(value, 0, 0).encode("utf-8"),
        "events.json": json.dumps(document).encode("utf-8"),
    }
    apply_report(files, value, [])
    return files


def legacy_complete_with_frames():
    """A Phase 16 bundle: manifest kind but no report_schema and no reports."""
    files = complete_with_frames()
    value = json.loads(files["manifest.json"])
    value.pop("report_schema", None)
    files["manifest.json"] = json.dumps(value).encode("utf-8")
    files.pop("report.json")
    files.pop("report.txt")
    return files


def interrupted(partial_tail=False):
    value = manifest(status="recording")
    lines = [json.dumps(event(1, "input-received")),
             json.dumps(event(2, "advance-started"))]
    text = "\n".join(lines) + "\n"
    if partial_tail:
        text += '{"event_seq": 3, "event_type": "input-samp'
    return {
        "manifest.json": json.dumps(value).encode("utf-8"),
        "INCOMPLETE": b"incomplete\n",
        "events.jsonl": text.encode("utf-8"),
    }


def failure_event(seq, event_type, monotonic_ns=None):
    return {
        "event_seq": seq,
        "event_type": event_type,
        "monotonic_ns": seq * 1000 if monotonic_ns is None else monotonic_ns,
    }


def failure_manifest(events=2, content=None, report_schema=True):
    value = {
        "schema_version": 1,
        "kind": "failure",
        "status": "complete",
        "started": STARTED,
        "ended": ENDED,
        "duration": 0.0,
        "app": {"version": "1.0", "build_revision": "abc1234"},
        "profile": "auto",
        "events": events,
        "frames": 0,
    }
    if report_schema:
        value["report_schema"] = 1
    if content is not None:
        value["content"] = content
    return value


def failure_document(stage="content-read", events=None, content=None,
                     message=None, code=3, underlying=1, core_status=None):
    if events is None:
        events = [failure_event(1, "open-requested"),
                  failure_event(2, "open-failed")]
    error = {"code": code}
    if underlying is not None:
        error["underlying_code"] = underlying
    if core_status is not None:
        error["core_status"] = core_status
    value = {
        "schema_version": 1,
        "kind": "failure",
        "stage": stage,
        "stage_description": "Content read failed.",
        "error": error,
        "profile": "auto",
        "app": {"version": "1.0", "build_revision": "abc1234"},
        "events": events,
    }
    if content is not None:
        value["content"] = content
    if message is not None:
        value["core_message"] = message
    return value


def failure_summary(manifest_value, document_value):
    lines = [
        de.FAILURE_SUMMARY_HEADER,
        de.FAILURE_SUMMARY_STATUS,
        "Started: %s" % manifest_value["started"],
        "Ended: %s" % manifest_value["ended"],
        "Duration: %ds" % int(manifest_value["duration"]),
        "App: LibFuturo %s (%s)" % (manifest_value["app"]["version"],
                                    manifest_value["app"]["build_revision"]),
        "Profile: %s" % document_value["profile"],
    ]
    if "content" in document_value:
        lines.append("Content: user-selected file · SHA-256 %s"
                     % document_value["content"]["sha256"])
    lines.append("Stage: %s" % document_value["stage"])
    error = document_value["error"]
    error_line = "Error: session code %d" % error["code"]
    if "underlying_code" in error:
        error_line += " (underlying %d)" % error["underlying_code"]
    if "core_status" in error:
        error_line += " (core status %d)" % error["core_status"]
    lines.append(error_line)
    count = len(document_value["events"])
    lines.append("Events: %d (last %d before the failure)" % (count, count))
    if "core_message" in document_value:
        lines.append("Message: %s" % document_value["core_message"])
    lines.extend((de.SUMMARY_PRIVACY, de.FAILURE_SUMMARY_NOTICE))
    physical = []
    for line in lines:
        physical.extend(de._wrap_line(line))
    return "\n".join(physical) + "\n"


def failure_report_fragment(document_value):
    fragment = {
        "stage": document_value["stage"],
        "stage_description": document_value["stage_description"],
        "error": document_value["error"],
    }
    if "core_message" in document_value:
        fragment["core_message"] = document_value["core_message"]
    return fragment


def failure_bundle(content=None, **document_kwargs):
    document = failure_document(content=content, **document_kwargs)
    value = failure_manifest(events=len(document["events"]), content=content)
    files = {
        "manifest.json": json.dumps(value).encode("utf-8"),
        "failure.json": json.dumps(document).encode("utf-8"),
        "summary.txt": failure_summary(value, document).encode("utf-8"),
    }
    apply_report(files, value, document["events"], kind="failure",
                 failure=failure_report_fragment(document))
    return files


def legacy_failure_bundle(content=None):
    """A Phase 16 failure bundle: manifest kind but no report_schema/reports."""
    files = failure_bundle(content=content)
    value = json.loads(files["manifest.json"])
    value.pop("report_schema", None)
    files["manifest.json"] = json.dumps(value).encode("utf-8")
    files.pop("report.json")
    files.pop("report.txt")
    return files


def write_bundle(root, files):
    os.chmod(root, 0o700)
    for relative, data in files.items():
        path = Path(root) / relative
        if path.parent != Path(root):
            path.parent.mkdir(parents=True, exist_ok=True)
            os.chmod(path.parent, 0o700)
        descriptor = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
        with os.fdopen(descriptor, "wb") as stream:
            stream.write(data)
        os.chmod(path, 0o600)


WRITER_CONSTANT_RE = re.compile(
    r"^static const [A-Za-z0-9_ ]+ (kLFDiag[A-Za-z0-9_]+) = ([^;]+);",
    re.MULTILINE)


def parse_writer_expression(expression, name):
    """Evaluate only decimal integers, `*`, and parentheses (or a
    UINT64_C(...) wrapper) from one writer constant line. This is deliberately
    not a general-purpose evaluator: any other character is rejected before a
    value is produced."""
    text = expression.strip()
    if text.startswith("UINT64_C(") and text.endswith(")"):
        text = text[len("UINT64_C("):-1]
    text = re.sub(r"(\d)[uU]", r"\1", text)
    if not re.fullmatch(r"[0-9*() ]+", text):
        raise AssertionError(
            "%s: unsupported writer expression %r" % (name, expression))

    position = 0

    def skip_spaces():
        nonlocal position
        while position < len(text) and text[position] == " ":
            position += 1

    def parse_primary():
        nonlocal position
        skip_spaces()
        if position < len(text) and text[position] == "(":
            position += 1
            value = parse_product()
            skip_spaces()
            if position >= len(text) or text[position] != ")":
                raise AssertionError("%s: unbalanced parenthesis" % name)
            position += 1
            return value
        start = position
        while position < len(text) and text[position].isdigit():
            position += 1
        if position == start:
            raise AssertionError("%s: expected integer in %r"
                                 % (name, expression))
        return int(text[start:position])

    def parse_product():
        nonlocal position
        value = parse_primary()
        while True:
            saved = position
            skip_spaces()
            if position < len(text) and text[position] == "*":
                position += 1
                value *= parse_primary()
            else:
                position = saved
                return value

    value = parse_product()
    skip_spaces()
    if position != len(text):
        raise AssertionError("%s: trailing tokens in %r"
                             % (name, expression))
    return value


def load_writer_constants():
    # The canonical suite reads the checkout layout, while the relocated host
    # harness copies this test beside a private src/macos-host tree. Search
    # upward from this file so both layouts resolve the same writer source.
    base = Path(__file__).resolve().parent
    for root in (base, *base.parents):
        candidate = root / "src/macos-host/LFHostDiagnostics.m"
        if candidate.is_file():
            source = candidate.read_text(encoding="utf-8")
            break
    else:
        raise FileNotFoundError(
            "LFHostDiagnostics.m is not reachable from %s" % base)
    return {match.group(1): match.group(2)
            for match in WRITER_CONSTANT_RE.finditer(source)}


class DiagnosticsEvidenceContractTests(unittest.TestCase):
    def setUp(self):
        self._temporary = tempfile.TemporaryDirectory()
        self.root = Path(self._temporary.name) / "bundle"
        self.root.mkdir()

    def tearDown(self):
        self._temporary.cleanup()

    def verify(self, files, **kwargs):
        for item in self.root.iterdir():
            if item.is_dir():
                shutil.rmtree(item)
            else:
                item.unlink()
        write_bundle(self.root, files)
        return de.verify_bundle(self.root, **kwargs)

    def assert_rejected(self, files, *needles, **kwargs):
        with self.assertRaises((ValueError, OSError)) as caught:
            self.verify(files, **kwargs)
        message = str(caught.exception)
        for needle in needles:
            self.assertIn(needle, message)

    def test_git_commit_in_build_id_is_not_a_machine_identifier(self):
        commit = "4053e59bc654997383844dc7b9de39436123d7bb"
        de._scan_text(f"core_build_id=nesturbator-{commit}", set())
        with self.assertRaisesRegex(ValueError, "privacy-machine-identifier"):
            de._scan_text(f"{commit} 654997383844", set())

    # Test 1: the three writer-possible shapes are accepted.
    def test_complete_with_frames_passes(self):
        result = self.verify(complete_with_frames())
        self.assertTrue(result["complete"])
        self.assertEqual(result["events"], 4)
        self.assertEqual(result["frames"], 2)

    def test_complete_zero_frames_passes(self):
        result = self.verify(complete_zero_frames())
        self.assertTrue(result["complete"])
        self.assertEqual(result["frames"], 0)

    def test_interrupted_passes(self):
        result = self.verify(interrupted())
        self.assertFalse(result["complete"])
        self.assertEqual(result["events"], 2)

    def test_interrupted_tolerates_single_trailing_partial_line(self):
        result = self.verify(interrupted(partial_tail=True))
        self.assertFalse(result["complete"])
        self.assertEqual(result["events"], 2)

    def test_interrupted_rejects_malformed_middle_line(self):
        files = interrupted()
        text = files["events.jsonl"].decode("utf-8")
        files["events.jsonl"] = ("not-json-line\n" + text).encode("utf-8")
        self.assert_rejected(files, "events-sidecar-record")

    def test_stopped_at_limit_summary_passes(self):
        files = complete_with_frames()
        value = manifest(status="stopped-at-limit", limit="duration", events=4)
        files["manifest.json"] = json.dumps(value).encode("utf-8")
        files["summary.txt"] = summary(value, 4, 2).encode("utf-8")
        document = json.loads(files["events.json"])
        document["capture_status"] = "stopped-at-limit"
        files["events.json"] = json.dumps(document).encode("utf-8")
        apply_report(files, value, document["events"])
        self.assertTrue(self.verify(files)["complete"])

    # Test 2: every bound is enforced.
    def test_duration_bound(self):
        files = complete_with_frames()
        value = manifest()
        value["duration"] = de.MAX_DURATION_SECONDS + 1
        files["manifest.json"] = json.dumps(value).encode("utf-8")
        self.assert_rejected(files, "manifest-duration")

    def test_event_count_bound(self):
        files = complete_with_frames()
        events = [event(index, "input-received")
                  for index in range(1, de.MAX_EVENT_COUNT + 2)]
        value = manifest(events=len(events))
        files["manifest.json"] = json.dumps(value).encode("utf-8")
        files["summary.txt"] = summary(value, len(events), 2).encode("utf-8")
        document = json.loads(files["events.json"])
        document["events"] = events
        files["events.json"] = json.dumps(document).encode("utf-8")
        self.assert_rejected(files, "event-count")

    def test_frame_count_bound(self):
        files = complete_with_frames()
        records = json.loads(files["events.json"])["frames"]
        records = records * 4  # eight records exceeds MAX_FRAME_PAIRS * 2
        value = manifest(frames=len(records))
        files["manifest.json"] = json.dumps(value).encode("utf-8")
        document = json.loads(files["events.json"])
        document["frames"] = records
        files["events.json"] = json.dumps(document).encode("utf-8")
        self.assert_rejected(files, "frame")

    def test_image_dimension_bound(self):
        files = complete_with_frames()
        document = json.loads(files["events.json"])
        document["frames"][0]["width"] = de.MAX_IMAGE_DIMENSION + 1
        files["events.json"] = json.dumps(document).encode("utf-8")
        self.assert_rejected(files, "frame-metadata")

    def test_per_image_byte_bound(self):
        files = complete_with_frames()
        document = json.loads(files["events.json"])
        document["frames"][0]["byte_length"] = de.MAX_IMAGE_BYTES + 1
        files["events.json"] = json.dumps(document).encode("utf-8")
        self.assert_rejected(files, "frame-metadata")

    def test_events_document_byte_bound(self):
        files = complete_with_frames()
        files["events.json"] = b"x" * (de.MAX_EVENTS_BYTES + 1)
        self.assert_rejected(files, "events-file")

    def test_total_bundle_byte_bound(self):
        original = de.MAX_BUNDLE_BYTES
        de.MAX_BUNDLE_BYTES = 64
        try:
            self.assert_rejected(complete_with_frames(), "bundle-too-large")
        finally:
            de.MAX_BUNDLE_BYTES = original

    # Test 3: manifest and summary contract.
    def test_missing_manifest(self):
        files = complete_with_frames()
        del files["manifest.json"]
        self.assert_rejected(files, "manifest")

    def test_malformed_manifest(self):
        files = complete_with_frames()
        files["manifest.json"] = b"{not json"
        self.assert_rejected(files, "manifest-json")

    def test_unknown_manifest_status(self):
        files = complete_with_frames()
        value = json.loads(files["manifest.json"])
        value["status"] = "bogus"
        files["manifest.json"] = json.dumps(value).encode("utf-8")
        self.assert_rejected(files, "manifest-status")

    def test_summary_missing_fixed_line(self):
        files = complete_with_frames()
        text = files["summary.txt"].decode("utf-8")
        files["summary.txt"] = text.replace(
            "Profile: %s\n" % PROFILE, "").encode("utf-8")
        self.assert_rejected(files, "summary-profile")

    def test_summary_wrong_order(self):
        files = complete_with_frames()
        lines = files["summary.txt"].decode("utf-8").splitlines()
        lines[2], lines[3] = lines[3], lines[2]
        files["summary.txt"] = ("\n".join(lines) + "\n").encode("utf-8")
        self.assert_rejected(files, "summary-")

    def test_summary_is_wrapped_at_80_columns(self):
        files = complete_with_frames()
        lines = files["summary.txt"].decode("utf-8").splitlines()
        self.assertTrue(all(len(line) <= de.SUMMARY_WRAP_COLUMNS
                            for line in lines))
        # The privacy paragraph is longer than one 80-column line.
        privacy_parts = [line for line in lines
                         if line.startswith("This bundle contains")]
        self.assertEqual(len(privacy_parts), 1)
        self.assertLess(len(privacy_parts[0]), len(de.SUMMARY_PRIVACY))
        self.assertTrue(self.verify(files)["complete"])

    def test_manifest_count_mismatch(self):
        files = complete_with_frames()
        value = json.loads(files["manifest.json"])
        value["events"] = 99
        files["manifest.json"] = json.dumps(value).encode("utf-8")
        self.assert_rejected(files, "manifest-counts-mismatch")

    # Test 4: privacy.
    def test_content_filename_sentinel_rejected(self):
        files = complete_with_frames()
        value = json.loads(files["manifest.json"])
        value["content"]["kind"] = "mario.nes"
        files["manifest.json"] = json.dumps(value).encode("utf-8")
        self.assert_rejected(files, "privacy-content-sentinel",
                             content_sentinel="mario.nes")

    def test_credential_token_rejected(self):
        files = complete_with_frames()
        value = json.loads(files["manifest.json"])
        value["content"]["kind"] = "credential"
        files["manifest.json"] = json.dumps(value).encode("utf-8")
        self.assert_rejected(files, "privacy-credential")

    def test_machine_identifier_rejected(self):
        files = complete_with_frames()
        value = json.loads(files["manifest.json"])
        value["content"]["kind"] = "session123456789012"
        files["manifest.json"] = json.dumps(value).encode("utf-8")
        self.assert_rejected(files, "privacy-machine-identifier")

    def test_digest_is_the_only_content_identity(self):
        files = complete_with_frames()
        value = json.loads(files["manifest.json"])
        value["content"]["sha256"] = "mario.nes"
        files["manifest.json"] = json.dumps(value).encode("utf-8")
        self.assert_rejected(files, "manifest-content")

    def test_sha256_digit_run_is_not_a_machine_identifier(self):
        # A 64-hex digest can contain a maximal run of twelve decimal digits.
        # That is data, not a machine identifier, and must not be rejected.
        files = complete_with_frames()
        core_png, core_digest = png_with_digit_run()
        self.assertIsNotNone(DIGIT_RUN.search(core_digest))
        document = json.loads(files["events.json"])
        core_record = document["frames"][0]
        core_record["byte_length"] = len(core_png)
        core_record["sha256"] = core_digest
        value = json.loads(files["manifest.json"])
        value["content"]["sha256"] = "a" * 52 + "123456789012"
        self.assertIsNotNone(DIGIT_RUN.search(value["content"]["sha256"]))
        files["manifest.json"] = json.dumps(value).encode("utf-8")
        files["summary.txt"] = summary(value, 4, 2).encode("utf-8")
        files["events.json"] = json.dumps(document).encode("utf-8")
        files["frames/core-frame-01.png"] = core_png
        apply_report(files, value, document["events"])
        result = self.verify(files)
        self.assertTrue(result["complete"])
        self.assertEqual(result["frames"], 2)

    def test_monotonic_ns_digit_run_is_not_a_machine_identifier(self):
        # Absolute CLOCK_MONOTONIC nanoseconds reach twelve digits after about
        # 100 s of host uptime. That timestamp is data, not an identifier, and
        # must not be rejected in events.json or report.json.
        files = complete_with_twelve_digit_monotonic()
        self.assertIsNotNone(DIGIT_RUN.search(str(300_000_001_000)))
        result = self.verify(files)
        self.assertTrue(result["complete"])
        self.assertEqual(result["events"], 4)
        self.assertEqual(result["frames"], 2)

    def test_failure_monotonic_ns_digit_run_is_not_a_machine_identifier(self):
        # The same twelve-digit timestamp appears in the failure bundle's
        # failure.json and report.json.
        base = 300_000_000_000
        events = [
            failure_event(1, "open-requested", monotonic_ns=base + 1000),
            failure_event(2, "open-failed", monotonic_ns=base + 2000),
        ]
        result = self.verify(failure_bundle(events=events))
        self.assertTrue(result["complete"])
        self.assertEqual(result["kind"], "failure")

    def test_absolute_path_scanner(self):
        with self.assertRaisesRegex(ValueError, "privacy-absolute-path"):
            de._scan_text("see /opt/example/secret.nes now", set())

    def test_home_path_scanner(self):
        with self.assertRaisesRegex(ValueError, "privacy-home-path"):
            de._scan_text("open ~/secret.nes", set())

    def test_ansi_scanner(self):
        with self.assertRaisesRegex(ValueError, "privacy-ansi"):
            de._scan_text("\x1b[31mred\x1b[0m", set())

    def test_control_character_scanner(self):
        with self.assertRaisesRegex(ValueError, "privacy-control-character"):
            de._scan_text("bad\x00byte", set())

    def test_raw_content_sentinel_scanner(self):
        with self.assertRaisesRegex(ValueError, "privacy-raw-content"):
            de._scan_raw("bundle.bin", b"NES\x1a" + b"\0" * 16, set(), False)

    def test_binary_content_rejected(self):
        files = interrupted()
        files["events.jsonl"] = b"\xff\xfe\x00binary"
        self.assert_rejected(files, "privacy-binary-content")

    # Test 5: entries, permissions, and image integrity.
    def test_foreign_entry_rejected(self):
        files = complete_with_frames()
        files["notes.txt"] = b"hello"
        self.assert_rejected(files, "bundle-unexpected-entry")

    def test_events_sidecar_on_complete_rejected(self):
        files = complete_with_frames()
        files["events.jsonl"] = b"{}\n"
        self.assert_rejected(files, "bundle-incomplete-marker-on-complete")

    def test_incomplete_marker_on_complete_rejected(self):
        files = complete_with_frames()
        files["INCOMPLETE"] = b"incomplete\n"
        self.assert_rejected(files, "bundle-incomplete-marker-on-complete")

    def test_symlinked_entry_rejected(self):
        files = complete_with_frames()
        write_bundle(self.root, files)
        target = self.root / "summary.txt"
        swapped = self.root / "summary-real.txt"
        target.rename(swapped)
        os.symlink(swapped, target)
        with self.assertRaisesRegex(ValueError, "bundle-symlink"):
            de.verify_bundle(self.root)

    def test_group_readable_file_rejected(self):
        files = complete_with_frames()
        write_bundle(self.root, files)
        os.chmod(self.root / "summary.txt", 0o644)
        with self.assertRaisesRegex(ValueError, "bundle-entry-not-private"):
            de.verify_bundle(self.root)

    def test_non_private_bundle_directory_rejected(self):
        files = complete_with_frames()
        write_bundle(self.root, files)
        os.chmod(self.root, 0o755)
        with self.assertRaisesRegex(ValueError, "bundle-directory-not-private"):
            de.verify_bundle(self.root)

    def test_mismatched_png_digest_rejected(self):
        files = complete_with_frames()
        document = json.loads(files["events.json"])
        document["frames"][0]["sha256"] = "b" * 64
        files["events.json"] = json.dumps(document).encode("utf-8")
        self.assert_rejected(files, "frame-file-integrity")

    def test_unopenable_png_rejected(self):
        files = complete_with_frames()
        bogus = b"not-a-png" + b"\0" * 100
        files["frames/core-frame-01.png"] = bogus
        document = json.loads(files["events.json"])
        document["frames"][0]["byte_length"] = len(bogus)
        document["frames"][0]["sha256"] = hashlib.sha256(bogus).hexdigest()
        files["events.json"] = json.dumps(document).encode("utf-8")
        self.assert_rejected(files, "frame-png-signature")

    def test_duplicate_frame_record_rejected(self):
        files = complete_with_frames()
        document = json.loads(files["events.json"])
        document["frames"].append(copy.deepcopy(document["frames"][0]))
        value = json.loads(files["manifest.json"])
        value["frames"] = len(document["frames"])
        files["manifest.json"] = json.dumps(value).encode("utf-8")
        files["events.json"] = json.dumps(document).encode("utf-8")
        self.assert_rejected(files, "frame-duplicate")

    # Test 6: complete vs incomplete and frame selection.
    def test_missing_incomplete_marker_rejected(self):
        files = interrupted()
        del files["INCOMPLETE"]
        self.assert_rejected(files, "bundle-missing-incomplete-marker")

    def test_interrupted_with_summary_rejected(self):
        files = interrupted()
        value = json.loads(files["manifest.json"])
        files["summary.txt"] = summary(value, 2, 0).encode("utf-8")
        self.assert_rejected(files, "bundle-entry-allowlist")

    def test_frames_without_frame_selection_rejected(self):
        files = complete_with_frames()
        value = json.loads(files["manifest.json"])
        del value["frame_selection"]
        files["manifest.json"] = json.dumps(value).encode("utf-8")
        self.assert_rejected(files, "frame-selection-fields")

    def test_frames_with_wrong_selection_rule_rejected(self):
        files = complete_with_frames()
        value = json.loads(files["manifest.json"])
        value["frame_selection"]["rule"] = "arbitrary"
        files["manifest.json"] = json.dumps(value).encode("utf-8")
        self.assert_rejected(files, "frame-selection-rule")

    def test_zero_frames_with_selection_rejected(self):
        files = complete_zero_frames()
        value = json.loads(files["manifest.json"])
        value["frame_selection"] = {
            "rule": de.FRAME_SELECTION_RULE, "elapsed_seconds": [0.0]}
        files["manifest.json"] = json.dumps(value).encode("utf-8")
        self.assert_rejected(files, "frame-selection-unexpected")

    # Test 7: the event vocabulary contract.
    def test_every_emitter_event_type_passes(self):
        for index, event_type in enumerate(sorted(de.EVENT_TYPES), start=1):
            callback = 5 if event_type in {
                "audio-submitted", "invalidation-scheduled",
                "render-started", "render-completed"} else None
            de._validate_event_records(
                [event(index, event_type, callback=callback)])

    def test_audio_output_requires_frame_sequence_equal_to_advance(self):
        de._validate_event_records(
            [event(1, "audio-output", advance=2, frame=2)])
        with self.assertRaisesRegex(ValueError,
                                    "event-audio-frame-sequence"):
            de._validate_event_records(
                [event(1, "audio-output", advance=2, frame=3)])

    def test_audio_submitted_requires_host_callback(self):
        de._validate_event_records(
            [event(1, "audio-submitted", advance=2, frame=2, callback=9)])
        with self.assertRaisesRegex(ValueError, "event-host-callback-id"):
            de._validate_event_records(
                [event(1, "audio-submitted", advance=2, frame=2)])

    def test_unknown_event_type_rejected(self):
        with self.assertRaisesRegex(ValueError, "event-record"):
            de._validate_event_records([event(1, "screen-captured")])

    def test_event_field_set_is_exact(self):
        record = event(1, "input-received")
        record["extra"] = 1
        with self.assertRaisesRegex(ValueError, "event-fields"):
            de._validate_event_records([record])

    def test_render_events_require_host_callback(self):
        for event_type in ("render-started", "render-completed"):
            with self.assertRaisesRegex(ValueError, "event-render-identity"):
                de._validate_event_records(
                    [event(1, event_type, callback=None)])
            de._validate_event_records(
                [event(1, event_type, callback=3)])

    def test_render_events_require_guest_identity(self):
        with self.assertRaisesRegex(ValueError, "event-render-identity"):
            de._validate_event_records(
                [event(1, "render-started", advance=1, frame=2, callback=3)])

    def test_duplicate_frame_output_for_one_advance_rejected(self):
        events = [event(1, "frame-output"), event(2, "frame-output")]
        with self.assertRaisesRegex(ValueError, "event-lifecycle-duplicate"):
            de._validate_event_records(events)

    def test_duplicate_lifecycle_event_rejected(self):
        events = [event(1, "advance-started"), event(2, "advance-started")]
        with self.assertRaisesRegex(ValueError, "event-lifecycle-duplicate"):
            de._validate_event_records(events)

    def test_out_of_order_monotonic_ns_rejected(self):
        events = [
            event(1, "advance-started", monotonic_ns=5000),
            event(2, "input-received", monotonic_ns=4000),
        ]
        with self.assertRaisesRegex(ValueError, "event-time-order"):
            de._validate_event_records(events)

    def test_app_frame_requires_positive_callback(self):
        with self.assertRaisesRegex(ValueError, "frame-app-callback"):
            de._validate_frame_record_shapes(
                [frame_record("app", 1, png_image(), callback=None)])

    def test_app_frame_must_match_render_completed(self):
        files = complete_with_frames()
        document = json.loads(files["events.json"])
        for item in document["events"]:
            if item["event_type"] == "render-completed":
                item["monotonic_ns"] = 9999
        files["events.json"] = json.dumps(document).encode("utf-8")
        self.assert_rejected(files, "frame-event-link")

    def test_manifest_with_different_profile_accepted(self):
        # The verifier must not pin the experimental NES identity: another
        # product's real profile string is a valid bounded manifest identity.
        files = complete_with_frames()
        value = json.loads(files["manifest.json"])
        value["profile"] = "Muhtari NTSC · muhtari-ntsc-v1 · Muhtari v0.1"
        files["manifest.json"] = json.dumps(value).encode("utf-8")
        files["summary.txt"] = summary(value, 4, 2).encode("utf-8")
        apply_report(files, value, json.loads(files["events.json"])["events"])
        self.assertTrue(self.verify(files)["complete"])


    # Test 9: the support-report pair (report.json + report.txt).
    def test_complete_zero_frames_report_pair_passes(self):
        result = self.verify(complete_zero_frames())
        self.assertTrue(result["complete"])

    def test_legacy_complete_without_report_passes(self):
        result = self.verify(legacy_complete_with_frames())
        self.assertTrue(result["complete"])

    def test_report_files_without_schema_rejected(self):
        files = complete_with_frames()
        value = json.loads(files["manifest.json"])
        value.pop("report_schema")
        files["manifest.json"] = json.dumps(value).encode("utf-8")
        self.assert_rejected(files, "bundle-entry-allowlist")

    def test_one_sided_report_pair_rejected(self):
        for missing in ("report.json", "report.txt"):
            files = complete_with_frames()
            del files[missing]
            self.assert_rejected(files, "bundle-entry-allowlist")

    def test_interrupted_with_report_file_rejected(self):
        files = interrupted()
        files["report.json"] = b"{}"
        files["report.txt"] = b"report\n"
        self.assert_rejected(files, "bundle-entry-allowlist")

    def test_report_schema_without_report_files_rejected(self):
        files = complete_with_frames()
        del files["report.json"]
        del files["report.txt"]
        self.assert_rejected(files, "bundle-entry-allowlist")

    def _rewrite_report(self, files, mutate):
        document = json.loads(files["report.json"])
        mutate(document)
        files["report.json"] = json.dumps(document).encode("utf-8")
        files["report.txt"] = de._expected_report_text(document).encode("utf-8")

    def test_wrong_report_schema_rejected(self):
        files = complete_with_frames()

        def mutate(document):
            document["report_schema"] = 2

        self._rewrite_report(files, mutate)
        self.assert_rejected(files, "report-schema")

    def test_report_timing_mismatch_rejected(self):
        files = complete_with_frames()

        def mutate(document):
            metric = document["timing"]["render_latency"]
            metric["mean_ms"] = "0.002"

        self._rewrite_report(files, mutate)
        self.assert_rejected(files, "report-timing-mismatch")

    def test_report_non_tail_events_rejected(self):
        files = complete_with_frames()

        def mutate(document):
            document["events"] = document["events"][:-1]

        self._rewrite_report(files, mutate)
        self.assert_rejected(files, "report-events")

    def test_metric_value_must_be_three_decimal_string(self):
        de._validate_metric({"mean_ms": "1.234", "p95_ms": "1.234",
                             "max_ms": "1.234", "sample_count": 1})
        for bad in ("1.2345", "1.234e3", 1.234, "-1.234", "1.23"):
            with self.assertRaisesRegex(ValueError, "report-metric-value"):
                de._validate_metric({"mean_ms": bad, "p95_ms": "1.234",
                                     "max_ms": "1.234", "sample_count": 1})

    def test_null_metric_value_only_when_no_samples(self):
        de._validate_metric({"mean_ms": None, "p95_ms": None, "max_ms": None,
                             "sample_count": 0})
        with self.assertRaisesRegex(ValueError, "report-metric-value"):
            de._validate_metric({"mean_ms": None, "p95_ms": "1.000",
                                 "max_ms": "1.000", "sample_count": 1})

    # Test 8: session-independent failure bundles.
    def test_failure_bundle_passes(self):
        result = self.verify(failure_bundle())
        self.assertTrue(result["complete"])
        self.assertEqual(result["events"], 2)
        self.assertEqual(result["frames"], 0)
        self.assertEqual(result["kind"], "failure")

    def test_failure_bundle_with_digest_passes(self):
        content = {"kind": "user-selected", "sha256": CONTENT_SHA,
                   "byte_length": 4096}
        result = self.verify(failure_bundle(content=content))
        self.assertTrue(result["complete"])

    def test_failure_missing_stage_rejected(self):
        files = failure_bundle()
        document = json.loads(files["failure.json"])
        del document["stage"]
        files["failure.json"] = json.dumps(document).encode("utf-8")
        self.assert_rejected(files, "failure-stage")

    def test_failure_missing_error_code_rejected(self):
        files = failure_bundle()
        document = json.loads(files["failure.json"])
        document["error"] = {}
        files["failure.json"] = json.dumps(document).encode("utf-8")
        self.assert_rejected(files, "failure-error")

    def test_capture_manifest_without_kind_rejected(self):
        files = complete_with_frames()
        value = json.loads(files["manifest.json"])
        del value["kind"]
        files["manifest.json"] = json.dumps(value).encode("utf-8")
        self.assert_rejected(files, "manifest-kind")

    def test_unknown_manifest_kind_rejected(self):
        files = complete_with_frames()
        value = json.loads(files["manifest.json"])
        value["kind"] = "bogus"
        files["manifest.json"] = json.dumps(value).encode("utf-8")
        self.assert_rejected(files, "manifest-kind")

    def test_failure_event_count_bound(self):
        events = [failure_event(index, "load-started")
                  for index in range(1, de.MAX_FAILURE_EVENT_COUNT + 2)]
        self.assert_rejected(failure_bundle(events=events),
                             "failure-event-count")

    def test_failure_document_byte_bound(self):
        files = failure_bundle()
        files["failure.json"] = b"x" * (de.MAX_EVENTS_BYTES + 1)
        self.assert_rejected(files, "failure-file")

    def test_failure_bundle_total_byte_bound(self):
        original = de.MAX_BUNDLE_BYTES
        de.MAX_BUNDLE_BYTES = 64
        try:
            self.assert_rejected(failure_bundle(), "bundle-too-large")
        finally:
            de.MAX_BUNDLE_BYTES = original

    def test_failure_one_sided_content_rejected(self):
        content = {"kind": "user-selected", "sha256": CONTENT_SHA,
                   "byte_length": 4096}
        files = failure_bundle(content=content)
        document = json.loads(files["failure.json"])
        del document["content"]
        files["failure.json"] = json.dumps(document).encode("utf-8")
        self.assert_rejected(files, "failure-content")

    # Test 10: report backward compatibility, privacy, and size bounds.
    def test_legacy_failure_without_report_passes(self):
        result = self.verify(legacy_failure_bundle())
        self.assertTrue(result["complete"])
        self.assertEqual(result["kind"], "failure")

    def test_failure_report_one_sided_rejected(self):
        files = failure_bundle()
        del files["report.txt"]
        self.assert_rejected(files, "bundle-entry-allowlist")

    def test_failure_reports_without_schema_rejected(self):
        files = failure_bundle()
        value = json.loads(files["manifest.json"])
        value.pop("report_schema")
        files["manifest.json"] = json.dumps(value).encode("utf-8")
        self.assert_rejected(files, "bundle-entry-allowlist")

    def test_report_text_filename_sentinel_rejected(self):
        files = complete_with_frames()
        files["report.txt"] = files["report.txt"] + b"mario.nes\n"
        self.assert_rejected(files, "privacy-content-sentinel",
                             content_sentinel="mario.nes")

    def test_report_text_raw_content_sentinel_rejected(self):
        files = complete_with_frames()
        files["report.txt"] = files["report.txt"] + b"NES\x1a\n"
        self.assert_rejected(files, "privacy-raw-content")

    def test_report_json_raw_content_sentinel_rejected(self):
        files = complete_with_frames()
        files["report.json"] = files["report.json"].replace(
            b'"input-received"', b'"NES\x1a"')
        self.assert_rejected(files, "privacy-raw-content")

    def test_report_home_path_rejected(self):
        files = complete_with_frames()
        document = json.loads(files["report.json"])
        document["profile"] = "~/secret"
        files["report.json"] = json.dumps(document).encode("utf-8")
        self.assert_rejected(files, "privacy-home-path")

    def test_report_credential_token_rejected(self):
        files = complete_with_frames()
        document = json.loads(files["report.json"])
        document["events"][0]["event_type"] = "api_key"
        files["report.json"] = json.dumps(document).encode("utf-8")
        self.assert_rejected(files, "privacy-credential")

    def test_report_machine_identifier_rejected(self):
        files = complete_with_frames()
        document = json.loads(files["report.json"])
        document["profile"] = "session123456789012"
        files["report.json"] = json.dumps(document).encode("utf-8")
        self.assert_rejected(files, "privacy-machine-identifier")

    def test_report_json_byte_bound(self):
        files = complete_with_frames()
        files["report.json"] = b"x" * (de.MAX_REPORT_BYTES + 1)
        self.assert_rejected(files, "report-file")

    def test_report_text_byte_bound(self):
        files = complete_with_frames()
        files["report.txt"] = b"x" * (de.MAX_REPORT_BYTES + 1)
        self.assert_rejected(files, "report-file")

    def test_report_bytes_push_bundle_over_bound(self):
        original = de.MAX_BUNDLE_BYTES
        de.MAX_BUNDLE_BYTES = 64
        try:
            self.assert_rejected(complete_with_frames(), "bundle-too-large")
        finally:
            de.MAX_BUNDLE_BYTES = original

    # Test 11: verifier bounds are mechanically tied to the compiled writer.
    def test_verifier_bounds_match_writer_constants(self):
        constants = load_writer_constants()
        expected = {
            "kLFDiagMaxDurationNS":
                de.MAX_DURATION_SECONDS * 1000 * 1000 * 1000,
            "kLFDiagMaxEvents": de.MAX_EVENT_COUNT,
            "kLFDiagMaxFrames": de.MAX_FRAME_PAIRS * 2,
            "kLFDiagMaxDimension": de.MAX_IMAGE_DIMENSION,
            "kLFDiagMaxImageBytes": de.MAX_IMAGE_BYTES,
            "kLFDiagMaxEventsDocBytes": de.MAX_EVENTS_BYTES,
            "kLFDiagMaxBundleBytes": de.MAX_BUNDLE_BYTES,
            "kLFDiagFailureMaxEvents": de.MAX_FAILURE_EVENT_COUNT,
            "kLFDiagReportMaxEvents": de.MAX_REPORT_EVENTS,
            "kLFDiagMaxReportBytes": de.MAX_REPORT_BYTES,
        }
        for name, verifier_value in expected.items():
            self.assertIn(name, constants,
                          "%s is missing from LFHostDiagnostics.m" % name)
            writer_value = parse_writer_expression(constants[name], name)
            self.assertEqual(
                writer_value, verifier_value,
                "%s drifted: writer=%d verifier=%d"
                % (name, writer_value, verifier_value))

    def test_writer_expression_parser_rejects_non_arithmetic(self):
        with self.assertRaises(AssertionError):
            parse_writer_expression("sizeof(int)", "kLFDiagBogus")
        with self.assertRaises(AssertionError):
            parse_writer_expression("2048 + 1", "kLFDiagBogus")
        self.assertEqual(
            parse_writer_expression("UINT64_C(15000000000)", "kLFDiagX"),
            15000000000)
        self.assertEqual(
            parse_writer_expression("2U * 1024U * 1024U", "kLFDiagY"),
            2 * 1024 * 1024)


class SavedPairContractTests(unittest.TestCase):
    def setUp(self):
        self._temporary = tempfile.TemporaryDirectory()
        self.root = Path(self._temporary.name) / "saved"
        self.root.mkdir()

    def tearDown(self):
        self._temporary.cleanup()

    def pair(self, files=None):
        source = complete_zero_frames() if files is None else files
        return {
            "report.json": source["report.json"],
            "report.txt": source["report.txt"],
        }

    def verify(self, files, **kwargs):
        for item in self.root.iterdir():
            if item.is_dir():
                shutil.rmtree(item)
            else:
                item.unlink()
        write_bundle(self.root, files)
        return de.verify_saved_pair(self.root, **kwargs)

    def assert_rejected(self, files, *needles, **kwargs):
        with self.assertRaises((ValueError, OSError)) as caught:
            self.verify(files, **kwargs)
        message = str(caught.exception)
        for needle in needles:
            self.assertIn(needle, message)

    def _rewrite(self, files, mutate):
        document = json.loads(files["report.json"])
        mutate(document)
        files["report.json"] = json.dumps(document).encode("utf-8")
        try:
            files["report.txt"] = de._expected_report_text(document).encode(
                "utf-8")
        except (KeyError, TypeError):
            # A mutation that removes a required field can no longer render the
            # human report; the document reject fires before the text check.
            pass
        return files

    # Accept cases.
    def test_zero_event_pair_accepted(self):
        result = self.verify(self.pair())
        self.assertEqual(result["kind"], "capture")
        self.assertEqual(result["events"], 0)

    def test_fully_included_events_pair_accepted(self):
        result = self.verify(self.pair(complete_with_frames()))
        self.assertEqual(result["events"], 4)

    def test_unrelated_user_file_allowed(self):
        files = self.pair()
        files["notes.txt"] = b"my own notes\n"
        self.assertEqual(self.verify(files)["kind"], "capture")

    def test_failure_pair_accepted(self):
        result = self.verify(self.pair(failure_bundle()))
        self.assertEqual(result["kind"], "failure")

    def test_failure_pair_malformed_failure_rejected(self):
        files = self.pair(failure_bundle())

        def mutate(document):
            document["failure"].pop("error", None)
        self.assert_rejected(self._rewrite(files, mutate), "failure-fields")

    def test_failure_pair_missing_stage_description_rejected(self):
        files = self.pair(failure_bundle())

        def mutate(document):
            document["failure"].pop("stage_description", None)
        self.assert_rejected(self._rewrite(files, mutate), "failure-fields")

    def _truncated_tail_pair(self):
        """A capture with more recorded events than the report tail holds."""
        events = [event(seq, "input-received", advance=1, frame=1)
                  for seq in range(1, 22)]
        value = manifest(events=21, frames=0, frame_selection=False)
        document = report_document(value, events)
        return {
            "report.json": json.dumps(document).encode("utf-8"),
            "report.txt": de._expected_report_text(document).encode("utf-8"),
        }

    def test_truncated_tail_pair_accepted(self):
        result = self.verify(self._truncated_tail_pair())
        self.assertEqual(result["events"], 20)

    def test_inconsistent_included_bounds_rejected(self):
        files = self.pair()

        def mutate(document):
            document["bounds"]["events_recorded"] = 5
            document["bounds"]["events_included"] = 0
            document["timing"]["frame_total"] = 999
        self.assert_rejected(self._rewrite(files, mutate), "report-bounds")

    def test_truncated_tail_timing_tamper_rejected(self):
        files = self._truncated_tail_pair()

        def mutate(document):
            document["timing"]["frame_total"] = 999
        self.assert_rejected(
            self._rewrite(files, mutate), "report-timing-mismatch")

    def test_truncated_tail_frame_total_range_tamper_rejected(self):
        # 21 recorded, 20 included: the true frame total is 0 and the excluded
        # prefix can add at most one frame-output, so setting it to the recorded
        # event count is a tamper the truncated check must catch.
        files = self._truncated_tail_pair()

        def mutate(document):
            document["timing"]["frame_total"] = document["bounds"][
                "events_recorded"]
        self.assert_rejected(
            self._rewrite(files, mutate), "report-timing-mismatch")

    def test_truncated_tail_dropped_audio_tamper_rejected(self):
        files = self._truncated_tail_pair()

        def mutate(document):
            document["timing"]["frame_total"] = 0
            document["timing"]["dropped_audio_intervals"] = document["bounds"][
                "events_recorded"]
        self.assert_rejected(
            self._rewrite(files, mutate), "report-timing-mismatch")

    def test_truncated_tail_inflated_metric_tamper_rejected(self):
        files = self._truncated_tail_pair()

        def mutate(document):
            metric = document["timing"]["render_latency"]
            metric["sample_count"] = 100000
            metric["mean_ms"] = "999.000"
            metric["p95_ms"] = "999.000"
            metric["max_ms"] = "999.000"
        self.assert_rejected(
            self._rewrite(files, mutate), "report-timing-mismatch")

    def _truncated_frame_tail_pair(self):
        """A truncated capture whose included suffix carries frame samples."""
        events = [event(seq, "frame-output") for seq in range(1, 22)]
        value = manifest(events=21, frames=0, frame_selection=False)
        document = report_document(value, events)
        return {
            "report.json": json.dumps(document).encode("utf-8"),
            "report.txt": de._expected_report_text(document).encode("utf-8"),
        }

    def test_truncated_tail_metric_below_suffix_max_rejected(self):
        # The full sample set is a superset of the included suffix's, so the
        # reported max cannot be below the suffix's max for the same metric.
        files = self._truncated_frame_tail_pair()
        document = json.loads(files["report.json"])
        tail_timing = de.compute_timing(document["events"])
        self.assertGreater(tail_timing["frame_interval"]["sample_count"], 0)
        self.assertNotEqual(tail_timing["frame_interval"]["max_ms"], "0.000")

        def mutate(document):
            document["timing"]["frame_interval"]["max_ms"] = "0.000"
        self.assert_rejected(
            self._rewrite(files, mutate), "report-timing-mismatch")

    def test_failure_pair_missing_failure_rejected(self):
        files = self.pair(failure_bundle())

        def mutate(document):
            document.pop("failure", None)
        self.assert_rejected(self._rewrite(files, mutate), "report-failure")

    # Entry-set and permission rejects.
    def test_missing_report_txt_rejected(self):
        files = self.pair()
        del files["report.txt"]
        self.assert_rejected(files, "saved-missing-report")

    def test_missing_report_json_rejected(self):
        files = self.pair()
        del files["report.json"]
        self.assert_rejected(files, "saved-missing-report")

    def test_extra_bundle_artifact_rejected(self):
        files = self.pair()
        files["manifest.json"] = b"{}"
        self.assert_rejected(files, "saved-extra-report-artifact")

    def test_hidden_staging_entry_rejected(self):
        files = self.pair()
        files[".report.txt.123.tmp"] = b"x"
        self.assert_rejected(files, "saved-hidden-entry")

    def test_extra_report_like_name_rejected(self):
        files = self.pair()
        files["report.csv"] = b"x"
        self.assert_rejected(files, "saved-extra-report-artifact")

    def test_symlinked_report_rejected(self):
        files = self.pair()
        write_bundle(self.root, files)
        target = self.root / "report.json"
        target.unlink()
        outside = Path(self._temporary.name) / "outside.json"
        outside.write_bytes(files["report.json"])
        os.chmod(outside, 0o600)
        os.symlink(outside, target)
        with self.assertRaises(OSError):
            de.verify_saved_pair(self.root)

    def test_group_readable_report_rejected(self):
        files = self.pair()
        write_bundle(self.root, files)
        os.chmod(self.root / "report.txt", 0o644)
        with self.assertRaisesRegex(ValueError, "report-file"):
            de.verify_saved_pair(self.root)

    def test_over_limit_report_rejected(self):
        files = self.pair()
        files["report.json"] = b"x" * (de.MAX_REPORT_BYTES + 1)
        self.assert_rejected(files, "report-file")

    # JSON and schema rejects.
    def test_duplicate_key_rejected(self):
        files = self.pair()
        files["report.json"] = b'{"kind":"capture","kind":"capture"}'
        self.assert_rejected(files, "duplicate-json-key")

    def test_nan_rejected(self):
        files = self.pair()
        files["report.json"] = files["report.json"].replace(
            b'"frame_total": 0', b'"frame_total": NaN')
        self.assert_rejected(files, "non-finite-number")

    def test_wrong_schema_rejected(self):
        self.assert_rejected(
            self._rewrite(self.pair(), lambda d: d.update(report_schema=2)),
            "report-schema")

    def test_unknown_key_rejected(self):
        self.assert_rejected(
            self._rewrite(self.pair(), lambda d: d.update(extra=1)),
            "report-fields")

    def test_missing_key_rejected(self):
        self.assert_rejected(
            self._rewrite(self.pair(), lambda d: d.pop("timing")),
            "report-fields")

    def test_foreign_kind_rejected(self):
        self.assert_rejected(
            self._rewrite(self.pair(), lambda d: d.update(kind="bogus")),
            "report-kind")

    def test_malformed_bounds_rejected(self):
        self.assert_rejected(
            self._rewrite(
                self.pair(),
                lambda d: d["bounds"].update(max_frames=99)),
            "report-bounds")

    def test_events_bounds_mismatch_rejected(self):
        def mutate(document):
            document["bounds"]["events_recorded"] = 1
            document["bounds"]["events_included"] = 1
        self.assert_rejected(
            self._rewrite(self.pair(), mutate),
            "report-events")

    def test_timing_mismatch_when_all_included_rejected(self):
        def mutate(document):
            document["timing"]["frame_total"] = 5
        self.assert_rejected(
            self._rewrite(self.pair(complete_with_frames()), mutate),
            "report-timing-mismatch")

    def test_report_text_mismatch_rejected(self):
        files = self.pair()
        files["report.txt"] = files["report.txt"] + b"extra line\n"
        self.assert_rejected(files, "report-text")

    # Privacy rejects.
    def test_content_sentinel_rejected(self):
        files = self.pair()
        files["report.txt"] = files["report.txt"] + b"mario.nes\n"
        self.assert_rejected(files, "privacy-content-sentinel",
                             content_sentinel="mario.nes")

    def test_home_path_rejected(self):
        self.assert_rejected(
            self._rewrite(self.pair(), lambda d: d.update(profile="~/secret")),
            "privacy-home-path")

    def test_credential_token_rejected(self):
        self.assert_rejected(
            self._rewrite(self.pair(), lambda d: d.update(profile="api_key")),
            "privacy-credential")

    def test_ansi_rejected(self):
        files = self.pair()
        files["report.txt"] = files["report.txt"] + b"\x1b[31mred\x1b[0m\n"
        self.assert_rejected(files, "privacy-ansi")

    def test_control_character_rejected(self):
        files = self.pair()
        files["report.txt"] = files["report.txt"] + b"bad\x00byte\n"
        self.assert_rejected(files, "privacy-control-character")


if __name__ == "__main__":
    unittest.main(verbosity=2)

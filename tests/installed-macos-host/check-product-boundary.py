#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Inspect the built player bundle and calibrate its rejection checks."""

from __future__ import annotations

import argparse
import copy
import json
import os
import plistlib
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path


class BoundaryFailure(Exception):
    def __init__(self, category: str, detail: str) -> None:
        super().__init__(detail)
        self.category = category


TEST_DEFINITIONS = (
    "LF_MACOS_HOST_TESTING",
    "LF_HOST_SESSION_TESTING",
    "LF_CONTENT_READER_TESTING",
    "LF_AUDIO_OUTPUT_TESTING",
)
CORE_WAVE_OPEN_ARGUMENTS = ("--content", "--genesis-sram")
FORBIDDEN_ARGUMENTS = (
    "--test-core-wave-open-request",
    "--test-core-wave-admission",
    "--test-colecoloco-admission",
    "--test-panel-flow",
    "--test-cli-retry",
    "--test-scheduler-retry",
    "--test-drain-close",
    "--test-drain-quit",
    "--test-result-file",
    "--test-production-view",
    "--test-profile-player",
    "--test-player-full-screen",
    "--test-nes-playback",
    "--test-nes-replay",
    "--test-validate-nes-replay-context",
    "--test-nes-interaction",
    "--test-diagnostics",
    "--test-screenshot",
    "--test-screenshot-root",
    "--test-video",
    "--test-video-root",
    "--test-video-duration-seconds",
    "--test-video-size-bytes",
    "--test-video-replacement-content",
)
FORBIDDEN_SELECTORS = (
    "startCoreWaveAdmissionJourney",
    "coreWaveAdmissionTick:",
    "finishCoreWaveAdmission:",
    "failCoreWaveAdmission:",
    "restoreCoreWaveTestForegroundIfOwned",
    "verifyCoreWavePresentationForSession:frame:",
    "lf_write_core_wave_production_capture",
    "initWithManualRendering:requirePlaybackEvidence:lockFreeCheckOverride:",
    "startManualRendering",
    "renderManualFrames:toBuffer:error:",
    "liveEvidenceMarker",
    "initWithHooks:",
    "initWithFrameHandler:callbackQueue:clock:observer:outputAllocator:audioOutput:",
)
FORBIDDEN_WRITER_MARKERS = (
    "lf_test_core_wave_admission",
    "lf_test_result_path",
    "lf_test_progress_path",
    "could not write native host smoke result",
    "installed_macos_host: picker=",
    "installed_macos_host: cli=",
    "installed_macos_host: scheduler=",
    "installed_macos_host: audio=system",
    "diagnostics-test: ",
)
REQUIRED_DIAGNOSTICS_COPY = (
    "Start Diagnostics",
    "Stop Diagnostics",
    "Diagnostics: Recording",
    "libfuturo/diagnostics",
    "Dismiss Error",
    "Inspect Incomplete Diagnostics",
    "Copy Support Report",
    "Save Support Report",
    "Delete All Local Diagnostics",
    "Take Screenshot",
    "Copy Screenshot",
    "Screenshot saved as",
    "Start Video Recording",
    "Stop Video Recording",
    "Recording saved as",
    "Saving recording…",
    "Recording unavailable: folder could not be written",
    "Recording could not be saved: not enough space",
    "Recording could not be saved",
    "Stop diagnostics before recording video",
    "Stop video recording before starting diagnostics",
    "(10-minute limit reached)",
    "(2 GB limit reached)",
    "Video recording paused",
    "%@ elapsed",
    "● Recording",
    "● Diagnostics: Recording",
)
# Labels that are substrings of other copy ("Video recording paused"), so only a
# complete NUL-delimited literal proves they are still present.
REQUIRED_WHOLE_LITERALS = (
    "Video recording",
)
REQUIRED_DIAGNOSTICS_SELECTORS = (
    "toggleDiagnostics:",
    "setDiagnosticsObserver:",
    "inspectIncompleteDiagnostics:",
    "copySupportReport:",
    "saveSupportReport:",
    "deleteAllLocalDiagnostics:",
    "takeScreenshot:",
    "copyScreenshot:",
    "revealLastScreenshot:",
    "toggleVideoRecording:",
    "startVideoRecording",
    "stopVideoRecordingByUser:",
    "canStartVideoRecording",
    "canStopVideoRecording",
    "revealLastVideoRecording:",
    # The shipped product must reference the real Finder reveal API, not only
    # the test-mode recorder. Test mode suppresses the call, so the positive
    # binary/disassembly assertion is the static evidence for the product path.
    "activateFileViewerSelectingURLs:",
)
CRASH_HANDLER_MARKERS = (
    "Crashpad",
    "Breakpad",
    "PLCrashReporter",
    "Sentry",
    "NSExceptionHandler",
    "NSSetUncaughtExceptionHandler",
)
CAPTURE_FRAMEWORK_MARKERS = (
    "ScreenCaptureKit",
)
CAPTURE_SYMBOL_MARKERS = (
    "ScreenCaptureKit",
    "CGDisplayStream",
    "CGWindowListCreateImage",
    "AVCaptureScreenInput",
    "AVCaptureMovieFileOutput",
    "AVCaptureSession",
    "AVCaptureVideoDataOutput",
    "AVCaptureAudioDataOutput",
)
# The product may encode its own frames with AVFoundation's offline
# AVAssetWriter, but must never gain a capture input. These imports and
# selectors are the positive proof that the offline encoder is present.
REQUIRED_VIDEO_ENCODER_CLASSES = (
    "_OBJC_CLASS_$_AVAssetWriter",
    "_OBJC_CLASS_$_AVAssetWriterInput",
    "_OBJC_CLASS_$_AVAssetWriterInputPixelBufferAdaptor",
)
REQUIRED_VIDEO_ENCODER_SELECTORS = (
    "appendSampleBuffer:",
    "appendPixelBuffer:withPresentationTime:",
    "markAsFinished",
    "finishWritingWithCompletionHandler:",
)
NETWORK_SYMBOL_MARKERS = (
    "nw_listener",
    "nw_connection",
    "CFNetwork",
    "NSURLSession",
    "URLSession",
    "uploadTask",
    "downloadTask",
    "dataTask",
    "NSURLConnection",
    "_socket",
    "_listen",
    "_accept",
    "_bind",
)
FORBIDDEN_HOST_TEST_PROPERTY = re.compile(
    r"(?<![A-Za-z0-9_])(?:"
    r"test[A-Z][A-Za-z0-9_]*|setTest[A-Z][A-Za-z0-9_]*|"
    r"contentPath|setContentPath|closeAfterPresentations|"
    r"setCloseAfterPresentations|exitCode|setExitCode|"
    r"completedPresentations"
    r")(?![A-Za-z0-9_])|"
    r"(?<![A-Za-z0-9_])V_(?:"
    r"test[A-Z][A-Za-z0-9_]*|contentPath|closeAfterPresentations|exitCode"
    r")(?![A-Za-z0-9_])"
)
FORBIDDEN_HOST_TEST_IVAR = re.compile(
    r"(?<![A-Za-z0-9_])_(?:test[A-Z][A-Za-z0-9_]*|"
    r"productionViewCheckFinished|productionViewFailureStarted|"
    r"productionInputSampled|productionInputSeedSeen|"
    r"audioPlaybackWaitScheduled|audioPlaybackWaitDeadline|"
    r"completedPresentations)(?![A-Za-z0-9_])"
)
FORBIDDEN_TEST_PROGRESS_MARKERS = (
    "announcement: count=%lu text=%@",
    "app-start: ",
    "drain-barrier: ",
    "drain-request: ",
    "drain-open-action: ",
    "production-view: ",
    "test-assertion-failed: ",
    "test-assertion-passed: ",
    "panel-result: ",
    "replacement-",
    "profile-replacement-",
    "installed_macos_host: ",
    "screenshot-test: ",
    "native-screenshot",
    "video-test: ",
    "native-video-recording",
    "core-wave-admission:",
    "core-wave-capture-request:",
)
REQUIRED_NOTICES = (
    "Resources/Notices/LibFuturo/LICENSE",
    "Resources/Notices/Muhtari/LICENSE",
    "Resources/Notices/Muhtari/THIRD-PARTY-NOTICES.md",
    "Resources/Notices/MUHTARI-PALETTE-NOTICES.md",
)
DUAL_PROFILE_NOTICES = (
    "Resources/Notices/GabbaBoy/LICENSE",
    "Resources/Notices/GabbaBoy/THIRD_PARTY_NOTICES.md",
)
CORE_WAVE_NOTICES = (
    "Resources/Notices/Cogmaster/LICENSE",
    "Resources/Notices/Cogmaster/THIRD-PARTY-NOTICES.md",
    "Resources/Notices/Cogmaster/PROVENANCE-NOTE.md",
    "Resources/Notices/Genewhip/LICENSE",
    "Resources/Notices/Genewhip/SingleStepTests-LICENSE",
    "Resources/Notices/Genewhip/THIRD-PARTY-ymfm.txt",
)
WAVE2_NOTICES = {
    "twentysixhundo": (
        "Resources/Notices/twentysixhundo/LICENSE",
        "Resources/Notices/twentysixhundo/NOTICE",
    ),
    "colecoloco": (
        "Resources/Notices/colecoloco/LICENSE",
        "Resources/Notices/colecoloco/NOTICE",
        "Resources/Notices/colecoloco/THIRD-PARTY-NOTICES.md",
        "Resources/Notices/colecoloco/third_party/NOTICE.z80",
    ),
}
WAVE2_PROVIDERS = {
    "wave2-atari": ("twentysixhundo",),
    "wave2-coleco": ("colecoloco",),
    "wave2": ("twentysixhundo", "colecoloco"),
}
CORE_WAVE_PROFILES = ("core-wave", *WAVE2_PROVIDERS)
EXPERIMENTAL_NES_NOTICES = (
    "Resources/Notices/Nesturbator/LICENSE",
    "Resources/Notices/Nesturbator/THIRD-PARTY-NOTICES.md",
    "Resources/Notices/Nesturbator/DABG-ZLIB-LICENSE.txt",
)
ACCEPTED_ROM_SUFFIXES = frozenset({
    ".a78", ".gb", ".gbc", ".sms", ".gg", ".md", ".gen", ".bin",
    ".nes", ".rom", ".a26", ".col",
})
PRODUCT_PROFILES = {
    "api7": {
        "bundle_name": "LibFuturo",
        "bundle_directory": "libfuturo_player.app",
        "bundle_identifier": "org.libfuturo.player",
        "executable": "libfuturo_player",
        "target": "libfuturo_player",
    },
    "pal": {
        "bundle_name": "LibFuturo PAL",
        "bundle_directory": "LibFuturo PAL.app",
        "bundle_identifier": "org.libfuturo.player.pal",
        "executable": "LibFuturo PAL",
        "target": "libfuturo_pal_player",
    },
    "nes-experimental": {
        "bundle_name": "LibFuturo",
        "bundle_directory": "libfuturo_player.app",
        "bundle_identifier": "org.libfuturo.player",
        "executable": "libfuturo_player",
        "target": "libfuturo_player",
    },
}
for profile in CORE_WAVE_PROFILES:
    PRODUCT_PROFILES[profile] = PRODUCT_PROFILES["api7"]
PRODUCT_SOURCES = (
    "LFHostApplication.m",
    "LFHostSession.m",
    "LFContentReader.m",
    "LFAudioOutput.m",
    "LFHostDiagnostics.m",
    "LFHostDiagnosticsStore.m",
    "LFSupportReportExport.m",
    "LFHostCapture.m",
    "LFHostCaptureFiles.m",
    "LFHostVideoWriter.m",
    "LFHostVideoRecorder.m",
)
# Capture privacy contract. The four capture sources must not log, read an
# account identity, or write media metadata. The application delegate is large
# and logs elsewhere, so only its capture status and start methods are checked.
CAPTURE_SOURCES = (
    "LFHostCapture.m",
    "LFHostCaptureFiles.m",
    "LFHostVideoWriter.m",
    "LFHostVideoRecorder.m",
)
CAPTURE_APPLICATION_SOURCE = "LFHostApplication.m"
CAPTURE_SOURCE_FORBIDDEN = (
    ("capture-privacy-log",
     re.compile(r"\b(?:NSLog|NSLogv|os_log\w*|fprintf|printf)\b")),
    ("capture-privacy-account",
     re.compile(r"\b(?:NSUserName|NSFullUserName|getpwuid\w*)\b")),
    ("capture-privacy-metadata",
     re.compile(r"\b(?:AVMetadataItem|AVMutableMetadataItem|setMetadata)\b|"
                r"\.metadata\s*=(?!=)")),
)
CAPTURE_STATUS_METHODS = (
    ("publishScreenshotSavedStatusForFileURL:", True),
    ("presentScreenshotFailure:", False),
    ("publishVideoSavedStatusForFileURL:", True),
    ("presentVideoRecordingFailure:", False),
)
PATH_BEARING_USE = re.compile(
    r"\.path\b|\bpath\s*\]|\babsoluteString\b|\brelativePath\b|"
    r"\bfileSystemRepresentation\b|\blocalizedDescription\b"
)
CONTENT_IDENTITY_USES = ("contentBasename", "contentPath")
PATH_LITERALS = ("/Users/", "/home/", "/private/var/folders/")
ACCOUNT_SYMBOLS = re.compile(
    r"(?<![A-Za-z0-9_])_(?:NSUserName|NSFullUserName|getpwuid|getpwuid_r|"
    r"getlogin)(?![A-Za-z0-9_])"
)
METADATA_MARKERS = (
    "_OBJC_CLASS_$_AVMetadataItem",
    "_OBJC_CLASS_$_AVMutableMetadataItem",
    "setMetadata:",
    "metadataItems",
)


def require(condition: bool, category: str, detail: str) -> None:
    if not condition:
        raise BoundaryFailure(category, detail)


def method_disassembly(disassembly: str, selector: str) -> str | None:
    label = f"-[LFHostApplicationDelegate {selector}]:"
    start = disassembly.find(label)
    if start < 0:
        return None
    body_start = start + len(label)
    next_method = re.search(
        r"(?m)^-\[LFHostApplicationDelegate .+\]:$", disassembly[body_start:]
    )
    body_end = body_start + next_method.start() if next_method else len(disassembly)
    return disassembly[body_start:body_end]


def require_call(method: str | None, selector: str, category: str,
                 detail: str) -> None:
    require(method is not None and f"_objc_msgSend${selector}" in method,
            category, detail)


def binary_contains(binary: bytes, text: str) -> bool:
    """Match an Objective-C literal stored as UTF-8 or UTF-16 (either byte order)."""
    return (text.encode("utf-8") in binary or
            text.encode("utf-16-le") in binary or
            text.encode("utf-16-be") in binary)


def strip_binary_literal(binary: bytes, text: str) -> bytes:
    """Remove every encoding of a literal, matching binary_contains."""
    for encoded in (text.encode("utf-8"), text.encode("utf-16-le"),
                    text.encode("utf-16-be")):
        binary = binary.replace(encoded, b"")
    return binary


def require_absent_capture_network(linked_text: str,
                                   symbols_text: str) -> None:
    for marker in CAPTURE_FRAMEWORK_MARKERS:
        require(marker not in linked_text, "binary-capture-network",
                "product links a system screen-capture framework")
    for marker in CAPTURE_SYMBOL_MARKERS:
        require(marker not in symbols_text, "binary-capture-network",
                "product references a system screen-capture symbol")
    for marker in NETWORK_SYMBOL_MARKERS:
        require(marker not in symbols_text, "binary-capture-network",
                "product references a network or socket listener symbol")


def require_video_encoder(symbols_text: str, literal_bytes: bytes) -> None:
    """Prove the offline AVAssetWriter encoder is linked into the product.

    Permitting AVFoundation is only safe if the product imports the offline
    writer classes and references the append/finish selectors; otherwise the
    removed framework marker could hide a capture-only AVFoundation build.
    """
    for klass in REQUIRED_VIDEO_ENCODER_CLASSES:
        require(klass in symbols_text, "binary-video-encoder",
                f"product does not import the offline encoder class: {klass}")
    for selector in REQUIRED_VIDEO_ENCODER_SELECTORS:
        require(binary_contains(literal_bytes, selector), "binary-video-encoder",
                f"product binary lacks the offline encoder selector: {selector}")


def require_absent_crash_handler(binary_strings: bytes | str,
                                 linked_text: str,
                                 symbols_text: str = "") -> None:
    strings = (binary_strings.decode("utf-8", errors="replace")
               if isinstance(binary_strings, (bytes, bytearray))
               else binary_strings)
    for marker in CRASH_HANDLER_MARKERS:
        require(marker not in strings and marker not in linked_text
                and marker not in symbols_text,
                "binary-crash-handler",
                f"product contains a crash-handler marker: {marker}")


# Methods the product must implement that run during an ordinary launch. A
# missing method (for example, a renamed `startHost`) must fail closed rather
# than silently removing half of the launch-idle proof.
LAUNCH_REQUIRED_METHODS = ("applicationDidFinishLaunching:", "startHost")
# Further lifecycle entry points that may fire during a launch. The product
# does not currently implement them, but if a future build adds one it must
# stay idle too: a capture started from any of these is a launch-time capture.
LAUNCH_OPTIONAL_METHODS = (
    "applicationWillFinishLaunching:",
    "applicationDidBecomeActive:",
)


def require_launch_idle(disassembly: str) -> None:
    capture_symbol = "_objc_msgSend$startDiagnosticsCapture"
    toggle_symbol = "_objc_msgSend$toggleDiagnostics:"
    forbidden_symbols = (
        capture_symbol,
        toggle_symbol,
        "_objc_msgSend$diagnosticsRootURLCreatingIfNeeded:",
        "_objc_msgSend$takeScreenshot:",
        "_objc_msgSend$copyScreenshot:",
        "_objc_msgSend$saveScreenshotForSurface:profileToken:directoryURL:completion:",
        "_objc_msgSend$toggleVideoRecording:",
        "_objc_msgSend$startVideoRecording",
        "_objc_msgSend$appendPixelBuffer:withPresentationTime:",
    )
    for method in LAUNCH_REQUIRED_METHODS:
        body = method_disassembly(disassembly, method)
        require(body is not None, "binary-launch-capture",
                f"{method} has no compiled implementation")
        for forbidden in forbidden_symbols:
            require(forbidden not in body, "binary-launch-capture",
                    f"{method} references {forbidden} at launch")
    for method in LAUNCH_OPTIONAL_METHODS:
        body = method_disassembly(disassembly, method)
        if body is None:
            continue
        for forbidden in forbidden_symbols:
            require(forbidden not in body, "binary-launch-capture",
                    f"{method} references {forbidden} at launch")
    total = disassembly.count(capture_symbol)
    toggle = method_disassembly(disassembly, "toggleDiagnostics:")
    require(toggle is not None, "binary-launch-capture",
            "toggleDiagnostics: has no compiled implementation")
    require(total == 1, "binary-launch-capture",
            f"expected exactly one {capture_symbol} reference, found {total}")
    require(toggle.count(capture_symbol) == 1, "binary-launch-capture",
            f"{capture_symbol} is not referenced only from toggleDiagnostics:")
    # The product reaches the action through the menu item's selector, not a
    # message send, so any compiled `toggleDiagnostics:` send is an unexpected
    # (launch-time or callback) capture start.
    toggle_calls = disassembly.count(toggle_symbol)
    require(toggle_calls == 0, "binary-launch-capture",
            f"unexpected {toggle_symbol} reference outside menu setup, found "
            f"{toggle_calls}")
    # Video recording is menu-only: the recorder start is reached through the
    # toggle action exactly once, and no lifecycle method sends the toggle.
    video_toggle_symbol = "_objc_msgSend$toggleVideoRecording:"
    video_start_symbol = "_objc_msgSend$startVideoRecording"
    video_toggle_calls = disassembly.count(video_toggle_symbol)
    require(video_toggle_calls == 0, "binary-launch-capture",
            f"unexpected {video_toggle_symbol} reference, found "
            f"{video_toggle_calls}")
    video_start_calls = disassembly.count(video_start_symbol)
    require(video_start_calls == 1, "binary-launch-capture",
            f"expected exactly one {video_start_symbol} reference, found "
            f"{video_start_calls}")
    video_toggle = method_disassembly(disassembly, "toggleVideoRecording:")
    require(video_toggle is not None and video_start_symbol in video_toggle,
            "binary-launch-capture",
            f"{video_start_symbol} is not referenced from toggleVideoRecording:")


def source_code(path: Path) -> str:
    """Source text with comments removed, so a comment cannot satisfy a check."""
    return re.sub(
        r"""("(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*')|//[^\n]*|/\*.*?\*/""",
        lambda match: match.group(1) or " ",
        path.read_text(encoding="utf-8"),
        flags=re.DOTALL,
    )


def method_definition(selector: str) -> re.Pattern[str]:
    """Match a method header up to its opening brace, not a declaration."""
    boundary = "" if selector.endswith(":") else r"(?![A-Za-z0-9_:])"
    return re.compile(
        r"(?m)^- \([^)]*\)" + re.escape(selector) + boundary + r"[^;{]*\{"
    )


def method_source(code: str, selector: str, category: str) -> str:
    match = method_definition(selector).search(code)
    require(match is not None, category,
            f"{CAPTURE_APPLICATION_SOURCE}: method not found: {selector}")
    end = re.compile(r"(?m)^\}").search(code, match.end())
    require(end is not None, category,
            f"{CAPTURE_APPLICATION_SOURCE}: method has no end: {selector}")
    return code[match.start():end.end()]


def inspect_capture_application(path: Path) -> None:
    code = source_code(path)
    for selector, names_file in CAPTURE_STATUS_METHODS:
        body = method_source(code, selector, "capture-privacy-user-string")
        require(PATH_BEARING_USE.search(body) is None,
                "capture-privacy-user-string",
                f"{CAPTURE_APPLICATION_SOURCE}: {selector} uses a path-bearing value")
        require(not names_file or "lastPathComponent" in body,
                "capture-privacy-user-string",
                f"{CAPTURE_APPLICATION_SOURCE}: {selector} does not name the file "
                "by its basename")
    # Checked in source: ivar names never appear in disassembly.
    start = method_source(code, "startVideoRecording",
                          "capture-content-dependence")
    require("captureProfileToken" in start
            and not any(use in start for use in CONTENT_IDENTITY_USES),
            "capture-content-dependence",
            f"{CAPTURE_APPLICATION_SOURCE}: startVideoRecording must configure "
            "capture from the profile token, not the content identity")


def inspect_capture_privacy(sources: dict[str, Path]) -> None:
    """Check each capture source present in the basename-to-path mapping."""
    for name in CAPTURE_SOURCES:
        if name not in sources:
            continue
        code = source_code(sources[name])
        for category, pattern in CAPTURE_SOURCE_FORBIDDEN:
            require(pattern.search(code) is None, category,
                    f"{name}: forbidden use in a capture source")
        if name == "LFHostCaptureFiles.m":
            require("LibFuturo-" in code, "capture-name",
                    f"{name}: neutral LibFuturo- naming prefix is missing")
            for mode in ("0600", "0700"):
                require(re.search(rf"\b{mode}\b", code) is not None,
                        "capture-permissions",
                        f"{name}: private mode {mode} is missing")
        if name == "LFHostVideoRecorder.m":
            require(re.search(r"\b0600\b", code) is not None,
                    "capture-permissions",
                    f"{name}: private mode 0600 is missing")
    if CAPTURE_APPLICATION_SOURCE in sources:
        inspect_capture_application(sources[CAPTURE_APPLICATION_SOURCE])


def capture_source_paths(
        product_records: list[tuple[Path, str]]) -> dict[str, Path]:
    paths = {}
    for name in CAPTURE_SOURCES + (CAPTURE_APPLICATION_SOURCE,):
        path = next((source for source, _ in product_records
                     if source.name == name), None)
        require(path is not None and path.is_file(), "compile-records",
                f"product capture source is missing from the record: {name}")
        paths[name] = path
    return paths


def product_compile_records(entries: list[dict[str, object]],
                            target: str) -> list[tuple[Path, str]]:
    records = []
    for entry in entries:
        command = compile_command_text(entry)
        target_record = str(entry.get("output", "")) or command
        if f"CMakeFiles/{target}.dir" in target_record:
            source = (Path(str(entry.get("directory", ""))) /
                      str(entry.get("file", "")))
            records.append((source, command))
    return records


def require_no_path_literal(strings_output: bytes,
                            literal_bytes: bytes) -> None:
    """Reject home and temporary path literals.

    UTF-8 is matched in strings(1) output only: the whole file also holds the
    linker's debug-map paths. UTF-16 literals are matched in the file bytes.
    """
    for literal in PATH_LITERALS:
        require(literal.encode("utf-8") not in strings_output
                and literal.encode("utf-16-le") not in literal_bytes
                and literal.encode("utf-16-be") not in literal_bytes,
                "capture-privacy-path",
                f"product binary holds a path literal: {literal}")


def require_no_capture_identity(symbols_text: str,
                                binary_strings: bytes) -> None:
    require(ACCOUNT_SYMBOLS.search(symbols_text) is None,
            "capture-privacy-account",
            "product imports an account identity symbol")
    strings = binary_strings.decode("utf-8", errors="replace")
    for marker in METADATA_MARKERS:
        require(marker not in symbols_text and marker not in strings,
                "capture-privacy-metadata",
                f"product references media metadata: {marker}")


def require_video_method(disassembly: str) -> None:
    """The video menu/reveal methods are compiled with the product behaviour."""
    reveal = method_disassembly(disassembly, "revealLastVideoRecording:")
    require(reveal is not None, "binary-video-method",
            "revealLastVideoRecording: has no compiled implementation")
    require_call(reveal, "activateFileViewerSelectingURLs:",
                 "binary-video-method",
                 "revealLastVideoRecording: does not call the Finder reveal API")
    menu = method_disassembly(disassembly, "validateMenuItem:")
    require(menu is not None, "binary-video-method",
            "validateMenuItem: has no compiled implementation")
    require_call(menu, "canStartVideoRecording", "binary-video-method",
                 "validateMenuItem: does not validate the Start Video item")
    require_call(menu, "canStopVideoRecording", "binary-video-method",
                 "validateMenuItem: does not validate the Stop Video item")
    saved = method_disassembly(disassembly,
                               "publishVideoSavedStatusForFileURL:reason:")
    require_call(saved, "lastPathComponent", "capture-privacy-user-string",
                 "publishVideoSavedStatusForFileURL:reason: does not name the "
                 "file by its basename")


def require_video_lifecycle(disassembly: str) -> None:
    """Open and drain both reach the bounded video finalize."""
    finalize = (
        "_objc_msgSend$finalizeVideoRecordingWithReason:deadline:completion:"
    )
    require(method_disassembly(disassembly, "requestDrainWithCompletion:")
            is not None, "binary-video-lifecycle",
            "requestDrainWithCompletion: has no compiled implementation")
    require(method_disassembly(disassembly, "beginOpenContentAtPath:")
            is not None, "binary-video-lifecycle",
            "beginOpenContentAtPath: has no compiled implementation")
    require(disassembly.count(finalize) >= 2, "binary-video-lifecycle",
            "open and drain do not both reference the video finalize")


def inspect_product_behavior(executable: Path, binary_strings: bytes,
                             dual_profile: bool,
                             experimental_nes: bool,
                             literal_bytes: bytes | None = None,
                             symbols_text: str = "") -> None:
    disassembly_result = subprocess.run(
        ["/usr/bin/otool", "-tvV", str(executable)],
        capture_output=True,
        text=True,
        check=False,
    )
    require(disassembly_result.returncode == 0,
            "product-disassembly", "could not inspect product executable methods")
    disassembly = disassembly_result.stdout
    strings = binary_strings.decode("utf-8", errors="replace")
    literal_bytes = literal_bytes if literal_bytes is not None else binary_strings

    for copy in REQUIRED_DIAGNOSTICS_COPY:
        require(binary_contains(literal_bytes, copy),
                "binary-diagnostics-copy",
                f"approved diagnostics copy is missing: {copy}")
    for copy in REQUIRED_WHOLE_LITERALS:
        require(b"\0" + copy.encode("utf-8") + b"\0" in literal_bytes,
                "binary-diagnostics-copy",
                f"approved diagnostics copy is missing: {copy}")
    for selector in REQUIRED_DIAGNOSTICS_SELECTORS:
        require(binary_contains(literal_bytes, selector),
                "binary-diagnostics-selector",
                f"required diagnostics selector is missing: {selector}")

    require_video_encoder(symbols_text, literal_bytes)

    toggle = method_disassembly(disassembly, "toggleDiagnostics:")
    require(toggle is not None, "binary-diagnostics-method",
            "toggleDiagnostics: has no compiled implementation")
    require_call(toggle, "stopDiagnosticsByUser", "binary-diagnostics-method",
                 "toggleDiagnostics: does not stop an active capture")
    require_call(toggle, "startDiagnosticsCapture", "binary-diagnostics-method",
                 "toggleDiagnostics: does not start a capture")
    stop = method_disassembly(disassembly, "stopDiagnosticsByUser")
    require(stop is not None and
            "_objc_msgSend$finalizeDiagnosticsWithReason:status:announce:reveal:clearObserver:"
            in stop,
            "binary-diagnostics-method",
            "stopDiagnosticsByUser does not finalize and reveal the bundle")
    reveal = method_disassembly(disassembly, "revealDiagnosticsBundleURL:")
    require(reveal is not None, "binary-diagnostics-method",
            "revealDiagnosticsBundleURL: has no compiled implementation")
    require_call(reveal, "activateFileViewerSelectingURLs:",
                 "binary-diagnostics-method",
                 "revealDiagnosticsBundleURL: does not call the Finder reveal API")
    menu = method_disassembly(disassembly, "validateMenuItem:")
    require_call(menu, "canStopDiagnostics", "binary-diagnostics-method",
                 "validateMenuItem: does not validate the Stop Diagnostics item")
    require_call(menu, "canStartDiagnostics", "binary-diagnostics-method",
                 "validateMenuItem: does not validate the Start Diagnostics item")
    require(menu is not None and "_objc_msgSend$setTitle:" in menu,
            "binary-diagnostics-method",
            "validateMenuItem: does not update the diagnostics menu title")
    require("_objc_msgSend$setDiagnosticsObserver:" in disassembly,
            "binary-diagnostics-method",
            "the diagnostics observer seam is not reachable from the product")

    support_controls = (
        ("inspectIncompleteDiagnostics:", "revealDiagnosticsBundleURL:",
         "Inspect Incomplete Diagnostics does not reveal the bundle"),
        ("copySupportReport:", "performSupportReportCopy",
         "Copy Support Report does not copy the report pair"),
        ("saveSupportReport:", "presentSavePanel",
         "Save Support Report does not present the save panel"),
        ("deleteAllLocalDiagnostics:", "deleteAllBundlesUnderRootURL:",
         "Delete All Local Diagnostics does not delete the bundles"),
    )
    for selector, call, detail in support_controls:
        body = method_disassembly(disassembly, selector)
        require(body is not None, "binary-diagnostics-method",
                f"{selector} has no compiled implementation")
        require_call(body, call, "binary-diagnostics-method", detail)
        require_call(body, "disarmDeleteAll", "binary-diagnostics-method",
                     f"{selector} does not disarm the pending delete")

    require_launch_idle(disassembly)
    require_video_method(disassembly)
    require_video_lifecycle(disassembly)

    require("initWithFrameHandler:callbackQueue:clock:observer:outputAllocator:audioOutput:"
            not in disassembly, "binary-test-selector",
            "product disassembly references the forbidden test initializer")

    show_error = method_disassembly(disassembly, "showOpenError:")
    require(show_error is not None and
            len(re.findall(r"(?m)^[0-9a-fA-F]{16}\s+", show_error)) >= 30,
            "product-alert", "showOpenError: has no compiled alert implementation")
    for copy in ("Could not open content", "Dismiss Error"):
        require(copy in strings, "product-alert-copy",
                "approved failed-open title or button copy is missing")
    if dual_profile:
        expected_refusal = (
            "This app supports the selected Atari 7800, DMG, and experimental NES profiles. "
            "CGB-only content is not supported."
            if experimental_nes else
            "This app supports the selected Atari 7800 and DMG profiles. "
            "CGB-only content is not supported."
        )
        require("Content not supported" in strings and expected_refusal in strings,
                "product-alert-copy", "dual-profile CGB refusal copy is missing")
    if experimental_nes:
        for marker in (
            "Experimental NES",
            "nesturbator-ntsc-v1",
            "Nesturbator v0.1.20",
            "nominal 60/1-Hz",
        ):
            require(marker in strings, "product-profile",
                    "experimental NES profile label or host-timing limit is missing")

    require_call(show_error, "publishContentFeedback:generation:basename:announcement:",
                 "product-alert", "showOpenError: does not reset failed-open feedback")
    require_call(show_error, "postAccessibilityAnnouncement:priority:",
                 "product-alert", "showOpenError: does not announce its visible alert")
    require_call(show_error, "beginSheetModalForWindow:completionHandler:",
                 "product-alert", "showOpenError: does not present an AppKit sheet")
    require(show_error.count("_objc_msgSend$updateOpenAction") >= 2,
            "product-alert", "alert dismissal does not disable and re-enable Open")
    require_call(show_error, "restoreGameViewFocus", "product-alert",
                 "alert dismissal does not restore game-view focus")

    announcement = method_disassembly(
        disassembly, "postAccessibilityAnnouncement:priority:"
    )
    require(announcement is not None and
            "_NSAccessibilityPostNotificationWithUserInfo" in announcement,
            "product-accessibility",
            "accessibility helper does not post the native announcement")

    window_should_close = method_disassembly(disassembly, "windowShouldClose:")
    require_call(window_should_close, "requestDrainWithCompletion:",
                 "product-lifecycle",
                 "windowShouldClose: does not defer close for the session drain")
    window_will_close = method_disassembly(disassembly, "windowWillClose:")
    require_call(window_will_close, "stopObserving", "product-lifecycle",
                 "windowWillClose: does not release held input")
    should_terminate = method_disassembly(disassembly, "applicationShouldTerminate:")
    require_call(should_terminate, "requestDrainWithCompletion:",
                 "product-lifecycle",
                 "applicationShouldTerminate: does not defer quit for the session drain")
    require_call(should_terminate, "replyToApplicationShouldTerminate:",
                 "product-lifecycle",
                 "applicationShouldTerminate: does not reply after the drain")
    will_terminate = method_disassembly(disassembly, "applicationWillTerminate:")
    require_call(will_terminate, "stopObserving", "product-lifecycle",
                 "applicationWillTerminate: does not release held input")
    require_call(will_terminate, "clearFrame", "product-lifecycle",
                 "applicationWillTerminate: does not clear the rendered frame")


def inspect_bundle(bundle: Path, profile: str = "api7",
                   binary_strings_override: bytes | None = None, *,
                   path_strings_override: bytes | None = None,
                   checkout_root: Path | None = None) -> None:
    expected = PRODUCT_PROFILES[profile]
    contents = bundle / "Contents"
    plist_path = contents / "Info.plist"
    require(plist_path.is_file(), "bundle-plist", "Info.plist is missing")
    try:
        with plist_path.open("rb") as stream:
            info = plistlib.load(stream)
    except (OSError, plistlib.InvalidFileException) as error:
        raise BoundaryFailure("bundle-plist", "Info.plist is unreadable") from error

    require(info.get("CFBundleName") == expected["bundle_name"],
            "bundle-identity", "unexpected CFBundleName")
    require(info.get("CFBundleIdentifier") == expected["bundle_identifier"],
            "bundle-identity", "unexpected CFBundleIdentifier")
    executable_name = info.get("CFBundleExecutable")
    require(executable_name == expected["executable"],
            "bundle-identity", "unexpected CFBundleExecutable")
    executable = contents / "MacOS" / executable_name
    require(executable.is_file() and os.access(executable, os.X_OK),
            "bundle-executable", "named product executable is missing or not executable")

    file_result = subprocess.run(
        ["/usr/bin/file", "-b", str(executable)],
        capture_output=True,
        text=True,
        check=False,
    )
    require(file_result.returncode == 0 and "Mach-O" in file_result.stdout,
            "bundle-executable", "named executable is not a readable Mach-O file")

    dual_profile = any((contents / notice).exists()
                       for notice in DUAL_PROFILE_NOTICES)
    experimental_nes = profile == "nes-experimental"
    notices = REQUIRED_NOTICES + (DUAL_PROFILE_NOTICES if dual_profile else ()) + (
        EXPERIMENTAL_NES_NOTICES if experimental_nes else ()
    ) + (CORE_WAVE_NOTICES if profile in CORE_WAVE_PROFILES else ())
    require(profile not in CORE_WAVE_PROFILES or dual_profile,
            "bundle-notice", "core-wave product is missing its dual-profile notices")
    if profile not in CORE_WAVE_PROFILES:
        require(not any((contents / notice).exists()
                        for notice in CORE_WAVE_NOTICES),
                "bundle-notice",
                "non-core-wave product contains Cogmaster or Genewhip notices")
    providers = WAVE2_PROVIDERS.get(profile, ())
    notices += tuple(notice for provider in providers
                     for notice in WAVE2_NOTICES[provider])
    for notice in notices:
        require((contents / notice).is_file(), "bundle-notice", "required notice is missing")

    paths = [path for path in bundle.rglob("*") if path.is_file()]
    harness = [path for path in paths if
               path.name in {"installed_macos_host", "product_app_supervisor"} or
               path.name.startswith("host_") or path.name.startswith("native_smoke_")]
    require(not harness, "bundle-harness", "test harness executable entered the product bundle")
    allowed_inventory = {
        "Contents/Info.plist",
        "Contents/PkgInfo",
        f"Contents/MacOS/{expected['executable']}",
        "Contents/_CodeSignature/CodeResources",
        *(f"Contents/{notice}" for notice in notices),
    }
    inventory = {path.relative_to(bundle).as_posix() for path in paths}
    content = [path for path in paths
               if path.suffix.lower() in ACCEPTED_ROM_SUFFIXES and
               path.relative_to(bundle).as_posix() not in allowed_inventory]
    require(not content, "bundle-content", "game content entered the product bundle")
    require(inventory <= allowed_inventory, "bundle-content",
            "unexpected resource entered the content-free product bundle")

    if binary_strings_override is None:
        strings_result = subprocess.run(
            ["/usr/bin/strings", "-a", str(executable)],
            capture_output=True,
            check=False,
        )
        require(strings_result.returncode == 0,
                "binary-inspection", "could not inspect product executable strings")
        binary_strings = strings_result.stdout
        literal_bytes = executable.read_bytes()
    else:
        binary_strings = binary_strings_override
        literal_bytes = binary_strings_override
    if checkout_root is not None:
        require(str(checkout_root.resolve()).encode("utf-8") not in binary_strings,
                "checkout-path",
                "product binary contains the LibFuturo checkout path")
    forbidden_arguments = FORBIDDEN_ARGUMENTS
    if profile in CORE_WAVE_PROFILES:
        if binary_strings_override is None:
            for argument in CORE_WAVE_OPEN_ARGUMENTS:
                require(argument.encode() in binary_strings,
                        "binary-argument-control", "core-wave product lacks a public open argument")
    else:
        forbidden_arguments += CORE_WAVE_OPEN_ARGUMENTS
    if "colecoloco" in providers:
        if binary_strings_override is None:
            require(b"--colecoloco-firmware" in binary_strings,
                    "binary-argument-control", "ColecoVision firmware input is missing")
    else:
        forbidden_arguments += ("--colecoloco-firmware",)
    for marker in forbidden_arguments:
        require(marker.encode() not in binary_strings,
                "binary-argument-control", "product binary contains an application-specific argument")
    for selector in FORBIDDEN_SELECTORS:
        require(selector.encode() not in binary_strings,
                "binary-test-selector", "product binary contains a test-only selector")
    for marker in FORBIDDEN_WRITER_MARKERS:
        require(marker.encode() not in binary_strings,
                "binary-test-writer", "product binary contains a test evidence-writer marker")
    strings = binary_strings.decode("utf-8", errors="replace")
    require(FORBIDDEN_HOST_TEST_PROPERTY.search(strings) is None,
            "binary-host-test-property",
            "product binary contains a host test property or accessor")
    require(FORBIDDEN_HOST_TEST_IVAR.search(strings) is None,
            "binary-host-test-ivar",
            "product binary contains a host test ivar")
    require(not any(marker in strings
                    for marker in FORBIDDEN_TEST_PROGRESS_MARKERS),
            "binary-test-progress",
            "product binary contains a host test progress marker")

    symbols_result = subprocess.run(
        ["/usr/bin/nm", "-u", str(executable)],
        capture_output=True,
        text=True,
        check=False,
    )
    require(symbols_result.returncode == 0,
            "binary-inspection",
            "could not inspect product imported symbols")
    require_no_capture_identity(symbols_result.stdout, binary_strings)
    # A whole-file override carries debug-map paths, so the path check runs only
    # on real strings(1) output or an explicit strings-shaped override.
    if path_strings_override is not None or binary_strings_override is None:
        require_no_path_literal(
            binary_strings if path_strings_override is None
            else path_strings_override,
            executable.read_bytes())

    inspect_product_behavior(executable, binary_strings, dual_profile,
                             experimental_nes, literal_bytes,
                             symbols_result.stdout)

    signature_result = subprocess.run(
        ["/usr/bin/codesign", "--verify", "--deep", "--strict", str(bundle)],
        capture_output=True,
        text=True,
        check=False,
    )
    signature_detail = (signature_result.stderr or signature_result.stdout).strip()
    if signature_detail:
        signature_detail = f": {signature_detail}"
    require(signature_result.returncode == 0, "bundle-signature",
            "product bundle signature does not cover its final resources" +
            signature_detail)

    linked = subprocess.run(
        ["/usr/bin/otool", "-L", str(executable)],
        capture_output=True,
        text=True,
        check=False,
    )
    require(linked.returncode == 0,
            "linked-path", "could not inspect product linked load paths")
    for line in linked.stdout.splitlines()[1:]:
        path = line.strip().split(" (", 1)[0]
        require(path.startswith(("/System/Library/Frameworks/", "/usr/lib/", "@rpath/")),
                "linked-path", "product has a non-system load path")

    symbols_result = subprocess.run(
        ["/usr/bin/nm", "-u", str(executable)],
        capture_output=True,
        text=True,
        check=False,
    )
    require(symbols_result.returncode == 0,
            "binary-inspection",
            "could not inspect product imported symbols")
    require_absent_capture_network(linked.stdout, symbols_result.stdout)
    require_absent_crash_handler(binary_strings, linked.stdout,
                                 symbols_result.stdout)


def compile_command_text(entry: dict[str, object]) -> str:
    command = entry.get("command")
    if isinstance(command, str):
        return command
    arguments = entry.get("arguments")
    if isinstance(arguments, list):
        return " ".join(str(argument) for argument in arguments)
    return ""


def inspect_compile_commands(path: Path, profile: str,
                             dual_profile: bool = False,
                             product_only: bool = False) -> None:
    expected = PRODUCT_PROFILES[profile]
    require(path.is_file(), "compile-records", "compile_commands.json is missing")
    try:
        entries = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as error:
        raise BoundaryFailure("compile-records", "compile_commands.json is unreadable") from error

    product_records = []
    test_records: dict[str, list[tuple[str, str]]] = {}
    for entry in entries:
        command = compile_command_text(entry)
        output = str(entry.get("output", ""))
        target_record = output or command
        source = Path(str(entry.get("file", ""))).name
        if f"CMakeFiles/{expected['target']}.dir" in target_record:
            product_records.append((source, command))
        for target in ("installed_macos_host", "host_tracer", "host_content", "host_audio"):
            if f"CMakeFiles/{target}.dir" in target_record:
                test_records.setdefault(target, []).append((source, command))

    for source in PRODUCT_SOURCES:
        record = next((command for name, command in product_records if name == source), None)
        require(record is not None, "compile-records", "product target compile record is missing")
        for definition in TEST_DEFINITIONS:
            require(definition not in record,
                    "compile-boundary", "product compile record enables a test-only definition")
        require(("LF_HOST_CORE_WAVE" in record) == (profile in CORE_WAVE_PROFILES),
                "compile-profile", "product compile record has the wrong core-wave definition")
        for provider in WAVE2_NOTICES:
            enabled = provider in WAVE2_PROVIDERS.get(profile, ())
            require((f"LF_HOST_{provider.upper()}" in record) == enabled,
                    "compile-profile", f"product compile record has the wrong {provider} definition")
        if source == "LFHostDiagnostics.m":
            require("LF_HOST_DIAGNOSTICS" in record,
                    "compile-diagnostics",
                    "product LFHostDiagnostics.m record lacks LF_HOST_DIAGNOSTICS")
        if profile == "pal":
            require("LF_HOST_PROFILE_PAL" in record,
                    "compile-profile", "PAL product compile record lacks the PAL profile definition")
        if dual_profile:
            require("LF_HOST_DUAL_PROFILE" in record,
                    "compile-profile", "dual-profile product compile record lacks its profile definition")
        else:
            require("LF_HOST_DUAL_PROFILE" not in record,
                    "compile-profile", "single-profile product compile record enables the dual route")
        if profile == "nes-experimental":
            require("LF_HOST_EXPERIMENTAL_NES" in record,
                    "compile-profile", "experimental product compile record lacks its explicit NES flag")
        else:
            require("LF_HOST_EXPERIMENTAL_NES" not in record,
                    "compile-profile", "non-experimental product compile record enables NES")

    inspect_capture_privacy(capture_source_paths(
        product_compile_records(entries, expected["target"])))

    if product_only:
        return
    test_targets = {
        "LFHostApplication.m": "installed_macos_host",
        "LFHostSession.m": "host_tracer",
        "LFContentReader.m": "host_content",
        "LFAudioOutput.m": "host_audio",
        "LFHostDiagnostics.m": "installed_macos_host",
    }
    for source, target in test_targets.items():
        record = next((command for name, command in test_records.get(target, [])
                       if name == source), None)
        require(record is not None, "compile-records", "test target compile record is missing")
        if source == "LFHostDiagnostics.m":
            expected = ["LF_MACOS_HOST_TESTING", "LF_HOST_DIAGNOSTICS"]
        elif source == "LFHostApplication.m":
            expected = ["LF_MACOS_HOST_TESTING"]
        else:
            expected = []
        if source == "LFHostSession.m":
            expected.append("LF_HOST_SESSION_TESTING")
        if source == "LFContentReader.m":
            expected.append("LF_CONTENT_READER_TESTING")
        if source == "LFAudioOutput.m":
            expected.append("LF_AUDIO_OUTPUT_TESTING")
        for definition in expected:
            require(definition in record,
                    "compile-boundary", "test target does not enable a required test-only definition")
        if source == "LFHostSession.m" and dual_profile:
            require("LF_HOST_DUAL_PROFILE" in record,
                    "compile-profile", "dual-profile host test lacks its profile definition")


def expect_mutation(bundle: Path, profile: str, label: str, category: str,
                    binary_strings_override: bytes | None = None,
                    checkout_root: Path | None = None) -> None:
    try:
        inspect_bundle(bundle, profile, binary_strings_override,
                       checkout_root=checkout_root)
    except BoundaryFailure as error:
        require(error.category == category, "calibration", "mutation failed in the wrong diagnostic category")
        return
    raise BoundaryFailure("calibration", f"intentional {label} contamination was accepted")


def expect_check_failure(label: str, category: str, check) -> None:
    try:
        check()
    except BoundaryFailure as error:
        require(error.category == category, "calibration",
                "mutation failed in the wrong diagnostic category")
        return
    raise BoundaryFailure("calibration",
                          f"intentional {label} contamination was accepted")


def calibrate(bundle: Path, profile: str, compile_commands: Path,
              dual_profile: bool = False, product_only: bool = False,
              checkout_root: Path | None = None) -> int:
    expected = PRODUCT_PROFILES[profile]
    mutation_count = 0
    with tempfile.TemporaryDirectory(prefix="libfuturo-product-boundary-") as temporary:
        root = Path(temporary)

        wrong_identity = root / "wrong-identity.app"
        shutil.copytree(bundle, wrong_identity)
        plist_path = wrong_identity / "Contents" / "Info.plist"
        with plist_path.open("rb") as stream:
            info = plistlib.load(stream)
        info["CFBundleIdentifier"] = "org.libfuturo.mutated"
        with plist_path.open("wb") as stream:
            plistlib.dump(info, stream)
        expect_mutation(wrong_identity, profile, "wrong identity", "bundle-identity")
        mutation_count += 1

        if profile == "pal":
            wrong_api7_identity = root / "api7-identity-on-pal.app"
            shutil.copytree(bundle, wrong_api7_identity)
            wrong_pal_plist = wrong_api7_identity / "Contents" / "Info.plist"
            with wrong_pal_plist.open("rb") as stream:
                info = plistlib.load(stream)
            info["CFBundleIdentifier"] = PRODUCT_PROFILES["api7"]["bundle_identifier"]
            with wrong_pal_plist.open("wb") as stream:
                plistlib.dump(info, stream)
            expect_mutation(wrong_api7_identity, profile,
                            "API 7 identity on PAL", "bundle-identity")
            mutation_count += 1

        missing_executable = root / "missing-executable.app"
        shutil.copytree(bundle, missing_executable)
        (missing_executable / "Contents" / "MacOS" / expected["executable"]).unlink()
        expect_mutation(missing_executable, profile, "missing executable", "bundle-executable")
        mutation_count += 1

        missing_notice = root / "missing-notice.app"
        shutil.copytree(bundle, missing_notice)
        (missing_notice / "Contents" / REQUIRED_NOTICES[0]).unlink()
        expect_mutation(missing_notice, profile, "missing notice", "bundle-notice")
        mutation_count += 1

        if profile in CORE_WAVE_PROFILES:
            for index, notice in enumerate(CORE_WAVE_NOTICES):
                missing_core_notice = root / f"missing-core-wave-notice-{index}.app"
                shutil.copytree(bundle, missing_core_notice)
                (missing_core_notice / "Contents" / notice).unlink()
                expect_mutation(missing_core_notice, profile,
                                f"missing core-wave notice {notice}",
                                "bundle-notice")
                mutation_count += 1

        injected_surface = root / "injected-surface.app"
        shutil.copytree(bundle, injected_surface)
        injected_strings = (
            b"initWithManualRendering:requirePlaybackEvidence:"
            b"lockFreeCheckOverride: injected-test-marker"
        )
        expect_mutation(injected_surface, profile, "injected test surface", "binary-test-selector",
                        injected_strings)
        mutation_count += 1

        expect_mutation(bundle, profile, "injected core-wave test flag",
                        "binary-argument-control", b"--test-core-wave-open-request")
        mutation_count += 1

        expect_mutation(bundle, profile, "injected native core-wave test flag",
                        "binary-argument-control", b"--test-core-wave-admission")
        mutation_count += 1

        expect_mutation(bundle, profile, "injected core-wave test state flag",
                        "binary-test-writer", b"lf_test_core_wave_admission")
        mutation_count += 1

        expect_mutation(bundle, profile, "injected core-wave capture helper",
                        "binary-test-selector",
                        b"lf_write_core_wave_production_capture")
        mutation_count += 1

        expect_mutation(
            bundle,
            profile,
            "host test property",
            "binary-host-test-property",
            b"TB,N,V_testPanelFlow\x00setTestPanelFlow:",
        )
        mutation_count += 1

        expect_mutation(
            bundle,
            profile,
            "host test ivar",
            "binary-host-test-ivar",
            b"_testDrainCompletionSeen",
        )
        mutation_count += 1

        expect_mutation(bundle, profile, "core-wave test property",
                        "binary-host-test-property",
                        b"TB,N,V_testCoreWaveAdmission\0setTestCoreWaveAdmission:")
        mutation_count += 1

        expect_mutation(bundle, profile, "core-wave test ivar",
                        "binary-host-test-ivar", b"_testCoreWaveAdmission")
        mutation_count += 1

        expect_mutation(
            bundle,
            profile,
            "host test progress",
            "binary-test-progress",
            b"announcement: count=%lu text=%@",
        )
        mutation_count += 1

        for marker in (b"core-wave-admission:", b"core-wave-capture-request:"):
            expect_mutation(bundle, profile, "core-wave test progress marker",
                            "binary-test-progress", marker)
            mutation_count += 1

        extra_harness = root / "extra-harness.app"
        shutil.copytree(bundle, extra_harness)
        harness = extra_harness / "Contents" / "MacOS" / "host_audio"
        harness.write_bytes(b"harness")
        expect_mutation(extra_harness, profile, "extra harness", "bundle-harness")
        mutation_count += 1

        generated_content = root / "generated-content.app"
        shutil.copytree(bundle, generated_content)
        resource_root = generated_content / "Contents" / "Resources"
        resource_root.mkdir(parents=True, exist_ok=True)
        for suffix in sorted(ACCEPTED_ROM_SUFFIXES):
            resource = resource_root / f"diagnostic{suffix}"
            resource.write_bytes(b"generated diagnostic")
            expect_mutation(generated_content, profile,
                            f"generated {suffix} content", "bundle-content")
            resource.unlink()
            mutation_count += 1

        executable = bundle / "Contents" / "MacOS" / expected["executable"]
        product_binary = executable.read_bytes()
        expect_mutation(bundle, profile, "missing diagnostics copy",
                        "binary-diagnostics-copy",
                        product_binary.replace(b"Start Diagnostics", b""))
        mutation_count += 1

        expect_mutation(bundle, profile, "missing elapsed value copy",
                        "binary-diagnostics-copy",
                        strip_binary_literal(product_binary, "%@ elapsed"))
        mutation_count += 1

        # Only the standalone label: the longer paused label stays.
        expect_mutation(bundle, profile, "missing recording label",
                        "binary-diagnostics-copy",
                        product_binary.replace(b"\0Video recording\0", b"\0"))
        mutation_count += 1

        expect_mutation(bundle, profile, "stripped diagnostics selector",
                        "binary-diagnostics-selector",
                        product_binary.replace(b"toggleDiagnostics:", b""))
        mutation_count += 1

        expect_mutation(bundle, profile, "stripped Finder reveal selector",
                        "binary-diagnostics-selector",
                        product_binary.replace(
                            b"activateFileViewerSelectingURLs:", b""))
        mutation_count += 1

        expect_mutation(bundle, profile, "missing support-report copy",
                        "binary-diagnostics-copy",
                        product_binary.replace(b"Copy Support Report", b""))
        mutation_count += 1

        expect_mutation(bundle, profile, "stripped support-report selector",
                        "binary-diagnostics-selector",
                        product_binary.replace(b"copySupportReport:", b""))
        mutation_count += 1

        expect_mutation(bundle, profile, "missing screenshot copy",
                        "binary-diagnostics-copy",
                        strip_binary_literal(product_binary, "Take Screenshot"))
        mutation_count += 1

        expect_mutation(bundle, profile, "stripped screenshot selector",
                        "binary-diagnostics-selector",
                        strip_binary_literal(product_binary, "takeScreenshot:"))
        mutation_count += 1

        expect_check_failure(
            "reintroduced crash handler",
            "binary-crash-handler",
            lambda: require_absent_crash_handler(b"Crashpad", ""))
        mutation_count += 1

        # The imported-symbol table is the only place an imported C function
        # such as NSSetUncaughtExceptionHandler appears; strings(1) does not
        # read __LINKEDIT. `nm` prefixes the symbol with an underscore.
        expect_check_failure(
            "imported crash-handler symbol",
            "binary-crash-handler",
            lambda: require_absent_crash_handler(
                b"", "", "_NSSetUncaughtExceptionHandler\n"))
        mutation_count += 1

        # A compiled send to toggleDiagnostics: from a lifecycle callback starts
        # a capture at launch while leaving the single capture reference inside
        # toggleDiagnostics:. Both required launch methods are present so the
        # failure is specifically the toggle, not a missing method.
        toggle_launch_disassembly = (
            "-[LFHostApplicationDelegate applicationDidFinishLaunching:]:\n"
            "0000000000000000\t_objc_msgSend$startHost\n"
            "-[LFHostApplicationDelegate startHost]:\n"
            "0000000000000000\tnop\n"
            "-[LFHostApplicationDelegate applicationDidBecomeActive:]:\n"
            "0000000000000000\t_objc_msgSend$toggleDiagnostics:\n"
            "-[LFHostApplicationDelegate toggleDiagnostics:]:\n"
            "0000000000000000\t_objc_msgSend$startDiagnosticsCapture\n"
        )
        expect_check_failure(
            "toggle from launch callback",
            "binary-launch-capture",
            lambda: require_launch_idle(toggle_launch_disassembly))
        mutation_count += 1

        launch_capture_disassembly = (
            "-[LFHostApplicationDelegate applicationDidFinishLaunching:]:\n"
            "0000000000000000\t_objc_msgSend$startDiagnosticsCapture\n"
            "-[LFHostApplicationDelegate startHost]:\n"
            "0000000000000000\tnop\n"
            "-[LFHostApplicationDelegate toggleDiagnostics:]:\n"
            "0000000000000000\t_objc_msgSend$disarmDeleteAll\n"
        )
        expect_check_failure(
            "launch-time capture",
            "binary-launch-capture",
            lambda: require_launch_idle(launch_capture_disassembly))
        mutation_count += 1

        # A compiled screenshot send from a launch method must fail closed even
        # though the diagnostics capture reference itself stays correct.
        screenshot_launch_disassembly = (
            "-[LFHostApplicationDelegate applicationDidFinishLaunching:]:\n"
            "0000000000000000\t_objc_msgSend$takeScreenshot:\n"
            "-[LFHostApplicationDelegate startHost]:\n"
            "0000000000000000\tnop\n"
            "-[LFHostApplicationDelegate toggleDiagnostics:]:\n"
            "0000000000000000\t_objc_msgSend$startDiagnosticsCapture\n"
        )
        expect_check_failure(
            "launch-time screenshot capture",
            "binary-launch-capture",
            lambda: require_launch_idle(screenshot_launch_disassembly))
        mutation_count += 1

        # Video menu/reveal and lifecycle positive contracts plus their
        # stripped-reference controls.
        video_method_disassembly = (
            "-[LFHostApplicationDelegate validateMenuItem:]:\n"
            "0000000000000000\t_objc_msgSend$canStartVideoRecording\n"
            "0000000000000000\t_objc_msgSend$canStopVideoRecording\n"
            "-[LFHostApplicationDelegate revealLastVideoRecording:]:\n"
            "0000000000000000\t_objc_msgSend$activateFileViewerSelectingURLs:\n"
            "-[LFHostApplicationDelegate "
            "publishVideoSavedStatusForFileURL:reason:]:\n"
            "0000000000000000\t_objc_msgSend$lastPathComponent\n"
        )
        require_video_method(video_method_disassembly)
        expect_check_failure(
            "stripped video reveal method",
            "binary-video-method",
            lambda: require_video_method(
                "-[LFHostApplicationDelegate validateMenuItem:]:\n"
                "0000000000000000\t_objc_msgSend$canStartVideoRecording\n"
                "0000000000000000\t_objc_msgSend$canStopVideoRecording\n"
                "-[LFHostApplicationDelegate revealLastVideoRecording:]:\n"
                "0000000000000000\tnop\n"))
        mutation_count += 1

        video_lifecycle_disassembly = (
            "-[LFHostApplicationDelegate requestDrainWithCompletion:]:\n"
            "0000000000000000\t"
            "_objc_msgSend$finalizeVideoRecordingWithReason:deadline:completion:\n"
            "-[LFHostApplicationDelegate beginOpenContentAtPath:]:\n"
            "0000000000000000\t"
            "_objc_msgSend$finalizeVideoRecordingWithReason:deadline:completion:\n"
        )
        require_video_lifecycle(video_lifecycle_disassembly)
        expect_check_failure(
            "stripped video lifecycle",
            "binary-video-lifecycle",
            lambda: require_video_lifecycle(
                "-[LFHostApplicationDelegate requestDrainWithCompletion:]:\n"
                "0000000000000000\tnop\n"
                "-[LFHostApplicationDelegate beginOpenContentAtPath:]:\n"
                "0000000000000000\tnop\n"))
        mutation_count += 1
        stripped_action_disassembly = (
            "-[LFHostApplicationDelegate copySupportReport:]:\n"
            "0000000000000000\t_objc_msgSend$disarmDeleteAll\n"
        )
        expect_check_failure(
            "stripped support-report action path",
            "binary-diagnostics-method",
            lambda: require_call(
                method_disassembly(stripped_action_disassembly,
                                   "copySupportReport:"),
                "performSupportReportCopy", "binary-diagnostics-method",
                "Copy Support Report does not copy the report pair"))
        mutation_count += 1

        require(compile_commands.is_file(), "calibration",
                "compile_commands.json is unavailable for calibration")
        entries = json.loads(compile_commands.read_text(encoding="utf-8"))
        mutated_entries = copy.deepcopy(entries)
        injected = False
        for entry in mutated_entries:
            command = compile_command_text(entry)
            target_record = str(entry.get("output", "")) or command
            if (f"CMakeFiles/{expected['target']}.dir" in target_record and
                    Path(str(entry.get("file", ""))).name == "LFHostDiagnostics.m"):
                if isinstance(entry.get("command"), str):
                    entry["command"] = f"{entry['command']} -DLF_MACOS_HOST_TESTING=1"
                else:
                    entry.setdefault("arguments", []).append("-DLF_MACOS_HOST_TESTING=1")
                injected = True
                break
        require(injected, "calibration",
                "could not locate the product LFHostDiagnostics.m compile record")
        mutated_compile_commands = root / "compile_commands.json"
        mutated_compile_commands.write_text(json.dumps(mutated_entries), encoding="utf-8")
        expect_check_failure(
            "reintroduced test macro",
            "compile-boundary",
            lambda: inspect_compile_commands(mutated_compile_commands, profile,
                                             dual_profile, product_only))
        mutation_count += 1

        if profile == "nes-experimental":
            mixed_core_wave_entries = copy.deepcopy(entries)
            mixed_core_wave_record = False
            for entry in mixed_core_wave_entries:
                command = compile_command_text(entry)
                target_record = str(entry.get("output", "")) or command
                if (f"CMakeFiles/{expected['target']}.dir" in target_record and
                        Path(str(entry.get("file", ""))).name == "LFHostApplication.m"):
                    if isinstance(entry.get("command"), str):
                        entry["command"] += " -DLF_HOST_CORE_WAVE=1"
                    else:
                        entry.setdefault("arguments", []).append(
                            "-DLF_HOST_CORE_WAVE=1")
                    mixed_core_wave_record = True
                    break
            require(mixed_core_wave_record, "calibration",
                    "could not locate the NES product application compile record")
            mixed_core_wave_commands = root / "compile_commands_mixed_core_wave.json"
            mixed_core_wave_commands.write_text(
                json.dumps(mixed_core_wave_entries), encoding="utf-8")
            expect_check_failure(
                "mixed NES and core-wave providers", "compile-profile",
                lambda: inspect_compile_commands(
                    mixed_core_wave_commands, profile, dual_profile,
                    product_only))
            mutation_count += 1

            mixed_notice_bundle = root / "nes-with-core-wave-notice.app"
            shutil.copytree(bundle, mixed_notice_bundle)
            mixed_notice = (mixed_notice_bundle / "Contents" /
                            CORE_WAVE_NOTICES[0])
            mixed_notice.parent.mkdir(parents=True, exist_ok=True)
            mixed_notice.write_bytes(b"not a qualified provider notice")
            expect_mutation(mixed_notice_bundle, profile,
                            "mixed NES and core-wave notices",
                            "bundle-notice")
            mutation_count += 1

        # The same test-only macro injected into the screenshot component's
        # product record must fail the compile-boundary check.
        capture_entries = copy.deepcopy(entries)
        capture_injected = False
        for entry in capture_entries:
            command = compile_command_text(entry)
            target_record = str(entry.get("output", "")) or command
            if (f"CMakeFiles/{expected['target']}.dir" in target_record and
                    Path(str(entry.get("file", ""))).name == "LFHostCapture.m"):
                if isinstance(entry.get("command"), str):
                    entry["command"] = f"{entry['command']} -DLF_MACOS_HOST_TESTING=1"
                else:
                    entry.setdefault("arguments", []).append("-DLF_MACOS_HOST_TESTING=1")
                capture_injected = True
                break
        require(capture_injected, "calibration",
                "could not locate the product LFHostCapture.m compile record")
        mutated_capture_commands = root / "compile_commands_capture.json"
        mutated_capture_commands.write_text(json.dumps(capture_entries),
                                            encoding="utf-8")
        expect_check_failure(
            "reintroduced screenshot test macro",
            "compile-boundary",
            lambda: inspect_compile_commands(mutated_capture_commands, profile,
                                             dual_profile, product_only))
        mutation_count += 1

        expect_check_failure(
            "reintroduced capture symbol",
            "binary-capture-network",
            lambda: require_absent_capture_network("", "_CGDisplayStream"))
        mutation_count += 1

        # Offline-encoder positive contract and its calibration mutations.
        symbols_probe = subprocess.run(
            ["/usr/bin/nm", "-u", str(executable)],
            capture_output=True,
            text=True,
            check=False,
        )
        require(symbols_probe.returncode == 0, "calibration",
                "could not read product symbols for calibration")
        symbols_text = symbols_probe.stdout
        expect_check_failure(
            "stripped offline encoder class",
            "binary-video-encoder",
            lambda: require_video_encoder(
                symbols_text.replace("_OBJC_CLASS_$_AVAssetWriter", ""),
                product_binary))
        mutation_count += 1

        expect_check_failure(
            "injected window-list capture symbol",
            "binary-capture-network",
            lambda: require_absent_capture_network(
                "", symbols_text + "\n_CGWindowListCreateImage\n"))
        mutation_count += 1

        expect_check_failure(
            "injected capture movie-output class",
            "binary-capture-network",
            lambda: require_absent_capture_network(
                "", symbols_text + "\n_OBJC_CLASS_$_AVCaptureMovieFileOutput\n"))
        mutation_count += 1

        expect_check_failure(
            "injected capture framework",
            "binary-capture-network",
            lambda: require_absent_capture_network("ScreenCaptureKit\n", ""))
        mutation_count += 1

        # The same test-only macro injected into the video writer's product
        # record must fail the compile-boundary check.
        video_entries = copy.deepcopy(entries)
        video_injected = False
        for entry in video_entries:
            command = compile_command_text(entry)
            target_record = str(entry.get("output", "")) or command
            if (f"CMakeFiles/{expected['target']}.dir" in target_record and
                    Path(str(entry.get("file", ""))).name == "LFHostVideoWriter.m"):
                if isinstance(entry.get("command"), str):
                    entry["command"] = f"{entry['command']} -DLF_MACOS_HOST_TESTING=1"
                else:
                    entry.setdefault("arguments", []).append("-DLF_MACOS_HOST_TESTING=1")
                video_injected = True
                break
        require(video_injected, "calibration",
                "could not locate the product LFHostVideoWriter.m compile record")
        mutated_video_commands = root / "compile_commands_video.json"
        mutated_video_commands.write_text(json.dumps(video_entries),
                                          encoding="utf-8")
        expect_check_failure(
            "reintroduced video-writer test macro",
            "compile-boundary",
            lambda: inspect_compile_commands(mutated_video_commands, profile,
                                             dual_profile, product_only))
        mutation_count += 1

        # The same test-only macro injected into the recorder's product record
        # must fail the compile-boundary check.
        recorder_entries = copy.deepcopy(entries)
        recorder_injected = False
        for entry in recorder_entries:
            command = compile_command_text(entry)
            target_record = str(entry.get("output", "")) or command
            if (f"CMakeFiles/{expected['target']}.dir" in target_record and
                    Path(str(entry.get("file", ""))).name ==
                    "LFHostVideoRecorder.m"):
                if isinstance(entry.get("command"), str):
                    entry["command"] = f"{entry['command']} -DLF_MACOS_HOST_TESTING=1"
                else:
                    entry.setdefault("arguments", []).append("-DLF_MACOS_HOST_TESTING=1")
                recorder_injected = True
                break
        require(recorder_injected, "calibration",
                "could not locate the product LFHostVideoRecorder.m compile record")
        mutated_recorder_commands = root / "compile_commands_recorder.json"
        mutated_recorder_commands.write_text(json.dumps(recorder_entries),
                                             encoding="utf-8")
        expect_check_failure(
            "reintroduced video-recorder test macro",
            "compile-boundary",
            lambda: inspect_compile_commands(mutated_recorder_commands, profile,
                                             dual_profile, product_only))
        mutation_count += 1

        # Capture privacy: one violation per case, in a copy of one source, with
        # the unmodified copy as the control.
        sources = capture_source_paths(
            product_compile_records(entries, expected["target"]))

        def inject_into_method(selector: str, statement: str):
            def inject(text: str) -> str:
                match = method_definition(selector).search(text)
                require(match is not None, "calibration",
                        f"method to mutate is missing: {selector}")
                return text[:match.end()] + statement + text[match.end():]
            return inject

        source_cases = (
            ("capture log call", "capture-privacy-log", "LFHostCapture.m",
             lambda text: text + '\nstatic void lf_m(void) { NSLog(@"m"); }\n'),
            ("capture account API", "capture-privacy-account",
             "LFHostCaptureFiles.m",
             lambda text: text +
             "\nstatic void lf_m(void) { (void)NSUserName(); }\n"),
            ("capture metadata class", "capture-privacy-metadata",
             "LFHostVideoWriter.m",
             lambda text: text + "\nstatic AVMetadataItem *lf_m;\n"),
            ("renamed capture file", "capture-name", "LFHostCaptureFiles.m",
             lambda text: text.replace("LibFuturo-", "")),
            ("widened capture permissions", "capture-permissions",
             "LFHostCaptureFiles.m",
             lambda text: text.replace("0600", "0644")),
            ("path-bearing saved status", "capture-privacy-user-string",
             CAPTURE_APPLICATION_SOURCE,
             inject_into_method("publishVideoSavedStatusForFileURL:",
                                "\n  (void)fileURL.path;")),
            ("content-dependent capture configuration",
             "capture-content-dependence", CAPTURE_APPLICATION_SOURCE,
             inject_into_method("startVideoRecording",
                                "\n  (void)_contentBasename;")),
        )
        for index, (label, category, name, mutate) in enumerate(source_cases):
            copy_directory = root / f"capture-source-{index}"
            copy_directory.mkdir()
            source_copy = copy_directory / name
            shutil.copyfile(sources[name], source_copy)
            inspect_capture_privacy({name: source_copy})
            original = source_copy.read_text(encoding="utf-8")
            mutated = mutate(original)
            require(mutated != original, "calibration",
                    f"{label} mutation changed nothing")
            source_copy.write_text(mutated, encoding="utf-8")
            expect_check_failure(
                label, category,
                lambda: inspect_capture_privacy({name: source_copy}))
            mutation_count += 1

        real_strings_result = subprocess.run(
            ["/usr/bin/strings", "-a", str(executable)],
            capture_output=True,
            check=False,
        )
        require(real_strings_result.returncode == 0, "calibration",
                "could not read product strings for calibration")
        real_strings = real_strings_result.stdout
        inspect_bundle(bundle, profile, path_strings_override=real_strings)
        for literal in PATH_LITERALS:
            injected_path = real_strings + f"\n{literal}example\n".encode()
            expect_check_failure(
                f"path literal {literal}", "capture-privacy-path",
                lambda: inspect_bundle(bundle, profile,
                                       path_strings_override=injected_path))
            mutation_count += 1
        if checkout_root is not None:
            checkout_mutation = (real_strings + b"\n" +
                                 str(checkout_root.resolve()).encode("utf-8") +
                                 b"/tests/installed-consumer/fixtures/content.sms\n")
            expect_check_failure(
                "checkout path literal", "checkout-path",
                lambda: inspect_bundle(bundle, profile, checkout_mutation,
                                       checkout_root=checkout_root))
            mutation_count += 1
        expect_check_failure(
            "UTF-16 path literal", "capture-privacy-path",
            lambda: require_no_path_literal(
                real_strings, "/Users/".encode("utf-16-le")))
        mutation_count += 1

        require_no_capture_identity(symbols_text, real_strings)
        expect_check_failure(
            "account identity symbol", "capture-privacy-account",
            lambda: require_no_capture_identity(
                symbols_text + "\n_NSUserName\n", real_strings))
        mutation_count += 1
        expect_mutation(bundle, profile, "media metadata selector",
                        "capture-privacy-metadata",
                        product_binary + b"\0setMetadata:\0")
        mutation_count += 1

        expect_check_failure(
            "saved status without the basename", "capture-privacy-user-string",
            lambda: require_video_method(video_method_disassembly.replace(
                "_objc_msgSend$lastPathComponent", "nop")))
        mutation_count += 1
    return mutation_count


def run_argument_controls(supervisor: Path, executable: Path) -> None:
    result = subprocess.run(
        [str(supervisor), "--probe-arguments", str(executable)],
        capture_output=True,
        text=True,
        timeout=45,
        check=False,
    )
    if result.returncode != 0 or "product_argument_controls: rejected=7 cleanup=confirmed result=pass" not in result.stdout:
        raise BoundaryFailure("argument-controls", "external supervisor did not confirm argument rejection and cleanup")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--profile", choices=tuple(PRODUCT_PROFILES), default="api7")
    parser.add_argument("--bundle", type=Path, required=True)
    parser.add_argument("--compile-commands", type=Path, required=True)
    parser.add_argument("--controls", action="store_true")
    parser.add_argument("--supervisor", type=Path)
    parser.add_argument("--product-executable", type=Path)
    parser.add_argument("--product-only", action="store_true")
    parser.add_argument("--checkout-root", type=Path)
    args = parser.parse_args()

    try:
        expected = PRODUCT_PROFILES[args.profile]
        require(args.bundle.name == expected["bundle_directory"],
                "bundle-identity", "unexpected application bundle directory name")
        inspect_bundle(args.bundle, args.profile,
                       checkout_root=args.checkout_root)
        dual_profile = any(
            (args.bundle / "Contents" / notice).exists()
            for notice in DUAL_PROFILE_NOTICES
        )
        inspect_compile_commands(args.compile_commands, args.profile, dual_profile,
                                 args.product_only)
        if args.controls:
            mutations = calibrate(args.bundle, args.profile,
                                  args.compile_commands, dual_profile,
                                  args.product_only, args.checkout_root)
            require(args.supervisor is not None and args.product_executable is not None,
                    "argument-controls", "external argument supervisor inputs are missing")
            run_argument_controls(args.supervisor, args.product_executable)
            print(
                f"product_bundle_boundary_controls: profile={args.profile} "
                f"identity={expected['bundle_identifier']} "
                f"mutations={mutations} arguments=7 cleanup=confirmed result=pass"
            )
        else:
            print(
                f"product_bundle_boundary: profile={args.profile} "
                f"identity={expected['bundle_identifier']} notices=complete "
                "test-surface=absent controls=copy,save,delete,inspect "
                "exclusions=upload,network,capture,crash-handler "
                "launch-capture=idle compile-boundary=pass result=pass"
            )
    except BoundaryFailure as error:
        print(f"product_bundle_boundary: {error.category}: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

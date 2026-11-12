#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Inspect the built player bundle and calibrate its rejection checks."""

from __future__ import annotations

import argparse
import json
import os
import plistlib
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
FORBIDDEN_ARGUMENTS = (
    "--content",
    "--test-panel-flow",
    "--test-cli-retry",
    "--test-scheduler-retry",
    "--test-drain-close",
    "--test-drain-quit",
    "--test-result-file",
    "--test-production-view",
)
FORBIDDEN_SELECTORS = (
    "initWithManualRendering:requirePlaybackEvidence:lockFreeCheckOverride:",
    "startManualRendering",
    "renderManualFrames:toBuffer:error:",
    "liveEvidenceMarker",
    "initWithHooks:",
    "initWithFrameHandler:callbackQueue:clock:observer:outputAllocator:audioOutput:",
)
FORBIDDEN_WRITER_MARKERS = (
    "lf_test_result_path",
    "lf_test_progress_path",
    "could not write native host smoke result",
    "installed_macos_host: picker=",
    "installed_macos_host: cli=",
    "installed_macos_host: scheduler=",
    "installed_macos_host: audio=system",
)
REQUIRED_NOTICES = (
    "Resources/Notices/LibFuturo/LICENSE",
    "Resources/Notices/Muhtari/LICENSE",
    "Resources/Notices/Muhtari/THIRD-PARTY-NOTICES.md",
    "Resources/Notices/MUHTARI-PALETTE-NOTICES.md",
)
PRODUCT_SOURCES = (
    "LFHostApplication.m",
    "LFHostSession.m",
    "LFContentReader.m",
    "LFAudioOutput.m",
)


def require(condition: bool, category: str, detail: str) -> None:
    if not condition:
        raise BoundaryFailure(category, detail)


def inspect_bundle(bundle: Path, binary_strings_override: bytes | None = None) -> None:
    contents = bundle / "Contents"
    plist_path = contents / "Info.plist"
    require(plist_path.is_file(), "bundle-plist", "Info.plist is missing")
    try:
        with plist_path.open("rb") as stream:
            info = plistlib.load(stream)
    except (OSError, plistlib.InvalidFileException) as error:
        raise BoundaryFailure("bundle-plist", "Info.plist is unreadable") from error

    require(info.get("CFBundleIdentifier") == "org.libfuturo.player",
            "bundle-identity", "unexpected CFBundleIdentifier")
    executable_name = info.get("CFBundleExecutable")
    require(executable_name == "libfuturo_player",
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

    for notice in REQUIRED_NOTICES:
        require((contents / notice).is_file(), "bundle-notice", "required notice is missing")

    paths = [path for path in bundle.rglob("*") if path.is_file()]
    harness = [path for path in paths if
               path.name in {"installed_macos_host", "product_app_supervisor"} or
               path.name.startswith("host_") or path.name.startswith("native_smoke_")]
    require(not harness, "bundle-harness", "test harness executable entered the product bundle")
    content = [path for path in paths if path.suffix.lower() == ".a78"]
    require(not content, "bundle-content", "A78 content entered the product bundle")

    if binary_strings_override is None:
        strings_result = subprocess.run(
            ["/usr/bin/strings", "-a", str(executable)],
            capture_output=True,
            check=False,
        )
        require(strings_result.returncode == 0,
                "binary-inspection", "could not inspect product executable strings")
        binary_strings = strings_result.stdout
    else:
        binary_strings = binary_strings_override
    for marker in FORBIDDEN_ARGUMENTS:
        require(marker.encode() not in binary_strings,
                "binary-argument-control", "product binary contains an application-specific argument")
    for selector in FORBIDDEN_SELECTORS:
        require(selector.encode() not in binary_strings,
                "binary-test-selector", "product binary contains a test-only selector")
    for marker in FORBIDDEN_WRITER_MARKERS:
        require(marker.encode() not in binary_strings,
                "binary-test-writer", "product binary contains a test evidence-writer marker")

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


def compile_command_text(entry: dict[str, object]) -> str:
    command = entry.get("command")
    if isinstance(command, str):
        return command
    arguments = entry.get("arguments")
    if isinstance(arguments, list):
        return " ".join(str(argument) for argument in arguments)
    return ""


def inspect_compile_commands(path: Path) -> None:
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
        if "CMakeFiles/libfuturo_player.dir" in target_record:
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

    test_targets = {
        "LFHostApplication.m": "installed_macos_host",
        "LFHostSession.m": "host_tracer",
        "LFContentReader.m": "host_content",
        "LFAudioOutput.m": "host_audio",
    }
    for source, target in test_targets.items():
        record = next((command for name, command in test_records.get(target, [])
                       if name == source), None)
        require(record is not None, "compile-records", "test target compile record is missing")
        expected = ["LF_MACOS_HOST_TESTING"] if source == "LFHostApplication.m" else []
        if source == "LFHostSession.m":
            expected.append("LF_HOST_SESSION_TESTING")
        if source == "LFContentReader.m":
            expected.append("LF_CONTENT_READER_TESTING")
        if source == "LFAudioOutput.m":
            expected.append("LF_AUDIO_OUTPUT_TESTING")
        for definition in expected:
            require(definition in record,
                    "compile-boundary", "test target does not enable a required test-only definition")


def expect_mutation(bundle: Path, label: str, category: str,
                    binary_strings_override: bytes | None = None) -> None:
    try:
        inspect_bundle(bundle, binary_strings_override)
    except BoundaryFailure as error:
        require(error.category == category, "calibration", "mutation failed in the wrong diagnostic category")
        return
    raise BoundaryFailure("calibration", f"intentional {label} contamination was accepted")


def calibrate(bundle: Path) -> None:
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
        expect_mutation(wrong_identity, "wrong identity", "bundle-identity")

        missing_executable = root / "missing-executable.app"
        shutil.copytree(bundle, missing_executable)
        (missing_executable / "Contents" / "MacOS" / "libfuturo_player").unlink()
        expect_mutation(missing_executable, "missing executable", "bundle-executable")

        missing_notice = root / "missing-notice.app"
        shutil.copytree(bundle, missing_notice)
        (missing_notice / "Contents" / REQUIRED_NOTICES[0]).unlink()
        expect_mutation(missing_notice, "missing notice", "bundle-notice")

        injected_surface = root / "injected-surface.app"
        shutil.copytree(bundle, injected_surface)
        executable = injected_surface / "Contents" / "MacOS" / "libfuturo_player"
        injected_strings = (
            b"initWithManualRendering:requirePlaybackEvidence:"
            b"lockFreeCheckOverride: injected-test-marker"
        )
        executable.with_name("injected-selector-inspection-input").write_bytes(injected_strings)
        expect_mutation(injected_surface, "injected test surface", "binary-test-selector",
                        injected_strings)

        extra_harness = root / "extra-harness.app"
        shutil.copytree(bundle, extra_harness)
        harness = extra_harness / "Contents" / "MacOS" / "host_audio"
        harness.write_bytes(b"harness")
        expect_mutation(extra_harness, "extra harness", "bundle-harness")

        generated_content = root / "generated-content.app"
        shutil.copytree(bundle, generated_content)
        resource = generated_content / "Contents" / "Resources" / "diagnostic.a78"
        resource.parent.mkdir(parents=True, exist_ok=True)
        resource.write_bytes(b"generated diagnostic")
        expect_mutation(generated_content, "generated content", "bundle-content")


def run_argument_controls(supervisor: Path, executable: Path) -> None:
    result = subprocess.run(
        [str(supervisor), "--probe-arguments", str(executable)],
        capture_output=True,
        text=True,
        timeout=45,
        check=False,
    )
    if result.returncode != 0 or "product_argument_controls: rejected=5 cleanup=confirmed result=pass" not in result.stdout:
        raise BoundaryFailure("argument-controls", "external supervisor did not confirm argument rejection and cleanup")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--bundle", type=Path, required=True)
    parser.add_argument("--compile-commands", type=Path, required=True)
    parser.add_argument("--controls", action="store_true")
    parser.add_argument("--supervisor", type=Path)
    parser.add_argument("--product-executable", type=Path)
    args = parser.parse_args()

    try:
        inspect_bundle(args.bundle)
        inspect_compile_commands(args.compile_commands)
        if args.controls:
            calibrate(args.bundle)
            require(args.supervisor is not None and args.product_executable is not None,
                    "argument-controls", "external argument supervisor inputs are missing")
            run_argument_controls(args.supervisor, args.product_executable)
            print("product_bundle_boundary_controls: mutations=6 arguments=5 cleanup=confirmed result=pass")
        else:
            print("product_bundle_boundary: identity=product notices=complete test-surface=absent compile-boundary=pass result=pass")
    except BoundaryFailure as error:
        print(f"product_bundle_boundary: {error.category}: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

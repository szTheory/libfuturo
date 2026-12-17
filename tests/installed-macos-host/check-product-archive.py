#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Preflight and inspect the local macOS player ZIP without trusting its paths."""

from __future__ import annotations

import argparse
import importlib.util
import os
import plistlib
import posixpath
import stat
import struct
import subprocess
import sys
import tempfile
import unicodedata
import zipfile
from pathlib import Path


APP_NAME = "LibFuturo.app"
EXPECTED_IDENTIFIER = "org.libfuturo.player"
EXPECTED_VERSION = "0.4.0"
EXECUTABLE_NAME = "libfuturo_player"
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
REQUIRED_FRAMEWORKS = (
    "AppKit",
    "Foundation",
    "QuartzCore",
    "CoreGraphics",
    "UniformTypeIdentifiers",
    "AVFAudio",
)
MAX_ARCHIVE_BYTES = 256 * 1024 * 1024
MAX_EXPANDED_BYTES = 512 * 1024 * 1024
MAX_ENTRY_BYTES = 256 * 1024 * 1024
MAX_ARCHIVE_ENTRIES = 20_000


class ArchiveFailure(Exception):
    def __init__(self, category: str, detail: str) -> None:
        super().__init__(detail)
        self.category = category


def require(condition: bool, category: str, detail: str) -> None:
    if not condition:
        raise ArchiveFailure(category, detail)


def load_product_boundary():
    path = Path(__file__).with_name("check-product-boundary.py")
    spec = importlib.util.spec_from_file_location("libfuturo_product_boundary", path)
    require(spec is not None and spec.loader is not None,
            "bundle-boundary", "existing product boundary checks are unavailable")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


PRODUCT_BOUNDARY = load_product_boundary()


def normalized_member_name(info: zipfile.ZipInfo) -> tuple[str, bool]:
    raw_name = info.orig_filename
    require(bool(raw_name) and "\x00" not in raw_name,
            "archive-path", "archive entry has an empty or malformed name")
    require("\\" not in raw_name,
            "archive-path", "archive entry uses a platform-ambiguous path separator")
    require(not raw_name.startswith("/") and not posixpath.isabs(raw_name),
            "archive-path", "archive entry uses an absolute path")
    require(not (len(raw_name) >= 2 and raw_name[0].isalpha() and raw_name[1] == ":"),
            "archive-path", "archive entry uses a drive-qualified path")

    is_directory = info.is_dir()
    components = raw_name.split("/")
    if components and components[-1] == "" and is_directory:
        components.pop()
    require(all(component != "" for component in components),
            "archive-path", "archive entry contains an empty path component")
    require(".." not in components,
            "archive-path", "archive entry attempts parent traversal")

    normalized = posixpath.normpath(raw_name)
    require(normalized not in ("", ".") and not normalized.startswith("../"),
            "archive-path", "archive entry normalizes outside the archive root")
    if is_directory:
        normalized = normalized.rstrip("/")

    mode = info.external_attr >> 16
    kind = stat.S_IFMT(mode)
    if kind == stat.S_IFLNK or kind not in (0, stat.S_IFREG, stat.S_IFDIR):
        raise ArchiveFailure("archive-entry-type", "archive contains a symlink or special file")
    require((kind != stat.S_IFDIR) == (not is_directory) or kind == 0,
            "archive-entry-type", "archive entry type disagrees with its path")
    require(not (info.flag_bits & 0x1),
            "archive-metadata", "encrypted archive entries are unsupported")
    require(info.compress_type in (zipfile.ZIP_STORED, zipfile.ZIP_DEFLATED),
            "archive-metadata", "archive entry uses an unsupported compression method")
    return normalized, is_directory


def preflight_archive(archive: Path) -> tuple[int, int]:
    try:
        archive_size = archive.stat().st_size
        require(archive.is_file(), "archive-metadata", "archive is not a regular file")
        require(archive_size <= MAX_ARCHIVE_BYTES,
                "archive-metadata", "archive exceeds the local package size limit")
        with zipfile.ZipFile(archive, "r") as candidate:
            infos = candidate.infolist()
            require(0 < len(infos) <= MAX_ARCHIVE_ENTRIES,
                    "archive-metadata", "archive has an invalid entry count")
            normalized_entries: dict[str, tuple[str, bool, bool]] = {}
            explicit_entries: set[str] = set()
            total_expanded = 0
            top_level: set[str] = set()

            for info in infos:
                normalized, is_directory = normalized_member_name(info)
                parts = normalized.split("/")
                for index in range(1, len(parts)):
                    parent = "/".join(parts[:index])
                    parent_key = unicodedata.normalize("NFC", parent).casefold()
                    existing_parent = normalized_entries.get(parent_key)
                    if existing_parent is None:
                        normalized_entries[parent_key] = (parent, True, True)
                    else:
                        require(existing_parent[0] == parent and existing_parent[1],
                                "archive-duplicate",
                                "archive paths collide on the case-insensitive macOS filesystem")

                path_key = unicodedata.normalize("NFC", normalized).casefold()
                require(path_key not in explicit_entries,
                        "archive-duplicate", "archive contains duplicate normalized paths")
                existing = normalized_entries.get(path_key)
                if existing is not None:
                    require(existing[0] == normalized and existing[1] == is_directory and
                            existing[2] and is_directory,
                            "archive-duplicate",
                            "archive path conflicts with an existing file or normalized path")
                normalized_entries[path_key] = (normalized, is_directory, False)
                explicit_entries.add(path_key)
                if not is_directory:
                    require(info.file_size <= MAX_ENTRY_BYTES,
                            "archive-metadata", "archive entry exceeds the local file size limit")
                    total_expanded += info.file_size
                    require(total_expanded <= MAX_EXPANDED_BYTES,
                            "archive-metadata", "archive exceeds the expanded size limit")

                top_level.add(normalized.split("/", 1)[0])

                if not is_directory:
                    actual_size = 0
                    with candidate.open(info, "r") as member:
                        while True:
                            chunk = member.read(1024 * 1024)
                            if not chunk:
                                break
                            actual_size += len(chunk)
                            require(actual_size <= info.file_size and
                                    actual_size <= MAX_ENTRY_BYTES,
                                    "archive-metadata", "archive entry size metadata is inconsistent")
                    require(actual_size == info.file_size,
                            "archive-metadata", "archive entry size metadata is inconsistent")

            require(top_level == {APP_NAME},
                    "archive-layout", "archive must contain only the LibFuturo.app top-level item")
            return len(infos), total_expanded
    except ArchiveFailure:
        raise
    except (OSError, zipfile.BadZipFile, zipfile.LargeZipFile, RuntimeError, EOFError) as error:
        raise ArchiveFailure("archive-metadata", "archive is unreadable or malformed") from error


def load_info_plist(bundle: Path) -> dict[str, object]:
    plist_path = bundle / "Contents" / "Info.plist"
    require(plist_path.is_file(), "bundle-plist", "Info.plist is missing")
    try:
        with plist_path.open("rb") as stream:
            info = plistlib.load(stream)
    except (OSError, plistlib.InvalidFileException, ValueError) as error:
        raise ArchiveFailure("bundle-plist", "Info.plist is unreadable") from error
    require(isinstance(info, dict), "bundle-plist", "Info.plist does not contain a dictionary")
    return info


def inspect_bundle(bundle: Path, profile: str | None = None) -> None:
    require(bundle.is_dir() and not bundle.is_symlink(),
            "bundle-layout", "extracted product app is missing or is not a directory")
    require(bundle.name == APP_NAME,
            "bundle-layout", "product bundle must be named LibFuturo.app")
    info = load_info_plist(bundle)
    require(info.get("CFBundleIdentifier") == EXPECTED_IDENTIFIER,
            "bundle-identity", "unexpected product bundle identifier")
    require(info.get("CFBundleExecutable") == EXECUTABLE_NAME,
            "bundle-identity", "unexpected product executable name")
    require(info.get("CFBundleShortVersionString") == EXPECTED_VERSION and
            info.get("CFBundleVersion") == EXPECTED_VERSION,
            "bundle-version", "unexpected product version")

    executable = bundle / "Contents" / "MacOS" / EXECUTABLE_NAME
    require(executable.is_file() and os.access(executable, os.X_OK),
            "bundle-executable", "named product executable is missing or not executable")
    arch_result = subprocess.run(
        ["/usr/bin/lipo", "-archs", str(executable)],
        capture_output=True,
        text=True,
        check=False,
    )
    architectures = arch_result.stdout.split()
    require(arch_result.returncode == 0 and architectures == ["arm64"],
            "bundle-architecture", "product executable is not arm64-only")

    contents = bundle / "Contents"
    if profile is None:
        profile = "core-wave" if any(
            (contents / notice).exists() for notice in PRODUCT_BOUNDARY.CORE_WAVE_NOTICES
        ) else "api7"
    dual_profile = any(
        (contents / notice).exists() for notice in DUAL_PROFILE_NOTICES
    )
    notices = REQUIRED_NOTICES + (DUAL_PROFILE_NOTICES if dual_profile else ())
    for notice in notices:
        require((contents / notice).is_file(),
                "bundle-notice", f"required notice is missing: {notice}")

    linked = subprocess.run(
        ["/usr/bin/otool", "-L", str(executable)],
        capture_output=True,
        text=True,
        check=False,
    )
    require(linked.returncode == 0,
            "bundle-linkage", "could not inspect product linked artifacts")
    linked_paths = [line.strip().split(" (", 1)[0]
                    for line in linked.stdout.splitlines()[1:]]
    missing_frameworks = [framework for framework in REQUIRED_FRAMEWORKS
                          if not any(path.startswith(
                              f"/System/Library/Frameworks/{framework}.framework/")
                                     for path in linked_paths)]
    require(not missing_frameworks,
            "bundle-linkage", "required linked framework is missing")

    try:
        PRODUCT_BOUNDARY.inspect_bundle(bundle, profile)
    except PRODUCT_BOUNDARY.BoundaryFailure as error:
        raise ArchiveFailure(error.category, str(error)) from error

    signature = subprocess.run(
        ["/usr/bin/codesign", "--verify", "--deep", "--strict", str(bundle)],
        capture_output=True,
        text=True,
        check=False,
    )
    require(signature.returncode == 0,
            "bundle-signature", "local code signature integrity check failed")


def inspect_archive(archive: Path, scratch_root: Path | None = None,
                    profile: str | None = None) -> tuple[int, int]:
    entries, expanded = preflight_archive(archive)
    scratch_context = tempfile.TemporaryDirectory(
        prefix="libfuturo-product-archive-",
        dir=str(scratch_root) if scratch_root is not None else None,
    )
    with scratch_context as scratch:
        extraction_root = Path(scratch)
        extracted = subprocess.run(
            ["/usr/bin/ditto", "-x", "-k", str(archive), str(extraction_root)],
            capture_output=True,
            text=True,
            check=False,
        )
        require(extracted.returncode == 0,
                "archive-extraction", "system ZIP extraction failed after preflight")
        children = sorted(extraction_root.iterdir(), key=lambda child: child.name)
        require(len(children) == 1 and children[0].name == APP_NAME,
                "archive-layout", "extraction did not produce only LibFuturo.app")
        inspect_bundle(children[0], profile)
    return entries, expanded


def replace_archive_member(
    source: Path,
    destination: Path,
    transform,
    additional: tuple[str, bytes, int | None] | None = None,
) -> None:
    with zipfile.ZipFile(source, "r") as original, zipfile.ZipFile(
        destination, "w", compression=zipfile.ZIP_DEFLATED
    ) as output:
        for info in original.infolist():
            data = original.read(info)
            result = transform(info, data)
            if result is None:
                continue
            member_info, member_data = result
            output.writestr(member_info, member_data)
        if additional is not None:
            name, data, mode = additional
            extra_info = zipfile.ZipInfo(name)
            extra_info.compress_type = zipfile.ZIP_DEFLATED
            extra_info.create_system = 3
            if mode is not None:
                extra_info.external_attr = mode << 16
            output.writestr(extra_info, data)


def with_member_change(name: str, replacement: bytes | None):
    def transform(info: zipfile.ZipInfo, data: bytes):
        if info.orig_filename == name:
            return None if replacement is None else (info, replacement)
        return info, data
    return transform


def add_binary_control_marker(binary: bytes, scratch: Path) -> bytes:
    marker = b"--test-panel-flow"
    probe = scratch / "binary-string-offsets"
    probe.write_bytes(binary)
    result = subprocess.run(
        ["/usr/bin/strings", "-a", "-t", "x", str(probe)],
        capture_output=True,
        text=True,
        check=False,
    )
    require(result.returncode == 0,
            "controls-fixture", "could not locate a product binary string for mutation")
    mutated = bytearray(binary)
    for line in result.stdout.splitlines():
        parts = line.strip().split(None, 1)
        if len(parts) != 2 or len(parts[1].encode("utf-8")) != len(marker):
            continue
        if parts[1].startswith("--"):
            continue
        try:
            offset = int(parts[0], 16)
        except ValueError:
            continue
        original = parts[1].encode("utf-8")
        if mutated[offset:offset + len(original)] != original:
            continue
        mutated[offset:offset + len(marker)] = marker
        return bytes(mutated)
    raise ArchiveFailure("controls-fixture", "no same-length binary string was found")


def check_archive_controls(candidate: Path, work_dir: Path,
                           profile: str | None = None) -> int:
    work_dir.mkdir(parents=True, exist_ok=True)
    scratch = work_dir / "validation-scratch"
    scratch.mkdir()
    entries, _ = inspect_archive(candidate, scratch, profile)
    require(not list(scratch.iterdir()),
            "controls-cleanup", "valid archive validation left temporary files behind")

    mutations: list[tuple[str, Path, str]] = []

    with zipfile.ZipFile(candidate, "r") as source:
        if profile is None:
            profile = "core-wave" if any(
                f"{APP_NAME}/Contents/{notice}" in source.namelist()
                for notice in PRODUCT_BOUNDARY.CORE_WAVE_NOTICES
            ) else "api7"
        dual_profile = any(
            f"{APP_NAME}/Contents/{notice}" in source.namelist()
            for notice in DUAL_PROFILE_NOTICES
        )
        notices = REQUIRED_NOTICES + (DUAL_PROFILE_NOTICES if dual_profile else ())
        if profile in PRODUCT_BOUNDARY.CORE_WAVE_PROFILES:
            notices += PRODUCT_BOUNDARY.CORE_WAVE_NOTICES
        for provider in PRODUCT_BOUNDARY.WAVE2_PROVIDERS.get(profile, ()):
            notices += PRODUCT_BOUNDARY.WAVE2_NOTICES[provider]
        for notice in notices:
            member = f"{APP_NAME}/Contents/{notice}"
            output = work_dir / f"missing-notice-{len(mutations)}.zip"
            replace_archive_member(candidate, output, with_member_change(member, None))
            mutations.append((f"missing notice {notice}", output, "bundle-notice"))

        info_member = f"{APP_NAME}/Contents/Info.plist"
        info_bytes = source.read(info_member)
        info = plistlib.loads(info_bytes)
        wrong_identity = dict(info)
        wrong_identity["CFBundleIdentifier"] = "org.libfuturo.mutated"
        identity_archive = work_dir / "wrong-identity.zip"
        replace_archive_member(candidate, identity_archive,
                               with_member_change(info_member, plistlib.dumps(wrong_identity)))
        mutations.append(("wrong product identifier", identity_archive, "bundle-identity"))

        wrong_version = dict(info)
        wrong_version["CFBundleShortVersionString"] = "99.0"
        version_archive = work_dir / "wrong-version.zip"
        replace_archive_member(candidate, version_archive,
                               with_member_change(info_member, plistlib.dumps(wrong_version)))
        mutations.append(("wrong product version", version_archive, "bundle-version"))

        executable_member = f"{APP_NAME}/Contents/MacOS/{EXECUTABLE_NAME}"
        executable_bytes = source.read(executable_member)
        require(len(executable_bytes) > 8 and executable_bytes[:4] == b"\xcf\xfa\xed\xfe",
                "controls-fixture", "product executable does not have a supported Mach-O header")
        x86_header = executable_bytes[:4] + (0x01000007).to_bytes(4, "little") + executable_bytes[8:]
        architecture_archive = work_dir / "wrong-architecture.zip"
        replace_archive_member(candidate, architecture_archive,
                               with_member_change(executable_member, x86_header))
        mutations.append(("wrong architecture", architecture_archive, "bundle-architecture"))

        arm64_without_loads = struct.pack(
            "<8I", 0xFEEDFACF, 0x0100000C, 0, 2, 0, 0, 0, 0
        )
        linkage_archive = work_dir / "missing-linked-framework.zip"
        replace_archive_member(candidate, linkage_archive,
                               with_member_change(executable_member, arm64_without_loads))
        mutations.append(("missing linked framework", linkage_archive, "bundle-linkage"))

        harness_archive = work_dir / "test-harness.zip"
        replace_archive_member(
            candidate, harness_archive, lambda info, data: (info, data),
            (f"{APP_NAME}/Contents/MacOS/host_audio", b"test harness", stat.S_IFREG | 0o755),
        )
        mutations.append(("test harness executable", harness_archive, "bundle-harness"))

        control_archive = work_dir / "test-only-control.zip"
        injected_control = add_binary_control_marker(executable_bytes, work_dir)
        replace_archive_member(
            candidate, control_archive,
            with_member_change(executable_member,
                               injected_control),
        )
        mutations.append(("test-only control", control_archive, "binary-argument-control"))

        content_archive = work_dir / "generated-content.zip"
        replace_archive_member(
            candidate, content_archive, lambda info, data: (info, data),
            (f"{APP_NAME}/Contents/Resources/diagnostic.a78", b"generated A78 content",
             stat.S_IFREG | 0o644),
        )
        mutations.append(("generated A78 content", content_archive, "bundle-content"))

        dmg_content_archive = work_dir / "generated-dmg-content.zip"
        replace_archive_member(
            candidate, dmg_content_archive, lambda info, data: (info, data),
            (f"{APP_NAME}/Contents/Resources/diagnostic.gb", b"generated DMG content",
             stat.S_IFREG | 0o644),
        )
        mutations.append(("generated DMG content", dmg_content_archive, "bundle-content"))

        if profile in PRODUCT_BOUNDARY.CORE_WAVE_PROFILES:
            gg_content_archive = work_dir / "generated-gg-content.zip"
            replace_archive_member(
                candidate, gg_content_archive, lambda info, data: (info, data),
                (f"{APP_NAME}/Contents/Resources/diagnostic.gg", b"generated GG content",
                 stat.S_IFREG | 0o644),
            )
            mutations.append(("generated GG content", gg_content_archive, "bundle-content"))

        symlink_archive = work_dir / "symlink-entry.zip"
        replace_archive_member(
            candidate, symlink_archive, lambda info, data: (info, data),
            (f"{APP_NAME}/Contents/Resources/unsafe-link", b"target",
             stat.S_IFLNK | 0o777),
        )
        mutations.append(("symlink archive entry", symlink_archive, "archive-entry-type"))

        traversal_archive = work_dir / "path-traversal.zip"
        replace_archive_member(
            candidate, traversal_archive, lambda info, data: (info, data),
            ("../../escaped.a78", b"must not be extracted", stat.S_IFREG | 0o644),
        )
        mutations.append(("path traversal entry", traversal_archive, "archive-path"))

        top_level_archive = work_dir / "unexpected-top-level.zip"
        replace_archive_member(
            candidate, top_level_archive, lambda info, data: (info, data),
            ("README.txt", b"unexpected", stat.S_IFREG | 0o644),
        )
        mutations.append(("unexpected top-level item", top_level_archive, "archive-layout"))

        duplicate_archive = work_dir / "duplicate-normalized-path.zip"
        duplicate_info = zipfile.ZipInfo(
            f"{APP_NAME}/./Contents/Info.plist",
        )
        duplicate_info.compress_type = zipfile.ZIP_DEFLATED
        duplicate_info.create_system = 3
        duplicate_info.external_attr = (stat.S_IFREG | 0o644) << 16
        replace_archive_member(
            candidate, duplicate_archive, lambda info, data: (info, data),
            (duplicate_info.filename, info_bytes, stat.S_IFREG | 0o644),
        )
        mutations.append(("duplicate normalized path", duplicate_archive, "archive-duplicate"))

        case_collision_archive = work_dir / "case-collision.zip"
        replace_archive_member(
            candidate, case_collision_archive, lambda info, data: (info, data),
            (f"libfuturo.app/Contents/Resources/collision", b"case collision",
             stat.S_IFREG | 0o644),
        )
        mutations.append(("case-insensitive path collision", case_collision_archive,
                          "archive-duplicate"))

    truncated_archive = work_dir / "truncated.zip"
    archive_bytes = candidate.read_bytes()
    require(len(archive_bytes) > 22,
            "controls-fixture", "candidate ZIP is too short to make a truncation control")
    truncated_archive.write_bytes(archive_bytes[:-22])
    mutations.append(("malformed ZIP metadata", truncated_archive, "archive-metadata"))

    for label, mutation, expected_category in mutations:
        try:
            inspect_archive(mutation, scratch, profile)
        except ArchiveFailure as error:
            require(error.category == expected_category,
                    "controls-calibration",
                    f"{label} was rejected as {error.category}, expected {expected_category}")
        else:
            raise ArchiveFailure("controls-calibration", f"{label} was accepted")
        require(not list(scratch.iterdir()),
                "controls-cleanup", f"{label} validation left temporary files behind")

    print(f"product_archive_controls: accepted=1 rejected={len(mutations)} "
          f"cleanup=confirmed result=pass")
    return len(mutations)


def main() -> int:
    parser = argparse.ArgumentParser()
    actions = parser.add_mutually_exclusive_group(required=True)
    actions.add_argument("--archive", type=Path,
                         help="preflight, safely extract to temporary storage, and inspect the app")
    actions.add_argument("--preflight", type=Path,
                         help="validate ZIP paths, entry types, metadata, size, and CRC before extraction")
    actions.add_argument("--bundle", type=Path,
                         help="inspect an already extracted LibFuturo.app")
    actions.add_argument("--controls", type=Path,
                         help="create temporary altered archive copies and verify their rejection")
    parser.add_argument("--scratch-root", type=Path,
                        help="parent for short-lived archive inspection extraction")
    parser.add_argument("--work-dir", type=Path,
                        help="temporary work area for archive mutation controls")
    parser.add_argument("--profile", choices=("api7", "core-wave", *PRODUCT_BOUNDARY.WAVE2_PROVIDERS),
                        help="require an explicit product profile instead of selecting by notices")
    args = parser.parse_args()

    try:
        if args.preflight is not None:
            entries, expanded = preflight_archive(args.preflight)
            print(f"product_archive_preflight: top_level={APP_NAME} entries={entries} "
                  f"expanded_bytes={expanded} result=pass")
        elif args.bundle is not None:
            inspect_bundle(args.bundle, args.profile)
            print("product_archive_bundle: identity=org.libfuturo.player version=0.4.0 "
                  "architecture=arm64 notices=complete linked-artifacts=complete "
                  "test-surface=absent signature=integrity-only "
                  "evidence=local-development distribution=not-qualified result=pass")
        elif args.archive is not None:
            entries, expanded = inspect_archive(args.archive, args.scratch_root,
                                                args.profile)
            print(f"product_archive: top_level={APP_NAME} entries={entries} "
                  f"expanded_bytes={expanded} identity=org.libfuturo.player version=0.4.0 "
                  "architecture=arm64 notices=complete linked-artifacts=complete "
                  "test-surface=absent signature=integrity-only "
                  "evidence=local-development distribution=not-qualified result=pass")
        else:
            require(args.work_dir is not None,
                    "controls-usage", "--controls requires --work-dir")
            check_archive_controls(args.controls, args.work_dir, args.profile)
    except ArchiveFailure as error:
        print(f"product_archive: {error.category}: {error} result=fail", file=sys.stderr)
        return 1
    except (OSError, subprocess.SubprocessError, zipfile.BadZipFile, ValueError) as error:
        print(f"product_archive: archive-processing: {error} result=fail", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

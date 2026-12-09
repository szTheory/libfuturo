#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Verify sanitized native-candidate evidence and an optional install readback."""

from __future__ import annotations

import hashlib
import json
import os
import plistlib
import re
import stat
import subprocess
import sys
from pathlib import Path
from typing import Any


EXPECTED_BUNDLE_ID = "org.libfuturo.player"
EXPECTED_EXECUTABLE = "libfuturo_player"
EXPECTED_CORE_BUILD = "nesturbator-939bfbed1c72586fa101959794b60039f31754e8"
EXPECTED_NOTICES = {
    "Contents/Resources/Notices/Nesturbator/LICENSE":
        "4cb11312555fd29cd753da2c92771282efbba5287d9b7167038146f57e869ca6",
    "Contents/Resources/Notices/Nesturbator/THIRD-PARTY-NOTICES.md":
        "bae8c9435c05d019c176bc44a99699e1c2833e7f259fb8b8d38875b5d8105f32",
    "Contents/Resources/Notices/Nesturbator/DABG-ZLIB-LICENSE.txt":
        "06fa223afb2949c20e030910d7010af2100a9e42ffa3d3f3c1c0307ec2903fdc",
}


class VerificationError(Exception):
    pass


def fail(message: str) -> None:
    raise VerificationError(message)


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def inspect_bundle(bundle: Path) -> dict[str, Any]:
    if not bundle.is_dir() or bundle.is_symlink():
        fail("bundle is missing or is a symlink")
    info_path = bundle / "Contents" / "Info.plist"
    try:
        with info_path.open("rb") as stream:
            info = plistlib.load(stream)
    except (OSError, plistlib.InvalidFileException):
        fail("bundle Info.plist is invalid")
    bundle_id = info.get("CFBundleIdentifier")
    executable_name = info.get("CFBundleExecutable")
    if bundle_id != EXPECTED_BUNDLE_ID or executable_name != EXPECTED_EXECUTABLE:
        fail("bundle identity does not match the experimental player")
    executable = bundle / "Contents" / "MacOS" / executable_name
    if executable.is_symlink() or not executable.is_file() or not os.access(executable, os.X_OK):
        fail("bundle executable is missing or not executable")

    files: list[dict[str, Any]] = []
    for path in sorted(bundle.rglob("*")):
        if path.is_symlink():
            fail("bundle contains an unexpected symlink")
        if not path.is_file():
            continue
        relative = path.relative_to(bundle).as_posix()
        mode = stat.S_IMODE(path.stat().st_mode)
        files.append({"path": relative, "mode": f"{mode:04o}", "sha256": sha256_file(path)})

    inventory_digest = hashlib.sha256()
    for entry in files:
        inventory_digest.update(
            f"{entry['path']}\0{entry['mode']}\0{entry['sha256']}\n".encode("utf-8")
        )

    signature = subprocess.run(
        ["/usr/bin/codesign", "--verify", "--deep", "--strict", str(bundle)],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        check=False,
    )
    if signature.returncode != 0:
        fail("strict bundle signature verification failed")
    requirement = subprocess.run(
        ["/usr/bin/codesign", "-dr", "-", str(bundle)],
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
        check=False,
    )
    if requirement.returncode != 0:
        fail("bundle designated requirement is unavailable")
    requirement_lines = (requirement.stdout + "\n" + requirement.stderr).strip().splitlines()
    requirement_text = [line for line in requirement_lines if line.startswith("# designated =>")]
    if len(requirement_text) != 1:
        fail("bundle designated requirement is malformed")
    designated_requirement = requirement_text[0].removeprefix("# designated => ")
    if not re.fullmatch(r'cdhash H"[0-9a-f]{40}"', designated_requirement):
        fail("bundle designated requirement is malformed")
    lipo = subprocess.run(
        ["/usr/bin/lipo", str(executable), "-verify_arch", "arm64"],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        check=False,
    )
    if lipo.returncode != 0:
        fail("bundle executable is not native arm64")
    executable_bytes = executable.read_bytes()
    if EXPECTED_CORE_BUILD.encode("ascii") not in executable_bytes:
        fail("bundle does not contain the receipt-bound Nesturbator build identity")
    if any(Path(entry["path"]).suffix.lower() in {".nes", ".rom", ".a78", ".dmg", ".gb"}
           for entry in files):
        fail("bundle contains game or ROM content")
    if any("test" in Path(entry["path"]).name.lower() or
           "supervisor" in Path(entry["path"]).name.lower() for entry in files):
        fail("bundle contains a test or supervisor surface")

    file_hashes = {entry["path"]: entry["sha256"] for entry in files}
    if any(file_hashes.get(path) != digest for path, digest in EXPECTED_NOTICES.items()):
        fail("bundle license or notice hashes do not match the pinned package")
    return {
        "bundle_id": bundle_id,
        "executable": executable_name,
        "product_version": info.get("CFBundleShortVersionString"),
        "executable_sha256": sha256_file(executable),
        "inventory_sha256": inventory_digest.hexdigest(),
        "files": files,
        "designated_requirement": designated_requirement,
    }


def require_equal(label: str, actual: Any, expected: Any) -> None:
    if actual != expected:
        fail(f"{label} differs from recorded evidence")


def main() -> int:
    if len(sys.argv) != 4:
        print("usage: verify-local-player-install.py EVIDENCE.json CANDIDATE.app TARGET.app", file=sys.stderr)
        return 2
    evidence_path, candidate_path, target_path = map(Path, sys.argv[1:])
    try:
        evidence = json.loads(evidence_path.read_text(encoding="utf-8"))
        candidate = inspect_bundle(candidate_path)
        recorded = evidence["candidate"]
        require_equal("candidate bundle identifier", candidate["bundle_id"], EXPECTED_BUNDLE_ID)
        require_equal("candidate product version", candidate["product_version"], recorded["product_version"])
        require_equal("candidate executable SHA-256", candidate["executable_sha256"], recorded["executable_sha256"])
        require_equal("candidate inventory SHA-256", candidate["inventory_sha256"], recorded["inventory_sha256"])
        require_equal("candidate inventory", candidate["files"], recorded["files"])
        require_equal("candidate designated requirement", candidate["designated_requirement"], recorded["signature"]["designated_requirement"])
        require_equal("recorded strict signature status", recorded["signature"]["strict_verification"], "pass")
        require_equal("recorded product-surface assertion", recorded["rom_or_test_surface"], "absent")

        install = evidence["install"]
        status = install["status"]
        if status == "installed":
            target = inspect_bundle(target_path)
            require_equal("installed bundle identity", target["bundle_id"], candidate["bundle_id"])
            require_equal("installed executable digest", target["executable_sha256"], candidate["executable_sha256"])
            require_equal("installed product inventory", target["files"], candidate["files"])
            require_equal("installed designated requirement", target["designated_requirement"], candidate["designated_requirement"])
            if install.get("installer_invoked") is not True or install.get("candidate_installed") is not True:
                fail("installed status is missing transaction assertions")
        elif status in {"deferred-active", "blocked-native-launch", "not-attempted"}:
            if install.get("installer_invoked") is not False or install.get("candidate_installed") is not False:
                fail("non-installed status incorrectly claims an installer run")
            if install.get("existing_running_app_changed") is not False:
                fail("non-installed status does not preserve the existing app")
            if not isinstance(install.get("next_action"), str) or not install["next_action"].strip():
                fail("non-installed status lacks a concrete next action")
            if status == "deferred-active":
                inventory = install.get("exact_target_process_inventory")
                if not isinstance(inventory, dict):
                    fail("active deferral lacks exact-target process evidence")
                require_equal("recorded target process inventory", inventory.get("status"), "active")
            if status == "blocked-native-launch":
                require_equal("recorded launch-gate status", evidence["checks"]["native_product_launch"]["status"], "failed")
                require_equal("recorded target process inventory", install["exact_target_process_inventory"]["status"], "inconclusive")
        else:
            fail("unknown install status")
    except VerificationError as error:
        print(f"local_player_install_verification: result=fail reason={error}", file=sys.stderr)
        return 1
    except KeyError as error:
        print(f"local_player_install_verification: result=fail missing-field={error.args[0]}", file=sys.stderr)
        return 1
    except (OSError, TypeError, json.JSONDecodeError) as error:
        print(f"local_player_install_verification: result=fail reason={type(error).__name__}", file=sys.stderr)
        return 1
    print(f"local_player_install_verification: candidate=pass install={status} result=pass")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

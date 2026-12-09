#!/usr/bin/env python3
"""Build the fixed Phase 8 payload, preflight it offline, and validate evidence."""

from __future__ import annotations

import argparse
import ast
import base64
import hashlib
import io
import json
import os
from pathlib import Path, PurePosixPath
import re
import signal
import shutil
import stat
import subprocess
import sys
import tarfile
import tempfile
from datetime import datetime, timedelta, timezone
from typing import Any

try:
    import lzma
except ImportError:  # Some Python builds omit the optional stdlib extension.
    lzma = None  # type: ignore[assignment]


ROOT = Path(__file__).resolve().parents[1]
PHASE_DIR = ROOT / ".planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility"
EVIDENCE_PATH = PHASE_DIR / "evidence/desktop-feasibility.json"
ORIGINAL_RECOVERY_EVIDENCE_PATH = PHASE_DIR / "evidence/desktop-feasibility-replacement.json"
REPLACEMENT_EVIDENCE_PATH = PHASE_DIR / "evidence/desktop-feasibility-replacement-attempt-2.json"
ATTEMPT3_EVIDENCE_PATH = PHASE_DIR / "evidence/desktop-feasibility-replacement-attempt-3.json"
ATTEMPT4_EVIDENCE_PATH = PHASE_DIR / "evidence/desktop-feasibility-replacement-attempt-4.json"
ATTEMPT4_REVIEW_PATH = PHASE_DIR / "08-06-REVIEW.md"
ATTEMPT4_OPERATION_REVIEW_PATH = PHASE_DIR / "08-06-OPERATION-REVIEW.md"
ATTEMPT4_READBACK_WRAPPER = ROOT.parent / "aws-personal/scripts/libfuturo-desktop-sdl-feasibility-attempt-4-readback"
ATTEMPT5_EVIDENCE_PATH = PHASE_DIR / "evidence/desktop-feasibility-attempt-5.json"
PRIVATE_SESSION_READINESS_PATH = PHASE_DIR / "evidence/phase8-private-session-readiness-14.json"
PRIVATE_SESSION_READINESS_FOLLOWUP_02_PATH = PHASE_DIR / "evidence/phase8-private-session-readiness-14-follow-up-02.json"
PRIVATE_SESSION_READINESS_FOLLOWUP_03_PATH = PHASE_DIR / "evidence/phase8-private-session-readiness-14-follow-up-03.json"
PRIVATE_SESSION_READINESS_AFTER_XDCV_INSTALL_PATH = PHASE_DIR / "evidence/phase8-private-session-readiness-14-after-xdcv-install-01.json"
PRIVATE_DCV_INVENTORY_DIAGNOSTIC_PATH = PHASE_DIR / "evidence/phase8-private-dcv-inventory-diagnostic-14.json"
PRIVATE_DCV_INVENTORY_DIAGNOSTIC_02_PATH = PHASE_DIR / "evidence/phase8-private-dcv-inventory-diagnostic-14-follow-up-02.json"
PRIVATE_DCV_INVENTORY_DIAGNOSTIC_03_PATH = PHASE_DIR / "evidence/phase8-private-dcv-inventory-diagnostic-14-follow-up-03.json"
PRIVATE_DCV_INVENTORY_DIAGNOSTIC_04_PATH = PHASE_DIR / "evidence/phase8-private-dcv-inventory-diagnostic-14-follow-up-04.json"
PRIVATE_XDCV_DIAGNOSTIC_FOLLOWUP_01_PATH = PHASE_DIR / "evidence/phase8-private-xdcv-diagnostic-14-follow-up-01.json"
PRIVATE_XDCV_INSTALL_FOLLOWUP_01_PATH = PHASE_DIR / "evidence/phase8-private-xdcv-install-14-follow-up-01.json"
ATTEMPT5_REVIEW_PATH = PHASE_DIR / "08-10-REVIEW.md"
ATTEMPT5_OPERATION_REVIEW_PATH = PHASE_DIR / "08-10-OPERATION-REVIEW.md"
ATTEMPT5_PRIVATE_WRAPPER = ROOT.parent / "aws-personal/scripts/libfuturo-aws"
DELIVERY_DIAGNOSTIC_PATH = PHASE_DIR / "evidence/desktop-feasibility-delivery-diagnostic.json"
AUTHORIZED_DELIVERY_DIAGNOSTIC_PATH = PHASE_DIR / "evidence/desktop-feasibility-delivery-diagnostic-authorized-read.json"
AUTHORIZED_DELIVERY_DIAGNOSTIC_RETRY_2_PATH = PHASE_DIR / "evidence/desktop-feasibility-delivery-diagnostic-authorized-read-retry-2.json"
AUTHORIZED_DELIVERY_DIAGNOSTIC_08_08_PATH = PHASE_DIR / "evidence/desktop-feasibility-delivery-diagnostic-08-08.json"
AUTHORIZED_DELIVERY_DIAGNOSTIC_08_08_FOLLOW_UP_PREFIX = "desktop-feasibility-delivery-diagnostic-08-08-follow-up-"
AUTHORIZED_DELIVERY_DIAGNOSTIC_08_08_FOLLOW_UP_LIMIT = 16
PROBE_DIR = ROOT / "tests/ubuntu-desktop-feasibility"
SDL_URL = "https://github.com/libsdl-org/SDL/releases/download/release-3.4.20/SDL3-3.4.20.tar.gz"
SDL_SHA256 = "f3bb06f55bed9557227a700af2ea62e49497ebdf58037732a731a5fb3ef8581f"
DOCUMENT_NAME = "LibFuturo-DesktopSDLFeasibility"
DOCUMENT_SCHEMA = "libfuturo.phase8.ssm-document.v1"
EVIDENCE_SCHEMA = "libfuturo.phase8.evidence.v1"
REPLACEMENT_EVIDENCE_SCHEMA = "libfuturo.phase8.replacement-evidence.v1"
GUEST_SCHEMA_V1 = "libfuturo.phase8.guest-result.v1"
GUEST_SCHEMA = "libfuturo.phase8.guest-result.v2"
REPLACEMENT_EXPECTED_HASH_ENV = "LIBFUTURO_PHASE8_EXPECTED_DOCUMENT_SHA256"
PRIOR_EVIDENCE_SHA256 = "2040ded31f602861da2286df6cc38f3fb23d621b37095983512078c8ad0a1f6a"
ATTEMPT2_EVIDENCE_SHA256 = "fdd16eb8ead779c3d5cc634a3b479d4f5735bcdf3096dd8a65ffb2149293930c"
ATTEMPT2_DOCUMENT_SHA256 = "d212ea52e68c8d1785a696ee8394b9ac9ed6d2b58843ba1a9a3ec10c1f0910bc"
# The attempt-2 evidence's `prior_attempt` field pins the original invocation.
# Pin attempt 2's own private reservation separately from the audited v3 envelope.
ATTEMPT2_RESERVATION_SHA256 = "2c4f988575758510bf54447d6b03b4f5a741972b5cc98f9c2eab3e2e0d710b92"
# AWS SSM's Sha256 document hash is distinct from the local canonical proposal
# digest; pin the exact readback hash for immutable version 3 separately.
ATTEMPT3_SERVICE_SHA256 = "1f675cf6cca873d08d5530deb27d43ec30cb0afd1afa64acd72a80f07ede07f4"
ORIGINAL_RECOVERY_EVIDENCE_SHA256 = "cb3e241c57152b3f5f7b3de53664a692b226dd9f7cc6c6a8d795fd6f3918b7fb"
ATTEMPT3_EVIDENCE_SCHEMA = "libfuturo.phase8.attempt-3-evidence.v1"
ATTEMPT3_HISTORICAL_SOURCE_SHA256 = {
    "tests/ubuntu-desktop-feasibility/CMakeLists.txt": "9367d95f7bf5043369a109485dc30fc1ef641535e690fa1c644bc7a33ba8c6ce",
    "tests/ubuntu-desktop-feasibility/desktop_probe.c": "37114257fc46df4a50663464d5f803e54f77b2e4799f477a077ebf3e391a0e3c",
    "tests/ubuntu-desktop-feasibility/portal-control.py": "146b4188f07d6b0aaa7467e810ac65108870a77d417ad974c56a81ac19a99276",
    "tests/ubuntu-desktop-feasibility/run-guest.sh": "141ae34526d1c820af7a15b3b7a6bdaf356bf850086b560233b5144b1bd0feb1",
    "tests/ubuntu-desktop-feasibility/session-recovery.py": "d95a164d2c01bdf3edb889dd12be2810630df34f202ea59270f87316027e31aa",
    "tests/ubuntu-desktop-feasibility/session-unlock.py": "d1220139063a74efcb02f2d646f8312f16cc1d34ddb0340b2e0e98b4064ffde6",
}
ATTEMPT4_EVIDENCE_SCHEMA = "libfuturo.phase8.attempt-4-evidence.v1"
ATTEMPT5_EVIDENCE_SCHEMA = "libfuturo.phase8.attempt-5-evidence.v1"
PRIVATE_SESSION_READINESS_SCHEMA = "libfuturo.phase8.private-session-readiness.v1"
PRIVATE_DCV_INVENTORY_DIAGNOSTIC_SCHEMA = "libfuturo.phase8.dcv-inventory-diagnostic.v1"
PRIVATE_XDCV_DIAGNOSTIC_SCHEMA = "libfuturo.phase8.xdcv-support-diagnostic.v1"
PRIVATE_XDCV_INSTALL_SCHEMA_V1 = "libfuturo.phase8.xdcv-package-install.v1"
PRIVATE_XDCV_INSTALL_SCHEMA = "libfuturo.phase8.xdcv-package-install.v2"
DELIVERY_DIAGNOSTIC_SCHEMA = "libfuturo.phase8.delivery-diagnostic.v1"
AUTHORIZED_DELIVERY_DIAGNOSTIC_SCHEMA = "libfuturo.phase8.authorized-delivery-diagnostic.v1"
DELIVERY_DIAGNOSTIC_SHA256 = "9c3bf461f26573ede372ba727d52c6ce3dc06fd67a5a17c8f67bc05531b97433"
PRIOR_DELIVERY_DIAGNOSTIC_SHA256 = "2677ebae9a6ea9d16a0e3bb6dc433e834b8a4bbd21463f185064c2dbeac16dd6"
MAX_DELIVERY_DIAGNOSTIC_BYTES = 16 * 1024
MAX_AUTHORIZED_DELIVERY_DIAGNOSTIC_BYTES = 8 * 1024
MAX_CONSOLE_MARKER_BUFFER_BYTES = 8 * 1024
OBSERVATION_STATES = {
    "verified", "not_observed", "unavailable", "denied", "mismatch", "ambiguous", "invalid", "timeout",
}
SSM_STATUS_DETAILS = {
    "Pending", "In Progress", "Delayed", "Success", "Delivery Timed Out", "Execution Timed Out",
    "Failed", "Cancelled", "Undeliverable", "Terminated",
}
SSM_INVOCATION_STATUSES = {
    "Pending", "InProgress", "Delayed", "Success", "Cancelled", "TimedOut", "Failed",
    "Cancelling", "Undeliverable", "Terminated", "Unknown",
}
SSM_NON_EXECUTION_TERMINAL_DETAILS = {"Delivery Timed Out", "Undeliverable"}
CONSOLE_PHASES = {"apt_update", "dcv_install", "desktop_ready"}
ORIGINAL_DOCUMENT_SHA256 = "ac796ca34c102ccd3a87e7f7002155cb2b4d5e1c08d6e1fc271312f94110e167"
MAX_DOCUMENT_BYTES = 51200
MAX_GUEST_OUTPUT_BYTES = 4096
EXPECTED_PAYLOAD_TAR_BYTES = 225280
PAYLOAD_LZMA_MEMORY_LIMIT = 8 * 1024 * 1024
MAX_ARCHIVE_BYTES = 100 * 1024 * 1024
MAX_ARCHIVE_MEMBERS = 30000
MAX_ARCHIVE_TOTAL_BYTES = 1024 * 1024 * 1024
PACKAGE_INSTALL_LIMIT_SECONDS = 120
PACKAGE_ALLOWLIST = (
    "build-essential",
    "cmake",
    "pkg-config",
    "libpulse-dev",
    "python3-gi",
    "python3-pyatspi",
    "gir1.2-atspi-2.0",
    "libx11-dev",
    "libxext-dev",
    "libxrandr-dev",
    "libxcursor-dev",
    "libxfixes-dev",
    "libxi-dev",
    "libxss-dev",
)

LEGACY_PAYLOAD_PATHS = (
    Path("tests/ubuntu-desktop-feasibility/CMakeLists.txt"),
    Path("tests/ubuntu-desktop-feasibility/desktop_probe.c"),
    Path("tests/ubuntu-desktop-feasibility/portal-control.py"),
    Path("tests/ubuntu-desktop-feasibility/session-unlock.py"),
    Path("tests/ubuntu-desktop-feasibility/run-guest.sh"),
)
ATTEMPT3_PAYLOAD_PATHS = LEGACY_PAYLOAD_PATHS + (
    Path("tests/ubuntu-desktop-feasibility/session-recovery.py"),
)
PAYLOAD_PATHS = ATTEMPT3_PAYLOAD_PATHS
PRE_UNLOCK_PAYLOAD_PATHS = tuple(
    relative for relative in LEGACY_PAYLOAD_PATHS if relative.name != "session-unlock.py"
)

SCENARIO_KEYS = (
    "window_shown",
    "window_resize",
    "fullscreen_enter",
    "fullscreen_exit",
    "portal_cancel",
    "portal_accept",
    "portal_quit",
    "callback_copy",
    "event_loop_progress",
    "a78_audio",
    "dmg_audio",
    "device_loss",
    "device_unavailable",
)
SCENARIO_STATES = {"pass", "fail", "not_run"}
C_FAILURE_STAGES = {
    "none",
    "preflight",
    "window_shown",
    "window_resize",
    "fullscreen_enter",
    "fullscreen_exit",
    "portal_cancel",
    "portal_accept",
    "callback_copy",
    "portal_quit",
    "audio_a78",
    "audio_dmg",
    "audio_loss_unavailable",
}


class ValidationError(ValueError):
    """A fail-closed validation error with safe, non-identifying text."""


def canonical_json(value: Any) -> bytes:
    return json.dumps(value, sort_keys=True, separators=(",", ":"), ensure_ascii=True).encode("utf-8")


def _unique_json_object(pairs: list[tuple[str, Any]]) -> dict[str, Any]:
    value: dict[str, Any] = {}
    for key, item in pairs:
        if key in value:
            raise ValueError("duplicate JSON key")
        value[key] = item
    return value


def sha256_bytes(value: bytes) -> str:
    return hashlib.sha256(value).hexdigest()


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as source:
        for chunk in iter(lambda: source.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def source_hashes() -> dict[str, str]:
    hashes: dict[str, str] = {}
    for relative in PAYLOAD_PATHS:
        path = ROOT / relative
        if not path.is_file() or path.is_symlink():
            raise ValidationError(f"payload source missing or unsafe: {relative.as_posix()}")
        hashes[relative.as_posix()] = sha256_file(path)
    return hashes


def payload_xz_filters() -> list[dict[str, Any]]:
    if lzma is None:
        raise ValidationError("Python stdlib lzma support is required for the bounded SSM payload")
    return [
        {
            "id": lzma.FILTER_LZMA2,
            "dict_size": 256 * 1024,
            "lc": 3,
            "lp": 0,
            "pb": 0,
            "mode": lzma.MODE_NORMAL,
            "nice_len": 192,
            "mf": lzma.MF_BT4,
            "depth": 0,
        }
    ]


def deterministic_payload() -> tuple[bytes, str, dict[str, str], int, list[tuple[str, int]]]:
    if lzma is None:
        raise ValidationError("Python stdlib lzma support is required for the bounded SSM payload")
    hashes = source_hashes()
    raw_tar = io.BytesIO()
    members: list[tuple[str, int]] = []
    with tarfile.open(fileobj=raw_tar, mode="w", format=tarfile.USTAR_FORMAT) as archive:
        for relative in PAYLOAD_PATHS:
            path = ROOT / relative
            content = path.read_bytes()
            member_name = f"phase8/{relative.name}"
            info = tarfile.TarInfo(member_name)
            info.size = len(content)
            info.mtime = 0
            info.uid = 0
            info.gid = 0
            info.uname = ""
            info.gname = ""
            info.mode = 0o755 if relative.name == "run-guest.sh" else 0o644
            archive.addfile(info, io.BytesIO(content))
            members.append((member_name, len(content)))
    tar_bytes = raw_tar.getvalue()
    if len(tar_bytes) != EXPECTED_PAYLOAD_TAR_BYTES:
        raise ValidationError("fixed USTAR payload size changed; review the document-size budget")
    payload = lzma.compress(
        tar_bytes,
        format=lzma.FORMAT_XZ,
        check=lzma.CHECK_CRC64,
        filters=payload_xz_filters(),
    )
    return payload, sha256_bytes(payload), hashes, len(tar_bytes), members


def remap_payload_braces(encoded: bytes) -> bytes:
    """Move Base85 braces into two characters verified unused by this payload."""
    if not isinstance(encoded, bytes) or any(character in encoded for character in b",:"):
        raise ValidationError("Base85 payload uses a reserved remap character")
    remapped = encoded.translate(bytes.maketrans(b"{}", b",:"))
    if (len(remapped) != len(encoded)
            or b"{" in remapped
            or b"}" in remapped
            or remapped.translate(bytes.maketrans(b",:", b"{}")) != encoded):
        raise ValidationError("Base85 brace remap is not a bijection")
    return remapped


def restore_payload_braces(remapped: bytes) -> bytes:
    if not isinstance(remapped, bytes) or b"{" in remapped or b"}" in remapped:
        raise ValidationError("transport payload contains an unmapped brace")
    encoded = remapped.translate(bytes.maketrans(b",:", b"{}"))
    if encoded.translate(bytes.maketrans(b"{}", b",:")) != remapped:
        raise ValidationError("transport payload brace mapping is invalid")
    return encoded


def decode_payload_archive(
    remapped: bytes,
    expected_encoded_bytes: int,
    expected_payload_bytes: int,
    expected_payload_sha256: str,
    expected_tar_bytes: int,
    expected_members: list[tuple[str, int]],
) -> tuple[bytes, list[tuple[str, bytes]]]:
    encoded = restore_payload_braces(remapped)
    if len(encoded) != expected_encoded_bytes:
        raise ValidationError("transport payload length does not match the fixed document")
    try:
        payload = base64.b85decode(encoded)
    except ValueError as error:
        raise ValidationError("transport payload is not valid Base85") from error
    if len(payload) != expected_payload_bytes or sha256_bytes(payload) != expected_payload_sha256:
        raise ValidationError("compressed archive identity does not match the fixed document")
    try:
        decompressor = lzma.LZMADecompressor(
            format=lzma.FORMAT_XZ,
            memlimit=PAYLOAD_LZMA_MEMORY_LIMIT,
        )
        tar_bytes = decompressor.decompress(payload, max_length=expected_tar_bytes + 1)
    except (EOFError, lzma.LZMAError, ValueError) as error:
        raise ValidationError("compressed archive is not a bounded XZ stream") from error
    if (len(tar_bytes) != expected_tar_bytes
            or not decompressor.eof
            or decompressor.unused_data):
        raise ValidationError("decompressed archive size or stream boundary is invalid")
    try:
        with tarfile.open(fileobj=io.BytesIO(tar_bytes), mode="r:") as archive:
            actual_members = archive.getmembers()
            actual_shape = [(member.name, member.size) for member in actual_members]
            if (actual_shape != expected_members
                    or any(not member.isfile() or member.issym() or member.islnk() for member in actual_members)):
                raise ValidationError("USTAR member list does not match the fixed payload")
            extracted: list[tuple[str, bytes]] = []
            for member in actual_members:
                source = archive.extractfile(member)
                if source is None:
                    raise ValidationError("USTAR payload member could not be read")
                content = source.read(member.size + 1)
                if len(content) != member.size:
                    raise ValidationError("USTAR payload member size is invalid")
                extracted.append((member.name, content))
    except (tarfile.TarError, OSError) as error:
        raise ValidationError("compressed payload is not the expected USTAR archive") from error
    return payload, extracted


def decoder_script(remapped: bytes, payload: bytes, payload_hash: str, tar_bytes: int,
                   members: list[tuple[str, int]]) -> str:
    encoded_bytes = len(restore_payload_braces(remapped))
    member_literal = repr(members)
    return "\n".join((
        "import base64,hashlib,io,lzma,os,sys,tarfile",
        f"e={remapped.decode('ascii')!r}.encode('ascii')",
        f"assert len(e)=={encoded_bytes}",
        "e=e.translate(bytes.maketrans(b',:',b'{}'))",
        f"p=base64.b85decode(e); assert len(p)=={len(payload)} and hashlib.sha256(p).hexdigest()=={payload_hash!r}",
        f"d=lzma.LZMADecompressor(format=lzma.FORMAT_XZ,memlimit={PAYLOAD_LZMA_MEMORY_LIMIT})",
        f"t=d.decompress(p,max_length={tar_bytes + 1}); assert len(t)=={tar_bytes} and d.eof and not d.unused_data",
        "a=tarfile.open(fileobj=io.BytesIO(t),mode='r:'); m=a.getmembers()",
        f"w={member_literal}; assert [(x.name,x.size) for x in m]==w and all(x.isfile() for x in m)",
        "root=os.path.join(sys.argv[1],'source')",
        "os.makedirs(os.path.join(root,'phase8'),exist_ok=True)",
        "for x in m:",
        " f=a.extractfile(x); b=f.read(x.size+1) if f else b''; assert len(b)==x.size",
        " q=os.path.join(root,x.name); open(q,'xb').write(b); os.chmod(q,x.mode)",
        "",
    ))


def fixed_document() -> dict[str, Any]:
    payload, payload_hash, hashes, tar_bytes, members = deterministic_payload()
    payload_b85 = remap_payload_braces(base64.b85encode(payload))
    embedded_decoder = decoder_script(payload_b85, payload, payload_hash, tar_bytes, members)
    command = "\n".join(
        (
            "set -eu",
            "umask 077",
            "work=$(mktemp -d /tmp/libfuturo-phase8-payload.XXXXXX)",
            "cleanup() { rm -rf -- \"$work\"; }",
            "trap cleanup EXIT",
            "trap 'exit 129' HUP",
            "trap 'exit 130' INT",
            "trap 'exit 143' TERM",
            "python3 -I - \"$work\" <<'PY'",
            embedded_decoder,
            "PY",
            "cd \"$work/source/phase8\"",
            "bash ./run-guest.sh",
        )
    )
    return {
        "schemaVersion": "2.2",
        "description": "Fixed parameter-free LibFuturo Phase 8 Ubuntu SDL desktop feasibility probe.",
        "parameters": {},
        "mainSteps": [
            {
                "action": "aws:runShellScript",
                "name": "fixedDesktopSDLFeasibility",
                "inputs": {"timeoutSeconds": "900", "runCommand": [command]},
            }
        ],
        "_libfuturo": {
            "schema": DOCUMENT_SCHEMA,
            "documentName": DOCUMENT_NAME,
            "payloadSha256": payload_hash,
            "payloadBytes": len(payload),
            "payloadEncodedBytes": len(restore_payload_braces(payload_b85)),
            "payloadTarBytes": tar_bytes,
            "payloadMembers": [{"name": name, "bytes": size} for name, size in members],
            "sourceSha256": hashes,
        },
    }


def public_document_content(document: dict[str, Any]) -> dict[str, Any]:
    """Remove local verification metadata before sending the SSM document body."""
    return {key: value for key, value in document.items() if key != "_libfuturo"}


def canonical_document_digest(document: dict[str, Any]) -> str:
    return sha256_bytes(canonical_json(public_document_content(document)))


def validate_archive(path: Path) -> dict[str, Any]:
    if path.is_symlink() or not path.is_file():
        raise ValidationError("SDL archive must be a regular file")
    size = path.stat().st_size
    if size <= 0 or size > MAX_ARCHIVE_BYTES:
        raise ValidationError("SDL archive size is outside the approved bound")
    digest = sha256_file(path)
    if digest != SDL_SHA256:
        raise ValidationError("SDL archive SHA-256 does not match the pinned release")

    members = 0
    total_size = 0
    seen: set[str] = set()
    root_seen = False
    try:
        with tarfile.open(path, mode="r:gz") as archive:
            for item in archive:
                members += 1
                if members > MAX_ARCHIVE_MEMBERS:
                    raise ValidationError("SDL archive contains too many members")
                name = item.name
                posix = PurePosixPath(name)
                if name in seen or posix.is_absolute() or ".." in posix.parts:
                    raise ValidationError("SDL archive has duplicate or unsafe member paths")
                seen.add(name)
                if not posix.parts or posix.parts[0] != "SDL3-3.4.20":
                    raise ValidationError("SDL archive member is outside the pinned source root")
                if item.issym() or item.islnk() or item.isdev() or item.isfifo():
                    raise ValidationError("SDL archive contains a non-regular member")
                if item.isfile():
                    total_size += item.size
                    if item.size < 0 or item.size > 64 * 1024 * 1024 or total_size > MAX_ARCHIVE_TOTAL_BYTES:
                        raise ValidationError("SDL archive expands beyond the approved bound")
                if name == "SDL3-3.4.20/CMakeLists.txt" and item.isfile():
                    root_seen = True
    except (tarfile.TarError, OSError) as error:
        raise ValidationError("SDL archive is not a readable gzip tar archive") from error
    if not root_seen or not members:
        raise ValidationError("SDL archive is missing the expected source root")
    return {"sha256": digest, "bytes": size, "members": members, "expandedBytes": total_size}


def validate_document(document: dict[str, Any]) -> None:
    if set(document) != {"schemaVersion", "description", "parameters", "mainSteps", "_libfuturo"}:
        raise ValidationError("document has unexpected top-level fields")
    if document.get("schemaVersion") != "2.2" or document.get("parameters") != {}:
        raise ValidationError("document must be schema 2.2 and parameter-free")
    metadata = document.get("_libfuturo")
    if not isinstance(metadata, dict) or metadata.get("schema") != DOCUMENT_SCHEMA:
        raise ValidationError("document metadata is invalid")
    if metadata.get("documentName") != DOCUMENT_NAME:
        raise ValidationError("document name is not the fixed Phase 8 name")
    if metadata.get("sourceSha256") != source_hashes():
        raise ValidationError("document payload source identities are stale")
    payload, payload_hash, _, tar_bytes, members = deterministic_payload()
    if metadata.get("payloadSha256") != payload_hash:
        raise ValidationError("document payload digest is stale")
    expected_transport = remap_payload_braces(base64.b85encode(payload))
    if (metadata.get("payloadBytes") != len(payload)
            or metadata.get("payloadEncodedBytes") != len(restore_payload_braces(expected_transport))
            or metadata.get("payloadTarBytes") != tar_bytes
            or metadata.get("payloadMembers") != [{"name": name, "bytes": size} for name, size in members]):
        raise ValidationError("document payload sizes or member list are stale")
    steps = document.get("mainSteps")
    if not isinstance(steps, list) or len(steps) != 1:
        raise ValidationError("document must contain exactly one step")
    step = steps[0]
    if not isinstance(step, dict) or set(step) != {"action", "name", "inputs"}:
        raise ValidationError("document step shape is invalid")
    if step.get("action") != "aws:runShellScript" or step.get("name") != "fixedDesktopSDLFeasibility":
        raise ValidationError("document step is not the fixed feasibility action")
    inputs = step.get("inputs")
    if (not isinstance(inputs, dict)
            or set(inputs) != {"timeoutSeconds", "runCommand"}
            or inputs.get("timeoutSeconds") != "900"):
        raise ValidationError("document has an unexpected input or execution timeout")
    commands = inputs.get("runCommand")
    if not isinstance(commands, list) or len(commands) != 1 or not isinstance(commands[0], str):
        raise ValidationError("document must contain one fixed shell command")
    command = commands[0]
    if len(command.encode("utf-8")) > MAX_DOCUMENT_BYTES:
        raise ValidationError("document body exceeds the SSM size limit")
    if payload_hash not in command or "bash ./run-guest.sh" not in command:
        raise ValidationError("document does not bind the reviewed payload")
    for forbidden in ("{{", "--parameters", "ssh ", "sshd", "aws ssm send-command", "curl "):
        if forbidden in command:
            raise ValidationError("document contains an unapproved caller or network operation")
    with tempfile.TemporaryDirectory(prefix="lf-phase8-doc-") as temporary:
        script = Path(temporary) / "command.sh"
        script.write_text(command + "\n", encoding="utf-8")
        result = subprocess.run(["bash", "-n", str(script)], capture_output=True, text=True, check=False)
        if result.returncode:
            raise ValidationError("decoded fixed shell command failed syntax validation")
    decoder_marker = "python3 -I - \"$work\" <<'PY'\n"
    if decoder_marker not in command:
        raise ValidationError("document is missing its isolated Python payload decoder")
    decoder_source = command.split(decoder_marker, 1)[1].split("\nPY\n", 1)[0]
    try:
        ast.parse(decoder_source, filename="phase8-payload-decoder.py")
    except SyntaxError as error:
        raise ValidationError("embedded Python payload decoder failed syntax validation") from error
    if len(canonical_json(public_document_content(document)) + b"\n") > MAX_DOCUMENT_BYTES:
        raise ValidationError("document body exceeds the SSM size limit")


def validate_guest_runner_contract(source: str) -> None:
    allowlist_match = re.search(r"readonly PACKAGE_ALLOWLIST=\(\s*(.*?)\s*\)", source, re.DOTALL)
    if allowlist_match is None or tuple(allowlist_match.group(1).split()) != PACKAGE_ALLOWLIST:
        raise ValidationError("guest package allowlist differs from the fixed approved set")
    required = (
        'apt-get -o Debug::NoLocking=1 --simulate install -y --no-install-recommends --no-upgrade --no-remove --',
        'env DPKG_FRONTEND_LOCKED=1 apt-get -o Debug::NoLocking=1 install -y --no-install-recommends --no-upgrade --no-remove --',
        'readonly PACKAGE_INSTALL_LIMIT=120',
        'readonly PACKAGE_KILL_GRACE=5',
        'readonly CLEANUP_RESERVE=45',
        'remaining - PACKAGE_KILL_GRACE',
        "readonly GUEST_LOCK_DIRECTORY='/run/libfuturo-phase8-guard'",
        "readonly GUEST_LOCK_PATH='/run/libfuturo-phase8-guard/desktop-sdl.lock'",
        'exec 9>>"$GUEST_LOCK_PATH"',
        'flock -n 9',
        'trap root_cleanup EXIT',
        'session_gate="$root_temp/session-recovery.py"',
        'prepare_args=(--prepare --state-file "$session_state_file")',
        'prepare_args+=(--replace-idle-console)',
        'timeout --signal=TERM --kill-after=2 65s python3 "$session_gate" "${prepare_args[@]}"',
        'timeout --signal=TERM --kill-after=2 30s python3 "$session_gate" --cleanup --state-file "$session_state_file"',
        'export LF_PHASE8_SESSION_ACTION="$session_action" LF_PHASE8_DCV_TYPE="$session_dcv_type" LF_PHASE8_XDCV="$session_xdcv"',
        'for source_file in CMakeLists.txt desktop_probe.c portal-control.py session-unlock.py session-recovery.py run-guest.sh; do',
        '"schema": "libfuturo.phase8.guest-result.v2"',
        '"session_recovery": {',
        'remaining=$((HARD_LIMIT - (SECONDS - whole_started) - CLEANUP_RESERVE))',
        'child_output="$root_temp/guest-output.json"',
        'child_stderr="$root_temp/guest-stderr.log"',
        'source_temp=$(mktemp -d /tmp/libfuturo-phase8-source.',
        'source_copy="$source_temp/source"',
        'chmod 444 "$source_copy"/*',
        'chmod 555 "$source_copy"',
        'lock_paths=(/var/lib/dpkg/lock-frontend /var/lib/apt/lists/lock /var/cache/apt/archives/lock)',
        'fcntl.lockf(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)',
        'fds.append(fd)',
        'os.pidfd_open(parent_pid, 0)',
        'owner_deadline = time.monotonic() + wait_seconds',
        'package_plan_matches_preflight "$package_plan" "$package_recheck"',
        'package_plan_contains_only_requested',
        'if not installed_names.issubset(requested):',
        'compute_package_install_timeout "$install_elapsed"',
        '"schema": "libfuturo.phase8.service-policy-owner.v1"',
        'def remove_owned_wrapper():',
        'return DENY',
        'if ! restore_service_policy_before_apt_unlock; then',
        'restore_service_policy_before_apt_unlock() {',
        'if ! recover_service_policy; then',
        'if ! restore_service_policy_before_apt_unlock; then',
        'apt_lock_cleanup_pending_marker',
        'fallback_hold=$((duration + PACKAGE_KILL_GRACE))',
        'timeout --signal=TERM --kill-after="$PACKAGE_KILL_GRACE" "$duration"',
    )
    if any(pattern not in source for pattern in required):
        raise ValidationError("guest runner safety contract is incomplete")
    lock = source.find('flock -n 9')
    cleanup = source.find('trap root_cleanup EXIT')
    apt_lock = source.find('if ! acquire_apt_frontend_lock; then')
    session_gate = source.find('if ! session_gate_result=')
    simulation_pattern = 'apt-get -o Debug::NoLocking=1 --simulate install'
    simulation = source.find(simulation_pattern)
    install = source.find('env DPKG_FRONTEND_LOCKED=1 apt-get -o Debug::NoLocking=1 install')
    if (source.count(simulation_pattern) != 2
            or min(lock, cleanup, session_gate, apt_lock, simulation, install) < 0
            or not (lock < cleanup < session_gate < apt_lock < simulation < install)):
        raise ValidationError("guest lock or cleanup does not cover package setup")
    run_bounded = source[source.find("run_bounded() {"):source.find("acquire_apt_frontend_lock() {")]
    root_cleanup = source[source.find("root_cleanup() {"):source.find("root_signal() {")]
    install_setup = source[source.find('install_elapsed=$((SECONDS - whole_started))'):]
    session_prepare = source.find('--prepare --state-file "$session_state_file"')
    package_preflight = source.find('if ! acquire_apt_frontend_lock; then')
    child_probe = source.find('bash "$source_copy/run-guest.sh"')
    if (source.find('/var/lib/dpkg/lock-frontend') < 0
            or source.find('/var/lib/apt/lists/lock') < 0
            or source.find('/var/cache/apt/archives/lock') < 0
            or source.find('os.pidfd_open(parent_pid, 0)') < 0
            or 'if ! restore_service_policy_before_apt_unlock; then\n      root_cleanup_status=blocked\n      return 1\n    fi' not in source
            or root_cleanup.find('python3 "$session_gate" --cleanup --state-file "$session_state_file"') < 0
            or root_cleanup.find('python3 "$session_gate" --cleanup --state-file "$session_state_file"') > root_cleanup.find('rm -rf -- "$root_temp"')
            or min(session_prepare, package_preflight, child_probe) < 0
            or not (source.find('trap root_cleanup EXIT') < session_prepare < package_preflight < child_probe)
            or run_bounded.find('wait "$package_process_pid" || status=$?') < 0
            or run_bounded.rfind('rm -f -- "$apt_lock_launch_marker"') < run_bounded.find('wait "$package_process_pid" || status=$?')
            or 'install_elapsed=$((SECONDS - whole_started))' not in install_setup
            or 'compute_package_install_timeout "$install_elapsed"' not in install_setup
            or install_setup.find('compute_package_install_timeout "$install_elapsed"') > install_setup.find('run_bounded "$package_timeout"')):
        raise ValidationError("guest package locks, cleanup, or kill-grace budget are incomplete")
    if ('child_output="$temp/' in source or 'child_stderr="$temp/' in source
            or 'chown -R "$candidate_uid"' in source):
        raise ValidationError("root output or mutable source crosses into desktop-user scratch")
    if re.search(r"apt-get\s+(?:update|upgrade|dist-upgrade)|(?:^|\s)(?:reboot|shutdown)(?:\s|$)|systemctl\s+restart|service\s+\S+\s+restart", source, re.MULTILINE):
        raise ValidationError("guest package setup contains an update, reboot, or service restart")


def validate_session_recovery_contract(source: str) -> None:
    helper = (ROOT / "tests/ubuntu-desktop-feasibility/session-recovery.py").read_text(encoding="utf-8")
    required = (
        'def _xdcv_status(run:',
        '"dpkg-query", "-W", "-f=${Status}", "nice-xdcv"',
        '"dcv", "create-session", "--type", "virtual", "--owner", "ubuntu"',
        '"dcv", "close-session", prior_console',
        'state["phase"] = "create_dispatched"',
        'before_create = _dcv_list(run, deadline, clock, after_close=prior_console or None)',
        'if _logind_sessions(unlock, login_run, deadline):',
        '"dcv", "describe-session", listed["id"], "--json"',
        'unlocked = unlock.ensure_unlocked_created(login_run, observed["display"])',
        'unlock.restore_created_session(',
    )
    if any(pattern not in helper for pattern in required):
        raise ValidationError("session-recovery helper is missing a fixed lifecycle safeguard")
    if re.search(r"\b(?:apt-get|apt|sudo|systemctl|reboot|shutdown)\b", helper):
        raise ValidationError("session-recovery helper contains package or service mutations")
    xdcv_check = helper.find('xdcv = _xdcv_status(run, which)')
    console_close = helper.find('["dcv", "close-session", prior_console]')
    virtual_create = helper.find('[\n        "dcv", "create-session"')
    if min(xdcv_check, console_close, virtual_create) < 0 or not xdcv_check < console_close < virtual_create:
        raise ValidationError("Xdcv prerequisite check does not precede session mutations")
    prepare_source = helper[helper.index("def prepare("):helper.index("def _restore_idle_console(")]
    if prepare_source.count('"dcv", "create-session"') != 1:
        raise ValidationError("session preparation must contain exactly one virtual create request")
    allowlist = re.search(r"readonly PACKAGE_ALLOWLIST=\(.*?\)", source, re.DOTALL)
    if allowlist is None or "nice-xdcv" in allowlist.group(0):
        raise ValidationError("nice-xdcv was added to the fixed guest package allowlist")


def validate_iam_scope(policy: dict[str, Any]) -> bool:
    """Accept only the exact synthetic document and tag-scoped instance grant."""
    statements = policy.get("Statement")
    if not isinstance(statements, list):
        return False
    found_document = False
    found_instance = False
    for statement in statements:
        if not isinstance(statement, dict) or statement.get("Effect") != "Allow":
            return False
        actions = statement.get("Action")
        if actions != "ssm:SendCommand":
            return False
        resources = statement.get("Resource")
        if not isinstance(resources, list):
            return False
        condition = statement.get("Condition", {}).get("StringEquals", {})
        if condition != {"ssm:resourceTag/Project": "libfuturo", "ssm:resourceTag/Environment": "spike"}:
            return False
        if resources == ["arn:aws:ssm:*:*:document/LibFuturo-DesktopSDLFeasibility"]:
            found_document = True
        elif resources == ["arn:aws:ec2:*:*:instance/i-original-phase8"]:
            found_instance = True
        else:
            return False
    return found_document and found_instance and len(statements) == 2


def validate_c_record(record: Any, *, require_pass: bool) -> dict[str, Any]:
    required = {"schema", "stage", "process_exit", "failure_stage", "frames", "sdl_version", "video_driver", "audio_driver", "audio_profiles", "scenarios", "cleanup"}
    if not isinstance(record, dict) or set(record) != required:
        raise ValidationError("native probe record has unexpected fields")
    if record["schema"] != 1 or record["stage"] != "native":
        raise ValidationError("native probe record schema or stage is invalid")
    if type(record["process_exit"]) is not int or record["process_exit"] not in (0, 20, 21):
        raise ValidationError("native probe exit code is invalid")
    if record["failure_stage"] not in C_FAILURE_STAGES:
        raise ValidationError("native probe failure stage is invalid")
    if type(record["frames"]) is not int or record["frames"] < 0:
        raise ValidationError("native probe frame count is invalid")
    if not isinstance(record["sdl_version"], str) or not re.fullmatch(r"(?:[0-9]+\.[0-9]+\.[0-9]+|unknown)", record["sdl_version"]):
        raise ValidationError("observed SDL runtime version is invalid")
    if record["video_driver"] not in {"wayland", "x11", "other", "unknown"} or record["audio_driver"] not in {"pulseaudio", "other", "unknown"}:
        raise ValidationError("observed SDL driver category is invalid")
    profiles = record["audio_profiles"]
    if not isinstance(profiles, dict) or set(profiles) != {"a78", "dmg"}:
        raise ValidationError("audio profile observations are incomplete")
    for profile_name, channels in (("a78", 1), ("dmg", 2)):
        audio = profiles[profile_name]
        expected_fields = {
            "requested_format", "requested_rate_hz", "requested_channels", "requested_interleaved",
            "queried_format", "queried_rate_hz", "queried_channels", "queried_interleaved",
            "query_succeeded", "initially_paused", "progress_drained",
        }
        if not isinstance(audio, dict) or set(audio) != expected_fields:
            raise ValidationError(f"{profile_name} audio observation has unexpected fields")
        if audio["requested_format"] not in {"s16", "unknown"} or audio["queried_format"] not in {"s16", "unknown", "other"}:
            raise ValidationError(f"{profile_name} audio format enum is invalid")
        for key in ("requested_rate_hz", "queried_rate_hz", "requested_channels", "queried_channels"):
            if type(audio[key]) is not int or audio[key] < 0:
                raise ValidationError(f"{profile_name} audio numeric observation is invalid")
        for key in ("requested_interleaved", "queried_interleaved", "query_succeeded", "initially_paused", "progress_drained"):
            if type(audio[key]) is not bool:
                raise ValidationError(f"{profile_name} audio flag is invalid")
        if audio["requested_rate_hz"] != 48000 or audio["requested_channels"] != channels or audio["requested_format"] != "s16" or not audio["requested_interleaved"]:
            raise ValidationError(f"{profile_name} requested audio tuple is wrong")
        if require_pass and (
            audio["queried_format"] != "s16"
            or audio["queried_rate_hz"] != 48000
            or audio["queried_channels"] != channels
            or not audio["queried_interleaved"]
            or not audio["query_succeeded"]
            or not audio["initially_paused"]
            or not audio["progress_drained"]
        ):
            raise ValidationError(f"{profile_name} queried audio tuple or stream state is wrong")
    scenarios = record["scenarios"]
    if not isinstance(scenarios, dict) or set(scenarios) != set(SCENARIO_KEYS):
        raise ValidationError("native scenario set is incomplete or contains unexpected fields")
    if any(value not in SCENARIO_STATES for value in scenarios.values()):
        raise ValidationError("native scenario state is invalid")
    if record["cleanup"] not in {"pass", "blocked"}:
        raise ValidationError("native cleanup state is invalid")
    profiles_pass = all(
        audio["queried_format"] == "s16"
        and audio["queried_rate_hz"] == 48000
        and audio["queried_channels"] == expected_channels
        and audio["queried_interleaved"] is True
        and audio["query_succeeded"] is True
        and audio["initially_paused"] is True
        and audio["progress_drained"] is True
        for audio, expected_channels in ((profiles["a78"], 1), (profiles["dmg"], 2))
    )
    passed = (
        record["process_exit"] == 0
        and record["failure_stage"] == "none"
        and record["cleanup"] == "pass"
        and profiles_pass
        and all(scenarios[key] == "pass" for key in SCENARIO_KEYS)
    )
    if require_pass and not passed:
        raise ValidationError("native evidence does not satisfy all required scenarios")
    if require_pass and (record["sdl_version"] != "3.4.20" or record["video_driver"] not in {"wayland", "x11"} or record["audio_driver"] != "pulseaudio"):
        raise ValidationError("native evidence runtime identity does not satisfy the candidate contract")
    if record["process_exit"] == 0 and not passed:
        raise ValidationError("successful native exit contradicts scenario evidence")
    return record


def validate_guest_record(record: Any, *, require_pass: bool) -> dict[str, Any]:
    legacy_keys = {"schema", "stage", "process_exit", "target", "sdl", "probe", "package_setup", "toolchain", "cleanup", "blocker"}
    current_keys = legacy_keys | {"session_recovery"}
    if not isinstance(record, dict) or record.get("schema") not in {GUEST_SCHEMA_V1, GUEST_SCHEMA}:
        raise ValidationError("guest record has unexpected fields")
    expected_keys = current_keys if record["schema"] == GUEST_SCHEMA else legacy_keys
    if set(record) != expected_keys:
        raise ValidationError("guest record has unexpected fields")
    if record["stage"] not in {"native", "preflight", "attempt_inconclusive"}:
        raise ValidationError("guest record schema or stage is invalid")
    if type(record["process_exit"]) is not int or record["process_exit"] not in (0, 20, 21, 22):
        raise ValidationError("guest process exit is invalid")
    target = record["target"]
    if not isinstance(target, dict) or set(target) != {"os", "architecture", "session_type", "portal", "video_driver", "audio_driver"}:
        raise ValidationError("guest target identity has unexpected fields")
    if target["os"] not in {"Ubuntu 24.04", "Ubuntu 24.04.5"} or target["architecture"] != "x86_64":
        raise ValidationError("guest target identity is not the accepted Ubuntu target")
    if any(not isinstance(target[key], str) or len(target[key]) > 32 for key in target):
        raise ValidationError("guest target categories are invalid")
    if target["session_type"] not in {"x11", "wayland", "unknown"} or target["portal"] not in {"available", "not_observed"}:
        raise ValidationError("guest session or portal category is invalid")
    if target["video_driver"] not in {"x11", "wayland", "other", "unknown"} or target["audio_driver"] not in {"pulseaudio", "other", "unknown"}:
        raise ValidationError("guest SDL driver category is invalid")
    package_setup = record["package_setup"]
    if not isinstance(package_setup, dict) or set(package_setup) != {"state", "installed_count", "versions_sha256"}:
        raise ValidationError("guest package setup metadata has unexpected fields")
    if package_setup["state"] not in {"not_run", "already_present", "installed_allowlist", "install_failed", "version_check_failed"}:
        raise ValidationError("guest package setup category is invalid")
    if type(package_setup["installed_count"]) is not int or not 0 <= package_setup["installed_count"] <= len(PACKAGE_ALLOWLIST):
        raise ValidationError("guest installed package count is invalid")
    if package_setup["versions_sha256"] != "not_observed" and (not isinstance(package_setup["versions_sha256"], str) or not re.fullmatch(r"[0-9a-f]{64}", package_setup["versions_sha256"])):
        raise ValidationError("guest package version digest is invalid")
    if package_setup["state"] == "already_present" and package_setup["installed_count"] != 0:
        raise ValidationError("already-present package state contradicts install count")
    toolchain = record["toolchain"]
    if not isinstance(toolchain, dict) or set(toolchain) != {"packages"} or not isinstance(toolchain["packages"], list):
        raise ValidationError("guest toolchain package record is invalid")
    package_records = toolchain["packages"]
    if package_records:
        if len(package_records) != len(PACKAGE_ALLOWLIST):
            raise ValidationError("guest toolchain package list is incomplete")
        for package_record, expected_name in zip(package_records, PACKAGE_ALLOWLIST):
            if not isinstance(package_record, dict) or set(package_record) != {"name", "version"} or package_record["name"] != expected_name:
                raise ValidationError("guest toolchain package identity is not allowlisted")
            if not isinstance(package_record["version"], str) or not re.fullmatch(r"[A-Za-z0-9.+:~_-]{1,64}", package_record["version"]):
                raise ValidationError("guest toolchain package version is invalid")
    sdl = record["sdl"]
    if not isinstance(sdl, dict) or set(sdl) != {"version", "archive_sha256", "binary_sha256"}:
        raise ValidationError("SDL identity has unexpected fields")
    if sdl["version"] not in {"3.4.20", "not_built", "not_observed", "unknown"}:
        raise ValidationError("loaded SDL version is invalid")
    for key in ("archive_sha256", "binary_sha256"):
        if sdl[key] not in {None, "not_built", "not_observed"} and (not isinstance(sdl[key], str) or not re.fullmatch(r"[0-9a-f]{64}", sdl[key])):
            raise ValidationError("SDL identity digest is invalid")
    probe = record["probe"]
    if record["stage"] == "native":
        validate_c_record(probe, require_pass=require_pass)
    elif probe is not None:
        raise ValidationError("non-native blocker must not claim native probe results")
    elif record["stage"] == "attempt_inconclusive" and record["process_exit"] != 22:
        raise ValidationError("inconclusive attempt must use the fixed failure status")
    if record["stage"] == "native":
        if sdl["archive_sha256"] != SDL_SHA256 or sdl["binary_sha256"] in {None, "not_built", "not_observed"}:
            raise ValidationError("native guest evidence lacks exact archive or binary identity")
        if target["video_driver"] != probe["video_driver"] or target["audio_driver"] != probe["audio_driver"] or sdl["version"] != probe["sdl_version"]:
            raise ValidationError("guest metadata contradicts observed SDL runtime values")
    blocker = record["blocker"]
    if blocker is not None and (not isinstance(blocker, str) or not re.fullmatch(r"[a-z0-9_]{1,64}", blocker)):
        raise ValidationError("guest blocker category is invalid")
    if record["cleanup"] not in {"pass", "blocked"}:
        raise ValidationError("guest cleanup status is invalid")
    session_recovery = None
    if record["schema"] == GUEST_SCHEMA:
        session_recovery = record["session_recovery"]
        if (not isinstance(session_recovery, dict)
                or set(session_recovery) != {"action", "type", "xdcv"}
                or session_recovery.get("action") not in {"reused", "created", "blocked"}
                or session_recovery.get("type") not in {"console", "virtual", "unknown"}
                or session_recovery.get("xdcv") not in {"present", "missing", "unknown", "not_required"}):
            raise ValidationError("guest session-recovery status is invalid")
        if record["stage"] == "native":
            if (session_recovery["action"] not in {"reused", "created"}
                    or session_recovery["type"] not in {"console", "virtual"}
                    or (session_recovery["action"] == "created"
                        and (session_recovery["type"] != "virtual" or session_recovery["xdcv"] != "present"))
                    or (session_recovery["type"] == "console"
                        and session_recovery["xdcv"] != "not_required")
                    or (session_recovery["type"] == "virtual"
                        and session_recovery["xdcv"] != "present")):
                raise ValidationError("native guest lacks an accepted DCV/logind session binding")
        elif session_recovery["action"] == "blocked" and (
                session_recovery["type"] != "unknown"
                or session_recovery["xdcv"] not in {"missing", "unknown", "not_required"}):
            raise ValidationError("blocked session recovery reports an unexpected session")
        if record.get("blocker") == "virtual_session_support_unavailable" and (
                session_recovery["action"] != "blocked"
                or session_recovery["xdcv"] != "missing"
                or package_setup["state"] != "not_run"
                or package_setup["installed_count"] != 0
                or probe is not None):
            raise ValidationError("missing Xdcv blocker contradicts package or probe evidence")
        if record.get("blocker") == "virtual_session_support_unknown" and (
                session_recovery["action"] != "blocked"
                or session_recovery["xdcv"] != "unknown"
                or package_setup["state"] != "not_run"
                or package_setup["installed_count"] != 0
                or probe is not None):
            raise ValidationError("unknown Xdcv blocker contradicts package or probe evidence")
    if record["process_exit"] == 0 and (record["stage"] != "native" or record["cleanup"] != "pass"):
        raise ValidationError("zero guest exit contradicts stage or cleanup")
    return record


def native_candidate_eligible(run_state: str, guest: dict[str, Any] | None,
                              runner_exit: int | None) -> bool:
    return bool(
        runner_exit == 0
        and run_state in {"terminal", "recovered_prior"}
        and guest is not None
        and guest.get("process_exit") == 0
        and guest.get("cleanup") == "pass"
    )


def normalize_fixed_runner_envelope(value: Any, expected_doc_hash: str,
                                   expected_prior_doc_hash: str | None = None) -> dict[str, Any]:
    if not isinstance(value, dict):
        raise ValidationError("fixed runner result envelope is not an object")
    if value.get("contract") == "libfuturo.phase8.fixed-runner.v1":
        value.setdefault("ssm_terminal_status", None)
        value.setdefault("ssm_response_code", None)
        return value

    private_fields = {
        "contract", "document_name", "document_sha256", "document_service_sha256",
        "document_hash_type", "document_version", "readback_step_name", "target_scope",
        "dispatch_state", "send_count", "terminal_status", "readback_status",
        "guest_result", "guest_response_code", "error",
    }
    replacement_fields = private_fields | {
        "attempt_number", "outcome", "prior_attempt", "preflight_audit", "send_error",
    }
    send_hash_field = {"send_document_hash_sha256"}
    accepted_shapes = {
        frozenset(private_fields), frozenset(private_fields | send_hash_field),
        frozenset(replacement_fields), frozenset(replacement_fields | send_hash_field),
    }
    if (value.get("contract") != "libfuturo.desktop-sdl-feasibility.v1"
            or frozenset(value) not in accepted_shapes):
        raise ValidationError("fixed runner result envelope has unexpected fields")
    replacement = frozenset(value) in {
        frozenset(replacement_fields),
        frozenset(replacement_fields | send_hash_field),
    }
    prior_snapshot = _load_preserved_first_attempt() if replacement else None
    outcome = value.get("outcome") if replacement else None
    original_doc_hash = expected_prior_doc_hash or prior_snapshot["document"]["sha256"] if replacement else None
    allowed_doc_hashes: set[str | None] = {expected_doc_hash}
    if replacement and outcome == "recovered_prior":
        allowed_doc_hashes = {original_doc_hash}
    elif replacement and outcome == "preflight_blocked":
        allowed_doc_hashes.add(None)
    valid_version = (
        value["document_version"] is None
        or (type(value["document_version"]) is int and value["document_version"] >= 1)
    ) if replacement and outcome == "preflight_blocked" else (
        type(value["document_version"]) is int and value["document_version"] >= 1
    )
    if (value["document_name"] != DOCUMENT_NAME
            or value["document_sha256"] not in allowed_doc_hashes
            or not valid_version
            or value["document_hash_type"] != "Sha256"
            or value["readback_step_name"] != "fixedDesktopSDLFeasibility"):
        raise ValidationError("private fixed runner document identity is invalid")
    service_hash = value["document_service_sha256"]
    if service_hash is not None and (not isinstance(service_hash, str) or re.fullmatch(r"[0-9a-f]{64}", service_hash) is None):
        raise ValidationError("private fixed runner service hash is invalid")
    valid_target = (
        value["target_scope"] in {"unresolved", "original-desktop-instance"}
        if replacement and outcome == "preflight_blocked"
        else value["target_scope"] == "original-desktop-instance"
    )
    if (not valid_target or type(value["send_count"]) is not int
            or value["send_count"] not in {0, 1}):
        raise ValidationError("private fixed runner target or send count is invalid")
    allowed_dispatch = {"reserved", "uncertain", "dispatched", "reconciled"}
    allowed_readback = {"not_attempted", "reconciliation-failed", "reconciliation-not-found", "complete"}
    if replacement:
        allowed_dispatch |= {"not_sent", "recovered_prior"}
        allowed_readback |= {"prior-recovered"}
    if value["dispatch_state"] not in allowed_dispatch or value["readback_status"] not in allowed_readback:
        raise ValidationError("private fixed runner dispatch or readback state is invalid")
    terminal_statuses = {
        "Success", "Cancelled", "Failed", "TimedOut", "DeliveryTimedOut",
        "ExecutionTimedOut", "AccessDenied", "Undeliverable", "InvalidPlatform",
        "Terminated", "NoInstancesInTag", "LimitExceeded", "Incomplete",
    }
    readback_terminal = value["readback_status"] in {"complete", "prior-recovered"}
    if readback_terminal and value["terminal_status"] not in terminal_statuses:
        raise ValidationError("private fixed runner terminal status is invalid")
    if not readback_terminal and value["terminal_status"] != "not_observed":
        raise ValidationError("private fixed runner claims a terminal status without readback")

    audit = prior = send_error = None
    send_hash = value.get("send_document_hash_sha256")
    if send_hash is not None and (
            not isinstance(send_hash, str)
            or re.fullmatch(r"[0-9a-f]{64}", send_hash) is None):
        raise ValidationError("private fixed runner send hash is invalid")
    if replacement:
        if (value.get("attempt_number") != 2
                or value.get("outcome") not in {"replacement_sent", "recovered_prior", "preflight_blocked"}):
            raise ValidationError("private replacement attempt identity is invalid")
        prior = value["prior_attempt"]
        audit = value["preflight_audit"]
        prior_base_fields = {"reservation_sha256", "state", "readback_status"}
        prior_failure_fields = {"terminal_status", "response_code", "blocker"}
        if prior is not None and (
                not isinstance(prior, dict)
                or frozenset(prior) not in {
                    frozenset(prior_base_fields),
                    frozenset(prior_base_fields | {"send_document_hash_sha256"}),
                    frozenset(prior_base_fields | prior_failure_fields),
                    frozenset(prior_base_fields | prior_failure_fields | {"send_document_hash_sha256"}),
                }
                or not isinstance(prior.get("reservation_sha256"), str)
                or re.fullmatch(r"[0-9a-f]{64}", prior["reservation_sha256"]) is None
                or prior.get("state") not in {"not_visible_after_window", "terminal_result_recovered"}
                or prior.get("readback_status") not in {"not_found", "complete"}):
            raise ValidationError("private prior-attempt provenance is invalid")
        prior_send_hash = prior.get("send_document_hash_sha256") if prior is not None else None
        if prior_send_hash is not None and (
                not isinstance(prior_send_hash, str)
                or re.fullmatch(r"[0-9a-f]{64}", prior_send_hash) is None):
            raise ValidationError("private prior-attempt send hash is invalid")
        if prior is not None and prior_failure_fields.issubset(prior):
            if (prior["terminal_status"] not in {
                    "Success", "Cancelled", "Failed", "TimedOut", "DeliveryTimedOut",
                    "ExecutionTimedOut", "AccessDenied", "Undeliverable", "InvalidPlatform",
                    "Terminated", "NoInstancesInTag", "LimitExceeded", "Incomplete",
                }
                    or type(prior["response_code"]) is not int
                    or prior["response_code"] < -1
                    or prior["response_code"] > 2**31 - 1
                    or not isinstance(prior["blocker"], str)
                    or re.fullmatch(r"[a-z0-9_]{1,64}", prior["blocker"]) is None):
                raise ValidationError("private prior terminal evidence is invalid")
        if (not isinstance(audit, dict)
                or set(audit) != {"status", "pages_complete", "overlap_clear", "audited_at"}
                or audit.get("status") not in {"clear", "known_failed_prior", "recovered_prior", "blocked"}
                or type(audit.get("pages_complete")) is not bool
                or type(audit.get("overlap_clear")) is not bool
                or type(audit.get("audited_at")) is not int or audit["audited_at"] <= 0):
            raise ValidationError("private replacement overlap audit is invalid")
        send_error = value["send_error"]
        for error_value, label in ((value["error"], "private runner"), (send_error, "private send")):
            if error_value is not None and (
                    not isinstance(error_value, dict)
                    or set(error_value) != {"stage", "category"}
                    or any(not isinstance(item, str)
                           or re.fullmatch(r"[a-z0-9_-]{1,64}", item) is None
                           for item in error_value.values())):
                raise ValidationError(f"{label} error metadata is invalid")
        outcome = value["outcome"]
        if outcome == "replacement_sent" and (
                value["dispatch_state"] not in {"dispatched", "reconciled", "uncertain"}
                or value["send_count"] != 1
                or value["readback_status"] == "prior-recovered"
                or prior is None
                or prior["state"] != "terminal_result_recovered"
                or prior["readback_status"] != "complete"
                or prior.get("terminal_status") != "Failed"
                or prior.get("response_code") != 22
                or prior.get("blocker") != "unique_unlocked_desktop_session_missing"
                or audit["status"] != "known_failed_prior"
                or not audit["pages_complete"]
                or not audit["overlap_clear"]
                or value["document_sha256"] != expected_doc_hash
                or service_hash is None
                or send_hash is None
                or send_hash != service_hash):
            raise ValidationError("replacement send lacks a complete clear overlap audit")
        if outcome == "recovered_prior" and (
                value["dispatch_state"] != "recovered_prior"
                or value["send_count"] != 0
                or value["readback_status"] != "prior-recovered"
                or prior is None
                or prior["state"] != "terminal_result_recovered"
                or prior["readback_status"] != "complete"
                or audit["status"] != "recovered_prior"
                or not audit["pages_complete"]
                or audit["overlap_clear"]
                or value["document_sha256"] != prior_snapshot["document"]["sha256"]
                or service_hash is None
                or ((send_hash is None) != (prior_send_hash is None))
                or (send_hash is not None
                    and (send_hash != service_hash or send_hash != prior_send_hash))):
            raise ValidationError("recovered prior command binding is invalid")
        if outcome == "preflight_blocked" and (
                value["dispatch_state"] not in {"not_sent", "reserved"}
                or value["send_count"] != 0
                or value["readback_status"] != "not_attempted"
                or audit["status"] not in {"blocked", "clear", "known_failed_prior"}
                or send_hash is not None
                or value["guest_result"] is not None):
            raise ValidationError("blocked replacement preflight claims a send or guest result")
        if outcome == "preflight_blocked" and prior is not None and prior["state"] == "terminal_result_recovered" and (
                prior.get("terminal_status") != "Failed"
                or prior.get("response_code") != 22
                or prior.get("blocker") != "unique_unlocked_desktop_session_missing"
                or audit["status"] not in {"blocked", "known_failed_prior"}):
            raise ValidationError("blocked replacement prior-attempt facts are inconsistent")
    elif value["send_count"] != 1:
        raise ValidationError("private fixed runner did not bind one send to the original target")

    guest_value = value["guest_result"]
    guest = None
    if guest_value is not None:
        try:
            guest = validate_guest_record(guest_value, require_pass=False)
        except ValidationError:
            guest = None
    protocol_success = (
        value["terminal_status"] == "Success"
        and type(value["guest_response_code"]) is int
        and value["guest_response_code"] == 0
    )
    dispatch_state = "terminal" if readback_terminal and guest is not None and protocol_success else "attempt_inconclusive"
    if replacement and value["outcome"] == "preflight_blocked":
        dispatch_state = "preflight_blocked"
    elif replacement and value["outcome"] == "recovered_prior" and readback_terminal and guest is not None:
        dispatch_state = "recovered_prior"
    elif not readback_terminal and value["dispatch_state"] in {"reserved", "not_sent"}:
        dispatch_state = "send_attempted" if value["send_count"] else "preflight_blocked"
    normalized = {
        "contract": "libfuturo.phase8.fixed-runner.v1",
        "document_name": value["document_name"],
        "document_version": value["document_version"],
        "document_sha256": value["document_sha256"],
        "document_service_sha256": service_hash,
        "send_document_hash_sha256": send_hash,
        "document_hash_type": value["document_hash_type"],
        "readback_step_name": value["readback_step_name"],
        "document_status": "verified" if service_hash is not None else "unknown",
        "target_binding": "original-phase8-vm" if value["target_scope"] == "original-desktop-instance" else "unknown",
        "dispatch_state": dispatch_state,
        "send_count": value["send_count"],
        "scope": {
            "parameters": False,
            "max_concurrency": 1,
            "max_errors": 0,
            "readback_by_original_command": True,
        },
        "readback_terminal": readback_terminal,
        "guest_result": guest,
        "ssm_terminal_status": value["terminal_status"] if readback_terminal else None,
        "ssm_response_code": value["guest_response_code"] if readback_terminal else None,
    }
    if replacement:
        normalized["replacement"] = {
            "attempt_number": 2,
            "outcome": value["outcome"],
            "prior_attempt": dict(prior) if prior is not None else None,
            "preflight_audit": dict(audit),
            "send_error": dict(send_error) if send_error is not None else None,
        }
    return normalized


def normalize_original_audit_envelope(value: Any, expected_doc_hash: str) -> dict[str, Any]:
    """Bind the read-only original-command audit result into separate recovery evidence."""
    prior_snapshot = _load_preserved_first_attempt()
    required = {
        "contract", "outcome", "document_name", "document_sha256",
        "document_service_sha256", "document_version", "target_scope",
        "dispatch_state", "send_count", "terminal_status", "readback_status",
        "guest_result", "guest_response_code", "error", "prior_attempt",
        "preflight_audit",
    }
    allowed = {frozenset(required), frozenset(required | {"send_document_hash_sha256"})}
    if (not isinstance(value, dict) or frozenset(value) not in allowed
            or value.get("contract") != "libfuturo.desktop-sdl-original-audit.v1"
            or value.get("outcome") != "recovered_prior"):
        raise ValidationError("original audit result contract is invalid")
    old_document = prior_snapshot["document"]
    service_hash = value["document_service_sha256"]
    send_hash = value.get("send_document_hash_sha256")
    if (value["document_name"] != DOCUMENT_NAME
            or value["document_sha256"] != old_document["sha256"]
            or value["document_sha256"] != ORIGINAL_DOCUMENT_SHA256
            or type(value["document_version"]) is not int
            or value["document_version"] != old_document["version"]
            or not isinstance(service_hash, str)
            or re.fullmatch(r"[0-9a-f]{64}", service_hash) is None
            or (send_hash is not None and
                (not isinstance(send_hash, str)
                 or re.fullmatch(r"[0-9a-f]{64}", send_hash) is None
                 or send_hash != service_hash))
            or value["target_scope"] != "original-desktop-instance"
            or value["dispatch_state"] != "not_sent"
            or value["send_count"] != 0
            or value["readback_status"] != "prior-recovered"
            or value["error"] is not None):
        raise ValidationError("original audit document, target, or readback identity is invalid")
    terminal_statuses = {
        "Success", "Cancelled", "Failed", "TimedOut", "DeliveryTimedOut",
        "ExecutionTimedOut", "AccessDenied", "Undeliverable", "InvalidPlatform",
        "Terminated", "NoInstancesInTag", "LimitExceeded", "Incomplete",
    }
    if value["terminal_status"] not in terminal_statuses:
        raise ValidationError("original audit terminal status is invalid")
    response_code = value["guest_response_code"]
    if type(response_code) is not int or response_code < -1 or response_code > 2**31 - 1:
        raise ValidationError("original audit response code is invalid")
    prior = value["prior_attempt"]
    prior_fields = {"reservation_sha256", "state", "readback_status"}
    if (not isinstance(prior, dict)
            or frozenset(prior) not in {frozenset(prior_fields),
                                        frozenset(prior_fields | {"send_document_hash_sha256"})}
            or not isinstance(prior.get("reservation_sha256"), str)
            or re.fullmatch(r"[0-9a-f]{64}", prior["reservation_sha256"]) is None
            or prior.get("state") != "terminal_result_recovered"
            or prior.get("readback_status") != "complete"):
        raise ValidationError("original audit reservation provenance is invalid")
    prior_send_hash = prior.get("send_document_hash_sha256")
    if prior_send_hash is not None and (
            not isinstance(prior_send_hash, str)
            or re.fullmatch(r"[0-9a-f]{64}", prior_send_hash) is None
            or prior_send_hash != service_hash):
        raise ValidationError("original audit reservation send hash is invalid")
    if (send_hash is None) != (prior_send_hash is None):
        raise ValidationError("original audit send hash is not bound to its reservation")
    if send_hash is not None and send_hash != prior_send_hash:
        raise ValidationError("original audit send hash contradicts its reservation")
    audit = value["preflight_audit"]
    if (not isinstance(audit, dict)
            or set(audit) != {"status", "pages_complete", "overlap_clear", "audited_at"}
            or audit.get("status") != "recovered_prior"
            or audit.get("pages_complete") is not True
            or audit.get("overlap_clear") is not False
            or type(audit.get("audited_at")) is not int or audit["audited_at"] <= 0):
        raise ValidationError("original audit completion record is invalid")
    guest = value["guest_result"]
    if guest is None:
        raise ValidationError("recovered original audit is missing its exact guest result")
    guest = validate_guest_record(guest, require_pass=False)
    if guest["process_exit"] != response_code:
        raise ValidationError("original audit response code contradicts the guest result")
    normalized = {
        "contract": "libfuturo.phase8.fixed-runner.v1",
        "document_name": DOCUMENT_NAME,
        "document_version": value["document_version"],
        "document_sha256": value["document_sha256"],
        "document_service_sha256": service_hash,
        "send_document_hash_sha256": send_hash,
        "document_hash_type": old_document["hash_type"],
        "readback_step_name": old_document["readback_step_name"],
        "document_status": "verified",
        "target_binding": "original-phase8-vm",
        "dispatch_state": "recovered_prior",
        "send_count": 0,
        "scope": {
            "parameters": False,
            "max_concurrency": 1,
            "max_errors": 0,
            "readback_by_original_command": True,
        },
        "readback_terminal": True,
        "guest_result": guest,
        "ssm_terminal_status": value["terminal_status"],
        "ssm_response_code": response_code,
        "replacement": {
            "attempt_number": 2,
            "outcome": "recovered_prior",
            "prior_attempt": dict(prior),
            "preflight_audit": dict(audit),
            "send_error": None,
        },
    }
    validate_fixed_runner_envelope(normalized, expected_doc_hash)
    return normalized


def record_original_audit_evidence(path: Path, expected_doc_hash: str) -> dict[str, Any]:
    """Persist an exact sanitized audit result without performing any cloud operation."""
    if (ORIGINAL_RECOVERY_EVIDENCE_PATH.exists() or ORIGINAL_RECOVERY_EVIDENCE_PATH.is_symlink()
            or REPLACEMENT_EVIDENCE_PATH.exists() or REPLACEMENT_EVIDENCE_PATH.is_symlink()):
        raise ValidationError("replacement or recovery evidence already exists; refusing to overwrite it")
    fd = -1
    try:
        fd = os.open(path, os.O_RDONLY | getattr(os, "O_NOFOLLOW", 0))
        metadata = os.fstat(fd)
        if (metadata.st_mode & 0o170000 != 0o100000
                or metadata.st_uid != os.getuid()
                or metadata.st_size > 16384):
            raise ValidationError("original audit input is not a bounded owner-controlled file")
        with os.fdopen(fd, "r", encoding="utf-8") as stream:
            fd = -1
            audit_result = json.load(stream)
    except (OSError, UnicodeError, json.JSONDecodeError) as error:
        raise ValidationError("original audit input is unreadable") from error
    finally:
        if fd >= 0:
            os.close(fd)
    envelope = normalize_original_audit_envelope(audit_result, expected_doc_hash)
    envelope["guest_result"] = validate_fixed_runner_envelope(envelope, expected_doc_hash)
    evidence = _replacement_evidence_record(
        expected_doc_hash, outcome="recovered_prior", runner_result="valid",
        process_exit=0, envelope=envelope, conservative_send_count=0,
    )
    _write_evidence(evidence, ORIGINAL_RECOVERY_EVIDENCE_PATH)
    return validate_replacement_evidence_file(
        ORIGINAL_RECOVERY_EVIDENCE_PATH, allow_historical_source=True,
    )


def validate_fixed_runner_envelope(value: Any, expected_doc_hash: str) -> dict[str, Any] | None:
    value = normalize_fixed_runner_envelope(value, expected_doc_hash)
    required = {"contract", "document_name", "document_version", "document_sha256", "document_service_sha256", "send_document_hash_sha256", "document_hash_type", "readback_step_name", "document_status", "target_binding", "dispatch_state", "send_count", "scope", "readback_terminal", "guest_result", "ssm_terminal_status", "ssm_response_code"}
    replacement_fields = required | {"replacement"}
    if not isinstance(value, dict) or frozenset(value) not in {frozenset(required), frozenset(replacement_fields)}:
        raise ValidationError("fixed runner result envelope has unexpected fields")
    is_replacement = set(value) == replacement_fields
    if value["contract"] != "libfuturo.phase8.fixed-runner.v1" or value["document_name"] != DOCUMENT_NAME:
        raise ValidationError("fixed runner identity is invalid")
    is_replacement = isinstance(value, dict) and "replacement" in value
    replacement_outcome = value.get("replacement", {}).get("outcome") if is_replacement and isinstance(value.get("replacement"), dict) else None
    if (type(value["document_version"]) is not int or value["document_version"] < 1) and not (
            is_replacement and replacement_outcome == "preflight_blocked" and value["document_version"] is None):
        raise ValidationError("fixed runner document version is invalid")
    accepted_hashes = {expected_doc_hash}
    if is_replacement:
        replacement_metadata = value["replacement"]
        if not isinstance(replacement_metadata, dict):
            raise ValidationError("fixed runner replacement metadata is invalid")
        if replacement_metadata.get("outcome") == "recovered_prior":
            accepted_hashes.add(_load_preserved_first_attempt()["document"]["sha256"])
    if (value["document_sha256"] not in accepted_hashes
            and not (is_replacement and replacement_outcome == "preflight_blocked" and value["document_sha256"] is None)):
        raise ValidationError("fixed runner document identity is invalid")
    if value["document_status"] not in {"verified", "unknown", "not_deployed", "mismatch"}:
        raise ValidationError("fixed runner document identity/status is invalid")
    service_hash = value["document_service_sha256"]
    send_hash = value["send_document_hash_sha256"]
    hash_shape_ok = all(item is None or (isinstance(item, str) and re.fullmatch(r"[0-9a-f]{64}", item)) for item in (service_hash, send_hash))
    if value["document_hash_type"] != "Sha256" or value["readback_step_name"] != "fixedDesktopSDLFeasibility" or not hash_shape_ok:
        raise ValidationError("fixed runner service document identity is invalid")
    valid_dispatch_states = {"preflight_blocked", "send_attempted", "terminal", "attempt_inconclusive"}
    if is_replacement:
        valid_dispatch_states.add("recovered_prior")
        metadata = value["replacement"]
        if (not isinstance(metadata, dict)
                or set(metadata) != {"attempt_number", "outcome", "prior_attempt", "preflight_audit", "send_error"}
                or metadata.get("attempt_number") != 2
                or metadata.get("outcome") not in {"replacement_sent", "recovered_prior", "preflight_blocked"}):
            raise ValidationError("fixed runner replacement metadata is invalid")
        if metadata["outcome"] == "replacement_sent" and value["send_count"] != 1:
            raise ValidationError("replacement evidence must record one consumed send")
        if metadata["outcome"] == "recovered_prior" and value["send_count"] != 0:
            raise ValidationError("recovered original result must not claim a replacement send")
        if metadata["outcome"] == "preflight_blocked" and value["send_count"] != 0:
            raise ValidationError("blocked replacement preflight cannot claim a send")
    if value["dispatch_state"] not in valid_dispatch_states:
        raise ValidationError("fixed runner dispatch state is invalid")
    if type(value["send_count"]) is not int or value["send_count"] not in {0, 1}:
        raise ValidationError("fixed runner send count is invalid")
    if (value["dispatch_state"] == "preflight_blocked"
            and (send_hash is not None
                 or (service_hash is not None and value["document_status"] != "verified"))):
        raise ValidationError("preflight-blocked runner claims a sent or unverified document hash")
    recovered_without_send_hash = bool(
        is_replacement
        and replacement_outcome == "recovered_prior"
        and value["dispatch_state"] == "recovered_prior"
        and value["send_count"] == 0
    )
    if (value["dispatch_state"] != "preflight_blocked"
            and (service_hash is None
                 or (send_hash is None and not recovered_without_send_hash)
                 or (send_hash is not None and service_hash != send_hash))):
        raise ValidationError("attempted SSM send does not use the authoritative service hash")
    if value["target_binding"] not in {"original-phase8-vm", "unknown"}:
        raise ValidationError("fixed runner target binding is invalid")
    scope = value["scope"]
    if not isinstance(scope, dict) or scope != {
        "parameters": False,
        "max_concurrency": 1,
        "max_errors": 0,
        "readback_by_original_command": True,
    }:
        raise ValidationError("fixed runner invocation scope is invalid")
    if type(value["readback_terminal"]) is not bool:
        raise ValidationError("fixed runner readback state is invalid")
    terminal_statuses = {
        "Success", "Cancelled", "Failed", "TimedOut", "DeliveryTimedOut",
        "ExecutionTimedOut", "AccessDenied", "Undeliverable", "InvalidPlatform",
        "Terminated", "NoInstancesInTag", "LimitExceeded", "Incomplete",
    }
    response_code = value["ssm_response_code"]
    if value["readback_terminal"]:
        if (value["ssm_terminal_status"] not in terminal_statuses
                or type(response_code) is not int or response_code < -1
                or response_code > 2**31 - 1):
            raise ValidationError("fixed runner terminal SSM result is invalid")
    elif value["ssm_terminal_status"] is not None or response_code is not None:
        raise ValidationError("fixed runner claims an SSM result without terminal readback")
    if value["dispatch_state"] == "preflight_blocked" and (value["send_count"] != 0 or value["readback_terminal"]):
        raise ValidationError("preflight-blocked runner claims a send or readback")
    if (value["dispatch_state"] in {"terminal", "recovered_prior"}
            and (not value["readback_terminal"]
                 or value["document_status"] != "verified"
                 or value["target_binding"] != "original-phase8-vm"
                 or (value["send_count"] != 1 and not (
                     is_replacement
                     and value["replacement"]["outcome"] == "recovered_prior"
                     and value["send_count"] == 0
                 )))):
        raise ValidationError("terminal runner result lacks exact deployed invocation binding")
    if (value["dispatch_state"] == "attempt_inconclusive"
            and value["send_count"] != 1
            and not (is_replacement and value["replacement"]["outcome"] == "recovered_prior" and value["send_count"] == 0)):
        raise ValidationError("inconclusive run must consume exactly one send")
    if value["dispatch_state"] == "send_attempted" and (value["send_count"] != 1 or value["readback_terminal"]):
        raise ValidationError("send-attempted result must report one consumed send without terminal readback")
    guest = value["guest_result"]
    if guest is None:
        if value["dispatch_state"] not in {"preflight_blocked", "send_attempted", "attempt_inconclusive"}:
            raise ValidationError("terminal invocation must include its guest result")
        return None
    if isinstance(guest, str):
        if len(guest.encode("utf-8")) > MAX_GUEST_OUTPUT_BYTES:
            raise ValidationError("guest output exceeds the fixed result limit")
        try:
            guest = json.loads(guest)
        except json.JSONDecodeError as error:
            raise ValidationError("guest output is not one JSON record") from error
    if len(canonical_json(guest)) > MAX_GUEST_OUTPUT_BYTES:
        raise ValidationError("guest output exceeds the fixed result limit")
    return validate_guest_record(guest, require_pass=False)


ATTEMPT3_PRIVATE_FIELDS = {
    "contract", "attempt_number", "outcome", "document_name", "document_sha256",
    "document_service_sha256", "send_document_hash_sha256", "document_hash_type",
    "document_version", "readback_step_name", "target_scope", "dispatch_state",
    "send_count", "terminal_status", "readback_status", "guest_result",
    "guest_response_code", "error", "prior_attempts", "preflight_audit", "send_error",
}
SSM_TERMINAL_STATUSES = {
    "Success", "Cancelled", "Failed", "TimedOut", "DeliveryTimedOut",
    "ExecutionTimedOut", "AccessDenied", "Undeliverable", "InvalidPlatform",
    "Terminated", "NoInstancesInTag", "LimitExceeded", "Incomplete",
}


def _read_pinned_evidence(path: Path, expected_sha256: str) -> tuple[bytes, dict[str, Any]]:
    try:
        info = os.lstat(path)
        if not path.is_file() or path.is_symlink() or info.st_size > MAX_GUEST_OUTPUT_BYTES * 4:
            raise OSError("unsafe historical evidence")
        raw = path.read_bytes()
        if hashlib.sha256(raw).hexdigest() != expected_sha256:
            raise OSError("historical evidence digest mismatch")
        record = json.loads(raw)
    except (OSError, json.JSONDecodeError) as error:
        raise ValidationError("a pinned prior evidence record is missing, unsafe, or changed") from error
    if not isinstance(record, dict):
        raise ValidationError("a pinned prior evidence record is not an object")
    return raw, record


def verify_historical_attempt_records() -> tuple[dict[str, Any], dict[str, Any]]:
    """Verify the original recovery and attempt-2 records as immutable history."""
    _load_preserved_first_attempt()
    _original_raw, original = _read_pinned_evidence(
        ORIGINAL_RECOVERY_EVIDENCE_PATH, ORIGINAL_RECOVERY_EVIDENCE_SHA256,
    )
    _attempt2_raw, attempt2 = _read_pinned_evidence(
        REPLACEMENT_EVIDENCE_PATH, ATTEMPT2_EVIDENCE_SHA256,
    )
    for value, expected_outcome, expected_blocker in (
        (original, "recovered_prior", "unique_unlocked_desktop_session_missing"),
        (attempt2, "replacement_sent", "desktop_session_missing"),
    ):
        if (value.get("schema") != REPLACEMENT_EVIDENCE_SCHEMA
                or value.get("attempt_number") != 2
                or value.get("outcome") != expected_outcome
                or value.get("runner_result") != "valid"
                or value.get("candidate_selected") is not False
                or value.get("ssm_terminal_status") != "Failed"
                or value.get("ssm_response_code") != 22
                or not isinstance(value.get("guest"), dict)
                or value["guest"].get("blocker") != expected_blocker):
            raise ValidationError("pinned prior attempt does not match its recorded failed result")
        reservation = value.get("prior_attempt")
        if (not isinstance(reservation, dict)
                or reservation.get("state") != "terminal_result_recovered"
                or reservation.get("readback_status") != "complete"
                or not isinstance(reservation.get("reservation_sha256"), str)
                or re.fullmatch(r"[0-9a-f]{64}", reservation["reservation_sha256"]) is None):
            raise ValidationError("pinned prior attempt lacks exact terminal reservation evidence")
    original_document = original["document"]
    attempt2_document = attempt2["document"]
    if (not isinstance(original_document, dict)
            or original_document.get("sha256") != ORIGINAL_DOCUMENT_SHA256
            or original_document.get("version") != 1
            or not isinstance(attempt2_document, dict)
            or attempt2_document.get("sha256") != ATTEMPT2_DOCUMENT_SHA256
            or attempt2_document.get("version") != 2):
        raise ValidationError("pinned prior document identities are invalid")
    return original, attempt2


def normalize_attempt3_envelope(value: Any, expected_doc_hash: str) -> dict[str, Any]:
    """Validate the one new private attempt-3 contract without touching v1/v2 parsing."""
    if (not isinstance(value, dict) or set(value) != ATTEMPT3_PRIVATE_FIELDS
            or value.get("contract") != "libfuturo.desktop-sdl-feasibility-attempt-3.v1"
            or value.get("attempt_number") != 3
            or value.get("outcome") not in {"preflight_blocked", "attempt_3_sent"}):
        raise ValidationError("attempt-3 private result contract is invalid")
    if (value["document_name"] != DOCUMENT_NAME
            or value["document_sha256"] != expected_doc_hash
            or value["document_hash_type"] != "Sha256"
            or value["readback_step_name"] != "fixedDesktopSDLFeasibility"):
        raise ValidationError("attempt-3 document proposal identity is invalid")
    service_hash = value["document_service_sha256"]
    send_hash = value["send_document_hash_sha256"]
    for item, label in ((service_hash, "service"), (send_hash, "send")):
        if item is not None and (not isinstance(item, str) or re.fullmatch(r"[0-9a-f]{64}", item) is None):
            raise ValidationError(f"attempt-3 {label} document hash is invalid")
    version = value["document_version"]
    if version is not None and (type(version) is not int or version < 1):
        raise ValidationError("attempt-3 document version is invalid")
    if (service_hash is None) != (version is None):
        raise ValidationError("attempt-3 service hash and numeric version must be observed together")
    if service_hash is not None and (service_hash != ATTEMPT3_SERVICE_SHA256 or version != 3):
        raise ValidationError("attempt-3 service document version or hash differs from the pinned deployment")
    if send_hash is not None and (service_hash is None or send_hash != service_hash):
        raise ValidationError("attempt-3 send hash differs from deployed document hash")
    if value["target_scope"] not in {"unresolved", "original-desktop-instance"}:
        raise ValidationError("attempt-3 target scope is invalid")
    if type(value["send_count"]) is not int or value["send_count"] not in {0, 1}:
        raise ValidationError("attempt-3 send count is invalid")
    if value["readback_status"] not in {
        "not_attempted", "reconciliation-failed", "reconciliation-not-found", "complete",
    }:
        raise ValidationError("attempt-3 readback status is invalid")
    if value["readback_status"] == "complete":
        if (value["terminal_status"] not in SSM_TERMINAL_STATUSES
                or type(value["guest_response_code"]) is not int
                or not -1 <= value["guest_response_code"] <= 2**31 - 1):
            raise ValidationError("attempt-3 terminal readback is invalid")
    elif value["terminal_status"] != "not_observed" or value["guest_response_code"] is not None:
        raise ValidationError("attempt-3 result claims terminal fields without complete readback")

    prior_attempts = value["prior_attempts"]
    if (not isinstance(prior_attempts, dict)
            or set(prior_attempts) != {"original", "attempt_2"}):
        raise ValidationError("attempt-3 two-prior audit record is incomplete")
    common_prior_fields = {
        "reservation_sha256", "state", "readback_status", "terminal_status",
        "response_code", "blocker",
    }
    expected_prior_facts = {
        "original": {
            "terminal_status": "Failed", "response_code": 22,
            "blocker": "unique_unlocked_desktop_session_missing",
        },
        "attempt_2": {
            "terminal_status": "Failed", "response_code": 22,
            "blocker": "desktop_session_missing",
            "document_version": 2, "document_sha256": ATTEMPT2_DOCUMENT_SHA256,
        },
    }
    for name, facts in expected_prior_facts.items():
        prior = prior_attempts[name]
        fields = common_prior_fields | ({"document_version", "document_sha256"} if name == "attempt_2" else set())
        if (not isinstance(prior, dict) or set(prior) != fields
                or not isinstance(prior["reservation_sha256"], str)
                or re.fullmatch(r"[0-9a-f]{64}", prior["reservation_sha256"]) is None
                or prior["state"] != "terminal_result_recovered"
                or prior["readback_status"] != "complete"
                or any(prior.get(key) != expected for key, expected in facts.items())):
            raise ValidationError(f"attempt-3 {name} prior record is invalid")
    original_record, attempt2_record = verify_historical_attempt_records()
    if (prior_attempts["original"]["reservation_sha256"]
            != original_record["prior_attempt"]["reservation_sha256"]
            or prior_attempts["attempt_2"]["reservation_sha256"]
            != ATTEMPT2_RESERVATION_SHA256):
        raise ValidationError("attempt-3 prior reservations do not bind the pinned records")
    audit = value["preflight_audit"]
    if (not isinstance(audit, dict)
            or set(audit) != {"status", "pages_complete", "overlap_clear", "audited_at"}
            or audit.get("status") not in {"clear", "blocked"}
            or type(audit.get("pages_complete")) is not bool
            or type(audit.get("overlap_clear")) is not bool
            or type(audit.get("audited_at")) is not int or audit["audited_at"] <= 0):
        raise ValidationError("attempt-3 prior-history audit status is invalid")
    if audit["status"] == "clear" and not (audit["pages_complete"] and audit["overlap_clear"]):
        raise ValidationError("clear attempt-3 audit does not prove complete non-overlap")

    error_fields = {"stage", "category"}
    for key in ("error", "send_error"):
        error = value[key]
        if error is not None and (
                not isinstance(error, dict) or set(error) != error_fields
                or any(not isinstance(item, str)
                       or re.fullmatch(r"[a-z0-9_-]{1,64}", item) is None
                       for item in error.values())):
            raise ValidationError(f"attempt-3 {key} category is invalid")
    guest_value = value["guest_result"]
    guest = None
    if guest_value is not None:
        if not isinstance(guest_value, dict) or len(canonical_json(guest_value)) > MAX_GUEST_OUTPUT_BYTES:
            raise ValidationError("attempt-3 guest result is not one bounded object")
        guest = validate_guest_record(guest_value, require_pass=False)
    if guest is not None and value["readback_status"] != "complete":
        raise ValidationError("attempt-3 guest result lacks exact terminal readback")
    if guest is not None and guest["process_exit"] != value["guest_response_code"]:
        raise ValidationError("attempt-3 guest result contradicts terminal response code")

    if value["outcome"] == "preflight_blocked":
        if (value["dispatch_state"] not in {"not_sent", "reserved"}
                or value["send_count"] != 0
                or value["readback_status"] != "not_attempted"
                or value["terminal_status"] != "not_observed"
                or value["guest_response_code"] is not None
                or guest is not None
                or send_hash is not None):
            raise ValidationError("blocked attempt-3 preflight claims a send or guest result")
        if audit["status"] != "clear" and value["dispatch_state"] == "reserved":
            raise ValidationError("attempt-3 reservation is inconsistent with an incomplete audit")
    else:
        if (value["dispatch_state"] not in {"dispatched", "uncertain", "reconciled"}
                or value["send_count"] != 1
                or value["target_scope"] != "original-desktop-instance"
                or service_hash != ATTEMPT3_SERVICE_SHA256 or send_hash != service_hash or version != 3
                or audit["status"] != "clear"):
            raise ValidationError("attempt-3 send lacks exact document, target, or history binding")
    normalized = dict(value)
    normalized["guest_result"] = guest
    return normalized


def run_preflight() -> dict[str, Any]:
    if lzma is None:
        raise ValidationError("Python stdlib lzma support is unavailable; bounded SSM payload generation cannot proceed")
    attempt3_saved_evidence_digest = None
    if ATTEMPT3_EVIDENCE_PATH.exists() or ATTEMPT3_EVIDENCE_PATH.is_symlink():
        validate_attempt3_evidence_file(ATTEMPT3_EVIDENCE_PATH)
        attempt3_saved_evidence_digest = hashlib.sha256(ATTEMPT3_EVIDENCE_PATH.read_bytes()).hexdigest()
    missing = [tool for tool in ("cmake", "cc", "python3", "bash", "tar") if shutil.which(tool) is None]
    if missing:
        raise ValidationError("local preflight tools missing: " + ",".join(missing))
    for relative in PAYLOAD_PATHS:
        path = ROOT / relative
        if not path.is_file() or path.is_symlink():
            raise ValidationError(f"payload source missing or unsafe: {relative.as_posix()}")
        if relative.name.endswith(".py"):
            import ast

            try:
                ast.parse(path.read_text(encoding="utf-8"), filename=relative.as_posix())
            except (SyntaxError, UnicodeError) as error:
                raise ValidationError(f"Python syntax failed: {relative.as_posix()}") from error
        if relative.suffix == ".sh":
            result = subprocess.run(["bash", "-n", str(path)], cwd=ROOT, capture_output=True, text=True, check=False)
            if result.returncode:
                raise ValidationError("guest runner shell syntax failed")

    guest_script = (ROOT / "tests/ubuntu-desktop-feasibility/run-guest.sh").read_text(encoding="utf-8")
    validate_guest_runner_contract(guest_script)
    validate_session_recovery_contract(guest_script)
    if ('run_bounded "$package_timeout"' not in guest_script
            or 'apt-cache depends --recurse' in guest_script
            or 'timeout --signal=TERM --kill-after="$PACKAGE_KILL_GRACE" "$duration"' not in guest_script):
        raise ValidationError("guest package install is not time-bounded")
    safety_check = subprocess.run(
        ["bash", str(PROBE_DIR / "check-runner-safety.sh")],
        cwd=ROOT, capture_output=True, text=True, check=False,
    )
    if safety_check.returncode:
        raise ValidationError("guest runner safety fixture failed")
    session_gate = subprocess.run(
        [sys.executable, str(PROBE_DIR / "session-unlock.py"), "--self-test"],
        cwd=ROOT, capture_output=True, text=True, timeout=10, check=False,
    )
    if (session_gate.returncode or session_gate.stdout.strip()
            != "session unlock controls: pass (no live loginctl calls)"):
        raise ValidationError("offline desktop-session gate controls failed")
    session_recovery = subprocess.run(
        [sys.executable, str(PROBE_DIR / "session-recovery.py"), "--self-test"],
        cwd=ROOT, capture_output=True, text=True, timeout=10, check=False,
    )
    if (session_recovery.returncode or session_recovery.stdout.strip()
            != "session recovery controls: pass (all DCV/logind operations injected)"):
        raise ValidationError("offline DCV session-recovery controls failed")
    historical_original, historical_attempt2 = verify_historical_attempt_records()
    document = fixed_document()
    validate_document(document)
    document_bytes = canonical_json(public_document_content(document)) + b"\n"
    if len(document_bytes) > MAX_DOCUMENT_BYTES:
        raise ValidationError("generated SSM document body exceeds the service limit")
    rejected: list[str] = []
    rejected.append("fixed_package_install_contract_verified")
    rejected.append("unique_session_unlock_and_restore_controls_verified")
    console_recovery = subprocess.run(
        [sys.executable, "-B", str(PROBE_DIR / "console-recovery-test.py")],
        cwd=ROOT, capture_output=True, text=True, timeout=10, check=False,
    )
    if console_recovery.returncode:
        raise ValidationError("offline console restoration checks failed")
    native_result = subprocess.run(
        [sys.executable, "-B", str(PROBE_DIR / "native-result-test.py")],
        cwd=ROOT, capture_output=True, text=True, timeout=15, check=False,
    )
    if native_result.returncode:
        raise ValidationError("offline native result encoding checks failed")
    rejected.append("fake_dcv_logind_create_reuse_and_cleanup_controls_verified")
    rejected.append("pinned_original_and_attempt2_failures_verified")
    rejected.append("document_size_within_51200_byte_limit_verified")

    def must_reject(label: str, operation) -> None:
        try:
            operation()
        except ValidationError:
            rejected.append(label)
        else:
            raise ValidationError(f"negative control accepted {label}")

    must_reject("guest_lock_removed_rejected", lambda: validate_guest_runner_contract(
        guest_script.replace('flock -n 9', 'flock -n 10')
    ))
    must_reject("root_capture_moved_to_user_temp_rejected", lambda: validate_guest_runner_contract(
        guest_script.replace('child_output="$root_temp/guest-output.json"', 'child_output="$temp/guest-output.json"')
    ))
    must_reject("mutable_source_boundary_rejected", lambda: validate_guest_runner_contract(
        guest_script.replace('chmod 444 "$source_copy"/*', 'chmod 644 "$source_copy"/*')
    ))
    must_reject("apt_upgrade_flag_removed_rejected", lambda: validate_guest_runner_contract(
        guest_script.replace('--no-upgrade --no-remove', '--no-remove')
    ))
    must_reject("apt_index_lock_removed_rejected", lambda: validate_guest_runner_contract(
        guest_script.replace('lock_paths=(/var/lib/dpkg/lock-frontend /var/lib/apt/lists/lock /var/cache/apt/archives/lock)', 'lock_paths=(/var/lib/dpkg/lock-frontend /var/cache/apt/archives/lock)')
    ))
    must_reject("apt_parent_pid_identity_rejected", lambda: validate_guest_runner_contract(
        guest_script.replace('os.pidfd_open(parent_pid, 0)', 'os.kill(parent_pid, 0)')
    ))
    must_reject("apt_kill_grace_not_reserved_rejected", lambda: validate_guest_runner_contract(
        guest_script.replace('remaining - PACKAGE_KILL_GRACE', 'remaining')
    ))
    must_reject("service_policy_cleanup_removed_rejected", lambda: validate_guest_runner_contract(
        guest_script.replace('if ! restore_service_policy_before_apt_unlock; then', 'if true; then')
    ))

    def altered_document(mutator) -> None:
        candidate = json.loads(json.dumps(document))
        mutator(candidate)
        validate_document(candidate)

    must_reject("document_parameters_rejected", lambda: altered_document(lambda item: item.update(parameters={"Command": {"type": "String"}})))
    must_reject("stale_source_hash_rejected", lambda: altered_document(lambda item: item["_libfuturo"]["sourceSha256"].update({"tests/ubuntu-desktop-feasibility/desktop_probe.c": "0" * 64})))
    must_reject("generic_or_input_command_rejected", lambda: altered_document(lambda item: item["mainSteps"][0]["inputs"]["runCommand"].__setitem__(0, item["mainSteps"][0]["inputs"]["runCommand"][0] + "\\naws ssm send-command --parameters user=controlled")))
    must_reject("ssm_execution_timeout_missing_rejected", lambda: altered_document(lambda item: item["mainSteps"][0]["inputs"].pop("timeoutSeconds")))
    must_reject("ssm_execution_timeout_mismatch_rejected", lambda: altered_document(lambda item: item["mainSteps"][0]["inputs"].update(timeoutSeconds="901")))
    must_reject("oversized_document_rejected", lambda: altered_document(lambda item: item.update(description="x" * MAX_DOCUMENT_BYTES)))

    synthetic_policy = {
        "Statement": [
            {
                "Effect": "Allow",
                "Action": "ssm:SendCommand",
                "Resource": ["arn:aws:ssm:*:*:document/LibFuturo-DesktopSDLFeasibility"],
                "Condition": {"StringEquals": {"ssm:resourceTag/Project": "libfuturo", "ssm:resourceTag/Environment": "spike"}},
            },
            {
                "Effect": "Allow",
                "Action": "ssm:SendCommand",
                "Resource": ["arn:aws:ec2:*:*:instance/i-original-phase8"],
                "Condition": {"StringEquals": {"ssm:resourceTag/Project": "libfuturo", "ssm:resourceTag/Environment": "spike"}},
            },
        ]
    }
    if not validate_iam_scope(synthetic_policy):
        raise ValidationError("synthetic IAM policy scope failed")
    altered = json.loads(json.dumps(synthetic_policy))
    altered["Statement"][0]["Resource"] = ["arn:aws:ssm:*:*:document/*"]
    if validate_iam_scope(altered):
        raise ValidationError("negative control accepted a generic SSM document grant")
    rejected.append("generic_document_grant_rejected")
    altered_policy = json.loads(json.dumps(synthetic_policy))
    altered_policy["Statement"][1]["Condition"]["StringEquals"]["ssm:resourceTag/Environment"] = "production"
    if validate_iam_scope(altered_policy):
        raise ValidationError("negative control accepted a wrong SSM resource tag")
    rejected.append("wrong_resource_tag_rejected")

    synthetic_guest = {
        "schema": GUEST_SCHEMA,
        "stage": "native",
        "process_exit": 0,
        "target": {"os": "Ubuntu 24.04", "architecture": "x86_64", "session_type": "x11", "portal": "available", "video_driver": "x11", "audio_driver": "pulseaudio"},
        "sdl": {"version": "3.4.20", "archive_sha256": SDL_SHA256, "binary_sha256": "a" * 64},
        "probe": {
            "schema": 1,
            "stage": "native",
            "process_exit": 0,
            "failure_stage": "none",
            "frames": 1,
            "sdl_version": "3.4.20",
            "video_driver": "x11",
            "audio_driver": "pulseaudio",
            "audio_profiles": {
                "a78": {"requested_format": "s16", "requested_rate_hz": 48000, "requested_channels": 1, "requested_interleaved": True, "queried_format": "s16", "queried_rate_hz": 48000, "queried_channels": 1, "queried_interleaved": True, "query_succeeded": True, "initially_paused": True, "progress_drained": True},
                "dmg": {"requested_format": "s16", "requested_rate_hz": 48000, "requested_channels": 2, "requested_interleaved": True, "queried_format": "s16", "queried_rate_hz": 48000, "queried_channels": 2, "queried_interleaved": True, "query_succeeded": True, "initially_paused": True, "progress_drained": True},
            },
            "scenarios": {key: "pass" for key in SCENARIO_KEYS},
            "cleanup": "pass",
        },
        "package_setup": {"state": "installed_allowlist", "installed_count": 4, "versions_sha256": "b" * 64},
        "toolchain": {"packages": [{"name": name, "version": "1.0-1"} for name in PACKAGE_ALLOWLIST]},
        "session_recovery": {"action": "reused", "type": "console", "xdcv": "not_required"},
        "cleanup": "pass",
        "blocker": None,
    }
    validate_guest_record(synthetic_guest, require_pass=True)
    if (not native_candidate_eligible("terminal", synthetic_guest, 0)
            or native_candidate_eligible("terminal", synthetic_guest, 22)):
        raise ValidationError("candidate selection did not bind the local runner exit")
    rejected.append("nonzero_runner_exit_cannot_select_candidate")
    recovered_blocker_guest = {
        "schema": GUEST_SCHEMA,
        "stage": "preflight",
        "process_exit": 22,
        "target": {
            "os": "Ubuntu 24.04", "architecture": "x86_64",
            "session_type": "unknown", "portal": "not_observed",
            "video_driver": "unknown", "audio_driver": "unknown",
        },
        "sdl": {"version": "not_built", "archive_sha256": "not_built", "binary_sha256": "not_built"},
        "probe": None,
        "package_setup": {"state": "not_run", "installed_count": 0, "versions_sha256": "not_observed"},
        "toolchain": {"packages": []},
        "session_recovery": {"action": "blocked", "type": "unknown", "xdcv": "unknown"},
        "cleanup": "pass",
        "blocker": "unique_unlocked_desktop_session_missing",
    }
    validate_guest_record(recovered_blocker_guest, require_pass=False)
    original_audit_result = {
        "contract": "libfuturo.desktop-sdl-original-audit.v1",
        "outcome": "recovered_prior",
        "document_name": DOCUMENT_NAME,
        "document_sha256": ORIGINAL_DOCUMENT_SHA256,
        "document_service_sha256": "c" * 64,
        "document_version": 1,
        "target_scope": "original-desktop-instance",
        "dispatch_state": "not_sent",
        "send_count": 0,
        "terminal_status": "Failed",
        "readback_status": "prior-recovered",
        "guest_result": recovered_blocker_guest,
        "guest_response_code": 22,
        "error": None,
        "prior_attempt": {"reservation_sha256": "f" * 64, "state": "terminal_result_recovered", "readback_status": "complete"},
        "preflight_audit": {"status": "recovered_prior", "pages_complete": True, "overlap_clear": False, "audited_at": 1},
    }
    normalized_original_audit = normalize_original_audit_envelope(
        original_audit_result, canonical_document_digest(document),
    )
    if (normalized_original_audit["dispatch_state"] != "recovered_prior"
            or normalized_original_audit["send_count"] != 0
            or normalized_original_audit["ssm_terminal_status"] != "Failed"
            or normalized_original_audit["ssm_response_code"] != 22
            or normalized_original_audit["send_document_hash_sha256"] is not None
            or validate_fixed_runner_envelope(
                normalized_original_audit, canonical_document_digest(document)
            ) is None):
        raise ValidationError("failed original command recovery lost its terminal result or zero-send state")
    rejected.append("failed_original_command_recovery_is_terminal_and_zero_send")
    must_reject("original_send_hash_must_match_reservation", lambda: normalize_original_audit_envelope(
        {**original_audit_result,
         "send_document_hash_sha256": "c" * 64,
         "prior_attempt": {**original_audit_result["prior_attempt"],
                           "send_document_hash_sha256": "d" * 64}},
        canonical_document_digest(document),
    ))
    bound_original_audit = {
        **original_audit_result,
        "send_document_hash_sha256": "c" * 64,
        "prior_attempt": {**original_audit_result["prior_attempt"],
                          "send_document_hash_sha256": "c" * 64},
    }
    if normalize_original_audit_envelope(
            bound_original_audit, canonical_document_digest(document)
    )["send_document_hash_sha256"] != "c" * 64:
        raise ValidationError("reservation-bound original send hash was not retained")
    rejected.append("original_send_hash_requires_reservation_binding")
    private_runner_result = {
        "contract": "libfuturo.desktop-sdl-feasibility.v1",
        "document_name": DOCUMENT_NAME,
        "document_sha256": canonical_document_digest(document),
        "document_service_sha256": "c" * 64,
        "send_document_hash_sha256": "c" * 64,
        "document_hash_type": "Sha256",
        "document_version": 1,
        "readback_step_name": "fixedDesktopSDLFeasibility",
        "target_scope": "original-desktop-instance",
        "dispatch_state": "reconciled",
        "send_count": 1,
        "terminal_status": "Success",
        "readback_status": "complete",
        "guest_result": synthetic_guest,
        "guest_response_code": 0,
        "error": None,
    }
    normalized_private_result = normalize_fixed_runner_envelope(
        private_runner_result, canonical_document_digest(document)
    )
    if (normalized_private_result["dispatch_state"] != "terminal"
            or not normalized_private_result["readback_terminal"]
            or validate_fixed_runner_envelope(
                normalized_private_result, canonical_document_digest(document)
            ) is None):
        raise ValidationError("private fixed runner contract normalization failed")
    failed_private_result = {
        **private_runner_result,
        "terminal_status": "Failed",
    }
    normalized_failed_result = normalize_fixed_runner_envelope(
        failed_private_result, canonical_document_digest(document)
    )
    if (normalized_failed_result["dispatch_state"] != "attempt_inconclusive"
            or not normalized_failed_result["readback_terminal"]
            or validate_fixed_runner_envelope(
                normalized_failed_result, canonical_document_digest(document)
            ) is None):
        raise ValidationError("private fixed runner failure normalization was lost")
    wrong_private_target = {**private_runner_result, "target_scope": "any-desktop-instance"}
    must_reject("private_runner_wrong_target_rejected", lambda: normalize_fixed_runner_envelope(wrong_private_target, canonical_document_digest(document)))
    malformed_private_readback = {**private_runner_result, "readback_status": "complete", "terminal_status": "not_observed"}
    must_reject("private_runner_unverified_terminal_rejected", lambda: normalize_fixed_runner_envelope(malformed_private_readback, canonical_document_digest(document)))
    replacement_blocked = {
        **private_runner_result,
        "document_sha256": None,
        "document_service_sha256": None,
        "send_document_hash_sha256": None,
        "document_version": None,
        "target_scope": "unresolved",
        "dispatch_state": "not_sent",
        "send_count": 0,
        "terminal_status": "not_observed",
        "readback_status": "not_attempted",
        "guest_result": None,
        "guest_response_code": None,
        "attempt_number": 2,
        "outcome": "preflight_blocked",
        "prior_attempt": None,
        "preflight_audit": {"status": "blocked", "pages_complete": False, "overlap_clear": False, "audited_at": 1},
        "send_error": None,
    }
    normalized_blocked = normalize_fixed_runner_envelope(
        replacement_blocked, canonical_document_digest(document), ORIGINAL_DOCUMENT_SHA256,
    )
    if (normalized_blocked["dispatch_state"] != "preflight_blocked"
            or normalized_blocked["document_version"] is not None
            or normalized_blocked["target_binding"] != "unknown"
            or validate_fixed_runner_envelope(
                normalized_blocked, canonical_document_digest(document)
            ) is not None):
        raise ValidationError("preflight-blocked replacement contract normalization failed")
    rejected.append("preflight_blocked_replacement_preserves_unresolved_identity")
    reserved_replacement_blocked = {
        **private_runner_result,
        "send_document_hash_sha256": None,
        "dispatch_state": "reserved",
        "send_count": 0,
        "terminal_status": "not_observed",
        "readback_status": "not_attempted",
        "guest_result": None,
        "guest_response_code": None,
        "attempt_number": 2,
        "outcome": "preflight_blocked",
        "prior_attempt": {
            "reservation_sha256": "d" * 64, "state": "terminal_result_recovered",
            "readback_status": "complete", "send_document_hash_sha256": "c" * 64,
            "terminal_status": "Failed", "response_code": 22,
            "blocker": "unique_unlocked_desktop_session_missing",
        },
        "preflight_audit": {"status": "blocked", "pages_complete": False, "overlap_clear": False, "audited_at": 1},
        "send_error": None,
    }
    normalized_reserved_block = normalize_fixed_runner_envelope(
        reserved_replacement_blocked, canonical_document_digest(document), ORIGINAL_DOCUMENT_SHA256,
    )
    if (normalized_reserved_block["dispatch_state"] != "preflight_blocked"
            or normalized_reserved_block["replacement"]["outcome"] != "preflight_blocked"
            or normalized_reserved_block["replacement"]["prior_attempt"]["response_code"] != 22
            or validate_fixed_runner_envelope(
                normalized_reserved_block, canonical_document_digest(document)
            ) is not None):
        raise ValidationError("reserved zero-send block lost its consumed-reservation evidence")
    rejected.append("reserved_preflight_block_preserves_consumption_without_guest_result")
    replacement_sent = {
        **private_runner_result,
        "document_version": 2,
        "dispatch_state": "reconciled",
        "attempt_number": 2,
        "outcome": "replacement_sent",
        "prior_attempt": {
            "reservation_sha256": "d" * 64, "state": "terminal_result_recovered",
            "readback_status": "complete", "send_document_hash_sha256": "c" * 64,
            "terminal_status": "Failed", "response_code": 22,
            "blocker": "unique_unlocked_desktop_session_missing",
        },
        "preflight_audit": {"status": "known_failed_prior", "pages_complete": True, "overlap_clear": True, "audited_at": 1},
        "send_error": None,
    }
    normalized_replacement = normalize_fixed_runner_envelope(
        replacement_sent, canonical_document_digest(document), ORIGINAL_DOCUMENT_SHA256,
    )
    if (normalized_replacement["dispatch_state"] != "terminal"
            or normalized_replacement["replacement"]["outcome"] != "replacement_sent"
            or validate_fixed_runner_envelope(
                normalized_replacement, canonical_document_digest(document)
            ) is None):
        raise ValidationError("replacement send contract normalization failed")
    rejected.append("replacement_requires_exact_failed_prior_and_complete_overlap_audit")
    must_reject("replacement_incomplete_audit_rejected", lambda: normalize_fixed_runner_envelope(
        {**replacement_sent, "preflight_audit": {"status": "known_failed_prior", "pages_complete": False, "overlap_clear": True, "audited_at": 1}},
        canonical_document_digest(document), ORIGINAL_DOCUMENT_SHA256,
    ))
    must_reject("replacement_wrong_original_failure_rejected", lambda: normalize_fixed_runner_envelope(
        {**replacement_sent, "prior_attempt": {**replacement_sent["prior_attempt"], "response_code": 0}},
        canonical_document_digest(document), ORIGINAL_DOCUMENT_SHA256,
    ))
    recovered_prior = {
        **private_runner_result,
        "document_sha256": ORIGINAL_DOCUMENT_SHA256,
        "document_version": 1,
        "dispatch_state": "recovered_prior",
        "send_count": 0,
        "readback_status": "prior-recovered",
        "attempt_number": 2,
        "outcome": "recovered_prior",
        "prior_attempt": {"reservation_sha256": "e" * 64, "state": "terminal_result_recovered", "readback_status": "complete", "send_document_hash_sha256": "c" * 64},
        "preflight_audit": {"status": "recovered_prior", "pages_complete": True, "overlap_clear": False, "audited_at": 1},
        "send_error": None,
    }
    normalized_recovery = normalize_fixed_runner_envelope(
        recovered_prior, canonical_document_digest(document), ORIGINAL_DOCUMENT_SHA256,
    )
    if (normalized_recovery["dispatch_state"] != "recovered_prior"
            or normalized_recovery["send_count"] != 0
            or validate_fixed_runner_envelope(
                normalized_recovery, canonical_document_digest(document)
            ) is None):
        raise ValidationError("recovered prior contract normalization failed")
    rejected.append("prior_recovery_is_zero_send_and_version_bound")
    global ORIGINAL_RECOVERY_EVIDENCE_PATH, REPLACEMENT_EVIDENCE_PATH
    original_recovery_path = ORIGINAL_RECOVERY_EVIDENCE_PATH
    original_replacement_path = REPLACEMENT_EVIDENCE_PATH
    with tempfile.TemporaryDirectory(prefix="libfuturo-phase8-evidence-control-") as temporary:
        evidence_root = Path(temporary)
        try:
            audit_input = evidence_root / "original-audit.json"
            audit_input.write_bytes(canonical_json(original_audit_result) + b"\n")
            ORIGINAL_RECOVERY_EVIDENCE_PATH = evidence_root / "original-recovery" / "replacement.json"
            REPLACEMENT_EVIDENCE_PATH = evidence_root / "replacement-attempt-2" / "replacement.json"
            recovered_blocked = record_original_audit_evidence(
                audit_input, canonical_document_digest(document),
            )
            saved_recovery = json.loads(ORIGINAL_RECOVERY_EVIDENCE_PATH.read_text(encoding="utf-8"))
            if (recovered_blocked != {"status": "blocked", "candidate_selected": False}
                    or saved_recovery["outcome"] != "recovered_prior"
                    or saved_recovery["invocation"]["send_count"] != 0
                    or saved_recovery["ssm_terminal_status"] != "Failed"
                    or saved_recovery["ssm_response_code"] != 22
                    or saved_recovery["guest"]["blocker"] != "unique_unlocked_desktop_session_missing"):
                raise ValidationError("exact failed original audit was not preserved as blocked zero-send evidence")

            successful_but_unbound = {
                **original_audit_result,
                "terminal_status": "Success",
                "guest_result": synthetic_guest,
                "guest_response_code": 0,
            }
            unbound_envelope = normalize_original_audit_envelope(
                successful_but_unbound, canonical_document_digest(document),
            )
            unbound_envelope["guest_result"] = validate_fixed_runner_envelope(
                unbound_envelope, canonical_document_digest(document),
            )
            unbound_record = _replacement_evidence_record(
                canonical_document_digest(document), outcome="recovered_prior",
                runner_result="valid", process_exit=0, envelope=unbound_envelope,
                conservative_send_count=0,
            )
            REPLACEMENT_EVIDENCE_PATH = evidence_root / "unbound-success" / "replacement.json"
            _write_evidence(unbound_record, REPLACEMENT_EVIDENCE_PATH)
            if (unbound_record["candidate_selected"]
                    or unbound_record["document"]["send_sha256"] is not None
                    or validate_replacement_evidence_file()
                    != {"status": "blocked", "candidate_selected": False}):
                raise ValidationError("successful recovered guest without reservation-bound send hash selected SDL")
            rejected.append("recovered_success_without_send_hash_stays_blocked")

            REPLACEMENT_EVIDENCE_PATH = evidence_root / "blocked" / "replacement.json"
            blocked_record = _replacement_evidence_record(
                canonical_document_digest(document), outcome="preflight_blocked",
                runner_result="valid", process_exit=1, envelope=normalized_blocked,
                conservative_send_count=0,
            )
            _write_evidence(blocked_record, REPLACEMENT_EVIDENCE_PATH)
            if validate_replacement_evidence_file() != {"status": "blocked", "candidate_selected": False}:
                raise ValidationError("blocked replacement evidence was misclassified")

            private_doc_fixture = evidence_root / "private-document.json"
            private_doc_fixture.write_bytes(canonical_json(public_document_content(document)))
            validate_private_replacement_document(
                canonical_document_digest(document), private_doc_fixture,
            )
            altered_private_doc = dict(public_document_content(document))
            altered_private_doc["description"] = "unreviewed replacement"
            private_doc_fixture.write_bytes(canonical_json(altered_private_doc))
            must_reject("private_document_drift_rejected", lambda: validate_private_replacement_document(
                canonical_document_digest(document), private_doc_fixture,
            ))
            rejected.append("replacement_document_digest_bound_before_wrapper")

            recovered_record = _replacement_evidence_record(
                canonical_document_digest(document), outcome="recovered_prior",
                runner_result="valid", process_exit=0, envelope=normalized_recovery,
                conservative_send_count=0,
            )
            tampered_source_match = dict(recovered_record)
            tampered_source_match["prior_source_sha256_matches_current"] = not recovered_record["prior_source_sha256_matches_current"]
            REPLACEMENT_EVIDENCE_PATH = evidence_root / "recovered-tampered" / "replacement.json"
            _write_evidence(tampered_source_match, REPLACEMENT_EVIDENCE_PATH)
            must_reject("replacement_prior_source_comparison_recomputed", validate_replacement_evidence_file)

            REPLACEMENT_EVIDENCE_PATH = evidence_root / "candidate" / "replacement.json"
            candidate_record = _replacement_evidence_record(
                canonical_document_digest(document), outcome="replacement_sent",
                runner_result="valid", process_exit=0, envelope=normalized_replacement,
                conservative_send_count=1,
            )
            _write_evidence(candidate_record, REPLACEMENT_EVIDENCE_PATH)
            if validate_replacement_evidence_file() != {"status": "pass", "candidate_selected": True}:
                raise ValidationError("qualified replacement evidence was misclassified")

            REPLACEMENT_EVIDENCE_PATH = evidence_root / "tampered" / "replacement.json"
            tampered_record = dict(candidate_record)
            tampered_record["candidate_selected"] = False
            _write_evidence(tampered_record, REPLACEMENT_EVIDENCE_PATH)
            must_reject("replacement_candidate_decision_tampering_rejected", validate_replacement_evidence_file)

            from unittest.mock import patch

            fake_runner = evidence_root / "fake-replacement-wrapper"
            fake_payload = canonical_json(replacement_sent).decode("utf-8") + "\n"
            fake_runner.write_text(
                "#!/usr/bin/env python3\n"
                "import sys\n"
                "if len(sys.argv) != 1: raise SystemExit(97)\n"
                f"if __import__('os').environ.get({REPLACEMENT_EXPECTED_HASH_ENV!r}) != {canonical_document_digest(document)!r}: raise SystemExit(98)\n"
                f"sys.stdout.write({fake_payload!r})\n",
                encoding="utf-8",
            )
            os.chmod(fake_runner, 0o700)
            REPLACEMENT_EVIDENCE_PATH = evidence_root / "end-to-end" / "replacement.json"
            private_doc_fixture.write_bytes(canonical_json(public_document_content(document)))
            with (patch(__name__ + ".replacement_runner_path", return_value=fake_runner),
                  patch(__name__ + ".replacement_document_path", return_value=private_doc_fixture)):
                routed_result = run_native_replacement(canonical_document_digest(document))
            if (routed_result["candidate_selected"] is not True
                    or routed_result["runner_process_exit"] != 0
                    or validate_replacement_evidence_file() != {"status": "pass", "candidate_selected": True}):
                raise ValidationError("fixed replacement wrapper routing failed its offline contract")
        finally:
            ORIGINAL_RECOVERY_EVIDENCE_PATH = original_recovery_path
            REPLACEMENT_EVIDENCE_PATH = original_replacement_path
    rejected.append("replacement_evidence_outcomes_and_tampering_verified")
    rejected.append("replacement_wrapper_invoked_without_arguments")

    attempt3_prior_attempts = {
        "original": {
            "reservation_sha256": historical_original["prior_attempt"]["reservation_sha256"],
            "state": "terminal_result_recovered", "readback_status": "complete",
            "terminal_status": "Failed", "response_code": 22,
            "blocker": "unique_unlocked_desktop_session_missing",
        },
        "attempt_2": {
            "reservation_sha256": ATTEMPT2_RESERVATION_SHA256,
            "state": "terminal_result_recovered", "readback_status": "complete",
            "terminal_status": "Failed", "response_code": 22,
            "blocker": "desktop_session_missing", "document_version": 2,
            "document_sha256": ATTEMPT2_DOCUMENT_SHA256,
        },
    }
    attempt3_guest = json.loads(json.dumps(synthetic_guest))
    attempt3_guest["session_recovery"] = {"action": "created", "type": "virtual", "xdcv": "present"}
    attempt3_hash = canonical_document_digest(document)
    attempt3_sent_fixture = {
        "contract": "libfuturo.desktop-sdl-feasibility-attempt-3.v1",
        "attempt_number": 3, "outcome": "attempt_3_sent",
        "document_name": DOCUMENT_NAME, "document_sha256": attempt3_hash,
        "document_service_sha256": ATTEMPT3_SERVICE_SHA256,
        "send_document_hash_sha256": ATTEMPT3_SERVICE_SHA256,
        "document_hash_type": "Sha256", "document_version": 3,
        "readback_step_name": "fixedDesktopSDLFeasibility",
        "target_scope": "original-desktop-instance", "dispatch_state": "reconciled",
        "send_count": 1, "terminal_status": "Success", "readback_status": "complete",
        "guest_result": attempt3_guest, "guest_response_code": 0,
        "error": None, "prior_attempts": attempt3_prior_attempts,
        "preflight_audit": {"status": "clear", "pages_complete": True,
                            "overlap_clear": True, "audited_at": 1},
        "send_error": None,
    }
    normalized_attempt3 = normalize_attempt3_envelope(attempt3_sent_fixture, attempt3_hash)
    synthetic_attempt3_evidence = _attempt3_evidence_record(
        attempt3_hash, runner_result="valid", process_exit=0,
        envelope=normalized_attempt3,
    )
    if validate_attempt3_evidence_record(synthetic_attempt3_evidence) != {
            "status": "pass", "candidate_selected": True}:
        raise ValidationError("attempt-3 success schema lost the fully bound decision path")
    if attempt3_saved_evidence_digest is None:
        if ATTEMPT3_EVIDENCE_PATH.exists() or ATTEMPT3_EVIDENCE_PATH.is_symlink():
            raise ValidationError("offline attempt-3 fixture unexpectedly wrote saved native evidence")
    elif (not ATTEMPT3_EVIDENCE_PATH.is_file() or ATTEMPT3_EVIDENCE_PATH.is_symlink()
          or hashlib.sha256(ATTEMPT3_EVIDENCE_PATH.read_bytes()).hexdigest()
          != attempt3_saved_evidence_digest):
        raise ValidationError("offline attempt-3 fixture changed the already-saved native evidence")
    rejected.append("attempt3_pinned_historical_source_and_exact_terminal_result_path_verified_in_memory")
    blocked_attempt3 = {
        **attempt3_sent_fixture,
        "outcome": "preflight_blocked", "document_service_sha256": None,
        "send_document_hash_sha256": None, "document_version": None,
        "target_scope": "unresolved", "dispatch_state": "not_sent", "send_count": 0,
        "terminal_status": "not_observed", "readback_status": "not_attempted",
        "guest_result": None, "guest_response_code": None,
        "preflight_audit": {"status": "blocked", "pages_complete": False,
                            "overlap_clear": False, "audited_at": 2},
    }
    normalized_blocked_attempt3 = normalize_attempt3_envelope(blocked_attempt3, attempt3_hash)
    blocked_attempt3_evidence = _attempt3_evidence_record(
        attempt3_hash, runner_result="valid", process_exit=0,
        envelope=normalized_blocked_attempt3,
    )
    if validate_attempt3_evidence_record(blocked_attempt3_evidence) != {
            "status": "blocked", "candidate_selected": False}:
        raise ValidationError("attempt-3 preflight stop was misclassified")
    rejected.append("attempt3_preflight_block_records_zero_send")
    reserved_blocked_attempt3 = {
        **blocked_attempt3,
        "document_service_sha256": ATTEMPT3_SERVICE_SHA256,
        "document_version": 3, "target_scope": "original-desktop-instance",
        "dispatch_state": "reserved",
        "preflight_audit": {"status": "clear", "pages_complete": True,
                            "overlap_clear": True, "audited_at": 3},
    }
    normalized_reserved_blocked_attempt3 = normalize_attempt3_envelope(
        reserved_blocked_attempt3, attempt3_hash,
    )
    reserved_blocked_evidence = _attempt3_evidence_record(
        attempt3_hash, runner_result="valid", process_exit=22,
        envelope=normalized_reserved_blocked_attempt3,
    )
    if validate_attempt3_evidence_record(reserved_blocked_evidence) != {
            "status": "blocked", "candidate_selected": False}:
        raise ValidationError("attempt-3 reservation-only stop was misclassified")
    rejected.append("attempt3_reserved_preflight_block_remains_zero_send_and_blocked")

    uncertain_attempt3 = {
        **attempt3_sent_fixture,
        "dispatch_state": "uncertain", "send_count": 1,
        "terminal_status": "not_observed",
        "readback_status": "reconciliation-not-found",
        "guest_result": None, "guest_response_code": None,
        "send_error": {"stage": "send", "category": "response_lost"},
    }
    normalized_uncertain_attempt3 = normalize_attempt3_envelope(
        uncertain_attempt3, attempt3_hash,
    )
    uncertain_attempt3_evidence = _attempt3_evidence_record(
        attempt3_hash, runner_result="valid", process_exit=22,
        envelope=normalized_uncertain_attempt3,
    )
    if validate_attempt3_evidence_record(uncertain_attempt3_evidence) != {
            "status": "blocked", "candidate_selected": False}:
        raise ValidationError("uncertain attempt-3 dispatch was not retained as blocked")
    rejected.append("attempt3_uncertain_dispatch_without_readback_remains_blocked")
    must_reject("attempt3_preflight_uncertain_dispatch_rejected", lambda: normalize_attempt3_envelope(
        {**blocked_attempt3, "dispatch_state": "uncertain"}, attempt3_hash,
    ))
    must_reject("attempt3_attempted_without_complete_readback_rejected", lambda: normalize_attempt3_envelope(
        {**attempt3_sent_fixture, "readback_status": "not_attempted",
         "terminal_status": "Success", "guest_response_code": 0}, attempt3_hash,
    ))
    must_reject("attempt3_wrong_v3_document_hash_rejected", lambda: normalize_attempt3_envelope(
        {**attempt3_sent_fixture, "document_sha256": "0" * 64}, attempt3_hash,
    ))
    must_reject("attempt3_service_hash_drift_rejected", lambda: normalize_attempt3_envelope(
        {**attempt3_sent_fixture, "document_service_sha256": "0" * 64}, attempt3_hash,
    ))
    must_reject("attempt3_wrong_attempt2_document_pin_rejected", lambda: normalize_attempt3_envelope(
        {**attempt3_sent_fixture, "prior_attempts": {**attempt3_prior_attempts,
         "attempt_2": {**attempt3_prior_attempts["attempt_2"], "document_sha256": "0" * 64}}},
        attempt3_hash,
    ))
    must_reject("attempt3_wrong_attempt2_reservation_pin_rejected", lambda: normalize_attempt3_envelope(
        {**attempt3_sent_fixture, "prior_attempts": {**attempt3_prior_attempts,
         "attempt_2": {**attempt3_prior_attempts["attempt_2"], "reservation_sha256": "0" * 64}}},
        attempt3_hash,
    ))
    must_reject("attempt3_incomplete_history_audit_rejected", lambda: normalize_attempt3_envelope(
        {**attempt3_sent_fixture, "preflight_audit": {"status": "clear", "pages_complete": False,
         "overlap_clear": True, "audited_at": 4}}, attempt3_hash,
    ))
    must_reject("attempt3_candidate_decision_tampering_rejected", lambda: validate_attempt3_evidence_record(
        {**synthetic_attempt3_evidence, "candidate_selected": False},
    ))
    must_reject("attempt3_stale_source_map_rejected", lambda: validate_attempt3_evidence_record(
        {**synthetic_attempt3_evidence, "source_sha256": {**synthetic_attempt3_evidence["source_sha256"],
         "tests/ubuntu-desktop-feasibility/session-recovery.py": "0" * 64}},
    ))
    must_reject("attempt3_missing_session_binding_rejected", lambda: normalize_attempt3_envelope(
        {**attempt3_sent_fixture, "guest_result": {key: value for key, value in attempt3_guest.items()
         if key != "session_recovery"}}, attempt3_hash,
    ))
    rejected.append("attempt3_envelope_history_and_candidate_controls_verified")
    bad_package_install = json.loads(json.dumps(synthetic_guest))
    bad_package_install["package_setup"]["installed_count"] = len(PACKAGE_ALLOWLIST) + 1
    must_reject("package_install_metadata_rejected", lambda: validate_guest_record(bad_package_install, require_pass=False))
    bad_package_version = json.loads(json.dumps(synthetic_guest))
    bad_package_version["toolchain"]["packages"][0]["name"] = "unapproved-package"
    must_reject("non_allowlisted_package_rejected", lambda: validate_guest_record(bad_package_version, require_pass=False))
    malformed_guest = json.loads(json.dumps(synthetic_guest))
    del malformed_guest["probe"]["scenarios"]["portal_quit"]
    must_reject("missing_native_scenario_rejected", lambda: validate_guest_record(malformed_guest, require_pass=False))
    wrong_audio = json.loads(json.dumps(synthetic_guest))
    wrong_audio["probe"]["audio_driver"] = "other"
    wrong_audio["target"]["audio_driver"] = "other"
    must_reject("wrong_audio_driver_rejected", lambda: validate_guest_record(wrong_audio, require_pass=True))
    wrong_tuple = json.loads(json.dumps(synthetic_guest))
    wrong_tuple["probe"]["audio_profiles"]["a78"]["queried_channels"] = 2
    must_reject("wrong_audio_tuple_rejected", lambda: validate_guest_record(wrong_tuple, require_pass=True))
    wrong_flags = json.loads(json.dumps(synthetic_guest))
    wrong_flags["probe"]["audio_profiles"]["dmg"]["initially_paused"] = False
    must_reject("wrong_audio_stream_flags_rejected", lambda: validate_guest_record(wrong_flags, require_pass=True))
    must_reject("synthetic_candidate_envelope_rejected", lambda: validate_fixed_runner_envelope({
        "contract": "libfuturo.phase8.fixed-runner.v1",
        "document_name": DOCUMENT_NAME,
        "document_version": 1,
        "document_sha256": canonical_document_digest(document),
        "document_service_sha256": "c" * 64,
        "send_document_hash_sha256": "c" * 64,
        "document_hash_type": "Sha256",
        "readback_step_name": "fixedDesktopSDLFeasibility",
        "document_status": "verified",
        "target_binding": "original-phase8-vm",
        "dispatch_state": "terminal",
        "send_count": 1,
        "scope": {"parameters": False, "max_concurrency": 1, "max_errors": 0, "readback_by_original_command": True},
        "readback_terminal": True,
        "guest_result": synthetic_guest,
        "synthetic": True,
    }, canonical_document_digest(document)))
    bad_scope = {
        "contract": "libfuturo.phase8.fixed-runner.v1",
        "document_name": DOCUMENT_NAME,
        "document_version": 1,
        "document_sha256": canonical_document_digest(document),
        "document_service_sha256": "c" * 64,
        "send_document_hash_sha256": "c" * 64,
        "document_hash_type": "Sha256",
        "readback_step_name": "fixedDesktopSDLFeasibility",
        "document_status": "verified",
        "target_binding": "original-phase8-vm",
        "dispatch_state": "terminal",
        "send_count": 1,
        "scope": {"parameters": False, "max_concurrency": 1, "max_errors": 1, "readback_by_original_command": True},
        "readback_terminal": True,
        "guest_result": synthetic_guest,
    }
    must_reject("wrong_ssm_scope_rejected", lambda: validate_fixed_runner_envelope(bad_scope, canonical_document_digest(document)))
    envelope_schema_control = {**bad_scope, "scope": {"parameters": False, "max_concurrency": 1, "max_errors": 0, "readback_by_original_command": True}}
    envelope_schema_control.pop("guest_result", None)
    envelope_schema_control["dispatch_state"] = "send_attempted"
    envelope_schema_control["send_count"] = 1
    envelope_schema_control["readback_terminal"] = False
    must_reject("missing_service_hash_rejected", lambda: validate_fixed_runner_envelope({**envelope_schema_control, "document_service_sha256": None, "send_document_hash_sha256": None, "guest_result": None}, canonical_document_digest(document)))
    must_reject("missing_send_hash_rejected", lambda: validate_fixed_runner_envelope({**bad_scope, "send_document_hash_sha256": None}, canonical_document_digest(document)))
    must_reject("invalid_service_hash_rejected", lambda: validate_fixed_runner_envelope({**envelope_schema_control, "document_service_sha256": "not-a-hash", "guest_result": None}, canonical_document_digest(document)))
    must_reject("service_send_hash_mismatch_rejected", lambda: validate_fixed_runner_envelope({**envelope_schema_control, "document_service_sha256": "c" * 64, "send_document_hash_sha256": "d" * 64, "guest_result": None}, canonical_document_digest(document)))

    payload, payload_hash, hashes, tar_bytes, members = deterministic_payload()
    encoded_payload = base64.b85encode(payload)
    remapped_payload = remap_payload_braces(encoded_payload)
    restored_payload, extracted = decode_payload_archive(
        remapped_payload,
        expected_encoded_bytes=len(encoded_payload),
        expected_payload_bytes=len(payload),
        expected_payload_sha256=payload_hash,
        expected_tar_bytes=tar_bytes,
        expected_members=members,
    )
    if restored_payload != payload or [(name, sha256_bytes(content)) for name, content in extracted] != [
        (f"phase8/{relative.name}", hashes[relative.as_posix()]) for relative in PAYLOAD_PATHS
    ]:
        raise ValidationError("offline XZ/Base85 payload roundtrip changed source bytes")
    if remap_payload_braces(b"{}") != b",:" or restore_payload_braces(b",:") != b"{}":
        raise ValidationError("Base85 brace mapping is not bijective")
    rejected.append("xz_base85_roundtrip_and_source_hashes_verified")
    must_reject("payload_archive_encoded_length_rejected", lambda: decode_payload_archive(
        remapped_payload,
        len(encoded_payload) + 1, len(payload), payload_hash, tar_bytes, members,
    ))
    must_reject("payload_archive_sha256_rejected", lambda: decode_payload_archive(
        remapped_payload,
        len(encoded_payload), len(payload), "0" * 64, tar_bytes, members,
    ))
    must_reject("payload_archive_members_rejected", lambda: decode_payload_archive(
        remapped_payload,
        len(encoded_payload), len(payload), payload_hash, tar_bytes, members[:-1],
    ))
    must_reject("payload_remap_reserved_character_rejected", lambda: remap_payload_braces(b"bad,token"))
    must_reject("payload_unmapped_brace_rejected", lambda: restore_payload_braces(b"{}"))

    invalid_xz = b"not an XZ stream"
    invalid_xz_b85 = base64.b85encode(invalid_xz)
    must_reject("payload_decompression_failure_rejected", lambda: decode_payload_archive(
        remap_payload_braces(invalid_xz_b85),
        len(invalid_xz_b85), len(invalid_xz), sha256_bytes(invalid_xz), tar_bytes, members,
    ))
    oversized_tar = b"x" * (tar_bytes + 1)
    oversized_xz = lzma.compress(
        oversized_tar, format=lzma.FORMAT_XZ, check=lzma.CHECK_CRC64, filters=payload_xz_filters(),
    )
    oversized_b85 = base64.b85encode(oversized_xz)
    must_reject("payload_decompression_size_rejected", lambda: decode_payload_archive(
        remap_payload_braces(oversized_b85),
        len(oversized_b85), len(oversized_xz), sha256_bytes(oversized_xz), tar_bytes, members,
    ))
    embedded_decoder = decoder_script(remapped_payload, payload, payload_hash, tar_bytes, members)
    with tempfile.TemporaryDirectory(prefix="libfuturo-phase8-decoder-") as temporary:
        decoded = subprocess.run(
            [sys.executable, "-I", "-c", embedded_decoder, temporary],
            capture_output=True,
            text=True,
            timeout=10,
            check=False,
        )
        if decoded.returncode:
            raise ValidationError("embedded isolated Python payload decoder failed its offline roundtrip")
        for relative in PAYLOAD_PATHS:
            extracted_path = Path(temporary) / "source" / "phase8" / relative.name
            if (not extracted_path.is_file()
                    or extracted_path.read_bytes() != (ROOT / relative).read_bytes()):
                raise ValidationError("embedded decoder extraction changed a source member")
    rejected.append("embedded_guest_decoder_roundtrip_verified")

    def decoder_must_reject(label: str, code: str) -> None:
        with tempfile.TemporaryDirectory(prefix="libfuturo-phase8-decoder-negative-") as temporary:
            result = subprocess.run(
                [sys.executable, "-I", "-c", code, temporary],
                capture_output=True,
                text=True,
                timeout=10,
                check=False,
            )
        if result.returncode == 0:
            raise ValidationError(f"embedded payload decoder accepted {label}")
        rejected.append(label)

    decoder_must_reject(
        "embedded_decoder_decompression_failure_rejected",
        decoder_script(
            remap_payload_braces(invalid_xz_b85), invalid_xz, sha256_bytes(invalid_xz), tar_bytes, members,
        ),
    )
    decoder_must_reject(
        "embedded_decoder_decompression_size_rejected",
        decoder_script(
            remap_payload_braces(oversized_b85), oversized_xz, sha256_bytes(oversized_xz), tar_bytes, members,
        ),
    )
    second_document = fixed_document()
    if canonical_json(public_document_content(second_document)) + b"\n" != document_bytes:
        raise ValidationError("generated document or payload is nondeterministic")
    rejected.append("document_and_payload_determinism_verified")
    with tempfile.TemporaryDirectory(prefix="libfuturo-phase8-preflight-") as temporary:
        build = Path(temporary) / "build"
        configure = subprocess.run(
            ["cmake", "-S", str(PROBE_DIR), "-B", str(build), "-DLF_PORTABLE_ONLY=ON", "-DCMAKE_BUILD_TYPE=Release"],
            cwd=ROOT,
            capture_output=True,
            text=True,
            timeout=30,
            check=False,
        )
        if configure.returncode:
            raise ValidationError("portable CMake configure failed")
        compile_result = subprocess.run(["cmake", "--build", str(build), "--parallel", "2"], cwd=ROOT, capture_output=True, text=True, timeout=30, check=False)
        if compile_result.returncode:
            raise ValidationError("portable probe compile failed")
        portable = subprocess.run([str(build / "ubuntu_desktop_probe"), "--portable"], cwd=ROOT, capture_output=True, text=True, timeout=5, check=False)
        if portable.returncode:
            raise ValidationError("portable ownership probe failed")
        if "status=pass" not in portable.stdout:
            raise ValidationError("portable ownership result is missing its pass marker")

    return {
        "status": "pass",
        "network_used": False,
        "gui_launched": False,
        "aws_called": False,
        "payload_sha256": payload_hash,
        "payload_bytes": len(payload),
        "payload_encoded_bytes": len(encoded_payload),
        "payload_tar_bytes": tar_bytes,
        "document_sha256": canonical_document_digest(document),
        "document_bytes": len(document_bytes),
        "source_sha256": hashes,
        "portable_result": portable.stdout.strip()[:200],
        "session_gate_result": session_gate.stdout.strip(),
        "session_recovery_result": session_recovery.stdout.strip(),
        "negative_controls": rejected,
    }


def write_document(path: Path) -> dict[str, Any]:
    document = fixed_document()
    validate_document(document)
    body = canonical_json(public_document_content(document)) + b"\n"
    path.parent.mkdir(parents=True, exist_ok=True)
    temporary = path.with_name(path.name + ".tmp")
    temporary.write_bytes(body)
    os.chmod(temporary, 0o600)
    os.replace(temporary, path)
    return {"path": str(path), "sha256": canonical_document_digest(document), "bytes": len(body)}


def native_operation(expected_doc_hash: str) -> dict[str, Any]:
    if EVIDENCE_PATH.exists():
        raise ValidationError("a Phase 8 run record already exists; native invocation cannot be repeated")
    runner = os.environ.get("LF_PHASE8_FIXED_RUNNER", "")
    if not runner:
        _write_evidence(_preflight_blocked_evidence(expected_doc_hash))
        raise ValidationError("LF_PHASE8_FIXED_RUNNER is not configured")
    runner_path = Path(runner)
    if not runner_path.is_absolute() or not runner_path.is_file() or runner_path.is_symlink():
        _write_evidence(_preflight_blocked_evidence(expected_doc_hash))
        raise ValidationError("fixed runner path must be an existing absolute regular file")
    try:
        process = subprocess.run([str(runner_path)], capture_output=True, text=True, timeout=1020, check=False, env=os.environ.copy())
    except subprocess.TimeoutExpired as error:
        evidence = {
            "schema": EVIDENCE_SCHEMA,
            "run_state": "attempt_inconclusive",
            "document": {"name": DOCUMENT_NAME, "sha256": expected_doc_hash, "service_sha256": None, "send_sha256": None, "hash_type": "Sha256", "readback_step_name": "fixedDesktopSDLFeasibility", "version": 1, "status": "unknown"},
            "source_sha256": source_hashes(),
            "sdl_archive_expected_sha256": SDL_SHA256,
            "sdl_archive_observed_sha256": None,
            "sdl_runtime_version": None,
            "sdl_binary_sha256": None,
            "invocation": {"send_count": 1, "parameters": False, "max_concurrency": 1, "max_errors": 0, "readback_terminal": False, "readback_by_original_command": True},
            "target_binding": "unknown",
            "runner_process_exit": None,
            "guest": None,
            "candidate_selected": False,
        }
        _write_evidence(evidence)
        raise ValidationError("fixed runner timed out after the one-run opportunity was reserved; evidence records an inconclusive attempt") from error
    output = process.stdout
    if len(output.encode("utf-8")) > 16384:
        evidence = _inconclusive_evidence(expected_doc_hash, process.returncode)
        _write_evidence(evidence)
        raise ValidationError("fixed runner output exceeded the limit; one-run opportunity is recorded as inconclusive")
    lines = [line for line in output.splitlines() if line.strip()]
    envelope = None
    if len(lines) == 1:
        try:
            envelope = normalize_fixed_runner_envelope(json.loads(lines[0]), expected_doc_hash)
            guest = validate_fixed_runner_envelope(envelope, expected_doc_hash)
        except (json.JSONDecodeError, ValidationError):
            envelope = None
    if envelope is None:
        evidence = {
            "schema": EVIDENCE_SCHEMA,
            "run_state": "attempt_inconclusive",
            "document": {"name": DOCUMENT_NAME, "sha256": expected_doc_hash, "service_sha256": None, "send_sha256": None, "hash_type": "Sha256", "readback_step_name": "fixedDesktopSDLFeasibility", "version": 1, "status": "unknown"},
            "source_sha256": source_hashes(),
            "sdl_archive_expected_sha256": SDL_SHA256,
            "sdl_archive_observed_sha256": None,
            "sdl_runtime_version": None,
            "sdl_binary_sha256": None,
            "invocation": {"send_count": 1, "parameters": False, "max_concurrency": 1, "max_errors": 0, "readback_terminal": False, "readback_by_original_command": True},
            "target_binding": "unknown",
            "runner_process_exit": process.returncode,
            "guest": None,
            "candidate_selected": False,
        }
        _write_evidence(evidence)
        raise ValidationError("fixed runner result was missing or invalid; one-run opportunity is recorded as inconclusive")
    run_state = envelope["dispatch_state"]
    if run_state == "terminal" and guest is None:
        raise ValidationError("terminal fixed runner response is missing guest evidence")
    evidence = {
        "schema": EVIDENCE_SCHEMA,
        "run_state": run_state,
        "document": {"name": DOCUMENT_NAME, "sha256": expected_doc_hash, "service_sha256": envelope["document_service_sha256"], "send_sha256": envelope["send_document_hash_sha256"], "hash_type": envelope["document_hash_type"], "readback_step_name": envelope["readback_step_name"], "version": envelope["document_version"], "status": envelope["document_status"]},
        "source_sha256": source_hashes(),
        "sdl_archive_expected_sha256": SDL_SHA256,
        "sdl_archive_observed_sha256": guest["sdl"]["archive_sha256"] if guest is not None else None,
        "sdl_runtime_version": guest["sdl"]["version"] if guest is not None else None,
        "sdl_binary_sha256": guest["sdl"]["binary_sha256"] if guest is not None else None,
        "invocation": {**envelope["scope"], "send_count": envelope["send_count"], "readback_terminal": envelope["readback_terminal"]},
        "target_binding": envelope["target_binding"],
        "runner_process_exit": process.returncode,
        "guest": guest,
        "candidate_selected": native_candidate_eligible(run_state, guest, process.returncode),
    }
    _write_evidence(evidence)
    if process.returncode != 0 or not evidence["candidate_selected"]:
        raise ValidationError("the one native attempt completed without qualifying evidence; do not retry")
    return evidence


def _replacement_evidence_record(expected_doc_hash: str, *, outcome: str,
                                 runner_result: str, process_exit: int | None,
                                 envelope: dict[str, Any] | None,
                                 conservative_send_count: int = 1) -> dict[str, Any]:
    prior_snapshot = _load_preserved_first_attempt()
    current_sources = source_hashes()
    if envelope is None:
        private_replacement = None
        document = {
            "name": DOCUMENT_NAME,
            "proposed_sha256": expected_doc_hash,
            "sha256": None,
            "service_sha256": None,
            "send_sha256": None,
            "hash_type": "Sha256",
            "readback_step_name": "fixedDesktopSDLFeasibility",
            "version": None,
            "status": "unknown",
        }
        invocation = {
            "send_count": conservative_send_count,
            "parameters": False,
            "max_concurrency": 1,
            "max_errors": 0,
            "readback_terminal": False,
            "readback_by_original_command": True,
        }
        guest = None
        target_binding = "unknown"
        audit = None
    else:
        private_replacement = envelope["replacement"]
        document = {
            "name": envelope["document_name"],
            "proposed_sha256": expected_doc_hash,
            "sha256": envelope["document_sha256"],
            "service_sha256": envelope["document_service_sha256"],
            "send_sha256": envelope["send_document_hash_sha256"],
            "hash_type": envelope["document_hash_type"],
            "readback_step_name": envelope["readback_step_name"],
            "version": envelope["document_version"],
            "status": envelope["document_status"],
        }
        invocation = {
            **envelope["scope"],
            "send_count": envelope["send_count"],
            "readback_terminal": envelope["readback_terminal"],
        }
        guest = envelope["guest_result"]
        target_binding = envelope["target_binding"]
        audit = private_replacement["preflight_audit"]

    prior_source_match = all(
        current_sources.get(path) == digest
        for path, digest in prior_snapshot["source_sha256"].items()
    )
    candidate = bool(
        runner_result == "valid"
        and outcome in {"replacement_sent", "recovered_prior"}
        and envelope is not None
        and envelope["send_document_hash_sha256"] is not None
        and envelope["send_document_hash_sha256"] == envelope["document_service_sha256"]
        and envelope["readback_terminal"]
        and native_candidate_eligible(envelope["dispatch_state"], guest, process_exit)
        and envelope["ssm_terminal_status"] == "Success"
        and envelope["ssm_response_code"] == 0
        and (outcome != "recovered_prior" or prior_source_match)
    )
    return {
        "schema": REPLACEMENT_EVIDENCE_SCHEMA,
        "attempt_number": 2,
        "outcome": outcome,
        "runner_result": runner_result,
        "prior_evidence_sha256": PRIOR_EVIDENCE_SHA256,
        "prior_attempt": private_replacement["prior_attempt"] if private_replacement else None,
        "preflight_audit": audit,
        "document": document,
        "source_sha256": current_sources,
        "prior_source_sha256_matches_current": prior_source_match,
        "sdl_archive_expected_sha256": SDL_SHA256,
        "sdl_archive_observed_sha256": guest["sdl"]["archive_sha256"] if guest is not None else None,
        "sdl_runtime_version": guest["sdl"]["version"] if guest is not None else None,
        "sdl_binary_sha256": guest["sdl"]["binary_sha256"] if guest is not None else None,
        "invocation": invocation,
        "target_binding": target_binding,
        "runner_process_exit": process_exit,
        "guest": guest,
        "ssm_terminal_status": envelope["ssm_terminal_status"] if envelope else None,
        "ssm_response_code": envelope["ssm_response_code"] if envelope else None,
        "send_error": private_replacement["send_error"] if private_replacement else None,
        "runner_error": None if runner_result == "valid" else runner_result,
        "candidate_selected": candidate,
    }


def replacement_runner_path() -> Path:
    return ROOT.parent / "aws-personal/scripts/libfuturo-desktop-sdl-feasibility-replacement"


def replacement_document_path() -> Path:
    return ROOT.parent / "aws-personal/infra/libfuturo-desktop-sdl-feasibility.json"


def validate_private_replacement_document(expected_doc_hash: str,
                                          document_path: Path | None = None) -> None:
    """Bind the private no-argument runner to these exact reviewed SSM bytes before launch."""
    expected_document = public_document_content(fixed_document())
    actual_digest = canonical_document_digest(fixed_document())
    if expected_doc_hash != actual_digest:
        raise ValidationError("replacement digest differs from the locally generated document")
    path = document_path or replacement_document_path()
    fd = -1
    try:
        fd = os.open(path, os.O_RDONLY | getattr(os, "O_NOFOLLOW", 0))
        metadata = os.fstat(fd)
        if (metadata.st_mode & 0o170000 != 0o100000
                or metadata.st_uid != os.getuid()
                or metadata.st_mode & 0o022
                or metadata.st_size > MAX_DOCUMENT_BYTES):
            raise ValidationError("private replacement document is missing or unsafe")
        with os.fdopen(fd, "r", encoding="utf-8") as stream:
            fd = -1
            private_document = json.load(stream)
    except (OSError, json.JSONDecodeError) as error:
        raise ValidationError("private replacement document is missing or unreadable") from error
    finally:
        if fd >= 0:
            os.close(fd)
    if (not isinstance(private_document, dict)
            or canonical_json(private_document) != canonical_json(expected_document)):
        raise ValidationError("private replacement document differs from the reviewed workspace document")


def run_native_replacement(expected_doc_hash: str) -> dict[str, Any]:
    if REPLACEMENT_EVIDENCE_PATH.exists() or REPLACEMENT_EVIDENCE_PATH.is_symlink():
        raise ValidationError("a Phase 8 replacement result already exists; the replacement opportunity cannot be repeated")
    _load_preserved_first_attempt()
    validate_private_replacement_document(expected_doc_hash)
    runner_path = replacement_runner_path()
    if (not runner_path.is_absolute() or not runner_path.is_file()
            or runner_path.is_symlink() or not os.access(runner_path, os.X_OK)):
        raise ValidationError("the fixed private replacement wrapper is missing or unsafe")
    try:
        wrapper_source = runner_path.read_text(encoding="utf-8")
    except (OSError, UnicodeError) as error:
        raise ValidationError("the fixed private replacement wrapper is unreadable") from error
    if REPLACEMENT_EXPECTED_HASH_ENV not in wrapper_source:
        raise ValidationError("the private replacement wrapper does not bind the reviewed document digest")
    child_environment = os.environ.copy()
    child_environment[REPLACEMENT_EXPECTED_HASH_ENV] = expected_doc_hash
    process = subprocess.Popen(
        [str(runner_path)], stdout=subprocess.PIPE, stderr=subprocess.PIPE,
        text=False, env=child_environment, start_new_session=True,
    )
    try:
        stdout, _stderr = process.communicate(timeout=1080)
    except subprocess.TimeoutExpired:
        try:
            os.killpg(process.pid, signal.SIGTERM)
        except ProcessLookupError:
            pass
        try:
            process.communicate(timeout=5)
        except subprocess.TimeoutExpired:
            try:
                os.killpg(process.pid, signal.SIGKILL)
            except ProcessLookupError:
                pass
            process.communicate()
        evidence = _replacement_evidence_record(
            expected_doc_hash, outcome="runner_inconclusive", runner_result="timeout",
            process_exit=None, envelope=None,
        )
        _write_evidence(evidence, REPLACEMENT_EVIDENCE_PATH)
        raise ValidationError("the replacement wrapper exceeded its bounded result window; conservatively recorded the send opportunity as consumed")
    if len(stdout) > 16384:
        evidence = _replacement_evidence_record(
            expected_doc_hash, outcome="runner_inconclusive", runner_result="invalid_output",
            process_exit=process.returncode, envelope=None,
        )
        _write_evidence(evidence, REPLACEMENT_EVIDENCE_PATH)
        raise ValidationError("replacement wrapper output exceeded the limit; conservatively recorded the send opportunity as consumed")
    try:
        output = stdout.decode("utf-8")
    except UnicodeDecodeError:
        evidence = _replacement_evidence_record(
            expected_doc_hash, outcome="runner_inconclusive", runner_result="invalid_output",
            process_exit=process.returncode, envelope=None,
        )
        _write_evidence(evidence, REPLACEMENT_EVIDENCE_PATH)
        raise ValidationError("replacement wrapper output was not UTF-8; conservatively recorded the send opportunity as consumed")
    lines = [line for line in output.splitlines() if line.strip()]
    envelope: dict[str, Any] | None = None
    try:
        if len(lines) != 1:
            raise ValidationError("private replacement wrapper did not emit exactly one JSON result")
        normalized = normalize_fixed_runner_envelope(
            json.loads(lines[0]), expected_doc_hash, ORIGINAL_DOCUMENT_SHA256,
        )
        guest = validate_fixed_runner_envelope(normalized, expected_doc_hash)
        normalized["guest_result"] = guest
        envelope = normalized
    except (json.JSONDecodeError, ValidationError):
        evidence = _replacement_evidence_record(
            expected_doc_hash, outcome="runner_inconclusive", runner_result="invalid_envelope",
            process_exit=process.returncode, envelope=None,
        )
        _write_evidence(evidence, REPLACEMENT_EVIDENCE_PATH)
        raise ValidationError("replacement wrapper result was missing or invalid; conservatively recorded the send opportunity as consumed")

    outcome = envelope["replacement"]["outcome"]
    evidence = _replacement_evidence_record(
        expected_doc_hash, outcome=outcome, runner_result="valid",
        process_exit=process.returncode, envelope=envelope,
        conservative_send_count=envelope["send_count"],
    )
    _write_evidence(evidence, REPLACEMENT_EVIDENCE_PATH)
    if process.returncode != 0 or not evidence["candidate_selected"]:
        raise ValidationError("the replacement route completed without qualifying evidence; preserve the result and do not send again")
    return evidence


def validate_replacement_evidence_file(
    evidence_path: Path | None = None, *, allow_historical_source: bool = False,
) -> dict[str, Any]:
    _load_preserved_first_attempt()
    path = REPLACEMENT_EVIDENCE_PATH if evidence_path is None else evidence_path
    if not path.is_file() or path.is_symlink():
        raise ValidationError("replacement evidence file is missing")
    try:
        evidence = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as error:
        raise ValidationError("replacement evidence JSON is unreadable") from error
    expected_keys = {
        "schema", "attempt_number", "outcome", "runner_result", "prior_evidence_sha256",
        "prior_attempt", "preflight_audit", "document", "source_sha256",
        "prior_source_sha256_matches_current", "sdl_archive_expected_sha256",
        "sdl_archive_observed_sha256", "sdl_runtime_version", "sdl_binary_sha256",
        "invocation", "target_binding", "runner_process_exit", "guest",
        "ssm_terminal_status", "ssm_response_code", "send_error",
        "runner_error", "candidate_selected",
    }
    if not isinstance(evidence, dict) or set(evidence) != expected_keys:
        raise ValidationError("replacement evidence schema is invalid")
    if (evidence["schema"] != REPLACEMENT_EVIDENCE_SCHEMA
            or evidence["attempt_number"] != 2
            or evidence["prior_evidence_sha256"] != PRIOR_EVIDENCE_SHA256
            or evidence["outcome"] not in {"replacement_sent", "recovered_prior", "preflight_blocked", "runner_inconclusive"}
            or evidence["runner_result"] not in {"valid", "timeout", "invalid_output", "invalid_envelope"}):
        raise ValidationError("replacement provenance or outcome is invalid")
    current_source_hashes = source_hashes()
    historical_recovery = bool(
        allow_historical_source
        and evidence.get("outcome") == "recovered_prior"
        and evidence.get("candidate_selected") is False
    )
    if ((evidence["source_sha256"] != current_source_hashes and not historical_recovery)
            or evidence["sdl_archive_expected_sha256"] != SDL_SHA256):
        raise ValidationError("replacement source or SDL archive identity is stale")
    if type(evidence["prior_source_sha256_matches_current"]) is not bool:
        raise ValidationError("replacement prior-source comparison is invalid")
    prior_snapshot = _load_preserved_first_attempt()
    current_sources = current_source_hashes
    source_match = all(
        current_sources.get(path) == digest
        for path, digest in prior_snapshot["source_sha256"].items()
    )
    if evidence["prior_source_sha256_matches_current"] is not source_match:
        raise ValidationError("replacement prior-source comparison contradicts the preserved first attempt")
    if evidence["runner_error"] != (None if evidence["runner_result"] == "valid" else evidence["runner_result"]):
        raise ValidationError("replacement runner error category contradicts its result")
    document = evidence["document"]
    document_keys = {"name", "proposed_sha256", "sha256", "service_sha256", "send_sha256", "hash_type", "readback_step_name", "version", "status"}
    if (not isinstance(document, dict) or set(document) != document_keys
            or document["name"] != DOCUMENT_NAME
            or not isinstance(document["proposed_sha256"], str)
            or re.fullmatch(r"[0-9a-f]{64}", document["proposed_sha256"]) is None
            or (document["proposed_sha256"] != canonical_document_digest(fixed_document())
                and not historical_recovery)
            or document["hash_type"] != "Sha256"
            or document["readback_step_name"] != "fixedDesktopSDLFeasibility"
            or document["status"] not in {"verified", "unknown"}
            or document["sha256"] not in {None, canonical_document_digest(fixed_document()), ORIGINAL_DOCUMENT_SHA256}
            or (document["service_sha256"] is not None and re.fullmatch(r"[0-9a-f]{64}", document["service_sha256"]) is None)
            or (document["send_sha256"] is not None and re.fullmatch(r"[0-9a-f]{64}", document["send_sha256"]) is None)
            or (document["version"] is not None and (type(document["version"]) is not int or document["version"] < 1))):
        raise ValidationError("replacement document identity is invalid")
    if (document["status"] == "verified"
            and document["service_sha256"] is None):
        raise ValidationError("replacement document service and send hashes differ")
    if (document["send_sha256"] is not None
            and document["send_sha256"] != document["service_sha256"]):
        raise ValidationError("replacement document service and send hashes differ")
    if (document["send_sha256"] is None
            and evidence["outcome"] == "replacement_sent"):
        raise ValidationError("replacement invocation is missing its request hash")
    prior = evidence["prior_attempt"]
    prior_fields = {"reservation_sha256", "state", "readback_status"}
    prior_failure_fields = {"terminal_status", "response_code", "blocker"}
    if prior is not None and (
            not isinstance(prior, dict)
            or frozenset(prior) not in {
                frozenset(prior_fields),
                frozenset(prior_fields | {"send_document_hash_sha256"}),
                frozenset(prior_fields | prior_failure_fields),
                frozenset(prior_fields | prior_failure_fields | {"send_document_hash_sha256"}),
            }
            or not isinstance(prior.get("reservation_sha256"), str)
            or re.fullmatch(r"[0-9a-f]{64}", prior["reservation_sha256"]) is None
            or prior.get("state") not in {"not_visible_after_window", "terminal_result_recovered"}
            or prior.get("readback_status") not in {"not_found", "complete"}):
        raise ValidationError("replacement prior-attempt reference is invalid")
    if evidence["outcome"] == "recovered_prior":
        prior_send_hash = prior.get("send_document_hash_sha256") if prior is not None else None
        if ((document["send_sha256"] is None) != (prior_send_hash is None)
                or (prior_send_hash is not None
                    and prior_send_hash != document["send_sha256"])):
            raise ValidationError("recovered send hash is not bound to its reservation")
    audit = evidence["preflight_audit"]
    if audit is not None and (
            not isinstance(audit, dict)
            or set(audit) != {"status", "pages_complete", "overlap_clear", "audited_at"}
            or audit.get("status") not in {"clear", "known_failed_prior", "recovered_prior", "blocked"}
            or type(audit.get("pages_complete")) is not bool
            or type(audit.get("overlap_clear")) is not bool
            or type(audit.get("audited_at")) is not int or audit["audited_at"] <= 0):
        raise ValidationError("replacement preflight audit record is invalid")
    send_error = evidence["send_error"]
    if send_error is not None and (
            not isinstance(send_error, dict)
            or set(send_error) != {"stage", "category"}
            or any(not isinstance(item, str)
                   or re.fullmatch(r"[a-z0-9_-]{1,64}", item) is None
                   for item in send_error.values())):
        raise ValidationError("replacement send error category is invalid")
    invocation = evidence["invocation"]
    expected_scope = {"parameters": False, "max_concurrency": 1, "max_errors": 0, "readback_by_original_command": True}
    if (not isinstance(invocation, dict)
            or set(invocation) != set(expected_scope) | {"send_count", "readback_terminal"}
            or any(invocation.get(key) != value for key, value in expected_scope.items())
            or type(invocation["send_count"]) is not int or invocation["send_count"] not in {0, 1}
            or type(invocation["readback_terminal"]) is not bool):
        raise ValidationError("replacement invocation scope is invalid")
    terminal_statuses = {
        "Success", "Cancelled", "Failed", "TimedOut", "DeliveryTimedOut",
        "ExecutionTimedOut", "AccessDenied", "Undeliverable", "InvalidPlatform",
        "Terminated", "NoInstancesInTag", "LimitExceeded", "Incomplete",
    }
    response_code = evidence["ssm_response_code"]
    if invocation["readback_terminal"]:
        if (evidence["ssm_terminal_status"] not in terminal_statuses
                or type(response_code) is not int or response_code < -1
                or response_code > 2**31 - 1):
            raise ValidationError("replacement terminal SSM result is invalid")
    elif evidence["ssm_terminal_status"] is not None or response_code is not None:
        raise ValidationError("replacement evidence claims terminal SSM output without readback")
    if evidence["outcome"] == "preflight_blocked" and invocation["send_count"] != 0:
        raise ValidationError("blocked replacement result claims a send")
    if evidence["outcome"] == "replacement_sent" and invocation["send_count"] != 1:
        raise ValidationError("replacement result must account for its one send attempt")
    if evidence["outcome"] == "recovered_prior" and invocation["send_count"] != 0:
        raise ValidationError("recovered first attempt cannot claim a replacement send")
    if evidence["outcome"] == "runner_inconclusive" and invocation["send_count"] != 1:
        raise ValidationError("inconclusive wrapper result must conservatively consume the send opportunity")
    if evidence["outcome"] == "replacement_sent" and (
            prior is None or prior["state"] != "terminal_result_recovered"
            or prior["readback_status"] != "complete"
            or prior.get("terminal_status") != "Failed"
            or prior.get("response_code") != 22
            or prior.get("blocker") != "unique_unlocked_desktop_session_missing"
            or audit is None or audit["status"] != "known_failed_prior"
            or not audit["pages_complete"] or not audit["overlap_clear"]
            or document["sha256"] != canonical_document_digest(fixed_document())
            or document["version"] is None or document["status"] != "verified"
            or evidence["target_binding"] != "original-phase8-vm"):
        raise ValidationError("replacement send is missing its exact document, target, or clean audit")
    if evidence["outcome"] == "recovered_prior" and (
            prior is None or prior["state"] != "terminal_result_recovered"
            or prior["readback_status"] != "complete"
            or audit is None or audit["status"] != "recovered_prior"
            or not audit["pages_complete"] or audit["overlap_clear"]
            or document["sha256"] != ORIGINAL_DOCUMENT_SHA256
            or document["version"] is None or document["status"] != "verified"
            or evidence["target_binding"] != "original-phase8-vm"
            or not invocation["readback_terminal"]):
        raise ValidationError("recovered original lacks exact command and version readback")
    if evidence["outcome"] == "preflight_blocked" and (
            invocation["send_count"] != 0 or invocation["readback_terminal"]
            or evidence["guest"] is not None or audit is None
            or audit["status"] not in {"blocked", "clear", "known_failed_prior"}):
        raise ValidationError("blocked preflight claims guest execution or terminal readback")
    if evidence["outcome"] == "preflight_blocked" and prior is not None and prior["state"] == "terminal_result_recovered" and (
            prior.get("terminal_status") != "Failed"
            or prior.get("response_code") != 22
            or prior.get("blocker") != "unique_unlocked_desktop_session_missing"
            or audit["status"] not in {"blocked", "known_failed_prior"}):
        raise ValidationError("blocked replacement prior-attempt facts are inconsistent")
    if evidence["outcome"] == "runner_inconclusive" and (
            evidence["runner_result"] == "valid" or audit is not None
            or evidence["guest"] is not None or invocation["readback_terminal"]):
        raise ValidationError("inconclusive wrapper outcome contains unverified command evidence")
    if evidence["target_binding"] not in {"original-phase8-vm", "unknown"}:
        raise ValidationError("replacement target binding is invalid")
    if evidence["runner_process_exit"] is not None and type(evidence["runner_process_exit"]) is not int:
        raise ValidationError("replacement process exit is invalid")
    if evidence["guest"] is None:
        if evidence["candidate_selected"] or invocation["readback_terminal"]:
            raise ValidationError("replacement candidate is missing guest or readback evidence")
        guest = None
    else:
        guest = validate_guest_record(evidence["guest"], require_pass=bool(evidence["candidate_selected"]))
    if guest is not None and invocation["readback_terminal"] and guest["process_exit"] != response_code:
        raise ValidationError("replacement guest exit contradicts its terminal SSM response code")
    expected_sdl_observed = guest["sdl"]["archive_sha256"] if guest is not None else None
    expected_sdl_runtime = guest["sdl"]["version"] if guest is not None else None
    expected_binary = guest["sdl"]["binary_sha256"] if guest is not None else None
    if (evidence["sdl_archive_observed_sha256"] != expected_sdl_observed
            or evidence["sdl_runtime_version"] != expected_sdl_runtime
            or evidence["sdl_binary_sha256"] != expected_binary):
        raise ValidationError("replacement SDL identity contradicts guest result")
    successful = bool(
        evidence["runner_result"] == "valid"
        and evidence["outcome"] in {"replacement_sent", "recovered_prior"}
        and evidence["runner_process_exit"] == 0
        and evidence["target_binding"] == "original-phase8-vm"
        and document["status"] == "verified"
        and document["send_sha256"] is not None
        and document["send_sha256"] == document["service_sha256"]
        and invocation["readback_terminal"]
        and evidence["ssm_terminal_status"] == "Success"
        and evidence["ssm_response_code"] == 0
        and guest is not None
        and guest["process_exit"] == 0
        and (evidence["outcome"] != "recovered_prior" or evidence["prior_source_sha256_matches_current"])
    )
    if evidence["candidate_selected"] is not successful:
        raise ValidationError("replacement candidate decision contradicts evidence")
    return {"status": "pass" if successful else "blocked", "candidate_selected": successful}


def attempt3_runner_path() -> Path:
    return ROOT.parent / "aws-personal/scripts/libfuturo-desktop-sdl-feasibility-attempt-3"


def _attempt3_candidate(envelope: dict[str, Any], runner_result: str,
                        process_exit: int | None) -> bool:
    guest = envelope["guest_result"]
    return bool(
        runner_result == "valid"
        and process_exit == 0
        and envelope["outcome"] == "attempt_3_sent"
        and envelope["readback_status"] == "complete"
        and envelope["terminal_status"] == "Success"
        and envelope["guest_response_code"] == 0
        and envelope["target_scope"] == "original-desktop-instance"
        and envelope["document_sha256"] == canonical_document_digest(fixed_document())
        and envelope["document_service_sha256"] == ATTEMPT3_SERVICE_SHA256
        and envelope["document_service_sha256"] == envelope["send_document_hash_sha256"]
        and guest is not None
        and guest["process_exit"] == 0
        and guest["cleanup"] == "pass"
        and guest["stage"] == "native"
        and guest["session_recovery"]["action"] in {"reused", "created"}
    )


def _attempt3_evidence_record(expected_doc_hash: str, *, runner_result: str,
                              process_exit: int | None,
                              envelope: dict[str, Any] | None) -> dict[str, Any]:
    candidate = bool(
        envelope is not None and _attempt3_candidate(envelope, runner_result, process_exit)
    )
    return {
        "schema": ATTEMPT3_EVIDENCE_SCHEMA,
        "attempt_number": 3,
        "runner_result": runner_result,
        "runner_process_exit": process_exit,
        "source_sha256": dict(ATTEMPT3_HISTORICAL_SOURCE_SHA256),
        "proposed_document_sha256": expected_doc_hash,
        "send_count": envelope["send_count"] if envelope is not None else 1,
        "private_envelope": dict(envelope) if envelope is not None else None,
        "candidate_selected": candidate,
    }


def run_native_attempt_3() -> dict[str, Any]:
    if ATTEMPT3_EVIDENCE_PATH.exists() or ATTEMPT3_EVIDENCE_PATH.is_symlink():
        raise ValidationError("attempt-3 evidence already exists; the one replacement opportunity is consumed")
    run_preflight()
    original, attempt2 = verify_historical_attempt_records()
    expected_doc_hash = canonical_document_digest(fixed_document())
    validate_private_replacement_document(expected_doc_hash)
    runner = attempt3_runner_path()
    if (not runner.is_absolute() or not runner.is_file() or runner.is_symlink()
            or not os.access(runner, os.X_OK)):
        raise ValidationError("the fixed attempt-3 wrapper is missing or unsafe")
    try:
        wrapper_source = runner.read_text(encoding="utf-8")
    except (OSError, UnicodeError) as error:
        raise ValidationError("the fixed attempt-3 wrapper is unreadable") from error
    if REPLACEMENT_EXPECTED_HASH_ENV not in wrapper_source:
        raise ValidationError("the fixed attempt-3 wrapper does not bind the reviewed document digest")
    environment = os.environ.copy()
    environment[REPLACEMENT_EXPECTED_HASH_ENV] = expected_doc_hash
    process = subprocess.Popen(
        [str(runner)], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
        env=environment, start_new_session=True,
    )
    try:
        stdout, _stderr = process.communicate(timeout=1080)
    except subprocess.TimeoutExpired:
        try:
            os.killpg(process.pid, signal.SIGTERM)
        except ProcessLookupError:
            pass
        try:
            stdout, _stderr = process.communicate(timeout=5)
        except subprocess.TimeoutExpired:
            try:
                os.killpg(process.pid, signal.SIGKILL)
            except ProcessLookupError:
                pass
            stdout, _stderr = process.communicate()
        del stdout, _stderr
        evidence = _attempt3_evidence_record(
            expected_doc_hash, runner_result="timeout", process_exit=None, envelope=None,
        )
        _verify_pinned_attempt_bytes(original, attempt2)
        _write_evidence(evidence, ATTEMPT3_EVIDENCE_PATH)
        raise ValidationError("attempt-3 wrapper timed out; the one opportunity is recorded as inconclusive")
    try:
        if len(stdout) > 16384:
            raise ValidationError("attempt-3 wrapper output exceeded the limit")
        output = stdout.decode("utf-8")
        lines = [line for line in output.splitlines() if line.strip()]
        if len(lines) != 1:
            raise ValidationError("attempt-3 wrapper did not emit exactly one JSON result")
        normalized = normalize_attempt3_envelope(
            json.loads(lines[0], object_pairs_hook=_unique_json_object), expected_doc_hash,
        )
        runner_result = "valid"
    except (UnicodeDecodeError, json.JSONDecodeError, ValueError, ValidationError):
        normalized = None
        runner_result = "invalid_envelope" if len(stdout) <= 16384 else "invalid_output"
    _verify_pinned_attempt_bytes(original, attempt2)
    evidence = _attempt3_evidence_record(
        expected_doc_hash, runner_result=runner_result,
        process_exit=process.returncode, envelope=normalized,
    )
    _write_evidence(evidence, ATTEMPT3_EVIDENCE_PATH)
    result = validate_attempt3_evidence_record(evidence)
    return result


def _verify_pinned_attempt_bytes(original: dict[str, Any], attempt2: dict[str, Any]) -> None:
    current_original = _read_pinned_evidence(
        ORIGINAL_RECOVERY_EVIDENCE_PATH, ORIGINAL_RECOVERY_EVIDENCE_SHA256,
    )[1]
    current_attempt2 = _read_pinned_evidence(
        REPLACEMENT_EVIDENCE_PATH, ATTEMPT2_EVIDENCE_SHA256,
    )[1]
    if (canonical_json(current_original) != canonical_json(original)
            or canonical_json(current_attempt2) != canonical_json(attempt2)):
        raise ValidationError("immutable Phase 8 history changed during attempt 3")


def validate_attempt3_evidence_record(evidence: Any) -> dict[str, Any]:
    keys = {
        "schema", "attempt_number", "runner_result", "runner_process_exit",
        "source_sha256", "proposed_document_sha256", "send_count",
        "private_envelope", "candidate_selected",
    }
    if (not isinstance(evidence, dict) or set(evidence) != keys
            or evidence.get("schema") != ATTEMPT3_EVIDENCE_SCHEMA
            or evidence.get("attempt_number") != 3
            or evidence.get("runner_result") not in {"valid", "timeout", "invalid_output", "invalid_envelope"}):
        raise ValidationError("attempt-3 evidence schema is invalid")
    if evidence["source_sha256"] != ATTEMPT3_HISTORICAL_SOURCE_SHA256:
        raise ValidationError("attempt-3 historical source binding is invalid")
    expected_doc_hash = evidence["proposed_document_sha256"]
    if not isinstance(expected_doc_hash, str) or re.fullmatch(r"[0-9a-f]{64}", expected_doc_hash) is None:
        raise ValidationError("attempt-3 historical document digest is invalid")
    if evidence["runner_process_exit"] is not None and type(evidence["runner_process_exit"]) is not int:
        raise ValidationError("attempt-3 runner process exit is invalid")
    envelope_value = evidence["private_envelope"]
    envelope = None
    if envelope_value is None:
        if (evidence["runner_result"] == "valid" or evidence["send_count"] != 1
                or evidence["candidate_selected"]):
            raise ValidationError("inconclusive attempt-3 evidence lacks conservative send accounting")
    else:
        if evidence["runner_result"] != "valid":
            raise ValidationError("attempt-3 evidence has a result under an invalid wrapper status")
        envelope = normalize_attempt3_envelope(envelope_value, expected_doc_hash)
        if evidence["send_count"] != envelope["send_count"]:
            raise ValidationError("attempt-3 evidence send count contradicts private readback")
    if type(evidence["send_count"]) is not int or evidence["send_count"] not in {0, 1}:
        raise ValidationError("attempt-3 evidence send count is invalid")
    expected_candidate = bool(
        envelope is not None and _attempt3_candidate(
            envelope, evidence["runner_result"], evidence["runner_process_exit"],
        )
    )
    if evidence["candidate_selected"] is not expected_candidate:
        raise ValidationError("attempt-3 candidate decision contradicts exact guest and SSM evidence")
    return {"status": "pass" if expected_candidate else "blocked", "candidate_selected": expected_candidate}


def validate_attempt3_evidence_file(path: Path = ATTEMPT3_EVIDENCE_PATH) -> dict[str, Any]:
    verify_historical_attempt_records()
    if not path.is_file() or path.is_symlink():
        raise ValidationError("attempt-3 evidence file is missing or unsafe")
    try:
        info = os.lstat(path)
        if stat.S_IMODE(info.st_mode) != 0o600 or info.st_uid != os.getuid():
            raise OSError("evidence permissions")
        raw = path.read_bytes()
        if hashlib.sha256(raw).hexdigest() != DELIVERY_DIAGNOSTIC_SHA256:
            raise OSError("historical evidence digest mismatch")
        evidence = json.loads(raw.decode("utf-8"), object_pairs_hook=_unique_json_object)
    except (OSError, json.JSONDecodeError, ValueError) as error:
        raise ValidationError("attempt-3 evidence is unreadable or has unsafe permissions") from error
    return validate_attempt3_evidence_record(evidence)


ATTEMPT4_PRIVATE_FIELDS = {
    "contract", "attempt_number", "outcome", "document_name", "document_sha256",
    "document_service_sha256", "send_document_hash_sha256", "document_hash_type",
    "document_version", "readback_step_name", "target_scope", "request_sha256",
    "reservation_sha256", "diagnostic_sha256", "review_sha256", "operation_fingerprint",
    "source_sha256", "package_allowlist_sha256", "dispatch_state", "send_count",
    "readback_status", "terminal_status", "response_code", "guest_result",
    "candidate_selected", "blocker",
}
ATTEMPT4_EVIDENCE_FIELDS = {
    "schema", "attempt_number", "diagnostic_sha256", "review_sha256",
    "source_sha256", "document", "target_scope", "reservation_sha256",
    "live_diagnostic_sha256",
    "request_sha256", "package_allowlist_sha256", "dispatch_state", "send_count",
    "readback_status", "terminal_status", "response_code", "runner_process_exit",
    "guest_result", "candidate_selected", "blocker",
}
ATTEMPT4_OPERATION_REVIEW_FIELDS = {
    "schema", "verdict", "authorization", "operation_fingerprint",
    "independent_review_sha256", "source_sha256", "document_sha256",
    "target_scope", "package_allowlist_sha256", "one_shot_limit",
}
ATTEMPT4_OPERATION_REVIEW_BEGIN = "<!-- phase8-attempt-4-binding:BEGIN -->"
ATTEMPT4_OPERATION_REVIEW_END = "<!-- phase8-attempt-4-binding:END -->"
ATTEMPT4_OPERATION_REVIEW_SCHEMA = "libfuturo.phase8.attempt-4-operation-review.v1"
ATTEMPT4_PRIVATE_SCHEMA = "libfuturo.desktop-sdl-feasibility-attempt-4.v1"
ATTEMPT4_STATUS_FIELDS = {
    "Success", "Cancelled", "Failed", "TimedOut", "DeliveryTimedOut",
    "ExecutionTimedOut", "AccessDenied", "Undeliverable", "InvalidPlatform",
    "Terminated", "NoInstancesInTag", "LimitExceeded", "Incomplete",
}


def _read_small_regular_file(path: Path, *, max_bytes: int, label: str) -> bytes:
    fd = -1
    try:
        fd = os.open(path, os.O_RDONLY | getattr(os, "O_NOFOLLOW", 0))
        info = os.fstat(fd)
        if (not stat.S_ISREG(info.st_mode) or info.st_size < 1
                or info.st_size > max_bytes or info.st_uid != os.getuid()
                or info.st_mode & 0o022):
            raise OSError("unsafe file")
        with os.fdopen(fd, "rb") as stream:
            fd = -1
            raw = stream.read(max_bytes + 1)
        if len(raw) != info.st_size or len(raw) > max_bytes:
            raise OSError("file size changed")
        return raw
    except OSError as error:
        raise ValidationError(f"{label} is missing or unsafe") from error
    finally:
        if fd >= 0:
            os.close(fd)


def attempt4_source_hashes() -> dict[str, str]:
    """Bind native evidence to the reviewed guest, adapter, and fixed route sources."""
    hashes = dict(source_hashes())
    fixed_paths = {
        "scripts/check-ubuntu-desktop-feasibility.py": ROOT / "scripts/check-ubuntu-desktop-feasibility.py",
        "tests/ubuntu-desktop-feasibility/attempt-4-evidence-test.py": ROOT / "tests/ubuntu-desktop-feasibility/attempt-4-evidence-test.py",
        "../aws-personal/scripts/libfuturo-rolesanywhere.py": ROOT.parent / "aws-personal/scripts/libfuturo-rolesanywhere.py",
        "../aws-personal/scripts/libfuturo-aws": ROOT.parent / "aws-personal/scripts/libfuturo-aws",
        "../aws-personal/scripts/libfuturo-desktop-sdl-feasibility-attempt-4-readback": ATTEMPT4_READBACK_WRAPPER,
        "../aws-personal/tests/test_phase8_attempt4.py": ROOT.parent / "aws-personal/tests/test_phase8_attempt4.py",
        "../aws-personal/infra/libfuturo-desktop-sdl-feasibility.json": ROOT.parent / "aws-personal/infra/libfuturo-desktop-sdl-feasibility.json",
        "../aws-personal/infra/libfuturo-provisioner-policy.json": ROOT.parent / "aws-personal/infra/libfuturo-provisioner-policy.json",
    }
    for label, path in fixed_paths.items():
        if not path.is_file() or path.is_symlink():
            raise ValidationError(f"reviewed attempt-4 source is missing or unsafe: {label}")
        hashes[label] = sha256_file(path)
    return hashes


def attempt4_operation_fingerprint(source_sha256: dict[str, str], document_sha256: str,
                                   package_allowlist_sha256: str) -> str:
    binding = {
        "source_sha256": source_sha256,
        "document_sha256": document_sha256,
        "target_scope": "original-desktop-instance",
        "package_allowlist_sha256": package_allowlist_sha256,
        "one_shot_limit": 1,
    }
    return sha256_bytes(canonical_json(binding))


def _attempt4_operation_binding() -> tuple[str, dict[str, Any]]:
    raw = _read_small_regular_file(
        ATTEMPT4_OPERATION_REVIEW_PATH, max_bytes=64 * 1024,
        label="attempt-4 operation review",
    )
    try:
        content = raw.decode("utf-8")
    except UnicodeDecodeError as error:
        raise ValidationError("attempt-4 operation review is not UTF-8") from error
    if (content.count(ATTEMPT4_OPERATION_REVIEW_BEGIN) != 1
            or content.count(ATTEMPT4_OPERATION_REVIEW_END) != 1):
        raise ValidationError("attempt-4 operation review has no unique binding block")
    block = content.split(ATTEMPT4_OPERATION_REVIEW_BEGIN, 1)[1].split(
        ATTEMPT4_OPERATION_REVIEW_END, 1,
    )[0].strip()
    try:
        value = json.loads(block, object_pairs_hook=_unique_json_object)
    except (json.JSONDecodeError, ValueError) as error:
        raise ValidationError("attempt-4 operation review binding is invalid") from error
    if (not isinstance(value, dict) or set(value) != ATTEMPT4_OPERATION_REVIEW_FIELDS
            or value.get("schema") != ATTEMPT4_OPERATION_REVIEW_SCHEMA
            or value.get("verdict") != "pass"
            or value.get("authorization") != "recorded"
            or value.get("target_scope") != "original-desktop-instance"
            or type(value.get("one_shot_limit")) is not int
            or value["one_shot_limit"] != 1):
        raise ValidationError("attempt-4 operation review is not authorized and passing")
    for field in (
        "operation_fingerprint", "independent_review_sha256", "document_sha256",
        "package_allowlist_sha256",
    ):
        if not isinstance(value.get(field), str) or re.fullmatch(r"[0-9a-f]{64}", value[field]) is None:
            raise ValidationError(f"attempt-4 operation review {field} is invalid")
    review_raw = _read_small_regular_file(
        ATTEMPT4_REVIEW_PATH, max_bytes=64 * 1024, label="attempt-4 independent review",
    )
    try:
        review_text = review_raw.decode("utf-8")
    except UnicodeDecodeError as error:
        raise ValidationError("attempt-4 independent review is not UTF-8") from error
    review_verdict_lines = []
    for line in review_text.splitlines():
        # Strip inline Markdown delimiters only for marker detection. Preserve
        # the raw line so formatting, list/quote/heading prefixes, or extra
        # markers cannot satisfy the exact review contract.
        normalized_line = re.sub(r"[*_`~]", "", line)
        if re.search(r"\bverdict\s*:", normalized_line, re.IGNORECASE):
            review_verdict_lines.append(line)
    review_verdict_is_exact = review_verdict_lines == ["Verdict: PASS"]
    if (sha256_bytes(review_raw) != value["independent_review_sha256"]
            or not review_verdict_is_exact):
        raise ValidationError("attempt-4 independent review digest or verdict does not match")
    source = value.get("source_sha256")
    current_source = attempt4_source_hashes()
    if not isinstance(source, dict) or source != current_source:
        raise ValidationError("attempt-4 reviewed source hashes differ from the current fixed route")
    expected_document = canonical_document_digest(fixed_document())
    expected_packages = sha256_bytes(canonical_json(list(PACKAGE_ALLOWLIST)))
    if (value["document_sha256"] != expected_document
            or value["package_allowlist_sha256"] != expected_packages
            or value["operation_fingerprint"] != attempt4_operation_fingerprint(
                current_source, expected_document, expected_packages,
            )):
        raise ValidationError("attempt-4 operation fingerprint differs from its fixed source and scope")
    return sha256_bytes(raw), value


def _require_attempt4_eligible_follow_up04(records: list[dict[str, Any]]) -> None:
    """Check the immutable record's outcome, not only its validator summary."""
    if len(records) != 4:
        raise ValidationError("attempt-4 evidence requires the complete follow-up sequence through 04")
    path = _authorized_delivery_diagnostic_08_08_follow_up_paths()[3]
    raw = _read_small_regular_file(
        path, max_bytes=MAX_AUTHORIZED_DELIVERY_DIAGNOSTIC_BYTES,
        label="attempt-4 follow-up 04",
    )
    try:
        record = json.loads(raw.decode("utf-8"), object_pairs_hook=_unique_json_object)
    except (UnicodeDecodeError, json.JSONDecodeError, ValueError) as error:
        raise ValidationError("attempt-4 follow-up 04 is invalid") from error
    if not isinstance(record, dict) or record.get("outcome") != "eligible":
        raise ValidationError("attempt-4 follow-up 04 does not record an eligible outcome")


def normalize_attempt4_private_envelope(
        value: Any, operation_review: dict[str, Any], operation_review_sha256: str) -> dict[str, Any]:
    if (not isinstance(value, dict) or set(value) != ATTEMPT4_PRIVATE_FIELDS
            or value.get("contract") != ATTEMPT4_PRIVATE_SCHEMA
            or value.get("attempt_number") != 4
            or value.get("outcome") not in {"preflight_blocked", "attempt_4_sent"}):
        raise ValidationError("attempt-4 private readback contract is invalid")
    expected_doc_hash = operation_review["document_sha256"]
    if (value.get("document_name") != DOCUMENT_NAME
            or value.get("document_sha256") != expected_doc_hash
            or value.get("document_hash_type") != "Sha256"
            or value.get("readback_step_name") != "fixedDesktopSDLFeasibility"):
        raise ValidationError("attempt-4 private document identity differs from the reviewed fixed v3")
    for field in (
        "document_service_sha256", "send_document_hash_sha256", "reservation_sha256",
        "request_sha256", "diagnostic_sha256", "review_sha256", "operation_fingerprint",
        "package_allowlist_sha256",
    ):
        item = value.get(field)
        if item is not None and (not isinstance(item, str) or re.fullmatch(r"[0-9a-f]{64}", item) is None):
            raise ValidationError(f"attempt-4 private {field} is invalid")
    if (value.get("document_service_sha256") not in {None, ATTEMPT3_SERVICE_SHA256}
            or type(value.get("document_version")) is not int
            or value.get("document_version") != 3
            or (value.get("document_version") is None) != (value.get("document_service_sha256") is None)
            or value.get("target_scope") not in {"unresolved", "original-desktop-instance"}
            or (value.get("send_count") is not None
                and (type(value["send_count"]) is not int or value["send_count"] not in {0, 1}))
            or value.get("dispatch_state") not in {"not_sent", "reserved", "uncertain", "dispatched", "reconciled"}):
        raise ValidationError("attempt-4 private dispatch state is invalid")
    if (value.get("diagnostic_sha256") is None
            or value.get("review_sha256") != operation_review_sha256
            or value.get("operation_fingerprint") != operation_review["operation_fingerprint"]
            or value.get("source_sha256") != operation_review["source_sha256"]
            or value.get("package_allowlist_sha256") != operation_review["package_allowlist_sha256"]):
        raise ValidationError("attempt-4 private authorization and source bindings differ from the review")
    if value.get("readback_status") not in {
        "not_attempted", "reconciliation-failed", "reconciliation-not-found", "complete", "invalid",
    }:
        raise ValidationError("attempt-4 private readback state is invalid")
    terminal = value.get("terminal_status")
    response = value.get("response_code")
    if value["readback_status"] == "complete":
        if (terminal not in ATTEMPT4_STATUS_FIELDS
                or (response is not None and (type(response) is not int or not -1 <= response <= 2**31 - 1))):
            raise ValidationError("attempt-4 private terminal result is invalid")
    elif terminal != "not_observed" or response is not None:
        raise ValidationError("attempt-4 private result claims an unobserved terminal result")
    reservation_sha = value.get("reservation_sha256")
    request_sha = value.get("request_sha256")
    if (not isinstance(reservation_sha, str) or re.fullmatch(r"[0-9a-f]{64}", reservation_sha) is None
            or not isinstance(request_sha, str) or re.fullmatch(r"[0-9a-f]{64}", request_sha) is None):
        raise ValidationError("attempt-4 private output lacks durable reservation and request hashes")
    blocker = value.get("blocker")
    if blocker is not None and (not isinstance(blocker, str) or re.fullmatch(r"[a-z0-9_.-]{1,96}", blocker) is None):
        raise ValidationError("attempt-4 private blocker category is invalid")
    guest_value = value.get("guest_result")
    guest = None
    if guest_value is not None:
        if not isinstance(guest_value, dict) or len(canonical_json(guest_value)) > MAX_GUEST_OUTPUT_BYTES:
            raise ValidationError("attempt-4 private guest record is not bounded")
        guest = validate_guest_record(guest_value, require_pass=False)
        if (value["readback_status"] != "complete"
                or (response is not None and guest["process_exit"] != response)):
            raise ValidationError("attempt-4 guest record contradicts terminal readback")
    if value["readback_status"] == "invalid" and (
            terminal != "not_observed" or response is not None or guest is not None):
        raise ValidationError("invalid attempt-4 readback claims terminal or guest evidence")
    sent = value["send_count"] == 1
    unknown_send = value["send_count"] is None
    if sent:
        if (value["outcome"] != "attempt_4_sent"
                or value["dispatch_state"] not in {"uncertain", "dispatched", "reconciled"}
                or value["target_scope"] != "original-desktop-instance"
                or value["document_version"] != 3
                or value["document_service_sha256"] != ATTEMPT3_SERVICE_SHA256
                or value["send_document_hash_sha256"] != ATTEMPT3_SERVICE_SHA256):
            raise ValidationError("attempt-4 send lacks exact target and pinned v3 binding")
    elif unknown_send:
        if (value["dispatch_state"] != "uncertain"
                or value["readback_status"] == "complete"
                or value["terminal_status"] != "not_observed"
                or response is not None or guest is not None
                or value["send_document_hash_sha256"] is not None
                or not blocker):
            raise ValidationError("attempt-4 unknown send count is not conservatively recorded")
    elif (value["outcome"] != "preflight_blocked"
          or value["dispatch_state"] not in {"not_sent", "reserved"}
          or value["readback_status"] != "not_attempted"
          or value["terminal_status"] != "not_observed"
          or response is not None or guest is not None
          or value["send_document_hash_sha256"] is not None):
        raise ValidationError("attempt-4 zero-send result claims a dispatch or guest result")
    normalized = {**value, "guest_result": guest}
    if (type(value.get("candidate_selected")) is not bool
            or value["candidate_selected"] is not _attempt4_candidate(normalized)):
        raise ValidationError("attempt-4 private candidate decision contradicts exact evidence")
    return normalized


def _attempt4_candidate(envelope: dict[str, Any]) -> bool:
    if (envelope["outcome"] != "attempt_4_sent"
            or envelope["dispatch_state"] not in {"dispatched", "reconciled"}
            or envelope["send_count"] != 1
            or envelope["readback_status"] != "complete"
            or envelope["terminal_status"] != "Success"
            or envelope["response_code"] != 0
            or envelope["document_service_sha256"] != ATTEMPT3_SERVICE_SHA256
            or envelope["send_document_hash_sha256"] != ATTEMPT3_SERVICE_SHA256):
        return False
    guest = envelope["guest_result"]
    if not isinstance(guest, dict):
        return False
    try:
        passed = validate_guest_record(guest, require_pass=True)
    except ValidationError:
        return False
    return bool(
        passed["schema"] == GUEST_SCHEMA
        and passed["stage"] == "native" and passed["process_exit"] == 0
        and passed["cleanup"] == "pass"
        and isinstance(passed.get("session_recovery"), dict)
        and passed["session_recovery"].get("action") in {"reused", "created"}
    )


def _attempt4_evidence_record(envelope: dict[str, Any], diagnostic_sha256: str,
                              review_sha256: str, source_sha256: dict[str, str],
                              expected_doc_hash: str, wrapper_exit: int | None) -> dict[str, Any]:
    guest = envelope["guest_result"]
    candidate = _attempt4_candidate(envelope) and wrapper_exit == 0
    return {
        "schema": ATTEMPT4_EVIDENCE_SCHEMA,
        "attempt_number": 4,
        "diagnostic_sha256": diagnostic_sha256,
        "live_diagnostic_sha256": envelope["diagnostic_sha256"],
        "review_sha256": review_sha256,
        "source_sha256": source_sha256,
        "document": {
            "name": DOCUMENT_NAME,
            "version": 3 if envelope["document_version"] is not None else None,
            "proposed_sha256": expected_doc_hash,
            "service_sha256": envelope["document_service_sha256"],
            "send_sha256": envelope["send_document_hash_sha256"],
            "hash_type": "Sha256",
            "step_name": "fixedDesktopSDLFeasibility",
        },
        "target_scope": envelope["target_scope"],
        "reservation_sha256": envelope["reservation_sha256"],
        "request_sha256": envelope["request_sha256"],
        "package_allowlist_sha256": sha256_bytes(canonical_json(list(PACKAGE_ALLOWLIST))),
        "dispatch_state": envelope["dispatch_state"],
        "send_count": envelope["send_count"],
        "readback_status": envelope["readback_status"],
        "terminal_status": envelope["terminal_status"],
        "response_code": envelope["response_code"],
        "runner_process_exit": wrapper_exit,
        "guest_result": guest,
        "candidate_selected": candidate,
        "blocker": None if candidate else envelope["blocker"] or (
            "readback_wrapper_exit_nonzero" if wrapper_exit != 0
            else "native_contract_not_passed" if guest is not None
            else "readback_incomplete"
        ),
    }


def validate_attempt4_evidence_record(evidence: Any) -> dict[str, Any]:
    if (not isinstance(evidence, dict) or set(evidence) != ATTEMPT4_EVIDENCE_FIELDS
            or evidence.get("schema") != ATTEMPT4_EVIDENCE_SCHEMA
            or evidence.get("attempt_number") != 4):
        raise ValidationError("attempt-4 evidence schema is invalid")
    for field in (
        "diagnostic_sha256", "live_diagnostic_sha256", "review_sha256",
        "reservation_sha256", "request_sha256", "package_allowlist_sha256",
    ):
        if not isinstance(evidence.get(field), str) or re.fullmatch(r"[0-9a-f]{64}", evidence[field]) is None:
            raise ValidationError(f"attempt-4 evidence {field} is invalid")
    if evidence["source_sha256"] != attempt4_source_hashes():
        raise ValidationError("attempt-4 evidence source hashes are stale")
    review_sha, operation_review = _attempt4_operation_binding()
    if evidence["review_sha256"] != review_sha:
        raise ValidationError("attempt-4 evidence operation-review digest is stale")
    records = _validate_authorized_delivery_diagnostic_08_08_follow_up_sequence()
    _require_attempt4_eligible_follow_up04(records)
    diagnostic_path = _authorized_delivery_diagnostic_08_08_follow_up_paths()[3]
    if evidence["diagnostic_sha256"] != sha256_file(diagnostic_path):
        raise ValidationError("attempt-4 evidence follow-up-04 digest is stale")
    if evidence["package_allowlist_sha256"] != sha256_bytes(canonical_json(list(PACKAGE_ALLOWLIST))):
        raise ValidationError("attempt-4 package allowlist digest is invalid")
    document = evidence["document"]
    expected_doc = canonical_document_digest(fixed_document())
    if (not isinstance(document, dict)
            or set(document) != {"name", "version", "proposed_sha256", "service_sha256", "send_sha256", "hash_type", "step_name"}
            or document.get("name") != DOCUMENT_NAME
            or type(document.get("version")) is not int
            or document.get("version") != 3
            or document.get("proposed_sha256") != expected_doc
            or document.get("hash_type") != "Sha256"
            or document.get("step_name") != "fixedDesktopSDLFeasibility"):
        raise ValidationError("attempt-4 evidence document binding is invalid")
    send_count = evidence["send_count"]
    if (evidence["target_scope"] not in {"unresolved", "original-desktop-instance"}
            or evidence["dispatch_state"] not in {"not_sent", "reserved", "uncertain", "dispatched", "reconciled"}
            or evidence["readback_status"] not in {"not_attempted", "reconciliation-failed", "reconciliation-not-found", "complete", "invalid"}
            or (send_count is not None
                and (type(send_count) is not int or send_count not in {0, 1}))):
        raise ValidationError("attempt-4 evidence dispatch state is invalid")
    service_hash = document.get("service_sha256") if isinstance(document, dict) else None
    send_hash = document.get("send_sha256") if isinstance(document, dict) else None
    for item, label in ((service_hash, "service"), (send_hash, "send")):
        if item is not None and (not isinstance(item, str) or re.fullmatch(r"[0-9a-f]{64}", item) is None):
            raise ValidationError(f"attempt-4 evidence document {label} hash is invalid")
    if (service_hash not in {None, ATTEMPT3_SERVICE_SHA256}
            or send_hash not in {None, ATTEMPT3_SERVICE_SHA256}
            or (document["version"] is None) != (service_hash is None)
            or (send_hash is not None and send_hash != service_hash)):
        raise ValidationError("attempt-4 evidence service and send hashes contradict v3")
    response = evidence["response_code"]
    if response is not None and (type(response) is not int or not -1 <= response <= 2**31 - 1):
        raise ValidationError("attempt-4 evidence response code is invalid")
    terminal = evidence["terminal_status"]
    if evidence["readback_status"] == "complete":
        if terminal not in ATTEMPT4_STATUS_FIELDS:
            raise ValidationError("attempt-4 evidence terminal result is incomplete")
    elif evidence["readback_status"] == "invalid":
        if terminal != "not_observed" or response is not None:
            raise ValidationError("invalid attempt-4 readback claims a terminal result")
    elif terminal != "not_observed" or response is not None:
        raise ValidationError("attempt-4 evidence claims an unobserved terminal result")
    guest_value = evidence["guest_result"]
    guest = None
    if guest_value is not None:
        if not isinstance(guest_value, dict) or len(canonical_json(guest_value)) > MAX_GUEST_OUTPUT_BYTES:
            raise ValidationError("attempt-4 saved guest record is invalid")
        guest = validate_guest_record(guest_value, require_pass=False)
        if (evidence["readback_status"] != "complete"
                or (response is not None and guest["process_exit"] != response)):
            raise ValidationError("attempt-4 saved guest and terminal fields disagree")
    if (evidence["runner_process_exit"] is not None
            and (type(evidence["runner_process_exit"]) is not int
                 or not -255 <= evidence["runner_process_exit"] <= 255)):
        raise ValidationError("attempt-4 runner exit is invalid")
    successful = bool(
        send_count == 1
        and evidence["dispatch_state"] in {"dispatched", "reconciled"}
        and evidence["target_scope"] == "original-desktop-instance"
        and document["version"] == 3
        and document["service_sha256"] == ATTEMPT3_SERVICE_SHA256
        and document["send_sha256"] == ATTEMPT3_SERVICE_SHA256
        and evidence["readback_status"] == "complete"
        and terminal == "Success" and response == 0
        and guest is not None
        and evidence["runner_process_exit"] == 0
        and guest["schema"] == GUEST_SCHEMA
        and guest["stage"] == "native" and guest["process_exit"] == 0
        and guest["cleanup"] == "pass"
        and isinstance(guest.get("session_recovery"), dict)
        and guest["session_recovery"].get("action") in {"reused", "created"}
    )
    if evidence["candidate_selected"] is not successful:
        raise ValidationError("attempt-4 candidate decision contradicts fixed native criteria")
    blocker = evidence["blocker"]
    if blocker is not None and (not isinstance(blocker, str) or re.fullmatch(r"[a-z0-9_.-]{1,96}", blocker) is None):
        raise ValidationError("attempt-4 blocker category is invalid")
    if successful and blocker is not None:
        raise ValidationError("passing attempt-4 evidence unexpectedly has a blocker")
    if not successful and not blocker:
        raise ValidationError("blocked attempt-4 evidence lacks a safe blocker category")
    if send_count == 0 and (
            evidence["dispatch_state"] not in {"not_sent", "reserved", "uncertain"}
            or evidence["readback_status"] == "complete"
            or evidence["target_scope"] != "original-desktop-instance"
            or send_hash is not None):
        raise ValidationError("attempt-4 zero-send evidence contradicts dispatch or readback state")
    if send_count is None and (
            evidence["dispatch_state"] != "uncertain"
            or evidence["readback_status"] == "complete"
            or evidence["terminal_status"] != "not_observed"
            or evidence["response_code"] is not None or guest is not None):
        raise ValidationError("attempt-4 unknown send count is not conservatively recorded")
    if send_count == 1 and (
            evidence["target_scope"] != "original-desktop-instance"
            or document["version"] != 3
            or service_hash != ATTEMPT3_SERVICE_SHA256
            or send_hash != ATTEMPT3_SERVICE_SHA256
            or evidence["dispatch_state"] not in {"uncertain", "dispatched", "reconciled"}):
        raise ValidationError("attempt-4 sent evidence lacks the exact reviewed v3 target binding")
    if evidence["readback_status"] == "invalid" and guest is not None:
        raise ValidationError("invalid attempt-4 readback must not include guest evidence")
    return {"status": "pass" if successful else "blocked", "candidate_selected": successful}


def validate_attempt4_evidence_file(path: Path = ATTEMPT4_EVIDENCE_PATH) -> dict[str, Any]:
    if path != ATTEMPT4_EVIDENCE_PATH or path.is_symlink():
        raise ValidationError("attempt-4 evidence path is unsafe")
    raw = _read_small_regular_file(path, max_bytes=MAX_GUEST_OUTPUT_BYTES * 8, label="attempt-4 evidence")
    try:
        evidence = json.loads(raw.decode("utf-8"), object_pairs_hook=_unique_json_object)
    except (UnicodeDecodeError, json.JSONDecodeError, ValueError) as error:
        raise ValidationError("attempt-4 evidence is invalid JSON") from error
    return validate_attempt4_evidence_record(evidence)


# Attempt 5 intentionally has a separate contract and evidence destination.
# It does not append to or rewrite any part of the attempt-4 follow-up chain.
ATTEMPT5_PRIVATE_SCHEMA = "libfuturo.desktop-sdl-feasibility-attempt-5.v1"
ATTEMPT5_OPERATION_REVIEW_SCHEMA = "libfuturo.phase8.attempt-5-operation-review.v1"
ATTEMPT5_OPERATION_REVIEW_BEGIN = "<!-- phase8-attempt-5-binding:BEGIN -->"
ATTEMPT5_OPERATION_REVIEW_END = "<!-- phase8-attempt-5-binding:END -->"
ATTEMPT5_STATUS_FIELDS = ATTEMPT4_STATUS_FIELDS
ATTEMPT5_PRIVATE_FIELDS = set(ATTEMPT4_PRIVATE_FIELDS)
ATTEMPT5_EVIDENCE_FIELDS = {
    "schema", "attempt_number", "review_sha256", "source_sha256", "document",
    "target_scope", "reservation_sha256", "request_sha256", "diagnostic_sha256",
    "package_allowlist_sha256", "preserved_attempt4_public_evidence_sha256",
    "dispatch_state", "send_count", "readback_status", "terminal_status",
    "response_code", "runner_process_exit", "guest_result", "candidate_selected", "blocker",
}
ATTEMPT5_OPERATION_REVIEW_FIELDS = set(ATTEMPT4_OPERATION_REVIEW_FIELDS)
ATTEMPT5_BLOCKER_CATEGORIES = {
    "identity-not-ready", "review-or-source-drift", "source-review-mismatch",
    "attempt4-reservation-missing", "attempt4-reservation-invalid",
    "attempt4-has-send-marker", "attempt4-command-found", "attempt4-history-invalid",
    "command-history-invalid", "command-history-pagination-invalid",
    "command-history-page-limit", "command-history-window-invalid",
    "active-target-command-overlap", "prior-target-overlap", "prior-target-ambiguous",
    "attempt3-reservation-missing", "attempt3-invocation-mismatch",
    "dispatch-document-version-mismatch", "dispatch-document-service-hash-mismatch",
    "dispatch-document-changed", "dispatch-policy-mismatch", "delivery-diagnostic-stale",
    "ec2-health-blocked", "heartbeat-blocked", "reservation-already-exists",
    "reservation-invalid", "reservation-audit-invalid", "reservation-target-mismatch",
    "send-intent-already-recorded", "send-window-invalid", "send-command-failed",
    "readback-incomplete", "reconciliation-not-found", "reconciliation-ambiguous",
    "terminal-status-invalid", "attempt-5-reservation-missing", "review-missing",
    "operation-review-missing", "attempt4-history-not-clear", "attempt4-evidence-changed",
    "readback_wrapper_exit_nonzero", "native_contract_not_passed", "readback_incomplete",
    "internal-failure", "other",
}
ATTEMPT5_PRESERVED_EVIDENCE_PATHS = {
    "attempt4_result": ATTEMPT4_EVIDENCE_PATH,
    "delivery_follow_up_01": PHASE_DIR / "evidence/desktop-feasibility-delivery-diagnostic-08-08-follow-up-01.json",
    "delivery_follow_up_02": PHASE_DIR / "evidence/desktop-feasibility-delivery-diagnostic-08-08-follow-up-02.json",
    "delivery_follow_up_03": PHASE_DIR / "evidence/desktop-feasibility-delivery-diagnostic-08-08-follow-up-03.json",
    "delivery_follow_up_04": PHASE_DIR / "evidence/desktop-feasibility-delivery-diagnostic-08-08-follow-up-04.json",
}


def attempt5_source_hashes() -> dict[str, str]:
    """Return the closed, non-identifying source set reviewed for attempt 5."""
    fixed_paths = {
        "../aws-personal/scripts/libfuturo-phase8-attempt5.py": ROOT.parent / "aws-personal/scripts/libfuturo-phase8-attempt5.py",
        "../aws-personal/scripts/libfuturo-aws": ROOT.parent / "aws-personal/scripts/libfuturo-aws",
        "../aws-personal/scripts/libfuturo-rolesanywhere.py": ROOT.parent / "aws-personal/scripts/libfuturo-rolesanywhere.py",
        "../aws-personal/tests/test_phase8_attempt5.py": ROOT.parent / "aws-personal/tests/test_phase8_attempt5.py",
        "../aws-personal/infra/libfuturo-desktop-sdl-feasibility.json": ROOT.parent / "aws-personal/infra/libfuturo-desktop-sdl-feasibility.json",
        "../aws-personal/infra/libfuturo-provisioner-policy.json": ROOT.parent / "aws-personal/infra/libfuturo-provisioner-policy.json",
        "scripts/check-ubuntu-desktop-feasibility.py": ROOT / "scripts/check-ubuntu-desktop-feasibility.py",
        "tests/ubuntu-desktop-feasibility/attempt-5-evidence-test.py": ROOT / "tests/ubuntu-desktop-feasibility/attempt-5-evidence-test.py",
        "CMakeLists.txt": PROBE_DIR / "CMakeLists.txt",
        "run-guest.sh": PROBE_DIR / "run-guest.sh",
        "desktop_probe.c": PROBE_DIR / "desktop_probe.c",
        "portal-control.py": PROBE_DIR / "portal-control.py",
        "session-recovery.py": PROBE_DIR / "session-recovery.py",
        "session-unlock.py": PROBE_DIR / "session-unlock.py",
    }
    hashes: dict[str, str] = {}
    for label, path in fixed_paths.items():
        try:
            info = path.lstat()
        except OSError:
            raise ValidationError(f"reviewed attempt-5 source is missing or unsafe: {label}")
        if not stat.S_ISREG(info.st_mode) or path.is_symlink() or info.st_size > 8_000_000:
            raise ValidationError(f"reviewed attempt-5 source is missing or unsafe: {label}")
        hashes[label] = sha256_file(path)
    return hashes


def attempt5_operation_fingerprint(source_sha256: dict[str, str], document_sha256: str,
                                   package_allowlist_sha256: str) -> str:
    binding = {
        "source_sha256": source_sha256,
        "document_sha256": document_sha256,
        "target_scope": "original-desktop-instance",
        "package_allowlist_sha256": package_allowlist_sha256,
        "one_shot_limit": 1,
    }
    return sha256_bytes(canonical_json(binding))


def _reject_attempt5_private_text(text: str, *, label: str) -> None:
    """Keep account/target/credential/PII literals out of reviewed artifacts."""
    forbidden = (
        r"\barn:(?:aws|aws-us-gov|aws-cn):",
        r"\bi-[0-9a-f]{8,32}\b",
        r"\b[0-9]{12}\b",
        r"\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}\b",
        r"\b(?:aws_)?profile(?:_name)?\s*[:=]",
        r"\bprincipal(?:_arn|_id)?\s*[:=]",
        r"\b(?:secret_access_key|access_key_id|session_token|password)\s*[:=]",
    )
    if any(re.search(pattern, text, re.IGNORECASE) for pattern in forbidden):
        raise ValidationError(f"attempt-5 {label} contains private cloud or personal data")


def _attempt5_operation_binding(*, require_current_sources: bool = True) -> tuple[str, dict[str, Any]]:
    raw = _read_small_regular_file(
        ATTEMPT5_OPERATION_REVIEW_PATH, max_bytes=64 * 1024,
        label="attempt-5 operation review",
    )
    try:
        content = raw.decode("utf-8")
    except UnicodeDecodeError as error:
        raise ValidationError("attempt-5 operation review is not UTF-8") from error
    _reject_attempt5_private_text(content, label="operation review")
    if (content.count(ATTEMPT5_OPERATION_REVIEW_BEGIN) != 1
            or content.count(ATTEMPT5_OPERATION_REVIEW_END) != 1):
        raise ValidationError("attempt-5 operation review has no unique binding block")
    block = content.split(ATTEMPT5_OPERATION_REVIEW_BEGIN, 1)[1].split(
        ATTEMPT5_OPERATION_REVIEW_END, 1,
    )[0].strip()
    try:
        value = json.loads(block, object_pairs_hook=_unique_json_object)
    except (json.JSONDecodeError, ValueError) as error:
        raise ValidationError("attempt-5 operation review binding is invalid") from error
    if (not isinstance(value, dict) or set(value) != ATTEMPT5_OPERATION_REVIEW_FIELDS
            or value.get("schema") != ATTEMPT5_OPERATION_REVIEW_SCHEMA
            or value.get("verdict") != "pass"
            or value.get("authorization") != "recorded"
            or value.get("target_scope") != "original-desktop-instance"
            or type(value.get("one_shot_limit")) is not int
            or value["one_shot_limit"] != 1):
        raise ValidationError("attempt-5 operation review is not authorized and passing")
    for field in (
        "operation_fingerprint", "independent_review_sha256", "document_sha256",
        "package_allowlist_sha256",
    ):
        if not isinstance(value.get(field), str) or re.fullmatch(r"[0-9a-f]{64}", value[field]) is None:
            raise ValidationError(f"attempt-5 operation review {field} is invalid")
    review_raw = _read_small_regular_file(
        ATTEMPT5_REVIEW_PATH, max_bytes=64 * 1024, label="attempt-5 independent review",
    )
    try:
        review_text = review_raw.decode("utf-8")
    except UnicodeDecodeError as error:
        raise ValidationError("attempt-5 independent review is not UTF-8") from error
    _reject_attempt5_private_text(review_text, label="independent review")
    review_verdict_lines = []
    for line in review_text.splitlines():
        normalized_line = re.sub(r"[*_`~]", "", line)
        if re.search(r"\bverdict\s*:", normalized_line, re.IGNORECASE):
            review_verdict_lines.append(line)
    if (sha256_bytes(review_raw) != value["independent_review_sha256"]
            or review_verdict_lines != ["Verdict: PASS"]):
        raise ValidationError("attempt-5 independent review digest or verdict does not match")
    current_source = attempt5_source_hashes()
    reviewed_source = value.get("source_sha256")
    if (not isinstance(reviewed_source, dict)
            or set(reviewed_source) != set(current_source)
            or any(not isinstance(digest, str) or re.fullmatch(r"[0-9a-f]{64}", digest) is None
                   for digest in reviewed_source.values())):
        raise ValidationError("attempt-5 reviewed source map is invalid")
    if require_current_sources and reviewed_source != current_source:
        raise ValidationError("attempt-5 reviewed source hashes differ from the current fixed route")
    expected_document = value.get("document_sha256")
    if (not isinstance(expected_document, str)
            or re.fullmatch(r"[0-9a-f]{64}", expected_document) is None):
        raise ValidationError("attempt-5 reviewed document digest is invalid")
    if require_current_sources and expected_document != canonical_document_digest(fixed_document()):
        raise ValidationError("attempt-5 reviewed document differs from current source")
    expected_packages = sha256_bytes(canonical_json(list(PACKAGE_ALLOWLIST)))
    if (value["package_allowlist_sha256"] != expected_packages
            or value["operation_fingerprint"] != attempt5_operation_fingerprint(
                reviewed_source, expected_document, expected_packages,
            )):
        raise ValidationError("attempt-5 operation fingerprint differs from fixed source and scope")
    return sha256_bytes(raw), value


def _attempt5_preserved_public_evidence_snapshot() -> dict[str, str | None]:
    """Hash fixed attempt-4-era files without reading or changing their contents semantically."""
    snapshot: dict[str, str | None] = {}
    for label, path in ATTEMPT5_PRESERVED_EVIDENCE_PATHS.items():
        if not path.exists() and not path.is_symlink():
            snapshot[label] = None
            continue
        try:
            info = path.lstat()
            if (not stat.S_ISREG(info.st_mode) or path.is_symlink()
                    or info.st_uid != os.getuid() or info.st_size > 64 * 1024
                    or info.st_mode & 0o022):
                raise OSError("unsafe evidence")
            snapshot[label] = sha256_file(path)
        except OSError as error:
            raise ValidationError("preserved Phase 8 evidence is missing or unsafe") from error
    return snapshot


def _attempt5_normalize_private_envelope(
        value: Any, operation_review: dict[str, Any], operation_review_sha256: str) -> dict[str, Any]:
    if not isinstance(operation_review_sha256, str) or re.fullmatch(r"[0-9a-f]{64}", operation_review_sha256) is None:
        raise ValidationError("attempt-5 operation-review digest is invalid")
    if (not isinstance(value, dict) or set(value) != ATTEMPT5_PRIVATE_FIELDS
            or value.get("contract") != ATTEMPT5_PRIVATE_SCHEMA
            or value.get("attempt_number") != 5
            or not isinstance(value.get("outcome"), str)
            or value.get("outcome") not in {"preflight_blocked", "attempt_5_sent"}):
        raise ValidationError("attempt-5 private readback contract is invalid")
    if (value.get("document_name") != DOCUMENT_NAME
            or value.get("document_sha256") != operation_review["document_sha256"]
            or value.get("document_hash_type") != "Sha256"
            or value.get("readback_step_name") != "fixedDesktopSDLFeasibility"):
        raise ValidationError("attempt-5 private document identity differs from the reviewed fixed v3")
    for field in (
        "document_service_sha256", "send_document_hash_sha256", "reservation_sha256",
        "request_sha256", "diagnostic_sha256", "review_sha256", "operation_fingerprint",
        "package_allowlist_sha256",
    ):
        item = value.get(field)
        if item is not None and (not isinstance(item, str) or re.fullmatch(r"[0-9a-f]{64}", item) is None):
            raise ValidationError(f"attempt-5 private {field} is invalid")
    if ((value.get("document_service_sha256") is not None
         and value.get("document_service_sha256") != ATTEMPT3_SERVICE_SHA256)
            or (value.get("document_version") is not None
                and (type(value["document_version"]) is not int or value["document_version"] != 3))
            or (value.get("document_version") is None) != (value.get("document_service_sha256") is None)
            or not isinstance(value.get("target_scope"), str)
            or value.get("target_scope") not in {"unresolved", "original-desktop-instance"}
            or (value.get("send_count") is not None
                and (type(value["send_count"]) is not int or value["send_count"] not in {0, 1}))
            or not isinstance(value.get("dispatch_state"), str)
            or value.get("dispatch_state") not in {"not_sent", "reserved", "uncertain", "dispatched", "reconciled"}):
        raise ValidationError("attempt-5 private dispatch state is invalid")
    if (value.get("review_sha256") != operation_review["independent_review_sha256"]
            or value.get("operation_fingerprint") != operation_review["operation_fingerprint"]
            or value.get("source_sha256") != operation_review["source_sha256"]
            or value.get("package_allowlist_sha256") != operation_review["package_allowlist_sha256"]):
        raise ValidationError("attempt-5 private authorization and source bindings differ from review")
    if not isinstance(value.get("readback_status"), str) or value.get("readback_status") not in {
        "not_attempted", "reconciliation-failed", "reconciliation-not-found", "complete", "invalid",
    }:
        raise ValidationError("attempt-5 private readback state is invalid")
    terminal = value.get("terminal_status")
    response = value.get("response_code")
    if value["readback_status"] == "complete":
        if (not isinstance(terminal, str) or terminal not in ATTEMPT5_STATUS_FIELDS
                or (response is not None and (type(response) is not int or not -1 <= response <= 2**31 - 1))):
            raise ValidationError("attempt-5 private terminal result is invalid")
    elif terminal != "not_observed" or response is not None:
        raise ValidationError("attempt-5 private result claims an unobserved terminal result")
    reservation_sha, request_sha = value.get("reservation_sha256"), value.get("request_sha256")
    for item in (reservation_sha, request_sha):
        if item is not None and (not isinstance(item, str) or re.fullmatch(r"[0-9a-f]{64}", item) is None):
            raise ValidationError("attempt-5 private reservation or request hash is invalid")
    if (reservation_sha is None) != (request_sha is None):
        raise ValidationError("attempt-5 private reservation and request hashes are incomplete")
    blocker = value.get("blocker")
    if blocker is not None and (not isinstance(blocker, str) or blocker not in ATTEMPT5_BLOCKER_CATEGORIES):
        blocker = "other"
    guest = None
    guest_value = value.get("guest_result")
    if guest_value is not None:
        if not isinstance(guest_value, dict) or len(canonical_json(guest_value)) > MAX_GUEST_OUTPUT_BYTES:
            raise ValidationError("attempt-5 private guest record is not bounded")
        guest = validate_guest_record(guest_value, require_pass=False)
        if (value["readback_status"] != "complete"
                or (response is not None and guest["process_exit"] != response)):
            raise ValidationError("attempt-5 guest record contradicts terminal readback")
    sent = value["send_count"] == 1
    unknown_send = value["send_count"] is None
    if sent:
        if (value["outcome"] != "attempt_5_sent"
                or value["dispatch_state"] not in {"uncertain", "dispatched", "reconciled"}
                or value["target_scope"] != "original-desktop-instance"
                or value["document_service_sha256"] != ATTEMPT3_SERVICE_SHA256
                or value["send_document_hash_sha256"] != ATTEMPT3_SERVICE_SHA256):
            raise ValidationError("attempt-5 send lacks exact target and pinned v3 binding")
    elif unknown_send:
        if (value["dispatch_state"] != "uncertain"
                or reservation_sha is None
                or value["readback_status"] == "complete"
                or terminal != "not_observed" or response is not None or guest is not None
                or value["send_document_hash_sha256"] is not None or not blocker):
            raise ValidationError("attempt-5 unknown send count is not conservative")
    elif (value["outcome"] != "preflight_blocked"
          or value["dispatch_state"] not in {"not_sent", "reserved"}
          or value["readback_status"] != "not_attempted"
          or terminal != "not_observed" or response is not None or guest is not None
          or value["send_document_hash_sha256"] is not None):
        raise ValidationError("attempt-5 zero-send result claims dispatch or guest result")
    normalized = {**value, "blocker": blocker, "guest_result": guest}
    if (type(value.get("candidate_selected")) is not bool
            or value["candidate_selected"] is not _attempt5_candidate(normalized)):
        raise ValidationError("attempt-5 private candidate decision contradicts native criteria")
    return normalized


def _attempt5_candidate(envelope: dict[str, Any]) -> bool:
    if (envelope.get("outcome") != "attempt_5_sent"
            or envelope.get("dispatch_state") not in {"dispatched", "reconciled"}
            or envelope.get("send_count") != 1
            or envelope.get("target_scope") != "original-desktop-instance"
            or envelope.get("document_version") != 3
            or envelope.get("readback_status") != "complete"
            or envelope.get("terminal_status") != "Success"
            or envelope.get("response_code") != 0
            or envelope.get("document_service_sha256") != ATTEMPT3_SERVICE_SHA256
            or envelope.get("send_document_hash_sha256") != ATTEMPT3_SERVICE_SHA256):
        return False
    guest = envelope.get("guest_result")
    if not isinstance(guest, dict):
        return False
    try:
        passed = validate_guest_record(guest, require_pass=True)
    except ValidationError:
        return False
    target = passed["target"]
    session = passed["session_recovery"]
    scenarios = passed["probe"]["scenarios"]
    # The pinned probe opens the picker, cancels it, opens it again to accept,
    # and opens it a third time to exercise quit. The exact source hash in the
    # operation review binds this ordering; these pass markers plus event-loop
    # progress prove open/cancel/retry/accept/quit and callback-owned path copy.
    picker_lifecycle = all(scenarios[key] == "pass" for key in (
        "portal_cancel", "portal_accept", "portal_quit", "callback_copy", "event_loop_progress",
    ))
    return bool(
        passed["schema"] == GUEST_SCHEMA
        and passed["stage"] == "native" and passed["process_exit"] == 0
        and passed["cleanup"] == "pass"
        and target["os"] in {"Ubuntu 24.04", "Ubuntu 24.04.5"}
        and target["architecture"] == "x86_64" and target["session_type"] == "x11"
        and target["portal"] == "available" and target["video_driver"] == "x11"
        and target["audio_driver"] == "pulseaudio"
        and passed["sdl"]["version"] == "3.4.20"
        and session["action"] in {"reused", "created"}
        and session["type"] in {"console", "virtual"}
        and picker_lifecycle
        # validate_guest_record(require_pass=True) enforces shown/resize/fullscreen
        # enter/leave, exact S16/48 kHz A78 mono and DMG stereo tuples, independent
        # queries, initial pause, drain/progress, unavailable/loss degradation,
        # and cleanup. Keep this mapping explicit for future schema changes.
        and all(scenarios[key] == "pass" for key in (
            "window_shown", "window_resize", "fullscreen_enter", "fullscreen_exit",
            "a78_audio", "dmg_audio", "device_loss", "device_unavailable",
        ))
    )


def _attempt5_evidence_record(
        envelope: dict[str, Any], review_sha256: str, source_map: dict[str, str],
        expected_doc_hash: str, wrapper_exit: int | None,
        preserved_attempt4: dict[str, str | None]) -> dict[str, Any]:
    guest = envelope["guest_result"]
    candidate = _attempt5_candidate(envelope) and wrapper_exit == 0
    return {
        "schema": ATTEMPT5_EVIDENCE_SCHEMA,
        "attempt_number": 5,
        "review_sha256": review_sha256,
        "source_sha256": source_map,
        "document": {
            "name": DOCUMENT_NAME, "version": 3 if envelope["document_version"] is not None else None,
            "proposed_sha256": expected_doc_hash,
            "service_sha256": envelope["document_service_sha256"],
            "send_sha256": envelope["send_document_hash_sha256"],
            "hash_type": "Sha256", "step_name": "fixedDesktopSDLFeasibility",
        },
        "target_scope": envelope["target_scope"],
        "reservation_sha256": envelope["reservation_sha256"],
        "request_sha256": envelope["request_sha256"],
        "diagnostic_sha256": envelope["diagnostic_sha256"],
        "package_allowlist_sha256": sha256_bytes(canonical_json(list(PACKAGE_ALLOWLIST))),
        "preserved_attempt4_public_evidence_sha256": preserved_attempt4,
        "dispatch_state": envelope["dispatch_state"],
        "send_count": envelope["send_count"],
        "readback_status": envelope["readback_status"],
        "terminal_status": envelope["terminal_status"],
        "response_code": envelope["response_code"],
        "runner_process_exit": wrapper_exit,
        "guest_result": guest,
        "candidate_selected": candidate,
        "blocker": None if candidate else envelope["blocker"] or (
            "readback_wrapper_exit_nonzero" if wrapper_exit != 0
            else "native_contract_not_passed" if guest is not None
            else "readback_incomplete"
        ),
    }


def validate_attempt5_evidence_record(evidence: Any) -> dict[str, Any]:
    if (not isinstance(evidence, dict) or set(evidence) != ATTEMPT5_EVIDENCE_FIELDS
            or evidence.get("schema") != ATTEMPT5_EVIDENCE_SCHEMA
            or type(evidence.get("attempt_number")) is not int or evidence["attempt_number"] != 5):
        raise ValidationError("attempt-5 evidence schema is invalid")
    for field in ("review_sha256", "package_allowlist_sha256"):
        if not isinstance(evidence.get(field), str) or re.fullmatch(r"[0-9a-f]{64}", evidence[field]) is None:
            raise ValidationError(f"attempt-5 evidence {field} is invalid")
    for field in ("reservation_sha256", "request_sha256", "diagnostic_sha256"):
        item = evidence.get(field)
        if item is not None and (not isinstance(item, str) or re.fullmatch(r"[0-9a-f]{64}", item) is None):
            raise ValidationError(f"attempt-5 evidence {field} is invalid")
    if (evidence["reservation_sha256"] is None) != (evidence["request_sha256"] is None):
        raise ValidationError("attempt-5 reservation and request hashes are incomplete")
    review_sha, operation_review = _attempt5_operation_binding(require_current_sources=False)
    if evidence["review_sha256"] != review_sha:
        raise ValidationError("attempt-5 operation-review digest is stale")
    if evidence["source_sha256"] != operation_review["source_sha256"]:
        raise ValidationError("attempt-5 evidence source hashes differ from the reviewed send")
    if evidence["preserved_attempt4_public_evidence_sha256"] != _attempt5_preserved_public_evidence_snapshot():
        raise ValidationError("attempt-4 public evidence changed during attempt 5")
    if evidence["package_allowlist_sha256"] != sha256_bytes(canonical_json(list(PACKAGE_ALLOWLIST))):
        raise ValidationError("attempt-5 package allowlist digest is invalid")
    document = evidence["document"]
    expected_doc = operation_review["document_sha256"]
    if (not isinstance(document, dict)
            or set(document) != {"name", "version", "proposed_sha256", "service_sha256", "send_sha256", "hash_type", "step_name"}
            or document.get("name") != DOCUMENT_NAME
            or (document.get("version") is not None
                and (type(document["version"]) is not int or document["version"] != 3))
            or document.get("proposed_sha256") != expected_doc
            or document.get("hash_type") != "Sha256"
            or document.get("step_name") != "fixedDesktopSDLFeasibility"):
        raise ValidationError("attempt-5 evidence document binding is invalid")
    service_hash, send_hash = document.get("service_sha256"), document.get("send_sha256")
    if ((service_hash is not None and service_hash != ATTEMPT3_SERVICE_SHA256)
            or (send_hash is not None and send_hash != ATTEMPT3_SERVICE_SHA256)
            or (send_hash is not None and send_hash != service_hash)
            or ((document["version"] is None) != (service_hash is None))):
        raise ValidationError("attempt-5 evidence service and send hashes contradict v3")
    send_count = evidence["send_count"]
    if (not isinstance(evidence["target_scope"], str)
            or evidence["target_scope"] not in {"unresolved", "original-desktop-instance"}
            or not isinstance(evidence["dispatch_state"], str)
            or evidence["dispatch_state"] not in {"not_sent", "reserved", "uncertain", "dispatched", "reconciled"}
            or not isinstance(evidence["readback_status"], str)
            or evidence["readback_status"] not in {"not_attempted", "reconciliation-failed", "reconciliation-not-found", "complete", "invalid"}
            or (send_count is not None and (type(send_count) is not int or send_count not in {0, 1}))):
        raise ValidationError("attempt-5 evidence dispatch state is invalid")
    response = evidence["response_code"]
    if response is not None and (type(response) is not int or not -1 <= response <= 2**31 - 1):
        raise ValidationError("attempt-5 evidence response code is invalid")
    terminal = evidence["terminal_status"]
    if evidence["readback_status"] == "complete":
        if not isinstance(terminal, str) or terminal not in ATTEMPT5_STATUS_FIELDS:
            raise ValidationError("attempt-5 evidence terminal result is incomplete")
    elif terminal != "not_observed" or response is not None:
        raise ValidationError("attempt-5 evidence claims an unobserved terminal result")
    guest_value = evidence["guest_result"]
    guest = None
    if guest_value is not None:
        if not isinstance(guest_value, dict) or len(canonical_json(guest_value)) > MAX_GUEST_OUTPUT_BYTES:
            raise ValidationError("attempt-5 saved guest record is invalid")
        guest = validate_guest_record(guest_value, require_pass=False)
        if evidence["readback_status"] != "complete" or (response is not None and guest["process_exit"] != response):
            raise ValidationError("attempt-5 guest and terminal fields disagree")
    if (evidence["runner_process_exit"] is not None
            and (type(evidence["runner_process_exit"]) is not int
                 or not -255 <= evidence["runner_process_exit"] <= 255)):
        raise ValidationError("attempt-5 runner exit is invalid")
    normalized = {
        "outcome": "attempt_5_sent" if send_count == 1 else "preflight_blocked",
        "document_version": document["version"],
        "target_scope": evidence["target_scope"],
        "dispatch_state": evidence["dispatch_state"], "send_count": send_count,
        "readback_status": evidence["readback_status"], "terminal_status": terminal,
        "response_code": response, "document_service_sha256": service_hash,
        "send_document_hash_sha256": send_hash, "guest_result": guest,
    }
    successful = _attempt5_candidate(normalized) and evidence["runner_process_exit"] == 0
    if evidence["candidate_selected"] is not successful:
        raise ValidationError("attempt-5 candidate decision contradicts complete native criteria")
    blocker = evidence["blocker"]
    if blocker is not None and (not isinstance(blocker, str) or blocker not in ATTEMPT5_BLOCKER_CATEGORIES):
        raise ValidationError("attempt-5 blocker category is not allowlisted")
    if successful and blocker is not None:
        raise ValidationError("passing attempt-5 evidence unexpectedly has a blocker")
    if not successful and not blocker:
        raise ValidationError("blocked attempt-5 evidence lacks a safe blocker category")
    if send_count == 0 and (
            evidence["dispatch_state"] not in {"not_sent", "reserved", "uncertain"}
            or evidence["readback_status"] == "complete"
            or send_hash is not None
            or (evidence["dispatch_state"] == "reserved"
                and (evidence["target_scope"] != "original-desktop-instance"
                     or evidence["reservation_sha256"] is None))
            or (evidence["dispatch_state"] == "not_sent"
                and evidence["target_scope"] not in {"unresolved", "original-desktop-instance"})):
        raise ValidationError("attempt-5 zero-send evidence contradicts dispatch or readback state")
    if send_count is None and (
            evidence["dispatch_state"] != "uncertain" or evidence["readback_status"] == "complete"
            or evidence["reservation_sha256"] is None
            or terminal != "not_observed" or response is not None or guest is not None):
        raise ValidationError("attempt-5 unknown send count is not conservative")
    if send_count == 1 and (
            evidence["target_scope"] != "original-desktop-instance" or document["version"] != 3
            or service_hash != ATTEMPT3_SERVICE_SHA256 or send_hash != ATTEMPT3_SERVICE_SHA256
            or evidence["dispatch_state"] not in {"uncertain", "dispatched", "reconciled"}):
        raise ValidationError("attempt-5 sent evidence lacks the exact reviewed v3 target binding")
    return {"status": "pass" if successful else "blocked", "candidate_selected": successful}


def validate_attempt5_evidence_file(path: Path = ATTEMPT5_EVIDENCE_PATH) -> dict[str, Any]:
    if path != ATTEMPT5_EVIDENCE_PATH or path.is_symlink():
        raise ValidationError("attempt-5 evidence path is unsafe")
    raw = _read_small_regular_file(path, max_bytes=MAX_GUEST_OUTPUT_BYTES * 12, label="attempt-5 evidence")
    try:
        evidence = json.loads(raw.decode("utf-8"), object_pairs_hook=_unique_json_object)
    except (UnicodeDecodeError, json.JSONDecodeError, ValueError) as error:
        raise ValidationError("attempt-5 evidence is invalid JSON") from error
    return validate_attempt5_evidence_record(evidence)


def validate_private_ssh_native_evidence(attempt: str = "initial") -> dict[str, Any]:
    def load(path: Path) -> tuple[dict[str, Any], bytes]:
        raw = _read_small_regular_file(path, max_bytes=16384, label="private native evidence")
        try:
            item = json.loads(raw, object_pairs_hook=_unique_json_object)
        except (ValueError, UnicodeError) as error:
            raise ValidationError("invalid private native evidence JSON") from error
        if not isinstance(item, dict):
            raise ValidationError("invalid private native evidence record")
        return item, raw

    suffix, review_file = {
        "initial": ("", "08-14-NATIVE-OPERATION-REVIEW.json"),
        "retry": ("-retry", "08-14-NATIVE-RETRY-REVIEW.json"),
        "display-wait": ("-display-wait", "08-14-NATIVE-DISPLAY-WAIT-REVIEW.json"),
        "prebuilt": ("-bundle", "08-14-NATIVE-BUNDLE-REVIEW.json"),
        "handoff": ("-bundle-handoff", "08-14-NATIVE-BUNDLE-HANDOFF-REVIEW.json"),
        "desktop-bus": ("-bundle-bus", "08-14-NATIVE-BUNDLE-BUS-REVIEW.json"),
        "managed": ("-managed", "08-14-NATIVE-MANAGED-REVIEW.json"),
        "managed-runtime": ("-managed-runtime", "08-14-NATIVE-MANAGED-RUNTIME-REVIEW.json"),
        "managed-result": ("-managed-result", "08-14-NATIVE-MANAGED-RESULT-REVIEW.json"),
        "managed-capture": ("-managed-capture", "08-14-NATIVE-MANAGED-CAPTURE-REVIEW.json"),
        "managed-resize": ("-managed-resize", "08-14-NATIVE-MANAGED-RESIZE-REVIEW.json"),
        "managed-portal": ("-managed-portal", "08-14-NATIVE-MANAGED-PORTAL-REVIEW.json"),
        "managed-picker": ("-managed-picker", "08-14-NATIVE-MANAGED-PICKER-REVIEW.json"),
        "managed-accept": ("-managed-accept", "08-14-NATIVE-MANAGED-ACCEPT-REVIEW.json"),
        "managed-accept-retry": ("-managed-accept-retry", "08-14-NATIVE-MANAGED-ACCEPT-RETRY-REVIEW.json"),
        "managed-transport": ("-managed-transport", "08-14-NATIVE-MANAGED-TRANSPORT-REVIEW.json"),
        "managed-audio": ("-managed-audio", "08-14-NATIVE-MANAGED-AUDIO-REVIEW.json"),
        "managed-quit": ("-managed-quit", "08-14-NATIVE-MANAGED-QUIT-REVIEW.json"),
    }[attempt]
    record, _ = load(PHASE_DIR / f"evidence/desktop-feasibility-private-ssh-14{suffix}.json")
    review, review_bytes = load(PHASE_DIR / review_file)
    if attempt == "display-wait":
        _, prior_bytes = load(PHASE_DIR / "evidence/desktop-feasibility-private-ssh-14-retry.json")
        if review.get("display_wait_prior_sha256") != hashlib.sha256(prior_bytes).hexdigest():
            raise ValidationError("display-wait result is not bound to the verified prior operation")
    preflight, _ = load(PHASE_DIR / f"evidence/phase8-private-ssh-preflight-native-14{suffix}.json")
    if attempt in {"handoff", "desktop-bus"}:
        predecessor_suffix = {"handoff": "", "desktop-bus": "-handoff"}[attempt]
        _, prior_bytes = load(PHASE_DIR / f"evidence/desktop-feasibility-private-ssh-14-bundle{predecessor_suffix}.json")
        if review.get("handoff_prior_sha256") != hashlib.sha256(prior_bytes).hexdigest():
            raise ValidationError("handoff result is not bound to the verified prior operation")
    managed = attempt in {"managed", "managed-runtime", "managed-result", "managed-capture",
                          "managed-resize", "managed-portal", "managed-picker", "managed-accept",
                          "managed-accept-retry", "managed-transport", "managed-audio", "managed-quit"}
    prebuilt = managed or attempt in {"prebuilt", "handoff", "desktop-bus"}
    branch = ("prebuilt_probe_with_dcv_display_identity" if prebuilt
              else "close_idle_console_create_virtual")
    if managed:
        branch = "prebuilt_probe_on_managed_gdm_console"
        _, readiness = load(PHASE_DIR / "evidence/phase8-managed-gdm-readiness.json")
        if review.get("managed_readiness_sha256") != hashlib.sha256(readiness).hexdigest():
            raise ValidationError("managed run is not bound to its original desktop readiness")
    if attempt in {"managed-runtime", "managed-result", "managed-capture", "managed-resize",
                   "managed-portal", "managed-picker", "managed-accept", "managed-accept-retry",
                   "managed-transport", "managed-audio", "managed-quit"}:
        prior_suffix = {"managed-runtime": "", "managed-result": "-runtime",
                        "managed-capture": "-result", "managed-resize": "-capture",
                        "managed-portal": "-resize", "managed-picker": "-portal",
                        "managed-accept": "-picker", "managed-accept-retry": "-accept",
                        "managed-transport": "-accept-retry", "managed-audio": "-transport",
                        "managed-quit": "-audio"}[attempt]
        _, predecessor = load(PHASE_DIR / f"evidence/desktop-feasibility-private-ssh-14-managed{prior_suffix}.json")
        if review.get("managed_prior_sha256") != hashlib.sha256(predecessor).hexdigest():
            raise ValidationError("managed runtime result is not bound to the prior probe")
    if attempt == "managed-portal":
        _, diagnosis = load(PHASE_DIR / "evidence/phase8-managed-portal-diagnosis.json")
        if review.get("portal_diagnosis_sha256") != hashlib.sha256(diagnosis).hexdigest():
            raise ValidationError("managed portal result is not bound to the build diagnosis")
    if attempt == "managed-picker":
        _, after = load(PHASE_DIR / "evidence/phase8-managed-picker-post-run.json")
        if review.get("picker_post_run_sha256") != hashlib.sha256(after).hexdigest():
            raise ValidationError("managed picker result is not bound to the prior cleanup observation")
    if attempt == "managed-audio":
        _, diagnosis = load(PHASE_DIR / "evidence/phase8-managed-audio-diagnosis.json")
        if review.get("audio_diagnosis_sha256") != hashlib.sha256(diagnosis).hexdigest():
            raise ValidationError("managed audio result is not bound to the prior routing diagnosis")
    if attempt == "managed-quit":
        _, audio = load(PHASE_DIR / "evidence/phase8-native-audio-hotplug.json")
        if review.get("audio_hotplug_sha256") != hashlib.sha256(audio).hexdigest():
            raise ValidationError("managed picker quit result is not bound to the audio hotplug diagnosis")
    if (record.get("schema") != "libfuturo.phase8.private-native-operation.v1"
            or record.get("review_sha256") != hashlib.sha256(review_bytes).hexdigest()
            or review.get("schema") != "libfuturo.phase8.private-native-review.v1"
            or review.get("branch") != branch):
        raise ValidationError("private native evidence is not bound to its operation review")
    result = record.get("result")
    candidate_selected = record.get("candidate_selected")
    if not isinstance(candidate_selected, bool):
        raise ValidationError("private native decision has invalid type")
    if result is None:
        if candidate_selected or record.get("blocker") in {None, "none"}:
            raise ValidationError("private native result is missing")
        return {"candidate_selected": False, "blocker": record["blocker"], "console": "unknown"}
    expected_preflight = {
        "schema": "libfuturo.phase8.private-ssh-preflight.v1",
        "observed_at": preflight.get("observed_at"),
        "status": "ready", "blocker": "none", "target_scope": "original_bound_instance",
        "ec2_health": "both_checks_ok", "ssm_heartbeat": "online_fresh",
        "agent_version": "minimum_met", "credential_source": "rolesanywhere",
    }
    _utc_timestamp(preflight.get("observed_at"), "native target preflight")
    if (not isinstance(result, dict) or preflight != expected_preflight
            or result.get("schema") != "libfuturo.phase8.private-native-guest.v1"
            or result.get("console") not in {"verified", "unverified", "unknown"}
            or not isinstance(result.get("blocker"), str)):
        raise ValidationError("private native result lacks the required target or console evidence")
    guest = result.get("guest")
    if guest is not None:
        validate_guest_record(guest, require_pass=candidate_selected)
    if prebuilt and guest is not None:
        if (guest["package_setup"]["state"] != "not_run"
                or guest["package_setup"]["installed_count"] != 0):
            raise ValidationError("prebuilt qualification unexpectedly reports guest package mutation")
        if guest["stage"] == "native" and guest["sdl"]["binary_sha256"] != review.get("runtime_binary_sha256"):
            raise ValidationError("prebuilt result reports a different executable")
    expected_session = ({"action": "reused", "type": "console", "xdcv": "not_required"}
                        if managed else {"action": "created", "type": "virtual", "xdcv": "present"})
    proven = (
        record.get("blocker") == "none" and result["blocker"] == "none"
        and result.get("runner_exit") == 0 and result["console"] == "verified"
        and guest is not None and guest["process_exit"] == 0
        and guest["stage"] == "native" and guest["target"]["session_type"] == "x11"
        and guest.get("session_recovery") == expected_session
    )
    if candidate_selected != proven:
        raise ValidationError("private native candidate decision contradicts the saved result")
    return {
        "candidate_selected": candidate_selected,
        "blocker": ((guest or {}).get("blocker")
                    or (((guest or {}).get("probe") or {}).get("failure_stage") if not candidate_selected else None)
                    or ("console_restore_unverified" if result["console"] == "unverified" else None)
                    or result["blocker"]),
        "console": result["console"],
    }


def validate_private_session_readiness_record(value: Any) -> dict[str, Any]:
    keys = {
        "schema", "observed_at", "status", "blocker", "dcv_inventory",
        "dcv_session_count", "dcv_console_count", "dcv_virtual_count",
        "dcv_owner_state", "connected_clients", "active_graphical_sessions",
        "x11_session", "desktop_lock_state", "display_match", "xdcv",
        "candidate_branch",
    }
    if (not isinstance(value, dict) or set(value) != keys
            or value.get("schema") != PRIVATE_SESSION_READINESS_SCHEMA):
        raise ValidationError("private session-readiness schema mismatch")
    _utc_timestamp(value.get("observed_at"), "private session-readiness timestamp")
    counts = ("dcv_session_count", "dcv_console_count", "dcv_virtual_count",
              "active_graphical_sessions")
    if any(type(value.get(key)) is not int or not 0 <= value[key] <= 512 for key in counts):
        raise ValidationError("private session-readiness count invalid")
    enums = {
        "status": {"ready", "blocked"},
        "blocker": {
            "none", "dcv_inventory_invalid", "dcv_inventory_timeout",
            "dcv_inventory_too_large", "dcv_inventory_unavailable",
            "dcv_client_connected", "dcv_session_ambiguous", "dcv_session_not_accepted",
            "desktop_session_ambiguous", "desktop_session_lock_state_unknown",
            "desktop_session_missing", "desktop_session_not_accepted",
            "session_control_output_too_large", "session_control_unavailable",
            "session_gate_unavailable", "virtual_session_support_unavailable",
            "virtual_session_support_unknown", "readiness_failed",
            "machine_identity_unavailable", "credential_process_mismatch",
            "static_credentials_not_disabled", "target_binding_unavailable",
            "target_binding_invalid", "target_readback_mismatch", "ec2_health_unavailable",
            "ec2_health_blocked", "ssm_heartbeat_unavailable", "ssm_heartbeat_not_online",
            "ssm_heartbeat_stale", "ssm_agent_version_blocked",
            "instance_network_readback_invalid", "ssh_tool_unavailable",
            "ephemeral_key_failed", "eic_push_failed", "ssh_transport_failed",
            "host_key_changed", "diagnosis_output_invalid", "diagnosis_failed",
            "policy_reconciliation_required",
        },
        "dcv_inventory": {"valid", "empty", "invalid", "unavailable", "unknown"},
        "dcv_owner_state": {"none", "ubuntu_only", "other", "mixed", "unknown"},
        "connected_clients": {"none", "present", "unknown"},
        "x11_session": {"active", "absent", "ambiguous", "unsupported", "unknown"},
        "desktop_lock_state": {"locked", "unlocked", "unknown"},
        "display_match": {"yes", "no", "not_applicable", "unknown"},
        "xdcv": {"present", "missing", "not_required", "unknown"},
        "candidate_branch": {
            "reuse_existing", "create_virtual", "close_idle_console_create_virtual", "stop",
        },
    }
    if any(value.get(key) not in accepted for key, accepted in enums.items()):
        raise ValidationError("private session-readiness enum invalid")
    if ((value["status"] == "ready") != (value["blocker"] == "none")
            or (value["status"] == "ready") == (value["candidate_branch"] == "stop")):
        raise ValidationError("private session-readiness decision inconsistent")
    if value["dcv_session_count"] != value["dcv_console_count"] + value["dcv_virtual_count"]:
        raise ValidationError("private session-readiness DCV counts inconsistent")
    if (value["dcv_inventory"] == "empty" and value["dcv_session_count"] != 0
            or value["dcv_inventory"] == "valid" and value["dcv_session_count"] == 0):
        raise ValidationError("private session-readiness inventory inconsistent")
    if value["status"] == "ready":
        if (value["dcv_inventory"] not in {"valid", "empty"}
                or value["connected_clients"] != "none"
                or value["xdcv"] not in {"present", "not_required"}):
            raise ValidationError("private session-readiness readiness claim unsupported")
        if value["candidate_branch"] == "reuse_existing":
            if (value["dcv_session_count"] != 1 or value["dcv_owner_state"] != "ubuntu_only"
                    or value["active_graphical_sessions"] != 1
                    or value["x11_session"] != "active"
                    or value["desktop_lock_state"] not in {"locked", "unlocked"}
                    or value["display_match"] != "yes"
                    or (value["dcv_virtual_count"] == 1 and value["xdcv"] != "present")
                    or (value["dcv_console_count"] == 1 and value["xdcv"] != "not_required")):
                raise ValidationError("private session-readiness reuse branch inconsistent")
        elif value["candidate_branch"] == "create_virtual":
            if (value["dcv_session_count"] != 0 or value["dcv_owner_state"] != "none"
                    or value["active_graphical_sessions"] != 0
                    or value["x11_session"] != "absent"
                    or value["desktop_lock_state"] != "unknown"
                    or value["display_match"] != "not_applicable"
                    or value["xdcv"] != "present"):
                raise ValidationError("private session-readiness create branch inconsistent")
        elif value["candidate_branch"] == "close_idle_console_create_virtual":
            if (value["dcv_session_count"] != 1 or value["dcv_console_count"] != 1
                    or value["dcv_virtual_count"] != 0
                    or value["dcv_owner_state"] != "ubuntu_only"
                    or value["active_graphical_sessions"] != 0
                    or value["x11_session"] != "absent"
                    or value["desktop_lock_state"] != "unknown"
                    or value["display_match"] != "not_applicable"
                    or value["xdcv"] != "present"):
                raise ValidationError("private session-readiness close branch inconsistent")
    return value


def validate_private_session_readiness_evidence(
    path: Path = PRIVATE_SESSION_READINESS_PATH,
) -> dict[str, Any]:
    if (path not in {PRIVATE_SESSION_READINESS_PATH,
                     PRIVATE_SESSION_READINESS_FOLLOWUP_02_PATH,
                     PRIVATE_SESSION_READINESS_FOLLOWUP_03_PATH,
                     PRIVATE_SESSION_READINESS_AFTER_XDCV_INSTALL_PATH} or path.is_symlink()):
        raise ValidationError("private session-readiness evidence path is unsafe")
    raw = _read_small_regular_file(path, max_bytes=16 * 1024,
                                  label="private session-readiness evidence")
    try:
        value = json.loads(raw.decode("utf-8"), object_pairs_hook=_unique_json_object)
    except (UnicodeDecodeError, json.JSONDecodeError, ValueError) as error:
        raise ValidationError("private session-readiness evidence is invalid JSON") from error
    return validate_private_session_readiness_record(value)


def validate_private_dcv_inventory_diagnostic_record(value: Any) -> dict[str, Any]:
    keys = {"schema", "observed_at", "status", "blocker", "detail", "session_count"}
    if (not isinstance(value, dict) or set(value) != keys
            or value.get("schema") != PRIVATE_DCV_INVENTORY_DIAGNOSTIC_SCHEMA):
        raise ValidationError("private DCV diagnostic schema mismatch")
    _utc_timestamp(value.get("observed_at"), "private DCV diagnostic timestamp")
    blockers = {
        "none", "dcv_inventory_invalid", "dcv_inventory_unavailable",
        "dcv_inventory_timeout", "dcv_inventory_too_large",
        "session_control_unavailable", "diagnosis_failed",
        "policy_reconciliation_required", "machine_identity_unavailable",
        "credential_process_mismatch", "static_credentials_not_disabled",
        "target_binding_unavailable", "target_binding_invalid", "target_readback_mismatch",
        "ec2_health_unavailable", "ec2_health_blocked", "ssm_heartbeat_unavailable",
        "ssm_heartbeat_not_online", "ssm_heartbeat_stale", "ssm_agent_version_blocked",
        "instance_network_readback_invalid", "ssh_tool_unavailable", "ephemeral_key_failed",
        "eic_push_failed", "ssh_transport_failed", "host_key_changed",
        "diagnosis_output_invalid",
    }
    details = {
        "none", "unknown", "timeout", "list_command_failed", "list_output_too_large",
        "list_line_invalid", "list_line_blank", "list_prefix_spacing", "list_command_banner",
        "list_json_text", "list_prefix_variant", "list_session_id_quoted",
        "list_session_id_shape_invalid", "list_field_spacing", "list_owner_field_missing",
        "list_owner_spacing", "list_type_field_missing", "list_session_type_invalid",
        "list_name_field_missing", "list_name_terminator_invalid", "list_name_quote_variant",
        "list_name_too_long", "list_line_format_variant", "duplicate_session_id",
        "describe_command_failed",
        "describe_output_too_large", "describe_json_invalid", "describe_fields_invalid",
        "display_type_invalid", "display_format_invalid", "authority_type_invalid",
    }
    if (value.get("status") not in {"valid", "blocked"}
            or value.get("blocker") not in blockers or value.get("detail") not in details
            or type(value.get("session_count")) is not int
            or not 0 <= value["session_count"] <= 512):
        raise ValidationError("private DCV diagnostic field invalid")
    if value["status"] == "valid":
        if value["blocker"] != "none" or value["detail"] != "none":
            raise ValidationError("private DCV diagnostic valid result inconsistent")
    elif value["blocker"] == "none" or value["detail"] == "none" or value["session_count"] != 0:
        raise ValidationError("private DCV diagnostic blocked result inconsistent")
    return value


def validate_private_dcv_inventory_diagnostic_evidence(
    path: Path = PRIVATE_DCV_INVENTORY_DIAGNOSTIC_PATH,
) -> dict[str, Any]:
    if path not in {PRIVATE_DCV_INVENTORY_DIAGNOSTIC_PATH,
                    PRIVATE_DCV_INVENTORY_DIAGNOSTIC_02_PATH,
                    PRIVATE_DCV_INVENTORY_DIAGNOSTIC_03_PATH,
                    PRIVATE_DCV_INVENTORY_DIAGNOSTIC_04_PATH} or path.is_symlink():
        raise ValidationError("private DCV diagnostic evidence path is unsafe")
    raw = _read_small_regular_file(path, max_bytes=16 * 1024,
                                  label="private DCV diagnostic evidence")
    try:
        value = json.loads(raw.decode("utf-8"), object_pairs_hook=_unique_json_object)
    except (UnicodeDecodeError, json.JSONDecodeError, ValueError) as error:
        raise ValidationError("private DCV diagnostic evidence is invalid JSON") from error
    return validate_private_dcv_inventory_diagnostic_record(value)


def validate_private_xdcv_diagnostic_record(value: Any) -> dict[str, Any]:
    keys = {"schema", "observed_at", "package_query", "xdcv_executable"}
    if (not isinstance(value, dict) or set(value) != keys
            or value.get("schema") != PRIVATE_XDCV_DIAGNOSTIC_SCHEMA):
        raise ValidationError("private Xdcv diagnostic schema mismatch")
    _utc_timestamp(value.get("observed_at"), "private Xdcv diagnostic timestamp")
    if (value.get("package_query") not in {
            "installed", "not_installed", "no_record", "unavailable", "unexpected", "unknown",
        }
            or value.get("xdcv_executable") not in {"present", "missing", "unknown"}):
        raise ValidationError("private Xdcv diagnostic enum invalid")
    return value


def validate_private_xdcv_diagnostic_evidence(
    path: Path = PRIVATE_XDCV_DIAGNOSTIC_FOLLOWUP_01_PATH,
) -> dict[str, Any]:
    if path != PRIVATE_XDCV_DIAGNOSTIC_FOLLOWUP_01_PATH or path.is_symlink():
        raise ValidationError("private Xdcv diagnostic evidence path is unsafe")
    raw = _read_small_regular_file(path, max_bytes=16 * 1024,
                                  label="private Xdcv diagnostic evidence")
    try:
        value = json.loads(raw.decode("utf-8"), object_pairs_hook=_unique_json_object)
    except (UnicodeDecodeError, json.JSONDecodeError, ValueError) as error:
        raise ValidationError("private Xdcv diagnostic evidence is invalid JSON") from error
    return validate_private_xdcv_diagnostic_record(value)


def validate_private_xdcv_install_record(value: Any) -> dict[str, Any]:
    base_keys = {
        "schema", "observed_at", "status", "blocker", "mutation",
        "server_version", "package_version", "archive_sha256", "deb_sha256",
        "apt_plan", "xdcv_executable", "xorg_unchanged", "divert_unchanged",
        "services_unchanged", "package_delta",
    }
    if not isinstance(value, dict):
        raise ValidationError("private Xdcv install schema mismatch")
    schema = value.get("schema")
    if schema == PRIVATE_XDCV_INSTALL_SCHEMA_V1:
        if set(value) != base_keys:
            raise ValidationError("private Xdcv install schema mismatch")
        apt_failure_class = "not_applicable"
    elif schema == PRIVATE_XDCV_INSTALL_SCHEMA:
        if set(value) != base_keys | {"apt_failure_class"}:
            raise ValidationError("private Xdcv install schema mismatch")
        apt_failure_class = value.get("apt_failure_class")
        if not isinstance(apt_failure_class, str) or apt_failure_class not in {
            "not_applicable", "none", "lock_busy", "network_unavailable",
            "dependency_unavailable", "dpkg_failed", "archive_error",
            "output_too_large", "unknown",
        }:
            raise ValidationError("private Xdcv apt failure enum invalid")
    else:
        raise ValidationError("private Xdcv install schema mismatch")
    _utc_timestamp(value.get("observed_at"), "private Xdcv install timestamp")
    blockers = {
        "none", "ubuntu_version_unsupported", "architecture_unsupported",
        "dcv_server_not_installed", "dcv_server_version_invalid", "command_timeout",
        "command_unavailable", "command_output_invalid", "package_state_unavailable",
        "package_state_invalid", "xdcv_package_version_mismatch", "xdcv_executable_missing",
        "xorg_diversion_state_unavailable", "service_state_unavailable",
        "vendor_download_invalid", "vendor_download_too_large", "vendor_download_failed",
        "vendor_checksum_invalid", "vendor_checksum_mismatch", "vendor_archive_invalid",
        "xdcv_package_missing_or_ambiguous", "xdcv_package_size_invalid",
        "xdcv_package_identity_invalid", "xdcv_package_control_invalid",
        "xdcv_package_maintainer_scripts_present", "xdcv_package_payload_invalid",
        "xdcv_package_payload_forbidden", "apt_simulation_failed",
        "apt_plan_not_package_only", "apt_install_failed", "package_delta_unexpected",
        "guest_invariant_changed", "xdcv_install_verification_failed", "install_failed",
        "package_hooks_unverified",
        "target_binding_unavailable", "credential_process_mismatch",
        "static_credentials_not_disabled", "target_binding_invalid", "target_binding_mismatch",
        "target_readback_mismatch", "ec2_health_unavailable", "ec2_health_blocked",
        "ssm_heartbeat_unavailable", "ssm_heartbeat_not_online", "ssm_heartbeat_stale",
        "ssm_agent_version_blocked", "instance_network_readback_invalid",
        "ssh_tool_unavailable", "ephemeral_key_failed", "eic_push_failed",
        "ssh_transport_failed", "host_key_changed", "diagnosis_output_invalid",
        "diagnosis_failed", "diagnostic_already_attempted",
    }
    enums = {
        "status": {"installed", "already_installed", "blocked"},
        "blocker": blockers,
        "mutation": {"none", "not_started", "started", "completed", "unknown"},
        "apt_plan": {"only_nice_xdcv", "not_needed", "unknown"},
        "xdcv_executable": {"present", "missing", "unknown"},
        "xorg_unchanged": {"yes", "no", "not_checked", "unknown"},
        "divert_unchanged": {"yes", "no", "not_checked", "unknown"},
        "services_unchanged": {"yes", "no", "not_checked", "unknown"},
        "package_delta": {"only_nice_xdcv", "none", "not_checked", "unexpected", "unknown"},
    }
    if any(value.get(key) not in allowed for key, allowed in enums.items()):
        raise ValidationError("private Xdcv install enum invalid")
    for key, pattern in (
        ("server_version", r"(?:[0-9]{4}\.[0-9]+\.[0-9]+-1)?"),
        ("package_version", r"(?:[0-9]{4}\.[0-9]+\.[0-9]+-[0-9]+)?"),
        ("archive_sha256", r"(?:[0-9a-f]{64})?"),
        ("deb_sha256", r"(?:[0-9a-f]{64})?"),
    ):
        if not isinstance(value.get(key), str) or re.fullmatch(pattern, value[key]) is None:
            raise ValidationError("private Xdcv install value invalid")
    if value["server_version"] and value["package_version"]:
        server_stream = re.match(r"^([0-9]{4}\.[0-9]+)\.[0-9]+-1$", value["server_version"])
        package_stream = re.match(r"^([0-9]{4}\.[0-9]+)\.[0-9]+-[0-9]+$", value["package_version"])
        if server_stream is None or package_stream is None or server_stream.group(1) != package_stream.group(1):
            raise ValidationError("private Xdcv install release mismatch")
    if value["status"] == "installed":
        if (value["blocker"] != "none" or value["mutation"] != "completed"
                or value["apt_plan"] != "only_nice_xdcv" or value["xdcv_executable"] != "present"
                or value["xorg_unchanged"] != "yes" or value["divert_unchanged"] != "yes"
                or value["services_unchanged"] != "yes" or value["package_delta"] != "only_nice_xdcv"
                or not value["server_version"] or not value["package_version"]
                or not value["archive_sha256"] or not value["deb_sha256"]):
            raise ValidationError("private Xdcv install success claim inconsistent")
        if schema == PRIVATE_XDCV_INSTALL_SCHEMA and apt_failure_class != "none":
            raise ValidationError("private Xdcv install apt result inconsistent")
    elif value["status"] == "already_installed":
        if (value["blocker"] != "none" or value["mutation"] != "none"
                or value["apt_plan"] != "not_needed" or value["xdcv_executable"] != "present"
                or value["xorg_unchanged"] != "not_checked"
                or value["divert_unchanged"] != "not_checked"
                or value["services_unchanged"] != "not_checked"
                or value["package_delta"] != "not_checked"
                or not value["server_version"] or not value["package_version"]):
            raise ValidationError("private Xdcv existing-package claim inconsistent")
        if schema == PRIVATE_XDCV_INSTALL_SCHEMA and apt_failure_class != "not_applicable":
            raise ValidationError("private Xdcv existing-package apt result inconsistent")
    elif value["blocker"] == "none":
        raise ValidationError("private Xdcv blocked result lacks blocker")
    elif schema == PRIVATE_XDCV_INSTALL_SCHEMA:
        if value["blocker"] in {"apt_simulation_failed", "apt_install_failed"}:
            if apt_failure_class not in {
                "lock_busy", "network_unavailable", "dependency_unavailable",
                "dpkg_failed", "archive_error", "output_too_large", "unknown",
            }:
                raise ValidationError("private Xdcv blocked apt result lacks failure class")
            expected_mutation = (
                "unknown" if value["blocker"] == "apt_install_failed" else "not_started"
            )
            if value["mutation"] != expected_mutation:
                raise ValidationError("private Xdcv apt mutation state is inconsistent")
        elif apt_failure_class not in {"not_applicable", "none", "unknown"}:
            raise ValidationError("private Xdcv non-apt blocker has apt result")
    return value


def validate_private_xdcv_install_evidence(
    path: Path = PRIVATE_XDCV_INSTALL_FOLLOWUP_01_PATH,
) -> dict[str, Any]:
    if path != PRIVATE_XDCV_INSTALL_FOLLOWUP_01_PATH or path.is_symlink():
        raise ValidationError("private Xdcv install evidence path is unsafe")
    raw = _read_small_regular_file(path, max_bytes=16 * 1024,
                                  label="private Xdcv install evidence")
    try:
        value = json.loads(raw.decode("utf-8"), object_pairs_hook=_unique_json_object)
    except (UnicodeDecodeError, json.JSONDecodeError, ValueError) as error:
        raise ValidationError("private Xdcv install evidence is invalid JSON") from error
    return validate_private_xdcv_install_record(value)


def _write_attempt5_evidence(evidence: dict[str, Any]) -> None:
    path = ATTEMPT5_EVIDENCE_PATH
    if path != PHASE_DIR / "evidence/desktop-feasibility-attempt-5.json" or path.is_symlink():
        raise ValidationError("attempt-5 evidence destination is unsafe")
    path.parent.mkdir(parents=True, exist_ok=True)
    fd = -1
    temporary: Path | None = None
    try:
        fd, name = tempfile.mkstemp(prefix=f".{path.name}.", suffix=".tmp", dir=path.parent)
        temporary = Path(name)
        os.fchmod(fd, 0o600)
        with os.fdopen(fd, "wb") as stream:
            fd = -1
            stream.write(canonical_json(evidence) + b"\n")
            stream.flush()
            os.fsync(stream.fileno())
        # Hard-link publication is exclusive: an existing one-shot result is
        # never overwritten, even if another process races the initial check.
        os.link(temporary, path)
        temporary.unlink()
        directory_fd = os.open(path.parent, os.O_RDONLY)
        try:
            os.fsync(directory_fd)
        finally:
            os.close(directory_fd)
    except FileExistsError as error:
        raise ValidationError("attempt-5 evidence already exists; its one-shot result is immutable") from error
    except OSError as error:
        raise ValidationError("attempt-5 evidence could not be safely published") from error
    finally:
        if fd >= 0:
            os.close(fd)
        if temporary is not None:
            try:
                temporary.unlink()
            except FileNotFoundError:
                pass


def run_native_attempt_5_readback() -> dict[str, Any]:
    """Call only the fixed attempt-5 readback wrapper and publish a sanitized record."""
    if ATTEMPT5_EVIDENCE_PATH.exists() or ATTEMPT5_EVIDENCE_PATH.is_symlink():
        raise ValidationError("attempt-5 evidence already exists; its one-shot opportunity is consumed")
    run_preflight()
    verify_historical_attempt_records()
    preserved_attempt4 = _attempt5_preserved_public_evidence_snapshot()
    review_digest, operation_review = _attempt5_operation_binding()
    expected_doc_hash = canonical_document_digest(fixed_document())
    source_map = attempt5_source_hashes()
    wrapper = ATTEMPT5_PRIVATE_WRAPPER
    if (not wrapper.is_absolute() or not wrapper.is_file() or wrapper.is_symlink()
            or not os.access(wrapper, os.X_OK)):
        raise ValidationError("the fixed attempt-5 readback wrapper is missing or unsafe")
    try:
        wrapper_source = wrapper.read_text(encoding="utf-8")
    except (OSError, UnicodeError) as error:
        raise ValidationError("the fixed attempt-5 readback wrapper is unreadable") from error
    if "desktop-sdl-feasibility-attempt-5-readback" not in wrapper_source:
        raise ValidationError("the fixed AWS wrapper does not expose the attempt-5 readback-only selector")
    environment = os.environ.copy()
    environment[REPLACEMENT_EXPECTED_HASH_ENV] = expected_doc_hash
    process = subprocess.Popen(
        [str(wrapper), "desktop-sdl-feasibility-attempt-5-readback"], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
        env=environment, start_new_session=True,
    )
    try:
        stdout, _stderr = process.communicate(timeout=1120)
    except subprocess.TimeoutExpired as error:
        try:
            os.killpg(process.pid, signal.SIGTERM)
        except ProcessLookupError:
            pass
        try:
            process.communicate(timeout=5)
        except subprocess.TimeoutExpired:
            try:
                os.killpg(process.pid, signal.SIGKILL)
            except ProcessLookupError:
                pass
            process.communicate()
        raise ValidationError("attempt-5 fixed readback timed out; no second send was attempted") from error
    if len(stdout) > 16384:
        raise ValidationError("attempt-5 readback output exceeded the fixed limit")
    try:
        lines = [line for line in stdout.decode("utf-8").splitlines() if line.strip()]
        if len(lines) != 1:
            raise ValueError("readback must be exactly one JSON record")
        private_value = json.loads(lines[0], object_pairs_hook=_unique_json_object)
        envelope = _attempt5_normalize_private_envelope(private_value, operation_review, review_digest)
    except (UnicodeDecodeError, json.JSONDecodeError, ValueError, ValidationError) as error:
        raise ValidationError("attempt-5 fixed readback did not return a valid bounded envelope") from error
    if _attempt5_preserved_public_evidence_snapshot() != preserved_attempt4:
        raise ValidationError("attempt-4 public evidence changed during attempt 5")
    evidence = _attempt5_evidence_record(
        envelope, review_digest, source_map, expected_doc_hash, process.returncode, preserved_attempt4,
    )
    validate_attempt5_evidence_record(evidence)
    _write_attempt5_evidence(evidence)
    if _attempt5_preserved_public_evidence_snapshot() != preserved_attempt4:
        raise ValidationError("attempt-4 public evidence changed during attempt-5 evidence publication")
    return validate_attempt5_evidence_file()


def run_native_attempt_4_readback() -> dict[str, Any]:
    """Capture one fixed private readback; this function cannot dispatch or reserve."""
    if ATTEMPT4_EVIDENCE_PATH.exists() or ATTEMPT4_EVIDENCE_PATH.is_symlink():
        raise ValidationError("attempt-4 evidence already exists; the one-shot opportunity is consumed")
    run_preflight()
    verify_historical_attempt_records()
    validate_attempt3_evidence_file()
    followups = _validate_authorized_delivery_diagnostic_08_08_follow_up_sequence()
    _require_attempt4_eligible_follow_up04(followups)
    diagnostic_path = _authorized_delivery_diagnostic_08_08_follow_up_paths()[3]
    diagnostic_digest = sha256_file(diagnostic_path)
    review_digest, operation_review = _attempt4_operation_binding()
    expected_doc_hash = canonical_document_digest(fixed_document())
    source_map = attempt4_source_hashes()
    wrapper = ATTEMPT4_READBACK_WRAPPER
    if (not wrapper.is_absolute() or not wrapper.is_file() or wrapper.is_symlink()
            or not os.access(wrapper, os.X_OK)):
        raise ValidationError("the fixed attempt-4 readback wrapper is missing or unsafe")
    try:
        wrapper_source = wrapper.read_text(encoding="utf-8")
    except (OSError, UnicodeError) as error:
        raise ValidationError("the fixed attempt-4 readback wrapper is unreadable") from error
    if "--desktop-sdl-feasibility-attempt-4-readback" not in wrapper_source:
        raise ValidationError("the fixed attempt-4 wrapper does not select readback-only mode")
    environment = os.environ.copy()
    environment[REPLACEMENT_EXPECTED_HASH_ENV] = expected_doc_hash
    process = subprocess.Popen(
        [str(wrapper)], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
        env=environment, start_new_session=True,
    )
    try:
        stdout, _stderr = process.communicate(timeout=1120)
    except subprocess.TimeoutExpired as error:
        try:
            os.killpg(process.pid, signal.SIGTERM)
        except ProcessLookupError:
            pass
        try:
            process.communicate(timeout=5)
        except subprocess.TimeoutExpired:
            try:
                os.killpg(process.pid, signal.SIGKILL)
            except ProcessLookupError:
                pass
            process.communicate()
        raise ValidationError("attempt-4 fixed readback timed out; no second send was attempted") from error
    if len(stdout) > 16384:
        raise ValidationError("attempt-4 readback output exceeded the fixed limit")
    try:
        lines = [line for line in stdout.decode("utf-8").splitlines() if line.strip()]
        if len(lines) != 1:
            raise ValueError("readback must be exactly one JSON record")
        envelope_value = json.loads(lines[0], object_pairs_hook=_unique_json_object)
        envelope = normalize_attempt4_private_envelope(
            envelope_value, operation_review, review_digest,
        )
    except (UnicodeDecodeError, json.JSONDecodeError, ValueError, ValidationError) as error:
        raise ValidationError("attempt-4 fixed readback did not return a valid bounded envelope") from error
    evidence = _attempt4_evidence_record(
        envelope, diagnostic_digest, review_digest, source_map, expected_doc_hash,
        process.returncode,
    )
    validate_attempt4_evidence_record(evidence)
    _write_evidence(evidence, ATTEMPT4_EVIDENCE_PATH)
    return validate_attempt4_evidence_file()


def _diagnostic_object(name: str, value: Any, keys: set[str]) -> dict[str, Any]:
    if type(value) is not dict or set(value) != keys:
        raise ValidationError(f"delivery diagnostic {name} fields are invalid")
    return value


def _nullable_string(value: Any, field: str) -> str | None:
    if value is not None and type(value) is not str:
        raise ValidationError(f"delivery diagnostic {field} is invalid")
    return value


def _utc_timestamp(value: Any, field: str) -> datetime:
    if type(value) is not str or not re.fullmatch(
        r"\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d{1,6})?Z", value,
    ):
        raise ValidationError(f"delivery diagnostic {field} is invalid")
    try:
        parsed = datetime.fromisoformat(value[:-1] + "+00:00")
    except ValueError as error:
        raise ValidationError(f"delivery diagnostic {field} is invalid") from error
    if parsed.tzinfo != timezone.utc:
        raise ValidationError(f"delivery diagnostic {field} is invalid")
    return parsed


def _pinned_attempt3_delivery_facts() -> dict[str, Any]:
    """Bind the new snapshot to the immutable v3 command result it diagnoses."""
    result = validate_attempt3_evidence_file()
    if result != {"status": "blocked", "candidate_selected": False}:
        raise ValidationError("delivery diagnostic attempt-3 record is not the pinned blocked result")
    if sha256_file(ATTEMPT3_EVIDENCE_PATH) != DELIVERY_DIAGNOSTIC_SHA256:
        raise ValidationError("delivery diagnostic attempt-3 record differs from its pinned digest")
    try:
        evidence = json.loads(
            ATTEMPT3_EVIDENCE_PATH.read_text(encoding="utf-8"), object_pairs_hook=_unique_json_object,
        )
        envelope = evidence["private_envelope"]
        if (evidence["schema"] != ATTEMPT3_EVIDENCE_SCHEMA
                or evidence["attempt_number"] != 3
                or evidence["send_count"] != 1
                or evidence["candidate_selected"] is not False
                or envelope["document_name"] != DOCUMENT_NAME
                or envelope["document_version"] != 3
                or envelope["document_hash_type"] != "Sha256"
                or envelope["document_service_sha256"] != ATTEMPT3_SERVICE_SHA256
                or envelope["readback_step_name"] != "fixedDesktopSDLFeasibility"
                or envelope["target_scope"] != "original-desktop-instance"
                or envelope["dispatch_state"] != "dispatched"
                or envelope["readback_status"] != "complete"
                or envelope["terminal_status"] != "Failed"
                or envelope["guest_response_code"] != -1
                or envelope["guest_result"] is not None
                or envelope["send_count"] != 1):
            raise ValueError("attempt-3 binding")
    except (OSError, KeyError, TypeError, json.JSONDecodeError, ValueError) as error:
        raise ValidationError("delivery diagnostic attempt-3 binding is invalid") from error
    return {
        "status": envelope["terminal_status"],
        "response_code": envelope["guest_response_code"],
        "guest_result": envelope["guest_result"],
    }


def parse_console_marker_buffer(
    buffer: str | bytes,
    *,
    buffer_observed_at: str | None,
    freshness_proven: bool,
) -> dict[str, Any]:
    """Retain at most one exact, sanitized bootstrap marker from a bounded buffer."""
    if type(freshness_proven) is not bool:
        raise ValidationError("console marker freshness flag is invalid")
    observed = None
    if buffer_observed_at is not None:
        _utc_timestamp(buffer_observed_at, "console.buffer_observed_at")
        observed = buffer_observed_at

    try:
        if type(buffer) is bytes:
            if len(buffer) > MAX_CONSOLE_MARKER_BUFFER_BYTES:
                raise ValueError("console marker buffer too large")
            text = buffer.decode("utf-8", errors="strict")
        elif type(buffer) is str:
            encoded = buffer.encode("utf-8", errors="strict")
            if len(encoded) > MAX_CONSOLE_MARKER_BUFFER_BYTES:
                raise ValueError("console marker buffer too large")
            text = buffer
        else:
            raise ValueError("console marker buffer is not text")
    except (UnicodeError, ValueError):
        return {"state": "inconclusive", "buffer_observed_at": observed, "marker": None}

    marker_lines: list[str] = []
    malformed_marker = False
    for line in text.splitlines():
        if line.startswith("LIBFUTURO_BOOTSTRAP"):
            marker_lines.append(line)
            if not line.startswith("LIBFUTURO_BOOTSTRAP "):
                malformed_marker = True

    marker: dict[str, Any] | None = None
    if len(marker_lines) == 1 and not malformed_marker:
        line = marker_lines[0]
        match = re.fullmatch(
            r"LIBFUTURO_BOOTSTRAP phase=(apt_update|dcv_install) state=(start|ok|failed)(?: exit=(0|[1-9][0-9]{0,2}))?"
            r"|LIBFUTURO_BOOTSTRAP phase=(desktop_ready) state=(ready)",
            line,
        )
        if match is not None:
            if match.group(1) is not None:
                phase, state, exit_text = match.group(1), match.group(2), match.group(3)
                exit_code = int(exit_text) if exit_text is not None else None
                valid = (
                    (state == "start" and exit_code is None)
                    or (state == "ok" and exit_code == 0)
                    or (state == "failed" and exit_code is not None and 1 <= exit_code <= 255)
                )
                if valid:
                    marker = {"phase": phase, "state": state, "exit": exit_code}
            else:
                marker = {"phase": match.group(4), "state": match.group(5), "exit": None}

    state = "verified" if marker is not None and freshness_proven and observed is not None else "inconclusive"
    return {"state": state, "buffer_observed_at": observed, "marker": marker}


def _delivery_diagnostic_blocker(
    observed_at: datetime,
    invocation: dict[str, Any],
    ec2: dict[str, Any],
    heartbeat: dict[str, Any],
    pinned_attempt3: dict[str, Any],
) -> str | None:
    if invocation["state"] != "verified":
        return f"invocation.{invocation['state']}"
    if invocation["status"] != pinned_attempt3["status"]:
        return "invocation.status_mismatch"
    if invocation["response_code"] != pinned_attempt3["response_code"]:
        return "invocation.response_code_mismatch"
    if pinned_attempt3["guest_result"] is not None:
        return "invocation.guest_result_mismatch"
    details = invocation["status_details"]
    if details not in SSM_STATUS_DETAILS:
        return "invocation.status_details_missing"
    if details not in SSM_NON_EXECUTION_TERMINAL_DETAILS:
        return "invocation.status_details_conflict"

    if ec2["state"] != "verified":
        return f"ec2.{ec2['state']}"
    if ec2["lifecycle"] != "running":
        return "ec2.not_running"
    if ec2["system_status"] != "ok":
        return "ec2.system_status"
    if ec2["instance_status"] != "ok":
        return "ec2.instance_status"

    if heartbeat["state"] != "verified":
        return f"heartbeat.{heartbeat['state']}"
    if heartbeat["ping_status"] != "Online":
        return "heartbeat.not_online"
    ping_at = _utc_timestamp(heartbeat["last_ping_at"], "heartbeat.last_ping_at")
    age = observed_at - ping_at
    if age < timedelta(0):
        return "heartbeat.future"
    if age > timedelta(seconds=300):
        return "heartbeat.stale"
    return None


def validate_delivery_diagnostic_record(value: Any) -> dict[str, Any]:
    """Validate fixed observation fields and derive eligibility from their values."""
    keys = {
        "schema", "observed_at", "attempt_3_evidence_sha256", "invocation", "ec2", "heartbeat",
        "console", "outcome", "blocker", "send_count", "candidate_selected",
    }
    record = _diagnostic_object("record", value, keys)
    if record["schema"] != DELIVERY_DIAGNOSTIC_SCHEMA:
        raise ValidationError("delivery diagnostic schema is unsupported")
    observed_at = _utc_timestamp(record["observed_at"], "observed_at")
    if record["attempt_3_evidence_sha256"] != DELIVERY_DIAGNOSTIC_SHA256:
        raise ValidationError("delivery diagnostic attempt-3 identity is invalid")
    pinned_attempt3 = _pinned_attempt3_delivery_facts()

    invocation = _diagnostic_object(
        "invocation", record["invocation"], {"state", "status", "status_details", "response_code"},
    )
    ec2 = _diagnostic_object(
        "ec2", record["ec2"], {"state", "lifecycle", "system_status", "instance_status"},
    )
    heartbeat = _diagnostic_object(
        "heartbeat", record["heartbeat"], {"state", "ping_status", "last_ping_at"},
    )
    console = _diagnostic_object(
        "console", record["console"], {"state", "buffer_observed_at", "marker"},
    )
    for name, observation in (("invocation", invocation), ("ec2", ec2), ("heartbeat", heartbeat)):
        if type(observation["state"]) is not str or observation["state"] not in OBSERVATION_STATES:
            raise ValidationError(f"delivery diagnostic {name}.state is invalid")

    for field in ("status", "status_details"):
        invocation[field] = _nullable_string(invocation[field], f"invocation.{field}")
    if invocation["status_details"] is not None and invocation["status_details"] not in SSM_STATUS_DETAILS:
        raise ValidationError("delivery diagnostic invocation.status_details is invalid")
    if invocation["response_code"] is not None and type(invocation["response_code"]) is not int:
        raise ValidationError("delivery diagnostic invocation.response_code is invalid")
    for field in ("lifecycle", "system_status", "instance_status"):
        ec2[field] = _nullable_string(ec2[field], f"ec2.{field}")
    heartbeat["ping_status"] = _nullable_string(heartbeat["ping_status"], "heartbeat.ping_status")
    heartbeat["last_ping_at"] = _nullable_string(heartbeat["last_ping_at"], "heartbeat.last_ping_at")
    if heartbeat["last_ping_at"] is not None:
        ping_at = _utc_timestamp(heartbeat["last_ping_at"], "heartbeat.last_ping_at")
        if ping_at > observed_at:
            raise ValidationError("delivery diagnostic heartbeat.last_ping_at is in the future")
    console_states = {"not_observed", "unavailable", "denied", "not_permitted", "inconclusive", "verified"}
    if type(console["state"]) is not str or console["state"] not in console_states:
        raise ValidationError("delivery diagnostic console.state is invalid")
    console_at = _nullable_string(console["buffer_observed_at"], "console.buffer_observed_at")
    console_marker = console["marker"]
    if console_at is not None:
        _utc_timestamp(console_at, "console.buffer_observed_at")
    if console_marker is not None:
        console_marker = _diagnostic_object(
            "console.marker", console_marker, {"phase", "state", "exit"},
        )
        phase = console_marker["phase"]
        marker_state = console_marker["state"]
        exit_code = console_marker["exit"]
        if type(phase) is not str or phase not in CONSOLE_PHASES or type(marker_state) is not str:
            raise ValidationError("delivery diagnostic console.marker is invalid")
        if phase in {"apt_update", "dcv_install"}:
            valid_marker = (
                (marker_state == "start" and exit_code is None)
                or (marker_state == "ok" and type(exit_code) is int and exit_code == 0)
                or (marker_state == "failed" and type(exit_code) is int and 1 <= exit_code <= 255)
            )
        else:
            valid_marker = marker_state == "ready" and exit_code is None
        if not valid_marker:
            raise ValidationError("delivery diagnostic console.marker is invalid")
    if console["state"] in {"not_observed", "unavailable", "denied", "not_permitted"}:
        if console_at is not None or console_marker is not None:
            raise ValidationError("delivery diagnostic console fields contradict its state")
    elif console["state"] == "verified":
        if console_at is None or console_marker is None:
            raise ValidationError("verified console marker is incomplete")
    elif console["state"] == "inconclusive":
        pass

    if type(record["send_count"]) is not int or record["send_count"] != 0:
        raise ValidationError("delivery diagnostic cannot claim a send")
    if record["candidate_selected"] is not False:
        raise ValidationError("delivery diagnostic cannot select a candidate")
    if type(record["outcome"]) is not str or record["outcome"] not in {"eligible", "blocked"}:
        raise ValidationError("delivery diagnostic outcome is invalid")
    blocker = _delivery_diagnostic_blocker(observed_at, invocation, ec2, heartbeat, pinned_attempt3)
    outcome = "blocked" if blocker is not None else "eligible"
    if record["outcome"] != outcome or record["blocker"] != blocker:
        raise ValidationError("delivery diagnostic outcome contradicts observed fields")
    return {
        "status": outcome,
        "blocker": blocker,
        "send_count": 0,
        "candidate_selected": False,
    }


def _authorized_delivery_diagnostic_blocker(
    observed_at: datetime,
    invocation: dict[str, Any],
    ec2: dict[str, Any],
    heartbeat: dict[str, Any],
    pinned_attempt3: dict[str, Any],
) -> str | None:
    """Derive the read-only eligibility gate without retaining service text."""
    if invocation["state"] != "verified":
        return f"invocation.{invocation['state']}"
    if invocation["status"] != pinned_attempt3["status"]:
        return "invocation.status_mismatch"
    if invocation["response_code"] != pinned_attempt3["response_code"]:
        return "invocation.response_code_mismatch"
    if pinned_attempt3["guest_result"] is not None:
        return "invocation.guest_result_mismatch"
    details = invocation["status_details"]
    if details is None:
        return "invocation.status_details_missing"
    if details not in SSM_NON_EXECUTION_TERMINAL_DETAILS:
        return "invocation.status_details_conflict"

    if ec2["state"] != "verified":
        return f"ec2.{ec2['state']}"
    if ec2["lifecycle"] != "running":
        return "ec2.not_running"
    if ec2["system_status"] != "ok":
        return "ec2.system_status"
    if ec2["instance_status"] != "ok":
        return "ec2.instance_status"

    if heartbeat["state"] != "verified":
        return f"heartbeat.{heartbeat['state']}"
    if heartbeat["ping_status"] != "Online":
        return "heartbeat.not_online"
    if heartbeat["last_ping_at"] is None:
        return "heartbeat.last_ping_missing"
    ping_at = _utc_timestamp(heartbeat["last_ping_at"], "heartbeat.last_ping_at")
    age = observed_at - ping_at
    if age < timedelta(0):
        return "heartbeat.future"
    if age > timedelta(seconds=300):
        return "heartbeat.stale"
    return None


def _validate_authorized_delivery_observation(value: Any) -> dict[str, Any]:
    """Validate the private adapter's exact sanitized stdout envelope.

    D8-01/D8-02 bind the read to attempt 3 and require invocation, EC2, and
    heartbeat gates. D8-04 keeps any later send separately authorized. D8-06
    authorizes only the read route; this schema accepts no console data,
    identifiers, raw output, or request controls.
    """
    keys = {
        "schema", "observed_at", "invocation", "ec2", "heartbeat",
    }
    record = _diagnostic_object("authorized read observation", value, keys)
    if record["schema"] != AUTHORIZED_DELIVERY_DIAGNOSTIC_SCHEMA:
        raise ValidationError("authorized delivery diagnostic schema is unsupported")
    observed_at = _utc_timestamp(record["observed_at"], "authorized observed_at")
    pinned_attempt3 = _pinned_attempt3_delivery_facts()

    invocation = _diagnostic_object(
        "authorized invocation", record["invocation"],
        {"state", "status", "status_details", "response_code"},
    )
    ec2 = _diagnostic_object(
        "authorized EC2", record["ec2"],
        {"state", "lifecycle", "system_status", "instance_status"},
    )
    heartbeat = _diagnostic_object(
        "authorized heartbeat", record["heartbeat"],
        {"state", "ping_status", "last_ping_at"},
    )
    for name, observation in (("invocation", invocation), ("ec2", ec2), ("heartbeat", heartbeat)):
        if type(observation["state"]) is not str or observation["state"] not in OBSERVATION_STATES:
            raise ValidationError(f"authorized delivery diagnostic {name}.state is invalid")

    invocation["status"] = _nullable_string(invocation["status"], "authorized invocation.status")
    if invocation["status"] is not None and invocation["status"] not in SSM_INVOCATION_STATUSES:
        raise ValidationError("authorized delivery diagnostic invocation.status is invalid")
    invocation["status_details"] = _nullable_string(
        invocation["status_details"], "authorized invocation.status_details",
    )
    if invocation["status_details"] is not None and invocation["status_details"] not in SSM_STATUS_DETAILS:
        raise ValidationError("authorized delivery diagnostic invocation.status_details is invalid")
    if invocation["response_code"] is not None and (
        type(invocation["response_code"]) is not int
        or invocation["response_code"] < -1
        or invocation["response_code"] > 2**31 - 1
    ):
        raise ValidationError("authorized delivery diagnostic invocation.response_code is invalid")

    lifecycle_states = {"pending", "running", "shutting-down", "terminated", "stopping", "stopped"}
    health_states = {"ok", "impaired", "insufficient-data", "initializing", "not-applicable"}
    for field in ("lifecycle", "system_status", "instance_status"):
        ec2[field] = _nullable_string(ec2[field], f"authorized ec2.{field}")
    if ec2["lifecycle"] is not None and ec2["lifecycle"] not in lifecycle_states:
        raise ValidationError("authorized delivery diagnostic ec2.lifecycle is invalid")
    for field in ("system_status", "instance_status"):
        if ec2[field] is not None and ec2[field] not in health_states:
            raise ValidationError(f"authorized delivery diagnostic ec2.{field} is invalid")

    heartbeat["ping_status"] = _nullable_string(
        heartbeat["ping_status"], "authorized heartbeat.ping_status",
    )
    if heartbeat["ping_status"] is not None and heartbeat["ping_status"] not in {
        "Online", "ConnectionLost", "Inactive",
    }:
        raise ValidationError("authorized delivery diagnostic heartbeat.ping_status is invalid")
    heartbeat["last_ping_at"] = _nullable_string(
        heartbeat["last_ping_at"], "authorized heartbeat.last_ping_at",
    )
    if heartbeat["last_ping_at"] is not None:
        ping_at = _utc_timestamp(heartbeat["last_ping_at"], "authorized heartbeat.last_ping_at")
        if ping_at > observed_at:
            raise ValidationError("authorized delivery diagnostic heartbeat.last_ping_at is in the future")

    blocker = _authorized_delivery_diagnostic_blocker(
        observed_at, invocation, ec2, heartbeat, pinned_attempt3,
    )
    outcome = "blocked" if blocker is not None else "eligible"
    return {
        "status": outcome,
        "blocker": blocker,
        "send_count": 0,
        "candidate_selected": False,
    }


def _verify_preserved_delivery_diagnostic() -> None:
    """Ensure 08-05 remains the exact historical record before using this route."""
    path = DELIVERY_DIAGNOSTIC_PATH
    fd = -1
    try:
        fd = os.open(path, os.O_RDONLY | getattr(os, "O_NOFOLLOW", 0))
        info = os.fstat(fd)
        if (not stat.S_ISREG(info.st_mode) or info.st_size < 1
                or info.st_size > MAX_DELIVERY_DIAGNOSTIC_BYTES
                or stat.S_IMODE(info.st_mode) != 0o600 or info.st_uid != os.getuid()):
            raise OSError("unsafe historical delivery diagnostic")
        with os.fdopen(fd, "rb") as stream:
            fd = -1
            payload = stream.read(MAX_DELIVERY_DIAGNOSTIC_BYTES + 1)
        if (len(payload) != info.st_size or len(payload) > MAX_DELIVERY_DIAGNOSTIC_BYTES
                or sha256_bytes(payload) != PRIOR_DELIVERY_DIAGNOSTIC_SHA256):
            raise OSError("historical delivery diagnostic changed")
    except OSError as error:
        raise ValidationError("historical delivery diagnostic is missing, changed, or unsafe") from error
    finally:
        if fd >= 0:
            os.close(fd)


def validate_authorized_delivery_diagnostic_record(value: Any) -> dict[str, Any]:
    """Validate the recorded envelope and its locally pinned attempt-3 link."""
    keys = {
        "schema", "observed_at", "attempt_3_evidence_sha256", "invocation", "ec2",
        "heartbeat", "outcome", "blocker", "send_count", "candidate_selected",
    }
    record = _diagnostic_object("authorized delivery record", value, keys)
    if record["attempt_3_evidence_sha256"] != DELIVERY_DIAGNOSTIC_SHA256:
        raise ValidationError("authorized delivery diagnostic attempt-3 identity is invalid")
    observation = {
        key: item for key, item in record.items()
        if key not in {
            "attempt_3_evidence_sha256", "outcome", "blocker", "send_count", "candidate_selected",
        }
    }
    result = _validate_authorized_delivery_observation(observation)
    if (record["outcome"] != result["status"] or record["blocker"] != result["blocker"]
            or type(record["send_count"]) is not int or record["send_count"] != 0
            or record["candidate_selected"] is not False):
        raise ValidationError("authorized delivery diagnostic outcome or zero-send state is invalid")
    _verify_preserved_delivery_diagnostic()
    return result


def _load_authorized_delivery_diagnostic_input() -> dict[str, Any]:
    payload = sys.stdin.buffer.read(MAX_AUTHORIZED_DELIVERY_DIAGNOSTIC_BYTES + 1)
    if len(payload) > MAX_AUTHORIZED_DELIVERY_DIAGNOSTIC_BYTES:
        raise ValidationError("authorized delivery diagnostic input exceeds the size limit")
    try:
        value = json.loads(payload.decode("utf-8"), object_pairs_hook=_unique_json_object)
    except (UnicodeDecodeError, json.JSONDecodeError, ValueError) as error:
        raise ValidationError("authorized delivery diagnostic input is invalid") from error
    if type(value) is not dict:
        raise ValidationError("authorized delivery diagnostic input is invalid")
    return value


def _write_authorized_delivery_diagnostic(
    value: dict[str, Any],
    path: Path = AUTHORIZED_DELIVERY_DIAGNOSTIC_PATH,
) -> None:
    validate_authorized_delivery_diagnostic_record(value)
    if path.exists() or path.is_symlink():
        raise ValidationError("authorized delivery diagnostic evidence already exists")
    for directory in (path.parent, *path.parent.parents):
        if ROOT == directory or ROOT in directory.parents:
            if directory.is_symlink() or (directory.exists() and not directory.is_dir()):
                raise ValidationError("authorized delivery diagnostic evidence directory is unsafe")
        if directory == ROOT:
            break
    path.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
    if path.is_symlink() or path.exists():
        raise ValidationError("authorized delivery diagnostic evidence already exists")
    fd = -1
    temporary: Path | None = None
    try:
        fd, name = tempfile.mkstemp(prefix=f".{path.name}.", suffix=".tmp", dir=path.parent)
        temporary = Path(name)
        os.fchmod(fd, 0o600)
        with os.fdopen(fd, "wb") as stream:
            fd = -1
            stream.write(canonical_json(value) + b"\n")
            stream.flush()
            os.fsync(stream.fileno())
        os.link(temporary, path)
        temporary.unlink()
        directory_fd = os.open(path.parent, os.O_RDONLY)
        try:
            os.fsync(directory_fd)
        finally:
            os.close(directory_fd)
    finally:
        if fd >= 0:
            os.close(fd)
        if temporary is not None:
            try:
                temporary.unlink()
            except FileNotFoundError:
                pass


def record_authorized_delivery_diagnostic_evidence(
    path: Path = AUTHORIZED_DELIVERY_DIAGNOSTIC_PATH,
) -> dict[str, Any]:
    observation = _load_authorized_delivery_diagnostic_input()
    result = _validate_authorized_delivery_observation(observation)
    # The adapter never receives or needs a checkout path or evidence digest.
    # Bind its sanitized fields to the immutable local attempt-3 evidence here.
    record = dict(observation)
    record["attempt_3_evidence_sha256"] = DELIVERY_DIAGNOSTIC_SHA256
    record["outcome"] = result["status"]
    record["blocker"] = result["blocker"]
    record["send_count"] = 0
    record["candidate_selected"] = False
    _write_authorized_delivery_diagnostic(record, path)
    return result


def validate_authorized_delivery_diagnostic_evidence_file(
    path: Path = AUTHORIZED_DELIVERY_DIAGNOSTIC_PATH,
) -> dict[str, Any]:
    if path.is_symlink():
        raise ValidationError("authorized delivery diagnostic evidence is missing or unsafe")
    fd = -1
    try:
        fd = os.open(path, os.O_RDONLY | getattr(os, "O_NOFOLLOW", 0))
        info = os.fstat(fd)
        if (not stat.S_ISREG(info.st_mode) or info.st_size < 1
                or info.st_size > MAX_AUTHORIZED_DELIVERY_DIAGNOSTIC_BYTES
                or stat.S_IMODE(info.st_mode) != 0o600 or info.st_uid != os.getuid()):
            raise OSError("unsafe authorized delivery diagnostic")
        with os.fdopen(fd, "rb") as stream:
            fd = -1
            payload = stream.read(MAX_AUTHORIZED_DELIVERY_DIAGNOSTIC_BYTES + 1)
        if len(payload) != info.st_size or len(payload) > MAX_AUTHORIZED_DELIVERY_DIAGNOSTIC_BYTES:
            raise OSError("authorized delivery diagnostic file size changed")
        value = json.loads(payload.decode("utf-8"), object_pairs_hook=_unique_json_object)
    except (OSError, UnicodeDecodeError, json.JSONDecodeError, ValueError) as error:
        raise ValidationError("authorized delivery diagnostic evidence is unreadable or unsafe") from error
    finally:
        if fd >= 0:
            os.close(fd)
    return validate_authorized_delivery_diagnostic_record(value)


def _authorized_delivery_diagnostic_08_08_follow_up_paths() -> tuple[Path, ...]:
    return tuple(
        AUTHORIZED_DELIVERY_DIAGNOSTIC_08_08_PATH.with_name(
            f"{AUTHORIZED_DELIVERY_DIAGNOSTIC_08_08_FOLLOW_UP_PREFIX}{index:02}.json"
        )
        for index in range(1, AUTHORIZED_DELIVERY_DIAGNOSTIC_08_08_FOLLOW_UP_LIMIT + 1)
    )


def _validate_authorized_delivery_diagnostic_08_08_directory_chain(path: Path) -> None:
    directory = path.parent
    if not directory.is_absolute():
        raise ValidationError("08-08 evidence path is not absolute")
    try:
        directory.relative_to(ROOT)
    except ValueError as error:
        raise ValidationError("08-08 evidence path escapes the checkout") from error
    current = directory
    while current != ROOT:
        if ROOT not in current.parents:
            raise ValidationError("08-08 evidence path escapes the checkout")
        if current.is_symlink() or (current.exists() and not current.is_dir()):
            raise ValidationError("08-08 evidence directory is unsafe")
        current = current.parent


def _validate_authorized_delivery_diagnostic_08_08_follow_up_sequence() -> list[dict[str, Any]]:
    directory = AUTHORIZED_DELIVERY_DIAGNOSTIC_08_08_PATH.parent
    _validate_authorized_delivery_diagnostic_08_08_directory_chain(
        AUTHORIZED_DELIVERY_DIAGNOSTIC_08_08_PATH,
    )
    paths = _authorized_delivery_diagnostic_08_08_follow_up_paths()
    expected_names = {path.name for path in paths}
    if directory.exists():
        for candidate in directory.glob(f"{AUTHORIZED_DELIVERY_DIAGNOSTIC_08_08_FOLLOW_UP_PREFIX}*.json"):
            if candidate.name not in expected_names:
                raise ValidationError("08-08 follow-up evidence sequence has an unexpected path")
    records: list[dict[str, Any]] = []
    gap = False
    for path in paths:
        present = path.exists() or path.is_symlink()
        if path.is_symlink():
            raise ValidationError("08-08 follow-up evidence path is unsafe")
        if not present:
            gap = True
            continue
        if gap:
            raise ValidationError("08-08 follow-up evidence sequence has a gap")
        records.append(validate_authorized_delivery_diagnostic_evidence_file(path))
    return records


def validate_authorized_delivery_diagnostic_08_08_evidence_file() -> dict[str, Any]:
    _validate_authorized_delivery_diagnostic_08_08_directory_chain(
        AUTHORIZED_DELIVERY_DIAGNOSTIC_08_08_PATH,
    )
    return validate_authorized_delivery_diagnostic_evidence_file(
        AUTHORIZED_DELIVERY_DIAGNOSTIC_08_08_PATH,
    )


def record_authorized_delivery_diagnostic_08_08_evidence() -> dict[str, Any]:
    return record_authorized_delivery_diagnostic_evidence(
        AUTHORIZED_DELIVERY_DIAGNOSTIC_08_08_PATH,
    )


def record_authorized_delivery_diagnostic_08_08_follow_up_evidence() -> dict[str, Any]:
    validate_authorized_delivery_diagnostic_08_08_evidence_file()
    records = _validate_authorized_delivery_diagnostic_08_08_follow_up_sequence()
    if len(records) >= AUTHORIZED_DELIVERY_DIAGNOSTIC_08_08_FOLLOW_UP_LIMIT:
        raise ValidationError("08-08 follow-up evidence sequence is exhausted")
    path = _authorized_delivery_diagnostic_08_08_follow_up_paths()[len(records)]
    if path.exists() or path.is_symlink():
        raise ValidationError("08-08 follow-up evidence path already exists")
    return record_authorized_delivery_diagnostic_evidence(path)


def validate_authorized_delivery_diagnostic_08_08_follow_ups() -> dict[str, Any]:
    records = _validate_authorized_delivery_diagnostic_08_08_follow_up_sequence()
    latest = records[-1] if records else None
    return {
        "status": "pass",
        "count": len(records),
        "latest_status": latest["status"] if latest is not None else None,
        "send_count": 0,
        "candidate_selected": False,
    }


def _load_delivery_diagnostic_input() -> dict[str, Any]:
    payload = sys.stdin.buffer.read(MAX_DELIVERY_DIAGNOSTIC_BYTES + 1)
    if len(payload) > MAX_DELIVERY_DIAGNOSTIC_BYTES:
        raise ValidationError("delivery diagnostic input exceeds the size limit")
    try:
        value = json.loads(payload.decode("utf-8"), object_pairs_hook=_unique_json_object)
    except (UnicodeDecodeError, json.JSONDecodeError, ValueError) as error:
        raise ValidationError("delivery diagnostic input is invalid") from error
    if type(value) is not dict:
        raise ValidationError("delivery diagnostic input is invalid")
    return value


def _write_delivery_diagnostic(value: dict[str, Any]) -> None:
    validate_delivery_diagnostic_record(value)
    path = DELIVERY_DIAGNOSTIC_PATH
    if path.exists() or path.is_symlink():
        raise ValidationError("delivery diagnostic evidence already exists")
    for directory in (path.parent, *path.parent.parents):
        if ROOT == directory or ROOT in directory.parents:
            if directory.is_symlink() or (directory.exists() and not directory.is_dir()):
                raise ValidationError("delivery diagnostic evidence directory is unsafe")
        if directory == ROOT:
            break
    path.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
    if path.is_symlink() or path.exists():
        raise ValidationError("delivery diagnostic evidence already exists")
    fd = -1
    temporary: Path | None = None
    try:
        fd, name = tempfile.mkstemp(prefix=f".{path.name}.", suffix=".tmp", dir=path.parent)
        temporary = Path(name)
        os.fchmod(fd, 0o600)
        with os.fdopen(fd, "wb") as stream:
            fd = -1
            stream.write(canonical_json(value) + b"\n")
            stream.flush()
            os.fsync(stream.fileno())
        os.link(temporary, path)
        temporary.unlink()
        directory_fd = os.open(path.parent, os.O_RDONLY)
        try:
            os.fsync(directory_fd)
        finally:
            os.close(directory_fd)
    finally:
        if fd >= 0:
            os.close(fd)
        if temporary is not None:
            try:
                temporary.unlink()
            except FileNotFoundError:
                pass


def record_delivery_diagnostic_evidence() -> dict[str, Any]:
    value = _load_delivery_diagnostic_input()
    result = validate_delivery_diagnostic_record(value)
    _write_delivery_diagnostic(value)
    return result


def validate_delivery_diagnostic_evidence_file() -> dict[str, Any]:
    path = DELIVERY_DIAGNOSTIC_PATH
    if path.is_symlink():
        raise ValidationError("delivery diagnostic evidence is missing or unsafe")
    fd = -1
    try:
        fd = os.open(path, os.O_RDONLY | getattr(os, "O_NOFOLLOW", 0))
        info = os.fstat(fd)
        if (not stat.S_ISREG(info.st_mode) or info.st_size < 1
                or info.st_size > MAX_DELIVERY_DIAGNOSTIC_BYTES
                or stat.S_IMODE(info.st_mode) != 0o600 or info.st_uid != os.getuid()):
            raise OSError("unsafe delivery diagnostic file")
        with os.fdopen(fd, "rb") as stream:
            fd = -1
            payload = stream.read(MAX_DELIVERY_DIAGNOSTIC_BYTES + 1)
        if len(payload) != info.st_size or len(payload) > MAX_DELIVERY_DIAGNOSTIC_BYTES:
            raise OSError("delivery diagnostic file size changed")
        value = json.loads(payload.decode("utf-8"), object_pairs_hook=_unique_json_object)
    except (OSError, UnicodeDecodeError, json.JSONDecodeError, ValueError) as error:
        raise ValidationError("delivery diagnostic evidence is unreadable or unsafe") from error
    finally:
        if fd >= 0:
            os.close(fd)
    return validate_delivery_diagnostic_record(value)


def _write_evidence(evidence: dict[str, Any], path: Path = EVIDENCE_PATH) -> None:
    if path in {REPLACEMENT_EVIDENCE_PATH, ATTEMPT3_EVIDENCE_PATH, ATTEMPT4_EVIDENCE_PATH}:
        if path == REPLACEMENT_EVIDENCE_PATH:
            _load_preserved_first_attempt()
        else:
            verify_historical_attempt_records()
            if path == ATTEMPT4_EVIDENCE_PATH:
                validate_attempt3_evidence_file()
        if path.exists() or path.is_symlink():
            raise ValidationError("reserved Phase 8 evidence already exists; the one-shot opportunity is consumed")
    path.parent.mkdir(parents=True, exist_ok=True)
    fd = -1
    temporary: Path | None = None
    try:
        fd, name = tempfile.mkstemp(prefix=f".{path.name}.", suffix=".tmp", dir=path.parent)
        temporary = Path(name)
        os.fchmod(fd, 0o600)
        with os.fdopen(fd, "wb") as stream:
            fd = -1
            stream.write(canonical_json(evidence) + b"\n")
            stream.flush()
            os.fsync(stream.fileno())
        if path in {REPLACEMENT_EVIDENCE_PATH, ATTEMPT3_EVIDENCE_PATH, ATTEMPT4_EVIDENCE_PATH}:
            os.link(temporary, path)
            temporary.unlink()
            if path == REPLACEMENT_EVIDENCE_PATH:
                _load_preserved_first_attempt()
            else:
                verify_historical_attempt_records()
                if path == ATTEMPT4_EVIDENCE_PATH:
                    validate_attempt3_evidence_file()
        else:
            os.replace(temporary, path)
        directory_fd = os.open(path.parent, os.O_RDONLY)
        try:
            os.fsync(directory_fd)
        finally:
            os.close(directory_fd)
    finally:
        if fd >= 0:
            os.close(fd)
        if temporary is not None:
            try:
                temporary.unlink()
            except FileNotFoundError:
                pass


def _load_preserved_first_attempt() -> dict[str, Any]:
    """Load the byte-preserved, inconclusive first-attempt record."""
    if not EVIDENCE_PATH.is_file() or EVIDENCE_PATH.is_symlink():
        raise ValidationError("the preserved first Phase 8 attempt is missing or unsafe")
    try:
        raw = EVIDENCE_PATH.read_bytes()
        evidence = json.loads(raw)
    except (OSError, json.JSONDecodeError) as error:
        raise ValidationError("the preserved first Phase 8 attempt is unreadable") from error
    if hashlib.sha256(raw).hexdigest() != PRIOR_EVIDENCE_SHA256:
        raise ValidationError("the preserved first Phase 8 attempt changed; refusing replacement")
    expected_keys = {
        "schema", "run_state", "document", "source_sha256",
        "sdl_archive_expected_sha256", "sdl_archive_observed_sha256",
        "sdl_runtime_version", "sdl_binary_sha256", "invocation",
        "target_binding", "runner_process_exit", "guest", "candidate_selected",
    }
    if not isinstance(evidence, dict) or set(evidence) != expected_keys:
        raise ValidationError("the preserved first Phase 8 attempt schema is invalid")
    if (evidence["schema"] != EVIDENCE_SCHEMA
            or evidence["run_state"] != "attempt_inconclusive"
            or evidence["candidate_selected"] is not False
            or evidence["guest"] is not None
            or evidence["runner_process_exit"] != 1
            or evidence["target_binding"] != "unknown"):
        raise ValidationError("the preserved first Phase 8 attempt is not the expected inconclusive result")
    document = evidence["document"]
    if (not isinstance(document, dict)
            or document.get("name") != DOCUMENT_NAME
            or document.get("sha256") != "ac796ca34c102ccd3a87e7f7002155cb2b4d5e1c08d6e1fc271312f94110e167"
            or document.get("status") != "unknown"
            or document.get("service_sha256") is not None
            or document.get("send_sha256") is not None):
        raise ValidationError("the preserved first Phase 8 document identity changed")
    invocation = evidence["invocation"]
    if (not isinstance(invocation, dict)
            or invocation.get("send_count") != 1
            or invocation.get("readback_terminal") is not False):
        raise ValidationError("the preserved first Phase 8 invocation record changed")
    source = evidence["source_sha256"]
    if (not isinstance(source, dict)
            or set(source) != {path.as_posix() for path in PRE_UNLOCK_PAYLOAD_PATHS}
            or any(not isinstance(value, str) or re.fullmatch(r"[0-9a-f]{64}", value) is None
                   for value in source.values())):
        raise ValidationError("the preserved first Phase 8 source identity is invalid")
    return evidence


def _inconclusive_evidence(expected_doc_hash: str, process_exit: int | None) -> dict[str, Any]:
    return {
        "schema": EVIDENCE_SCHEMA,
        "run_state": "attempt_inconclusive",
        "document": {"name": DOCUMENT_NAME, "sha256": expected_doc_hash, "service_sha256": None, "send_sha256": None, "hash_type": "Sha256", "readback_step_name": "fixedDesktopSDLFeasibility", "version": 1, "status": "unknown"},
        "source_sha256": source_hashes(),
        "sdl_archive_expected_sha256": SDL_SHA256,
        "sdl_archive_observed_sha256": None,
        "sdl_runtime_version": None,
        "sdl_binary_sha256": None,
        "invocation": {
            "send_count": 1,
            "parameters": False,
            "max_concurrency": 1,
            "max_errors": 0,
            "readback_terminal": False,
            "readback_by_original_command": True,
        },
        "target_binding": "unknown",
        "runner_process_exit": process_exit,
        "guest": None,
        "candidate_selected": False,
    }


def _preflight_blocked_evidence(expected_doc_hash: str) -> dict[str, Any]:
    return {
        "schema": EVIDENCE_SCHEMA,
        "run_state": "preflight_blocked",
        "document": {"name": DOCUMENT_NAME, "sha256": expected_doc_hash, "service_sha256": None, "send_sha256": None, "hash_type": "Sha256", "readback_step_name": "fixedDesktopSDLFeasibility", "version": 1, "status": "not_deployed"},
        "source_sha256": source_hashes(),
        "sdl_archive_expected_sha256": SDL_SHA256,
        "sdl_archive_observed_sha256": None,
        "sdl_runtime_version": None,
        "sdl_binary_sha256": None,
        "invocation": {
            "send_count": 0,
            "parameters": False,
            "max_concurrency": 1,
            "max_errors": 0,
            "readback_terminal": False,
            "readback_by_original_command": True,
        },
        "target_binding": "unknown",
        "runner_process_exit": None,
        "guest": None,
        "candidate_selected": False,
    }


def validate_evidence_file() -> dict[str, Any]:
    if not EVIDENCE_PATH.is_file() or EVIDENCE_PATH.is_symlink():
        raise ValidationError("native evidence file is missing")
    try:
        evidence = json.loads(EVIDENCE_PATH.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as error:
        raise ValidationError("native evidence JSON is unreadable") from error
    expected_keys = {"schema", "run_state", "document", "source_sha256", "sdl_archive_expected_sha256", "sdl_archive_observed_sha256", "sdl_runtime_version", "sdl_binary_sha256", "invocation", "target_binding", "runner_process_exit", "guest", "candidate_selected"}
    if not isinstance(evidence, dict) or set(evidence) != expected_keys or evidence["schema"] != EVIDENCE_SCHEMA:
        raise ValidationError("native evidence schema is invalid")
    if evidence["run_state"] not in {"preflight_blocked", "send_attempted", "terminal", "attempt_inconclusive"}:
        raise ValidationError("native evidence run state is invalid")
    document = fixed_document()
    expected_hash = canonical_document_digest(document)
    document_identity = evidence["document"]
    if not isinstance(document_identity, dict) or set(document_identity) != {"name", "sha256", "service_sha256", "send_sha256", "hash_type", "readback_step_name", "version", "status"}:
        raise ValidationError("saved document identity shape is invalid")
    if document_identity["name"] != DOCUMENT_NAME or document_identity["sha256"] != expected_hash or document_identity["status"] not in {"verified", "not_deployed", "mismatch", "unknown"} or document_identity["hash_type"] != "Sha256" or document_identity["readback_step_name"] != "fixedDesktopSDLFeasibility":
        raise ValidationError("saved evidence does not match the current fixed document")
    if document_identity["service_sha256"] is not None and (not isinstance(document_identity["service_sha256"], str) or not re.fullmatch(r"[0-9a-f]{64}", document_identity["service_sha256"])):
        raise ValidationError("saved service document hash is invalid")
    if document_identity["send_sha256"] is not None and (not isinstance(document_identity["send_sha256"], str) or not re.fullmatch(r"[0-9a-f]{64}", document_identity["send_sha256"])):
        raise ValidationError("saved sent document hash is invalid")
    if evidence["run_state"] == "preflight_blocked" and (document_identity["service_sha256"] is not None or document_identity["send_sha256"] is not None):
        raise ValidationError("preflight-blocked evidence claims service document hashes")
    if evidence["run_state"] in {"terminal", "send_attempted"} and (document_identity["service_sha256"] is None or document_identity["service_sha256"] != document_identity["send_sha256"]):
        raise ValidationError("saved send hash differs from the service document hash")
    if type(document_identity["version"]) is not int or document_identity["version"] < 1:
        raise ValidationError("saved document version is invalid")
    if evidence["source_sha256"] != source_hashes():
        raise ValidationError("saved evidence source hashes are stale")
    if evidence["sdl_archive_expected_sha256"] != SDL_SHA256:
        raise ValidationError("saved expected SDL archive identity is stale")
    if evidence["runner_process_exit"] is not None and type(evidence["runner_process_exit"]) is not int:
        raise ValidationError("saved runner process exit is invalid")
    invocation = evidence["invocation"]
    expected_scope = {"parameters": False, "max_concurrency": 1, "max_errors": 0, "readback_by_original_command": True}
    if not isinstance(invocation, dict) or any(invocation.get(key) != value for key, value in expected_scope.items()):
        raise ValidationError("saved invocation scope is invalid")
    if set(invocation) != set(expected_scope) | {"send_count", "readback_terminal"}:
        raise ValidationError("saved invocation scope has unexpected fields")
    if type(invocation["send_count"]) is not int or invocation["send_count"] not in {0, 1} or type(invocation["readback_terminal"]) is not bool:
        raise ValidationError("saved invocation state is invalid")
    if evidence["candidate_selected"] not in {True, False}:
        raise ValidationError("saved candidate decision is not Boolean")
    if evidence["run_state"] == "preflight_blocked" and invocation["send_count"] != 0:
        raise ValidationError("preflight-blocked evidence consumed a send")
    if evidence["run_state"] in {"send_attempted", "attempt_inconclusive", "terminal"} and invocation["send_count"] != 1:
        raise ValidationError("post-preflight evidence must record the one send")
    if evidence["run_state"] == "terminal" and not invocation["readback_terminal"]:
        raise ValidationError("terminal evidence requires completed readback")
    if evidence["target_binding"] not in {"original-phase8-vm", "unknown"}:
        raise ValidationError("saved target binding is invalid")
    if evidence["guest"] is None:
        if evidence["candidate_selected"] or evidence["run_state"] == "terminal":
            raise ValidationError("native candidate is missing guest evidence")
        guest = None
    else:
        guest = validate_guest_record(evidence["guest"], require_pass=bool(evidence["candidate_selected"]))
    expected_sdl_observed = guest["sdl"]["archive_sha256"] if guest is not None else None
    expected_sdl_runtime = guest["sdl"]["version"] if guest is not None else None
    expected_binary = guest["sdl"]["binary_sha256"] if guest is not None else None
    if evidence["sdl_archive_observed_sha256"] != expected_sdl_observed or evidence["sdl_runtime_version"] != expected_sdl_runtime or evidence["sdl_binary_sha256"] != expected_binary:
        raise ValidationError("saved SDL identity fields contradict guest evidence")
    successful = bool(
        evidence["run_state"] == "terminal"
        and evidence["runner_process_exit"] == 0
        and evidence["target_binding"] == "original-phase8-vm"
        and document_identity["status"] == "verified"
        and evidence["candidate_selected"] is True
        and guest is not None
        and guest["process_exit"] == 0
    )
    if evidence["candidate_selected"] is not successful:
        raise ValidationError("saved candidate decision contradicts evidence")
    return {"status": "pass" if successful else "blocked", "candidate_selected": successful}


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--preflight", action="store_true", help="Run offline packaging and portable ownership checks")
    group.add_argument("--check-sdl-archive", type=Path, metavar="PATH", help="Verify the pinned SDL archive digest and members")
    group.add_argument("--emit-document", type=Path, metavar="PATH", help="Write the exact parameter-free SSM document")
    group.add_argument("--run-native", action="store_true", help="Call the configured fixed private runner once")
    group.add_argument("--run-native-replacement", action="store_true", help="Call the fixed private recovery/replacement wrapper once")
    group.add_argument("--run-native-attempt-3", action="store_true", help="Call the fixed private attempt-3 wrapper once")
    group.add_argument("--capture-native-attempt-4-evidence", action="store_true", help="Read back and persist the one fixed attempt-4 result; never dispatch")
    group.add_argument("--capture-native-attempt-5-evidence", action="store_true", help="Read back and persist the one fixed attempt-5 result; never dispatch")
    group.add_argument("--record-native-original-audit", type=Path, metavar="PATH", help="Persist a previously collected sanitized original-command audit result offline")
    group.add_argument("--validate-native-evidence", action="store_true", help="Validate the saved native result offline")
    group.add_argument("--validate-native-original-recovery-evidence", action="store_true", help="Validate the immutable recovered-original record without promoting it to current-source acceptance")
    group.add_argument("--validate-native-replacement-evidence", action="store_true", help="Validate the saved replacement result offline")
    group.add_argument("--validate-native-attempt-3-evidence", action="store_true", help="Validate the saved attempt-3 result offline")
    group.add_argument("--validate-native-attempt-4-evidence", action="store_true", help="Validate the saved attempt-4 result offline")
    group.add_argument("--validate-native-attempt-5-evidence", action="store_true", help="Validate the saved attempt-5 result offline")
    group.add_argument("--record-delivery-diagnostic-evidence", action="store_true", help="Record one sanitized read-only delivery snapshot from stdin")
    group.add_argument("--validate-delivery-diagnostic-evidence", action="store_true", help="Validate the saved read-only delivery snapshot")
    group.add_argument("--record-authorized-delivery-diagnostic-evidence", action="store_true", help="Record one authorized-read observation from stdin and bind it to pinned attempt-3 evidence")
    group.add_argument("--validate-authorized-delivery-diagnostic-evidence", action="store_true", help="Validate the separate authorized-read delivery snapshot")
    group.add_argument("--record-authorized-delivery-diagnostic-retry-2-evidence", action="store_true", help="Record a corrected authorized-read observation to its separate fixed evidence path")
    group.add_argument("--validate-authorized-delivery-diagnostic-retry-2-evidence", action="store_true", help="Validate the corrected authorized-read snapshot")
    group.add_argument("--record-authorized-delivery-diagnostic-08-08-evidence", action="store_true", help="Record the fixed 08-08 authorized-read observation")
    group.add_argument("--validate-authorized-delivery-diagnostic-08-08-evidence", action="store_true", help="Validate the fixed 08-08 authorized-read snapshot")
    group.add_argument("--record-authorized-delivery-diagnostic-08-08-follow-up-evidence", action="store_true", help="Append one authorized observation to the fixed 08-08 follow-up sequence")
    group.add_argument("--validate-authorized-delivery-diagnostic-08-08-follow-ups", action="store_true", help="Validate every present fixed 08-08 follow-up snapshot")
    group.add_argument("--validate-private-ssh-native-managed-resize-evidence", action="store_true", help="Validate the managed desktop result with work-area-safe native resize")
    group.add_argument("--validate-private-ssh-native-managed-portal-evidence", action="store_true", help="Validate the managed desktop result with the portal-enabled SDL build")
    group.add_argument("--validate-private-ssh-native-managed-picker-evidence", action="store_true", help="Validate the managed desktop result with top-level picker lookup")
    group.add_argument("--validate-private-ssh-native-managed-accept-evidence", action="store_true", help="Validate the managed desktop result with bounded picker row selection")
    group.add_argument("--validate-private-ssh-native-managed-accept-retry-evidence", action="store_true", help="Validate the managed desktop result after the blocked read-only preflight")
    group.add_argument("--validate-private-ssh-native-managed-transport-evidence", action="store_true", help="Validate the managed desktop result after the SSH handshake failure")
    group.add_argument("--validate-private-ssh-native-managed-audio-evidence", action="store_true", help="Validate the managed desktop result with the deferred audio-loss fixture")
    group.add_argument("--validate-private-ssh-native-managed-quit-evidence", action="store_true", help="Validate the managed desktop result with synchronized picker interactions")
    group.add_argument("--validate-private-ssh-native-managed-capture-evidence", action="store_true", help="Validate captured native results from the managed X11 desktop")
    group.add_argument("--validate-private-ssh-native-managed-result-evidence", action="store_true", help="Validate the managed probe with preserved runtime result")
    group.add_argument("--validate-private-ssh-native-managed-runtime-evidence", action="store_true", help="Validate the managed console probe with the corrected runtime tool check")
    group.add_argument("--validate-private-ssh-native-managed-evidence", action="store_true", help="Validate the prebuilt probe result from the managed X11 console")
    group.add_argument("--validate-private-ssh-native-bus-evidence", action="store_true", help="Validate the prebuilt run with compositor D-Bus verification")
    group.add_argument("--validate-private-ssh-native-handoff-evidence", action="store_true", help="Validate the prebuilt test handoff and result offline")
    group.add_argument("--validate-private-ssh-native-prebuilt-evidence", action="store_true", help="Validate native evidence from an externally built probe running on the VM")
    group.add_argument("--validate-private-ssh-native-display-wait-evidence", action="store_true", help="Validate the fixed native SSH display-wait result offline")
    group.add_argument("--validate-private-ssh-native-retry-evidence", action="store_true", help="Validate the fixed native SSH retry result offline")
    group.add_argument("--validate-private-ssh-native-evidence", action="store_true", help="Validate the fixed native SSH result offline")
    group.add_argument("--validate-private-session-readiness", action="store_true", help="Validate the sanitized strict DCV/logind SSH-readiness record")
    group.add_argument("--validate-private-session-readiness-follow-up-02", action="store_true", help="Validate the fresh sanitized strict DCV/logind readiness follow-up")
    group.add_argument("--validate-private-session-readiness-follow-up-03", action="store_true", help="Validate the next fresh sanitized strict DCV/logind readiness follow-up")
    group.add_argument("--validate-private-dcv-inventory-diagnostic", action="store_true", help="Validate the fixed-stage sanitized DCV parser diagnostic")
    group.add_argument("--validate-private-dcv-inventory-diagnostic-02", action="store_true", help="Validate the second fixed-stage sanitized DCV parser diagnostic")
    group.add_argument("--validate-private-dcv-inventory-diagnostic-03", action="store_true", help="Validate the third fixed-stage sanitized DCV parser diagnostic")
    group.add_argument("--validate-private-dcv-inventory-diagnostic-04", action="store_true", help="Validate the fourth fixed-stage sanitized DCV parser diagnostic")
    group.add_argument("--validate-private-xdcv-diagnostic-follow-up-01", action="store_true", help="Validate the fixed-stage sanitized Xdcv package and executable diagnostic")
    group.add_argument("--validate-private-xdcv-install-follow-up-01", action="store_true", help="Validate the fixed one-shot Xdcv package-install result")
    group.add_argument("--validate-private-session-readiness-after-xdcv-install-01", action="store_true", help="Validate fresh readiness after the fixed Xdcv package operation")
    args = parser.parse_args(argv)
    try:
        if args.preflight:
            result = run_preflight()
        elif args.check_sdl_archive:
            result = validate_archive(args.check_sdl_archive)
        elif args.emit_document:
            result = write_document(args.emit_document)
        elif args.run_native:
            result = native_operation(canonical_document_digest(fixed_document()))
        elif args.run_native_replacement:
            result = run_native_replacement(canonical_document_digest(fixed_document()))
        elif args.run_native_attempt_3:
            result = run_native_attempt_3()
        elif args.capture_native_attempt_4_evidence:
            result = run_native_attempt_4_readback()
        elif args.capture_native_attempt_5_evidence:
            result = run_native_attempt_5_readback()
        elif args.record_native_original_audit:
            result = record_original_audit_evidence(
                args.record_native_original_audit,
                canonical_document_digest(fixed_document()),
            )
        elif args.validate_native_replacement_evidence:
            result = validate_replacement_evidence_file()
        elif args.validate_native_attempt_3_evidence:
            result = validate_attempt3_evidence_file()
        elif args.validate_native_attempt_4_evidence:
            result = validate_attempt4_evidence_file()
        elif args.validate_native_attempt_5_evidence:
            result = validate_attempt5_evidence_file()
        elif args.record_delivery_diagnostic_evidence:
            result = record_delivery_diagnostic_evidence()
        elif args.validate_delivery_diagnostic_evidence:
            result = validate_delivery_diagnostic_evidence_file()
        elif args.record_authorized_delivery_diagnostic_evidence:
            result = record_authorized_delivery_diagnostic_evidence()
        elif args.validate_authorized_delivery_diagnostic_evidence:
            result = validate_authorized_delivery_diagnostic_evidence_file()
        elif args.record_authorized_delivery_diagnostic_retry_2_evidence:
            result = record_authorized_delivery_diagnostic_evidence(
                AUTHORIZED_DELIVERY_DIAGNOSTIC_RETRY_2_PATH,
            )
        elif args.validate_authorized_delivery_diagnostic_retry_2_evidence:
            result = validate_authorized_delivery_diagnostic_evidence_file(
                AUTHORIZED_DELIVERY_DIAGNOSTIC_RETRY_2_PATH,
            )
        elif args.record_authorized_delivery_diagnostic_08_08_evidence:
            result = record_authorized_delivery_diagnostic_08_08_evidence()
        elif args.validate_authorized_delivery_diagnostic_08_08_evidence:
            result = validate_authorized_delivery_diagnostic_08_08_evidence_file()
        elif args.record_authorized_delivery_diagnostic_08_08_follow_up_evidence:
            result = record_authorized_delivery_diagnostic_08_08_follow_up_evidence()
        elif args.validate_authorized_delivery_diagnostic_08_08_follow_ups:
            result = validate_authorized_delivery_diagnostic_08_08_follow_ups()
        elif args.validate_private_ssh_native_managed_resize_evidence:
            result = validate_private_ssh_native_evidence("managed-resize")
        elif args.validate_private_ssh_native_managed_portal_evidence:
            result = validate_private_ssh_native_evidence("managed-portal")
        elif args.validate_private_ssh_native_managed_picker_evidence:
            result = validate_private_ssh_native_evidence("managed-picker")
        elif args.validate_private_ssh_native_managed_accept_evidence:
            result = validate_private_ssh_native_evidence("managed-accept")
        elif args.validate_private_ssh_native_managed_accept_retry_evidence:
            result = validate_private_ssh_native_evidence("managed-accept-retry")
        elif args.validate_private_ssh_native_managed_transport_evidence:
            result = validate_private_ssh_native_evidence("managed-transport")
        elif args.validate_private_ssh_native_managed_audio_evidence:
            result = validate_private_ssh_native_evidence("managed-audio")
        elif args.validate_private_ssh_native_managed_quit_evidence:
            result = validate_private_ssh_native_evidence("managed-quit")
        elif args.validate_private_ssh_native_managed_capture_evidence:
            result = validate_private_ssh_native_evidence("managed-capture")
        elif args.validate_private_ssh_native_managed_result_evidence:
            result = validate_private_ssh_native_evidence("managed-result")
        elif args.validate_private_ssh_native_managed_runtime_evidence:
            result = validate_private_ssh_native_evidence("managed-runtime")
        elif args.validate_private_ssh_native_managed_evidence:
            result = validate_private_ssh_native_evidence("managed")
        elif args.validate_private_ssh_native_bus_evidence:
            result = validate_private_ssh_native_evidence("desktop-bus")
        elif args.validate_private_ssh_native_handoff_evidence:
            result = validate_private_ssh_native_evidence("handoff")
        elif args.validate_private_ssh_native_prebuilt_evidence:
            result = validate_private_ssh_native_evidence("prebuilt")
        elif args.validate_private_ssh_native_display_wait_evidence:
            result = validate_private_ssh_native_evidence("display-wait")
        elif args.validate_private_ssh_native_retry_evidence:
            result = validate_private_ssh_native_evidence("retry")
        elif args.validate_private_ssh_native_evidence:
            result = validate_private_ssh_native_evidence()
        elif args.validate_private_session_readiness:
            record = validate_private_session_readiness_evidence()
            result = {"status": record["status"], "candidate_branch": record["candidate_branch"],
                      "blocker": record["blocker"]}
        elif args.validate_private_session_readiness_follow_up_02:
            record = validate_private_session_readiness_evidence(
                PRIVATE_SESSION_READINESS_FOLLOWUP_02_PATH,
            )
            result = {"status": record["status"], "candidate_branch": record["candidate_branch"],
                      "blocker": record["blocker"]}
        elif args.validate_private_session_readiness_follow_up_03:
            record = validate_private_session_readiness_evidence(
                PRIVATE_SESSION_READINESS_FOLLOWUP_03_PATH,
            )
            result = {"status": record["status"], "candidate_branch": record["candidate_branch"],
                      "blocker": record["blocker"]}
        elif args.validate_private_dcv_inventory_diagnostic:
            record = validate_private_dcv_inventory_diagnostic_evidence()
            result = {"status": record["status"], "blocker": record["blocker"],
                      "detail": record["detail"], "session_count": record["session_count"]}
        elif args.validate_private_dcv_inventory_diagnostic_02:
            record = validate_private_dcv_inventory_diagnostic_evidence(
                PRIVATE_DCV_INVENTORY_DIAGNOSTIC_02_PATH,
            )
            result = {"status": record["status"], "blocker": record["blocker"],
                      "detail": record["detail"], "session_count": record["session_count"]}
        elif args.validate_private_dcv_inventory_diagnostic_03:
            record = validate_private_dcv_inventory_diagnostic_evidence(
                PRIVATE_DCV_INVENTORY_DIAGNOSTIC_03_PATH,
            )
            result = {"status": record["status"], "blocker": record["blocker"],
                      "detail": record["detail"], "session_count": record["session_count"]}
        elif args.validate_private_dcv_inventory_diagnostic_04:
            record = validate_private_dcv_inventory_diagnostic_evidence(
                PRIVATE_DCV_INVENTORY_DIAGNOSTIC_04_PATH,
            )
            result = {"status": record["status"], "blocker": record["blocker"],
                      "detail": record["detail"], "session_count": record["session_count"]}
        elif args.validate_private_xdcv_diagnostic_follow_up_01:
            record = validate_private_xdcv_diagnostic_evidence()
            result = {"package_query": record["package_query"],
                      "xdcv_executable": record["xdcv_executable"]}
        elif args.validate_private_xdcv_install_follow_up_01:
            record = validate_private_xdcv_install_evidence()
            result = {"status": record["status"], "blocker": record["blocker"],
                      "mutation": record["mutation"], "apt_plan": record["apt_plan"],
                      "package_delta": record["package_delta"]}
        elif args.validate_private_session_readiness_after_xdcv_install_01:
            record = validate_private_session_readiness_evidence(
                PRIVATE_SESSION_READINESS_AFTER_XDCV_INSTALL_PATH,
            )
            result = {"status": record["status"], "candidate_branch": record["candidate_branch"],
                      "blocker": record["blocker"]}
        elif args.validate_native_original_recovery_evidence:
            result = validate_replacement_evidence_file(
                ORIGINAL_RECOVERY_EVIDENCE_PATH, allow_historical_source=True,
            )
        else:
            result = validate_evidence_file()
    except ValidationError as error:
        print(json.dumps({"status": "blocked", "reason": str(error)}, sort_keys=True), file=sys.stderr)
        return 2
    except (OSError, subprocess.SubprocessError):
        print(json.dumps({"status": "blocked", "reason": "local operation failed"}, sort_keys=True), file=sys.stderr)
        return 2
    print(json.dumps(result, sort_keys=True))
    if (args.validate_native_evidence or args.validate_private_ssh_native_evidence or args.validate_private_ssh_native_retry_evidence
            or args.validate_private_ssh_native_display_wait_evidence
            or args.validate_private_ssh_native_prebuilt_evidence
            or args.validate_private_ssh_native_handoff_evidence
            or args.validate_private_ssh_native_bus_evidence
            or args.validate_private_ssh_native_managed_evidence
            or args.validate_private_ssh_native_managed_runtime_evidence
            or args.validate_private_ssh_native_managed_result_evidence
            or args.validate_private_ssh_native_managed_capture_evidence
            or args.validate_private_ssh_native_managed_resize_evidence
            or args.validate_private_ssh_native_managed_portal_evidence
            or args.validate_private_ssh_native_managed_picker_evidence
            or args.validate_private_ssh_native_managed_accept_evidence
            or args.validate_private_ssh_native_managed_accept_retry_evidence
            or args.validate_private_ssh_native_managed_transport_evidence
            or args.validate_private_ssh_native_managed_audio_evidence
            or args.validate_private_ssh_native_managed_quit_evidence) and result.get("candidate_selected") is not True:
        return 2
    if args.run_native_attempt_3 and result.get("candidate_selected") is not True:
        return 2
    if (args.capture_native_attempt_4_evidence or args.validate_native_attempt_4_evidence) and result.get("candidate_selected") is not True:
        return 2
    if (args.capture_native_attempt_5_evidence or args.validate_native_attempt_5_evidence) and result.get("candidate_selected") is not True:
        return 2
    if (args.validate_private_xdcv_install_follow_up_01
            and result.get("status") not in {"installed", "already_installed"}):
        return 2
    if (args.validate_private_session_readiness_after_xdcv_install_01
            and result.get("status") != "ready"):
        return 2
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

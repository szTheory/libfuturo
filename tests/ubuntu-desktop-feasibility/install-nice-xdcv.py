#!/usr/bin/env python3
"""Fixed, package-only Amazon DCV Xdcv installer for Phase 8."""

from __future__ import annotations

from dataclasses import dataclass
from datetime import datetime, timezone
import gzip
import hashlib
import io
import json
import os
from pathlib import Path, PurePosixPath
import re
import signal
import selectors
import shutil
import subprocess
import tarfile
import tempfile
import time
from typing import Any, Callable
import urllib.request


SCHEMA_V1 = "libfuturo.phase8.xdcv-package-install.v1"
SCHEMA = "libfuturo.phase8.xdcv-package-install.v2"
BASE_URL = "https://d1uj6qtbmh3dt5.cloudfront.net"
MAX_ARCHIVE_BYTES = 150_000_000
# Bound the uncompressed tar stream (headers and padding included), record
# count, and declared aggregate member size before retaining member metadata.
MAX_ARCHIVE_MEMBER_COUNT = 20_000
MAX_ARCHIVE_EXPANDED_BYTES = 512_000_000
MAX_DEB_BYTES = 32_000_000
MAX_APT_OUTPUT_BYTES = 256_000
MAX_TEXT_OUTPUT_BYTES = 256_000
TEXT_COMMAND_TIMEOUT_SECONDS = 30
MAX_CONTROL_TAR_BYTES = 2_000_000
MAX_DATA_TAR_BYTES = 64_000_000
APT_FAILURE_CLASSES = {
    "not_applicable", "none", "lock_busy", "network_unavailable",
    "dependency_unavailable", "dpkg_failed", "archive_error",
    "output_too_large", "unknown",
}
SERVER_VERSION_RE = re.compile(r"^(?P<stream>[0-9]{4}\.[0-9]+)\.(?P<build>[0-9]+)-1$")
XDCV_VERSION_RE = re.compile(r"^(?P<stream>[0-9]{4}\.[0-9]+)\.[0-9]+-[0-9]+$")
HEX_SHA256_RE = re.compile(r"^[0-9a-fA-F]{64}$")
PACKAGE_ACTION_RE = re.compile(r"^(?P<action>Inst|Conf|Remv) (?P<name>[A-Za-z0-9+.-]+(?::[A-Za-z0-9-]+)?)(?: |$)")
class InstallFailure(Exception):
    """An allowlisted, privacy-safe install stop reason."""

    def __init__(self, blocker: str, mutation: str = "not_started", *,
                 apt_failure_class: str = "not_applicable") -> None:
        super().__init__(blocker)
        self.blocker = blocker
        self.mutation = mutation
        self.apt_failure_class = apt_failure_class


@dataclass
class AptResult:
    returncode: int | None
    stdout: bytes
    stderr: bytes
    output_too_large: bool = False
    timed_out: bool = False


class _ExpandedLimitReader:
    """Limit decompressed tar bytes, including headers and member padding."""

    def __init__(self, source: Any, limit: int) -> None:
        self.source = source
        self.limit = limit
        self.total = 0

    def read(self, size: int = -1) -> bytes:
        remaining = self.limit - self.total
        requested = remaining + 1 if size < 0 or size > remaining else size
        data = self.source.read(requested)
        if len(data) > remaining:
            raise InstallFailure("vendor_archive_invalid")
        self.total += len(data)
        return data


@dataclass(frozen=True)
class Release:
    stream: str
    build: str

    @property
    def archive_name(self) -> str:
        return f"nice-dcv-{self.stream}-{self.build}-ubuntu2404-x86_64.tgz"

    @property
    def archive_url(self) -> str:
        return f"{BASE_URL}/{self.stream}/Servers/{self.archive_name}"


def release_from_server_version(value: str) -> Release:
    """Map only a packaged Ubuntu DCV server version to its release archive."""
    if not isinstance(value, str):
        raise ValueError("server version invalid")
    match = SERVER_VERSION_RE.fullmatch(value)
    if match is None:
        raise ValueError("server version invalid")
    return Release(match.group("stream"), match.group("build"))


def parse_checksum(text: str, archive_name: str) -> str:
    """Accept the vendor's bare hash or a standard sha256sum sidecar row."""
    if not isinstance(text, str) or not isinstance(archive_name, str):
        raise ValueError("checksum invalid")
    value = text.strip()
    if HEX_SHA256_RE.fullmatch(value):
        return value.lower()
    match = re.fullmatch(r"([0-9a-fA-F]{64}) [ *]([^\r\n]+)", value)
    if match is None or PurePosixPath(match.group(2)).name != archive_name:
        raise ValueError("checksum invalid")
    return match.group(1).lower()


def parse_apt_plan(text: str) -> tuple[str, ...]:
    """Require apt's simulated transaction to add exactly nice-xdcv."""
    if not isinstance(text, str):
        raise ValueError("apt plan invalid")
    installs: list[str] = []
    for line in text.splitlines():
        match = PACKAGE_ACTION_RE.match(line)
        if match is None:
            continue
        name = match.group("name")
        if ":" in name and name != "nice-xdcv:amd64":
            raise ValueError("apt package architecture invalid")
        normalized = name.split(":", 1)[0]
        if normalized != "nice-xdcv":
            raise ValueError("apt plan contains another package")
        if match.group("action") == "Inst":
            installs.append(normalized)
        elif match.group("action") == "Remv":
            raise ValueError("apt plan removes a package")
    if installs != ["nice-xdcv"]:
        raise ValueError("apt plan does not install exactly nice-xdcv")
    return tuple(installs)


def package_release_matches(server_version: str, package_version: str) -> bool:
    try:
        server = release_from_server_version(server_version)
    except ValueError:
        return False
    package = XDCV_VERSION_RE.fullmatch(package_version) if isinstance(package_version, str) else None
    return package is not None and package.group("stream") == server.stream


def inspect_control_members(names: list[str]) -> bool:
    """Reject maintainer scripts/triggers; permit only ordinary metadata."""
    normalized = {name.removeprefix("./") for name in names}
    return bool(normalized) and normalized <= {".", "", "control", "md5sums"} and "control" in normalized


def inspect_data_members(members: list[tarfile.TarInfo]) -> bool:
    """Allow only safe paths outside display-manager, Xorg, and service state."""
    if not members:
        return False
    allowed_directories = {
        "", "usr", "usr/bin", "usr/share", "usr/share/doc", "usr/share/doc/nice-xdcv",
        "usr/share/selinux", "usr/share/selinux/packages",
    }
    for member in members:
        path = PurePosixPath(member.name)
        if path.is_absolute() or ".." in path.parts or not (member.isfile() or member.isdir()):
            return False
        normalized = "/".join(part for part in path.parts if part not in {"", "."})
        if member.isdir():
            if normalized not in allowed_directories:
                return False
        else:
            if member.mode & 0o6000:
                return False
            if normalized in {"usr/bin/Xdcv", "usr/bin/Xdcv-console"}:
                if not member.mode & 0o111:
                    return False
            elif not normalized.startswith("usr/share/doc/nice-xdcv/"):
                return False
    return True


def _completed(argv: list[str], *, timeout: int = 30,
               input_bytes: bytes | None = None) -> subprocess.CompletedProcess:
    try:
        return subprocess.run(
            argv, input=input_bytes, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
            timeout=timeout, check=False,
        )
    except subprocess.TimeoutExpired:
        raise InstallFailure("command_timeout") from None
    except OSError:
        raise InstallFailure("command_unavailable") from None


def _bounded_capture(argv: list[str], *, timeout: int | float,
                     max_output_bytes: int) -> AptResult:
    """Drain both pipes while bounding retained output; kill on overflow/timeout."""
    try:
        process = subprocess.Popen(
            argv, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
            stderr=subprocess.PIPE, bufsize=0,
        )
    except OSError:
        raise InstallFailure("command_unavailable") from None
    if process.stdout is None or process.stderr is None:
        process.kill()
        process.wait()
        raise InstallFailure("command_output_invalid")

    selector = selectors.DefaultSelector()
    buffers = {"stdout": bytearray(), "stderr": bytearray()}
    streams = ((process.stdout, "stdout"), (process.stderr, "stderr"))
    for stream, name in streams:
        selector.register(stream, selectors.EVENT_READ, name)
    total = 0
    oversized = False
    timed_out = False
    captured: AptResult | None = None
    deadline = time.monotonic() + timeout
    drain_deadline: float | None = None
    try:
        while selector.get_map():
            now = time.monotonic()
            if not oversized and not timed_out and now >= deadline:
                timed_out = True
                if process.poll() is None:
                    process.kill()
                drain_deadline = now + 5
            if drain_deadline is not None and now >= drain_deadline:
                break
            wait_for = 0.25
            if drain_deadline is None:
                wait_for = min(wait_for, max(0.0, deadline - now))
            else:
                wait_for = min(wait_for, max(0.0, drain_deadline - now))
            for key, _events in selector.select(wait_for):
                read_size = 64 * 1024
                if not oversized and not timed_out:
                    read_size = min(read_size, max_output_bytes - total + 1)
                chunk = os.read(key.fileobj.fileno(), read_size)
                if not chunk:
                    selector.unregister(key.fileobj)
                    key.fileobj.close()
                    continue
                if oversized or timed_out:
                    continue
                available = max_output_bytes - total
                if len(chunk) > available:
                    if available > 0:
                        buffers[key.data].extend(chunk[:available])
                    oversized = True
                    if process.poll() is None:
                        process.kill()
                    drain_deadline = time.monotonic() + 5
                else:
                    buffers[key.data].extend(chunk)
                    total += len(chunk)
        if process.poll() is None:
            process.kill()
        try:
            returncode = process.wait(timeout=5)
        except subprocess.TimeoutExpired:
            returncode = None
        if not oversized and not timed_out and returncode is not None:
            captured = AptResult(
                returncode=returncode,
                stdout=bytes(buffers["stdout"]),
                stderr=bytes(buffers["stderr"]),
            )
    except OSError:
        if process.poll() is None:
            process.kill()
        try:
            process.wait(timeout=5)
        except subprocess.TimeoutExpired:
            pass
        buffers["stdout"].clear()
        buffers["stderr"].clear()
        raise InstallFailure("command_output_invalid") from None
    finally:
        selector.close()
        for stream, _name in streams:
            if not stream.closed:
                stream.close()
        buffers["stdout"].clear()
        buffers["stderr"].clear()

    if oversized or timed_out or returncode is None:
        buffers["stdout"].clear()
        buffers["stderr"].clear()
        if timed_out or returncode is None:
            raise InstallFailure("command_timeout")
        return AptResult(returncode=returncode, stdout=b"", stderr=b"",
                         output_too_large=True)
    if captured is None:
        raise InstallFailure("command_output_invalid")
    return captured


def _terminate_apt_process_group(process: subprocess.Popen) -> None:
    """Stop this apt command and only the descendants in its owned session."""
    process_group = process.pid
    try:
        os.killpg(process_group, signal.SIGTERM)
    except ProcessLookupError:
        pass
    except OSError:
        pass

    grace_deadline = time.monotonic() + 0.5
    while time.monotonic() < grace_deadline:
        try:
            os.killpg(process_group, 0)
        except ProcessLookupError:
            break
        except OSError:
            break
        time.sleep(0.02)
    else:
        try:
            os.killpg(process_group, signal.SIGKILL)
        except ProcessLookupError:
            pass
        except OSError:
            pass

    try:
        process.wait(timeout=5)
    except subprocess.TimeoutExpired:
        try:
            process.kill()
        except OSError:
            pass
        try:
            process.wait(timeout=5)
        except subprocess.TimeoutExpired:
            pass


def _apt_completed(argv: list[str], *, timeout: int) -> AptResult:
    """Capture at most the fixed apt output budget while draining both pipes."""
    try:
        process = subprocess.Popen(
            argv, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
            stderr=subprocess.PIPE, bufsize=0, start_new_session=True,
        )
    except OSError:
        raise InstallFailure("command_unavailable", apt_failure_class="unknown") from None
    if process.stdout is None or process.stderr is None:
        _terminate_apt_process_group(process)
        raise InstallFailure("command_output_invalid", apt_failure_class="unknown")

    selector = selectors.DefaultSelector()
    buffers = {"stdout": bytearray(), "stderr": bytearray()}
    oversized = False
    total = 0
    streams = ((process.stdout, "stdout"), (process.stderr, "stderr"))
    for stream, name in streams:
        selector.register(stream, selectors.EVENT_READ, name)
    deadline = time.monotonic() + timeout
    try:
        while selector.get_map():
            remaining = deadline - time.monotonic()
            if remaining <= 0:
                raise subprocess.TimeoutExpired(argv, timeout)
            for key, _events in selector.select(min(remaining, 0.25)):
                chunk = os.read(key.fileobj.fileno(), 64 * 1024)
                if not chunk:
                    selector.unregister(key.fileobj)
                    key.fileobj.close()
                    continue
                if not oversized:
                    available = MAX_APT_OUTPUT_BYTES - total
                    if len(chunk) <= available:
                        buffers[key.data].extend(chunk)
                        total += len(chunk)
                    else:
                        if available > 0:
                            buffers[key.data].extend(chunk[:available])
                        total = MAX_APT_OUTPUT_BYTES
                        oversized = True
        returncode = process.wait(timeout=max(0.01, deadline - time.monotonic()))
        return AptResult(
            returncode=returncode,
            stdout=bytes(buffers["stdout"]),
            stderr=bytes(buffers["stderr"]),
            output_too_large=oversized,
        )
    except subprocess.TimeoutExpired:
        _terminate_apt_process_group(process)
        buffers["stdout"].clear()
        buffers["stderr"].clear()
        raise InstallFailure("command_timeout", apt_failure_class="unknown") from None
    except OSError:
        _terminate_apt_process_group(process)
        buffers["stdout"].clear()
        buffers["stderr"].clear()
        raise InstallFailure("command_output_invalid", apt_failure_class="unknown") from None
    finally:
        selector.close()
        for stream, _name in streams:
            if not stream.closed:
                stream.close()


def classify_apt_failure(stdout: bytes, stderr: bytes, *,
                         output_too_large: bool = False) -> str:
    """Reduce apt output in memory to one fixed failure class; never return text."""
    if not isinstance(stdout, bytes) or not isinstance(stderr, bytes):
        return "unknown"
    if output_too_large or len(stdout) + len(stderr) > MAX_APT_OUTPUT_BYTES:
        return "output_too_large"
    try:
        output = (stdout + b"\n" + stderr).decode("utf-8").lower()
    except UnicodeDecodeError:
        return "unknown"
    if re.search(r"could not get lock|unable to acquire.*lock|resource temporarily unavailable", output):
        return "lock_busy"
    if re.search(
            r"unable to fetch some archives|failed to fetch|temporary failure resolving|"
            r"could not resolve|network is unreachable|connection timed out", output):
        return "network_unavailable"
    if re.search(
            r"unmet dependencies|held broken packages|is not installable|"
            r"no installation candidate|depends on .+ but .+ is not going to be installed", output):
        return "dependency_unavailable"
    if re.search(
            r"sub-process .+dpkg returned an error code|error processing archive|dpkg: error", output):
        return "dpkg_failed"
    if re.search(
            r"invalid archive|cannot access archive|not a debian format|unexpected end of file", output):
        return "archive_error"
    return "unknown"


def _text(argv: list[str], *, timeout: int | float | None = None,
          max_output_bytes: int = MAX_TEXT_OUTPUT_BYTES) -> str:
    if timeout is None:
        timeout = TEXT_COMMAND_TIMEOUT_SECONDS
    result = _bounded_capture(
        argv, timeout=timeout, max_output_bytes=max_output_bytes,
    )
    if result.returncode != 0 or result.output_too_large:
        result.stdout = b""
        result.stderr = b""
        raise InstallFailure("command_output_invalid")
    try:
        return result.stdout.decode("utf-8").strip()
    except UnicodeDecodeError:
        raise InstallFailure("command_output_invalid") from None
    finally:
        result.stdout = b""
        result.stderr = b""


def _systemd_service_state(result: subprocess.CompletedProcess, *, active: bool) -> str:
    """Return only a recognized systemctl state with its documented exit code."""
    output = result.stdout
    if not isinstance(output, bytes):
        return "unknown"
    output = output.strip()
    if active:
        if result.returncode == 0 and output == b"active":
            return "active"
        if result.returncode in {1, 3} and output == b"inactive":
            return "inactive"
        return "unknown"
    if result.returncode == 0 and output in {b"enabled", b"alias"}:
        return output.decode("ascii")
    if result.returncode in {1, 3} and output == b"disabled":
        return "disabled"
    return "unknown"


def _fetch(url: str, path: Path, *, max_bytes: int) -> None:
    request = urllib.request.Request(url, headers={"User-Agent": "libfuturo-phase8/1"})
    try:
        with urllib.request.urlopen(request, timeout=30) as response, path.open("xb") as out:
            if response.geturl() != url or response.status != 200:
                raise InstallFailure("vendor_download_invalid")
            total = 0
            while True:
                chunk = response.read(min(1024 * 1024, max_bytes + 1 - total))
                if not chunk:
                    break
                total += len(chunk)
                if total > max_bytes:
                    raise InstallFailure("vendor_download_too_large")
                out.write(chunk)
    except InstallFailure:
        raise
    except Exception:
        raise InstallFailure("vendor_download_failed") from None


def _server_version() -> str:
    value = _text(["dpkg-query", "-W", "-f=${Status}\t${Version}", "nice-dcv-server"])
    fields = value.split("\t")
    if len(fields) != 2 or fields[0] != "install ok installed":
        raise InstallFailure("dcv_server_not_installed")
    if SERVER_VERSION_RE.fullmatch(fields[1]) is None:
        raise InstallFailure("dcv_server_version_invalid")
    return fields[1]


def _installed_state(package: str) -> tuple[str, str]:
    result = _completed([
        "dpkg-query", "-W", "-f=${Status}\t${Version}", package,
    ])
    if result.returncode == 1 and not result.stdout:
        return "not_installed", ""
    if result.returncode != 0 or len(result.stdout) > 1024:
        raise InstallFailure("package_state_unavailable")
    try:
        status, version = result.stdout.decode("utf-8").strip().split("\t", 1)
    except (UnicodeDecodeError, ValueError):
        raise InstallFailure("package_state_invalid") from None
    if status == "install ok installed" and XDCV_VERSION_RE.fullmatch(version):
        return "installed", version
    if status == "unknown ok not-installed":
        return "not_installed", ""
    raise InstallFailure("package_state_invalid")


def _snapshot() -> dict[str, Any]:
    packages = _text([
        "dpkg-query", "-W", "-f=${binary:Package}\t${Version}\t${Status}\n",
    ], timeout=60)
    package_rows = sorted(line for line in packages.splitlines() if line)
    xorg = Path("/usr/bin/Xorg")
    try:
        info = xorg.lstat()
        if xorg.is_symlink():
            resolved = xorg.resolve(strict=True)
            target_info = resolved.stat()
            target_digest = hashlib.sha256()
            with resolved.open("rb") as stream:
                for block in iter(lambda: stream.read(1024 * 1024), b""):
                    target_digest.update(block)
            xorg_state = (
                "symlink", os.readlink(xorg), target_info.st_mode & 0o7777,
                target_info.st_uid, target_digest.hexdigest(),
            )
        elif xorg.is_file():
            digest = hashlib.sha256()
            with xorg.open("rb") as stream:
                for block in iter(lambda: stream.read(1024 * 1024), b""):
                    digest.update(block)
            xorg_state = ("file", info.st_mode & 0o7777, info.st_uid, digest.hexdigest())
        else:
            xorg_state = ("other", info.st_mode & 0o7777, info.st_uid)
    except FileNotFoundError:
        xorg_state = ("missing",)
    divert = _completed(["dpkg-divert", "--list", "/usr/bin/Xorg"])
    if divert.returncode != 0:
        raise InstallFailure("xorg_diversion_state_unavailable")
    services: dict[str, tuple[str, str]] = {}
    for service in ("gdm3", "dcvserver"):
        active = _completed(["systemctl", "is-active", service])
        enabled = _completed(["systemctl", "is-enabled", service])
        services[service] = (
            _systemd_service_state(active, active=True),
            _systemd_service_state(enabled, active=False),
        )
        if "unknown" in services[service]:
            raise InstallFailure("service_state_unavailable")
    return {
        "packages": package_rows,
        "xorg": xorg_state,
        "divert_sha256": hashlib.sha256(divert.stdout).hexdigest(),
        "services": services,
    }


def _safe_archive_member(member: tarfile.TarInfo) -> bool:
    path = PurePosixPath(member.name)
    return (not path.is_absolute() and ".." not in path.parts
            and member.size >= 0 and (member.isfile() or member.isdir()))


def _inspect_archive_package(archive: Path) -> tuple[str, int]:
    """Validate a gzip tar incrementally and retain only the package name/size."""
    try:
        count = 0
        expanded_bytes = 0
        candidate: tuple[str, int] | None = None
        with gzip.open(archive, "rb") as decompressed:
            bounded = _ExpandedLimitReader(decompressed, MAX_ARCHIVE_EXPANDED_BYTES)
            with tarfile.open(fileobj=bounded, mode="r|") as tar:
                for member in tar:
                    count += 1
                    expanded_bytes += member.size
                    if (count > MAX_ARCHIVE_MEMBER_COUNT
                            or expanded_bytes > MAX_ARCHIVE_EXPANDED_BYTES
                            or not _safe_archive_member(member)):
                        raise InstallFailure("vendor_archive_invalid")
                    path = PurePosixPath(member.name)
                    name = path.name
                    if name.startswith("nice-xdcv_") and name.endswith("_amd64.ubuntu2404.deb"):
                        if not member.isfile():
                            raise InstallFailure("vendor_archive_invalid")
                        if candidate is not None:
                            raise InstallFailure("xdcv_package_missing_or_ambiguous")
                        if member.size <= 0 or member.size > MAX_DEB_BYTES:
                            raise InstallFailure("xdcv_package_size_invalid")
                        candidate = (name, member.size)
        if count == 0:
            raise InstallFailure("vendor_archive_invalid")
        if candidate is None:
            raise InstallFailure("xdcv_package_missing_or_ambiguous")
        return candidate
    except InstallFailure:
        raise
    except Exception:
        raise InstallFailure("vendor_archive_invalid") from None


def _extract_package(archive: Path, output: Path, expected_name: str | None = None,
                     expected_size: int | None = None) -> tuple[str, str]:
    """Rescan with bounds and stream only the already validated package member."""
    try:
        if expected_name is None or expected_size is None:
            expected_name, expected_size = _inspect_archive_package(archive)
        if (not isinstance(expected_name, str) or not expected_name.startswith("nice-xdcv_")
                or not expected_name.endswith("_amd64.ubuntu2404.deb")
                or not isinstance(expected_size, int) or expected_size <= 0
                or expected_size > MAX_DEB_BYTES):
            raise InstallFailure("vendor_archive_invalid")
        count = 0
        expanded_bytes = 0
        found = 0
        digest = hashlib.sha256()
        with gzip.open(archive, "rb") as decompressed:
            bounded = _ExpandedLimitReader(decompressed, MAX_ARCHIVE_EXPANDED_BYTES)
            with tarfile.open(fileobj=bounded, mode="r|") as tar:
                for member in tar:
                    count += 1
                    expanded_bytes += member.size
                    if (count > MAX_ARCHIVE_MEMBER_COUNT
                            or expanded_bytes > MAX_ARCHIVE_EXPANDED_BYTES
                            or not _safe_archive_member(member)):
                        raise InstallFailure("vendor_archive_invalid")
                    path = PurePosixPath(member.name)
                    name = path.name
                    if name.startswith("nice-xdcv_") and name.endswith("_amd64.ubuntu2404.deb"):
                        if not member.isfile():
                            raise InstallFailure("vendor_archive_invalid")
                        found += 1
                        if found > 1 or name != expected_name or member.size != expected_size:
                            raise InstallFailure("xdcv_package_missing_or_ambiguous")
                        source = tar.extractfile(member)
                        if source is None:
                            raise InstallFailure("vendor_archive_invalid")
                        remaining = expected_size
                        with output.open("xb") as destination:
                            while remaining:
                                chunk = source.read(min(64 * 1024, remaining))
                                if not chunk:
                                    raise InstallFailure("xdcv_package_size_invalid")
                                destination.write(chunk)
                                digest.update(chunk)
                                remaining -= len(chunk)
                            if source.read(1):
                                raise InstallFailure("xdcv_package_size_invalid")
        if count == 0 or found != 1:
            raise InstallFailure("xdcv_package_missing_or_ambiguous")
        return expected_name, digest.hexdigest()
    except InstallFailure:
        raise
    except Exception:
        raise InstallFailure("vendor_archive_invalid") from None


def _package_metadata(deb: Path, server_version: str) -> str:
    package = _text(["dpkg-deb", "-f", str(deb), "Package"])
    version = _text(["dpkg-deb", "-f", str(deb), "Version"])
    architecture = _text(["dpkg-deb", "-f", str(deb), "Architecture"])
    if package != "nice-xdcv" or architecture != "amd64":
        raise InstallFailure("xdcv_package_identity_invalid")
    if not package_release_matches(server_version, version):
        raise InstallFailure("xdcv_package_version_mismatch")

    control_result = _bounded_capture(
        ["dpkg-deb", "--ctrl-tarfile", str(deb)], timeout=30,
        max_output_bytes=MAX_CONTROL_TAR_BYTES,
    )
    if control_result.returncode != 0 or control_result.output_too_large:
        control_result.stdout = b""
        control_result.stderr = b""
        raise InstallFailure("xdcv_package_control_invalid")
    control_stream = io.BytesIO(control_result.stdout)
    try:
        with tarfile.open(fileobj=control_stream, mode="r:") as control:
            control_members = control.getmembers()
            control_names = [member.name for member in control_members]
    except Exception:
        raise InstallFailure("xdcv_package_control_invalid") from None
    finally:
        control_stream.close()
        control_result.stdout = b""
        control_result.stderr = b""
    if (not inspect_control_members(control_names)
            or any(not (member.isfile() or member.isdir()) for member in control_members)
            or any(PurePosixPath(member.name).name == "control" and not member.isfile()
                   for member in control_members)):
        raise InstallFailure("xdcv_package_maintainer_scripts_present")

    data_result = _bounded_capture(
        ["dpkg-deb", "--fsys-tarfile", str(deb)], timeout=30,
        max_output_bytes=MAX_DATA_TAR_BYTES,
    )
    if data_result.returncode != 0 or data_result.output_too_large:
        data_result.stdout = b""
        data_result.stderr = b""
        raise InstallFailure("xdcv_package_payload_invalid")
    data_stream = io.BytesIO(data_result.stdout)
    try:
        with tarfile.open(fileobj=data_stream, mode="r:") as payload:
            data_members = payload.getmembers()
    except Exception:
        raise InstallFailure("xdcv_package_payload_invalid") from None
    finally:
        data_stream.close()
        data_result.stdout = b""
        data_result.stderr = b""
    if not inspect_data_members(data_members):
        raise InstallFailure("xdcv_package_payload_forbidden")
    return version


def _blocked(blocker: str, mutation: str = "not_started", *,
             server_version: str = "", package_version: str = "",
             archive_sha256: str = "", deb_sha256: str = "",
             apt_failure_class: str = "not_applicable") -> dict[str, Any]:
    return {
        "schema": SCHEMA,
        "observed_at": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "status": "blocked", "blocker": blocker, "mutation": mutation,
        "apt_failure_class": apt_failure_class,
        "server_version": server_version, "package_version": package_version,
        "archive_sha256": archive_sha256, "deb_sha256": deb_sha256,
        "apt_plan": "unknown", "xdcv_executable": "unknown",
        "xorg_unchanged": "unknown", "divert_unchanged": "unknown",
        "services_unchanged": "unknown", "package_delta": "unknown",
    }


def _unknown_apt_hook_families(value: str) -> set[str]:
    # The packaged PackageKit hook only invalidates its update cache. Match
    # the complete command so a different D-Bus call or suffix fails closed.
    packagekit_notify = (
        "/usr/bin/gdbus call --system --dest org.freedesktop.PackageKit "
        "--object-path /org/freedesktop/PackageKit --timeout 4 "
        "--method org.freedesktop.PackageKit.StateHasChanged cache-update > /dev/null; /bin/echo > /dev/null"
    )
    packagekit_guard = (
        "/usr/bin/test -e /usr/share/dbus-1/system-services/org.freedesktop.PackageKit.service && "
        "/usr/bin/test -S /var/run/dbus/system_bus_socket && "
    )
    known = {
        "dpkg::pre-install-pkgs": {"/usr/sbin/dpkg-preconfigure --apt || true"},
        "dpkg::post-invoke": {
            "test -x /usr/lib/needrestart/apt-pinvoke && /usr/lib/needrestart/apt-pinvoke -m u || true",
            "test -x /usr/lib/needrestart/apt-pinvoke && /usr/lib/needrestart/apt-pinvoke || true",
            "if [ -d /var/lib/update-notifier ]; then touch /var/lib/update-notifier/dpkg-run-stamp; fi; /usr/lib/update-notifier/update-motd-updates-available 2>/dev/null || true",
            packagekit_guard + packagekit_notify,
        },
    }
    categories = {
        "/usr/lib/needrestart/apt-pinvoke": "needrestart",
        "/usr/sbin/dpkg-preconfigure": "debconf",
        "/usr/lib/update-notifier/": "update_notifier",
        "/usr/lib/ubuntu-advantage/": "ubuntu_pro",
        "/usr/lib/ubuntu-pro/": "ubuntu_pro",
        "/usr/lib/packagekit/": "packagekit",
        "/usr/bin/gdbus": "dbus_signal",
        "/usr/lib/snapd/": "snapd",
    }
    unknown = set()
    for line in value.splitlines():
        match = re.fullmatch(r'\s*([a-zA-Z0-9:_./-]+) "(.*)";', line)
        if match is None:
            raise InstallFailure("package_hooks_unverified")
        key = match[1].lower().removeprefix("binary::apt-get::")
        command = " ".join(match[2].split())
        family = key.rstrip(":")
        if command and (
            key.startswith(("dpkg::pre-invoke", "dpkg::post-invoke", "dpkg::pre-install-pkgs",
                            "dpkg::options", "dpkg::chroot-directory", "apt::install::",
                            "apt::pre-invoke", "apt::post-invoke", "apt::grab-install"))
            or key == "dir::bin::dpkg" and command != "/usr/bin/dpkg"
        ) and command not in known.get(family, ()):
            names = {category for token, category in categories.items() if token in command}
            unknown.update(names or {"other"})
    return unknown


def _require_default_dpkg_invocation() -> None:
    config_directory = Path("/etc/dpkg/dpkg.cfg.d")
    try:
        extras = sorted(config_directory.iterdir()) if config_directory.is_dir() else []
        inputs = [Path("/etc/dpkg/dpkg.cfg"), *[
            path for path in extras if re.fullmatch(r"[0-9a-zA-Z_-]+", path.name)
        ]]
        if len(inputs) > 32:
            raise InstallFailure("package_hooks_unverified")
        for path in inputs:
            if path.is_symlink() or not path.is_file() or path.stat().st_size > 65536:
                raise InstallFailure("package_hooks_unverified")
            for line in path.read_text(encoding="utf-8").splitlines():
                if re.match(r"^\s*(?:--)?(?:pre-invoke|post-invoke|root|instdir|admindir|force-script-chrootless)(?:\s|=|$)", line):
                    raise InstallFailure("package_hooks_unverified")
    except (OSError, ValueError):
        raise InstallFailure("package_hooks_unverified") from None


def _require_known_package_hooks() -> None:
    """Refuse custom package hooks rather than bypass a local install policy."""
    value = _text(["/usr/bin/apt-config", "dump"], timeout=12)
    if _unknown_apt_hook_families(value):
        raise InstallFailure("package_hooks_unverified")
    _require_default_dpkg_invocation()


def install_nice_xdcv(*, expected_package: tuple[str, str, str, str] | None = None,
                     stage_archive: bool = False) -> dict[str, Any]:
    """Install one matching vendor package, or return a fixed blocker."""
    server_version = package_version = archive_sha256 = deb_sha256 = ""
    mutation = "not_started"
    apt_failure_class = "not_applicable"
    try:
        if stage_archive and expected_package is None:
            raise InstallFailure("xdcv_package_identity_invalid")
        os_release = Path("/etc/os-release").read_text(encoding="utf-8").splitlines()
        if (os_release.count("ID=ubuntu") != 1
                or os_release.count("VERSION_ID=\"24.04\"") != 1):
            raise InstallFailure("ubuntu_version_unsupported")
        if _text(["dpkg", "--print-architecture"]) != "amd64":
            raise InstallFailure("architecture_unsupported")
        server_version = _server_version()
        if expected_package is not None and server_version != expected_package[0]:
            raise InstallFailure("xdcv_package_version_mismatch")
        release = release_from_server_version(server_version)
        package_state, installed_version = _installed_state("nice-xdcv")
        if package_state == "installed":
            if not package_release_matches(server_version, installed_version):
                raise InstallFailure("xdcv_package_version_mismatch")
            if not Path("/usr/bin/Xdcv").is_file() or not os.access("/usr/bin/Xdcv", os.X_OK):
                raise InstallFailure("xdcv_executable_missing", "already_installed")
            return {
                "schema": SCHEMA,
                "observed_at": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
                "status": "already_installed", "blocker": "none", "mutation": "none",
                "apt_failure_class": "not_applicable",
                "server_version": server_version, "package_version": installed_version,
                "archive_sha256": "", "deb_sha256": "", "apt_plan": "not_needed",
                "xdcv_executable": "present", "xorg_unchanged": "not_checked",
                "divert_unchanged": "not_checked", "services_unchanged": "not_checked",
                "package_delta": "not_checked",
            }

        before = _snapshot()
        try:
            with tempfile.TemporaryDirectory(prefix="libfuturo-xdcv-install-") as raw:
                directory = Path(raw)
                archive = directory / release.archive_name
                sidecar = directory / (release.archive_name + ".sha256sum")
                deb = directory / "nice-xdcv.deb"
                _fetch(release.archive_url, archive, max_bytes=MAX_ARCHIVE_BYTES)
                _fetch(release.archive_url + ".sha256sum", sidecar, max_bytes=4096)
                try:
                    expected = parse_checksum(sidecar.read_text(encoding="ascii"), release.archive_name)
                except (OSError, UnicodeError, ValueError):
                    raise InstallFailure("vendor_checksum_invalid") from None
                archive_sha256 = hashlib.sha256(archive.read_bytes()).hexdigest()
                if archive_sha256 != expected:
                    raise InstallFailure("vendor_checksum_mismatch")

                _name, deb_sha256 = _extract_package(archive, deb)
                package_version = _package_metadata(deb, server_version)
                if expected_package is not None:
                    if package_version != expected_package[1]:
                        raise InstallFailure("xdcv_package_version_mismatch")
                    if (archive_sha256, deb_sha256) != expected_package[2:]:
                        raise InstallFailure("vendor_checksum_mismatch")
                apt_command = ["apt-get"]
                if stage_archive:
                    _require_known_package_hooks()
                    cache = directory / "archives"
                    cache.mkdir(mode=0o700)
                    # APT uses this filename for the already-acquired archive.
                    # The unstaged invocation simulated successfully but failed
                    # before unpack. The staged handoff reached the exact DEB.
                    if not re.fullmatch(r"[0-9]{4}\.[0-9]+\.[0-9]+-[0-9]+", package_version):
                        raise InstallFailure("xdcv_package_version_mismatch")
                    staged = cache / f"nice-xdcv_{package_version}_amd64.deb"
                    shutil.copyfile(deb, staged)
                    os.chmod(staged, 0o600)
                    with staged.open("rb") as stream:
                        if hashlib.file_digest(stream, "sha256").hexdigest() != deb_sha256:
                            raise InstallFailure("vendor_checksum_mismatch")
                    config = directory / "apt.conf"
                    config.write_text(
                        'Dir::Etc::Parts "/dev/null";\nDir::Etc::main "/dev/null";\n'
                        'Dir::Etc::SourceList "/dev/null";\nDir::Etc::SourceParts "/dev/null";\n'
                        'Dir::Cache::pkgcache "";\nDir::Cache::srcpkgcache "";\n',
                        encoding="ascii",
                    )
                    apt_command = [
                        "/usr/bin/env", "-i", "PATH=/usr/sbin:/usr/bin:/sbin:/bin", "LC_ALL=C",
                        f"APT_CONFIG={config}", "DEBIAN_FRONTEND=noninteractive",
                        "NEEDRESTART_SUSPEND=1", "/usr/bin/apt-get",
                        "-o", f"Dir::Cache::archives={cache}/",
                    ]
                apt_args = [
                    "--no-download", "--no-install-recommends", "--no-upgrade",
                    "--no-remove", "install", str(deb),
                ]
                simulation = _apt_completed([*apt_command, "--simulate", *apt_args], timeout=120)
                if simulation.returncode != 0 or simulation.output_too_large:
                    apt_failure_class = classify_apt_failure(
                        simulation.stdout, simulation.stderr,
                        output_too_large=simulation.output_too_large,
                    )
                    simulation.stdout = b""
                    simulation.stderr = b""
                    raise InstallFailure(
                        "apt_simulation_failed", apt_failure_class=apt_failure_class,
                    )
                try:
                    parse_apt_plan(simulation.stdout.decode("utf-8"))
                except (UnicodeDecodeError, ValueError):
                    simulation.stdout = b""
                    simulation.stderr = b""
                    raise InstallFailure("apt_plan_not_package_only") from None
                simulation.stdout = b""
                simulation.stderr = b""

                mutation = "started"
                install_result = _apt_completed([*apt_command, "--yes", *apt_args], timeout=600)
                apt_failure_class = (
                    classify_apt_failure(
                        install_result.stdout, install_result.stderr,
                        output_too_large=install_result.output_too_large,
                    )
                    if install_result.returncode != 0
                    else "none"
                )
                install_returncode = install_result.returncode
                install_result.stdout = b""
                install_result.stderr = b""
                after = _snapshot()
                before_rows = set(before["packages"])
                after_rows = set(after["packages"])
                added = after_rows - before_rows
                removed = before_rows - after_rows
                delta_only = (not removed and len(added) == 1
                              and added.pop().split("\t", 1)[0].split(":", 1)[0] == "nice-xdcv")
                xorg_unchanged = before["xorg"] == after["xorg"]
                divert_unchanged = before["divert_sha256"] == after["divert_sha256"]
                services_unchanged = before["services"] == after["services"]
                installed_state, installed_version = _installed_state("nice-xdcv")
                executable = Path("/usr/bin/Xdcv")
                executable_state = "present" if executable.is_file() and os.access(executable, os.X_OK) else "missing"
                if install_returncode != 0:
                    raise InstallFailure(
                        "apt_install_failed", "unknown",
                        apt_failure_class=apt_failure_class,
                    )
                if not delta_only:
                    raise InstallFailure("package_delta_unexpected", "completed")
                if not (xorg_unchanged and divert_unchanged and services_unchanged):
                    raise InstallFailure("guest_invariant_changed", "completed")
                if installed_state != "installed" or installed_version != package_version or executable_state != "present":
                    raise InstallFailure("xdcv_install_verification_failed", "completed")
                return {
                    "schema": SCHEMA,
                    "observed_at": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
                    "status": "installed", "blocker": "none", "mutation": "completed",
                    "apt_failure_class": "none",
                    "server_version": server_version, "package_version": package_version,
                    "archive_sha256": archive_sha256, "deb_sha256": deb_sha256,
                    "apt_plan": "only_nice_xdcv", "xdcv_executable": executable_state,
                    "xorg_unchanged": "yes", "divert_unchanged": "yes",
                    "services_unchanged": "yes", "package_delta": "only_nice_xdcv",
                }
        except InstallFailure as error:
            return _blocked(
                error.blocker, error.mutation if error.mutation != "not_started" else mutation,
                server_version=server_version, package_version=package_version,
                archive_sha256=archive_sha256, deb_sha256=deb_sha256,
                apt_failure_class=(
                    error.apt_failure_class
                    if error.apt_failure_class != "not_applicable" else apt_failure_class
                ),
            )
        except Exception:
            return _blocked(
                "install_failed", "unknown" if mutation != "not_started" else "not_started",
                server_version=server_version, package_version=package_version,
                archive_sha256=archive_sha256, deb_sha256=deb_sha256,
                apt_failure_class=apt_failure_class,
            )
    except InstallFailure as error:
        return _blocked(
            error.blocker, error.mutation if error.mutation != "not_started" else mutation,
            server_version=server_version, package_version=package_version,
            archive_sha256=archive_sha256, deb_sha256=deb_sha256,
            apt_failure_class=(
                error.apt_failure_class
                if error.apt_failure_class != "not_applicable" else apt_failure_class
            ),
        )
    except Exception:
        return _blocked(
            "install_failed", "unknown" if mutation != "not_started" else "not_started",
            server_version=server_version, package_version=package_version,
            archive_sha256=archive_sha256, deb_sha256=deb_sha256,
            apt_failure_class=apt_failure_class,
        )


def main() -> int:
    record = install_nice_xdcv()
    print(json.dumps(record, sort_keys=True, separators=(",", ":")))
    return 0 if record["status"] in {"installed", "already_installed"} else 1


if __name__ == "__main__":
    raise SystemExit(main())

#!/usr/bin/env python3
"""Compare APT's offline archive acquisition with and without the exact local DEB cached."""

from datetime import datetime, timezone
import hashlib
import os
from pathlib import Path
import re
import shutil
import tempfile


def _archive_result(installer, deb: Path, cache: Path, config: Path) -> str:
    # APT reads APT_CONFIG before host configuration. Disabling the host
    # configuration files keeps their hooks out of this acquisition-only run.
    process = installer._apt_completed([
        "/usr/bin/env", "-i", "PATH=/usr/sbin:/usr/bin:/sbin:/bin", "LC_ALL=C",
        f"APT_CONFIG={config}", "DEBIAN_FRONTEND=noninteractive",
        "/usr/bin/apt-get", "--yes", "--download-only", "--no-download",
        "--no-install-recommends", "--no-upgrade", "--no-remove",
        "-o", f"Dir::Cache::archives={cache}/", "install", str(deb),
    ], timeout=45)
    try:
        if process.output_too_large:
            return "output_too_large"
        if process.returncode == 0:
            return "ready"
        output = process.stdout + b"\n" + process.stderr
        if b"Unable to fetch some archives" in output:
            return "archive_unavailable"
        return installer.classify_apt_failure(process.stdout, process.stderr)
    finally:
        process.stdout = process.stderr = b""


def _handoff_result(installer, deb: Path, cache: Path, config: Path, *,
                    staged: Path | None = None) -> str:
    """Run APT to its dpkg handoff, with every package action refused by a stub."""
    stub = cache.parent / "dpkg-read-only-stub"
    trace = cache.parent / "dpkg-action"
    allowed = (str(deb),) if staged is None else (str(deb), str(staged))
    stub.write_text(
        '#!/usr/bin/python3\n'
        'import os, sys\n'
        'from pathlib import Path\n'
        'args = sys.argv[1:]\n'
        'if len(args) == 1 and (args[0] in ("--print-architecture", '
        '"--print-foreign-architectures", "--version") or args[0].startswith("--assert-")):\n'
        '    os.execv("/usr/bin/dpkg", ["/usr/bin/dpkg", *args])\n'
        'if "--unpack" in args:\n'
        '    archives = [arg for arg in args if arg.endswith(".deb")]\n'
        f'    status = "unpack_reached" if len(archives) == 1 and archives[0] in {allowed!r} else "unexpected_unpack"\n'
        'else:\n'
        '    status = "other_dpkg_action"\n'
        'try:\n'
        f'    with Path({str(trace)!r}).open("x", encoding="ascii") as output:\n'
        '        output.write(status)\n'
        'except FileExistsError:\n'
        '    pass\n'
        'sys.exit(93)\n', encoding="utf-8",
    )
    stub.chmod(0o700)
    process = installer._apt_completed([
        "/usr/bin/env", "-i", "PATH=/usr/sbin:/usr/bin:/sbin:/bin", "LC_ALL=C",
        f"APT_CONFIG={config}", "DEBIAN_FRONTEND=noninteractive",
        "/usr/bin/apt-get", "--yes", "--no-download", "--no-install-recommends",
        "--no-upgrade", "--no-remove", "-o", f"Dir::Cache::archives={cache}/",
        "-o", f"Dir::Bin::dpkg={stub}", "-o", f"Dir::Log={cache.parent}/",
        "-o", f"Dir::State::extended_states={cache.parent / 'extended_states'}",
        "install", str(deb),
    ], timeout=45)
    try:
        if trace.exists():
            status = trace.read_text(encoding="ascii")
            if status not in {"unpack_reached", "unexpected_unpack", "other_dpkg_action"}:
                raise installer.InstallFailure("command_output_invalid")
            return status
        if process.output_too_large:
            return "output_too_large"
        if process.returncode == 0:
            return "no_dpkg_action"
        signal = installer.classify_apt_failure(process.stdout, process.stderr)
        if signal == "unknown":
            output = process.stdout + b"\n" + process.stderr
            if b"Sub-process" in output and b"returned an error code" in output:
                return "subprocess_failed"
            if b"Permission denied" in output:
                return "permission_denied"
            if b"No such file or directory" in output:
                return "file_missing"
            if b"Not enough free space" in output or b"enough free space" in output:
                return "storage_unavailable"
        return signal
    finally:
        process.stdout = process.stderr = b""


def probe(installer, expected_package: tuple[str, str, str, str], *,
          handoff_only: bool = False, staged_handoff: bool = False) -> dict[str, str]:
    server, package, archive_digest, deb_digest = expected_package
    result = {
        "schema": "libfuturo.phase8.xdcv-apt-acquisition.v1",
        "observed_at": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "status": "blocked", "blocker": "diagnosis_failed",
        "empty_cache": "not_run", "staged_cache": "not_run",
    }
    if handoff_only:
        result["schema"] = "libfuturo.phase8.xdcv-apt-handoff.v1"
        result.pop("empty_cache")
        result.pop("staged_cache")
        result["handoff"] = "not_run"
    try:
        os_release = Path("/etc/os-release").read_text(encoding="utf-8").splitlines()
        if (os_release.count("ID=ubuntu") != 1
                or os_release.count('VERSION_ID="24.04"') != 1
                or installer._text(["dpkg", "--print-architecture"]) != "amd64"):
            raise installer.InstallFailure("target_platform_mismatch")
        if (not re.fullmatch(r"[0-9]{4}\.[0-9]+\.[0-9]+-[0-9]+", package)
                or not installer.package_release_matches(server, package)
                or not all(re.fullmatch(r"[0-9a-f]{64}", h) for h in (archive_digest, deb_digest))
                or installer._server_version() != server):
            raise installer.InstallFailure("package_binding_mismatch")
        if installer._installed_state("nice-xdcv")[0] != "not_installed":
            raise installer.InstallFailure("package_state_changed")
        release = installer.release_from_server_version(server)
        with tempfile.TemporaryDirectory(prefix="libfuturo-xdcv-acquisition-") as tmp:
            root = Path(tmp)
            archive = root / release.archive_name
            deb = root / "nice-xdcv.deb"
            cache = root / "archives"
            cache.mkdir(mode=0o700)
            config = root / "apt.conf"
            config.write_text(
                'Dir::Etc::Parts "/dev/null";\nDir::Etc::main "/dev/null";\n'
                'Dir::Etc::SourceList "/dev/null";\nDir::Etc::SourceParts "/dev/null";\n'
                'Dir::Cache::pkgcache "";\nDir::Cache::srcpkgcache "";\n'
                'Acquire::Retries "0";\nDebug::NoLocking "true";\n', encoding="ascii",
            )
            installer._fetch(release.archive_url, archive, max_bytes=installer.MAX_ARCHIVE_BYTES)
            with archive.open("rb") as stream:
                if hashlib.file_digest(stream, "sha256").hexdigest() != archive_digest:
                    raise installer.InstallFailure("vendor_checksum_mismatch")
            _, extracted_digest = installer._extract_package(archive, deb)
            if extracted_digest != deb_digest or installer._package_metadata(deb, server) != package:
                raise installer.InstallFailure("package_binding_mismatch")
            if not handoff_only:
                result["empty_cache"] = _archive_result(installer, deb, cache, config)
            staged = None
            if not handoff_only or staged_handoff:
                staged = cache / f"nice-xdcv_{package}_amd64.deb"
                shutil.copyfile(deb, staged)
                os.chmod(staged, 0o600)
                with staged.open("rb") as stream:
                    if hashlib.file_digest(stream, "sha256").hexdigest() != deb_digest:
                        raise installer.InstallFailure("package_binding_mismatch")
            if handoff_only:
                result["handoff"] = _handoff_result(installer, deb, cache, config, staged=staged)
            else:
                result["staged_cache"] = _archive_result(installer, deb, cache, config)
        result.update(status="observed", blocker="none")
    except installer.InstallFailure as exc:
        result["blocker"] = exc.blocker
    except (OSError, ValueError):
        result["blocker"] = "diagnosis_failed"
    return result

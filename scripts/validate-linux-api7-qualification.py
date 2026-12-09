#!/usr/bin/env python3
"""Validate the local, exact-source API 7 A78 and DMG qualification evidence."""

from __future__ import annotations

import copy
import hashlib
import json
import os
import pathlib
import re
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET


class InvalidEvidence(Exception):
    pass


EXPECTED = {
    "a78": {
        "profile": "muhtari-ntsc-v1",
        "configuration": "muhtari-ntsc-joystick-default",
        "core_origin": "https://github.com/szTheory/muhtari.git",
        "core_version": "0.10.0",
        "core_revision": "d5fd241e3f4d701d73867cc2e465c56a6fe6793d",
        "fixture_bytes": 16512,
        "fixture_sources": (
            "tests/installed-consumer/muhtari_session.c",
            "tests/installed-consumer/muhtari_fixture.h",
            "tests/installed-consumer/muhtari_oracle.h",
            "cmake/ExpectMuhtariOracleFailure.cmake",
        ),
        "archives": {"liblibfuturo.a", "libmuhtari.a", "libnesturbator.a"},
        "source_tests": {
            "muhtari_session",
            "muhtari_load_refusals",
            "muhtari_frame_boundaries",
            "muhtari_oracle_negative_control",
        },
        "installed_tests": {
            "muhtari_installed_consumer",
            "muhtari_installed_load_refusals",
            "muhtari_installed_frame_boundaries",
            "muhtari_installed_oracle_negative_control",
        },
        "capabilities": {
            "logical_input": True,
            "bounded_execution": True,
            "software_video": True,
            "audio": True,
            "in_memory_media_copy": False,
            "snapshot": False,
            "hardware_video": False,
            "concurrent_use": False,
        },
    },
    "dmg": {
        "profile": "gabbaboy-dmg-v1",
        "configuration": "gabbaboy-dmg-default",
        "core_origin": "https://github.com/szTheory/gabbaboy.git",
        "core_version": "0.3.0",
        "core_revision": "a3f3390451f9a893aa47475f15a722ada86daaa6",
        "fixture_bytes": 32768,
        "fixture_sources": (
            "tests/installed-consumer/gabbaboy_session.c",
            "tests/installed-consumer/gabbaboy_fixture.h",
            "tests/installed-consumer/gabbaboy_oracle.h",
            "cmake/ExpectGabbaBoyOracleFailure.cmake",
        ),
        "archives": {
            "liblibfuturo.a",
            "libgabbaboy_core.a",
            "libnesturbator.a",
        },
        "source_tests": {
            "gabbaboy_source_session",
            "gabbaboy_source_input_stop",
            "gabbaboy_source_refusals",
            "gabbaboy_source_boundaries",
            "gabbaboy_source_battery_media",
            "gabbaboy_source_battery_refusals",
            "gabbaboy_source_battery_oracle_controls",
        },
        "installed_tests": {
            "gabbaboy_installed_session",
            "gabbaboy_installed_input_stop",
            "gabbaboy_installed_refusals",
            "gabbaboy_installed_boundaries",
            "gabbaboy_installed_battery_media",
            "gabbaboy_installed_battery_refusals",
            "gabbaboy_installed_battery_oracle_controls",
        },
        "capabilities": {
            "logical_input": True,
            "bounded_execution": True,
            "software_video": True,
            "audio": True,
            "in_memory_media_copy": True,
            "snapshot": True,
            "hardware_video": False,
            "concurrent_use": False,
        },
    },
}


def require(condition: bool, message: str) -> None:
    if not condition:
        raise InvalidEvidence(message)


def read_json(path: pathlib.Path):
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        raise InvalidEvidence(f"cannot read JSON evidence {path}: {exc}") from exc


def read_pairs(path: pathlib.Path) -> dict[str, str]:
    result: dict[str, str] = {}
    try:
        lines = path.read_text(encoding="utf-8").splitlines()
    except OSError as exc:
        raise InvalidEvidence(f"cannot read evidence {path}: {exc}") from exc
    for line in lines:
        if "=" not in line:
            continue
        key, value = line.split("=", 1)
        require(key not in result, f"duplicate key {key!r} in {path}")
        result[key] = value
    return result


def valid_sha(value: object) -> bool:
    return isinstance(value, str) and re.fullmatch(r"[0-9a-f]{64}", value) is not None


def valid_commit(value: object) -> bool:
    return isinstance(value, str) and re.fullmatch(r"[0-9a-f]{40}|[0-9a-f]{64}", value) is not None


def current_input_fingerprint(root: pathlib.Path) -> str:
    helper = root / "scripts/source-worktree-fingerprint.sh"
    command = '. "$1"; source_worktree_fingerprint "$2"'
    try:
        result = subprocess.run(["sh", "-c", command, "api7-fingerprint", str(helper), str(root)],
                                check=True, capture_output=True, text=True)
    except (OSError, subprocess.CalledProcessError) as exc:
        raise InvalidEvidence(f"cannot recompute selected build-input fingerprint: {exc}") from exc
    digest = result.stdout.strip()
    require(valid_sha(digest), "selected build-input fingerprint is not one SHA-256 value")
    return digest


def sha_file(path: pathlib.Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def read_sha_line(path: pathlib.Path) -> str:
    try:
        rows = path.read_text(encoding="utf-8").splitlines()
    except OSError as exc:
        raise InvalidEvidence(f"cannot read digest {path}: {exc}") from exc
    require(len(rows) == 1, f"expected one SHA-256 line in {path}")
    digest = rows[0].split(maxsplit=1)[0]
    require(valid_sha(digest), f"invalid SHA-256 in {path}")
    return digest


def newest_run(evidence: pathlib.Path, name: str) -> tuple[str, pathlib.Path, dict[str, str]]:
    status_name = f"{name}-status.txt"
    prefix = f"linux-api7-{name}-"
    attempts: set[str] = set()
    for path in evidence.iterdir():
        if path.is_dir() and path.name.startswith(prefix):
            attempts.add(path.name)
        elif path.is_file() and path.name.startswith(prefix) and path.name.endswith("-preflight.json"):
            suffix = "-preflight.json"
            run_id = path.name[: -len(suffix)]
            attempts.add(run_id)
    require(bool(attempts), f"no retained {name} qualification attempt exists")
    def run_start_key(run_id: str) -> tuple[str, int]:
        match = re.fullmatch(rf"linux-api7-{re.escape(name)}-(\d{{8}}T\d{{6}}Z)-(\d+)", run_id)
        require(match is not None, f"invalid {name} run ID timestamp: {run_id!r}")
        assert match is not None
        return match.group(1), int(match.group(2))

    latest_id = max(attempts, key=run_start_key)
    preflight_path = evidence / f"{latest_id}-preflight.json"
    require(preflight_path.is_file(), f"latest {name} attempt {latest_id} has no run-scoped preflight record")
    preflight = read_json(preflight_path)
    require(preflight.get("run_id") == latest_id, f"latest {name} preflight run ID does not match its file")
    require(preflight.get("status") == "supported", f"latest {name} preflight is {preflight.get('status')!r}")
    run = evidence / latest_id
    require(run.is_dir() and (run / status_name).is_file(),
            f"latest {name} attempt {latest_id} has no completed route status")
    status = read_pairs(run / status_name)
    require(status.get("run_id") == latest_id and run.name == latest_id,
            f"latest {name} report run ID does not match directory")
    require(status.get("status") == "passed", f"latest {name} attempt is {status.get('status')!r}")
    return latest_id, run, status


def digest_manifest(path: pathlib.Path, expected_sources: tuple[str, ...], root: pathlib.Path) -> dict[str, str]:
    values: dict[str, str] = {}
    try:
        lines = path.read_text(encoding="utf-8").splitlines()
    except OSError as exc:
        raise InvalidEvidence(f"cannot read fixture/oracle source digests {path}: {exc}") from exc
    for line in lines:
        fields = line.split(maxsplit=1)
        require(len(fields) == 2 and valid_sha(fields[0]), f"invalid source digest line in {path}")
        source_path = fields[1].lstrip("* ")
        suffix = next((item for item in expected_sources if source_path.endswith(item)), None)
        require(suffix is not None and suffix not in values, f"unexpected or duplicate fixture source {source_path!r}")
        require(sha_file(root / suffix) == fields[0], f"fixture source digest does not match current file {suffix}")
        values[suffix] = fields[0]
    require(set(values) == set(expected_sources), f"incomplete fixture/oracle source digest manifest: {path}")
    return values


def archive_map(path: pathlib.Path) -> dict[str, str]:
    value = read_json(path)
    records = value.get("archives") if isinstance(value, dict) else None
    require(isinstance(records, list), f"archive map missing in {path}")
    result: dict[str, str] = {}
    for record in records:
        require(isinstance(record, dict), f"invalid archive record in {path}")
        archive = pathlib.Path(str(record.get("path", ""))).name
        digest = record.get("sha256")
        require(bool(archive) and archive not in result and valid_sha(digest), f"invalid archive identity in {path}")
        result[archive] = digest
    return result


def test_names(path: pathlib.Path) -> list[str]:
    value = read_json(path)
    names = [str(item.get("name", "")) for item in value.get("tests", [])]
    require(len(names) == len(set(names)), f"duplicate CTest inventory entries in {path}")
    return names


def validate_test_route(run: pathlib.Path, prefix: str, expected: set[str]) -> dict:
    inventory = test_names(run / f"{prefix}-ctest.inventory.json")
    require(set(inventory) == expected, f"{prefix} inventory differs from the exact allowlist")
    try:
        junit = ET.parse(run / f"{prefix}-ctest.junit.xml").getroot()
        log = (run / f"{prefix}-ctest.log").read_text(encoding="utf-8", errors="replace")
    except (OSError, ET.ParseError) as exc:
        raise InvalidEvidence(f"cannot parse {prefix} test results: {exc}") from exc
    cases = [case.get("name", "") for case in junit.iter("testcase")]
    require(len(cases) == len(set(cases)) and set(cases) == expected,
            f"{prefix} JUnit cases differ from the exact allowlist")
    for suite in [junit, *junit.iter("testsuite")]:
        if suite.tag in ("testsuite", "testsuites"):
            require(all(int(suite.get(key, "0")) == 0 for key in ("failures", "errors", "skipped")),
                    f"{prefix} JUnit has failed, errored, or skipped tests")
    rows = re.findall(
        r"^\s*\d+/\d+\s+Test\s+#\d+:\s+([A-Za-z0-9_.-]+)\s+\.+\s*(Passed|Failed|Not Run)(?:\s|$)",
        log,
        re.M,
    )
    require(len(rows) == len(expected) and {name for name, _ in rows} == expected and
            all(result == "Passed" for _, result in rows),
            f"{prefix} CTest log does not contain exactly the selected passing tests")
    return {"status": "passed", "tests": sorted(expected)}


def route_record(root: pathlib.Path, evidence: pathlib.Path, name: str) -> dict:
    spec = EXPECTED[name]
    run_id, run, status = newest_run(evidence, name)
    prefix = "a78" if name == "a78" else "dmg"
    route = read_pairs(run / f"{prefix}-source-route.txt")
    identity = read_pairs(run / f"{prefix}-source-worktree-identity.txt")
    preflight = read_json(run / f"{prefix}-preflight.json")
    run_preflight = read_json(evidence / f"{run_id}-preflight.json")
    toolchain_path = run / "toolchain-image-and-packages.txt"
    toolchain = read_pairs(toolchain_path)
    versions_path = run / ("tool-versions.txt" if name == "a78" else "dmg-tool-versions.txt")
    versions = read_pairs(versions_path)

    require(status.get("profile") == spec["profile"], f"{name} profile identity mismatch")
    require(status.get("configuration") == spec["configuration"], f"{name} configuration mismatch")
    require(status.get("core_origin") == spec["core_origin"] and
            status.get("core_version") == spec["core_version"] and
            status.get("core_revision") == spec["core_revision"], f"{name} core source identity mismatch")
    require(status.get("api_revision") == "7", f"{name} API revision is not 7")
    require(status.get("fixture_identity") == "matched" and
            status.get("archive_identities") == "matched" and
            status.get("package_metadata") == "matched",
            f"{name} fixture, package, or archive comparison is not marked matched")
    require(status.get("hosted") == "not-run" and status.get("desktop") == "not-run" and
            status.get("hardware") == "not-run", f"{name} route overstates external qualification")
    if name == "dmg":
        require(status.get("save_lifecycle") == "not-run", "DMG save lifecycle must remain not-run")
    require(preflight == run_preflight and preflight.get("status") == "supported" and
            preflight.get("run_id") == run_id and
            preflight.get("runner_scope") == "local-host-docker-unix" and
            preflight.get("docker_endpoint_kind") == "unix" and
            preflight.get("docker_context_name") == status.get("docker_context_name"),
            f"{name} local Docker preflight identity mismatch")
    daemon_platform = preflight.get("docker_daemon_platform")
    if daemon_platform in ("linux/aarch64", "linux/arm64"):
        expected_execution_mode = "emulated"
    elif daemon_platform in ("linux/amd64", "linux/x86_64"):
        expected_execution_mode = "native"
    else:
        raise InvalidEvidence(f"{name} Docker daemon platform is unsupported: {daemon_platform!r}")
    require(preflight.get("image_id") == "sha256:7da97f743f397971f35dd21cd2d19a7da070a150e0cfa3eda559e71891ec7533" and
            preflight.get("image_platform") == "linux/amd64" and
            preflight.get("target_os") == "ubuntu" and preflight.get("target_version") == "24.04" and
            preflight.get("target_arch") == "x86_64" and
            preflight.get("execution_mode") == expected_execution_mode and
            status.get("execution") == f"local-{expected_execution_mode}-Ubuntu-24.04-x86_64" and
            preflight.get("network") == "none" and preflight.get("rootfs") == "read-only" and
            preflight.get("checkout_read_denied") is True and preflight.get("build_read_denied") is True and
            preflight.get("stage_read_denied") is True,
            f"{name} preflight target or isolation fields contradict the route status")
    require(status.get("docker_endpoint_kind") == "unix" and status.get("runner_scope") == "local-host-docker-unix",
            f"{name} route is not bound to a local Unix Docker endpoint")
    require(toolchain.get("toolchain_platform") == "linux/amd64" and
            toolchain.get("provisioner") == "apt-from-signed-Ubuntu-repositories" and
            toolchain.get("base_image_id") == "sha256:7da97f743f397971f35dd21cd2d19a7da070a150e0cfa3eda559e71891ec7533",
            f"{name} toolchain record is missing or unexpected")
    require(set(versions) == {"cmake", "ctest", "ninja", "compiler", "git"} and
            all(versions.values()), f"{name} compiler/tool versions are incomplete")

    expected_tests_source = spec["source_tests"]
    expected_tests_installed = spec["installed_tests"]
    source_test_prefix = f"{prefix}-source"
    installed_test_prefix = f"{prefix}-relocated"
    source_results = validate_test_route(run, source_test_prefix, expected_tests_source)
    installed_results = validate_test_route(run, installed_test_prefix, expected_tests_installed)
    require(status.get("source_tests") == f"{len(expected_tests_source)}/{len(expected_tests_source)}-passed" and
            status.get("relocated_tests") == f"{len(expected_tests_installed)}/{len(expected_tests_installed)}-passed",
            f"{name} status test counts conflict with the exact inventories")
    source_log = (run / f"{source_test_prefix}-ctest.log").read_text(encoding="utf-8", errors="replace")
    installed_log = (run / f"{installed_test_prefix}-ctest.log").read_text(encoding="utf-8", errors="replace")
    if name == "a78":
        media_marker = ("muhtari_media_capability: default-copy=unsupported "
                        "default-import=unsupported outputs=untouched result=pass")
        require(media_marker in source_log and media_marker in installed_log,
                "A78 default media refusal marker is missing from a source or relocated run")
        media = {"default_copy": "unsupported", "default_import": "unsupported",
                 "refusal_output_mutation": "none"}
    else:
        battery_marker = "gabbaboy_source_battery_media: extent=8192 checkpoints=erased,0,1,restore-1,2 result=pass"
        require(battery_marker in source_log and battery_marker in installed_log,
                "DMG exact battery extent/checkpoint evidence is missing from a source or relocated run")
        media = {"copy": "supported", "import": "supported",
                 "identity": "gabbaboy-dmg-mbc1-battery-v1",
                 "fixture_bytes": 32768, "battery_extent_bytes": 8192,
                 "scope": "the selected generated cartridge only"}

    fixture_identity = read_pairs(run / f"{prefix}-fixture-identity.txt")
    fixture_comparison = read_pairs(run / f"{prefix}-fixture-comparison.txt")
    fixture_sha = fixture_identity.get("fixture_sha256", "")
    require(fixture_identity.get("fixture_bytes") == str(spec["fixture_bytes"]) and
            valid_sha(fixture_sha), f"{name} fixture size or digest is invalid")
    relocated_fixture = read_sha_line(run / f"{prefix}-relocated-fixture.sha256")
    require(fixture_comparison.get("status") == "matched" and
            fixture_comparison.get("fixture_bytes") == str(spec["fixture_bytes"]) and
            fixture_comparison.get("source_fixture_sha256") == fixture_sha and
            fixture_comparison.get("relocated_fixture_sha256") == relocated_fixture == fixture_sha,
            f"{name} source and relocated fixture identities differ")

    source_binary = read_sha_line(run / f"{prefix}-source-consumer.sha256")
    installed_binary = read_sha_line(run / f"{prefix}-relocated-consumer.sha256")
    require(status.get("source_consumer_sha256") == source_binary and
            status.get("relocated_consumer_sha256") == installed_binary,
            f"{name} consumer binary digests do not match the status record")

    source_package = run / f"{prefix}-source-package-metadata.json"
    installed_package = run / f"{prefix}-relocated-package-metadata.json"
    source_package_json = read_json(source_package)
    installed_package_json = read_json(installed_package)
    require(source_package.read_bytes() == installed_package.read_bytes() and
            source_package_json == installed_package_json and
            source_package_json.get("schema") == "libfuturo-cmake-package-metadata-v1",
            f"{name} source and relocated package metadata differ")
    package_files = source_package_json.get("files", [])
    package_names = {pathlib.Path(item.get("path", "")).name for item in package_files}
    require({"libfuturoConfig.cmake", "libfuturoConfigVersion.cmake", "libfuturoTargets.cmake"}
            .issubset(package_names), f"{name} package metadata manifest is incomplete")
    for item in package_files:
        require(valid_sha(item.get("sha256")), f"{name} package metadata digest is invalid")

    source_archives = archive_map(run / f"{prefix}-source-archives.json")
    installed_archives = archive_map(run / f"{prefix}-relocated-archives.json")
    require(set(source_archives) == set(installed_archives) == spec["archives"] and
            source_archives == installed_archives and status.get("archive_identities") == "matched",
            f"{name} linked archive maps differ or are incomplete")
    comparison = read_json(run / f"{prefix}-archive-comparison.json")
    require(comparison.get("status") == "matched" and comparison.get("source_archives") == source_archives and
            comparison.get("relocated_archives") == installed_archives,
            f"{name} archive comparison report disagrees")

    worktree = identity.get("source_commit")
    fingerprint = identity.get("source_fingerprint_after_relocated_route")
    require(valid_commit(worktree) and valid_sha(fingerprint) and
            identity.get("source_fingerprint_before") == fingerprint and
            identity.get("source_fingerprint_after_source_route") == fingerprint and
            status.get("source_commit") == worktree and status.get("source_fingerprint") == fingerprint and
            route.get("source_commit") == worktree and route.get("container_git_commit") == worktree and
            route.get("core_origin") == spec["core_origin"] and
            route.get("core_version") == spec["core_version"] and
            route.get("core_revision") == spec["core_revision"] and
            route.get("profile") == spec["profile"] and
            route.get("configuration") == spec["configuration"] and route.get("api_revision") == "7" and
            route.get("fixture_bytes") == str(spec["fixture_bytes"]) and
            route.get("fixture_sha256") == fixture_sha and route.get("source_consumer_sha256") == source_binary and
            route.get("run_id") == run_id, f"{name} source or fingerprint binding is inconsistent")

    builder_sources = digest_manifest(
        run / f"{prefix}-fixture-builder-oracle-source-sha256.txt",
        spec["fixture_sources"],
        root,
    )
    return {
        "run_id": run_id,
        "evidence_path": str(run.relative_to(evidence.parent)),
        "source_commit": worktree,
        "source_fingerprint": fingerprint,
        "execution": status["execution"],
        "docker_context": status["docker_context_name"],
        "preflight": {key: preflight[key] for key in (
            "schema", "status", "run_id", "runner_scope", "docker_context_name", "docker_endpoint_kind", "docker_daemon_platform",
            "image_id", "image_platform", "target_os", "target_version", "target_arch", "execution_mode",
            "network", "rootfs", "allowlist_mounts", "probe_read", "checkout_read_denied", "build_read_denied",
            "stage_read_denied", "tool_install", "source_fetch")},
        "toolchain": {"base_image_id": toolchain["base_image_id"],
                      "toolchain_image_id": toolchain.get("toolchain_image_id", ""),
                      "platform": toolchain["toolchain_platform"],
                      "provisioner": toolchain["provisioner"],
                      "record_sha256": sha_file(toolchain_path),
                      "versions": versions},
        "core": {"origin": spec["core_origin"], "version": spec["core_version"], "revision": spec["core_revision"]},
        "profile": spec["profile"],
        "configuration": spec["configuration"],
        "api_revision": 7,
        "fixture": {"bytes": spec["fixture_bytes"], "sha256": fixture_sha,
                    "builder_oracle_source_sha256": builder_sources},
        "binaries": {"source_consumer_sha256": source_binary,
                     "relocated_consumer_sha256": installed_binary},
        "package_metadata": {"matched": True, "manifest_sha256": sha_file(source_package),
                             "files": package_files},
        "archives": source_archives,
        "routes": {"source": source_results, "relocated": installed_results},
        "capabilities": spec["capabilities"],
        "media": media,
        "hosted": "not-run",
        "desktop": "not-run",
        "hardware": "not-run",
        "save_lifecycle": "not-run" if name == "dmg" else "not-applicable",
    }


def report_target(a78: dict, dmg: dict) -> dict:
    mode = a78["preflight"]["execution_mode"]
    require(mode == dmg["preflight"]["execution_mode"],
            "A78 and DMG runs used different Docker execution modes")
    execution = {
        "emulated": "local Docker linux/amd64 under emulation",
        "native": "local Docker linux/amd64 native execution",
    }
    require(mode in execution, "unsupported Docker execution mode")
    return {"os": "Ubuntu", "version": "24.04", "architecture": "x86_64",
            "execution": execution[mode]}


def validate_report(report: dict, root: pathlib.Path, evidence: pathlib.Path) -> None:
    require(report.get("schema") == "libfuturo-api7-profile-qualification-v1", "unexpected report schema")
    require(report.get("status") == "passed", "qualification report status is not passed")
    try:
        head = subprocess.run(["git", "-C", str(root), "rev-parse", "HEAD"], check=True,
                              capture_output=True, text=True).stdout.strip()
    except (OSError, subprocess.CalledProcessError) as exc:
        raise InvalidEvidence(f"cannot read current source commit: {exc}") from exc
    require(report.get("source_commit") == head and valid_commit(head), "report source commit differs from this checkout")
    require(report.get("source_fingerprint") == current_input_fingerprint(root),
            "report source fingerprint differs from the current selected build inputs")
    profiles = report.get("profiles")
    require(isinstance(profiles, dict) and set(profiles) == set(EXPECTED), "report must contain exactly A78 and DMG")
    for name, spec in EXPECTED.items():
        current = route_record(root, evidence, name)
        recorded = profiles[name]
        for field in ("run_id", "evidence_path", "source_commit", "source_fingerprint", "execution", "docker_context", "preflight",
                      "core", "profile", "configuration", "api_revision", "fixture", "binaries", "toolchain",
                      "package_metadata", "archives", "routes", "capabilities", "hosted", "desktop", "hardware",
                      "media", "save_lifecycle"):
            require(recorded.get(field) == current[field], f"{name} report field {field!r} conflicts with retained evidence")
        require(recorded["profile"] == spec["profile"] and recorded["configuration"] == spec["configuration"],
                f"{name} profile tuple is not the selected tuple")
        require(recorded["source_commit"] == report["source_commit"], f"{name} source commit differs from report")
        require(recorded["routes"]["source"]["status"] == "passed" and
                recorded["routes"]["relocated"]["status"] == "passed", f"{name} route result is not passed")
    require(profiles["a78"]["source_fingerprint"] == profiles["dmg"]["source_fingerprint"],
            "A78 and DMG were not built from the same selected source fingerprint")
    require(report.get("source_fingerprint") == profiles["a78"]["source_fingerprint"],
            "report source fingerprint differs from the qualified source routes")
    require(profiles["a78"]["docker_context"] == profiles["dmg"]["docker_context"],
            "A78 and DMG runs used different Docker contexts")
    require(report.get("target") == report_target(profiles["a78"], profiles["dmg"]),
            "report target identity is incorrect")
    coverage = report.get("coverage")
    require(isinstance(coverage, list) and len(coverage) == 11 and
            sum(item.get("decision") == "INTEGRATE" for item in coverage) == 7 and
            all(item.get("status") == "passed" for item in coverage if item.get("decision") == "INTEGRATE"),
            "coverage report must retain seven passed API integrations and four explicit opt-outs")
    require(report.get("limitations") == {
        "hosted_ci": "not-run",
        "native_linux_desktop_window_picker_audio": "not-run",
        "hardware": "not-run",
        "dmg_save_lifecycle": "not-run",
        "dmg_snapshot_lifecycle": "not-run",
        "firefox_v2_2": "one-attempt stop preserved; no retry",
        "browser_host_v2_3": "native Chrome remains stopped while Keychain prompt attribution is unknown",
    }, "report limitations must preserve every unrun route and safety stop")


def coverage_rows() -> list[dict]:
    integrated = [
        ("lf_get_profile", ["muhtari_session", "gabbaboy_source_session"],
         ["muhtari_installed_consumer", "gabbaboy_installed_session"]),
        ("lf_get_capability", ["muhtari_session", "gabbaboy_source_session"],
         ["muhtari_installed_consumer", "gabbaboy_installed_session"]),
        ("lf_create / lf_destroy", ["muhtari_session", "gabbaboy_source_session"],
         ["muhtari_installed_consumer", "gabbaboy_installed_session"]),
        ("lf_set_input", ["muhtari_session", "gabbaboy_source_session", "gabbaboy_source_input_stop"],
         ["muhtari_installed_consumer", "gabbaboy_installed_session", "gabbaboy_installed_input_stop"]),
        ("lf_load", ["muhtari_session", "muhtari_load_refusals", "muhtari_frame_boundaries",
                      "gabbaboy_source_session", "gabbaboy_source_refusals", "gabbaboy_source_boundaries"],
         ["muhtari_installed_consumer", "muhtari_installed_load_refusals", "muhtari_installed_frame_boundaries",
          "gabbaboy_installed_session", "gabbaboy_installed_refusals", "gabbaboy_installed_boundaries"]),
        ("lf_advance", ["muhtari_session", "muhtari_frame_boundaries", "gabbaboy_source_session",
                        "gabbaboy_source_input_stop", "gabbaboy_source_boundaries"],
         ["muhtari_installed_consumer", "muhtari_installed_frame_boundaries", "gabbaboy_installed_session",
          "gabbaboy_installed_input_stop", "gabbaboy_installed_boundaries"]),
        ("lf_copy_media / lf_import_media", ["muhtari_session", "gabbaboy_source_session",
                                              "gabbaboy_source_battery_media", "gabbaboy_source_battery_refusals"],
         ["muhtari_installed_consumer", "gabbaboy_installed_session",
          "gabbaboy_installed_battery_media", "gabbaboy_installed_battery_refusals"]),
    ]
    rows = [{"capability": name, "decision": "INTEGRATE", "status": "passed",
             "source_tests": source, "relocated_tests": relocated} for name, source, relocated in integrated]
    rows.extend([
        {"capability": "lf_get_snapshot_size / lf_capture_snapshot / lf_restore_snapshot",
         "decision": "OPT-OUT", "status": "not-run",
         "reason": "Snapshot lifecycle is outside Phase 7. A78 reports snapshot unsupported; DMG reports snapshot supported, but size/capture/restore behavior was not exercised."},
        {"capability": "lf_create_options custom allocators", "decision": "OPT-OUT", "status": "not-run",
         "reason": "Both routes use the documented default allocator; custom allocation and failure injection are separate coverage."},
        {"capability": "LF_CAP_HARDWARE_VIDEO", "decision": "OPT-OUT", "status": "unsupported",
         "reason": "Both selected software-only profiles report hardware video unsupported."},
        {"capability": "LF_CAP_CONCURRENT_USE", "decision": "OPT-OUT", "status": "unsupported",
         "reason": "Both selected routes serialize an instance and report concurrent use unsupported."},
    ])
    return rows


def reject_mutations(report: dict, root: pathlib.Path, evidence: pathlib.Path) -> dict[str, str]:
    def mutate_source_fingerprint(item: dict) -> None:
        item["source_fingerprint"] = "4" * 64
        for profile in item["profiles"].values():
            profile["source_fingerprint"] = "4" * 64

    mutations = {
        "fixture": lambda item: item["profiles"]["dmg"]["fixture"].update(sha256="0" * 64),
        "binary": lambda item: item["profiles"]["dmg"]["binaries"].update(relocated_consumer_sha256="1" * 64),
        "package": lambda item: item["profiles"]["dmg"]["package_metadata"].update(manifest_sha256="2" * 64),
        "source": lambda item: item["profiles"]["a78"].update(source_commit="3" * 40),
        "source_fingerprint": mutate_source_fingerprint,
        "profile": lambda item: item["profiles"]["dmg"].update(profile="gabbaboy-cgb-v1"),
        "preflight_target": lambda item: item["profiles"]["dmg"]["preflight"].update(target_arch="arm64"),
        "report_execution": lambda item: item["target"].update(execution="unknown"),
        "result": lambda item: item["profiles"]["dmg"]["routes"]["relocated"].update(status="failed"),
    }
    results: dict[str, str] = {}
    for name, mutate in mutations.items():
        candidate = copy.deepcopy(report)
        mutate(candidate)
        try:
            validate_report(candidate, root, evidence)
        except InvalidEvidence:
            results[name] = "rejected"
        else:
            raise InvalidEvidence(f"contradictory {name} mutation was accepted")
    require(latest_attempt_failure_is_detected(), "newer incomplete-attempt control was not rejected")
    results["latest_attempt"] = "rejected"
    return results


def latest_attempt_failure_is_detected() -> bool:
    with tempfile.TemporaryDirectory(prefix="libfuturo-latest-attempt-control-") as temp:
        evidence = pathlib.Path(temp)
        older = "linux-api7-a78-20260101T000000Z-100"
        newer = "linux-api7-a78-20260101T000001Z-101"
        older_dir = evidence / older
        older_dir.mkdir()
        (older_dir / "a78-status.txt").write_text(
            f"status=passed\nrun_id={older}\n", encoding="utf-8")
        (evidence / f"{older}-preflight.json").write_text(
            json.dumps({"status": "supported", "run_id": older}), encoding="utf-8")
        newer_preflight = evidence / f"{newer}-preflight.json"
        newer_preflight.write_text(
            json.dumps({"status": "unsupported", "run_id": newer}), encoding="utf-8")
        os.utime(older_dir, ns=(3_000_000_000, 3_000_000_000))
        os.utime(evidence / f"{older}-preflight.json", ns=(3_000_000_000, 3_000_000_000))
        os.utime(newer_preflight, ns=(2_000_000_000, 2_000_000_000))
        try:
            newest_run(evidence, "a78")
        except InvalidEvidence:
            return True
    return False


def main() -> int:
    if len(sys.argv) != 3:
        print("usage: validate-linux-api7-qualification.py WORKSPACE_ROOT EVIDENCE_DIR", file=sys.stderr)
        return 2
    root, evidence = map(pathlib.Path, sys.argv[1:])
    root = root.resolve()
    evidence = evidence.resolve()
    phase = evidence.parent
    try:
        a78 = route_record(root, evidence, "a78")
        dmg = route_record(root, evidence, "dmg")
        require(a78["source_commit"] == dmg["source_commit"], "profiles do not share one LibFuturo source commit")
        require(a78["source_fingerprint"] == dmg["source_fingerprint"], "profiles do not share one build-input fingerprint")
        report = {
            "schema": "libfuturo-api7-profile-qualification-v1",
            "status": "passed",
            "source_commit": a78["source_commit"],
            "source_fingerprint": a78["source_fingerprint"],
            "target": report_target(a78, dmg),
            "profiles": {"a78": a78, "dmg": dmg},
            "coverage": coverage_rows(),
            "limitations": {
                "hosted_ci": "not-run",
                "native_linux_desktop_window_picker_audio": "not-run",
                "hardware": "not-run",
                "dmg_save_lifecycle": "not-run",
                "dmg_snapshot_lifecycle": "not-run",
                "firefox_v2_2": "one-attempt stop preserved; no retry",
                "browser_host_v2_3": "native Chrome remains stopped while Keychain prompt attribution is unknown",
            },
        }
        validate_report(report, root, evidence)
        report["mutation_controls"] = reject_mutations(report, root, evidence)
        validate_report(report, root, evidence)
        require(set(report["mutation_controls"]) == {
                    "fixture", "binary", "package", "source", "source_fingerprint", "profile",
                    "preflight_target", "report_execution", "result", "latest_attempt"}
                and all(value == "rejected" for value in report["mutation_controls"].values()),
                "contradiction mutation controls are incomplete")
        report_path = phase / "07-QUALIFICATION.json"
        report_path.write_text(json.dumps(report, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    except (InvalidEvidence, OSError) as exc:
        print(f"evidence validation failed: {exc}", file=sys.stderr)
        return 1
    print(f"validated exact A78 and DMG local evidence: {report_path}")
    print("contradiction controls rejected identity, target, result, and latest-attempt mutations")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

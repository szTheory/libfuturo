#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Write local-only source and product identity evidence for the macOS app."""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import plistlib
import re
import subprocess
import sys
from datetime import datetime, timezone
from pathlib import Path


PROFILE = "muhtari-ntsc-v1"
EXPECTED_API = "7"
EXPECTED_APP_ID = "org.libfuturo.player"
EXPECTED_VERSION = "0.2.0"
EXECUTABLE = "libfuturo_player"
NOTICE_PATHS = (
    "Resources/Notices/LibFuturo/LICENSE",
    "Resources/Notices/Muhtari/LICENSE",
    "Resources/Notices/Muhtari/THIRD-PARTY-NOTICES.md",
    "Resources/Notices/MUHTARI-PALETTE-NOTICES.md",
)
REQUIRED_JOB = "macOS arm64 native checks"
WORKFLOW_PATH = ".github/workflows/native.yml"
REQUIRED_NATIVE_COMMANDS = (
    "./scripts/check.sh",
    "./scripts/check-macos-player.sh --build",
    "./scripts/check-macos-player.sh --package --skip-launch",
    "bash tests/installed-macos-host/check-product-archive-controls.sh",
    "./scripts/check-macos-player.sh --tests 'product_bundle_boundary|product_bundle_boundary_controls'",
    "./scripts/check-macos-player.sh --docs",
    "./scripts/check-macos-player.sh --tests '^host_dmg_audio$' --repeat 100",
)


class EvidenceError(Exception):
    pass


def run(args: list[str], *, cwd: Path | None = None, check: bool = True) -> subprocess.CompletedProcess[str]:
    try:
        result = subprocess.run(args, cwd=cwd, capture_output=True, text=True, check=False)
    except OSError as error:
        raise EvidenceError(f"required local tool is unavailable: {Path(args[0]).name}") from error
    if check and result.returncode != 0:
        raise EvidenceError(f"required local evidence command failed: {Path(args[0]).name}")
    return result


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as source:
        for block in iter(lambda: source.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def cache_values(path: Path) -> dict[str, str]:
    values: dict[str, str] = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        if ":" not in line or "=" not in line:
            continue
        key, value = line.split("=", 1)
        key = key.split(":", 1)[0]
        values[key] = value
    return values


def source_facts(root: Path) -> dict[str, object]:
    commit = run(["git", "rev-parse", "HEAD"], cwd=root).stdout.strip()
    status = run(
        ["git", "status", "--porcelain", "--untracked-files=all", "--",
         "CMakeLists.txt", "cmake", "src", "include", "scripts", "tests", WORKFLOW_PATH],
        cwd=root,
    ).stdout
    fingerprint = run(
        ["sh", "-c", '. "$1"; source_worktree_fingerprint "$2"',
         "libfuturo-fingerprint", str(root / "scripts/source-worktree-fingerprint.sh"), str(root)],
        cwd=root,
    ).stdout.strip()
    if not re.fullmatch(r"[0-9a-f]{40,64}", commit):
        raise EvidenceError("Git source commit is malformed")
    if not re.fullmatch(r"[0-9a-f]{64}", fingerprint):
        raise EvidenceError("source worktree fingerprint is malformed")
    return {
        "commit": commit,
        "worktree_fingerprint_sha256": fingerprint,
        "clean": not status,
    }


def signature_facts(app: Path) -> dict[str, object]:
    result = run(["/usr/bin/codesign", "-dv", "--verbose=2", str(app)], check=False)
    detail = result.stderr + result.stdout
    if result.returncode != 0:
        classification = "unsigned-or-invalid"
    elif "Signature=adhoc" in detail or "TeamIdentifier=not set" in detail:
        classification = "ad-hoc"
    elif "Authority=Developer ID Application:" in detail:
        classification = "developer-id"
    else:
        classification = "other-signed"
    verify = run(["/usr/bin/codesign", "--verify", "--deep", "--strict", str(app)], check=False)
    ticket = run(["/usr/bin/xcrun", "stapler", "validate", str(app)], check=False)
    return {
        "classification": classification,
        "integrity_valid": verify.returncode == 0,
        "notarization_ticket": "valid" if ticket.returncode == 0 else "not-present-or-invalid",
    }


def collect_evidence(root: Path, output: Path) -> dict[str, object]:
    build = root / "build"
    app = build / "macos-player-product-only/libfuturo_player.app"
    archive = build / "macos-player-artifacts/LibFuturo-0.2.0-local.zip"
    sdk_cache = build / "macos-player-sdk/CMakeCache.txt"
    for required in (app, archive, sdk_cache):
        if not required.exists():
            raise EvidenceError(f"required local product input is missing: {required.name}")
    for path in (app, archive):
        if path.is_symlink() or not path.resolve().is_relative_to(build.resolve()):
            raise EvidenceError("local product input resolves outside the build tree")

    cache = cache_values(sdk_cache)
    core_revision = cache.get("LIBFUTURO_MUHTARI_CONFIGURED_SOURCE_REVISION", "")
    core_version = cache.get("LIBFUTURO_MUHTARI_CONFIGURED_VERSION", "")
    api_revision = cache.get("LIBFUTURO_MUHTARI_API_REVISION", "")
    if (cache.get("LIBFUTURO_ENABLE_MUHTARI") != "ON" or api_revision != EXPECTED_API or
            not re.fullmatch(r"[0-9a-f]{40}", core_revision) or not core_version):
        raise EvidenceError("the configured Muhtari profile or pinned source facts do not match")

    info_path = app / "Contents/Info.plist"
    with info_path.open("rb") as plist_file:
        info = plistlib.load(plist_file)
    if (info.get("CFBundleIdentifier") != EXPECTED_APP_ID or
            info.get("CFBundleExecutable") != EXECUTABLE or
            info.get("CFBundleShortVersionString") != EXPECTED_VERSION or
            info.get("CFBundleVersion") != EXPECTED_VERSION):
        raise EvidenceError("the product bundle identity or version does not match")

    architecture = run(["/usr/bin/lipo", "-archs", str(app / "Contents/MacOS" / EXECUTABLE)]).stdout.strip()
    if architecture != "arm64":
        raise EvidenceError("the product executable is not arm64-only")

    notices: list[dict[str, str]] = []
    for relative in NOTICE_PATHS:
        notice = app / "Contents" / relative
        if not notice.is_file():
            raise EvidenceError(f"required notice is missing: {relative}")
        notices.append({"path": relative, "sha256": sha256(notice)})

    validator = root / "tests/installed-macos-host/check-product-archive.py"
    staging = build / "macos-player-staging"
    staging.mkdir(parents=True, exist_ok=True)
    run([sys.executable, str(validator), "--archive", str(archive), "--scratch-root", str(staging)])
    linkage = run(["/usr/bin/otool", "-L", str(app / "Contents/MacOS" / EXECUTABLE)]).stdout
    linked_images = sorted({line.strip().split(" (", 1)[0].rsplit("/", 1)[-1]
                            for line in linkage.splitlines()[1:] if line.strip()})

    facts = {
        "schema": "libfuturo.macos-player-release-evidence.v1",
        "recorded_at_utc": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "classification": "local-development-only",
        "release_eligible": False,
        "source": source_facts(root),
        "profile": {
            "id": PROFILE,
            "core": "Muhtari",
            "api_revision": api_revision,
            "version": core_version,
            "source_revision": core_revision,
        },
        "product": {
            "bundle_identifier": info["CFBundleIdentifier"],
            "version": info["CFBundleShortVersionString"],
            "architecture": architecture,
            "notice_manifest": notices,
            "linked_images": linked_images,
            "signature": signature_facts(app),
        },
        "artifact": {
            "name": archive.name,
            "sha256": sha256(archive),
        },
        "hosted_source_gate": "pending",
    }
    output.parent.mkdir(parents=True, exist_ok=True)
    if not output.resolve().is_relative_to((build / "macos-player-artifacts").resolve()):
        raise EvidenceError("evidence output must remain under build/macos-player-artifacts")
    temporary = output.with_suffix(output.suffix + ".tmp")
    temporary.write_text(json.dumps(facts, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    os.replace(temporary, output)
    return facts


def validate_source_gate(
    mapping: dict[str, object],
    evidence: dict[str, object],
    workflow: dict[str, object],
    run_fact: dict[str, object],
    jobs: dict[str, object],
    local_repo: str | None,
) -> str | None:
    source = evidence.get("source", {})
    expected_ref = str(mapping.get("ref", ""))
    repo = str(mapping.get("repository", ""))
    if mapping.get("status") != "authorized":
        return "mapping-not-authorized"
    if source.get("clean") is not True:
        return "source-worktree-dirty"
    if not re.fullmatch(r"[0-9a-f]{40,64}", str(source.get("commit", ""))):
        return "source-commit-invalid"
    if not re.fullmatch(r"[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+", repo):
        return "mapping-repository-invalid"
    if not re.fullmatch(r"refs/heads/[A-Za-z0-9._/-]+", expected_ref):
        return "mapping-ref-invalid"
    expected_branch = expected_ref.removeprefix("refs/heads/")
    if local_repo != repo:
        return "local-repository-mismatch"
    if (mapping.get("workflow_path") != WORKFLOW_PATH or
            mapping.get("required_job") != REQUIRED_JOB or
            workflow.get("path") != mapping.get("workflow_path") or
            workflow.get("state") != "active"):
        return "workflow-identity-mismatch"
    if not set(REQUIRED_NATIVE_COMMANDS).issubset(set(workflow.get("commands", []))):
        return "workflow-product-qualification-missing"
    if (run_fact.get("repository", {}).get("full_name") != repo or
            run_fact.get("path", "").split("@", 1)[0] != mapping.get("workflow_path")):
        return "run-repository-or-workflow-mismatch"
    if (run_fact.get("head_branch") != expected_branch or
            run_fact.get("head_sha") != source.get("commit")):
        return "run-ref-or-source-mismatch"
    if run_fact.get("status") != "completed" or run_fact.get("conclusion") != "success":
        return "run-not-successful"
    if not any(job.get("name") == mapping.get("required_job") and
               job.get("status") == "completed" and job.get("conclusion") == "success"
               for job in jobs.get("jobs", [])):
        return "required-job-not-successful"
    return None


def source_gate_controls() -> int:
    root = Path(__file__).resolve().parent.parent
    workflow_text = (root / WORKFLOW_PATH).read_text(encoding="utf-8")
    missing_workflow_commands = [command for command in REQUIRED_NATIVE_COMMANDS
                                 if command not in workflow_text]
    if missing_workflow_commands:
        raise EvidenceError("native workflow is missing a required product qualification command")
    mapping = {
        "status": "authorized",
        "repository": "example/libfuturo",
        "ref": "refs/heads/main",
        "workflow_path": WORKFLOW_PATH,
        "required_job": REQUIRED_JOB,
    }
    evidence = {"source": {"commit": "a" * 40, "clean": True}}
    workflow = {"path": WORKFLOW_PATH, "state": "active",
                "commands": list(REQUIRED_NATIVE_COMMANDS)}
    run_fact = {
        "path": f"{WORKFLOW_PATH}@refs/heads/main",
        "head_branch": "main",
        "head_sha": "a" * 40,
        "status": "completed",
        "conclusion": "success",
        "repository": {"full_name": "example/libfuturo"},
    }
    jobs = {"jobs": [{"name": REQUIRED_JOB, "status": "completed", "conclusion": "success"}]}

    if validate_source_gate(mapping, evidence, workflow, run_fact, jobs,
                            "example/libfuturo") is not None:
        raise EvidenceError("source-gate positive control was rejected")
    cases: list[tuple[str, dict[str, object], dict[str, object], dict[str, object], dict[str, object], str]] = []
    cases.append(("unauthorized mapping", {**mapping, "status": "pending"}, evidence, workflow, run_fact, jobs, "example/libfuturo"))
    cases.append(("dirty source", mapping, {"source": {**evidence["source"], "clean": False}}, workflow, run_fact, jobs, "example/libfuturo"))
    cases.append(("wrong local repository", mapping, evidence, workflow, run_fact, jobs, "example/other"))
    cases.append(("wrong workflow", mapping, evidence, {"path": "other.yml", "state": "active"}, run_fact, jobs, "example/libfuturo"))
    cases.append(("workflow omits product package checks", mapping, evidence, {
        "path": WORKFLOW_PATH, "state": "active",
        "commands": [command for command in REQUIRED_NATIVE_COMMANDS if "--package" not in command],
    }, run_fact, jobs, "example/libfuturo"))
    cases.append(("invalid ref mapping", {**mapping, "ref": "refs/pull/1/merge"}, evidence, workflow, run_fact, jobs, "example/libfuturo"))
    cases.append(("wrong run repository", mapping, evidence, workflow, {**run_fact, "repository": {"full_name": "example/other"}}, jobs, "example/libfuturo"))
    cases.append(("wrong ref", mapping, evidence, workflow, {**run_fact, "head_branch": "release"}, jobs, "example/libfuturo"))
    cases.append(("wrong source", mapping, evidence, workflow, {**run_fact, "head_sha": "b" * 40}, jobs, "example/libfuturo"))
    for conclusion in ("failure", "cancelled", "skipped"):
        cases.append((f"run {conclusion}", mapping, evidence, workflow, {**run_fact, "conclusion": conclusion}, jobs, "example/libfuturo"))
    cases.append(("missing required job", mapping, evidence, workflow, run_fact, {"jobs": []}, "example/libfuturo"))
    cases.append(("failed required job", mapping, evidence, workflow, run_fact,
                  {"jobs": [{"name": REQUIRED_JOB, "status": "completed", "conclusion": "failure"}]}, "example/libfuturo"))
    for label, m, e, w, r, j, local_repo in cases:
        if validate_source_gate(m, e, w, r, j, local_repo) is None:
            raise EvidenceError(f"source-gate negative control was accepted: {label}")
    print(f"macos_player_source_gate_controls: workflow-commands={len(REQUIRED_NATIVE_COMMANDS)} "
          f"accepted=1 rejected={len(cases)} result=pass")
    return 0


def git_remote_slug(root: Path) -> str | None:
    result = run(["git", "remote", "get-url", "origin"], cwd=root, check=False)
    if result.returncode != 0:
        return None
    remote = result.stdout.strip()
    match = re.search(r"(?:github\.com[:/])([^/]+/[^/]+?)(?:\.git)?$", remote)
    return match.group(1) if match else None


def gh_json(root: Path, endpoint: str, *fields: str) -> dict[str, object]:
    result = run(["gh", "api", endpoint, *fields], cwd=root, check=False)
    if result.returncode != 0:
        raise EvidenceError("GitHub read-only API query did not complete")
    try:
        value = json.loads(result.stdout)
    except json.JSONDecodeError as error:
        raise EvidenceError("GitHub returned invalid JSON") from error
    if not isinstance(value, dict):
        raise EvidenceError("GitHub returned an unexpected response")
    return value


def evaluate_source_gate(root: Path, evidence_path: Path, mapping_path: Path) -> int:
    if mapping_path.is_symlink() or not mapping_path.is_file():
        print("macos_player_source_gate: status=pending reason=authorized-source-mapping-unavailable")
        return 0
    if not evidence_path.is_file():
        print("macos_player_source_gate: status=pending reason=local-evidence-missing")
        return 0
    try:
        evidence = json.loads(evidence_path.read_text(encoding="utf-8"))
        mapping = json.loads(mapping_path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        print("macos_player_source_gate: status=pending reason=evidence-or-mapping-invalid")
        return 0
    if not isinstance(evidence, dict) or not isinstance(mapping, dict):
        print("macos_player_source_gate: status=pending reason=evidence-or-mapping-invalid")
        return 0
    if mapping.get("status") != "authorized":
        print("macos_player_source_gate: status=pending reason=authorized-source-mapping-unavailable")
        return 0
    source = evidence.get("source", {})
    if not source.get("clean"):
        print("macos_player_source_gate: status=pending reason=source-worktree-dirty")
        return 0
    repo = str(mapping.get("repository", ""))
    ref = str(mapping.get("ref", ""))
    branch = ref.removeprefix("refs/heads/")
    workflow_path = str(mapping.get("workflow_path", ""))
    required_job = str(mapping.get("required_job", ""))
    if (not re.fullmatch(r"[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+", repo) or
            not re.fullmatch(r"refs/heads/[A-Za-z0-9._/-]+", ref) or
            not branch or workflow_path != WORKFLOW_PATH or required_job != REQUIRED_JOB):
        print("macos_player_source_gate: status=pending reason=authorized-mapping-invalid")
        return 0
    if git_remote_slug(root) != repo:
        print("macos_player_source_gate: status=pending reason=local-repository-mismatch")
        return 0
    try:
        workflow_list = gh_json(root, f"repos/{repo}/actions/workflows", "-F", "per_page=100")
        workflows = workflow_list.get("workflows", [])
        workflow = next((item for item in workflows if item.get("path") == workflow_path), None)
        if not workflow or workflow.get("state") != "active":
            print("macos_player_source_gate: status=pending reason=workflow-not-active-or-found")
            return 0
        workflow_source = (root / workflow_path).read_text(encoding="utf-8")
        workflow = {
            **workflow,
            "commands": [command for command in REQUIRED_NATIVE_COMMANDS if command in workflow_source],
        }
        if not set(REQUIRED_NATIVE_COMMANDS).issubset(set(workflow["commands"])):
            print("macos_player_source_gate: status=pending reason=workflow-product-qualification-missing")
            return 0
        run_list = gh_json(root, f"repos/{repo}/actions/workflows/{workflow['id']}/runs",
                           "-F", f"branch={branch}", "-F", f"head_sha={source['commit']}",
                           "-F", "per_page=100")
        candidates = [item for item in run_list.get("workflow_runs", [])
                      if item.get("head_sha") == source.get("commit") and
                      item.get("head_branch") == branch and
                      item.get("path", "").split("@", 1)[0] == workflow_path]
        rejected_reasons: list[str] = []
        for candidate in candidates:
            if (candidate.get("status") != "completed" or
                    candidate.get("conclusion") != "success"):
                rejected_reasons.append("run-not-successful")
                continue
            job_data = gh_json(root, f"repos/{repo}/actions/runs/{candidate['id']}/jobs", "-F", "per_page=100")
            reason = validate_source_gate(mapping, evidence, workflow, candidate, job_data, repo)
            if reason is None:
                print(f"macos_player_source_gate: status=pass repository={repo} ref={branch} "
                      f"workflow={workflow_path} source={source['commit']} run_id={candidate['id']}")
                return 0
            rejected_reasons.append(reason)
        reason = rejected_reasons[0] if rejected_reasons else "no-successful-exact-source-run"
        print(f"macos_player_source_gate: status=pending reason={reason}")
        return 0
    except (EvidenceError, KeyError, TypeError, AttributeError, OSError):
        print("macos_player_source_gate: status=pending reason=read-only-hosted-evidence-unavailable")
        return 0


def main() -> int:
    root = Path(__file__).resolve().parent.parent
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path,
                        default=root / "build/macos-player-artifacts/release-evidence.json")
    parser.add_argument("--source-gate", action="store_true")
    parser.add_argument("--gate-controls", action="store_true")
    parser.add_argument("--mapping", type=Path,
                        default=root / ".planning/workstreams/macos-player/release-source-mapping.json")
    args = parser.parse_args()
    try:
        if args.gate_controls:
            return source_gate_controls()
        if args.source_gate:
            return evaluate_source_gate(
                root, root / "build/macos-player-artifacts/release-evidence.json", args.mapping
            )
        output = args.output.resolve()
        build = (root / "build/macos-player-artifacts").resolve()
        if not output.is_relative_to(build):
            raise EvidenceError("evidence output must remain under build/macos-player-artifacts")
        facts = collect_evidence(root, output)
        source = facts["source"]
        artifact = facts["artifact"]
        print(f"macos_player_release_evidence: source={source['commit']} "
              f"source-clean={str(source['clean']).lower()} profile={PROFILE} "
              f"archive-sha256={artifact['sha256']} classification=local-development-only result=pass")
        return 0
    except (EvidenceError, OSError, ValueError, KeyError) as error:
        print(f"macos_player_release_evidence: {error} result=fail", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())

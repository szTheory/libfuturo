#!/usr/bin/env python3
"""Report which APT configuration families can distinguish install from acquisition."""

from datetime import datetime, timezone
import re


GROUPS = {
    "apt_pre_invoke": ("apt::install::pre-invoke",),
    "apt_post_invoke": ("apt::install::post-invoke-success",),
    "dpkg_pre_invoke": ("dpkg::pre-invoke", "dpkg::pre-install-pkgs"),
    "dpkg_post_invoke": ("dpkg::post-invoke",),
    "dpkg_options": ("dpkg::options",),
}


def classify_config(output: bytes) -> dict[str, str]:
    active = set()
    for line in output.decode("utf-8", errors="strict").splitlines():
        match = re.fullmatch(r'\s*([a-zA-Z0-9:_./-]+) "(.*)";', line)
        if match is None:
            raise ValueError("unrecognized APT config format")
        if match[2]:
            key = match[1].lower().removeprefix("binary::apt-get::")
            active.add(key)
            if key == "dir::bin::dpkg" and match[2] != "/usr/bin/dpkg":
                active.add("dpkg_path_override")

    return {
        key: "present" if any(
            item == family or item.startswith(family + "::")
            for family in families for item in active
        ) else "absent"
        for key, families in {**GROUPS, "dpkg_path_override": ("dpkg_path_override",)}.items()
    }


def probe(installer, *, diagnose_policy: bool = False) -> dict:
    record = {
        "schema": "libfuturo.phase8.xdcv-apt-config.v1",
        "observed_at": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "status": "blocked", "blocker": "config_unavailable",
        **dict.fromkeys((*GROUPS, "dpkg_path_override"), "unknown"),
    }
    if diagnose_policy:
        record = {
            "schema": "libfuturo.phase8.xdcv-package-hook-policy.v1",
            "observed_at": record["observed_at"], "status": "blocked",
            "blocker": "config_unavailable", "unknown_apt_families": [], "dpkg_config": "unknown",
        }
    try:
        # Match the installer environment. apt-config dump reads the effective
        # config without starting APT transactions or invoking package hooks.
        result = installer._apt_completed(["/usr/bin/apt-config", "dump"], timeout=12)
        try:
            if result.returncode != 0 or result.output_too_large:
                return record
            if diagnose_policy:
                record["unknown_apt_families"] = sorted(installer._unknown_apt_hook_families(
                    result.stdout.decode("utf-8", errors="strict"),
                ))
                try:
                    installer._require_default_dpkg_invocation()
                except installer.InstallFailure:
                    record["dpkg_config"] = "unverified"
                else:
                    record["dpkg_config"] = "accepted"
            else:
                record.update(classify_config(result.stdout))
        finally:
            result.stdout = result.stderr = b""
    except (installer.InstallFailure, ValueError):
        return record
    record.update(status="observed", blocker="none")
    return record

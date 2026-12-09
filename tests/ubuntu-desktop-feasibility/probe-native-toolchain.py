#!/usr/bin/env python3
"""Check the fixed Phase 8 build-tool transaction without installing anything."""

import json
import re
import subprocess

ALLOWLIST = (
    "build-essential", "cmake", "pkg-config", "libpulse-dev", "python3-gi",
    "python3-pyatspi", "gir1.2-atspi-2.0", "libx11-dev", "libxext-dev",
    "libxrandr-dev", "libxcursor-dev", "libxfixes-dev", "libxi-dev", "libxss-dev",
)


def command(argv, timeout):
    result = subprocess.run(
        argv, check=False, capture_output=True, timeout=timeout,
        env={"LANG": "C.UTF-8", "PATH": "/usr/bin:/bin:/usr/sbin:/sbin"},
        text=True,
    )
    if len(result.stdout) > 65536 or len(result.stderr) > 65536:
        raise ValueError("tool output exceeded bound")
    return result


def probe():
    record = {"schema": "libfuturo.phase8.private-native-toolchain-preflight.v1",
              "status": "unknown", "missing": [], "outside_allowlist": None}
    try:
        for package in ALLOWLIST:
            query = command(["dpkg-query", "-W", "-f=${Status}", package], 4)
            if query.returncode != 0 or query.stdout != "install ok installed":
                record["missing"].append(package)
        if not record["missing"]:
            return {**record, "status": "present", "outside_allowlist": 0}
        planned = command([
            "apt-get", "-o", "Debug::NoLocking=1", "--simulate", "install", "-y",
            "--no-install-recommends", "--no-upgrade", "--no-remove", "--", *record["missing"],
        ], 40)
        if planned.returncode != 0:
            return {**record, "status": "simulation_blocked"}
        summary = re.search(
            r"^0 upgraded, (\d+) newly installed, 0 to remove", planned.stdout, re.MULTILINE,
        )
        installs = re.findall(r"^Inst ([A-Za-z0-9.+:-]+) \(", planned.stdout, re.MULTILINE)
        names = {name.removesuffix(":amd64") for name in installs}
        if (summary is None or len(installs) != int(summary[1]) or len(installs) != len(names)
                or not set(record["missing"]).issubset(names)):
            return {**record, "status": "simulation_unverified"}
        outside = len(names.difference(ALLOWLIST))
        return {**record, "status": "outside_allowlist" if outside else "allowlist_only",
                "outside_allowlist": outside}
    except (OSError, ValueError, subprocess.SubprocessError):
        return record


if __name__ == "__main__":
    print(json.dumps(probe(), sort_keys=True, separators=(",", ":")))

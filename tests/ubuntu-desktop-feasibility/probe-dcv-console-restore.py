#!/usr/bin/env python3
"""Read the existing idle console's restore inputs without mutating DCV."""

from datetime import datetime, timezone
import configparser
import json
from pathlib import Path
import stat


def probe(installer) -> dict[str, str]:
    record = {
        "schema": "libfuturo.phase8.dcv-console-restore-assessment.v1",
        "observed_at": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "status": "blocked", "blocker": "console_restore_inputs_unknown",
        "auto_console_profile": "unknown", "idle_console": "unknown",
        "creation_options": "unknown", "client_limit": "unknown",
        "permissions_observed": "unknown", "storage_observed": "unknown",
    }
    try:
        path = Path("/etc/dcv/dcv.conf")
        info = path.lstat()
        if not stat.S_ISREG(info.st_mode) or info.st_uid != 0 or info.st_mode & 0o022 or info.st_size > 65536:
            return record
        config = configparser.ConfigParser(interpolation=None, strict=True)
        config.read_string(path.read_text(encoding="utf-8"))
        automatic = "session-management/automatic-console-session"
        profile = dict(config[automatic])
        record["auto_console_profile"] = "matches_bootstrap" if (
            not config.defaults() and config.get("session-management", "create-session") == "true"
            and profile == {"owner": '"ubuntu"', "max-concurrent-clients": "1"}
        ) else "different"

        payload = installer._text(["/usr/bin/dcv", "describe-session", "console", "--json"], timeout=12)
        value = json.loads(payload)
        if not isinstance(value, dict):
            return record
        record["idle_console"] = "confirmed" if (
            value.get("id") == "console" and value.get("type") == "console"
            and value.get("owner") == "ubuntu" and type(value.get("num-of-connections")) is int
            and value["num-of-connections"] == 0
        ) else "different"
        if "max-concurrent-clients" in value:
            record["client_limit"] = "one" if type(value["max-concurrent-clients"]) is int and value["max-concurrent-clients"] == 1 else "different"
        if any(key in value for key in ("permissions", "permissions-file")):
            record["permissions_observed"] = "present"
        if "storage-root" in value:
            record["storage_observed"] = "configured" if value["storage-root"] else "empty"

        help_text = installer._text(["/usr/bin/dcv", "create-session", "--help"], timeout=12)
        options = ("--type", "--owner", "--name", "--max-concurrent-clients", "--permissions-file", "--storage-root")
        record["creation_options"] = "present" if all(flag in help_text for flag in options) else "missing"
        record.update(status="observed", blocker="none")
    except (installer.InstallFailure, configparser.Error, KeyError, OSError, ValueError):
        pass
    return record

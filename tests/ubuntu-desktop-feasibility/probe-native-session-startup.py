import json
import os
from pathlib import Path
import re
import stat
import subprocess
import time

MAX_BYTES = 131072
SIGNALS = {
    "gnome_session": r"gnome-session|gnome-shell",
    "dbus": r"dbus|d-bus",
    "pam": r"pam_systemd|pam_unix|\bpam[:(]",
    "logind": r"logind|new session|session opened",
    "display_failure": r"can't open display|cannot open display|no screens found|connection to x server lost",
    "session_failure": r"session (?:failed|terminated|exited)|failed to start|exited with (?:code|status)",
    "permission_failure": r"permission denied|operation not permitted|access denied",
    "no_session_bus": r"failed to (?:connect|get) (?:to )?(?:the )?(?:session bus|bus)|could not connect.*bus|no session bus",
    "missing_component": r"command not found|no such file or directory",
}
def classify(text):
    return sorted(key for key, pattern in SIGNALS.items() if re.search(pattern, text, re.IGNORECASE))

def limited_tail(path, *, recent=False):
    try:
        with os.fdopen(os.open(path, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK), "rb") as source:
            info = os.fstat(source.fileno())
            if (not stat.S_ISREG(info.st_mode) or info.st_uid != 0 or info.st_mode & 0o022
                    or (recent and time.time() - info.st_mtime > 600)):
                return None
            source.seek(max(0, info.st_size - MAX_BYTES))
            return source.read(MAX_BYTES).decode("utf-8", errors="replace")
    except OSError:
        return None

def log_record(path, *, recent=True):
    text = limited_tail(path, recent=recent)
    return {"state": "available" if text is not None else "unavailable",
            "signals": classify(text) if text is not None else []}

def run():
    result = {"schema": "libfuturo.phase8.private-native-startup-diagnostic.v1",
              "launcher": {"state": "unavailable", "signals": []},
              "session": {"state": "unavailable", "signals": []},
              "journal": {"state": "unavailable", "signals": []},
              "pam_registration": "unknown"}
    root = Path("/var/log/dcv")
    try:
        info = root.lstat()
        if stat.S_ISDIR(info.st_mode) and info.st_uid == 0 and not info.st_mode & 0o022:
            result["launcher"] = log_record(root / "sessionlauncher.log")
            recent = []
            for file in root.glob("dcv-session.ubuntu.lfp8-*.log"):
                if re.fullmatch(r"dcv-session\.ubuntu\.lfp8-[0-9a-f]{32}\.log", file.name):
                    item = file.lstat()
                    if stat.S_ISREG(item.st_mode) and time.time() - item.st_mtime <= 600:
                        recent.append((item.st_mtime_ns, file))
            if recent:
                recent.sort(reverse=True)
                if len(recent) == 1 or recent[0][0] != recent[1][0]:
                    result["session"] = log_record(recent[0][1])
    except OSError:
        pass
    try:
        process = subprocess.run(
            ["/usr/bin/journalctl", "-u", "dcvserver", "-u", "systemd-logind",
             "--since", "10 minutes ago", "--lines", "200", "--output", "cat", "--no-pager"],
            stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, timeout=10, check=False,
        )
        if process.returncode == 0 and len(process.stdout) <= MAX_BYTES:
            result["journal"] = {"state": "available", "signals": classify(process.stdout.decode("utf-8", errors="replace"))}
    except (OSError, subprocess.SubprocessError):
        pass
    common = limited_tail(Path("/etc/pam.d/common-session"))
    dcv = limited_tail(Path("/etc/pam.d/dcv"))
    if common is not None and dcv is not None:
        dcv = "\n".join(line for line in dcv.splitlines() if not line.lstrip().startswith("#"))
        common = "\n".join(line for line in common.splitlines() if not line.lstrip().startswith("#"))
        result["pam_registration"] = "enabled" if (
            "pam_systemd.so" in dcv or ("common-session" in dcv and "pam_systemd.so" in common)
        ) else "not_present"
    return result

print(json.dumps(run(), sort_keys=True, separators=(",", ":")))

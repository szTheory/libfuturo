#!/usr/bin/env python3
"""Check the public planning boundary without printing sensitive matches."""

import os
from pathlib import Path
import re
import subprocess
import sys


def git(*args):
    return subprocess.check_output(["git", *args])


def fail(message):
    raise SystemExit(f"planning boundary: {message}")


def check_tree(revision=None):
    if revision is None:
        entries = git("ls-files", "-z", "--stage", "--", ".planning").split(b"\0")[:-1]
    else:
        entries = git("ls-tree", "-z", revision, "--", ".planning").split(b"\0")[:-1]
    if len(entries) != 1 or not entries[0].startswith(b"160000 ") or not entries[0].endswith(b"\t.planning"):
        fail("the public tree must contain exactly one .planning gitlink")


PRIVATE_PATH = re.compile(rb"/(?:Users|home)/([\w][\w.-]*)", re.IGNORECASE)
PLACEHOLDERS = {b"account", b"alice", b"bob", b"example", b"runner", b"user", b"username"}
ACCOUNT = os.fsencode(Path.home().name)


def check_data(paths, patch):
    if any(path.startswith((b".planning/", b".local/")) for path in paths):
        fail("a commit adds planning files or machine-local data to the public tree")
    additions = [line[1:] for line in patch.splitlines() if line.startswith(b"+") and not line.startswith(b"+++ ")]
    account_pattern = None
    if len(ACCOUNT) >= 3 and ACCOUNT.lower() not in PLACEHOLDERS | {b"root"}:
        account_pattern = re.compile(rb"(?<![\w.-])" + re.escape(ACCOUNT) + rb"(?![\w.-])")
    for value in [*paths, *additions]:
        if any(match.lower() not in PLACEHOLDERS for match in PRIVATE_PATH.findall(value)) or (
            account_pattern and account_pattern.search(value)
        ):
            fail("a filename or added line matches a local account or home-directory path")


def main():
    mode = sys.argv[1]
    if mode == "tree":
        check_tree(sys.argv[2])
    elif mode in {"staged", "planning-staged"}:
        if mode == "staged":
            check_tree()
        options = ("--cached", "--no-renames", "--diff-filter=ACMRT")
        paths = git("diff", *options, "--name-only", "-z").split(b"\0")[:-1]
        check_data(paths, git("diff", *options, "--no-ext-diff", "--no-textconv", "-U0"))
    elif mode == "push":
        remote = sys.argv[2]
        for update in sys.stdin:
            _, local, _, previous = update.split()
            if not local.strip("0"):
                continue
            check_tree(f"{local}^{{tree}}")
            exclude = [f"^{previous}"] if previous.strip("0") else ["--not", f"--remotes={remote}"]
            for commit in git("rev-list", local, *exclude).splitlines():
                options = ("--root", "--no-commit-id", "--no-renames", "--diff-filter=ACMRT", "-m", "-r")
                revision = commit.decode("ascii")
                paths = git("diff-tree", *options, "--name-only", "-z", revision).split(b"\0")[:-1]
                patch = git("diff-tree", *options, "--no-ext-diff", "--no-textconv", "-U0", revision)
                check_data(paths, patch)
    else:
        fail("expected tree, staged, planning-staged, or push")


if __name__ == "__main__":
    main()

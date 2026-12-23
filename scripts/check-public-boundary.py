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


def is_gitlink(entry):
    return entry.startswith(b"160000 ") and entry.endswith(b"\t.planning")


def planning_entries(revision=None):
    if revision is None:
        listing = git("ls-files", "-z", "--stage", "--", ".planning")
    else:
        listing = git("ls-tree", "-z", revision, "--", ".planning")
    return listing.split(b"\0")[:-1]


def check_tree(revision=None, allow_absent=False):
    entries = planning_entries(revision)
    if not entries and allow_absent:
        return
    if len(entries) != 1 or not is_gitlink(entries[0]):
        fail("the public tree must contain exactly one .planning gitlink")


# Release tags from before the planning submodule, rewritten to drop the old files.
PLANNING_FREE_TAGS = {"refs/tags/v0.1.0", "refs/tags/v0.2.0"}


def outgoing_commits(local, previous):
    # Trust only the value the server reports: tracking refs can be stale.
    exclude = [f"^{previous}"] if previous.strip("0") else []
    try:
        return git("rev-list", local, *exclude, "--").decode("ascii").split()
    except subprocess.CalledProcessError:
        fail("cannot list outgoing commits; fetch the remote's current value first")


# Case-sensitive: the real roots are macOS "/Users" and Linux "/home". Prose such
# as "Folder/Home/Unsupported" is not a home directory and must not be refused.
PRIVATE_PATH = re.compile(rb"/(?:Users|home)/([\w][\w.-]*)")
PLACEHOLDERS = {b"account", b"alice", b"bob", b"example", b"runner", b"user", b"username"}
ACCOUNT = os.fsencode(Path.home().name)


def check_data(paths, patch):
    if any(path.startswith((b".planning/", b".local/")) for path in paths):
        fail("a commit adds planning files or machine-local data to the public tree")
    check_values([*paths, *added_lines(patch)], "a filename or added line")


def added_lines(patch):
    # Skip file headers by position: an added line may itself start with "++ ".
    additions, in_hunk = [], False
    for line in patch.split(b"\n"):
        if line.startswith(b"diff "):
            in_hunk = False
        elif line.startswith(b"@@"):
            in_hunk = True
        elif in_hunk and line.startswith(b"+"):
            additions.append(line[1:])
    return additions


def check_values(values, what):
    account_pattern = None
    if len(ACCOUNT) >= 3 and ACCOUNT.lower() not in PLACEHOLDERS | {b"root"}:
        account_pattern = re.compile(rb"(?<![\w.-])" + re.escape(ACCOUNT) + rb"(?![\w.-])")
    for value in values:
        if any(match.lower() not in PLACEHOLDERS for match in PRIVATE_PATH.findall(value)) or (
            account_pattern and account_pattern.search(value)
        ):
            fail(f"{what} matches a local account or home-directory path")


def check_tag_objects(name):
    # An annotated tag may point at another tag; each one is published.
    while git("cat-file", "-t", name).strip() == b"tag":
        content = git("cat-file", "tag", name)
        check_values([content], "an annotated tag")
        name = content.split(maxsplit=2)[1].decode("ascii")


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
        for update in sys.stdin:
            _, local, remote_ref, previous = update.split()
            if not local.strip("0"):
                continue
            moved_release_tag = remote_ref in PLANNING_FREE_TAGS and bool(previous.strip("0"))
            check_tree(f"{local}^{{tree}}", allow_absent=moved_release_tag)
            check_tag_objects(local)
            for revision in outgoing_commits(local, previous):
                if any(not is_gitlink(entry) for entry in planning_entries(revision)):
                    fail("an outgoing commit holds .planning as something other than a gitlink")
                options = ("--root", "--no-commit-id", "--no-renames", "--diff-filter=ACMRT", "-m", "-r")
                paths = git("diff-tree", *options, "--name-only", "-z", revision).split(b"\0")[:-1]
                patch = git("diff-tree", *options, "--no-ext-diff", "--no-textconv", "-U0", revision)
                check_data(paths, patch)
                check_values([git("cat-file", "commit", revision).partition(b"\n\n")[2]], "a commit message")
    else:
        fail("expected tree, staged, planning-staged, or push")


if __name__ == "__main__":
    main()

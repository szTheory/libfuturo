#!/usr/bin/env python3
"""Pass and refusal cases for the pre-push mode of the public boundary check."""

import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

SCRIPT = Path(__file__).resolve().parents[2] / "scripts" / "check-public-boundary.py"
ZERO = "0" * 40
GITLINK = "1" * 40


class PushModeTest(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        root = Path(temporary.name)
        home = root / "fixture-account-zz"
        home.mkdir()
        self.repo = root / "repo"
        self.env = {
            key: value
            for key, value in os.environ.items()
            if not key.startswith("GIT_") and key != "XDG_CONFIG_HOME"
        }
        self.env.update(HOME=str(home), GIT_CONFIG_NOSYSTEM="1")
        for role in ("AUTHOR", "COMMITTER"):
            self.env[f"GIT_{role}_NAME"] = "Fixture"
            self.env[f"GIT_{role}_EMAIL"] = "fixture@example.invalid"
        subprocess.run(["git", "init", "-q", str(self.repo)], env=self.env, check=True)
        self.git("config", "core.hooksPath", os.devnull)

    def git(self, *args, data=None):
        result = subprocess.run(
            ["git", "-C", str(self.repo), *args],
            env=self.env,
            input=data,
            capture_output=True,
            text=True,
            check=True,
        )
        return result.stdout.strip()

    def commit(self, planning, *parents, extra=(), content="fixture\n", message="fixture"):
        """planning is None, "gitlink", "blob" or "directory"."""
        self.git("read-tree", "--empty")
        blob = self.git("hash-object", "-w", "--stdin", data="fixture\n")
        added = self.git("hash-object", "-w", "--stdin", data=content)
        entries = [f"100644,{blob},README"]
        entries += [f"100644,{blob},{path}" for path in extra]
        entries += [] if content == "fixture\n" else [f"100644,{added},added"]
        if planning == "gitlink":
            entries.append(f"160000,{GITLINK},.planning")
        elif planning == "blob":
            entries.append(f"100644,{blob},.planning")
        elif planning == "directory":
            entries.append(f"100644,{blob},.planning/note")
        for entry in entries:
            self.git("update-index", "--add", "--cacheinfo", entry)
        arguments = [value for parent in parents for value in ("-p", parent)]
        return self.git("commit-tree", self.git("write-tree"), *arguments, "-m", message)

    def tag(self, commit, name, message="fixture"):
        self.git("tag", "-f", "-a", "-m", message, name, commit)
        return self.git("rev-parse", f"refs/tags/{name}")

    def push(self, local, ref, previous=ZERO):
        return subprocess.run(
            [sys.executable, "-B", str(SCRIPT), "push", "origin"],
            cwd=self.repo,
            env=self.env,
            input=f"{ref} {local} {ref} {previous}\n",
            capture_output=True,
            text=True,
        )

    def assert_passes(self, result):
        self.assertEqual(result.returncode, 0, result.stderr)

    def assert_refused(self, result):
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("planning boundary:", result.stderr)
        self.assertNotIn("Traceback", result.stderr)

    def test_moved_release_tags_may_have_no_planning_entry(self):
        for name in ("v0.1.0", "v0.2.0"):
            with self.subTest(name):
                old = self.tag(self.commit("directory"), name)
                new = self.tag(self.commit(None), name)
                self.assert_passes(self.push(new, f"refs/tags/{name}", old))

    def test_new_tag_without_planning_entry_is_refused(self):
        for name in ("v0.1.0", "v0.3.0"):
            with self.subTest(name):
                new = self.tag(self.commit(None), name)
                self.assert_refused(self.push(new, f"refs/tags/{name}"))

    def test_other_moved_tag_without_planning_entry_is_refused(self):
        old = self.tag(self.commit("gitlink"), "v0.3.0")
        new = self.tag(self.commit(None), "v0.3.0")
        self.assert_refused(self.push(new, "refs/tags/v0.3.0", old))

    def test_branch_without_planning_entry_is_refused(self):
        old = self.commit("gitlink")
        new = self.commit(None, old)
        self.assert_refused(self.push(new, "refs/heads/main", old))

    def test_planning_directory_tip_is_refused(self):
        self.assert_planning_tip_is_refused("directory")

    def test_planning_file_tip_is_refused(self):
        self.assert_planning_tip_is_refused("blob")

    def assert_planning_tip_is_refused(self, kind):
        old = self.commit("gitlink")
        new = self.commit(kind, old)
        for ref, previous in (("refs/heads/main", old), ("refs/tags/v0.1.0", old)):
            with self.subTest(ref):
                self.assert_refused(self.push(new, ref, previous))

    def test_outgoing_planning_file_removed_later_is_refused(self):
        base = self.commit("gitlink")
        added = self.commit("directory", base)
        tip = self.commit("gitlink", added)
        self.assert_refused(self.push(tip, "refs/heads/main", base))

    def test_inherited_planning_entry_is_refused_without_an_added_file(self):
        # The moved tag adds nothing under .planning/ but keeps a plain file in history.
        base = self.commit("blob")
        renamed = self.commit("blob", base, extra=("other",))
        tip = self.commit("gitlink", renamed)
        self.assert_refused(self.push(tip, "refs/heads/main", base))

    def test_new_branch_does_not_trust_stale_tracking_refs(self):
        planning = self.commit("directory")
        self.git("update-ref", "refs/remotes/origin/stale", planning)
        tip = self.commit("gitlink", planning)
        self.assert_refused(self.push(tip, "refs/heads/release"))

    def test_unknown_previous_value_is_refused(self):
        tip = self.commit("gitlink")
        self.assert_refused(self.push(tip, "refs/heads/main", "2" * 40))

    def test_clean_gitlink_branch_passes(self):
        base = self.commit(None)
        tip = self.commit("gitlink", base)
        self.assert_passes(self.push(tip, "refs/heads/release"))

    def test_added_line_starting_with_plus_plus_is_refused(self):
        base = self.commit("gitlink")
        for prefix in ("", "++ "):
            with self.subTest(prefix):
                content = prefix + "/" + "Users/private-zz/notes\n"
                tip = self.commit("gitlink", base, content=content)
                self.assert_refused(self.push(tip, "refs/heads/main", base))

    def test_commit_message_with_a_home_path_is_refused(self):
        base = self.commit("gitlink")
        message = "see /" + "Users/private-zz/notes"
        tip = self.commit("gitlink", base, message=message)
        self.assert_refused(self.push(tip, "refs/heads/main", base))

    def test_commit_message_naming_a_home_pane_is_allowed(self):
        base = self.commit("gitlink")
        message = "covers Folder/Home/Unsupported glossary terms"
        tip = self.commit("gitlink", base, message=message)
        self.assert_passes(self.push(tip, "refs/heads/main", base))

    def test_tag_message_with_the_account_name_is_refused(self):
        base = self.commit("gitlink")
        tag = self.tag(base, "v0.4.0", message="built by fixture-account-zz")
        self.assert_refused(self.push(tag, "refs/tags/v0.4.0"))


if __name__ == "__main__":
    unittest.main()

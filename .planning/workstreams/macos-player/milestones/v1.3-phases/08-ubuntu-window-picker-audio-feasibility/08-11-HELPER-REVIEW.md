---
phase: 08-ubuntu-window-picker-audio-feasibility
reviewed: 2026-12-05T01:29:30Z
depth: standard
files_reviewed: 2
files_reviewed_list:
  - ../aws-personal/scripts/libfuturo-phase8-session-shell.py
  - ../aws-personal/tests/test_phase8_session_shell.py
findings:
  critical: 2
  warning: 0
  info: 0
  total: 2
  necessity: 0
status: issues_found
---

# Phase 08-11: Focused Session Shell Policy Helper Review

**Reviewed:** 2026-12-05T01:29:30Z
**Depth:** standard
**Files Reviewed:** 2
**Status:** issues_found

## Summary

The exact resource-pair builder and ordinary add/remove paths are clear, but the current helper is not safe to use for the permission update yet. Its overlap detector misses valid IAM wildcard patterns, and its recovery journal is not durably flushed before an external policy mutation can depend on it. The integration selector is still under construction and was not reviewed here.

## Critical Issues

### CR-01: BLOCKER — IAM overlap check misses wildcard grants

**File:** `../aws-personal/scripts/libfuturo-phase8-session-shell.py:62-74`
**Issue:** `_overlap` recognizes only exact actions (`ssm:StartSession`, `ssm:*`, `*`) and only resource strings equal to `*` or containing the complete shell document name. It returns false for grants that already match the shell session, such as `Action: "ssm:Start*"` with `Resource: "arn:aws:ssm:*:*:document/SSM-SessionManager*"`. The helper can then add a second grant and later remove only its own Sid while the pre-existing wildcard grant still permits shell sessions. This breaks the plan's guarantee that the temporary access is newly and exclusively added, and that removal closes it.
**Fix:** Evaluate IAM action/resource wildcard patterns against the exact `ssm:StartSession` action and both requested resource ARNs (for example with a conservative, tested ARN-pattern matcher). Fail closed on unsupported `NotAction`, `NotResource`, or policy statement shapes. Add regression cases for action-prefix and resource-prefix wildcards and prove removal cannot leave a shell-capable baseline grant.

### CR-02: BLOCKER — Grant journal is not durable before policy mutation

**File:** `../aws-personal/scripts/libfuturo-phase8-session-shell.py:134-149`
**Issue:** `_write_journal` writes the pending record and atomically renames it, but never calls `fsync` on the temporary file or the parent directory. If the process or host loses power after the SSO permission update but before filesystem buffers are committed, the shell grant can remain active while the journal needed to verify and remove it is lost. `close_active_grant` also unlinks the journal without syncing the directory (lines 190-193), so a successful cleanup can reappear after a crash.
**Fix:** Flush and `fsync` the journal file before rename, then `fsync` the containing directory after rename; after unlink, `fsync` the directory again. Treat any durability error as a hard stop before the policy write, and add tests that inject failures around the persistence steps.

---

_Reviewed: 2026-12-05T01:29:30Z_
_Reviewer: gsd-code-reviewer_
_Depth: standard_

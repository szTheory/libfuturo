---
phase: quick-261104-mjg
fixed_at: 2026-11-04T23:06:21Z
review_path: .planning/quick/261104-mjg-polish-native-host-loading-menu-window-s/261104-mjg-REVIEW.md
iteration: 1
findings_in_scope: 2
fixed: 2
skipped: 0
status: all_fixed
---

# Quick 261104-mjg: Code Review Fix Report

**Fixed at:** 2026-11-04T23:06:21Z  
**Source review:** `.planning/quick/261104-mjg-polish-native-host-loading-menu-window-s/261104-mjg-REVIEW.md`  
**Iteration:** 1

**Summary:**
- Findings in scope: 2
- Fixed: 2
- Skipped: 0

## Fixed Issues

### CR-01: Disable Open controls as shutdown drain begins

**Files modified:** `tests/installed-macos-host/main.m`  
**Commit:** `554bbe0`

`requestDrainWithCompletion:` now refreshes the Open button and File menu immediately after marking close requested. The existing close-during-drain test now sends Cmd+O while the guest call is still held and asserts the button/menu are disabled, the active panel stays unchanged, and neither the action-dispatch nor panel-request counter increments.

**Verification (isolated worktree):** host target build passed; `native_lifecycle` passed (1/1); `git diff --check` passed.

### WR-01: Preserve scheduler journey diagnostics on failure

**Files modified:** `tests/installed-macos-host/run-native-open-retry.sh`  
**Commit:** `5b09daf`

The failure trap now prints `scheduler-result.txt.progress` with the existing panel and CLI progress logs before removing its scratch directory.

**Verification (isolated worktree):** `sh -n tests/installed-macos-host/run-native-open-retry.sh` passed; `git diff --check` passed.

---

_Fixed: 2026-11-04T23:06:21Z_  
_Fixer: gsd-code-fixer_  
_Iteration: 1_

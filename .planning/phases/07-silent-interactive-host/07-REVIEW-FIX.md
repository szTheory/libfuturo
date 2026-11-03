---
phase: 07
fixed_at: 2026-11-03T11:52:09Z
review_path: .planning/phases/07-silent-interactive-host/07-REVIEW.md
iteration: 1
findings_in_scope: 1
fixed: 1
skipped: 0
status: all_fixed
---

# Phase 07: Code Review Fix Report

**Fixed at:** 2026-11-03T11:52:09Z  
**Source review:** `.planning/phases/07-silent-interactive-host/07-REVIEW.md`  
**Iteration:** 1

**Summary:**
- Findings in scope: 1
- Fixed: 1
- Skipped: 0

## Fixed Issues

### WR-01: Failure cleanup does not wait for the native app to exit

**Files modified:** `tests/installed-macos-host/run-native-smoke.sh`, `tests/installed-macos-host/native-smoke-cleanup.sh`, `tests/installed-macos-host/test-native-smoke-cleanup.sh`
**Commit:** `80e4371`
**Applied fix:** Failure cleanup stops the owned `open` launcher, sends TERM only to app processes whose command includes this smoke's unique result path, polls for exit, and escalates to KILL only for those remaining owned PIDs. It verifies exit before deleting scratch; if the app remains after bounded KILL polling, it preserves scratch and reports the owned PIDs. A focused shell control covers graceful TERM exit, KILL escalation and still-alive scratch preservation inside the existing smoke wrapper before its single AppKit launch.

## Verification

Ran in the isolated review-fixer worktree:

- `sh -n` on the smoke wrapper and both helper scripts — passed.
- `/bin/sh tests/installed-macos-host/test-native-smoke-cleanup.sh` — passed all three cleanup cases.
- `git diff --check` — passed.

After the worktree fix was merged, the main checkout passed `./scripts/check.sh`: root CTest 30/30, relocated host CTest 9/9, and 35/35 required result rows. The host CTest log contains the cleanup-control marker and production-view marker. The host app exited successfully; a post-run query found no remaining `installed_macos_host` or `libfuturo-host-smoke` process.

Evidence: overall run `libfuturo-relocate.OEnzZK`, source commit `80e4371943ba187991c2752c8838ab1bc052457f`; host report `build/check/relocation-reports/relocate-libfuturo-relocate.fPVn1f.txt`; cleanup marker in `build/check/relocation-reports/host-artifacts/libfuturo-relocate.fPVn1f/ctest-log.txt`.

---

_Fixed: 2026-11-03T11:52:09Z_  
_Fixer: the agent (gsd-code-fixer)_  
_Iteration: 1_

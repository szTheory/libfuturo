---
phase: 07
fixed_at: 2026-11-03T13:33:20Z
review_path: .planning/phases/07-silent-interactive-host/07-REVIEW.md
iteration: 3
findings_in_scope: 3
fixed: 3
skipped: 0
status: all_fixed
---

# Phase 07: Code Review Fix Report

**Fixed at:** 2026-11-03T13:33:20Z
**Source review:** `.planning/phases/07-silent-interactive-host/07-REVIEW.md`
**Iteration:** 3

**Summary:**
- Findings in scope: 3
- Fixed: 3
- Skipped: 0

## Fixed Issues

### CR-01: Failed runs delete their scratch evidence

**Files modified:** `tests/installed-macos-host/native-smoke-cleanup.sh`, `tests/installed-macos-host/run-native-smoke.sh`, `tests/installed-macos-host/test-native-smoke-cleanup.sh`
**Commit:** `a4d5689`
**Status:** fixed: requires human verification
**Applied fix:** Nonzero-run cleanup now preserves scratch regardless of whether the exact app instance was confirmed terminated and the supervisor reaped. Scratch removal remains exclusive to the successful path after result validation and exact-instance termination. A focused control verifies a failed run keeps scratch and never requests removal after confirmed termination. The production-view RGB and geometry result markers and exact-instance LaunchServices cleanup remain intact.

### WR-01: The CTest timeout can expire before bounded cleanup completes

**Files modified:** `tests/installed-macos-host/CMakeLists.txt`
**Commit:** `8fc66b0`
**Status:** fixed
**Applied fix:** Raised `native_window_smoke`'s outer timeout to 120 seconds. The documented inner limits total 64 seconds (30 seconds for LaunchServices, 20 seconds for the result, and 14 seconds for cleanup), leaving 56 seconds for setup, scheduling, and process teardown.

### WR-02: Cleanup controls do not exercise supervisor protocol errors

**Files modified:** `tests/installed-macos-host/CMakeLists.txt`, `tests/installed-macos-host/native-smoke-supervisor.m`, `tests/installed-macos-host/native-smoke-protocol.c`, `tests/installed-macos-host/native-smoke-protocol.h`, `tests/installed-macos-host/test-native-smoke-protocol.c`
**Commit:** `4a1a12a`
**Status:** fixed: requires human verification
**Applied fix:** Extracted the request parser and sequence handling into a pure C protocol module shared by the AppKit supervisor and a no-AppKit control executable. The control sends signed, zero, overflowing, trailing-field, NUL-containing, oversized, and stale requests, then confirms a later valid request is acknowledged and handled.

## Verification

Checks ran in the isolated review-fix worktree at `$HOME/projects/libfuturo/.claude/worktrees/rf-07-3415-1762198786`:

- `sh -n` on the smoke wrapper and cleanup scripts — passed.
- `sh tests/installed-macos-host/test-native-smoke-cleanup.sh` — passed, including failed-run scratch preservation after confirmed termination.
- Strict C compilation of the shared protocol and its control executable, followed by running the control — passed.
- Strict Objective-C syntax check of `native-smoke-supervisor.m` — passed.
- `git diff --check` — passed.

The full installed-host CTest suite and LaunchServices window smoke were not run in this fixer.

---

_Fixed: 2026-11-03T13:33:20Z_
_Fixer: the agent (gsd-code-fixer)_
_Iteration: 3_

## Verification Follow-up — LaunchServices State Race

The canonical native smoke exposed a failure-cleanup race after the host had written its success result: `NSRunningApplication.terminate()` returned false while the supervisor still had not confirmed termination. The supervisor now retains and observes that same app instance through a bounded normal grace, then a bounded force-termination observation. It does not infer process state from the request return value or signal a PID.

The elevated canonical `./scripts/check.sh` then passed on macOS 26.6.2 arm64: root CTest 30/30, relocated host CTest 11/11, and all 35 required result rows. Process facts recorded the host CTest exit as 0 with no timeout; a post-run process query found no smoke app or supervisor. Current run identity: `libfuturo-relocate.cLkc3G`; host evidence: `libfuturo-relocate.1oNMlS`.

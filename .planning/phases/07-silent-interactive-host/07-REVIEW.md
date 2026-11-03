---
phase: 07-silent-interactive-host
reviewed: 2026-11-03T11:46:33Z
depth: standard
files_reviewed: 13
files_reviewed_list:
  - CMakeLists.txt
  - cmake/CheckMacOSHostEvidence.cmake
  - cmake/ValidateRequiredResults.cmake
  - docs/development.md
  - docs/native-macos-host.md
  - scripts/check.sh
  - tests/installed-consumer/relocate-consumer.sh
  - tests/installed-macos-host/CMakeLists.txt
  - tests/installed-macos-host/LFInputState.h
  - tests/installed-macos-host/LFInputState.m
  - tests/installed-macos-host/LFInputTests.m
  - tests/installed-macos-host/main.m
  - tests/installed-macos-host/run-native-smoke.sh
findings:
  critical: 0
  warning: 1
  info: 0
  total: 1
status: issues_found
---

# Phase 07: Code Review Report

**Reviewed:** 2026-11-03T11:46:33Z
**Depth:** standard
**Files Reviewed:** 13
**Status:** issues_found

## Summary

Reviewed the production-view capture and marker path, its relocated evidence validator, the Phase 07 native host changes, and the remaining scoped files. The prior CTest PID warning is fixed. One failure-path cleanup gap remains in the native smoke wrapper: it signals the owned app but does not confirm that the app has exited before deleting its scratch directory and returning.

## Narrative Findings (AI reviewer)

### WR-01: Failure cleanup does not wait for the native app to exit

**Classification:** WARNING
**File:** `tests/installed-macos-host/run-native-smoke.sh:39-43`
**Issue:** On a failed smoke, `cleanup` sends `SIGTERM` to matching test processes, then terminates the `open` launcher and removes the scratch directory. It never polls `current_test_pids` after sending the signal. The app can still be starting or shutting down when this wrapper returns, leaving a native window/process that can overlap the next check and can attempt to write into a removed result directory. Successful runs do verify exit, but timeout and other failure paths do not.
**Fix:** After signaling only app processes whose command line contains this run's unique result path, wait for `current_test_pids` to become empty within a bound. If needed, escalate to `SIGKILL` only for those same owned PIDs, then confirm exit before removing scratch or returning.

---

_Reviewed: 2026-11-03T11:46:33Z_
_Reviewer: the agent (gsd-code-reviewer)_
_Depth: standard_

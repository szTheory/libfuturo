---
phase: quick-261104-mjg
reviewed: 2026-11-04T23:00:39Z
depth: standard
files_reviewed: 5
files_reviewed_list:
  - docs/native-macos-host.md
  - tests/installed-macos-host/CMakeLists.txt
  - tests/installed-macos-host/main.m
  - tests/installed-macos-host/run-native-lifecycle.sh
  - tests/installed-macos-host/run-native-open-retry.sh
findings:
  critical: 1
  warning: 1
  info: 0
  total: 2
status: issues_found
---

# Quick 261104-mjg: Code Review Report

**Reviewed:** 2026-11-04T23:00:39Z  
**Depth:** standard  
**Files Reviewed:** 5  
**Status:** issues_found

## Summary

The focused host journeys and their final marker are well structured, and the session/generation checks cover the main stale-callback paths. One required interaction state is not propagated when shutdown begins: Open can remain visibly enabled during the drain and then silently do nothing. The new scheduler journey also drops its diagnostic progress file on failures that do not first emit the assertion sentinel.

## Narrative Findings (AI reviewer)

### CR-01: Open controls stay enabled during the shutdown drain

**Severity:** BLOCKER  
**File:** `tests/installed-macos-host/main.m:757-761, 1441-1449`

**Issue:** `requestDrainWithCompletion:` sets `_closeRequested`, which makes `canOpenContent` false, but does not call `updateOpenAction`. A normal close therefore leaves the button's previous enabled state in place while the host drains the session. The drain can wait for an already-reserved guest call, so this is not necessarily a single event-loop tick. During that interval, clicking Open dispatches `openContent:`, which reaches the new `canOpenContent` guard and returns without opening anything. The File menu's stored enabled state is likewise not refreshed from the close transition. This breaks the accepted requirement that button, menu, and Command-O agree while closing and specifically recreates the guarded no-op the change is intended to remove.

**Fix:** Call `updateOpenAction` immediately after `_closeRequested = YES` (on the already-required main thread), before draining/canceling work. Add a close-during-drain assertion that the button and menu are disabled and a Command-O event does not increment the action or panel-request counters.

### WR-01: Scheduler failure progress is omitted during runner cleanup

**Severity:** WARNING  
**File:** `tests/installed-macos-host/run-native-open-retry.sh:22, 47-58`

**Issue:** The new third journey writes diagnostics to `scheduler-result.txt.progress`, but the failure trap only dumps `result.txt.progress` and `cli-result.txt.progress`. If the scheduler app exits early or times out before writing a result and without a `test-assertion-failed` line, the runner removes its scratch directory without printing the scheduler trace. That makes the newly added failure path materially harder to diagnose than the existing two journeys.

**Fix:** Include `"$SCRATCH/scheduler-result.txt.progress"` in the cleanup diagnostic loop (or iterate over all journey progress paths from one shared list).

---

_Reviewed: 2026-11-04T23:00:39Z_  
_Reviewer: gsd-code-reviewer_  
_Depth: standard_

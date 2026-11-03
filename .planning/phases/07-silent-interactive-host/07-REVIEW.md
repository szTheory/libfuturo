---
phase: 07-silent-interactive-host
reviewed: 2026-11-03T08:27:31Z
depth: standard
files_reviewed: 25
files_reviewed_list:
  - CMakeLists.txt
  - cmake/CheckMacOSHostEvidence.cmake
  - cmake/ValidateRequiredResults.cmake
  - scripts/check.sh
  - tests/installed-consumer/relocate-consumer.sh
  - tests/installed-macos-host/CMakeLists.txt
  - tests/installed-macos-host/LFHost.h
  - tests/installed-macos-host/LFHostSession.m
  - tests/installed-macos-host/LFHostTests.m
  - tests/installed-macos-host/main.m
  - tests/installed-macos-host/run-native-smoke.sh
  - tests/installed-macos-host/LFContentReader.h
  - tests/installed-macos-host/LFContentReader.m
  - tests/installed-macos-host/LFContentTests.m
  - tests/installed-macos-host/run-native-open-retry.sh
  - tests/installed-macos-host/LFInputState.h
  - tests/installed-macos-host/LFInputState.m
  - tests/installed-macos-host/LFInputTests.m
  - tests/installed-macos-host/LFHostInputTests.m
  - tests/installed-macos-host/LFHostTimingTests.m
  - tests/installed-macos-host/run-native-lifecycle.sh
  - tests/installed-macos-host/LFDisplayAdapter.h
  - tests/installed-macos-host/LFDisplayAdapter.m
  - tests/installed-macos-host/LFDisplayTests.m
  - docs/native-macos-host.md
findings:
  critical: 0
  warning: 1
  info: 0
  total: 1
status: issues_found
---

# Phase 07: Code Review Report

**Reviewed:** 2026-11-03T08:27:31Z
**Depth:** standard  
**Files Reviewed:** 25
**Status:** issues_found

## Summary

Reviewed the native host, content/input/display adapters, lifecycle harnesses, relocation scripts, and required-result validators. One evidence-validation defect allows malformed process identity to pass the host evidence gate. Follow-up reviews of the input-beep fix since `0c61f57` found no additional bugs in typed-letter/US-position routing, independent alias hold state, consumption of unmapped game-view keys, tests, marker propagation, or documentation.

## Warnings

### WR-01: CTest PID validation accepts trailing garbage

**Classification:** WARNING  
**File:** `cmake/CheckMacOSHostEvidence.cmake:552`
**Issue:** The PID expression `^[1-9][0-9]*` has no end anchor, so values such as `123garbage` satisfy the host evidence validator's process-facts check. This weakens the validator's claim that the report contains a valid positive CTest process identifier.
**Fix:** Require the entire field to be decimal digits, for example `^[1-9][0-9]*$`.

---

_Reviewed: 2026-11-03T08:00:27Z_  
_Reviewer: the agent (gsd-code-reviewer)_  
_Depth: standard_

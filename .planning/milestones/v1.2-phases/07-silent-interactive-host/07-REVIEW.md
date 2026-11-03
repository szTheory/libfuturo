---
phase: 07-silent-interactive-host
reviewed: 2026-11-03T19:29:44Z
depth: standard
files_reviewed: 21
files_reviewed_list:
  - CMakeLists.txt
  - cmake/CheckMacOSHostEvidence.cmake
  - cmake/ValidateRequiredResults.cmake
  - docs/development.md
  - docs/native-macos-host.md
  - scripts/check.sh
  - tests/installed-consumer/relocate-consumer.sh
  - tests/installed-macos-host/CMakeLists.txt
  - tests/installed-macos-host/LFContentReader.h
  - tests/installed-macos-host/LFContentReader.m
  - tests/installed-macos-host/LFContentTests.m
  - tests/installed-macos-host/LFHost.h
  - tests/installed-macos-host/LFHostInputTests.m
  - tests/installed-macos-host/LFHostSession.m
  - tests/installed-macos-host/LFHostTests.m
  - tests/installed-macos-host/LFInputState.h
  - tests/installed-macos-host/LFInputState.m
  - tests/installed-macos-host/LFInputTests.m
  - tests/installed-macos-host/main.m
  - tests/installed-macos-host/run-native-open-retry.sh
  - tests/installed-macos-host/run-native-smoke.sh
findings:
  critical: 0
  warning: 1
  info: 0
  total: 1
  necessity: 0
status: issues_found
---

# Phase 7: Code Review Report

**Reviewed:** 2026-11-03T19:29:44Z
**Depth:** standard
**Files Reviewed:** 21
**Status:** issues_found

## Summary

The native host, content reader, input handling, and evidence validation were reviewed in the supplied scope. The nested macOS-host test runner has a shorter whole-suite deadline than the individual CTest deadlines it wraps, so a valid slow run can be terminated before its test-level timeout. No critical issue was verified.

## Warnings

### WR-01: Outer host-suite timeout can kill a test within its own timeout

**File:** `tests/installed-consumer/relocate-consumer.sh:860`
**Issue:** The `macos-host` CTest process is wrapped with a 90-second deadline, while `native_window_smoke` is explicitly allowed 120 seconds (`tests/installed-macos-host/CMakeLists.txt:330-335`) and `native_lifecycle` is allowed 90 seconds (`:365-374`). CTest runs this suite serially by default, so earlier tests also consume time before those deadlines begin. If the native window smoke needs 90–120 seconds but remains within its own timeout, `run_bounded` terminates the entire CTest process at 90 seconds and reports a failure. The enclosing top-level `installed_macos_host` test also has a 300-second deadline (`CMakeLists.txt:262-270`), which must accommodate any larger nested budget.
**Fix:** Make the outer deadlines consistent with the nested suite: allow the `macos-host` stage enough time for the serial CTest timeout budget plus setup and cleanup, and raise the top-level `installed_macos_host` timeout to cover the full relocation route. Alternatively, reduce the inner CTest limits to fit a deliberately smaller whole-suite budget.

---

_Reviewed: 2026-11-03T19:29:44Z_
_Reviewer: the agent (gsd-code-reviewer)_
_Depth: standard_

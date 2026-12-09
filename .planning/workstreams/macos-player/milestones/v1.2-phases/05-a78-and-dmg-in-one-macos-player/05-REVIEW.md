---
phase: 05-a78-and-dmg-in-one-macos-player
reviewed: 2026-11-20T18:31:44Z
depth: standard
files_reviewed: 7
files_reviewed_list:
  - src/macos-host/LFHostSession.m
  - src/macos-host/LFHostApplication.m
  - tests/installed-macos-host/LFHostTests.m
  - tests/installed-macos-host/check-product-boundary.py
  - tests/installed-macos-host/run-native-lifecycle.sh
  - tests/installed-macos-host/run-native-open-retry.sh
  - tests/installed-macos-host/CMakeLists.txt
findings:
  critical: 0
  warning: 0
  info: 0
  total: 0
  necessity: 0
status: clean
---

# Phase 05: Code Review Report

**Reviewed:** 2026-11-20T18:31:44Z  
**Depth:** standard  
**Files Reviewed:** 7  
**Status:** clean

## Summary

Re-reviewed the current steady-failure path and its installed-host control, DMG surface/audio ordering, lifecycle and open/retry timeouts, and the final `LF_MACOS_HOST_TESTING` guard in the app. WR-03 is resolved: steady failure stops and drains the session before notifying the app, which clears Ready state and disables game actions before showing the retryable error; the installed-host control checks cleanup and retry availability. WR-04 is resolved: the surface is validated before PCM is scheduled, and the invalid-shade control checks that no audio or frame is published. WR-05 is resolved: the lifecycle CTest timeout now exceeds its five sequential watchdogs. WR-06 is resolved: `native_open_retry` has a 90-second CTest timeout for its four serial 14-second result and 2-second exit waits, plus setup and cleanup headroom; the recorded exact test passed 1/1 in 13.32 seconds and its supervised app exited. The final app guard keeps test-only imports, state, result mutation and harness controls out of the product compilation path; CMake defines `LF_MACOS_HOST_TESTING` only for the installed test host. Earlier CR-01, WR-01, and WR-02 remain resolved. The canonical suite passed 24/24 on the bound current effective source, and [the integration record](05-INTEGRATION.md) now binds all source, package, fixture, product, signature, inventory, JUnit, and log identities. No actionable source findings remain.

## Narrative Findings (AI reviewer)

## Resolved Findings

### WR-06: Open/retry CTest timeout is shorter than its serial journey budgets — resolved

**Classification:** WARNING — resolved  
**File:** `tests/installed-macos-host/CMakeLists.txt:885-893; tests/installed-macos-host/run-native-open-retry.sh:82-125,137-200`
**Issue:** `native_open_retry` now runs four fresh app journeys serially: picker retry, CLI retry, scheduler retry, and steady-failure retry. Each call to `wait_for_result` can wait 14 seconds, then allow another 2 seconds for the app to exit. The four bounded waits alone can therefore consume 64 seconds, before LaunchServices startup, fixture setup, and script cleanup, while CTest kills the whole test after 60 seconds. A slow but still in-budget run can be terminated externally before the script completes its assertions and diagnostics.
**Fix and verification:** Raised `native_open_retry`'s CTest timeout to 90 seconds with 26 seconds of setup and cleanup margin. The exact test passed 1/1 in 13.32 seconds, and its supervisor confirmed the app process exited.

---

_Reviewed: 2026-11-20T18:31:44Z_  
_Reviewer: the agent (gsd-code-reviewer)_  
_Depth: standard_

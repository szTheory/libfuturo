---
phase: 01-product-a78-playback-app
reviewed: 2026-11-13T01:55:04Z
depth: standard
files_reviewed: 12
files_reviewed_list:
  - CMakeLists.txt
  - cmake/CheckMacOSHostEvidence.cmake
  - cmake/ValidateGabbaBoyResults.cmake
  - scripts/check.sh
  - src/macos-host/LFHostApplication.m
  - tests/gabbaboy_result_controls.cmake
  - tests/installed-consumer/relocate-consumer.sh
  - tests/installed-consumer/relocate-gabbaboy.sh
  - tests/installed-macos-host/CMakeLists.txt
  - tests/installed-macos-host/LFHostInputTests.m
  - tests/installed-macos-host/product-app-supervisor.m
  - tests/installed-macos-host/run-native-open-retry.sh
findings:
  critical: 0
  warning: 0
  info: 0
  total: 0
  necessity: 0
status: clean
---

# Phase 01: Code Review Report

**Reviewed:** 2026-11-13T01:55:04Z
**Depth:** standard
**Files Reviewed:** 12
**Status:** clean

## Summary

Reviewed the twelve scoped implementation and test files, including the picker retry path, evidence validation, and input oracle update. CR-01 is resolved, and the focused follow-up found no additional issue. The source-route control changes the actual hash-checked process-facts artifact, refreshes its report identity, and verifies that unrelated suite failures do not invalidate seven passing source-route cases. Signal and timeout evidence remain fatal, and the isolated installed route still requires process exit zero. The input-session test now checks each core advance's input and image, and permits strictly increasing delivered-frame sequences to skip values when the host coalesces main-queue invalidations. The review scope is local macOS arm64; it does not establish behavior on other platforms or architectures.

Final verification passed after that input-oracle change: all 51 canonical CTest checks passed in 289.85 seconds, required-result validation passed all 64 rows, and the relocated save/restart, fresh-process snapshot, and battery fresh-process snapshot routes passed. The relocated native macOS host route also passed. The measured corpus run was 75.92 seconds and instrumentation inspection was 13.10 seconds; the 240/30 second bounds retain headroom without removing checks.

## Narrative Findings (AI reviewer)

### CR-01: RESOLVED — Unrelated CTest failures no longer reject the GabbaBoy source route

**Severity:** Closed (prior BLOCKER)
**File:** `cmake/ValidateGabbaBoyResults.cmake:544-557`
**Related evidence:** `scripts/check.sh:429-460,612-650`; `tests/gabbaboy_result_controls.cmake:536-552`

**Original issue:** The source-route validator required the whole-suite `ctest-process-facts.txt` to contain `exit_status=0`, so a failure in an unrelated CTest case rejected the GabbaBoy route despite its own seven passing cases.

The original negative control changed only `suite_ctest_exit`; it did not exercise the process-facts gate.

**Resolution:** Source-route process facts are validated as well-formed and must match the report's suite status. Signals and timeouts are rejected for both routes; a nonzero process exit is allowed only for the source route, whose seven required cases are independently verified as passing. The installed route still requires process exit zero. The updated positive control changes the real hash-checked source process-facts artifact, refreshes the report hash and identity, and passes. The focused reviewer found no additional issue.

---

_Reviewed: 2026-11-13T00:51:58Z_
_Reviewer: the agent (gsd-code-reviewer)_
_Depth: standard_

## Follow-up Review: Coalesced Native Frame Delivery

The final input-session delta was reviewed after the full check. No blocking or nonblocking findings. The observer bounds storage, validates each advance's sequence, sampled mask, and video oracle; the callback checks increasing delivered sequence numbers and verifies each delivered frame against the matching per-advance oracle. Transition queue access is synchronized. The CTest marker requires the expected input steps and sixteen delivered frames while allowing a larger number of core samples.

_Reviewed: 2026-11-13T01:55:04Z_
_Reviewer: the agent (gsd-code-reviewer)_
_Depth: focused_

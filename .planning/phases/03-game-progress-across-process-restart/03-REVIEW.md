---
phase: 03-game-progress-across-process-restart
reviewed: 2026-11-01T13:22:59Z
depth: standard
files_reviewed: 15
files_reviewed_list:
  - CMakeLists.txt
  - cmake/ExpectNesturbatorSaveRestart.cmake
  - docs/nesturbator-profile.md
  - docs/nesturbator-save-fixture.md
  - docs/nesturbator-seams.md
  - docs/synthetic-profile.md
  - include/libfuturo/libfuturo.h
  - scripts/check.sh
  - src/libfuturo_internal.h
  - src/nesturbator_adapter.c
  - src/synthetic.c
  - tests/nesturbator_save_fixture.h
  - tests/nesturbator_save_oracle.h
  - tests/nesturbator_session.c
  - tests/synthetic_boundaries.c
findings:
  critical: 0
  warning: 4
  info: 0
  total: 4
status: issues_found
---

# Phase 03: Code Review Report

**Reviewed:** 2026-11-01T13:22:59Z  
**Depth:** standard  
**Files Reviewed:** 15  
**Status:** issues_found

## Summary

Reviewed the Phase 03 media API and adapters, generated save fixture and oracle, persistence consumer, CMake process driver, canonical check route, and profile/seam documentation. The bounded save parsing and pre-rename replacement path are consistent with the stated local macOS arm64 scope. The final required route no longer exercises both independent successful restorers described in the Phase 03 Plan 01 summary; the failure test's acknowledgment assertion also does not observe an acknowledgment state.

## Narrative Findings (AI reviewer)

### Warnings

#### WR-01: Only one fresh restorer is exercised

**Severity:** WARNING  
**File:** `cmake/ExpectNesturbatorSaveRestart.cmake:103-117`  
**Issue:** The required driver invokes `--save-restorer` once, after the injected failed update. The final code has no other restorer invocation (`run_save_restorer` is only called from that mode), so the canonical route does not retain the two independent fresh-process restores of the same successful commit specified in Plan 03-01 and its summary. The current run checks recovery after the failed update, but does not check repeat restoration from the unchanged successful commit in two isolated restorer processes.  
**Fix:** Invoke the restorer in a second process against the same committed `save_path` (for example, once before the failed update and once after it), and require the continuation marker and zero exit status from both invocations.

#### WR-02: Failed-acknowledgment check cannot observe an acknowledgment change

**Severity:** WARNING  
**File:** `tests/nesturbator_session.c:2657-2661,2701-2704`  
**Issue:** `failed_acknowledgment` is zero-initialized and is never passed to the staging or acknowledgment functions. The assertion `failed_acknowledgment.committed != 0` therefore only rechecks its initial value; it cannot catch a failed-write path that changes an acknowledgment. Likewise, `previous_acknowledgment` is reconstructed from the save file in this process, so the test proves that the prior envelope can be revalidated after failure, not that a prior acknowledgment record remained unchanged. The emitted `new-ack=none` marker overstates what this assertion establishes.  
**Fix:** Either keep an observable acknowledgment record in the modeled host state and compare its full payload, extent, and generation before and after the failed stage, or narrow the assertion and marker to say that the prior committed envelope remains byte-identical and can be revalidated.

#### WR-03: Outer CTest timeout is shorter than the driver's own timeout budget

**Severity:** WARNING  
**File:** `CMakeLists.txt:108`  
**Issue:** `nesturbator_save_restart` has a 60-second CTest timeout, while its four sequential `execute_process` calls allow 10 seconds for fixture generation and 20 seconds each for writer, failed writer, and restorer (`cmake/ExpectNesturbatorSaveRestart.cmake:37-43,71-77,87-93,103-109`). Their combined bound is 70 seconds before CMake overhead. CTest can kill the driver before an individually bounded child reaches its own timeout, preventing the driver's failure cleanup and diagnostics and making the effective per-stage limits misleading.  
**Fix:** Raise the CTest timeout above the combined child limits with margin, or reduce the child limits so their sum is safely below 60 seconds.

#### WR-04: Public media identity pointer lifetime is unspecified

**Severity:** WARNING  
**File:** `include/libfuturo/libfuturo.h:136-141,188-201`  
**Issue:** `lf_media_info.identity` is a `const char *`, but the public contract describes what the identity means without stating who owns the string or how long it remains valid. The current adapter returns static storage, but callers cannot rely on that implementation detail from the API declaration when retaining identity metadata after a call or instance destruction. The real-profile ownership section documents the load-result configuration string lifetime but leaves this field unspecified.  
**Fix:** Document that `identity` is an immutable library-owned string and state its validity lifetime in the public API contract and real-profile ownership table.

---

_Reviewed: 2026-11-01T13:22:59Z_  
_Reviewer: the agent (gsd-code-reviewer)_  
_Depth: standard_

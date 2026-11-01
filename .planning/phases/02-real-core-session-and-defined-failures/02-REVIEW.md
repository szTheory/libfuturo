---
phase: 02-real-core-session-and-defined-failures
reviewed: 2026-11-01T03:30:31Z
depth: standard
files_reviewed: 12
files_reviewed_list:
  - src/synthetic.c
  - src/nesturbator_adapter.c
  - src/libfuturo_internal.h
  - include/libfuturo/libfuturo.h
  - tests/synthetic_boundaries.c
  - tests/nesturbator_probe.c
  - tests/nesturbator_session.c
  - examples/synthetic/main.c
  - CMakeLists.txt
  - cmake/NesturbatorProbe.cmake
  - cmake/ExpectNesturbatorOracleFailure.cmake
  - scripts/check.sh
findings:
  critical: 1
  warning: 0
  info: 0
  total: 1
status: issues_found
---

# Phase 02: Code Review Report

**Reviewed:** 2026-11-01T03:30:31Z
**Depth:** standard
**Files Reviewed:** 12
**Status:** issues_found

## Summary

Reviewed the public C API, both backend paths, real and synthetic consumers, and the CMake and shell verification route in the supplied Phase 02 scope. One malformed-load status bug remains in the synthetic profile: a size-correct request with no content or an empty span is reported as unsupported.

## Narrative Findings (AI reviewer)

### CR-01: Synthetic load accepts malformed content fields as unsupported

**Severity:** BLOCKER (Critical tier)
**File:** `src/synthetic.c:367-371`
**Issue:** The synthetic path checks only that the request pointer exists and `struct_size` is exact, then returns `LF_UNSUPPORTED` without validating the required content span. A size-correct request with `content_data == NULL` or `content_size_bytes == 0` is malformed and should return `LF_INVALID_ARGUMENT`; currently clients cannot distinguish invalid input from a valid operation the profile does not support. This also leaves the summary's stated malformed-versus-well-formed status contract incomplete.
**Fix:** Validate the required span fields before returning unsupported, and add public-boundary cases for a NULL content pointer and zero content size that assert `LF_INVALID_ARGUMENT` and unchanged session history.

```c
if (request == NULL || request->struct_size != sizeof(*request) ||
    request->content_data == NULL || request->content_size_bytes == 0U) {
  return LF_INVALID_ARGUMENT;
}
return LF_UNSUPPORTED;
```

---

_Reviewed: 2026-11-01T03:30:31Z_
_Reviewer: the agent (gsd-code-reviewer)_
_Depth: standard_

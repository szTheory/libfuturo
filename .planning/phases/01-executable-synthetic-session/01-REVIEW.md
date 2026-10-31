---
phase: 01-executable-synthetic-session
reviewed: 2026-10-31T23:26:12Z
depth: standard
files_reviewed: 19
files_reviewed_list:
  - .gitignore
  - .github/workflows/native.yml
  - CMakeLists.txt
  - README.md
  - cmake/CheckWorkflow.cmake
  - cmake/ExpectOracleFailure.cmake
  - cmake/NesturbatorProbe.cmake
  - docs/ci-activation.md
  - docs/development.md
  - docs/nesturbator-seams.md
  - docs/synthetic-profile.md
  - examples/synthetic/main.c
  - include/libfuturo/libfuturo.h
  - scripts/check.sh
  - src/synthetic.c
  - tests/nesturbator_probe.c
  - tests/synthetic_boundaries.c
  - tests/synthetic_oracle.h
  - tests/synthetic_session.c
findings:
  critical: 1
  warning: 3
  info: 0
  total: 4
status: issues_found
---

# Phase 01: Code Review Report

**Reviewed:** 2026-10-31T23:26:12Z  
**Depth:** standard  
**Files Reviewed:** 19  
**Status:** issues_found

## Summary

The synthetic implementation and its documented buffer bounds are internally consistent on the selected profile. The pinned nesturbator check can accept and execute modified source while reporting the expected revision, and the workflow checker misses valid quoted trigger keys. The zero-work result also reports input as sampled when no sampling occurred, and most CTests have no timeout in the canonical local route. No build or tests were run for this review.

## Narrative Findings (AI reviewer)

### CR-01 [BLOCKER]: The dependency pin check runs after configuration and accepts a dirty checkout

**File:** `cmake/NesturbatorProbe.cmake:22`  
**Issue:** `FetchContent_MakeAvailable(nesturbator)` populates the source and adds it to the build before the origin and `HEAD` checks at lines 35–60 run. The checks also never inspect the fetched worktree. If a previously populated `build/check/_deps/nesturbator-src` has edited tracked files, its Git `HEAD` and origin still match, so the modified code is configured and built. `CMakeLists.txt` then passes the constant `_nesturbator_commit` as the probe's source-revision marker, allowing the test to report the pinned revision for different source bytes. This breaks the exact-source integrity claim and can execute unverified dependency CMake code before the check rejects anything.
**Fix:** Populate without adding the dependency, validate the source directory, origin, full `HEAD`, and a clean worktree (including untracked files), then add the verified source directory. Derive the probe marker only from that verified revision.

### WR-01 [WARNING]: Zero-work advances report pending buttons as sampled input

**File:** `src/synthetic.c:257-271`  
**Issue:** `out->sampled_buttons` is copied from `pending_buttons` before the zero-work early return. The call succeeds while the profile documentation says zero-work advances do not sample input, so the result field claims a sample that did not occur. The same assignment also appears on rejected positive-work calls.
**Fix:** Define sampling metadata only for calls that execute positive work. Add an explicit validity indication or document a result value that consumers must ignore whenever `actual_units` is zero.

### WR-02 [WARNING]: Quoted workflow event keys bypass the manual-only check

**File:** `cmake/CheckWorkflow.cmake:41-52`  
**Issue:** The trigger scanner only recognizes bare keys matching `  event:`. A valid YAML event key written as `  "push":` or `  "pull_request":` is ignored, while the existing `workflow_dispatch` still satisfies the required trigger count. The checker can therefore report a manual-only workflow even after another event has been added; if activation is later enabled, that event can start hosted runs outside the recorded manual-only policy.
**Fix:** Parse the workflow's `on` mapping, including quoted keys, or validate that the complete trigger block exactly matches the supported manual-only form.

### WR-03 [WARNING]: Most required CTests have no execution timeout

**File:** `CMakeLists.txt:55-79`; `scripts/check.sh:148`  
**Issue:** Only `oracle_negative_control` and `nesturbator_probe` receive CTest timeouts. The canonical script runs CTest without a global timeout, so a hung `synthetic_tracer`, `synthetic_session`, or `synthetic_boundaries` executable can leave local verification waiting indefinitely. The hosted job's 20-minute limit does not bound local runs.
**Fix:** Set a reasonable timeout for every required test, or provide a CTest default timeout in the canonical command while retaining any tighter per-test limits.

---

_Reviewed: 2026-10-31T23:26:12Z_  
_Reviewer: the agent (gsd-code-reviewer)_  
_Depth: standard_

---
phase: 11-exact-nesturbator-package-consumer
reviewed: 2026-12-07T03:21:02Z
depth: standard
files_reviewed: 8
files_reviewed_list:
  - CMakeLists.txt (Phase 11 committed additions only)
  - cmake/NesturbatorReleasePackage.cmake
  - cmake/libfuturoConfig.cmake.in
  - scripts/check-nesturbator-archive-architecture.sh
  - scripts/check-nesturbator-package.sh
  - tests/installed-consumer/nesturbator-package/CMakeLists.txt
  - tests/installed-consumer/nesturbator-package/session.c
  - docs/nesturbator-profile.md
findings:
  critical: 0
  warning: 2
  info: 0
  total: 2
  necessity: 0
status: issues_found
---

# Phase 11: Code Review Report

**Reviewed:** 2026-12-07T03:21:02Z  
**Depth:** standard  
**Files Reviewed:** 8  
**Status:** issues_found

## Summary

The exact package route keeps the v0.1.15 package digest-pinned and preserves the explicit experimental boundary. I found two warnings: the evidence writer can create a directory outside the repository before rejecting an escaped destination, and the consumer does not verify that its cumulative frame counter advances with completed work. No critical issues were found. v0.1.15 remains unqualified for formal NES support because it has no release-bound receipt.

## Warnings

### WR-01: Canonical evidence-path validation happens after directory creation

**Severity:** WARNING  
**File:** `scripts/check-nesturbator-package.sh:469-480`  
**Category:** security

**Issue:** The initial prefix check at line 463 is lexical. `mkdir -p "$evidence_parent"` runs before the code resolves that parent and checks its canonical location. For example, `--evidence ../outside/newdir/record.json` is prefixed with the checkout path and passes the lexical case, then `mkdir -p` creates `newdir` outside the repository. The later canonical check rejects the destination, but the out-of-tree side effect has already happened. An in-repository symlink to an external directory has the same ordering problem.

**Fix:** Resolve the parent through its deepest existing ancestor and append any missing path components, then verify the resolved destination is inside the repository before creating directories. Reject `..` escapes early; only call `mkdir -p` after canonical containment passes.

### WR-02: Consumer accepts a stale cumulative frame count

**Severity:** WARNING  
**File:** `tests/installed-consumer/nesturbator-package/session.c:134-143`  
**Category:** test reliability

**Issue:** `frame_is_valid` checks only that `cumulative_units` is nonzero, even though each request has `work_units=1` and a successful result must report `actual_units=1`. It never compares the cumulative count to the previous result. A regression that repeatedly reports the same positive `cumulative_units` can therefore pass while the evidence reports a stale frame total; the separate core-tick monotonicity check does not validate completed frame units.

**Fix:** Carry the prior cumulative unit count into `frame_is_valid` and require the new value to equal the prior value plus `actual_units` (with an overflow check), or assert that equality in `advance_until_color` before updating its outputs.

---

_Reviewed: 2026-12-07T03:21:02Z_  
_Reviewer: the agent (gsd-code-reviewer)_  
_Depth: standard_

---
phase: 01-pal-public-consumer-proof
reviewed: 2026-11-11T20:31:34Z
depth: deep
files_reviewed: 13
files_reviewed_list:
  - CMakeLists.txt
  - cmake/ValidateMuhtariApi8Results.cmake
  - scripts/check-muhtari-api8.sh
  - src/libfuturo_internal.h
  - src/muhtari_adapter.c
  - src/synthetic.c
  - tests/installed-consumer/CMakeLists.txt
  - tests/installed-consumer/muhtari_fixture.h
  - tests/installed-consumer/muhtari_pal.c
  - tests/installed-consumer/muhtari_pal_oracle.h
  - tests/installed-consumer/relocate-muhtari-api8-consumer-stage.sh
  - tests/installed-consumer/relocate-muhtari-api8.sh
  - tests/muhtari_api8_result_controls.cmake
findings:
  critical: 0
  warning: 1
  info: 0
  total: 1
  necessity: 0
status: issues_found
---

# Phase 01: Code Review Report

**Reviewed:** 2026-11-11T20:31:34Z  
**Depth:** deep  
**Files Reviewed:** 13  
**Status:** issues_found

## Summary

The PAL routing, refusal ordering, NTSC adapter path, installed consumer registration, and PAL negative controls are internally consistent. One warning remains: the route evidence fingerprint omits tracked source files that implement PAL dispatch, so dirty changes to those files can be built without changing the recorded source identity. The recorded API 8, API 7, and result-control check outcomes were accepted as supplied; no checks were rerun.

## Warnings

### WR-01: PAL dispatch sources are missing from the route worktree fingerprint

**Severity:** WARNING  
**File:** `scripts/check-muhtari-api8.sh:390-397`; `tests/installed-consumer/relocate-muhtari-api8.sh:290-295`  
**Issue:** Both route generators compute `source_worktree_fingerprint` from a hard-coded `git diff HEAD` path list, but neither list includes `src/synthetic.c` or `src/libfuturo_internal.h`. This phase changes those files to recognize the PAL profile and carry the selection into adapter creation. If either file has an uncommitted edit when the route runs, that edit is compiled into the tested archive while `source_commit` and `source_worktree_fingerprint` remain the same as for the clean checkout. The archive hashes identify the built artifacts, but the report no longer identifies the exact source state that produced them, weakening reproducibility and the source-identity pass gate.
**Fix:** Add `src/synthetic.c` and `src/libfuturo_internal.h` to both `git diff --binary HEAD` path lists. For a durable gate, fingerprint all tracked build inputs and separately hash untracked build inputs, or fail closed when build inputs are dirty or untracked.

## Finding disposition

WR-01 was resolved by Quick task `261111-lkt` in commits `f31c429` and `9b15ecc`. Both API 8 report generators now call the same fail-closed helper, which fingerprints tracked and untracked inputs in all declared build roots. The focused mutation control and its required CTest passed; the post-commit unfiltered route `api8-20261111T211112Z-19824` passed on macOS arm64 and bound both source and installed reports to commit `9b15ecc` and the same nonempty fingerprint. See [Quick verification](../quick/261111-lkt-harden-api8-source-worktree-fingerprints/261111-lkt-VERIFICATION.md). The review status above records its original finding state; no warning remains open for Phase 1.

---

_Reviewed: 2026-11-11T20:31:34Z_  
_Reviewer: the agent (gsd-code-reviewer)_  
_Depth: deep_

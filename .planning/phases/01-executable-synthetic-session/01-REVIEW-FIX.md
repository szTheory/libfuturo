---
phase: 01-executable-synthetic-session
fixed_at: 2026-10-31T23:33:35Z
review_path: .planning/phases/01-executable-synthetic-session/01-REVIEW.md
iteration: 1
findings_in_scope: 4
fixed: 4
skipped: 0
status: all_fixed
---

# Phase 01: Code Review Fix Report

**Fixed at:** 2026-10-31T23:33:35Z  
**Source review:** `.planning/phases/01-executable-synthetic-session/01-REVIEW.md`  
**Iteration:** 1

**Summary:**
- Findings in scope: 4
- Fixed: 4
- Skipped: 0

## Fixed Issues

### CR-01: The dependency pin check runs after configuration and accepts a dirty checkout

**Files modified:** `cmake/NesturbatorProbe.cmake`, `CMakeLists.txt`  
**Commit:** `db4bf16`  
**Applied fix:** Populate nesturbator without adding it, verify its public origin, full pinned revision, and clean tracked/untracked worktree, then add its source directory. The probe marker now comes from the verified revision. The documented SHA remains unchanged.

### WR-01: Zero-work advances report pending buttons as sampled input

**Files modified:** `src/synthetic.c`, `tests/synthetic_boundaries.c`, `docs/synthetic-profile.md`  
**Commit:** `87a81f9`  
**Applied fix:** Leave `sampled_buttons` at zero for zero-work and rejected calls, assert this with pending input set, and document that consumers should use the field only when `actual_units` is positive.  
**Status:** fixed: requires human verification

### WR-02: Quoted workflow event keys bypass the manual-only check

**Files modified:** `cmake/CheckWorkflow.cmake`, `scripts/check.sh`  
**Commit:** `7c4cf68`  
**Applied fix:** Detect unquoted, double-quoted, and single-quoted event keys. The canonical script now verifies negative controls for each spelling and requires the checker to report an unexpected trigger. The authored manual-only workflow remains unchanged.  
**Status:** fixed: requires human verification

### WR-03: Most required CTests have no execution timeout

**Files modified:** `CMakeLists.txt`  
**Commit:** `c6612bf`  
**Applied fix:** Add a 30-second timeout to required consumer tests, retain the 15-second timeouts for the oracle control and nesturbator probe, and fail configuration if any required test lacks a positive timeout.

## Verification

All checks ran in the main checkout at `$HOME/projects/libfuturo` on `gsd/phase-01-executable-synthetic-session`; `.planning/config.json` sets `workflow.use_worktrees` to `false`. No isolated worktree was created.

- `./scripts/check.sh` passed on macOS 26.6.2 arm64 with Apple Clang 21.0.0 and CMake/CTest 4.4.3.
- The workflow checker accepted the authored workflow and rejected unquoted `push`, double-quoted `"push"`, and single-quoted `'pull_request'` extra-event controls with the expected diagnostic.
- A temporary untracked file in the fetched nesturbator source caused CMake configuration to fail on the clean-worktree check before `add_subdirectory`; the file was removed and the fetched source returned to clean status.
- All five required CTests passed: `synthetic_tracer`, `synthetic_session`, `oracle_negative_control`, `synthetic_boundaries`, and `nesturbator_probe`. CTest reported timeouts of 30 seconds for the three consumer tests and 15 seconds for the oracle control and probe. No sanitizer diagnostics were reported.

The manual-only activation gate and pending owner/account review remain unchanged. No activation variable was set, no repository was uploaded, and no hosted CI was dispatched.

---

_Fixed: 2026-10-31T23:33:35Z_  
_Fixer: the agent (gsd-code-fixer)_  
_Iteration: 1_

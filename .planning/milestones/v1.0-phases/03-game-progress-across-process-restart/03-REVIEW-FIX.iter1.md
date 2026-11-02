---
phase: 03
fixed_at: 2026-11-01T13:29:44Z
review_path: .planning/phases/03-game-progress-across-process-restart/03-REVIEW.md
iteration: 1
findings_in_scope: 4
fixed: 4
skipped: 0
status: all_fixed
---

# Phase 03: Code Review Fix Report

**Source review:** [03-REVIEW.md](03-REVIEW.md)
**Iteration:** 1
**Verification ran in:** isolated review-fix worktree; the canonical phase suite remains for the phase verifier.

## Fixed issues

### WR-01: Only one fresh restorer is exercised

**Files:** `cmake/ExpectNesturbatorSaveRestart.cmake`, `scripts/check.sh`
**Commit:** `21513e9`
**Applied fix:** Added a fresh process restore immediately after the successful writer, retained the restore after the failed update, and updated the required route marker. Both restorers require a zero exit and the continuation marker.
**Verification:** Re-read the driver and exact required marker; `bash -n scripts/check.sh` and `git diff --check` passed.

### WR-02: Failed-acknowledgment check cannot observe an acknowledgment change

**Files:** `tests/nesturbator_session.c`, `cmake/ExpectNesturbatorSaveRestart.cmake`
**Commit:** `1014817`
**Applied fix:** Added a host commit helper that updates acknowledgment state only after a successful rename and persisted-envelope validation. The injected failure now compares the complete prior acknowledgment state, including committed flag, extent, generation and payload bytes, then compares that state with the recovered envelope acknowledgment. The marker now describes the prior acknowledgment accurately.
**Verification:** `clang -std=c11 -Wall -Wextra -Werror -Iinclude -Itests -fsyntax-only tests/nesturbator_session.c`, marker inspection and `git diff --check` passed. The canonical `./scripts/check.sh` route then passed all 10 required tests, including failed-update recovery and its exact acknowledgment marker.

### WR-03: Outer CTest timeout is shorter than the driver's own timeout budget

**File:** `CMakeLists.txt`
**Commit:** `306f516`
**Applied fix:** Raised the CTest timeout to 150 seconds. The driver allows 10 seconds for fixture generation, 10 for its digest, and 20 seconds for each of four consumer processes (100 seconds total), leaving 50 seconds for driver and CTest overhead. The canonical check invokes CTest directly without a smaller wrapper timeout.
**Verification:** Re-read the process budgets and canonical CTest invocation; `git diff --check` passed.

### WR-04: Public media identity pointer lifetime is unspecified

**Files:** `include/libfuturo/libfuturo.h`, `docs/nesturbator-profile.md`, `docs/synthetic-profile.md`
**Commit:** `2685f81`
**Applied fix:** Defined the media identity as an immutable library-owned string, valid until its instance is destroyed or linked library code is unloaded, whichever happens first. The header and both profile ownership tables now agree and advise copying the string to retain it longer.
**Verification:** Re-read API and documentation contracts; `git diff --check` passed.

---

_Fixed: 2026-11-01T13:29:44Z_
_Fixer: the agent (gsd-code-fixer)_
_Iteration: 1_

---
phase: 11-exact-nesturbator-package-consumer
fixed_at: 2026-12-07T03:27:27Z
review_path: .planning/workstreams/macos-player/phases/11-exact-nesturbator-package-consumer/11-REVIEW.md
iteration: 1
findings_in_scope: 2
fixed: 2
skipped: 0
status: all_fixed
---

# Phase 11: Code Review Fix Report

**Source review:** `.planning/workstreams/macos-player/phases/11-exact-nesturbator-package-consumer/11-REVIEW.md`  
**Iteration:** 1

## Fixed issues

### WR-01: Validate the evidence path before creating directories

- **File:** `scripts/check-nesturbator-package.sh`
- **Commit:** `7f243e9`
- **Fix:** Resolve the destination through existing symlinks and missing parent components, then check canonical containment before any directory creation. Repeat the check immediately before publication.
- **Verification:** `bash -n` passed. A lexical in-checkout path escaping through `..` was refused with exit status 2 and created no directory.

### WR-02: Require cumulative frame units to advance

- **File:** `tests/installed-consumer/nesturbator-package/session.c`
- **Commit:** `2e23de0`
- **Fix:** Validate each completed frame against the previous cumulative frame count and guard the increment against overflow.
- **Verification:** The final committed-source package and relocated consumer gate passed, including four frame advances and all refusal controls.

## Full verification

The canonical evidence record was refreshed after both fix commits. The exact archive, generated memory-only NROM, relocated installed consumer, native macOS arm64 profile checks, and refusal controls passed. The evidence binds the run to LibFuturo commit `2e23de023c70fc2dde1811e13545bfb1482c94e2` and records that no receipt or formal NES support claim exists.

---

_Fixed: 2026-12-07_  
_Iteration: 1_

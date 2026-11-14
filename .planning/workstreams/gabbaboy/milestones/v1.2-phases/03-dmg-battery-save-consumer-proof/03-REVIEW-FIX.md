---
phase: 03-dmg-battery-save-consumer-proof
fixed_at: 2026-11-14T02:03:18Z
review_path: .planning/workstreams/gabbaboy/phases/03-dmg-battery-save-consumer-proof/03-REVIEW.md
iteration: 1
findings_in_scope: 1
fixed: 1
skipped: 0
status: all_fixed
---

# Phase 03: Code Review Fix Report

**Fixed at:** 2026-11-14T02:03:18Z  
**Source review:** `.planning/workstreams/gabbaboy/phases/03-dmg-battery-save-consumer-proof/03-REVIEW.md`  
**Iteration:** 1

**Summary:**
- Findings in scope: 1
- Fixed: 1
- Skipped: 0

## Fixed Issues

### WR-01: Copy/import fault control bypasses the helper failure return

**Files modified:** `tests/installed-consumer/gabbaboy_session.c`, `.planning/workstreams/gabbaboy/phases/03-dmg-battery-save-consumer-proof/03-REVIEW.md`  
**Commit:** Not created. Staging was blocked because the session's read-only `.git` permissions denied creation of `.git/index.lock`; no permission changes were made.  
**Applied fix:** `copy-import` now forces the helper's local `okay` value false immediately before its assertion branch. The helper emits the injection and assertion diagnostics and returns boolean `0`; the orchestrator exits nonzero without the success marker. The replacement-matrix injection remains separate at the orchestration level.

## Verification

Checks ran in the main checkout because the GabbaBoy workstream sets `workflow.use_worktrees=false`.

- Source refusal and oracle-control CTests: 2/2 passed.
- Installed battery refusal and battery oracle-control CTests: 2/2 passed after rebuilding the consumer against the installed package.
- Build-only regression simulations changed the helper failure branch to `return fail(...)`; both source and installed battery controls rejected the resulting false-green exit code `0`. The fixed source was restored, and the installed consumer was rebuilt and its control passed again.

---

_Fixed: 2026-11-14T02:03:18Z_  
_Fixer: the agent (gsd-code-fixer)_  
_Iteration: 1_

## Follow-up review fix — WR-02

`save_read_file` now retries its one-byte trailing EOF read when interrupted with `EINTR`. It still accepts only EOF (`0`) and rejects trailing bytes or any other read error. This narrow test-harness fix remains uncommitted in the shared worktree.

Verification after the fix:

- Rebuilt `gabbaboy_source_consumer` successfully.
- Focused source save/refusal/oracle CTests passed 4/4.
- `gabbaboy_installed_consumer` passed 1/1 outside the restricted macOS runner; its retained route report records all 14 installed cases and successful checkout/build path denial. Evidence is summarized in [03-QUALIFICATION.md](./03-QUALIFICATION.md).
- The final `bash scripts/check.sh` rerun then passed 60/60 CTests and 73/73 required results; sequential API 8 passed 17/17 CTests. Both runs bind to the same final source fingerprint.
- The reviewer rechecked WR-02 and marked the review clean. It did not rerun tests.

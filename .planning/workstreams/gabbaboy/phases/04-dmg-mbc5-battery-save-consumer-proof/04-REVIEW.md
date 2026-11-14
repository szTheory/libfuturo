# Phase 4 Code Review

## Scope

This interim review covers Plan 04-02 changes in `CMakeLists.txt`, `cmake/ExpectGabbaBoySaveRestart.cmake`, and `tests/installed-consumer/gabbaboy_session.c`. Plans 04-03 and 04-04 remain pending and will extend this review.

## Findings

### P2 — Acknowledgment preservation was not independently asserted

**Finding:** The first refusal implementation reconstructed an acknowledgment from the selected envelope and reused the same host revision in its expected value, so that check was tautological.

**Resolution:** The refusal harness now carries a mutable `host_ack` through the validated-import path and compares it against the saved acknowledgment snapshot after every malformed record and bounded oversize-file rejection. It separately verifies the prior envelope digest and guest generation.

**Verification:** The scoped Luna reviewer rechecked the fix and reported no remaining gap. Focused MBC1/MBC5 save and refusal CTests passed 7/7 after the fix.

## Verdict

No open findings for Plan 04-02. This is not the final Phase 4 review; update it after Plans 04-03 and 04-04.

## Plan 04-03 Final Review

The scoped implementation review initially found report-wiring and source inventory gaps. Follow-up commits `a0645e8`, `4dd5926`, `325b324`, and `5614048` resolved them: the installed report marker is recognized, canonical source evidence now contains the validator's exact 17-row inventory, and the producer control checks active array entries while ignoring comments and here-document text.

The final independent Luna review found no remaining code findings. Syntax checks, the result-control script, and the isolated source route passed. The installed runtime gate remains open because the host rejects nested Seatbelt profile application before downstream configure/build/CTest; that is recorded as an environment blocker in [04-03-SUMMARY.md](04-03-SUMMARY.md), not as a code-review finding.

**Final Plan 04-03 verdict:** Code review closed with no findings. CONS-04 is not complete: run the relocated preflight on a host that supports the per-process deny profile, then continue to Plan 04-04.

## Compiler-preflight follow-up

The maintainer's fresh source build exposed a dirty-worktree compile error: `GABBABOY_BATTERY_EXTENT` was used in the shared source consumer's MBC1 contract before its definition. Commit `609891c` moves the alias definitions before first use and adds a generated-object compile before the dependency build in the short preflight. The direct object compile failed before the fix and passed afterward; the source consumer target then built successfully.

The relocated route again stopped at nested Seatbelt profile application with `sandbox_apply: Operation not permitted`, before downstream configure/build/CTest. The compile finding is resolved; the installed runtime gate remains open.

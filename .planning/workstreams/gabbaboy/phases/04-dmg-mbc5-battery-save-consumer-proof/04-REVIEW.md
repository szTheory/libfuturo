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

The final independent Luna review found no remaining findings in the reviewed implementation commits. Syntax checks, the result-control script, and the isolated source route passed. The managed runner's Seatbelt failure initially appeared to block downstream verification; a later maintainer MacBook Pro run reached downstream compilation and exposed a staged-header omission, recorded below.

**Final Plan 04-03 verdict:** Code review closed with no findings. CONS-04 is not complete: run the relocated preflight on a host that supports the per-process deny profile, then continue to Plan 04-04.

## Compiler-preflight follow-up

The maintainer's fresh source build exposed a dirty-worktree compile error: `GABBABOY_BATTERY_EXTENT` was used in the shared source consumer's MBC1 contract before its definition. Commit `609891c` moves the alias definitions before first use and adds a generated-object compile before the dependency build in the short preflight. The direct object compile failed before the fix and passed afterward; the source consumer target then built successfully.

The relocated route again stopped at nested Seatbelt profile application with `sandbox_apply: Operation not permitted`, before downstream configure/build/CTest. The compile finding is resolved; the installed runtime gate remains open.

## Relocated-header and provenance follow-up

The maintainer MacBook Pro's downstream compile reported that `gabbaboy_mbc5_fixture.h` was missing from the copied consumer source. The relocation script now copies and checks both MBC5 fixture/oracle headers before downstream configure. The MBC5 report provenance previously named the MBC1 fixture header; commit `2fa82cf` updates the producer, validator, and controls to hash the actual `gabbaboy_mbc5_fixture.h`. Commit `590ade0` adds a fast staged-header presence guard.

Shell syntax and the complete MBC5 result-control suite pass after these corrections. The managed runner cannot apply nested Seatbelt, so installed CTests remain unrun. The corrected preflight must be rerun on the maintainer MacBook Pro; the earlier MacBook run only established the missing-header compile failure.

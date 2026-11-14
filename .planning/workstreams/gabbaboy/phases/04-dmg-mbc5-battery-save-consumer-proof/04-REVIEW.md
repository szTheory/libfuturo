# Phase 4 Code Review

## Scope

This review covers Plan 04-02 changes in `CMakeLists.txt`, `cmake/ExpectGabbaBoySaveRestart.cmake`, and `tests/installed-consumer/gabbaboy_session.c`, plus the Plan 04-03 implementation and verification follow-ups. Plan 04-04 remains pending and will extend this review.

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

**Final Plan 04-03 verdict:** Code review closed with no findings. The installed qualification was still pending at this point in the review; the final verification follow-up below closes CONS-04.

## Compiler-preflight follow-up

The maintainer's fresh source build exposed a dirty-worktree compile error: `GABBABOY_BATTERY_EXTENT` was used in the shared source consumer's MBC1 contract before its definition. Commit `609891c` moves the alias definitions before first use and adds a generated-object compile before the dependency build in the short preflight. The direct object compile failed before the fix and passed afterward; the source consumer target then built successfully.

The relocated route again stopped at nested Seatbelt profile application with `sandbox_apply: Operation not permitted`, before downstream configure/build/CTest. The compile finding is resolved; the installed runtime gate remains open.

## Relocated-header and provenance follow-up

The maintainer MacBook Pro's downstream compile reported that `gabbaboy_mbc5_fixture.h` was missing from the copied consumer source. The relocation script now copies and checks both MBC5 fixture/oracle headers before downstream configure. The MBC5 report provenance previously named the MBC1 fixture header; commit `2fa82cf` updates the producer, validator, and controls to hash the actual `gabbaboy_mbc5_fixture.h`. Commit `590ade0` adds a fast staged-header presence guard.

## Final Plan 04-03 verification follow-up

The exact committed source passed the MBC5 preflight and all 17 source consumer CTests. The relocated installed route then passed all 16 tests with checkout/build paths denied. Its report binds source commit `b3c09c4affb1d8bbb4ce27a487d56a3dda1bf086`, behavior revision 3, and the installed artifacts; SHA-256 is `96e77198b6b504a05807a3f2210cbd83e0f8a7d33a0d642eb001c0e7424438aa`.

A cheap report-consistency check caught that the producer and validator still recorded behavior revision 2 while the adapter and public consumer required revision 3. Commit `b3c09c4` updates the source and installed report fields, expected validator value, and negative-control fixture. The focused result-control suite rejects revision-2 evidence and passes with revision 3. The final report now states `dmg_behavior_revision=3`.

The managed runner's nested `sandbox-exec` attempt is restricted before the isolated downstream stage. The exact-source preflight and installed route passed when run with the existing per-process deny profile under elevated command permission. Checkout/build permissions were not changed. No remaining Plan 04-03 findings are open; Plan 04-04 will extend this review to compatibility and documentation.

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

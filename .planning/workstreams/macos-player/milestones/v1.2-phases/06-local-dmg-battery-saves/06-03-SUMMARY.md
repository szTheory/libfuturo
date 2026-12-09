---
phase: 06-local-dmg-battery-saves
plan: 03
subsystem: macos-host
tags: [DMG, battery-save, failure-recovery, regression-tests, verification]
requires:
  - phase: 06-01
    provides: [identity-bound battery store, serialized save lifecycle, app restart proof]
  - phase: 06-02
    provides: [guide and documentation contract]
provides:
  - Negative identity, malformed record, FIFO, stale-session, and write-failure coverage.
  - Three-process headless recovery proof and final focused Phase 6 verification evidence.
affects: [macos-player, v1.2-phase-4-closeout-refresh]
actuals:
  tokens: null # Not measured; shared uncommitted edits prevent isolating a reliable diff size.
  tasks: 3
  commits: 0
tech-stack:
  added: []
  patterns:
    - Open candidate save paths nonblocking and reject non-regular files.
    - Restore the prior record when post-rename readback fails; remove an unconfirmed first record.
    - Use independent literal guest checkpoints in a separate headless recovery process chain.
key-files:
  created:
    - .planning/workstreams/macos-player/phases/06-local-dmg-battery-saves/06-03-SUMMARY.md
  modified:
    - src/macos-host/LFHostBatterySave.h
    - src/macos-host/LFHostBatterySave.m
    - src/macos-host/LFHostSession.m
    - src/macos-host/LFHostApplication.m
    - tests/installed-macos-host/LFHostBatterySaveTests.m
    - tests/installed-macos-host/LFHostSessionTesting.h
    - tests/installed-macos-host/CMakeLists.txt
    - tests/installed-macos-host/run-native-dmg-save-restart.sh
    - tests/installed-macos-host/run-native-dmg-save-app-restart.sh
    - tests/installed-macos-host/LFHostTests.m
    - tests/fixtures/gabbaboy/README.md
key-decisions:
  - "Refuse a stale session write rather than allowing it to overwrite newer committed bytes."
  - "Keep the evidence boundary to generated guest behavior and ordinary injected file-write failures; do not claim lock stress, OS-crash, or power-loss qualification."
  - "Use the focused save/session, A78 tracer, restart, and product-boundary checks without repeating full-screen or the broad Phase 5 GUI suite."
patterns-established:
  - "Treat identity refusal, special-file refusal, stale-write conflict, and failed-readback rollback as separate deterministic store cases."
  - "Inspect saved CTest timing and keep each phase gate proportional to changed behavior."
requirements-completed: [SAVE-07, VERIFY-05, DOC-03]
coverage:
  - id: D1
    description: "Malformed or mismatched saves, a FIFO path, and stale session versions are refused without replacing committed bytes."
    requirement: VERIFY-05
    verification:
      - kind: unit
        ref: "build/macos-player/Testing/Temporary/LastTest.log#host_dmg_battery_save"
        status: pass
    human_judgment: false
  - id: D2
    description: "Pre-rename and post-rename readback failures preserve or restore the last valid save, and a fresh process recovers from it."
    requirement: VERIFY-05
    verification:
      - kind: e2e
        ref: "build/macos-player/Testing/Temporary/LastTest.log#native_dmg_save_restart"
        status: pass
    human_judgment: false
  - id: D3
    description: "The focused save/session, A78 tracer, app restart, and fixture-free product boundary checks pass."
    requirement: SAVE-07
    verification:
      - kind: integration
        ref: "build/macos-player/phase6/focused-ctest-final.log"
        status: pass
    human_judgment: false
  - id: D4
    description: "The guide and its static contract accurately state the fixed controls and evidence limits."
    requirement: DOC-03
    verification:
      - kind: unit
        ref: "./scripts/check-macos-player.sh --docs"
        status: pass
    human_judgment: false
duration: not isolated
completed: 2026-11-20
status: complete
---

# Phase 6 Plan 03: Save failure controls and focused regression evidence

**The save path now rejects stale or unsafe records, rolls back failed readback, and recovers prior progress across fresh headless processes.**

## Performance

- **Duration:** Not isolated from the shared session.
- **Tasks:** 3
- **Commits:** 0, per the shared-worktree instruction.
- **Files modified:** 11 plan-owned files, with overlap from Plan 01.

## Accomplishments

- Covered malformed identity/envelope cases, non-regular FIFO paths, and stale session versions while preserving committed bytes.
- Added post-rename readback failure rollback coverage for both replacement and first-save paths.
- Proved a three-process recovery sequence: checkpoint 1 survives an injected write failure and is restored before a later process advances.
- Kept the final gate to six targeted CTests and the static player-guide contract.
- Updated fixture evidence with the generated cartridge identity and independent literal progress checkpoints.

## Files Created/Modified

- `src/macos-host/LFHostBatterySave.m` and `.h` — safe reads, stale-version rejection, and failed-readback rollback.
- `tests/installed-macos-host/LFHostBatterySaveTests.m` — identity, special-file, stale-write, and rollback cases.
- `tests/installed-macos-host/run-native-dmg-save-restart.sh` — three-process headless failure recovery.
- `tests/installed-macos-host/run-native-dmg-save-app-restart.sh` — hidden app restart proof.
- `tests/fixtures/gabbaboy/README.md` — independent fixture checkpoints and qualification limits.

## Decisions Made

- Reject save writes from a session whose loaded version has been superseded.
- Report the absence of simultaneous lock-contention stress as an evidence boundary; the plan checker classified it advisory, with no blocker or warning.
- Keep ordinary injected file-write failure proof distinct from crash or power-loss durability claims.

## Deviations from Plan

### Auto-fixed issues

1. The review identified that an older open session could overwrite a newer save. Writes now compare the version observed on load under a cross-process lock; the stale-write test confirms newer bytes remain intact.
2. A FIFO path could block during read. The store opens nonblocking and refuses non-regular files; the FIFO case passes in the focused store test.
3. A failed post-rename readback could report failure after replacing the previous record. The store now rolls back existing bytes or removes an unconfirmed first record, with both behaviors covered by injected failures.

**Total deviations:** 3 correctness fixes discovered during review and focused verification.  
**Impact on plan:** All fixes protect the existing identity and failure-preservation requirements; no product scope was added.

## Checks

- Focused gate passed: 6/6 CTests in 1.81 seconds; log: `build/macos-player/phase6/focused-ctest-final.log`.
- `./scripts/check-macos-player.sh --docs` passed.
- Review status is clean. The plan checker reported no blocker or warning and one informational advisory for the untested simultaneous lock-contention case.
- Full Phase 5 GUI and full-screen suites were not rerun. No hosted CI was started; the local focused gate completed in 1.81 seconds, so there is no measured hosted bottleneck.

## Issues Encountered

The first focused attempts exposed the stale-session overwrite, FIFO blocking, and post-rename rollback gaps; each was fixed and included in the final passing six-test gate.

## User Setup Required

None.

## Next Phase Readiness

Phase 6's product behavior and guide are complete. Refresh Phase 4's same-source GabbaBoy DMG consumer qualification evidence before the v1.2 milestone audit and closeout. The complete Phase 6 verifier report is `06-VERIFICATION.md`.

## Self-Check: PASSED

- The summary and referenced final CTest log exist.
- The saved final CTest output confirms all six scoped cases passed in 1.81 seconds.
- Review is clean; the lock-contention item remains an explicit advisory evidence limit.

---
*Phase: 06-local-dmg-battery-saves*
*Completed: 2026-11-20*

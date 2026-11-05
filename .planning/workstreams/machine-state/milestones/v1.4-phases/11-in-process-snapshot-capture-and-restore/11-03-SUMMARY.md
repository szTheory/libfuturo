---
phase: 11-in-process-snapshot-capture-and-restore
plan: 03
subsystem: testing
tags: [snapshot, installed-consumer, relocation, nesturbator]

requires:
  - phase: 11-in-process-snapshot-capture-and-restore
    provides: Public Nesturbator snapshot capture/restore API and refusal-atomicity contract.
provides:
  - Relocated installed-consumer snapshot replay against the pinned Nesturbator package.
  - Artifact-bound evidence for the existing save/restart relocation route.
affects: [11-04, snapshot, installed-consumer]

actuals:
  tokens: 6090
  tasks: 1
  commits: 2

tech-stack:
  added: []
  patterns:
    - Keep installed snapshot checks on the existing relocated save/restart route and use the installed CMake target only.
    - Compare refused restores with a same-session control at a literal frame/tick/A/V checkpoint.
    - Bind relocated consumer results to the selected core pin and moved archive hashes.

key-files:
  created: []
  modified:
    - tests/installed-consumer/nesturbator_session.c
    - tests/installed-consumer/CMakeLists.txt
    - tests/installed-consumer/relocate-consumer.sh

key-decisions:
  - "Run the installed snapshot proof as a CTest child inside the existing --save-restart relocation route, preserving one staging and report pipeline."
  - "Use the public API and generated battery-free NROM to compare the literal frame 3, 2,144,304 half-master tick A/V continuation after replay and each refused restore."
  - "Record the moved LibFuturo and Nesturbator archive hashes together with the installed executable hash and child exit status."

requirements-completed: [SNAP-03, SNAP-04]

coverage:
  - id: D1
    description: The installed public consumer captures and restores the same live Nesturbator instance and reproduces the literal frame, tick, video, and audio continuation.
    requirement: SNAP-03
    verification:
      - kind: integration
        ref: "sh tests/installed-consumer/relocate-consumer.sh --save-restart"
        status: pass
      - kind: integration
        ref: "build/check/relocation-reports/relocate-libfuturo-relocate.HUqfuu.txt#snapshot-result-marker"
        status: pass
    human_judgment: false
  - id: D2
    description: Short capture capacity and malformed, truncated, session-mismatched, corrupted-native, and foreign-content snapshots preserve the active continuation through the installed API.
    requirement: SNAP-04
    verification:
      - kind: integration
        ref: "nesturbator_installed_snapshot CTest in tests/installed-consumer/relocate-consumer.sh --save-restart"
        status: pass
    human_judgment: false

duration: 14min
completed: 2026-11-05
status: complete
---

# Phase 11 Plan 03: Relocated Snapshot Consumer Summary

The installed consumer now proves snapshot replay and refusal preservation against the moved package, with report evidence tied to the exact core and archive identities.

## Performance

- **Duration:** 14 minutes
- **Started:** 2026-11-05 15:03 UTC
- **Completed:** 2026-11-05 15:17 UTC
- **Tasks:** 1
- **Files modified:** 3

## Accomplishments

- Added a public installed-consumer snapshot CTest that checks capability discovery, exact extent queries, caller-owned capacity behavior, and no guest progress from capture or restore.
- Replayed the generated battery-free NROM checkpoint to the independent frame 3, 2,144,304 half-master tick RGB/audio oracle after changing input.
- Compared the next continuation with a control after five restore refusals: unsupported envelope version, truncated extent, changed load session, corrupted native payload, and a native state from altered cartridge content.
- Extended the existing `--save-restart` relocation route to require the installed snapshot child and report its exit status, source/core/profile/configuration/fixture identity, moved archive hashes, and consumer executable hash.

## Task Commits

1. **Task 1: Prove snapshot continuation through relocated installed artifacts** — `0bec6cc` (`test(11-03): prove relocated snapshot consumer`)

The plan summary and tracking metadata are committed separately after this task commit.

## Files Created/Modified

- `tests/installed-consumer/nesturbator_session.c` — implements the public installed replay, capacity, capability, and refusal-preservation checks.
- `tests/installed-consumer/CMakeLists.txt` — registers the installed snapshot CTest with the exact success marker.
- `tests/installed-consumer/relocate-consumer.sh` — runs the new CTest inside the existing moved-prefix route and records artifact identities and child status.

## Decisions Made

- Kept the snapshot proof inside the existing `--save-restart` relocation route instead of adding a second relocation mode or stage.
- Used a fresh public consumer linked from the moved prefix and tied the result to the exact Nesturbator revision, effective profile configuration, generated fixture identity, and archive/executable hashes.

## Deviations from Plan

None. The work stayed within the three planned files and reused the existing relocation stage.

## Issues Encountered

- The configured install prefix is `/usr/local`, which is not writable in this environment. The install target passed with `DESTDIR=/private/tmp/libfuturo-phase11-dest`; the relocated test then installed its own temporary package as planned. The temporary destination was removed.
- The first relocated run exposed a test-helper counter reset after input mutation. The helper now continues from the active frame/tick totals, and the final relocated run passed.

## User Setup Required

None.

## Next Phase Readiness

Plan 11-04 can make the passing source and relocated snapshot proofs mandatory in the canonical local route.

## Self-Check: PASSED

- Plan acceptance criteria passed in the installed public consumer.
- The relocated report records `child-exit=0`, the required source/profile/configuration/fixture identity, and hashes for both moved archives and the consumer executable.
- `git diff --check` passed before the task commit.

---
*Phase: 11-in-process-snapshot-capture-and-restore*
*Completed: 2026-11-05*

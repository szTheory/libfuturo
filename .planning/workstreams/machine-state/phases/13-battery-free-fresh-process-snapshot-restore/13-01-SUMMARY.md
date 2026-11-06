---
phase: 13-battery-free-fresh-process-snapshot-restore
plan: 01
subsystem: machine-state
tags: [snapshot, sha256, nesturbator, process-restart]
requires:
  - phase: 12
    provides: Public snapshot API, pinned Nesturbator adapter, and generated fixture oracles.
provides:
  - Stable snapshot identity for exact builds, profile, configuration/options, and loaded content.
  - Source consumer proof that a checkpoint closed in Process A restores in a fresh Process B.
  - Bounded supervisor with fail-closed lifecycle controls.
affects: [phase-13, snapshot-identity, consumer-qualification]
actuals:
  tokens: 14239
  tasks: 2
  commits: 2
tech-stack:
  added: []
  patterns:
    - Canonical SHA-256 manifest for runtime build identity.
    - Instance-origin token scopes load-epoch checks to same-instance snapshots.
key-files:
  created:
    - src/sha256.c
    - src/sha256.h
    - tests/nesturbator_fresh_process_supervisor.sh
    - tests/nesturbator_supervisor_controls.sh
  modified:
    - CMakeLists.txt
    - src/nesturbator_adapter.c
    - tests/nesturbator_session.c
key-decisions:
  - "Keep successful-load epoch as a same-instance stale-state guard; snapshots from another instance use stable content/build identity."
  - "Use an owned SHA-256 implementation for identity and verification, with no added runtime crypto library."
patterns-established:
  - "A/B snapshot tests report close and destruction evidence in A; the supervisor waits for successful exit before starting B."
  - "Source-side continuation uses literal frame, tick, video, and audio expectations independent of the restored run."
requirements-completed: [SNAP-09, SNAP-10, SNAP-13]
coverage:
  - id: D1
    description: "Versioned snapshot identity binds the LibFuturo and core builds, native format, profile, effective configuration/options, and exact loaded-content digest; the load epoch is only compared for the same instance origin."
    requirement: SNAP-10
    verification:
      - kind: integration
        ref: "ctest --test-dir build/check --output-on-failure -R '^nesturbator_fresh_process_snapshot$'"
        status: pass
      - kind: integration
        ref: "ctest --test-dir build/check --output-on-failure -R '^nesturbator_snapshot_refusals$'"
        status: pass
    human_judgment: false
  - id: D2
    description: "Process A closes the exact checkpoint, destroys its instance, and exits before Process B reopens the bytes and restores into a fresh instance."
    requirement: SNAP-09
    verification:
      - kind: integration
        ref: "ctest --test-dir build/check --output-on-failure -R '^nesturbator_fresh_process_snapshot$'"
        status: pass
    human_judgment: false
  - id: D3
    description: "Process B matches independent literal frame, tick, video, and audio continuation; a deliberately wrong video oracle is rejected."
    requirement: SNAP-13
    verification:
      - kind: integration
        ref: "ctest --test-dir build/check --output-on-failure -R '^nesturbator_fresh_process_snapshot$'"
        status: pass
    human_judgment: false
  - id: D4
    description: "Supervisor stops before B for producer failure, missing or duplicate close evidence, timeout, cancellation, and reordered events; valid lifecycle evidence allows B."
    requirement: SNAP-09
    verification:
      - kind: integration
        ref: "ctest --test-dir build/check --output-on-failure -R '^nesturbator_fresh_process_supervisor_controls$'"
        status: pass
    human_judgment: false
  - id: D5
    description: "Owned SHA-256 helper matches independent FIPS 180-4 known-answer vectors and adds no runtime crypto library."
    requirement: SNAP-10
    verification:
      - kind: unit
        ref: "SHA-256 empty, abc, and 56-byte known-answer vectors executed by the fresh-process source consumer CTest"
        status: pass
    human_judgment: false
duration: 35min
completed: 2026-11-06
status: complete
---

# Phase 13 Plan 01: Stable Snapshot Identity and Source Restart Summary

**The source consumer now restores an exact checkpoint in a fresh process using stable build and content identity, with load epochs limited to their originating instance.**

## Performance

- **Duration:** 35 min
- **Started:** 2026-11-06T13:05:35Z
- **Completed:** 2026-11-06T13:40:48Z
- **Tasks:** 2
- **Files modified:** 7 source and test files

## Accomplishments

- Added a versioned snapshot envelope that binds the deterministic LibFuturo build fingerprint, exact Nesturbator build/state format/ABI/revision, profile, effective configuration/options, and SHA-256 of the exact loaded content.
- Kept load epoch as a same-instance stale-state check using a private origin token; Process A deliberately loads twice while Process B loads once, and the fresh receiver still restores successfully.
- Added source Process A/B modes and a bounded supervisor that verifies the checkpoint's length and digest, waits for A's close, destruction, and successful exit, then launches B.
- Added independent literal continuation checks and a wrong-oracle control, plus supervisor controls for failure, missing/duplicate evidence, timeout, cancellation, and event ordering.
- Added an original private SHA-256 implementation with FIPS 180-4 provenance and independent known-answer vectors; no runtime crypto library was added.

## Task Commits

Each task was committed atomically:

1. **Task 1: Wire stable identity through a source Process A/B restore** — `02d6d77` (`feat`)
2. **Task 2: Prove supervisor stops before B on failed or incomplete A** — `37aac07` (`test`)

**Plan metadata:** This summary, STATE, and ROADMAP are committed together; see the corresponding documentation commit in git history.

## Files Created/Modified

- `src/sha256.c`, `src/sha256.h` — owned SHA-256 helper and private interface.
- `src/nesturbator_adapter.c` — stable identity fields, content digest retention, and instance-local epoch validation.
- `CMakeLists.txt` — canonical build fingerprint inputs and required source/supervisor CTests.
- `tests/nesturbator_session.c` — capture/restore process modes, known-answer vectors, and independent continuation oracle.
- `tests/nesturbator_fresh_process_supervisor.sh` — bounded ordered A/B supervisor and byte verification.
- `tests/nesturbator_supervisor_controls.sh` — deterministic supervisor stop/continue controls.

## Decisions Made

- The snapshot carries a private origin token solely to scope the successful-load epoch check to the originating instance. Cross-instance and cross-process restores rely on the stable build/configuration/content identity.
- The SHA-256 digest is an identity and integrity check, not authentication. The native state validator remains responsible for native payload integrity.

## Deviations from Plan

None — the plan was implemented as written.

## Issues Encountered

- The existing different-content refusal test expected the candidate to reach the native state loader. With the new content digest preflight, the correct behavior is rejection before native restore, so the expected native-attempt count was updated and the refusal suite passed.
- The first supervisor-control run exposed a fixture dispatch issue; the fixture entry point was corrected before the final checks.

## User Setup Required

None — no external service configuration is required.

## Next Phase Readiness

Plan 13-01 is complete. Plan 13-02 can now add the relocated installed consumer route using the shared supervisor. Phase 13 remains in progress; no hosted CI, hardware, release, publication, or sibling-repository work was performed.

---
*Phase: 13-battery-free-fresh-process-snapshot-restore*
*Completed: 2026-11-06*

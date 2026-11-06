---
phase: 12-battery-backed-snapshot-and-save-recovery
plan: "03"
subsystem: contract-and-docs
tags: [nesturbator, snapshots, persistent-media, traceability]

requires:
  - phase: 12-battery-backed-snapshot-and-save-recovery
    provides: Battery restore, refusal, generation, and host save recovery behavior through source and installed consumers
provides:
  - Public contract and profile rules that separate guest media generation from host durable acknowledgment
  - Exact Nesturbator changed-byte and identical-byte restore generation semantics
  - Documented independent battery snapshot replay oracle and executable contract traceability
affects: [12-04, battery-snapshot-qualification]

actuals:
  tokens: 6000
  tasks: 2
  commits: 2

tech-stack:
  added: []
  patterns: [Profile-specific media generation effects, Contract-to-consumer traceability]

key-files:
  created: []
  modified:
    - include/libfuturo/libfuturo.h
    - docs/contract.md
    - docs/nesturbator-profile.md
    - docs/nesturbator-save-fixture.md
    - cmake/CheckContract.cmake

key-decisions:
  - "Keep shared guest_generation semantics profile-defined; only the exact Nesturbator route states changed-byte +1 and identical-byte no increment."
  - "Keep host durable acknowledgment independent from restore and advance it only after the selected replacement is reopened and verified."
  - "Document only the generated exact-pin MMC1 route; do not generalize to other layouts, builds, or targets."

patterns-established:
  - "Traceability checks connect required contract wording to the source and relocated installed battery journeys and their literal oracle."
  - "The same-process, live-instance, successful-load-session limit is repeated wherever snapshot behavior is described."

requirements-completed: [DOC-01, SNAP-06, SNAP-07, SAVE-07, SAVE-08]
coverage:
  - id: D1
    description: The public header, shared contract, and Nesturbator profile consistently distinguish profile-defined media generation, restored battery state, refusal preservation, and host-owned acknowledgment.
    requirement: DOC-01
    verification:
      - kind: integration
        ref: "ctest --test-dir build/check --output-on-failure --no-tests=error -R '^contract_traceability$'"
        status: pass
    human_judgment: false
  - id: D2
    description: The exact generated MMC1 fixture's capture, newer save, restore, failed staging write, replacement, and independent full-media/A/V/progress literals are documented and linked to both consumer journeys.
    requirement: SNAP-06
    verification:
      - kind: integration
        ref: "contract_traceability maps fixture literals to tests/nesturbator_save_oracle.h and source/installed exercise_battery_snapshot_recovery assertions"
        status: pass
    human_judgment: false
  - id: D3
    description: The profile documents the exact generated fixture route and its passed local macOS arm64 identity-bound qualification, with other targets and battery content explicitly outside scope.
    requirement: QUAL-01
    verification:
      - kind: other
        ref: "docs/nesturbator-profile.md#evidence-limits; build/check/verification-identity.txt#installed_macos_host"
        status: pass
    human_judgment: false

duration: 6min
completed: 2026-11-05
status: complete
---

# Phase 12 Plan 03: Public Rules and Fixture Traceability

**Public docs now distinguish guest media change information from host saves and tie the exact battery snapshot rules to executable source and installed evidence.**

## Performance

- **Duration:** 6 min
- **Started:** 2026-11-05 22:07 UTC
- **Completed:** 2026-11-05 22:13 UTC
- **Tasks:** 2
- **Files modified:** 5

## Accomplishments

- Updated the public header and shared contract so `guest_generation` is profile-defined media-change information. Shared wording makes no universal increment promise and keeps host files and acknowledgments separate from machine restore.
- Documented the exact Nesturbator release, profile, configuration, generated MMC1 fixture, and local source/relocated installed route. Only this profile documents one generation increment when restore changes bytes and no increment when it restores identical bytes.
- Recorded the exact capture/newer/restore/save-failure/replacement flow and independent expected progress, tick, video, audio, and complete battery values. Expanded `contract_traceability` to require the public rules and both consumers' battery journey markers.

## Task Commits

1. **Task 1: State general restore obligations and exact profile generation effects** — `281bbdd`
2. **Task 2: Document the fixture oracle and require battery traceability** — `53d75b0`

**Plan metadata:** recorded separately after state and coverage bookkeeping.

## Files Created/Modified

- `include/libfuturo/libfuturo.h` — documented the exact experimental battery route and generic media-generation semantics.
- `docs/contract.md` — aligned snapshot media effects, refusal behavior, and host save acknowledgment obligations.
- `docs/nesturbator-profile.md` — stated exact-pin support scope and changed/identical restore generation behavior.
- `docs/nesturbator-save-fixture.md` — recorded the independent replay literals and host save recovery sequence.
- `cmake/CheckContract.cmake` — required the contract, profile, fixture oracle, and source/installed consumer mappings.

## Decisions Made

Keep the shared contract general and put the exact generation deltas in the Nesturbator profile. The profile now records the passed identity-bound gate for the exact generated fixture on local macOS arm64 and retains the limits for other content and targets.

## Deviations from Plan

None.

## Issues Encountered

The first traceability run exposed that the installed consumer's journey is named `exercise_installed_battery_snapshot_recovery`, rather than the source consumer's function name. The mapping was corrected to the actual installed symbol, and the final focused CTest passed.

## User Setup Required

None.

## Next Phase Readiness

Plan 12-04 added the identity-bound evidence rows, and the final canonical local source/installed acceptance gate passed. The sandbox-only AudioToolbox component lookup failure was resolved through the authorized outside-sandbox run without changing or weakening the host test.

---
*Phase: 12-battery-backed-snapshot-and-save-recovery*
*Plan: 03*
*Completed: 2026-11-05*

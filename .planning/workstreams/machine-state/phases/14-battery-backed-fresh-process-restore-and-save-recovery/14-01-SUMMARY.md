---
phase: 14-battery-backed-fresh-process-restore-and-save-recovery
plan: "01"
subsystem: testing
tags: [C, CTest, Nesturbator, battery, snapshots, save-recovery]

requires:
  - phase: 12
    provides: Battery-backed media and host save recovery helpers
  - phase: 13.1
    provides: Fresh-process snapshot identity and capability checks
provides:
  - Source A/B battery-backed snapshot consumer and identity-bound report
  - Fresh-B malformed-checkpoint refusal preservation vector
  - Wrong progress, video, audio, and full-media oracle controls
affects: [Phase 14 Plan 02, installed-consumer qualification]

actuals:
  tokens: 17272
  tasks: 2
  commits: 4
commits: 4
plan_head_before: e71c427fbd9229f08237292156d823404fe4f139
plan_head_after: 416b2636b231df3cff42c965234008d80b57ab30

tech-stack:
  added: []
  patterns:
    - Public lf_* calls compose battery state restore with host-owned save custody
    - Fresh receiver baselines bind refusal comparisons to Process B identity

key-files:
  created: []
  modified:
    - CMakeLists.txt
    - cmake/ExpectNesturbatorFreshProcessSnapshot.cmake
    - tests/nesturbator_fresh_process_supervisor.sh
    - tests/nesturbator_session.c

key-decisions:
  - "Keep the exact generated MMC1 fixture and existing adapter eligibility; no adapter or public contract changes were needed."
  - "Capture a B-local refusal baseline after accepting A's checkpoint so cross-process checks never compare A's load epoch or generation with B's."

patterns-established:
  - "The source supervisor completes A close, destruction, and zero exit before starting B."
  - "Every B refusal compares its own checkpoint, media, generation, selected save bytes, and acknowledgment before and after rejection."

requirements-completed: [SNAP-14, SNAP-15, SNAP-16, SAVE-09, SAVE-10, SNAP-17]

coverage:
  - id: D1
    description: "Process A closes the R2 checkpoint and exits before fresh Process B restores it."
    requirement: SNAP-14
    verification:
      - kind: e2e
        ref: "ctest --test-dir build/check --no-tests=error -R '^nesturbator_battery_fresh_process_snapshot$' --output-on-failure"
        status: pass
    human_judgment: false
  - id: D2
    description: "Stable checkpoint identity is checked across processes without treating A's load epoch as B identity."
    requirement: SNAP-15
    verification:
      - kind: integration
        ref: "nesturbator_battery_fresh_process_snapshot"
        status: pass
    human_judgment: false
  - id: D3
    description: "B verifies independent literal progress, video, audio, and complete battery state after restore."
    requirement: SNAP-16
    verification:
      - kind: integration
        ref: "nesturbator_battery_fresh_process_snapshot; --battery-oracle-controls supervisor"
        status: pass
    human_judgment: false
  - id: D4
    description: "B imports selected R3 after content load and before positive guest work, then preserves it through restore until explicit commit."
    requirement: SAVE-09
    verification:
      - kind: e2e
        ref: "nesturbator_battery_fresh_process_snapshot"
        status: pass
    human_judgment: false
  - id: D5
    description: "Pre-rename failure preserves R3 and acknowledgment; R2 is acknowledged only after exact reopen and readback."
    requirement: SAVE-10
    verification:
      - kind: integration
        ref: "nesturbator_battery_fresh_process_snapshot; nesturbator_battery_snapshot_recovery"
        status: pass
    human_judgment: false
  - id: D6
    description: "Every malformed or incompatible checkpoint refusal preserves B's continuation, full media, generation, selected save, and acknowledgment."
    requirement: SNAP-17
    verification:
      - kind: integration
        ref: "nesturbator_battery_fresh_process_snapshot"
        status: pass
    human_judgment: false

duration: 35min
completed: 2026-11-07
status: complete
---

# Phase 14 Plan 01: Battery-Backed Fresh-Process Restore and Save Recovery Summary

**The source consumer now proves an orderly R2-to-R3 Process A/B journey, explicit R2 save recovery, and full receiver-state preservation across malformed-checkpoint refusals.**

## Performance

- **Duration:** 35 min
- **Started:** 2026-11-07T17:25:44Z
- **Completed:** 2026-11-07T18:00:36Z
- **Tasks:** 2
- **Files modified:** 4 source/test files, plus this summary and three workstream tracking files

## Accomplishments

- Added a source CTest and separate report for the exact Nesturbator v0.1.12 / source 2338608ab184f040620a30d17756f5e06a42d4e3, nesturbator-ntsc-v1, nesturbator-default, generated MMC1 fixture, and local macOS arm64 route.
- Process A captures S2 with all 8192 bytes at R2, verifies and commits distinct R3, closes the checkpoint, destroys its instance, and exits successfully before Process B starts. B loads the fixture once, imports R3 before positive guest work, restores S2, proves one B-local generation increment and an unchanged generation for an identical restore, then verifies frame 3, 2144280 ticks, RGB 5a5a5a, 799 silent mono samples, and the complete battery span.
- B's refusal matrix covers zero and null-zero extent, truncated header and payload, one trailing byte, malformed envelope and identity fields, native corruption, and a repeated invalid candidate. Each named refusal preserves B's own snapshot, continuation, full media, generation, exact R3 file, and acknowledgment.
- Verified that a pre-rename staging failure preserves R3 and its acknowledgment; explicit R2 commit is acknowledged only after exact header, identity, extent, and payload readback.
- Added a fresh-process wrong-oracle control. A normal continuation passes first; deliberately incorrect progress, video, audio, and last-byte media expectations each fail at their named oracle.
- Existing battery-free fresh-process behavior remains independently runnable.

## Task Commits

1. **Task 1 RED:** 1251b82 — add failing source battery A/B consumer check.
2. **Task 1 GREEN:** 712db7a — implement source battery fresh-process consumer.
3. **Task 2 RED:** ca29539 — add failing fresh battery refusal assertions.
4. **Task 2 GREEN:** 416b263 — preserve battery B state across refusals.

The workstream summary and planning-state changes are committed after self-check.

## Files Created/Modified

- CMakeLists.txt — registers nesturbator_battery_fresh_process_snapshot.
- cmake/ExpectNesturbatorFreshProcessSnapshot.cmake — validates and reports the distinct source battery route.
- tests/nesturbator_fresh_process_supervisor.sh — orders A/B lifetimes, checks named refusal evidence, and runs the separate oracle-control child.
- tests/nesturbator_session.c — implements battery capture, restore, save custody, refusal, and wrong-oracle consumer modes.
- build/check/battery-fresh-process-source-report.txt — ignored, generated report bound to source commit 416b2636b231df3cff42c965234008d80b57ab30, the exact core pin, and Darwin/arm64 artifacts.

## Decisions Made

- The existing adapter already admitted the exact generated MMC1 fixture, so the adapter, public API/ABI, and snapshot/save formats remain unchanged.
- B captures a local preservation baseline after importing R3 and accepting A's S2. Its refusal checks therefore use B's own instance identity and generation.

## TDD Gate Compliance

- **Task 1 RED:** nesturbator_battery_fresh_process_snapshot executed and failed because Process A did not yet recognize --snapshot-battery-process-capture. The JUnit record at build/check/tdd-red-14-01-task1.json was accepted by gsd_run check tdd-red-evidence as RED_EVIDENCE_OK; the semantic failure was the planned missing consumer behavior.
- **Task 1 GREEN:** the source A/B CTest and separate battery-free CTest passed after implementation. No separate refactor commit was needed.
- **Task 2 RED:** the same named CTest completed A and B and failed at the new b-battery-refusal-zero_extent assertion. build/check/tdd-red-14-01-task2.json was accepted as RED_EVIDENCE_OK; this was a missing named refusal result, not a build or fixture failure.
- **Task 2 GREEN:** the source battery route, existing same-process battery recovery test, and battery oracle-control CTest passed; the explicit --battery-oracle-controls supervisor run verified a successful baseline followed by all four named wrong-oracle rejections. No separate refactor commit was needed.

## Verification

- cmake -S . -B build/check -DCMAKE_BUILD_TYPE=Debug -DCMAKE_OSX_ARCHITECTURES=arm64 -DLIBFUTURO_ENABLE_MUHTARI=ON — passed with the exact Nesturbator and Muhtari pins.
- cmake --build build/check --target nesturbator_session — passed.
- ctest --test-dir build/check --no-tests=error -R '^nesturbator_battery_fresh_process_snapshot$' --output-on-failure — passed.
- ctest --test-dir build/check --no-tests=error -R '^(nesturbator_battery_fresh_process_snapshot|nesturbator_battery_snapshot_recovery|nesturbator_battery_snapshot_oracle_control)$' --output-on-failure — 3/3 passed.
- ctest --test-dir build/check --no-tests=error -R '^nesturbator_fresh_process_snapshot$' --output-on-failure — passed.
- sh tests/nesturbator_fresh_process_supervisor.sh build/check/nesturbator_session --battery-oracle-controls — passed with ordered A/B exits, 22 named refusal results including the repeated candidate, and four named oracle controls.
- sh -n tests/nesturbator_fresh_process_supervisor.sh and git diff --check — passed.

## Deviations from Plan

None. The exact-fixture adapter eligibility already worked, so no adapter change was required.

## Issues Encountered

- After the TDD commits changed HEAD, the CMake report wrapper still held the previous configured source identity. Reconfigured the same build directory, then reran the planned checks against the final source commit.
- The extra R3 copy for wrong-oracle controls initially shared the primary save directory and tripped its single-save invariant. Moved the copy to a separate run-scoped directory; the supervisor now passes.
- The GSD requirement updater accepts Pending traceability rows, while the six active requirements were labeled Not started. Set those six plan-owned rows to Pending, then the updater completed their checkboxes and traceability statuses.

## User Setup Required

None.

## Next Phase Readiness

The source route and report are ready for Plan 14-02 to add the relocated installed consumer. This plan does not qualify the installed boundary or complete Phase 14. Plan 14-02 remains unstarted.

---
*Phase: 14-battery-backed-fresh-process-restore-and-save-recovery*
*Completed: 2026-11-07*

## Self-Check: PASSED

- Summary, source report, and all four source/test files exist.
- All four task commits are ancestors of the current plan head.
- The measured plan ledger records four task commits from e71c427fbd9229f08237292156d823404fe4f139 through 416b2636b231df3cff42c965234008d80b57ab30.
- Required plan status and requirement IDs are present; all six plan requirements are marked complete; no trailing whitespace was found.

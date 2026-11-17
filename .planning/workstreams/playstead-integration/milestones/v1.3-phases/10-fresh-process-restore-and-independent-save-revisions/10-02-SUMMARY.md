---
phase: 10-fresh-process-restore-and-independent-save-revisions
plan: "02"
subsystem: snapshots-and-saves
tags: [gabbaboy, snapshot, battery-save, oracle-controls, source-qualification]

dependency-graph:
  requires:
    - phase: 10-01
      provides: Fresh-process R2 restore with selected R3 save preservation.
  provides:
    - Four real wrong-expectation controls for the fresh-process journey.
    - Focused and full exact-source qualification modes.
    - Synchronized source-result inventory and marker validation.
  affects: [10-03, playstead-integration]

tech-stack:
  added: []
  patterns:
    - Wrong-oracle controls vary only the expected value at the real comparison boundary.
    - Exact CTest inventory, target-map, required-registration, JUnit, and source fingerprint checks.

key-files:
  created: []
  modified:
    - tests/installed-consumer/gabbaboy_session.c
    - cmake/ExpectGabbaBoySnapshotSaveRestart.cmake
    - CMakeLists.txt
    - scripts/check-gabbaboy-snapshot.sh
    - scripts/check.sh
    - cmake/ValidateGabbaBoyResults.cmake
    - tests/gabbaboy_result_controls.cmake

key-decisions:
  - "Each negative class starts with a separate producer and private save/checkpoint storage; all use the same generated fixture digest."
  - "Keep source-route reporting synchronized with the current Phase 9 snapshot tests, CGB stop-compatibility test, and Phase 10 oracle-control test."

requirements-completed: [SNAP-03, SAVE-01, SAVE-02, CONS-01]
coverage:
  - id: D-03
    description: Wrong full-span restored media, retained R3 envelope digest, retained acknowledgment, and literal continuation expectations fail at their real comparisons with ordinary exit 1 and no positive restorer marker.
    requirement: SAVE-01
    verification:
      - kind: integration
        ref: "ctest --test-dir build/gabbaboy-snapshot-phase9 --output-on-failure --no-tests=error -R '^gabbaboy_source_snapshot_save_oracle_controls$' (included in the exact ten-test focused run)"
        status: pass
    human_judgment: false
  - id: D-04
    description: Each negative class uses an independent producer/restorer PID pair and the exact generated fixture identity; the aggregate also requires the complete positive journey.
    requirement: SAVE-02
    verification:
      - kind: integration
        ref: "bash scripts/check-gabbaboy-snapshot.sh --fresh-process-focused; build/gabbaboy-snapshot-phase9/phase10-focused.xml"
        status: pass
    human_judgment: false
  - id: D-05
    description: Focused and full modes use an immutable initial source fingerprint, exact CTest/target/required inventories, and complete JUnit membership.
    requirement: CONS-01
    verification:
      - kind: integration
        ref: "bash scripts/check-gabbaboy-snapshot.sh --fresh-process-focused; build/gabbaboy-snapshot-phase9/phase10-source-fingerprints.txt"
        status: pass
    human_judgment: false
  - id: D-06
    description: Canonical source-result checks now include the required Phase 10 oracle control and reject stale source inventories.
    requirement: CONS-01
    verification:
      - kind: control
        ref: "cmake -DPROJECT_ROOT=. -P tests/gabbaboy_result_controls.cmake"
        status: pass
    human_judgment: false

# Actuals are recorded from the focused route; final full-route evidence is Plan 10-03.
actuals:
  tokens: not-measured
  tasks: 2
  files: 7
  commits: 0

duration: "not recorded"
completed: 2026-11-17
status: complete
---

# Phase 10 Plan 02: Wrong-Oracles and Exact-Source Gate Summary

**The four fresh-process preservation and continuation oracles now have real negative controls, and the focused gate verifies the complete ten-test route against one unchanged source fingerprint.**

## Accomplishments

- Added wrong expectations for the full R2 media span (including its tail), selected R3 envelope digest, retained acknowledgment, and frame-3 continuation. Each negative is detected at its corresponding comparison, exits ordinarily with status 1, and omits the successful restorer marker.
- Added a required oracle-control CTest that first completes the positive producer/restorer journey, then runs each negative class with a fresh producer, separate private storage, distinct PIDs, and the same verified generated fixture.
- Added `--fresh-process-focused` and `--fresh-process` modes to the existing source gate. The focused mode verifies exact names, target mapping, required registration and JUnit membership, checks the source fingerprint after each stage, and writes source/build identity evidence.
- Reconciled the canonical source-result validator with its existing snapshot and CGB stop-compatibility tests, then added the Phase 10 oracle-control test to the same exact report inventory.

## Verification

- `cmake -DPROJECT_ROOT=. -P tests/gabbaboy_result_controls.cmake` — passed, including source inventory controls.
- Shell syntax validation passed for `scripts/check.sh` and `scripts/check-gabbaboy-snapshot.sh`.
- `git diff --check` on the affected source and control files — passed.
- `bash scripts/check-gabbaboy-snapshot.sh --fresh-process-focused` — passed. It confirmed a 50-test main inventory with 9 targets, then passed all 10 selected tests with no skips. The exact selected names are recorded in `build/gabbaboy-snapshot-phase9/phase10-focused.expected-tests.txt` and the JUnit file is `build/gabbaboy-snapshot-phase9/phase10-focused.xml`.
- The focused route bound results to worktree fingerprint `447f3082cf39b9e88d4e469db7dd23c67f9032af652b8f2a86c7fb491df958f2`; before, preflight, and final focused fingerprints match. Build identity records Darwin/arm64, Xcode clang and SDK, GabbaBoy 0.3.0 revision `a3f3390451f9a893aa47475f15a722ada86daaa6`, and the source commit observed at run start.

The final `--fresh-process` route, security record, qualification record, and phase verification remain Plan 10-03 work. This plan does not qualify a relocated installed consumer or Playstead runtime, and it does not claim crash or power-loss recovery.

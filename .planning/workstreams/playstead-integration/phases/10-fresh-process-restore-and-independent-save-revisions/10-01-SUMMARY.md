---
phase: 10-fresh-process-restore-and-independent-save-revisions
plan: "01"
subsystem: snapshots-and-saves
tags: [gabbaboy, public-consumer, snapshot, save-envelope, ctest]

# Dependency graph
requires:
  - phase: 09-source-qualification
    provides: Qualified source-built public consumer and snapshot/save test helpers.
provides:
  - Fresh-process R2 snapshot restore while selected R3 remains exact.
  - Orderly prefix-failure preservation and verified R2 restaging before acknowledgment.
  - Required source-only snapshot-save restart CTest and source-gate inventory entry.
affects: [10-02, playstead-integration]

# Measured from the plan-head ledger before the summary commit.
commits: 2
plan_head_before: dcc9b1dd9b7f0e201a9e628b2304712dd4d1fb83
plan_head_after: 145bf5eecd8fabb2e9e7773e2475d7f40149fa7c

# Actuals (#2632), chars/4 over the committed plan diff.
actuals:
  tokens: 9428
  tasks: 2
  commits: 2

# Tech tracking
tech-stack:
  added: []
  patterns:
    - Public API snapshot transfer between normally exited processes.
    - Reconstruct host-local save acknowledgment from a validated selected envelope.

key-files:
  created:
    - cmake/ExpectGabbaBoySnapshotSaveRestart.cmake
  modified:
    - tests/installed-consumer/gabbaboy_session.c
    - CMakeLists.txt
    - scripts/check-gabbaboy-snapshot.sh

key-decisions:
  - "Reconstruct the receiver's acknowledgment from selected R3; never transfer the producer's process-local host revision."
  - "Use the existing MBC1 route, save envelope helpers, and public snapshot API without changing production API or core code."

patterns-established:
  - "A producer and restorer run sequentially with separate PIDs and compare fixture, snapshot, full media, and envelope digests."
  - "Publish R2 acknowledgment only after the selected path is reopened and exactly validated."

requirements-completed: [SNAP-03, SAVE-01, SAVE-02, CONS-01]
coverage:
  - id: D1
    description: Fresh process imports selected R3 and restores the exact R2 snapshot before positive advancement.
    requirement: SNAP-03
    verification:
      - kind: integration
        ref: "ctest --test-dir build/gabbaboy-snapshot-phase9 -R '^gabbaboy_source_snapshot_save_restart$'"
        status: pass
    human_judgment: false
  - id: D2
    description: Selected R3 bytes and reconstructed acknowledgment survive restore and injected prefix failure; verified R2 replacement follows.
    requirement: SAVE-01
    verification:
      - kind: integration
        ref: "ctest --test-dir build/gabbaboy-snapshot-phase9 -R '^gabbaboy_source_snapshot_save_restart$'"
        status: pass
    human_judgment: false
  - id: D3
    description: Failed replacement preserves live R2, snapshot, zero-work metadata, and selected R3; restaging, reopen-before-ack, and idempotent revision checks pass.
    requirement: SAVE-02
    verification:
      - kind: integration
        ref: "ctest --test-dir build/gabbaboy-snapshot-phase9 -R '^gabbaboy_source_(snapshot_save_restart|save_restart|save_envelope_refusals|snapshot_replay|snapshot_capture|snapshot_refusals|snapshot_oracle_controls)$'"
        status: pass
    human_judgment: false
  - id: D4
    description: The source-only test is registered against the public consumer and included in the source gate's required inventory.
    requirement: CONS-01
    verification:
      - kind: integration
        ref: "ctest --test-dir build/gabbaboy-snapshot-phase9 -R '^gabbaboy_source_snapshot_save_restart$'"
        status: pass
    human_judgment: false

# Metrics
duration: 34min
completed: 2026-11-16
status: complete
---

# Phase 10 Plan 01: Fresh-Process Restore and Independent Save Revisions Summary

**A fresh DMG MBC1 consumer restores R2 while preserving selected R3 through a failed replacement and verified restage.**

## Performance

- **Duration:** 34 minutes
- **Started:** 2026-11-16T22:52:18-05:00
- **Completed:** 2026-11-16T23:26:13-05:00
- **Tasks:** 2
- **Files modified:** 4 implementation files

## Accomplishments

- Added public-consumer producer and restorer roles that run in distinct processes. The restorer imports validated R3, restores R2 before advancement, proves R3 and its local acknowledgment are unchanged, commits and reopens R2, then continues through the literal frame-3 oracle.
- Added an orderly pre-rename prefix failure check. It proves the selected R3 envelope and acknowledgment, live R2 bytes and generation, machine snapshot, and zero-work result remain unchanged; the stage is removed before a fresh R2 restage.
- Registered the source-only journey as a required CTest and added it to the GabbaBoy source-gate inventory.

## Verification

- `bash scripts/check-gabbaboy-snapshot.sh --preflight-only` — passed before each task's target link.
- `cmake --build build/gabbaboy-snapshot-phase9 --target gabbaboy_source_consumer` — passed after each task.
- Task 1 focused CTest — passed.
- Task 2 focused save/snapshot CTest selection — 7/7 passed, including the journey, save restart/refusals, snapshot replay/capture/refusals, and snapshot oracle controls.
- Scoped `git diff --check` — passed.

## Task Commits

1. **Task 1: Resume R2 in a fresh process while selected R3 remains exact** — `17c1f2f` (`feat`).
2. **Task 2: Preserve selected R3 through a failed R2 replacement before explicit commit** — `145bf5e` (`fix`).

## Files Created/Modified

- `tests/installed-consumer/gabbaboy_session.c` — producer/restorer paths and exact state-preservation assertions.
- `cmake/ExpectGabbaBoySnapshotSaveRestart.cmake` — sequential process supervisor, identity checks, timeouts, and owned scratch lifecycle.
- `CMakeLists.txt` — required source CTest, labels, target membership, and full success marker.
- `scripts/check-gabbaboy-snapshot.sh` — required test inventory entry.

## Decisions Made

- The producer's host revision stays process-local. The restorer reconstructs its acknowledgment from the validated R3 envelope before testing snapshot restore.
- Existing public API and save helpers are sufficient; this plan makes no production API, ABI, or core changes.

## Deviations from Plan

None — the plan executed as written.

## Issues Encountered

The default sandbox denied one Git index-lock update during selective staging. The user had already authorized making Git writable, so I used a scoped sandbox escalation to continue staging only the Plan 10-01 hunks. Earlier dirty changes were preserved and excluded from both task commits.

## User Setup Required

None.

## Next Phase Readiness

Plan 10-02 can extend the qualified producer/restorer path. The shared workstream state and roadmap remain under the orchestrator's ownership.

## Self-Check: PASSED

- Summary file exists at the requested workstream path.
- Both task commits are ancestors of the current `HEAD`.
- The measured plan commit count is 2, matching the two atomic task commits.

---
*Phase: 10-fresh-process-restore-and-independent-save-revisions*
*Completed: 2026-11-16*

---
phase: 13-runtime-owned-saves-and-snapshot-selections
plan: 03
subsystem: local-persistence
tags: [swift, sqlite, runtime-owner, save-state]

requires: [13-02]
provides:
  - Local snapshot revisions, ancestry, histories, and manual selections are scoped by runtime owner.
  - Legacy nil-owner mGBA state rows and selections survive an isolated prior-schema upgrade and reopen.
  - Snapshot load receipts retain the selected battery revision and upload acknowledgment.
affects: [13-04, 14-01]

actuals:
  tasks: 2
  commits: 0

tech-stack:
  added: []
  patterns: [owner-scoped partial SQLite indexes, nullable-column/table rebuild migration, immutable owner binding]

key-files:
  created: []
  modified:
    - ../playstead/playstead-mac/Playstead/Persistence/Migrations.swift
    - ../playstead/playstead-mac/Playstead/Persistence/StateStore.swift
    - ../playstead/playstead-mac/Playstead/Saves/ManualStateCoordinator.swift
    - ../playstead/playstead-mac/Playstead/Saves/StateCustodyLane.swift
    - ../playstead/playstead-mac/PlaysteadTests/SavesTests/StateStoreTests.swift
    - ../playstead/playstead-mac/PlaysteadTests/SavesTests/ManualStateRecoveryCaptureIntegrationTests.swift

key-decisions:
  - "Nil remains the existing mGBA state owner; a synthetic owner gets an independent slot, sequence, and ancestry chain."
  - "The coordinator carries the owner on its selected binding and refuses a candidate from another owner; the current admitted mGBA route remains nil-owned."
  - "Owned state custody requests preserve the runtime owner in the frozen payload; legacy nil-owner payloads keep their existing shape."

patterns-established:
  - "Partial indexes preserve one legacy slot key and allow one selection per non-null owner."
  - "A prior state_slot table is rebuilt inside LocalStore's foreign-key-off migration transaction, then foreign-key checked before opening the store."

requirements-completed: [RECORD-02]

coverage:
  - id: L1
    description: "A prior-schema local store reopens with the same legacy revision, selected head, digest, and bytes; a synthetic owner then builds a distinct selection and parent chain."
    requirement: "RECORD-02"
    verification:
      - kind: integration
        ref: "run-mac-verification.sh --layers unit --only-testing PlaysteadTests/StateStoreTests PlaysteadTests/ManualStateRecoveryCaptureIntegrationTests; 16 required tests, 16 executed, 0 failures."
        status: pass
    human_judgment: false
  - id: L2
    description: "The load journal binds an earlier machine snapshot to the newer uploaded battery revision; both runtime-owned selections and the battery upload acknowledgment remain unchanged."
    requirement: "RECORD-03"
    verification:
      - kind: integration
        ref: "ManualStateRecoveryCaptureIntegrationTests.testDifferingRecoveryTargetUsesProductionPollerCommitterCASAndSaveStoreUnderAssetMutex; generated state and save bytes in the test's private temporary root."
        status: partial
    human_judgment: false
  - id: L3
    description: "Existing custody retry, tracer, intent, and sync-convergence suites accept the owner-key extension while retaining the legacy nil-owner wire shape."
    requirement: "RECORD-02"
    verification:
      - kind: integration
        ref: "run-mac-verification.sh --layers unit --only-testing PlaysteadTests/StateCustodyIntentTests PlaysteadTests/StateCustodyTracerTests PlaysteadTests/StateCustodyRetryTests PlaysteadTests/StateConvergenceTests; 4 required suites, 11 tests executed, 0 failures."
        status: pass
    human_judgment: false

completed: 2026-11-18
status: complete
---

# Phase 13 Plan 03 Summary

**Local state histories and manual selections now keep a separate owner scope while the legacy mGBA rows remain intact.**

## Accomplishments

- Added a nullable `runtime_owner` to local state revisions and selections. Existing revision IDs, bytes, nil-owner selection, and ancestry survive the prior-schema migration.
- Partitioned state sequence numbers and parent lookup by owner; histories and selected heads query only the requested owner. SQLite constraints prevent cross-owner ancestry and slot selection.
- Carried runtime ownership from the coordinator binding into captures and candidate checks. The currently admitted mGBA binding remains nil-owned, and explicit loads reject another owner's state.
- Added the runtime owner to owned state custody payloads and validate it when reading remote state metadata. Legacy nil-owner payloads retain their previous shape.
- Extended the generated fixture tests with an isolated prior-schema downgrade/reopen, independent legacy and synthetic-owner histories, duplicate legacy-slot refusal, cross-owner ancestry refusal, and battery-save acknowledgment preservation through the state-load journal.

## Verification

- The focused StateStore plus recovery integration selection passed: 16 required tests executed, 0 failures.
- The existing custody intent, tracer, retry, and convergence suites passed: 11 tests executed, 0 failures.
- `git diff --check` passed for the scoped local files.
- These are isolated XCTest fixtures. No Playstead app, live database, hardware, deployment, release, or package-consumption operation ran. The integration test exercises the production save poller/CAS path and durable state-load journal; it does not launch an mGBA process.

The local RECORD-02 and persistence portion of RECORD-03 are covered. Phase 13's final mismatch controls and canonical full local/server gates remain in Plan 13-04. Runtime/package identity remains deferred to Phase 14.

## Target State

The Playstead checkout remains on `feat/dev-standup-and-uat7-closure` at the Phase 13 Wave 0 base commit, with extensive pre-existing dirty work. No files were staged or committed; the scoped edits remain in the working tree.

## Next Plan

Continue Plan 13-04: add local and server refusal-before-mutation controls, then run the canonical full local and isolated-database server gates.

---
*Phase: 13 — Runtime-Owned Saves and Snapshot Selections*
*Plan: 13-03*
*Completed: 2026-11-18*

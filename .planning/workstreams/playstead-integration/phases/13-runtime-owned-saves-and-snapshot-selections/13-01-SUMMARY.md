---
phase: 13-runtime-owned-saves-and-snapshot-selections
plan: 01
subsystem: database
tags: [swift, sqlite, save-persistence, migration]

requires: []
provides:
  - Local battery-save rows are keyed by content, save kind, slot, and optional runtime owner.
  - Legacy ownerless rows keep their original uniqueness key and survive schema rebuild and reopen.
affects: [13-02, 13-03, 13-04]

actuals:
  tokens: 2100
  tasks: 2
  commits: 0

tech-stack:
  added: []
  patterns: [partial unique indexes for legacy and owner-scoped keys, foreign-key-checked SQLite table rebuild]

key-files:
  created: []
  modified:
    - ../playstead/playstead-mac/Playstead/Persistence/LocalStore.swift
    - ../playstead/playstead-mac/Playstead/Persistence/Migrations.swift
    - ../playstead/playstead-mac/Playstead/Persistence/SaveStore.swift
    - ../playstead/playstead-mac/PlaysteadTests/SavesTests/SaveStoreTests.swift

key-decisions:
  - "Nil runtime owner preserves the existing mGBA line identity; synthetic owners use a separate unique key."
  - "Temporarily disable FK actions only within the atomic schema migration, then re-enable them and run foreign_key_check."

patterns-established:
  - "Ownerless and non-null owner lines use separate partial unique indexes while preserving content_key, save_kind, and slot values."
  - "A legacy line rebuild copies IDs and values without rewriting save revisions or fork dispositions."

requirements-completed: [RECORD-01]

coverage:
  - id: D1
    description: "Identical content resolves to distinct legacy and synthetic-owner battery lines; duplicate keys are rejected and mismatch lookups do not expose or mutate the other line."
    requirement: "RECORD-01"
    verification:
      - kind: unit
        ref: "PlaysteadTests/SaveStoreTests/testRuntimeOwnersResolveIndependentBatteryLinesForIdenticalContent; PLAYSTEAD_CI_BUILD_ROOT=/private/tmp/playstead-phase13-mac playstead-mac/scripts/ci/run-mac-verification.sh --layers unit --only-testing PlaysteadTests/SaveStoreTests"
        status: pass
    human_judgment: false
  - id: D2
    description: "A prior-schema mGBA line, revision, payload digest, and fork disposition survive owner-schema migration and close/reopen alongside a synthetic-owner line."
    requirement: "RECORD-01"
    verification:
      - kind: integration
        ref: "PlaysteadTests/SaveStoreTests/testAnExistingInstallWhoseTablePredatesTheColumnStillOpensWithNilProvenance; PLAYSTEAD_CI_BUILD_ROOT=/private/tmp/playstead-phase13-mac playstead-mac/scripts/ci/run-mac-verification.sh --layers unit --only-testing PlaysteadTests/SaveStoreTests"
        status: pass
    human_judgment: false

duration: 23min
completed: 2026-11-18
status: complete
---

# Phase 13 Plan 01 Summary

**Local save lines now preserve the legacy mGBA identity while supporting an independent synthetic runtime owner.**

## Performance

- **Duration:** 23 minutes
- **Started:** 2026-11-18T17:22:00Z
- **Completed:** 2026-11-18T17:45:25Z
- **Tasks:** 2
- **Files modified:** 4 target files plus this workstream summary and validation record

## Accomplishments

- Added runtime ownership to local save-line lookup and identity.
- Rebuilt old `save_line` tables only when the owner column is missing, preserving legacy line IDs and values; validated foreign keys after migration.
- Added generated-fixture coverage for owner separation, legacy and synthetic uniqueness, mismatch lookups, migration recovery, and preserved fork acknowledgment.

## Verification

- Passed the focused `SaveStoreTests` runner: 4 tests executed, 0 failures. The test run exercised both the legacy migration/reopen fixture and duplicate-key controls.
- `git diff --check` passed for the four planned target files.
- No server, app-launch, live-database, deployment, release, or hardware operations ran in this plan.

The server portion of RECORD-01 remains pending Plan 13-02; this summary records the completed local portion only.

## Files Modified

- `../playstead/playstead-mac/Playstead/Persistence/LocalStore.swift` — confines FK-off migration handling to the schema transaction and validates references afterward.
- `../playstead/playstead-mac/Playstead/Persistence/Migrations.swift` — adds owner-aware identity and partial unique indexes while rebuilding old rows safely.
- `../playstead/playstead-mac/Playstead/Persistence/SaveStore.swift` — carries the runtime owner through line resolution and fetches.
- `../playstead/playstead-mac/PlaysteadTests/SavesTests/SaveStoreTests.swift` — covers owner separation and migration preservation with synthetic values.

## Deviations from Plan

### Auto-fixed implementation requirement

The legacy table's table-level unique constraint prevented a second owner from using the same content/kind/slot key. A safe rebuild required foreign-key actions to be disabled during the existing transaction. The plan was updated with this bounded implementation detail and independently rechecked; migration restores FK enforcement and rejects any post-migration foreign-key violation.

## Commit Status

No commit or staging operation was performed. The target checkout contains extensive pre-existing dirty work in the same files, so the scoped changes remain in its working tree without sweeping unrelated edits into a commit.

## Next Plan Readiness

The local RECORD-01 slice is verified. Plan 13-02 can now implement the matching owner identity and migration on the server with a unique `PLAYSTEAD_TEST_DATABASE` for every test invocation. Exact LibFuturo package identity remains in Phase 14.

---
*Phase: 13 — Runtime-Owned Saves and Snapshot Selections*
*Plan: 13-01*
*Completed: 2026-11-18*

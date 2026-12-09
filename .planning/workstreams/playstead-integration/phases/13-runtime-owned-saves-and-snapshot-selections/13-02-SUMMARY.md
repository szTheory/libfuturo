---
phase: 13-runtime-owned-saves-and-snapshot-selections
plan: 02
subsystem: server-persistence
tags: [elixir, ecto, postgresql, save-sync, runtime-owner]

requires: [13-01]
provides:
  - Server save lines distinguish legacy mGBA records from generic runtime owners.
  - Synchronized revision payloads carry the persisted runtime owner.
  - State-head selection, divergence resolution, and acknowledgment check the authenticated user's line owner.
  - The additive server migration preserves legacy identifiers and values.
affects: [13-03, 13-04]

actuals:
  tasks: 2
  commits: 0

tech-stack:
  added: []
  patterns: [partial unique indexes for legacy and owner-scoped identities, isolated migration recovery with a non-sandbox migration repo]

key-files:
  created:
    - ../playstead/playstead-server/priv/repo/migrations/20261118000000_add_runtime_owner_to_save_records.exs
  modified:
    - ../playstead/playstead-server/lib/playstead/saves.ex
    - ../playstead/playstead-server/lib/playstead/saves/save.ex
    - ../playstead/playstead-server/lib/playstead/sync/save_payload.ex
    - ../playstead/playstead-server/lib/playstead_web/controllers/api/v1/saves_controller.ex
    - ../playstead/playstead-server/test/playstead_web/controllers/api/v1/saves_controller_test.exs
    - ../playstead/playstead-server/test/playstead/saves_state_choice_test.exs
    - ../playstead/playstead-server/test/playstead/sync/state_convergence_test.exs

key-decisions:
  - "A nil runtime owner remains the legacy mGBA identity; a non-null owner uses its own unique line key."
  - "Owner mismatch returns not-found before state selection, divergence resolution, or acknowledgment changes."
  - "Migration rollback refuses while owner-scoped lines exist, avoiding silent loss of their identity."
  - "The schema recovery case runs alone on a fresh test database because it temporarily rolls back and reapplies the latest migration."

patterns-established:
  - "Server line resolution uses partial conflict targets matching the legacy and non-null-owner indexes."
  - "A separately configured ordinary migration pool permits the recovery test to run migrations outside SQL Sandbox."

requirements-completed: [RECORD-01]

coverage:
  - id: S1
    description: "Same-content legacy and synthetic-owner battery records resolve to distinct lines; repeated commits resolve within the same owner, and the owner reaches API responses and sync payloads."
    requirement: "RECORD-01"
    verification:
      - kind: integration
        ref: "Unique PLAYSTEAD_TEST_DATABASE; MIX_ENV=test mix test test/playstead_web/controllers/api/v1/saves_controller_test.exs test/playstead/saves_state_choice_test.exs test/playstead/sync/state_convergence_test.exs --exclude owner_migration_recovery; 14 tests, 0 failures."
        status: pass
    human_judgment: false
  - id: S2
    description: "The server keeps state histories and selected heads separate by runtime owner and refuses missing, malformed, mismatched, and cross-user owners before changing selection or journal history."
    requirement: "RECORD-02"
    verification:
      - kind: integration
        ref: "Playstead.SavesStateChoiceTest runtime-owner coverage in the unique-database focused suite; wrong-owner and cross-user attempts leave selection and event counts unchanged."
        status: pass
    human_judgment: false
  - id: S3
    description: "The isolated legacy-schema recovery preserves battery and state revision IDs, ancestry, digests, sizes, the selected state head, and the fork acknowledgment after migration and reconnect; synthetic-owner records coexist afterward."
    requirement: "RECORD-01"
    verification:
      - kind: integration
        ref: "Unique PLAYSTEAD_TEST_DATABASE; MIX_ENV=test mix test test/playstead/saves_state_choice_test.exs --only owner_migration_recovery; 1 test, 0 failures."
        status: pass
    human_judgment: false

completed: 2026-11-18
status: complete
---

# Phase 13 Plan 02 Summary

**The server now keeps battery-save lines and synchronized state heads separate by runtime owner while preserving the legacy mGBA path.**

## Accomplishments

- Added an ordered PostgreSQL migration with a nullable owner field and separate partial unique indexes for legacy and owner-scoped lines.
- Carried the owner through server commits, response JSON, and the frozen revision sync payload. Repeated same-owner commits resolve to that owner's existing line.
- Scoped state-head choice, divergence resolution, and acknowledgment to both the authenticated user and the stored line owner. Malformed owner values return not-found without durable mutation.
- Added generated-fixture tests for distinct battery/state lines, separate state selections, wrong-owner and cross-user refusal, and migration recovery.
- Added a safe rollback guard that refuses to remove runtime ownership while owner-scoped lines exist.

## Verification

- The focused controller, state-choice, and sync suites passed: 14 tests, 0 failures, on a fresh uniquely named PostgreSQL test database. The migration-recovery tag was excluded from this combined run.
- The isolated migration-recovery test passed: 1 test, 0 failures, on a separate unique database. It rolled back to the prior schema, verified the old rows remained, reapplied the migration, added synthetic-owner records, and verified persisted records after reconnect.
- `mix format --check-formatted` and `git diff --check` passed for the scoped server files.
- No live database, app stand-up, deployment, release, hardware, or package-consumption operation ran.

The server portion of RECORD-02 is verified; local state ownership and the remaining phase-level mismatch controls continue in Plans 13-03 and 13-04. Exact LibFuturo package binding remains in Phase 14.

## Commit Status

No files were staged or committed. The Playstead checkout was already heavily dirty, so these scoped changes remain in its working tree without including unrelated work.

## Next Plan

Continue Plan 13-03: local owner-scoped snapshot history and proof that restoring machine state does not change the selected battery save or its acknowledgment.

---
*Phase: 13 — Runtime-Owned Saves and Snapshot Selections*
*Plan: 13-02*
*Completed: 2026-11-18*

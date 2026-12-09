---
phase: 13-runtime-owned-saves-and-snapshot-selections
plan: 04
subsystem: persistence-sync-validation
tags: [swift, elixir, sqlite, postgresql, runtime-owner, sync]

requires: [13-03]
provides:
  - Local and server owner/content mismatch refusal controls.
  - Owner identity carried on macOS save uploads and inbound journal application.
  - Refused or malformed recognized save events keep incremental and snapshot cursors retryable.
  - A complete Phase 13 validation map with full-gate limitations recorded.
affects: [14-01]

actuals:
  tasks: 2
  commits: 0

tech-stack:
  added: []
  patterns: [owner identity validated at sync boundaries, cursor commits only after recognized save events apply]

key-files:
  created:
    - .planning/workstreams/playstead-integration/phases/13-runtime-owned-saves-and-snapshot-selections/13-04-SUMMARY.md
  modified:
    - ../playstead/playstead-mac/Playstead/Persistence/SaveStore.swift
    - ../playstead/playstead-mac/Playstead/Saves/SaveUploadLane.swift
    - ../playstead/playstead-mac/Playstead/Sync/ChangesClient.swift
    - ../playstead/playstead-mac/Playstead/Sync/JournalApplier.swift
    - ../playstead/playstead-mac/Playstead/Sync/SyncEngine.swift
    - ../playstead/playstead-mac/PlaysteadTests/SavesTests/SaveStoreTests.swift
    - ../playstead/playstead-mac/PlaysteadTests/SyncTests/JournalRevisionMergeTests.swift
    - ../playstead/playstead-mac/PlaysteadTests/SyncTests/SaveUploadLaneTests.swift
    - ../playstead/playstead-mac/PlaysteadTests/SyncTests/SyncEngineTests.swift
    - ../playstead/playstead-mac/PlaysteadTests/CurationTests/ShellWiringTests.swift
    - ../playstead/playstead-mac/PlaysteadTests/SavesTests/OnlyCopyWiringTests.swift
    - ../playstead/playstead-server/lib/playstead/saves.ex
    - ../playstead/playstead-server/lib/playstead/saves/save.ex
    - ../playstead/playstead-server/priv/repo/migrations/20261118000000_add_runtime_owner_to_save_records.exs
    - ../playstead/playstead-server/test/playstead_web/controllers/api/v1/saves_controller_test.exs
    - ../playstead/playstead-server/test/playstead/saves_state_choice_test.exs
    - .planning/workstreams/playstead-integration/phases/13-runtime-owned-saves-and-snapshot-selections/13-VALIDATION.md

key-decisions:
  - "Runtime owners must be nonempty, valid UTF-8, at most 256 UTF-8 bytes, and contain no NUL; nil remains the legacy mGBA owner."
  - "A refused recognized save event aborts its page transaction, preserving the old cursor for retry; unknown nonempty future event types remain skippable."
  - "The legacy `save_revision` payload type remains supported alongside `revision`."
  - "Unrelated dirty Phoenix Console evidence paths and UI formatting are outside this Phase 13 change scope."

patterns-established:
  - "Revision reads join the owner-bearing save line and preserve upload-command column ordering for checked and display queries."
  - "Sync tests compare cursor and durable records after refused owner and malformed revision events in both incremental and snapshot flows."

requirements-completed: [RECORD-04]

coverage:
  - id: P4L
    description: "Local writes and inbound/outbound sync preserve the owner dimension, reject a revision-ID owner collision without changing the legacy line or acknowledgment, and keep the cursor before a refused save event."
    requirement: "RECORD-04"
    verification:
      - kind: integration
        ref: "Post-fix direct Unit selection: 85 tests, 0 failures, 0 skips in 28.8s. It includes the 83 Phase 13 focused cases plus both assembled snapshot bootstrap tests; the saved result bundle is /private/tmp/playstead-phase13-focused-post-fixture.xcresult."
        status: pass
    human_judgment: false
  - id: P4S
    description: "Server commits refuse empty, oversized, and NUL owners before persistence; wrong-owner state operations preserve records and journal counts."
    requirement: "RECORD-04"
    verification:
      - kind: integration
        ref: "Fresh-DB server controller/state/sync selection: 15 tests, 0 failures; isolated migration recovery: 1 test, 0 failures. Scoped server formatting passed."
        status: pass
    human_judgment: false
  - id: G1
    description: "Canonical full macOS and server gates complete successfully on the reviewed target."
    requirement: "RECORD-04"
    verification:
      - kind: test
        ref: "Post-fix full macOS Unit plan: 1,005 tests, 984 passed, 21 failed. The raw full server suite was a noncanonical diagnostic (1,742 tests, 102 failures) because it omitted required browser-runner evidence configuration; canonical `mix precommit` stopped at five unrelated formatting blockers before tests."
        status: fail
    human_judgment: false

completed: 2026-11-18
status: halted
---

# Phase 13 Plan 04 Summary

**Owner mismatch controls and save-sync cursor protection are implemented and pass focused tests. Plan 13-04 is halted because the canonical full gates fail on unrelated dirty-checkout and workstream issues.**

## Accomplishments

- Added a local guard against writing a revision ID under a different runtime owner or line identity. Added a pre-cast server owner check so empty strings cannot normalize to legacy `nil`; server and database rules now share the same 256-byte and NUL constraints.
- Added `runtime_owner` to outbound save commits and inbound journal decoding. Inbound replay refuses an owner/content identity collision before rekeying or updating an existing line.
- Added failure accounting for recognized save events. Incremental sync and snapshot bootstrap now roll back and leave the cursor unchanged if a known save revision is refused or malformed. Unknown nonempty save event types remain skippable, and the established `save_revision` legacy type remains supported.
- Added local and server negative controls for owner mismatch, invalid owner, preservation of uploaded revisions and acknowledgments, malformed revision identity, and retry from the prior cursor.
- Updated the two assembled snapshot bootstrap fixtures to advertise the negotiated state-representation header; both previously failing cases now pass under the direct Unit-plan selection.
- Closed all read-only review findings. Final review confirmed the local/server owner path, malformed event classification, and cursor rollback behavior.

## Verification

- Post-fix focused local persistence, sync, state, custody, and assembled bootstrap selection passed: 85 tests, including 25 required controls, with 0 failures and 0 skips in 28.8 seconds.
- Focused server controller/state/sync selection passed: 15 tests, 0 failures. The isolated migration recovery test passed: 1 test, 0 failures. Both used fresh unique test databases.
- Scoped server formatting and scoped whitespace checks passed.
- Canonical macOS Unit plan failed after the fixture fix: 984 passed and 21 failed out of 1,005 in 173.8 seconds. The two snapshot bootstrap failures are resolved. Remaining failures are in broad presentation, snapshots, availability vocabulary, shell/storage wiring, mGBA helper, and release/build tests, plus an AppKit window-animation crash in an unrelated outbox test; focused Phase 13 owner/sync suites passed.
- `mix precommit` stopped before tests because five unrelated server files fail the repository-wide format check. The raw full server diagnostic with a matching ChromeDriver finished with 102 failures out of 1,742 tests, but it omitted the required browser-runner evidence variable and did not retain failure names; do not treat that run as canonical or attribute its failures to Phase 13. The required browser wrapper and a Phase 24 test currently disagree on the private evidence path pattern, which belongs to the owning workflow.
- The target contains extensive pre-existing dirty work. No live database, app stand-up, deployment, release, hardware, or Phase 14 operation ran.

## Halt Reason

Plan 13-04 Task 3 requires passing canonical full gates. The two Phase 13-related macOS integration fixtures were corrected and pass; the full macOS plan still fails 21 tests outside the owner/refusal path. Server `mix precommit` still stops at five unrelated formatting files, before tests. The raw full-server run is noncanonical, and its required-browser wrapper has an evidence-path contract mismatch with a Phase 24 test. Do not repair unrelated Phoenix Console/UI/build work inside this Phase 13 plan, mark Phase 13 complete, or start Phase 14 on this evidence.

## Target State and Next Step

Playstead remains on `feat/dev-standup-and-uat7-closure` at `cf62b19e61517cd149f978ba0f2d63803ba3c4e4`, with extensive pre-existing dirty work. Phase 13 changes remain in the working tree, unstaged and uncommitted. No unrelated staged files were changed.

After the repository-wide blockers are resolved by their owners, resume with:

```text
$gsd-execute-phase 13 --ws playstead-integration
```

---
*Phase: 13 — Runtime-Owned Saves and Snapshot Selections*
*Plan: 13-04*
*Recorded: 2026-11-18*

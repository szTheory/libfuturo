---
phase: 04-browser-battery-save-lifecycle
plan: 02
subsystem: browser-storage
tags: [indexeddb, browser-host, battery-save, wasm]
plan_head_before: 5c40c8e15127edb62d000abae92ca5b4dd693e9a
plan_head_after: 6d75bfffed88d570d9a6dec61ad3a327df338c38
commits: 4
requires:
  - phase: 04-browser-battery-save-lifecycle
    provides: Reusable public media-copy boundary and measured Chrome copy cost from Plan 04-01
provides:
  - Exact selected-content identity and bounded IndexedDB battery envelope
  - Restore-before-start and changed-generation asynchronous save path
  - Deterministic host contract for fresh selection, restore ordering, save acknowledgment, refusal, and privacy
affects: [04-03, phase-5-browser-save-qualification]
actuals:
  tokens: 9784
  tasks: 2
  commits: 4
tech-stack:
  added: []
  patterns: [native-indexeddb-transactions, content-digest-keyed-save, host-level-vm-contract]
key-files:
  created:
    - tests/web-consumer/battery-saves.js
    - tests/browser/battery-save-contract.test.mjs
    - .planning/workstreams/browser-host/phases/04-browser-battery-save-lifecycle/evidence/04-02-task-1-red.json
    - .planning/workstreams/browser-host/phases/04-browser-battery-save-lifecycle/evidence/04-02-task-2-red.json
  modified:
    - tests/web-consumer/consumer-host.js
    - tests/web-consumer/consumer.html
key-decisions:
  - "Use the emitted qualified profile/build identity with the selected-content digest as the IndexedDB lookup identity; keep the digest out of host reports and logs."
  - "Copy battery bytes only when the public media generation changes, coalesce a queued snapshot, and never await storage during guest advancement."
  - "Phase 5 verified real IndexedDB persistence, reload, and restore on the pinned browser route; BROWSER-01 and BROWSER-05 are complete."
patterns-established:
  - "Validate exact envelope members, all identity fields, supported version, bounded extent, and payload digest before import."
  - "A save revision is acknowledged only after the write transaction completes and a separate readback matches the full row and payload."
requirements-completed: [BROWSER-01, BROWSER-05]
coverage:
  - id: D1
    description: "The host restores an exact matching save before Start and asynchronously saves changed battery media after transaction completion and exact readback."
    requirement: BROWSER-01
    verification:
      - kind: integration
        ref: "node --test tests/browser/battery-save-contract.test.mjs — matching save restores before Start and changed media is acknowledged after readback"
        status: pass
      - kind: integration
        ref: "node --test tests/browser/battery-save-contract.test.mjs — matching stored media imports before Start and becomes the generation baseline"
        status: pass
      - kind: e2e
        ref: "build/browser-host-worktree/all-20261111T100734Z-30294/qualification/scenarios/host-saves/browser-report.json — committed changed media, exact readback, and 1/1 acknowledgment"
        status: pass
    human_judgment: false
  - id: D2
    description: "After an orderly same-origin reload, a matching row restores before positive advancement; incompatible or corrupt rows are refused before import and cannot be overwritten by autosave."
    requirement: BROWSER-05
    verification:
      - kind: unit
        ref: "node --test tests/browser/battery-save-contract.test.mjs — unknown envelope fields are refused and same-length content cannot select that save"
        status: pass
      - kind: unit
        ref: "node --test tests/browser/battery-save-contract.test.mjs — incompatible identity, version, extent, and corrupt payloads are refused before import"
        status: pass
      - kind: e2e
        ref: "build/browser-host-worktree/all-20261111T100734Z-30294/qualification/scenarios/host-saves/browser-report.json — same-origin new-realm reload restores at progress zero before advancement"
        status: pass
    human_judgment: false
duration: 20m
completed: 2026-11-11
status: complete
---

# Phase 4 Plan 2: Matching Battery Restore and Save Summary

The browser host now gates Start on exact-identity save lookup, restores validated media before positive guest time, and acknowledges asynchronous autosaves only after commit completion and exact readback.

## Performance

- **Duration:** 20m
- **Started:** 2026-11-11T01:02:03Z
- **Completed:** 2026-11-11T01:22:03Z
- **Tasks:** 2 completed
- **Files modified:** 6 implementation, test, and RED-evidence files

## Accomplishments

- Added a native IndexedDB helper with a content-digest key, exact build/profile/media identity, bounded versioned envelope, media payload digest, atomic replacement, and fresh exact readback.
- Integrated selection lookup and restore before Start. A missing row starts a fresh session; a valid row imports before the media-generation baseline is set.
- Changed generations copy into a reusable host buffer and queue detached snapshots without blocking guest advancement. Host state reports only save status and acknowledged revision.
- Added a host-level VM contract covering missing and matching saves, restore ordering, save acknowledgment, same-length content mismatch, identity refusal, corruption, bounds, and digest privacy.

## Task Commits

1. **Task 1: Matching selection, restore, and autosave journey** — `25ec266` (RED contract), `1b90ebd` (GREEN implementation)
2. **Task 2: Envelope, identity, and refusal controls** — `6ea80e1` (RED contract), `6d75bff` (GREEN validator)

The accepted RED reports are preserved at [Task 1 evidence](evidence/04-02-task-1-red.json) and [Task 2 evidence](evidence/04-02-task-2-red.json).

## Files Created and Modified

- `tests/web-consumer/battery-saves.js` — bounded IndexedDB row validation, lookup, replace, transaction completion, and exact readback.
- `tests/web-consumer/consumer-host.js` — restore gate, generation-triggered queue, truthful save status, and privacy-safe report fields.
- `tests/web-consumer/consumer.html` — helper load order and local-content/battery-save explanation.
- `tests/browser/battery-save-contract.test.mjs` — built-in VM, C-bridge, and IndexedDB event contract tests.

## Decisions Made

- The content digest is used only in local IndexedDB metadata. Host reports and test event logs contain no selected-content digest, payload digest, ROM bytes, or private file path.
- An IndexedDB row must have exactly the expected envelope and identity members. Unsupported members, mismatched identity, unknown versions, wrong extents, or payload digest failures are refused without import or overwrite.
- The contract uses deterministic IndexedDB event doubles; actual browser IndexedDB and reload behavior remain in Phase 5's pinned Chrome acceptance route.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Missing critical validation] Refused unrecognized IndexedDB envelope members**
- **Found during:** Task 2 RED contract
- **Issue:** The first validator accepted a row with an extra unrecognized member even when the expected fields and payload digest matched.
- **Fix:** Require exact key sets for the stored row and nested identity, and bound the encoded metadata plus media extent before hashing/import.
- **Files modified:** `tests/web-consumer/battery-saves.js`, `tests/browser/battery-save-contract.test.mjs`
- **Verification:** Task 2 RED was classified as `RED_EVIDENCE_OK`; the full contract then passed 4/4 tests.
- **Committed in:** `6d75bff`

**2. [Verification consolidation] Defer the relocated consumer-only build to Plan 04-03's final-source preflight**
- **Found during:** Plan verification review
- **Issue:** Plan 04-02 requests the consumer-only build, and Plan 04-03 explicitly requests the same build once after all Phase 4 source changes.
- **Fix:** Run the shared consumer-only preflight once after Plan 04-03 so it verifies final source and avoids a duplicate package build. The actual browser route remains reserved for Phase 5.
- **Verification:** Plan 04-03 final preflight is still outstanding.

**Total deviations:** 2 (1 correctness fix; 1 verification consolidation)
**Impact on plan:** The planned behavior is implemented. Final relocated-consumer build remains required after Plan 04-03; actual IndexedDB reload qualification remains in Phase 5.

## Issues Encountered

- The initial test-file command stopped at a missing implementation file. After adding the module shell, the named contract failed on the intended assertion that the consumer page had not loaded the save helper. This valid TAP RED evidence is preserved in the Task 1 evidence record.
- The focused contract passed after the implementation and again as the tracer gate. No compiler or container run was needed for this plan slice.

## User Setup Required

None.

## Next Phase Readiness

Plan 04-03 adds transaction-failure preservation, in-transaction compare-and-swap, accessible error states, and exact-identity deletion. Phase 5's full browser acceptance proves real IndexedDB reload and restore, completing BROWSER-01 and BROWSER-05.

## Self-Check: PASSED

The summary and both RED evidence records exist. All four task commits are ancestors of the current branch head.

---
*Phase: 04-browser-battery-save-lifecycle*
*Plan: 02*
*Completed: 2026-11-11*

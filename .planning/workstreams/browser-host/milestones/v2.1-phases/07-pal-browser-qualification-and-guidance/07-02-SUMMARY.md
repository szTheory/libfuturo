---
phase: 07-pal-browser-qualification-and-guidance
plan: 02
subsystem: testing
tags: [node, cdp, indexeddb, browser-qualification, save-compatibility]
requires:
  - phase: 07-pal-browser-qualification-and-guidance
    provides: Runtime-selected scenario profile evidence and strict browser report projection
provides:
  - Valid historical-build save refusal and actual trusted non-persistent play through the installed browser consumer
  - Selected-row deletion followed by current-build save and same-origin reload restore before guest advancement
  - Required, privacy-safe compatibility evidence with missing/false mutation controls
affects: [07-03-final-browser-qualification]
actuals:
  tokens: 10255.5
  tasks: 2
  commits: 3
commits: 3
plan_head_before: 72a0b754ef3d0bb456d2efc077ab1264bf6c3350
plan_head_after: 236a97f4db5bf6e8a32b96161de2d4a28e5fa739
tech-stack:
  added: []
  patterns:
    - Verify historical identity and payload validity in browser memory before selecting the old row
    - Keep exact row comparison private while emitting only reviewed booleans/status
    - Check installed-consumer save transaction, fresh readback, media oracle, and reload restore
key-files:
  created:
    - .planning/workstreams/browser-host/phases/07-pal-browser-qualification-and-guidance/07-02-red-evidence.json
  modified:
    - tests/browser/cdp.mjs
    - tests/browser/qualification.mjs
    - tests/browser/qualification-fixtures.mjs
    - tests/browser/qualification.test.mjs
key-decisions:
  - Validate a legacy payload digest as bare SHA-256 hex while content identity keeps the sha256: prefix.
  - Keep the independent save row byte-equivalent through selected legacy-row deletion and subsequent current-build save/reload.
  - Complete HOST-09 from the focused installed-consumer proof; leave VERIFY-04 pending until Phase 7 Plan 07-03 runs the final unfiltered canonical route.
patterns-established:
  - Actual no-save startup must be trusted, advance the guest, and keep the incompatible row and cleared acknowledgment unchanged.
  - Post-delete evidence is accepted only when the current-build row commits, reads back exactly, and restores at zero progress.
requirements-completed: [HOST-09]
coverage:
  - id: D1
    description: The installed host rejects a valid same-content historical row solely for its two build fields and preserves it through real non-persistent play.
    requirement: HOST-09
    verification:
      - kind: unit
        ref: node --test tests/browser/battery-save-contract.test.mjs tests/browser/profile-contract.test.mjs tests/browser/qualification.test.mjs
        status: pass
      - kind: integration
        ref: bash scripts/check-browser-host-worktree.sh host-saves; build/browser-host-worktree/host-saves-20261112T072231Z-93691/browser-report.json
        status: pass
    human_judgment: false
  - id: D2
    description: Confirmed selected-row deletion preserves the independent row and allows a current-build save to restore before guest advancement.
    requirement: HOST-09
    verification:
      - kind: integration
        ref: build/browser-host-worktree/host-saves-20261112T072231Z-93691/browser-report.json#post_delete_current_save,post_delete_current_restore_before_advance
        status: pass
    human_judgment: false
metrics:
  duration: 42min
  completed: 2026-11-12
status: complete
---

# Phase 7 Plan 2: Historical Save Compatibility Summary

**The installed browser host now proves old-build save refusal, real no-save play, selected-only deletion, and current-build save restoration at zero guest progress.**

## Performance

- **Duration:** About 42 minutes, measured from the preceding STATE handoff; the executor dispatch timestamp was not recorded.
- **Started:** 2026-11-12T06:47:03Z (previous plan handoff).
- **Completed:** 2026-11-12T07:29:03Z.
- **Tasks:** 2.
- **Files modified:** 4 implementation/test files; one RED evidence record was also retained.

## Accomplishments

- The browser route seeds a structurally valid same-content historical row, proves historical validation succeeds and the current consumer refuses it because only `coreBuildId` and `libfuturoBuildId` differ.
- Trusted Start without saving advances the guest while native import and IndexedDB replacement remain at zero; the full selected row and cleared acknowledgment stay unchanged.
- Explicit confirmed deletion removes only the selected incompatible row. The installed consumer then writes a current-build row, verifies transaction completion and exact fresh readback against the battery oracle, reloads in a new same-origin JavaScript realm, and restores matching media at zero progress before advance.
- Required boolean evidence and missing/false controls cover both the historical refusal/no-save behavior and post-delete save/restore. The privacy scan passed after the complete route; row bytes, payload canary, selected digest, path and filename stayed in browser memory.

## Verification Evidence

- `node --test tests/browser/battery-save-contract.test.mjs tests/browser/profile-contract.test.mjs tests/browser/qualification.test.mjs` passed 287/287 with no skips.
- `bash scripts/check-browser-host-worktree.sh host-saves` passed on the relocated Muhtari v0.12.0/API 8 consumer using the pinned Emscripten SDK and Chrome for Testing 157.0.8103.50 on Linux/amd64. The route report is `build/browser-host-worktree/host-saves-20261112T072231Z-93691/browser-report.json`; its source snapshot commit is `fd523245f774b530b3dec2a593cb758481e4217e` and synthetic source tree is `c1de5441c1667b8cb93b21b29903b20ada0795d9`.
- The route reported `browser-pass`; historical validation, build-only mismatch refusal, no-save preservation, confirmed selected deletion, current-build save, restore-before-advance and privacy scan all passed.
- Two earlier focused attempts stopped at the new legacy-row seeding gate. The observed harness defect was a payload digest formatted with the `sha256:` content-identity prefix, while the store contract requires bare hex for `payloadDigest`. After correcting that format, the bounded focused route passed.
- The TDD RED report is retained at [07-02-red-evidence.json](./07-02-red-evidence.json). The named missing-field mutation failed as expected, and `gsd_run check tdd-red-evidence` returned `RED_EVIDENCE_OK`.
- No hosted CI or full canonical all-scenario route ran in this plan. Hosted status remains pending until the exact authorized source/ref/workflow binding exists; the full route remains Plan 07-03's gate.

## Task Commits

1. **Task 1: Prove valid historical-row refusal and actual no-save preservation** — `03b1912` (`feat`).
2. **Task 2 RED: Require post-delete current-build save and restore evidence** — `ecf663e` (`test`).
3. **Task 2 GREEN: Verify post-delete current-build save and restore** — `236a97f` (`feat`).

The plan ledger measured three task commits from `72a0b754ef3d0bb456d2efc077ab1264bf6c3350` through `236a97f4db5bf6e8a32b96161de2d4a28e5fa739`. The summary and sequential state updates are committed separately.

## Files Created/Modified

- `tests/browser/cdp.mjs` — seeds and proves the historical row, instruments refusal/no-save transitions, and exercises selected deletion followed by current-build save and restore.
- `tests/browser/qualification.mjs` — requires and safely projects all compatibility booleans.
- `tests/browser/qualification-fixtures.mjs` — supplies passing values for strict report tests.
- `tests/browser/qualification.test.mjs` — rejects missing or false compatibility evidence.
- `07-02-red-evidence.json` — preserves the unchanged TAP RED run and semantic assessment.

## Decisions Made

- Keep the historical row, selected identity and payload canary private to browser memory; persist only reviewed booleans/status.
- Preserve the unrelated second row across refusal, deletion and current-build persistence.
- HOST-09 is complete from this focused installed-consumer route; VERIFY-04 remains pending until Plan 07-03 passes the final unfiltered route.

## TDD Gate Compliance

- **RED:** `node --test --test-reporter=tap tests/browser/qualification.test.mjs`; target `missing post_delete_current_save` failed because the validator accepted an absent field. The classifier returned `RED_EVIDENCE_OK`; four missing/false mutations failed for the intended acceptance gap.
- **GREEN:** Added the two required post-delete fields to strict validation/projection and backed them with the installed-browser journey. The fast contracts and focused route passed.
- **REFACTOR:** None needed.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Corrected legacy payload digest formatting in the browser harness**

- **Found during:** Task 1 focused installed-consumer route.
- **Issue:** The harness used `digestContent()` directly for `payloadDigest`, adding a `sha256:` prefix that the store's payload digest contract does not accept. That made the seeded row invalid under both identities and prevented the compatibility behavior from being exercised.
- **Fix:** Retain the `sha256:` prefix for content identity and strip it for the bare-hex payload digest. Keep diagnostics limited to booleans.
- **Files modified:** `tests/browser/cdp.mjs`.
- **Verification:** Final focused `host-saves` route passed the historical validation and current-build refusal, then all required save/delete/restore/privacy assertions.
- **Committed in:** `236a97f`.

**Total deviations:** 1 auto-fixed bug.
**Impact on plan:** Necessary harness correction; no product API, dependency, CI job or milestone scope was added.

## Issues Encountered

The first two focused runs stopped before the old-row behavior because of the payload digest prefix mismatch. The contract review identified the exact distinction; the final bounded rerun passed. No product defect or unresolved issue remains in this plan's scope.

## User Setup Required

None.

## Next Phase Readiness

Plan 07-03 can now run the final unfiltered, source-bound browser qualification and align user guidance using the verified old-build behavior. The focused route is diagnostic evidence, not final phase qualification; hosted CI remains pending for the exact source/ref/workflow binding.

---
*Phase: 07-pal-browser-qualification-and-guidance*
*Completed: 2026-11-12*

## Self-Check: PASSED

- Summary, RED evidence and focused browser report exist at the recorded paths.
- Task commits `03b1912`, `ecf663e` and `236a97f` are ancestors of the current HEAD.
- The plan ledger measures three task commits from the recorded base.
- The preserved focused report is `browser-pass` and every required compatibility, post-delete restore and privacy field is true.

---
phase: 04-browser-battery-save-lifecycle
plan: 03
subsystem: browser-storage
tags: [indexeddb, browser-host, battery-save, wasm]
plan_head_before: 121d69b9218cc559c062d46a457af39c2941649e
plan_head_after: 1276be2805890073ee24776cc252f5cd0cc0e77e
commits: 8
requires:
  - phase: 04-browser-battery-save-lifecycle
    provides: Exact-identity restore and asynchronous autosave path from Plan 04-02
provides:
  - Pre-commit IndexedDB failure preservation and same-transaction revision compare-and-swap
  - Uncertain post-commit readback mismatch with no saved acknowledgment
  - Exact-identity save deletion with cancellation and selected-content controls
  - Cycle-safe comparison of refused-row revisions inside the delete transaction
  - Asset staging and lifecycle route synchronization for the public consumer
affects: [phase-5-browser-save-qualification]
actuals:
  tokens: 16759
  tasks: 2
  commits: 8
tech-stack:
  added: []
  patterns: [indexeddb-transaction-error-joining, in-transaction-revision-cas, cycle-safe-revision-comparison, exact-key-delete]
key-files:
  created:
    - tests/browser/battery-save-contract.test.mjs
    - .planning/workstreams/browser-host/phases/04-browser-battery-save-lifecycle/evidence/04-03-task-1-red.json
  modified:
    - tests/browser/battery-save-contract.test.mjs
    - tests/browser/cdp.mjs
    - tests/web-consumer/CMakeLists.txt
    - tests/web-consumer/battery-saves.js
    - tests/web-consumer/consumer-host.js
    - tests/web-consumer/consumer.html
key-decisions:
  - "Join request failures with transaction completion so quota, abort, and open failures settle without unhandled promise rejection; keep the prior committed row and acknowledgment on pre-commit faults."
  - "Report post-commit readback mismatch as uncertain and withhold acknowledgment because the replacement transaction already committed."
  - "Compare a refused row's observed raw revision token in the selected-key delete transaction, including cyclic structured-clone values; keep it separate from acknowledgedRevision."
  - "Phase 5 verified the real browser persistence route and required acceptance, completing BROWSER-01, BROWSER-05, BROWSER-06, and BROWSER-07."
patterns-established:
  - "Revision compare-and-swap reads and conditionally writes within one IndexedDB readwrite transaction."
  - "Cycle-safe structured-value comparison guards deletion of a malformed selected row without weakening the in-transaction revision check."
  - "Delete confirmation and identity resolution precede an exact-key transaction; UI status changes only after transaction completion."
  - "The browser harness waits for asynchronous restore preparation before using the Start control."
requirements-completed: [BROWSER-01, BROWSER-05, BROWSER-06, BROWSER-07]
coverage:
  - id: D1
    description: "Pre-commit storage faults and stale revisions preserve the prior save and acknowledgment; post-commit readback mismatch is uncertain and never acknowledged."
    requirement: "BROWSER-06"
    verification:
      - kind: contract
        ref: "node --test tests/browser/battery-save-contract.test.mjs — 18/18 pass; quota/write/abort, same-transaction CAS, and post-commit readback mismatch controls"
        status: pass
      - kind: e2e
        ref: "build/browser-host-worktree/all-20261111T100734Z-30294/qualification/scenarios/host-saves/browser-report.json — abort, stale-writer, refusal, and committed-readback controls pass"
        status: pass
    human_judgment: false
  - id: D2
    description: "Save deletion requires confirmation, targets the selected identity, preserves unrelated rows, and supports cyclic malformed revision data."
    requirement: "BROWSER-07"
    verification:
      - kind: contract
        ref: "node --test tests/browser/battery-save-contract.test.mjs — refused-row deletion, stale-token conflict, and cyclic structured-clone revision case"
        status: pass
      - kind: e2e
        ref: "build/browser-host-worktree/all-20261111T100734Z-30294/qualification/scenarios/host-saves/browser-report.json — selected-row deletion and preservation of another identity pass"
        status: pass
    human_judgment: false
  - id: D3
    description: "The exact consumer package builds and the relocated public-header consumer compiles from a clean source snapshot."
    requirement: "BROWSER-01"
    verification:
      - kind: integration
        ref: "scripts/check-browser-host-worktree.sh host-lifecycle — checkout 4c68216125517a15731d69ce88825432428d9a8b; synthetic snapshot c732262b189a4ccb2d24c74a84c2ebd9c6dbf09d/tree f64f6da85ff8911fa91b9042601f3510948b23d7; 194/194 precompile checks, API 8 package build/tests, relocated compile, pinned Chrome route pass"
        status: pass
    human_judgment: false
  - id: D4
    description: "The pinned lifecycle host serves the staged save helper, starts after restore preparation, and preserves the media-copy/lifecycle contract."
    requirement: "BROWSER-05"
    verification:
      - kind: browser
        ref: "build/browser-host-worktree/host-lifecycle-20261111T022442Z-9440/browser-report.json — browser-pass; source-matching helper and consumer asset hashes; 22/22 media copies; no console, network, or protocol errors"
        status: pass
    human_judgment: false
duration: 1h 18m
completed: 2026-11-11
status: complete
---

# Phase 4 Plan 3: Save Failure Safety and Scoped Deletion Summary

The browser host now preserves committed saves across pre-commit failures, rejects stale writers atomically, reports uncertain post-commit readback, and deletes only a confirmed selected save—even when its refused revision value is cyclic.

## Performance

- **Duration:** 1h 18m overall plan execution and closeout; source task implementation took about 16m.
- **Started:** 2026-11-11T01:30:44Z
- **Completed:** 2026-11-11T02:49:06Z
- **Tasks:** 2 completed
- **Task commits:** 8 measured from the persisted plan-head ledger.

## Accomplishments

- Added transaction-aware error handling for IndexedDB open, request, abort, quota, and unexpected close failures. Pre-commit failures keep the accepted row and acknowledged revision unchanged.
- Added compare-and-swap inside the same readwrite transaction as replacement. A successful write is acknowledged only after transaction completion and exact fresh readback; a mismatch after commit is reported as uncertain.
- Added confirmed, exact-identity deletion. Cancellation keeps the row, a different identity cannot delete it, and stale observed revisions abort in the same transaction. Cycle-safe comparison also permits deletion when a refused row contains a cyclic revision object.
- Fixed the fake transaction's delayed-completion control: queued finish callbacks cannot bypass the hold, and the pending-save announcement test proves the transaction stays in flight until release.
- Staged `battery-saves.js` in the consumer package and served it from the pinned loopback server with an exact source hash. The host lifecycle route waits for restore preparation before clicking Start and preserves structured, non-PII diagnostics if Start later fails.
- The final focused contract suite passed 18/18. JavaScript syntax checks and `git diff --check` passed.

## Browser Route Evidence

The preserved first route attempt failed because `last_selection` changed to `loaded` before the asynchronous IndexedDB lookup had released the disabled Start control. The report and source ordering identified that harness timing defect; no guest advance was reached. That first failure remains preserved at `build/browser-host-worktree/host-lifecycle-20261111T021611Z-69336`.

After the route waited for `file_read_pending` to clear, one bounded clean-snapshot `host-lifecycle` run passed. The checkout source was `4c68216125517a15731d69ce88825432428d9a8b`; the synthetic clean-snapshot commit was `c732262b189a4ccb2d24c74a84c2ebd9c6dbf09d`, tree `f64f6da85ff8911fa91b9042601f3510948b23d7`. The run passed 194/194 precompile checks, the API 8 package build and package tests, relocated public-consumer compilation, identity controls, and the pinned Chrome lifecycle route. Chrome confirmed the staged helper and consumer asset hashes, 22 media copies for 22 guest advances, no copy failures, and no console/network/protocol errors.

The lifecycle route evidence does not prove actual IndexedDB write/readback, reload/restore, or storage-failure behavior. The later cycle-safe deletion change is covered by the final direct contract suite; no second browser route was run for that narrow helper correction.

## Task Commits

1. **Task 1: Preserve saves across transaction failure and stale writers** — `1366852` (RED), `00b667a` (GREEN), `82bcf8a` (bounded terminal-state test wait).
2. **Task 2: Add scoped deletion and final consumer preflight** — `67ac4b1`.
3. **Review fix: Close browser save contract findings** — `0141472` (staging, refused-row actions, live status, late-open cleanup).
4. **Verification harness fix: Wait for restore readiness and retain diagnostics** — `4c68216`.
5. **Review fix: Compare cyclic refused-row revisions safely** — `2e04f80`.
6. **Test harness fix: Keep delayed transaction completion held** — `1276be2`.

The accepted RED report is preserved at [Task 1 evidence](evidence/04-03-task-1-red.json). The quota test failed because request rejection left the transaction-completion promise unhandled; GSD classified the target as `RED_EVIDENCE_OK`.

## Review

The initial review found two blockers and two warnings. The helper staging/server map, refused-row start/delete paths, pending-save status, and late blocked-open cleanup were fixed. A follow-up review identified cyclic `hostRevision` values; cycle-safe comparison and a structured-clone regression contract close that case. The follow-up reviewer did not return within the bounded interval, so the executor inspected the final diff and targeted contract directly. The disposition records all original findings as fixed; no source or acceptance issue remains within this plan.

## Decisions Made

- Quota and request errors must be observed together with transaction completion. Draining the completion rejection prevents an unhandled rejection while preserving the storage failure state.
- A fresh readback mismatch occurs after transaction commit, so the host reports uncertainty and withholds acknowledgment without claiming the prior row survived.
- Refused-row deletion compares the observed raw revision token in the delete transaction; refusal never permits overwriting the row.
- This plan closed host and installed-consumer behavior; Phase 5 later verified actual IndexedDB reload/restore and browser transaction acceptance, completing BROWSER-01/05/06/07.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Joined request rejection with transaction completion**
- **Found during:** Task 1 RED test
- **Issue:** A quota rejection left the transaction completion promise unhandled before host failure status could settle.
- **Fix:** Drain and join transaction completion on request rejection/abort and report open failures distinctly as unavailable.
- **Files modified:** `tests/web-consumer/battery-saves.js`, `tests/browser/battery-save-contract.test.mjs`
- **Committed in:** `00b667a`

**2. [Rule 3 - Verification blocker] Replaced a fixed microtask delay with a bounded host-state wait**
- **Found during:** Task 1 tracer feedback gate
- **Issue:** One test run checked save state before the asynchronous quota path had settled.
- **Fix:** Wait for the terminal host save state with a bounded timeout.
- **Files modified:** `tests/browser/battery-save-contract.test.mjs`
- **Committed in:** `82bcf8a`

**3. [Rule 2 - Missing critical functionality] Fixed refused-save controls and browser asset delivery**
- **Found during:** Phase code review
- **Issue:** The helper was not staged/served, a refused row had no explicit non-persistent start or confirmed delete action, Start could hide a live save status, and a late open could leak a connection.
- **Fix:** Stage and hash the helper, separate refusal from persistence availability, compare the observed token during exact-key deletion, preserve truthful status, and close a late connection after blocked open.
- **Committed in:** `0141472`

**4. [Rule 3 - Verification blocker] Synchronized lifecycle click with restore readiness**
- **Found during:** Targeted clean-snapshot route
- **Issue:** The route clicked Start as soon as `last_selection` became `loaded`, while restore preparation still held Start disabled.
- **Fix:** Wait for `file_read_pending=false` and preserve compact structured start diagnostics in failure reports.
- **Verification:** First failure preserved; one bounded clean-snapshot route then passed at the exact recorded source identity.
- **Committed in:** `4c68216`

**5. [Rule 1 - Bug] Added cycle-safe revision comparison for refused-row deletion**
- **Found during:** Follow-up review
- **Issue:** JSON encoding cannot represent cyclic structured-clone values, so an unchanged cyclic revision appeared stale.
- **Fix:** Compare supported structured-clone values with cycle and alias tracking inside the same readwrite delete transaction; add a cyclic-row contract case.
- **Verification:** Cyclic case passed; the final focused contract suite passed 18/18.
- **Committed in:** `2e04f80`

**6. [Rule 3 - Verification blocker] Corrected fake transaction hold semantics**
- **Found during:** Final focused contract run
- **Issue:** Multiple queued fake `finish()` callbacks let a delayed write transaction complete immediately after the first callback consumed the hold.
- **Fix:** Track held completion per transaction and ignore queued finish callbacks until explicit release; assert the hold in the pending-save test.
- **Verification:** The final focused contract suite passed 18/18.
- **Committed in:** `1276be2`

**Total deviations:** 6 (2 bug fixes; 4 verification and critical-path fixes)
**Impact on plan:** The changes close review and test-harness defects directly affecting Phase 4 save correctness. No runtime dependency, public API, CI job, browser row, sibling-repository operation, or release was added.

## Auth Gates

None.

## Threat Flags

None. Changes remain within the existing host-owned IndexedDB store and test-only loopback consumer route; no new production network endpoint or trust boundary was introduced.

## Closeout Self-Check Detail

The summary and RED evidence exist. All eight measured task commits are ancestors of `1276be2805890073ee24776cc252f5cd0cc0e77e`; the passing browser report and first failed route report are both preserved.

## Self-Check: PASSED

The summary, evidence, and all eight task commits were verified.

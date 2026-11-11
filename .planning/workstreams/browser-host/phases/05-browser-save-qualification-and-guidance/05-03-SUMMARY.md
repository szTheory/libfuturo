---
phase: 05-browser-save-qualification-and-guidance
plan: 03
subsystem: testing
tags: [chrome, cdp, indexeddb, browser-qualification, documentation, ci]

requires:
  - phase: 05-browser-save-qualification-and-guidance/01
    provides: Exact-source pinned Chrome save, reload, and restore scenario.
  - phase: 05-browser-save-qualification-and-guidance/02
    provides: Native IndexedDB failure/deletion controls and strict aggregate validation.
provides:
  - Consumer guidance for the qualified same-origin/profile save flow and its best-effort limits.
  - Documentation contract and durable full-route, CI, and timing evidence.
  - Settled valid-load predicates for browser scenarios before Start becomes available.
affects: [browser-host-ci, phase-05-verification]

actuals:
  tokens: 5000
  tasks: 2
  commits: 3
  plan_head_before: 756317d3acac3049ae4cd9b4c2bb4cb2aaf282b4
  plan_head_after: f9cf12ad8c7423082424c7eec068c14d165e1371

tech-stack:
  added: []
  patterns:
    - Documentation contracts assert qualified claims and reject unsupported promise classes.
    - Valid file selection is complete only after asynchronous restore/read settlement.
    - Browser timing records preserve nested clock intervals and source/artifact identity.

key-files:
  created:
    - .planning/workstreams/browser-host/phases/05-browser-save-qualification-and-guidance/05-03-SUMMARY.md
    - .planning/workstreams/browser-host/phases/05-browser-save-qualification-and-guidance/evidence/05-03-browser-runs.md
    - .planning/workstreams/browser-host/phases/05-browser-save-qualification-and-guidance/evidence/05-03-doc-red-evidence.json
  modified:
    - docs/browser-host.md
    - tests/browser/browser-docs-contract.test.mjs
    - tests/browser/cdp.mjs
    - tests/browser/battery-save-contract.test.mjs
    - .planning/workstreams/browser-host/phases/05-browser-save-qualification-and-guidance/05-VALIDATION.md
    - .planning/workstreams/browser-host/REQUIREMENTS.md
    - .planning/workstreams/browser-host/ROADMAP.md
    - .planning/workstreams/browser-host/STATE.md
    - .planning/PRODUCT-ROADMAP.md

key-decisions:
  - "Promise only the exercised orderly reload at the same origin and browser profile with the same local content reselected; browser storage is best-effort and user-clearable."
  - "Keep CI changes out of scope: the existing single Linux browser job continues to call the canonical route, and a workflow run does not prove branch-protection enforcement."
  - "Do not optimize based on one local emulated route compared with an older hosted route on a different runner and scenario inventory."

patterns-established:
  - "Wait for `file_read_pending` to clear before treating a valid selection as ready for Start."
  - "Allow only the expected IndexedDB save database in the browser storage privacy contract while keeping other storage surfaces empty."

requirements-completed: [DOC-02]
coverage:
  - id: D1
    description: "Browser guidance explains exact storage identity, refusal, selected-row deletion, same-origin/profile reload, local content reselection, and best-effort/user-clearable limits."
    requirement: DOC-02
    verification:
      - kind: unit
        ref: "node --test tests/browser/browser-docs-contract.test.mjs (10/10)"
        status: pass
    human_judgment: false
  - id: D2
    description: "The relocated current-source consumer passes the complete one-attempt pinned Chrome inventory, including real IndexedDB save, restore, refusal, stale-writer, deletion, and privacy controls."
    requirement: DOC-02
    verification:
      - kind: e2e
        ref: "build/browser-host-worktree/all-20261111T073902Z-88561/browser-qualification.json (source snapshot 607d814b81f9fdfa881488e742d71cb7d5ec6a58; 8/8 scenarios)"
        status: pass
    human_judgment: false

duration: "about 40 minutes"
completed: 2026-11-11
status: complete
---

# Phase 5 Plan 03: Browser Save Guidance and Full Route Summary

**The browser guide now describes the qualified save identity and its limits, and the rebuilt current-source consumer passes all eight pinned Chrome scenarios.**

## Performance

- **Duration:** About 40 minutes from the first retained documentation contract run through the final code commit.
- **Started:** 2026-11-11T07:02:25Z.
- **Completed:** 2026-11-11T07:42:49Z.
- **Tasks:** 2/2 complete.
- **Files changed:** 12 tracked files including evidence, summary, validation, workstream state, and rolling roadmap records.

## Accomplishments

- Updated [the browser host guide](../../../../../docs/browser-host.md) to explain the exact qualified route, reload at the same origin and browser profile, local content reselection, identity, refusal, selected-save deletion, and best-effort/user-clearable storage. It avoids promises about recovery, retention, portability, encryption, or confidentiality.
- Added a Node documentation contract covering accepted claims and unsupported promise classes; it passes 10/10 tests.
- The final wrapper preflight passed all four relevant browser contract files: 266/266 tests, with no failures.
- Ran the full current-source route once through `./scripts/check-browser-host-worktree.sh all`. The clean snapshot rebuilt and relocated the package and consumer, and all eight scenarios passed on their first attempt.
- Inspected the existing workflow and available hosted Linux evidence. `.github/workflows/browser.yml` retains one `ubuntu-24.04` job invoking `./scripts/check-browser-package.sh`. The latest available hosted run is the older v1.9 result; this current v2.0 source has no hosted run. Branch-protection enforcement remains unverified.
- Compared timings with the older v1.9 hosted evidence. The current local/emulated run was 154.58 s overall, with 153.71 s inside Docker and 77.62 s of serial scenarios; the v1.9 hosted run measured 132.68 s overall, 88.42 s inside Docker, and 46.86 s across seven scenarios. Different runners, cache states, and scenario inventories make this comparison unsuitable as a speedup claim. A single run does not establish a recurring bottleneck, so no optimization was introduced.

## Browser Evidence Identity

- Aggregate: [final current-source qualification report](../../../../../build/browser-host-worktree/all-20261111T073902Z-88561/browser-qualification.json); detailed failed and passing route history is in [the run record](evidence/05-03-browser-runs.md).
- Snapshot source commit: `607d814b81f9fdfa881488e742d71cb7d5ec6a58`; source tree `744e9099a96ad0cea72d787cb7660c2db189f17c`. The snapshot was made from checkout HEAD `e9da15d518ef9cd1586537adb17e9a19e8080f27` plus the in-progress Plan 05-03 harness correction.
- Package: Muhtari v0.11.1/API 8, source `d58f125297c4d63a7a8108112a5eafff6f53a76a`, profile `muhtari-ntsc-v2`, configuration `muhtari-ntsc-battery-diagnostic`; build ID `sha256:86bea34f5afe28d346a2022f76c3d1ad863da5ca9026de17653d8465f7bcf11d`.
- Save oracle: pinned MIT `tests/diag/battery.a78`, commit `4642ded6d026f456acf798a43efb081b76987018`, 16,512 bytes, SHA-256 `10f5bc279d8147b3348e102ca9f7e4dc496dd31b5099adb2ef64320e987fb4d4`.
- Browser: Chrome for Testing Headless Shell 157.0.8103.50, Linux/amd64, archive SHA-256 `7bf0d41e424efd1d6281c4162993ab9dc5de92fac213c211614905a71c057d0f`; pinned Emscripten SDK 7.0.0 image with digest recorded in the report.
- Final serial inventory: `identity` (7.664 s), `host-tracer` (9.231 s), `host-content` (8.703 s), `host-input` (9.506 s), `host-input-audio` (10.653 s), `host-lifecycle` (11.065 s), `host-saves` (11.054 s), and `host-ui` (9.743 s). All passed on attempt 1.

## Task Commits

1. **Task 1 RED: Require precise browser save guidance** — `2cd547f`.
2. **Task 1 GREEN: Document browser battery save limits** — `e9da15d`.
3. **Task 2: Settle browser selection before Start** — `f9cf12a`.

## Files Created/Modified

- `docs/browser-host.md` — user-facing save identity, lifecycle, refusal, deletion, and limits.
- `tests/browser/browser-docs-contract.test.mjs` — accepted and prohibited documentation assertions.
- `tests/browser/cdp.mjs` — waits for async load/restore settlement before Start and captures sanitized failure diagnostics.
- `tests/browser/battery-save-contract.test.mjs` — regression checks for settlement and expected IndexedDB database privacy accounting.
- `.planning/workstreams/browser-host/phases/05-browser-save-qualification-and-guidance/evidence/05-03-browser-runs.md` — preserved failed attempts, root causes, final pass, timing comparison, and hosted-run limits.
- `.planning/workstreams/browser-host/phases/05-browser-save-qualification-and-guidance/05-VALIDATION.md`, `.planning/workstreams/browser-host/REQUIREMENTS.md`, `.planning/workstreams/browser-host/ROADMAP.md`, `.planning/workstreams/browser-host/STATE.md`, and `.planning/PRODUCT-ROADMAP.md` — executed results and current plan/phase position.

## Decisions Made

- Scope the continuity guidance to an orderly reload at the same origin and browser profile, with the same local content reselected. Browser storage can be cleared or evicted.
- The privacy contract permits the one database created by save lookup, `libfuturo-battery-saves`, while requiring localStorage, sessionStorage, cookies, and caches to remain empty and preserving request/private-payload scans.
- Treat valid selection as ready only after the asynchronous read/restore settles. The previous `last_selection=loaded` observation could occur while the Start control was still disabled.
- Keep CI as the existing single Linux job and make no claim that its presence proves administrative required-check enforcement.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Wait for asynchronous save lookup and restore before starting a valid selection.**
- **Found during:** Task 2, full and focused browser routes.
- **Issue:** `last_selection=loaded` was published before `prepareBatteryRestore()` and `finishRead()` completed, so several scenarios checked or clicked a disabled Start control.
- **Fix:** Make valid-selection completion require `!file_read_pending` across the relevant route paths; preserve sanitized failure diagnostics and assert Start readiness where the route clicks it.
- **Files modified:** `tests/browser/cdp.mjs`, `tests/browser/battery-save-contract.test.mjs`.
- **Verification:** Contract suites passed and the final eight-scenario current-source route passed with existing bounds and one attempt.
- **Committed in:** `f9cf12a`.

**2. [Rule 1 - Bug] Correct the browser-storage allowlist for save lookup.**
- **Found during:** Task 2, focused host-content route.
- **Issue:** The route correctly created the one expected IndexedDB database, while the privacy assertion incorrectly required zero databases.
- **Fix:** Allow exactly `libfuturo-battery-saves`; keep other storage surfaces empty and retain privacy sentinel checks.
- **Files modified:** `tests/browser/cdp.mjs`, `tests/browser/battery-save-contract.test.mjs`.
- **Verification:** The final full route passed its storage and privacy checks.
- **Committed in:** `f9cf12a`.

**3. [Rule 1 - Bug] Synchronize host UI assertions with current save-status copy.**
- **Found during:** Task 2, full browser route.
- **Issue:** The contract expected stale v1.9 text after the UI began reporting that no saved battery data was found and clarified that local content is not uploaded.
- **Fix:** Match assertions to the current consumer copy/status and test the shipped UI state.
- **Files modified:** `tests/browser/battery-save-contract.test.mjs`.
- **Verification:** The final full route passed host-ui.
- **Committed in:** `f9cf12a`.

**Total deviations:** 3 source-backed correctness/contract fixes; no bounds, retries, dependencies, CI rows, or infrastructure were added.

## Issues Encountered

Several early browser attempts failed on harness readiness, an overly strict storage-count assertion, or stale UI text. All reports and their exact diagnoses are preserved in [the browser run history](evidence/05-03-browser-runs.md). The final full route passes. No current-source hosted v2.0 run or branch-protection evidence is available; those are accurately recorded as unverified, not as local failures.

## User Setup Required

None.

## Next Phase Readiness

All three Phase 5 plans are executed. The parent should run the phase-level verification, security audit, and code review, then decide whether to close the phase. No user action is needed for this plan. Current v2.0 hosted Linux acceptance and repository branch-protection enforcement remain unverified.

## Self-Check: PASSED

- The summary, route-history record, validation artifact, and final passing aggregate exist at their declared paths.
- The three Plan 05-03 task commits (`2cd547f`, `e9da15d`, `f9cf12a`) are ancestors of the current plan head.
- The final aggregate has `qualification-pass`; its eight ordered scenarios passed on attempt 1 without retries.
- `git diff --check` passed; the stub scan found only ordinary runtime UI-seam error wording, not placeholder implementations.

---
*Phase: 05-browser-save-qualification-and-guidance*
*Completed: 2026-11-11*

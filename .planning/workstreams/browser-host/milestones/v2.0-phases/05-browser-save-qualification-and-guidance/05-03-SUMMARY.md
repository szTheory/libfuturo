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
        ref: "build/browser-host-worktree/all-20261111T094854Z-77595/browser-qualification.json (source tree 9eaef8ff90f85440687f5417b260b35e6ab8b789; 8/8 scenarios; 15/15 frozen PCM frames)"
        status: pass
    human_judgment: false

duration: "about 40 minutes"
completed: 2026-11-11
status: complete
---

# Phase 5 Plan 03: Browser Save Guidance and Full Route Summary

**The browser guide describes the qualified save identity and limits; the final rebuilt consumer passes all eight pinned Chrome scenarios with exact evidence metadata.**

## Performance

- **Duration:** About 40 minutes from the first retained documentation contract run through the final code commit.
- **Started:** 2026-11-11T07:02:25Z.
- **Completed:** 2026-11-11T07:42:49Z.
- **Tasks:** 2/2 complete.
- **Files changed:** 12 tracked files including evidence, summary, validation, workstream state, and rolling roadmap records.

## Accomplishments

- Updated [the browser host guide](../../../../../docs/browser-host.md) to explain the exact qualified route, reload at the same origin and browser profile, local content reselection, identity, refusal, selected-save deletion, and best-effort/user-clearable storage. It avoids promises about recovery, retention, portability, encryption, or confidentiality.
- Added a Node documentation contract covering accepted claims and unsupported promise classes; it passes 10/10 tests.
- The final wrapper preflight passed all four relevant browser contract files: 274/274 tests, with no failures.
- Ran the full current-source route through `./scripts/check-browser-host-worktree.sh all` after the code, UI, and review follow-ups. The clean snapshot rebuilt and relocated the package and consumer, and all eight scenarios passed on their first attempt.
- Inspected the existing workflow and available hosted Linux evidence. `.github/workflows/browser.yml` retains one `ubuntu-24.04` job invoking `./scripts/check-browser-package.sh`. The latest available hosted run is the older v1.9 result; this current v2.0 source has no hosted run. Branch-protection enforcement remains unverified.
- Corrected qualification metadata so both fixture records describe consumer-build provenance, while scenario evidence separately reports runtime fixture use; the audio report now counts exactly the 15 frames checked against the frozen PCM digest.
- Compared timings with the older v1.9 hosted evidence. The final local/emulated run was 154.33 s overall, with 153.57 s inside Docker and 71.20 s of serial scenarios; the v1.9 hosted run measured 132.68 s overall, 88.42 s inside Docker, and 46.86 s across seven scenarios. Different runners, cache states, and scenario inventories make this comparison unsuitable as a speedup claim. A single run does not establish a recurring bottleneck, so no optimization was introduced.

## Browser Evidence Identity

- Final review-refresh route: `build/browser-host-worktree/all-20261111T094854Z-77595/browser-qualification.json`; source commit `8ac8f7baf1497b554f64101b4d6af80c69127bd3`; tree `9eaef8ff90f85440687f5417b260b35e6ab8b789`; all 8 scenarios pass on attempt 1.

- Aggregate: [final current-source qualification report](../../../../../build/browser-host-worktree/all-20261111T094854Z-77595/browser-qualification.json); detailed failed and passing route history is in [the run record](evidence/05-03-browser-runs.md).
- Snapshot checkout commit: `8ac8f7baf1497b554f64101b4d6af80c69127bd3`; source tree `9eaef8ff90f85440687f5417b260b35e6ab8b789`; snapshot kind `worktree-snapshot`.
- Package: Muhtari v0.11.1/API 8, source `d58f125297c4d63a7a8108112a5eafff6f53a76a`, profile `muhtari-ntsc-v2`, configuration `muhtari-ntsc-battery-diagnostic`; build ID `sha256:7eaad509365cff5b42103ea7338b156e577f6d8ffc38f7410e069f6f8328d607`.
- Save oracle: pinned MIT `tests/diag/battery.a78`, commit `4642ded6d026f456acf798a43efb081b76987018`, 16,512 bytes, SHA-256 `10f5bc279d8147b3348e102ca9f7e4dc496dd31b5099adb2ef64320e987fb4d4`.
- Browser: Chrome for Testing Headless Shell 157.0.8103.50, Linux/amd64, archive SHA-256 `7bf0d41e424efd1d6281c4162993ab9dc5de92fac213c211614905a71c057d0f`; pinned Emscripten SDK 7.0.0 image with digest recorded in the report.
- Final serial inventory: `identity` (7.566 s), `host-tracer` (8.350 s), `host-content` (8.800 s), `host-input` (9.557 s), `host-input-audio` (8.565 s), `host-lifecycle` (9.500 s), `host-saves` (9.665 s), and `host-ui` (9.196 s). All passed on attempt 1. Outer total was 154.33 s, nested Docker was 153.57 s, and serial scenarios took 71.20 s.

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

**4. [Rule 1 - Bug] Separate fixture build provenance from scenario use and reset Stop diagnostics.**
- **Found during:** Phase 05 code review.
- **Issue:** Both fixture records used a generic `loaded_or_read` flag even though the browser separately loads fixture bytes; two per-session C diagnostics also survived destroy.
- **Fix:** Rename both provenance fields to `loaded_by_consumer_build`, retain separate scenario evidence for runtime fixture use, reset both diagnostics in `lfweb_destroy()`, and assert their values before and after Stop.
- **Files modified:** `scripts/check-browser-package.sh`, `tests/browser/cdp.mjs`, `tests/browser/qualification.mjs`, `tests/browser/qualification-fixtures.mjs`, `tests/browser/qualification.test.mjs`, `tests/browser/battery-save-contract.test.mjs`, `tests/browser/host-lifecycle.tdd.test.mjs`, and `tests/web-consumer/consumer.c`.
- **Verification:** 217/217 focused contracts and the final full 8/8 Chrome route passed.

**6. [Rule 1 - Evidence] Count only frames checked by the frozen PCM digest.**
- **Found during:** Phase 04 code review.
- **Issue:** The report marked every produced frame as oracle-verified, including generic media and generated-fixture frames beyond the frozen digest sequence.
- **Fix:** Set the C oracle flag only after a digest match, require it only for the generated fixture's 15 frozen frames, and aggregate exactly 15 expected and verified results. Generic media remains subject to its profile bounds.
- **Files modified:** `tests/web-consumer/consumer.c`, `tests/web-consumer/consumer-host.js`, `tests/browser/cdp.mjs`, `tests/browser/qualification.mjs`, `tests/browser/qualification-fixtures.mjs`, and focused browser contracts.
- **Verification:** Focused suites passed 217/217; the final current-source route reports 15/15 and passes all eight scenarios.

**5. [Rule 1 - Usability] Clarify Stop guidance and consumer surfaces.**
- **Found during:** Phase 05 UI review.
- **Issue:** Stop's discard warning lacked an accessible description; passive status resembled a button; blank playfields lacked a visible boundary.
- **Fix:** Associate Stop with its warning and use system-color borders for status and playfield surfaces. The UI route now checks those semantics and surfaces.
- **Files modified:** `tests/web-consumer/consumer.html`, `tests/browser/cdp.mjs`, `tests/browser/qualification.mjs`, `tests/browser/qualification-fixtures.mjs`, and `tests/browser/battery-save-contract.test.mjs`.
- **Verification:** The Impeccable detector returned no findings; the final full Chrome route passed the UI checks and captured desktop and mobile crops.

**Route and review follow-ups were fixed and verified; no bounds, retries, dependencies, CI rows, or infrastructure were added.

## Issues Encountered

Several early browser attempts failed on harness readiness, an overly strict storage-count assertion, stale UI text, or a test-only race while waiting for a mock IndexedDB hold event. All reports and their diagnoses are preserved in [the browser run history](evidence/05-03-browser-runs.md); the race now waits for its explicit event. The final full route passes. No current-source hosted v2.0 run or branch-protection evidence is available; those are recorded as unverified, not as local failures.

## User Setup Required

None.

## Next Phase Readiness

All three Phase 5 plans and their phase-level security, code, and UI reviews are complete. The automated phase verifier and milestone closeout remain; no maintainer UAT is needed. Current v2.0 hosted Linux acceptance and repository branch-protection enforcement remain unverified.

## Self-Check: PASSED

- The summary, route-history record, validation artifact, and final passing aggregate exist at their declared paths.
- The three Plan 05-03 task commits (`2cd547f`, `e9da15d`, `f9cf12a`) are ancestors of the current plan head.
- The final aggregate `build/browser-host-worktree/all-20261111T094854Z-77595/browser-qualification.json` has `qualification-pass`; its eight ordered scenarios passed on attempt 1 without retries.
- `git diff --check` passed; the stub scan found only ordinary runtime UI-seam error wording, not placeholder implementations.

---
*Phase: 05-browser-save-qualification-and-guidance*
*Completed: 2026-11-11*


## Final current-source route after review fixes

- Command: `./scripts/check-browser-host-worktree.sh all`
- Aggregate: `build/browser-host-worktree/all-20261111T094854Z-77595/browser-qualification.json`
- Snapshot: `build/browser-host-worktree/all-20261111T094854Z-77595/snapshot.txt`
- Aggregate status: `qualification-pass`; 8/8 scenarios passed on attempt 1, with no retries. The wrapper's four contract suites passed 274/274.
- Source commit: `8ac8f7baf1497b554f64101b4d6af80c69127bd3`; source tree: `9eaef8ff90f85440687f5417b260b35e6ab8b789`; snapshot kind: `worktree-snapshot`.
- Package: Muhtari v0.11.1/API 8, profile `muhtari-ntsc-v2`, configuration `muhtari-ntsc-battery-diagnostic`; build ID `sha256:7eaad509365cff5b42103ea7338b156e577f6d8ffc38f7410e069f6f8328d607`.
- Fixture provenance: both generated-fixture and save-fixture metadata state `loaded_by_consumer_build: false`; runtime scenario evidence is tracked separately. The host-saves route confirms fixture reselection.
- Audio evidence: exactly 15 of 15 frozen fixture frames passed the PCM digest. Generic content is checked against profile bounds and is not counted as digest-verified.
- Additional checks: host lifecycle reports `stop_diagnostics_cleared: true`; host UI reports `surface_contract: true`.
- Timings: total 154.326 s; nested Docker 153.567 s; package configure/build/install-relocation 10.442/21.343/7.941 s; relocated consumer configure/build 1.562/5.461 s; browser setup 15.966 s; serial scenarios 71.199 s. Per-scenario times: identity 7.566 s, host-tracer 8.350 s, host-content 8.800 s, host-input 9.557 s, host-input-audio 8.565 s, host-lifecycle 9.500 s, host-saves 9.665 s, host-ui 9.196 s.
- Runner: local Darwin/arm64 with Docker linux/aarch64, running the pinned linux/amd64 container. Hosted v2.0 CI and branch-protection enforcement remain unverified; no CI optimization was justified by this measurement.

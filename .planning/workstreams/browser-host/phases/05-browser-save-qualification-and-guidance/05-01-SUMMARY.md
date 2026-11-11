---
phase: 05-browser-save-qualification-and-guidance
plan: 01
subsystem: testing
tags: [chrome, emscripten, indexeddb, muhtari, browser-qualification]

requires:
  - phase: 04-browser-battery-save-lifecycle
    provides: Host-owned IndexedDB battery save and restore behavior in the public consumer.
provides:
  - Current-source pinned Chrome proof of save, readback, same-origin reload, pre-advance restore, and continuation.
  - Focused and canonical `host-saves` route identity and fixture provenance contracts.
affects: [05-browser-save-qualification-and-guidance]

actuals:
  tokens: 54612
  tasks: 2
  commits: 1
  plan_head_before: 39ccc586296ac78c4ad19265665881fdd12d8822
  plan_head_after: f4cc537d7e22c3ae33197de18b20e977ed6ad0be

tech-stack:
  added: []
  patterns:
    - Exact source and byte identity for a pinned licensed browser diagnostic fixture.
    - Failure-only state diagnostics around restore, trusted input, and bounded oracle waits.

key-files:
  created:
    - .planning/workstreams/browser-host/phases/05-browser-save-qualification-and-guidance/05-01-SUMMARY.md
    - .planning/workstreams/browser-host/phases/05-browser-save-qualification-and-guidance/evidence/05-01-browser-runs.md
  modified:
    - tests/browser/cdp.mjs
    - tests/browser/qualification.mjs
    - tests/browser/qualification-fixtures.mjs
    - tests/browser/qualification.test.mjs
    - tests/browser/battery-save-contract.test.mjs
    - tests/web-consumer/consumer.c
    - tests/web-consumer/consumer-host.js
    - scripts/check-browser-package.sh
    - scripts/check-browser-host-worktree.sh
    - docs/browser-host.md
    - docs/development.md
    - docs/muhtari-profile.md
    - .planning/workstreams/browser-host/ROADMAP.md
    - .planning/workstreams/browser-host/phases/05-browser-save-qualification-and-guidance/05-01-PLAN.md
    - .planning/workstreams/browser-host/phases/05-browser-save-qualification-and-guidance/05-CONTEXT.md
    - .planning/workstreams/browser-host/phases/05-browser-save-qualification-and-guidance/05-RESEARCH.md
    - .planning/workstreams/browser-host/phases/05-browser-save-qualification-and-guidance/05-SOURCE-AUDIT.md
    - .planning/workstreams/browser-host/phases/05-browser-save-qualification-and-guidance/05-VALIDATION.md

key-decisions:
  - "Use the pinned MIT `tests/diag/battery.a78` as the save oracle; the generated project ROM remains dedicated to existing input/audio scenarios."
  - "Apply strict golden PCM checks only to an exact byte match for the generated fixture; use the profile's bounded generic checks for the battery diagnostic."
  - "Require restore at progress zero and a later continuation save revision greater than the first acknowledged revision."

patterns-established:
  - "Seed the loaded media identity and extent before importing a validated stored row."
  - "Require the restored Start control to be enabled and route its trusted click into the handler before waiting for the continuation oracle."

requirements-completed: [VERIFY-03]
coverage:
  - id: D1
    description: "The relocated consumer commits and reads back 1/1 battery media, reloads in the same target and origin, restores before guest advancement, then commits and reads back 2/2 continuation media."
    requirement: VERIFY-03
    verification:
      - kind: e2e
        ref: "build/browser-host-worktree/host-saves-20261111T053846Z-67994/browser-report.json"
        status: pass
    human_judgment: false
  - id: D2
    description: "The focused host-saves selector and canonical ordered route enforce the exact fixture identity and sanitized continuation evidence."
    requirement: VERIFY-03
    verification:
      - kind: unit
        ref: "node --test tests/browser/qualification.test.mjs (155/155)"
        status: pass
      - kind: unit
        ref: "browser build contract batch in compile-route.log (226/226)"
        status: pass
    human_judgment: false

duration: "at least 1h 52m (from the first retained route attempt)"
completed: 2026-11-11
status: complete
---

# Phase 05 Plan 01: Browser Host Save Qualification Summary

**A pinned current-source Chrome scenario proves battery save readback, same-origin reload, restore-before-advance, and an independently acknowledged 2/2 continuation.**

## Performance

- **Duration:** At least 1 hour 52 minutes from the first retained browser attempt; implementation work began earlier.
- **Completed:** 2026-11-11.
- **Tasks:** 2/2 complete.
- **Files modified:** 24 task-scoped tracked and planning evidence files, including this summary; unrelated untracked paths were left untouched.

## Accomplishments

- Added the serial `host-saves` scenario using the actual relocated public consumer and pinned Chrome route. It verifies exact IndexedDB transaction completion and fresh readback at 1/1, reloads the same page target and origin into a new JavaScript realm, reselects the diagnostic, proves the saved 1/1 media at progress zero before advancing, then verifies the 2/2 continuation and its separate readback.
- Staged the pinned Muhtari diagnostic only after checking its manifest row, source revision, MIT license, extent, and SHA-256. Payload bytes and selected-session digest remain inside the browser; aggregate evidence contains only allowlisted booleans, counts, statuses, and fixed provenance.
- Added exact fixture-sensitive PCM policy, route inventory and focused-selector contracts, restore-order mutation coverage, positive-first-revision and strictly-increasing-continuation checks, and failure-only browser diagnostics.

## Verification

- `./scripts/check-browser-host-worktree.sh host-saves` — **PASS**, current source snapshot. The focused run's identity and result are recorded in [the browser run record](evidence/05-01-browser-runs.md) and retained at `build/browser-host-worktree/host-saves-20261111T053846Z-67994/`.
- The successful report binds LibFuturo commit `eac2693bc30cb164e766874e98d6e29780427cef`, source tree `0b0a391a1c25113b4363f3400631669509fcbac9`, package build ID `sha256:e0abfa1cb1bcb1277baca3a5faef97023c5a24882f266531f0ec825a88804860`, and package archive SHA-256 `afab6f371f1c1bf267814e051a77d61b5cceddba19c782cde19fceaaef7ce7cd`.
- Fixture identity: Muhtari `0.11.1`, source revision `d58f125297c4d63a7a8108112a5eafff6f53a76a`; `tests/diag/battery.a78`, source commit `4642ded6d026f456acf798a43efb081b76987018`, `tests/roms/manifest.txt`, MIT, 16,512 bytes, SHA-256 `10f5bc279d8147b3348e102ca9f7e4dc496dd31b5099adb2ef64320e987fb4d4`.
- Browser identity: Chrome for Testing headless shell `157.0.8103.50`, archive SHA-256 `7bf0d41e424efd1d6281c4162993ab9dc5de92fac213c211614905a71c057d0f`; Emscripten SDK image `emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894`, platform `linux/amd64`.
- Report assertions: first save/readback revision **1**; same target/origin and new realm **true**; restored status and full-span 1/1 oracle at progress **0** before advance; continuation 2/2 oracle and readback revision **2**; console, network, and protocol errors **none**.
- `node --test tests/browser/qualification.test.mjs` — **PASS**, 155/155.
- Focused battery-save contract — **PASS**, 22/22. The complete in-container browser contract batch — **PASS**, 226/226.
- The pinned build and relocated consumer compilation passed; `web_package_export` CTest passed 1/1.
- `node --check` for changed browser JavaScript, `bash -n` for both browser route scripts, and `git diff --check` — **PASS**.
- Standard-depth code review found one documentation inconsistency and no code warnings or blockers. The guide and its contract were corrected; `node --test tests/browser/browser-docs-contract.test.mjs` passes 2/2. No open review findings remain.

## Task Commits

Both plan tasks are recorded in plan-level commit `f4cc537d7e22c3ae33197de18b20e977ed6ad0be` (`feat(browser): qualify battery save reload persistence`).

1. **Task 1: Prove save, same-origin reload, and restore in pinned Chrome** — complete; browser run passed.
2. **Task 2: Register the scenario in the focused and canonical browser routes** — complete; qualification contracts passed.

## Files Created/Modified

- `tests/browser/cdp.mjs` — staged pinned fixture, 1/1 save/reload/restore/2/2 journey, and sanitized diagnostics.
- `tests/browser/qualification.mjs`, `qualification-fixtures.mjs`, and `qualification.test.mjs` — serial route registration, exact evidence identity, and mutation rejection.
- `tests/web-consumer/consumer.c` and `consumer-host.js` — exact generated-fixture PCM selection, generic diagnostic bounds, media seeding before restore import, and produced-sample diagnostics.
- `tests/browser/battery-save-contract.test.mjs` — focused fixture policy, restore ordering, trusted Start readiness, and regression coverage.
- `scripts/check-browser-package.sh` and `check-browser-host-worktree.sh` — focused route selector and reproducible dirty-worktree snapshot path.
- `docs/browser-host.md`, `docs/development.md`, and `docs/muhtari-profile.md` — corrected save fixture identity and current qualification guidance.
- `.planning/workstreams/browser-host/ROADMAP.md`, Phase 05 plan/context/research/source-audit, and `05-VALIDATION.md` — current source distinction, accepted oracle path, and passing Plan 05-01 statuses.
- `evidence/05-01-browser-runs.md` — accepted run identity and preserved failure history.

## Decisions Made

- The generated ROM returned by `LibFuturoHost.fixtureBytes()` is the project-authored input/audio fixture, not the battery diagnostic. The save oracle now uses the exact MIT diagnostic staged from the pinned Muhtari source tree.
- Exact first-15-frame PCM expectations apply only when the loaded bytes match the generated fixture byte-for-byte. Other content retains the positive, at-most-801-sample profile bounds.
- Each guest oracle segment remains bounded at 50 seconds, consistent with the pinned diagnostic's 2,400-frame source limit and scheduling margin.
- A 1/1 save revision must be positive; the continuation revision must be strictly greater. Exact media bytes and independent full-span oracle rows establish correctness.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Corrected the battery fixture identity and removed generated-ROM PCM assumptions from the pinned diagnostic path.**
- **Found during:** Task 1, first exact-fixture runs.
- **Issue:** The host helper's generated fixture bytes and sample-count/PCM oracle do not identify Muhtari's battery diagnostic. Applying that oracle made the real diagnostic fail on its first audio frame.
- **Fix:** Stage the exact MIT `tests/diag/battery.a78` by pinned revision and digest; reset an exact-byte generated-fixture discriminator on every load; keep strict generated-fixture golden PCM/count checks and generic bounds for other media.
- **Files modified:** `tests/browser/cdp.mjs`, `tests/web-consumer/consumer.c`, `tests/web-consumer/consumer-host.js`, `tests/browser/battery-save-contract.test.mjs`, source and guidance records.
- **Verification:** Targeted policy contracts passed; final pinned Chrome route passed both oracle segments.

**2. [Rule 1 - Bug] Gated reload polling on consumer readiness.**
- **Found during:** Task 1, reload after the first successful save.
- **Issue:** The readiness poll called `LibFuturoHost.report()` before the new WebAssembly page initialized its exported functions.
- **Fix:** Return a null host report until the existing `data-ready` contract is true and accept the reload only after `host.ready`.
- **Files modified:** `tests/browser/cdp.mjs`, `tests/browser/battery-save-contract.test.mjs`.
- **Verification:** Reload regression passed in the final route.

**3. [Rule 1 - Bug] Seeded loaded media identity before importing the saved row.**
- **Found during:** Task 1, reselected fixture restore.
- **Issue:** On a fresh load, the native media descriptor was reset, so a valid stored row was refused before guest advancement.
- **Fix:** Copy the freshly loaded media before lookup/import, capture its generation baseline, validate the row, then import and verify the restored media.
- **Files modified:** `tests/web-consumer/consumer-host.js`, `tests/browser/battery-save-contract.test.mjs`.
- **Verification:** Restore-order regression passed; final Chrome report proves restored 1/1 at progress zero.

**4. [Rule 1 - Bug] Made the restored continuation Start action observable and viewport-safe.**
- **Found during:** Task 1, first end-to-end continuation attempt.
- **Issue:** The browser report showed `start_attempts=0`, so the trusted click had not reached the handler even though restore had succeeded.
- **Fix:** Capture Start enabled/text/bounds/visibility/focus state, scroll the actual control into view before trusted input, and require handler entry before the unchanged 50-second oracle wait.
- **Files modified:** `tests/browser/cdp.mjs`, `tests/browser/battery-save-contract.test.mjs`.
- **Verification:** Focused contracts and the final 2/2 continuation route passed.

**5. [Rule 2 - Correctness] Tightened revision evidence to the accepted monotonic invariant.**
- **Found during:** Task 2 contract review.
- **Issue:** Requiring exactly one acknowledged first revision was stronger than the actual save contract.
- **Fix:** Require first revision >=1 and continuation revision > the first; reject a non-increasing continuation mutation while retaining exact payload and oracle checks.
- **Files modified:** `tests/browser/qualification.mjs`, `qualification-fixtures.mjs`, `qualification.test.mjs`.
- **Verification:** Mutation suite passed as part of the 155-test qualification run and 226-test in-container contract batch.

**Total deviations:** 5 correctness fixes; no dependency or production interface was added.

## Issues Encountered

Failed runs and their source identities remain preserved in [the run record](evidence/05-01-browser-runs.md), including the wrong-fixture oracle, PCM overconstraint, reload-readiness race, restore-order refusal, and missed trusted click. Each led to a bounded source-based correction. The final run passed without increasing oracle bounds or retry count.

## Deferred Issues

No unresolved issue remains within Plan 05-01. Plans 05-02 and 05-03 remain outside this plan's scope.

## User Setup Required

None.

## Next Phase Readiness

Plan 05-01 is complete and its browser evidence is available. Plan 05-02 is next in the reviewed Phase 05 sequence and is proceeding under the standing autonomous authorization. No user action is needed.

## Self-Check: PASSED

- Summary and browser-run record exist at the declared paths.
- The accepted browser report exists and reports `browser-pass` with save revision 1, restore-before-advance true, and continuation revision 2.
- The two Plan 05-01 validation rows now show the passing route and qualification contract evidence; 05-02/05-03 rows remain pending.
- The committed source and planning artifacts match the recorded Plan 05-01 evidence.

---
*Phase: 05-browser-save-qualification-and-guidance*
*Completed: 2026-11-11*

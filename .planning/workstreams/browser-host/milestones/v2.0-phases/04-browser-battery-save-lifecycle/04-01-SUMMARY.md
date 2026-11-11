---
phase: 04-browser-battery-save-lifecycle
plan: 01
subsystem: browser-host
tags: [emscripten, wasm, cdp, battery-media, qualification]
requires:
  - phase: 03-browser-qualification-and-linux-ci
    provides: Relocated Muhtari API 8 browser consumer and pinned Chrome route
provides:
  - Bounded public media copy/import wrappers for the relocated browser consumer
  - Per-advance media-copy diagnostics and fail-closed lifecycle evidence validation
affects: [04-02, 04-03, browser-host]
actuals:
  tokens: 4575
  tasks: 2
  commits: 2
commits: 2
plan_head_before: 852aa25caedaed892668d2aac49b3001ba0e559b
plan_head_after: c1093446b83bad4d399d11ebf99b65826aed68ce
tech-stack:
  added: []
  patterns:
    - Bounded reusable media copies after successful guest advancement
    - Sanitized browser evidence validates exact extent and copy cadence
key-files:
  created: []
  modified:
    - tests/web-consumer/consumer.c
    - tests/web-consumer/consumer-host.js
    - tests/browser/cdp.mjs
    - tests/browser/qualification.mjs
    - tests/browser/qualification-fixtures.mjs
    - tests/browser/qualification.test.mjs
key-decisions:
  - Keep media bytes and generation values out of persisted route reports; expose only extent, counts, timing, and identity validity.
  - Phase 4 established the bounded public media-copy path; Phase 5 then verified persistence and restore in the real pinned-browser route, completing BROWSER-01.
patterns-established:
  - Compare the known ASCII media identity within bounded HEAPU8 memory instead of depending on an unexported Emscripten runtime helper.
requirements-completed: [BROWSER-01]
coverage:
  - id: D1
    description: The relocated consumer observes a bounded battery media copy after each successful guest advance, and the pinned lifecycle route records sanitized copy cost.
    requirement: BROWSER-01
    verification:
      - kind: e2e
        ref: scripts/check-browser-host-worktree.sh host-lifecycle; source snapshot 072a569981e400b7d3c62f7fc772c80414eedb28
        status: pass
      - kind: unit
        ref: "tests/browser/qualification.test.mjs — 128 qualification tests passed"
        status: pass
      - kind: e2e
        ref: "build/browser-host-worktree/all-20261111T100734Z-30294/qualification/scenarios/host-lifecycle/browser-report.json — final source snapshot verifies bounded copies after successful guest advances"
        status: pass
    human_judgment: false
duration: 5h 22m
completed: 2026-11-11
status: complete
---

# Phase 4 Plan 1: Wire and Measure the Public Media-Copy Path Summary

**The installed browser consumer now observes Muhtari battery media through a bounded public copy after every successful guest advance and records the measured cost in sanitized pinned-Chrome evidence.**

## Performance

- **Duration:** 5h 22m
- **Started:** 2026-11-10T19:40:35Z
- **Completed:** 2026-11-11T01:03:00Z
- **Tasks:** 2
- **Files modified:** 6

## Accomplishments

- Added fixed-capacity C wrappers around `lf_copy_media` and `lf_import_media`, with exact profile identity and extent checks and generation accessors.
- The host synchronously copies media after each successful guest advance using one reusable buffer; it does not wait on browser storage.
- The existing host-lifecycle route validates and reports only copy counts, bytes, elapsed time, exact extent, failure count, and an identity-valid flag.
- Qualification rejects missing or inconsistent copy diagnostics, incorrect extents or byte totals, invalid identities, and negative or non-finite timings.

## Measured Browser Result

The pinned Chrome for Testing Headless Shell 157.0.8103.50 route passed with the exact relocated Muhtari v0.11.1 API 8 package, profile `muhtari-ntsc-v2`, configuration `muhtari-ntsc-battery-diagnostic`, and behavior revision 6. Its lifecycle run recorded 20 successful guest advances and 20 successful copies: 696,320 bytes total at 34,816 bytes per copy, 4.10 ms total copy time, and 1.30 ms maximum single-copy time (0.205 ms average for this run). The scenario took 4.3 seconds. These measurements describe this one generated fixture and pinned browser route.

Source snapshot: `072a569981e400b7d3c62f7fc772c80414eedb28` (`worktree-snapshot`, tree `6ecc7afc4a653aaaae7cf3b4ddb9d00e44efdd48`). Package archive SHA-256: `d147da6be8c4f7d0efb9db239f034a378049085feef541c12367daadb44b0f72`; consumer JavaScript SHA-256: `93d32ee7fb69bab34bc83add41528b2d6918576f1df2910031e8f99c12a83909`; consumer Wasm SHA-256: `68090931fe12f9f7d9b530e3d8e2c4629bae4f55a6b2ec5ce795fb1a2586689b`.

The sanitized passing report and build evidence are preserved under `build/browser-host-worktree/host-lifecycle-20261111T005029Z-78903`. The first failed attempt is also preserved under `build/browser-host-worktree/host-lifecycle-20261111T004517Z-34789`.

## Task Commits

1. **Task 1: Wire and measure the public media-copy path** — `23b0830` (`feat`)
2. **Task 2: Add media-copy evidence mutation controls** — `c109344` (`test`)

## Decisions Made

- The report records whether the exact identity matches but never includes per-session media bytes or generation values.
- The copy path remains synchronous and bounded after guest advancement. IndexedDB work is deferred to the following plans.
- Phase 5's pinned-browser persistence and restore route completes BROWSER-01; this plan owns the bounded public media-copy behavior used by that route.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Read the media identity using the exported bounded Wasm heap**
- **Found during:** Task 1, pinned browser route
- **Issue:** The first browser attempt entered the host's runtime-error pause before reaching 16 frames. Its preserved runtime export list showed that `Module.UTF8ToString` was not exported by this consumer; the first media-copy observation therefore threw.
- **Fix:** Compare the known ASCII identity and its terminating NUL directly inside the bounds of the already-exported `HEAPU8`. Added lifecycle-start diagnostics for future route failures.
- **Files modified:** `tests/web-consumer/consumer-host.js`, `tests/browser/cdp.mjs`
- **Verification:** The single bounded targeted retest passed the full host-lifecycle scenario and emitted valid media-copy measurements.
- **Committed in:** `23b0830`

**2. [Rule 3 - Blocking issue] Use the repository's clean synthetic snapshot route**
- **Found during:** Task 1 verification
- **Issue:** Direct `scripts/check-browser-package.sh --scenario=host-lifecycle` refused the dirty checkout, which contained unrelated pre-existing untracked files and concurrent planning changes.
- **Fix:** Used `scripts/check-browser-host-worktree.sh host-lifecycle`; it generated a clean synthetic snapshot from tracked worktree contents, excluded unrelated untracked files, and preserved the result evidence.
- **Files modified:** None beyond planned source files.
- **Verification:** The wrapper completed the pinned package, relocated-consumer, identity, and lifecycle checks.
- **Committed in:** `23b0830`

**Total deviations:** 2 auto-fixed execution issues. No new dependency, public SDK symbol, browser row, or CI job was added.

## Checks

- `node --check` on all five changed JavaScript files — passed.
- `git diff --check` — passed.
- Node test runner on `tests/browser/qualification.test.mjs` — 128 tests passed.
- Synthetic-snapshot route precompile contract suite — 177 tests passed.
- Web package export and cross-runtime identity CTests — passed; relocated consumer compiled with checkout/build/staging paths absent.
- Pinned `host-lifecycle` Chrome scenario — passed after the identity-read fix; no browser-console, network, protocol, or evidence-validation errors.

## User Setup Required

None.

## Next Phase Readiness

At this plan's completion, the measured copy path was ready for the persistence work in Plans 04-02 and 04-03. Phase 5 later completed the browser persistence acceptance, and Phase 4 now passes goal verification. This paragraph records the original plan handoff; it is no longer a next-step instruction.

---
*Phase: 04-browser-battery-save-lifecycle*
*Completed: 2026-11-11*

## Self-Check: PASSED

- Summary file exists at the planned output path.
- Task commits `23b0830` and `c109344` are ancestors of the current HEAD.
- The measured plan commit count at summary creation is 2 from `plan_head_before` to `plan_head_after`.

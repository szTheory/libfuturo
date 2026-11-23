---
phase: 11-mac-browser-player-and-qualification
plan: "02"
subsystem: browser-player
tags: [muhtari, api7, web-audio, accessibility, css, node-test]
requires:
  - phase: 11-mac-browser-player-and-qualification
    provides: Installed API 7 player shell and generated-fixture browser route
provides:
  - Stop-refusal feedback remains visible when guest teardown fails
  - Responsive local stylesheet is included in built and served player assets
affects: [browser-host, player-qualification]
actuals:
  tokens: 5871.25
  tasks: 2
  commits: 3
  plan_head_before: 9a8cce631ab60e1ddfde09b475bd06b28fbb5296
  plan_head_after: fd2f1db24214cf74f6ecd78ba8d0a881736c7337
tech-stack:
  added: []
  patterns:
    - Keep file retry disabled and preserve fixed refusal feedback unless teardown succeeds
    - Ship CSS through explicit build output and exact loopback asset routes
key-files:
  created:
    - examples/web-player/player.css
    - tests/browser/mac-player-host.test.mjs
    - .planning/workstreams/browser-host/phases/11-mac-browser-player-and-qualification/evidence/11-02-task1-red.tap
    - .planning/workstreams/browser-host/phases/11-mac-browser-player-and-qualification/evidence/11-02-task1-green.tap
  modified:
    - examples/web-player/player.mjs
key-decisions:
  - "A failed destroy keeps its fixed error visible and prevents retry until cleanup succeeds."
patterns-established:
  - "Teardown errors are not cleared by later success-only UI cleanup."
requirements-completed: []
coverage:
  - id: D1
    description: "Failed guest teardown keeps the refusal message visible and blocks a new selection until cleanup succeeds."
    requirement: HOST-13
    verification:
      - kind: unit
        ref: tests/browser/mac-player-host.test.mjs#destroy failure blocks retry instead of claiming cleanup succeeded
        status: pass
    human_judgment: true
    rationale: "The source contract passed; the installed player still needs the independent native Chrome lifecycle route in Plans 11-03/11-04."
  - id: D2
    description: "The player has a responsive, keyboard-visible stylesheet in its explicit build output and loopback asset inventory."
    requirement: ACCESS-01
    verification:
      - kind: unit
        ref: tests/browser/mac-player-build.test.mjs#serves only the named player assets with safe headers and correct wasm MIME
        status: pass
      - kind: unit
        ref: tests/browser/mac-player-build.test.mjs#production CMake contract pins the relocated API 7 player tuple
        status: pass
    human_judgment: true
    rationale: "Actual accessibility-tree, narrow-width and zoom checks are explicitly deferred to Plans 11-03/11-04."
duration: not-recorded
completed: 2026-11-21
status: complete
---

# Phase 11 Plan 02: Mac browser player lifecycle and accessible layout Summary

**Stop refusal now remains visible until teardown succeeds, and the player has an explicit responsive stylesheet in its built and served assets.**

## Performance

- **Duration:** Not recorded in the resumed execution context.
- **Tasks:** 2
- **Files changed by this plan:** 3
- **Task commits:** 3 (measured from the plan ledger; metadata commit is separate)

## Accomplishments

- Added a regression assertion for destroy failure, reproduced the erased error, and changed `stopSession()` to clear file feedback only after successful teardown.
- Added the responsive player stylesheet with visible keyboard focus, native-sized actions, pixel-scaled canvas, and natural single-column layout. The existing CMake output list, loopback route inventory, and build contract test explicitly include the CSS asset.
- Ran the focused host and build contracts after the final source change: all 19 tests passed.

## Task Commits

1. **Task 1 RED: retain stop refusal feedback** - `aa42563` (test)
2. **Task 1 GREEN: preserve stop refusal feedback** - `c86c409` (fix)
3. **Task 2: add responsive player layout** - `fd2f1db` (style)

## Files Created/Modified

- `tests/browser/mac-player-host.test.mjs` - Deterministic host lifecycle and UI contract tests, including failed teardown feedback.
- `examples/web-player/player.mjs` - Preserve the teardown refusal error unless destroy succeeds.
- `examples/web-player/player.css` - Responsive layout, focus, and control styling.
- `examples/web-player/CMakeLists.txt`, `examples/web-player/serve.mjs`, and `tests/browser/mac-player-build.test.mjs` already explicitly include CSS in the built output and named loopback assets; their source assertions passed.

## Decisions Made

- A failed destroy keeps the fixed error visible and prevents retry until cleanup succeeds.
- Browser-level accessibility, 320 CSS-pixel width, 200% zoom, and actual installed-player behavior remain evidence gates for Plans 11-03/11-04.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Preserve error feedback when destroy refuses cleanup**
- **Found during:** Task 1
- **Issue:** `stopSession()` reported that teardown was unsafe, then unconditionally cleared the inline file error.
- **Fix:** Clear file feedback only when destroy succeeds; the failed-destroy regression now asserts that the message remains visible and retry remains blocked.
- **Files modified:** `examples/web-player/player.mjs`, `tests/browser/mac-player-host.test.mjs`
- **Verification:** The focused regression failed before the fix; afterward the host/build contracts passed 19/19.
- **Committed in:** `aa42563` and `c86c409`.

**Total deviations:** 1 auto-fixed bug.
**Impact on plan:** Required to keep user-visible recovery truthful; no scope expansion.

## Issues Encountered

- The shared dirty source snapshot script currently lists the player CSS and host contract test in its explicit new-source allowlist. Its broader diff also contains API 7, Firefox, and other route work, so it was left unstaged and uncommitted under the scoped-commit rule. The parent execution retains that work for the qualification plans.
- The smoke wrapper's five-row versus four-row validator mismatch remains assigned to Plan 11-03; this plan did not alter it.

## Verification Limits

- `node --check examples/web-player/player.mjs` passed.
- `node --test tests/browser/mac-player-host.test.mjs tests/browser/mac-player-build.test.mjs` passed 19/19.
- The TAP red/green output and classifier record are preserved in `evidence/11-02-task1-*`. No actual Chrome accessibility-tree, narrow-width, zoom, or installed-player run is claimed here; those are assigned to later plans.
- No requirement state was advanced: HOST-13 and ACCESS-01 remain pending until the browser evidence gates pass.

## User Setup Required

None.

## Next Phase Readiness

Plan 11-03 can reconcile the smoke validator and run the isolated installed-player checks. Keep the existing temporary Chrome profile and mock keychain safeguards. Local source-test results are distinct from hosted CI, which remains unrun.

---
*Phase: 11-mac-browser-player-and-qualification*
*Completed: 2026-11-21*

## Self-Check: PASSED

Summary file exists; all three measured plan commits are ancestors of the current plan head; the persisted ledger reports 3 commits from `plan_head_before` through `plan_head_after`.

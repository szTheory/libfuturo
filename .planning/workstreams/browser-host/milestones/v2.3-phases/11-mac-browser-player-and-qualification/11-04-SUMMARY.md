---
phase: 11-mac-browser-player-and-qualification
plan: "04"
subsystem: browser-host
tags: [wasm, macos, chrome, accessibility, qualification, documentation]
requires:
  - phase: 11-03
    provides: visible pinned-Chrome qualification harness and isolated source snapshot route
provides:
  - Reproducible API 7 local Mac browser-player guide
  - Final exact-source local API 7 Mac qualification evidence
  - Separate final API 8 Linux/amd64 regression evidence
affects: [browser-host-phase-11-audit, browser-host-maintainers]
actuals:
  tokens: 4314
  tasks: 2
  commits: 2
commits: 2
plan_head_before: 3ae7331c411d756ba0059ae62e031627ecc5533f
plan_head_after: 85f95a3082d8ebe02a21f447023b539e8ecc3a0d
tech-stack:
  added: []
  patterns:
    - Pinned visible Chrome uses mock-keychain mode and temporary HOME/profile isolation.
    - API 7 native Mac and API 8 Linux browser results remain separate evidence rows.
key-files:
  created:
    - docs/browser-player.md
    - tests/browser/mac-player-docs.test.mjs
    - .planning/workstreams/browser-host/phases/11-mac-browser-player-and-qualification/evidence/11-local-qualification.md
  modified:
    - docs/browser-host.md
    - scripts/check-browser-macos-player.sh
    - tests/browser/mac-player.mjs
    - tests/browser/mac-player-build.test.mjs
key-decisions:
  - Keep API 7 Mac player claims and API 8 Linux regression evidence distinct.
  - Keep hosted qualification pending because no authorized exact-source ref/workflow/artifact binding exists.
  - Activate and verify the pinned browser before issuing the real browser-zoom shortcut.
patterns-established:
  - Preserve failed browser-run cleanup metadata before returning a route failure.
requirements-completed: [HOST-12, HOST-13, ACCESS-01, VERIFY-07, VERIFY-08, DOC-05]
coverage:
  - id: D1
    description: The guide explains how to build, serve and use the installed API 7 NTSC reference player, with its local-file/no-save behavior and evidence limits.
    requirement: DOC-05
    verification:
      - kind: unit
        ref: node --test tests/browser/mac-player-docs.test.mjs tests/browser/browser-docs-contract.test.mjs
        status: pass
    human_judgment: false
  - id: D2
    description: The API 7 session handles readiness, supported input, audio gestures, pause/hide/stop and reopen in the final visible native route.
    requirement: HOST-13
    verification:
      - kind: automated_ui
        ref: evidence/11-final-source-mac-player-qualification.json#10-scenarios
        status: pass
    human_judgment: false
  - id: D3
    description: Named controls, visible focus, keyboard escape, 320 CSS-pixel width and actual 200% browser zoom meet the scoped accessibility checks.
    requirement: ACCESS-01
    verification:
      - kind: automated_ui
        ref: evidence/11-final-source-mac-player-qualification.json#accessibility_layout,browser_zoom_200
        status: pass
    human_judgment: false
  - id: D4
    description: One unfiltered pinned visible Chrome route validates the installed API 7 package and Mac player against an isolated temporary browser profile.
    requirement: VERIFY-07
    verification:
      - kind: integration
        ref: evidence/11-final-source-mac-player-qualification.json#source_tree-96ba1b2d
        status: pass
    human_judgment: false
  - id: D5
    description: The independent Linux/amd64 API 8 route passes all eight scenarios and retains its original profile and save oracles.
    requirement: VERIFY-08
    verification:
      - kind: integration
        ref: evidence/11-final-source-api7-api8-canonical-route.json#api8.scenarios
        status: pass
    human_judgment: false
  - id: D6
    description: The installed API 7 local picker path, refusal/retry feedback and generated-fixture start remain qualified and documented without upload or persistent file custody.
    requirement: HOST-12
    verification:
      - kind: automated_ui
        ref: evidence/11-final-source-mac-player-qualification.json#picker_admission_retry,privacy_network_storage
        status: pass
    human_judgment: false
metrics:
  duration: 41min
  completed: 2026-11-21
  commits: 2
  plan_head_before: 3ae7331c411d756ba0059ae62e031627ecc5533f
  plan_head_after: 85f95a3082d8ebe02a21f447023b539e8ecc3a0d
status: complete
---

# Phase 11 Plan 04: Documentation and Final Local Qualification Summary

**A reproducible API 7 Mac browser-player guide with a 10-scenario visible Chrome qualification and a separate eight-scenario API 8 Linux regression.**

## Performance

- **Duration:** About 41 minutes, from the previous plan’s completion checkpoint through the final local route and task commits.
- **Started:** 2026-11-21T13:21:53Z (the recorded prior-plan checkpoint; executor start was not separately persisted).
- **Completed:** 2026-11-21T14:02:43Z.
- **Tasks:** 2.
- **Files modified:** 7 committed task files; the shared source-snapshot wrapper also has a scoped allowlist change in the existing mixed working-tree diff.

## Accomplishments

- Added [the API 7 browser-player guide](../../../../../../docs/browser-player.md) and linked it from the API 8 browser-host guide. The guide documents the build and loopback serve commands, tuple, picker feedback, controls, session behavior, no-save boundary, how to reproduce both distinct routes, and unsupported claims.
- Qualified the exact local API 7 player in visible pinned Chrome for Testing on native macOS arm64. All 10 scenarios passed, including readiness, fixture/oracle, supported controls, pause/hide/reopen, privacy/storage, 320 CSS-pixel layout and real 200% browser zoom.
- Ran the separate `all` route on the same source tree. Its eight existing API 8 Linux/amd64 scenarios passed in order, once each, with attempt one and no retries.
- Recorded exact synthetic source/tree identities, package and browser identities, run IDs, timing, report paths and SHA-256 values in [local qualification evidence](evidence/11-local-qualification.md). The two route trees match; their synthetic commit IDs are distinct because each route materializes its own snapshot.
- Kept hosted status pending because the tested snapshot is not bound to an authorized hosted source ref, workflow and artifact run. No hosted workflow was dispatched.

## Final current-source rerun (2026-11-22)

After the maintainer clarified that the shared Mac has a GUI, the bounded native route was run from the host-capable context. Pinned visible Chrome for Testing qualified the API 7 player with 10/10 scenarios. The separate canonical route passed the API 7 relocated consumer and all eight API 8 scenarios, attempt one. Both reports bind to source tree `96ba1b2d8618c70778843ea40b7f11a321663fe2`; the synthetic commits differ because each wrapper creates its own snapshot. See [final local qualification and preserved evidence](evidence/11-local-qualification.md). The new Mac screenshots include the default state, 320 CSS pixels, and actual 200% zoom; no horizontal overflow was measured. The current report records mock-Keychain configuration only and has no OS-dialog observation field.

## Verification

- Focused browser, docs, evidence, package and profile suite: **375/375 passed**.
- Browser workflow contract tests: **7/7 passed**.
- `node --check`, `bash -n`, `cc -fsyntax-only`, and `git diff --check`: passed for the scoped changes.
- `scripts/check-browser-host-worktree.sh mac-player`: final run **10/10 passed**. Two earlier diagnostic attempts exposed an accessible-name mismatch and a browser-activation timing issue; both were fixed, and the final route was run once after those fixes.
- `scripts/check-browser-host-worktree.sh all`: **8/8 API 8 scenarios passed**, attempt one, no retry.
- Browser isolation used the pinned app with `--use-mock-keychain`, a temporary HOME and browser profile, generated fixtures, loopback HTTP and cleanup. The system keychain was not reset. The exact process/profile/HOME/fixtures/browser extraction cleanup checks passed.

## Task Commits

1. **Task 1: Write and check the local player guide** - `45e1608` (docs).
2. **Task 2: Run final native Mac and separate Linux AMD64 qualification** - `85f95a3` (feat/evidence).

The plan-scoped changes in `scripts/check-browser-host-worktree.sh` were present for the final source snapshots, but that file also contains a large mixed shared-checkout diff. It was not staged wholesale. The guide and test were committed before the final routes, so both were included through the tracked-file path in each source snapshot.

## Decisions Made

- Keep API 7 native Mac evidence and API 8 Linux regression results in separate rows and reports.
- Treat the native Mac route as local evidence only; hosted CI remains pending until exact source/ref/workflow/artifact binding exists.
- Require explicit frontmost confirmation before the real browser zoom shortcut so the route verifies browser zoom rather than merely sending a key to an unfocused app.

## Deviations from Plan

### Auto-fixed Issues

**1. Rule 1 - Corrected the native route’s accessible-name expectation**
- **Found during:** Task 2.
- **Issue:** The route expected `Choose a game`, while the accepted product markup and rendered accessibility tree name the empty picker state `No cartridge selected`.
- **Fix:** Aligned the route assertion to the product’s actual accessible name and added a contract test tying the route names to the markup.
- **Files modified:** `tests/browser/mac-player.mjs`, `tests/browser/mac-player-build.test.mjs`.
- **Verification:** Focused browser suite and final native route passed.
- **Committed in:** `85f95a3`.

**2. Rule 3 - Wait for the pinned browser before sending the zoom shortcut**
- **Found during:** Task 2.
- **Issue:** The first shortcut was issued before the pinned browser was frontmost, so Chrome remained at 100% and the route correctly failed its actual-zoom assertion.
- **Fix:** Explicitly activated the pinned app, bounded the wait while checking the frontmost bundle identity, recorded the target/process observation, and only then sent Cmd+.
- **Files modified:** `tests/browser/mac-player.mjs`.
- **Verification:** Final native route observed 2× browser zoom at a 320 CSS-pixel viewport without horizontal overflow.
- **Committed in:** `85f95a3`.

**3. Rule 1 - Preserve cleanup evidence after a native route failure**
- **Found during:** Task 2.
- **Issue:** Shell `set -e` exited immediately on a failed browser child, before fixture/browser extraction cleanup metadata was written.
- **Fix:** Capture the child status, clean generated fixtures and extraction, preserve cleanup/report evidence, then return the original nonzero status.
- **Files modified:** `scripts/check-browser-macos-player.sh`.
- **Verification:** Script syntax passed; final report records successful cleanup of browser, temporary HOME/profile, fixtures and extracted app.
- **Committed in:** `85f95a3`.

**Total deviations:** 3 auto-fixed issues (2 Rule 1, 1 Rule 3). All were directly required for accurate accessibility, zoom and failure evidence. Scope did not expand.

## Issues and Limits

- The Mac route’s harness does not emit per-scenario durations. Its whole-route time is approximate from preserved report/run timestamps; the API 8 route records scenario timing. Queue time is unavailable and was not estimated.
- Audio context behavior and sample oracles passed, but physical speaker output was not observed.
- Local evidence does not establish hosted CI. Firefox remains stopped after its single v2.2 attempt with zero retries; there was no API 8 one-button substitution. Playstead and the NES release-receipt gate remain unchanged. PAL in the API 7 player, other browsers/platforms, arbitrary titles, public hosting, hardware, speaker output and software release remain out of scope or unqualified.
- The shared checkout contains unrelated dirty files. Only the two task commits above are plan commits; the mixed source-snapshot helper diff was left unstaged for the parent workflow to reconcile.

## User Setup Required

None - the guide uses the repository’s pinned SDK/browser tools and local loopback server.

## Next Phase Readiness

Plan 11-04’s local implementation and required routes are complete. The phase can proceed to the orchestrator’s independent adversarial, code, UI, security and phase-verification reviews. Hosted CI remains a real external evidence gate and should be revisited only after an authorized exact-source/ref/workflow/artifact binding becomes available.

## Current-source follow-up — 2026-11-22

This summary's original route claims refer to the 2026-11-21 attempts and are superseded by the later rerun documented in [current local qualification](evidence/11-local-qualification.md). On the current source tree, the visible native Mac API 7 route passed 10/10 and the separate Linux/amd64 API 8 route passed 8/8 on attempt one. Both snapshots bind to tree `485de25f59024d217b2541d832be2bd2f65f9b43`. Current Mac captures provide initial/default, 320 CSS-pixel, and actual 200% zoom evidence. The run records mock-Keychain mode but does not record whether an OS prompt appeared; it makes no claim about the old screenshot's cause or system-Keychain isolation. Hosted qualification remains pending.

---
*Phase: 11-mac-browser-player-and-qualification*
*Completed: 2026-11-21*

## Self-Check: PASSED

- Summary file exists at the required workstream phase path.
- Both task commits (`45e1608`, `85f95a3`) are ancestors of the current branch HEAD.
- Measured plan commit count is 2 from ledger base `3ae7331c411d756ba0059ae62e031627ecc5533f` to task HEAD `85f95a3082d8ebe02a21f447023b539e8ecc3a0d`.

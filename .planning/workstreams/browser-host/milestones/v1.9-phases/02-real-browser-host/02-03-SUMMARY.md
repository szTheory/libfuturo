---
phase: 02-real-browser-host
plan: 03
subsystem: browser-host
tags: [chromium, lifecycle, cdp, accessibility, wasm]
requires:
  - phase: 02-real-browser-host
    provides: installed Muhtari consumer, local-content route, keyboard/audio host, rational frame scheduling
provides:
  - Generation-safe Stop, pagehide and hidden-page cleanup with explicit resume after restore
  - Accessible browser controls, privacy-safe status states, and automated UI contract checks
affects: [browser-host, phase-03-browser-qualification]
actuals:
  tokens: 19853
  tasks: 2
  commits: 3
plan_head_before: 1f81826f158688120aaad36c0d15b33cad026ac5
plan_head_after: fb7ab0c166675b588cd8d945cec8a961ec976f17
commits: 3
tech-stack:
  added: []
  patterns: [generation-invalidate-before-release, state-derived-native-control-availability, pinned-browser-accessibility-contract]
key-files:
  created:
    - tests/browser/host-lifecycle.tdd.test.mjs
  modified:
    - tests/browser/cdp.mjs
    - tests/web-consumer/consumer-host.js
    - tests/web-consumer/consumer.c
    - tests/web-consumer/consumer.html
    - scripts/check-browser-host-worktree.sh
    - scripts/check-browser-package.sh
    - .planning/workstreams/browser-host/phases/02-real-browser-host/02-03-red-evidence.json
key-decisions:
  - "Keep BFCache restoration unclaimed because the pinned Headless Shell delegate reports it disabled; verify actual minimize/restore visibility independently."
  - "Keep the browser host plain HTML/CSS/JavaScript with no new UI or automation dependency."
patterns-established:
  - "Stop increments the generation and cancels scheduled work before releasing host resources or destroying the public instance."
  - "UI control availability and warning visibility derive from the host session state."
requirements-completed: [HOST-05]
coverage:
  - id: D1
    description: "Actual minimized visibility and pagehide pause guest/audio work, clear input, discard queued audio, and never resume automatically after restoration."
    requirement: HOST-05
    verification:
      - kind: e2e
        ref: "scripts/check-browser-host-worktree.sh host-lifecycle — Chrome for Testing 157.0.8103.50; build/browser-host-worktree/host-lifecycle-20261110T065954Z-84011/browser-report.json"
        status: pass
    human_judgment: false
  - id: D2
    description: "Stop destroys once after generation invalidation, and an invoked stale animation callback makes no later public calls."
    requirement: HOST-05
    verification:
      - kind: e2e
        ref: "scripts/check-browser-host-worktree.sh host-lifecycle — destroy delta 1; all public-call deltas after stale callback 0"
        status: pass
    human_judgment: false
  - id: D3
    description: "The browser consumer presents the approved semantic controls, live status, keyboard focus, responsive pixelated canvas, system color modes, and session-only Stop warning."
    requirement: HOST-05
    verification:
      - kind: automated_ui
        ref: "scripts/check-browser-host-worktree.sh host-ui — Chrome for Testing 157.0.8103.50; build/browser-host-worktree/host-ui-20261110T091201Z-52080/browser-report.json; 320px warning wrapping, beside-Stop desktop layout, 8px spacing, privacy-safe clipped screenshots"
        status: pass
    human_judgment: false
  - id: D4
    description: "Empty, checking, rejected, accepted, running, paused, audio-interrupted, runtime-error, and stopped states use actionable privacy-safe copy and correct controls."
    requirement: HOST-05
    verification:
      - kind: automated_ui
        ref: "scripts/check-browser-host-worktree.sh host-ui — build/browser-host-worktree/host-ui-20261110T091201Z-52080/browser-report.json; empty/oversized/malformed rejection, valid retry, trusted Start/Pause/Resume/Stop, and runtime-error recovery"
        status: pass
    human_judgment: false
duration: 50min
completed: 2026-11-10
status: complete
---

# Phase 2 Plan 3: Lifecycle and accessible UI Summary

**The pinned browser consumer now pauses safely across hidden/pagehide transitions, stops the public instance exactly once, and exposes the approved keyboard-accessible session controls and status states.**

## Performance

- **Duration:** 50 min
- **Started:** 2026-11-10T06:14:55Z (RED evidence creation)
- **Completed:** 2026-11-10T07:04:49Z (Task 2 commit)
- **Tasks:** 2
- **Files modified:** 8
- **Pinned browser stage:** 28–30 seconds of SDK/browser setup; the final lifecycle and UI browser scenarios took 4.4 and 4.8 seconds respectively. Fresh isolated snapshot builds and runtime-package installation make up most local route time.

## Accomplishments

- The controller invalidates its callback generation before cancellation, clears held input, retires queued audio, and destroys the public instance once. A deliberately stale callback ran without any additional public call.
- Actual pinned-browser minimize/restore and pagehide events pause work and clear input/audio. Restoration remains paused until the user explicitly resumes; no hidden-time catch-up occurs.
- The host now includes native Start/Resume, Pause, and Stop controls; exact approved status/error copy; a polite live status region; visible keyboard focus; wrapping 320px layout; pixelated 320×242 canvas; system light/dark/forced-color warning styles; and a visible battery-discard warning while Stop is available.
- Browser automation covers empty, checking, rejected, accepted, running, paused, audio-interrupted, runtime-error, and stopped states, including retry, focus return, and privacy-safe status text.
- A post-review contract correction keeps the Stop warning beside its control when space permits, wraps it without horizontal overflow at 320px, and uses the approved 8px spacing. The final pinned `host-ui` route asserts those dimensions and saves clipped mobile/desktop screenshots that omit the native file-picker filename.
- Task 1’s RED evidence was classified `RED_EVIDENCE_OK`; the target lifecycle test failed at the missing Stop behavior, then passed after implementation. The bounded pagehide observer uses a same-origin loopback-only beacon and records only a sanitized allowlisted report.

## Task Commits

1. **Task 1 RED: browser lifecycle Stop regression check** — `6f4762d` (`test`)
2. **Task 1 GREEN: generation-safe browser Stop and cleanup** — `d9330f2` (`feat`)
3. **Task 2: accessible browser session controls and UI route** — `fb7ab0c` (`feat`)

## Files Created/Modified

- `tests/browser/host-lifecycle.tdd.test.mjs` — RED/GREEN regression entry for exactly-once Stop and stale callbacks.
- `tests/browser/cdp.mjs` — Lifecycle/pagehide evidence collection and fail-closed pinned-browser UI assertions.
- `tests/web-consumer/consumer-host.js` — Pause/Resume/Stop state, file/runtime error handling, audio cleanup and generation guards.
- `tests/web-consumer/consumer.c` — Clear session buffers and sampled state after successful destroy.
- `tests/web-consumer/consumer.html` — Semantic controls, status, empty state, canvas instructions/fallback, and responsive system-color presentation.
- `scripts/check-browser-host-worktree.sh`, `scripts/check-browser-package.sh` — Selectable lifecycle and UI scenario routes.
- `.planning/workstreams/browser-host/phases/02-real-browser-host/02-03-red-evidence.json` — Classified TDD RED evidence.

## Decisions Made

- BFCache restoration remains **unclaimed**. The pinned Headless Shell reports `bfcache_persisted: false`; its reasons include `BackForwardCacheDisabledForDelegate` and `BrowsingInstanceNotSwapped`. The route independently proves ordinary minimize/restore visibility and pagehide cleanup.
- Keep controls and styling dependency-free in the existing plain HTML/CSS/JavaScript consumer.
- The lifecycle runner brings the restored page to the foreground and focuses Resume before issuing a trusted browser action; a background page can otherwise silently miss the intended click.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Test helper false negative] Treat transparent and opaque black canvas backgrounds as blank**
- **Found during:** Task 2 (approved empty-state assertion)
- **Issue:** The initial blank canvas may be transparent or opaque black depending on the browser context; the helper accepted only opaque black.
- **Fix:** `canvasBlank()` accepts a uniform all-black canvas with alpha 0 or 255.
- **Files modified:** `tests/web-consumer/consumer-host.js`
- **Verification:** Both pinned `host-ui` and `host-lifecycle` routes passed.
- **Committed in:** `fb7ab0c`

**2. [Rule 3 - Browser runner state] Re-activate and focus the restored Resume control before the trusted action**
- **Found during:** Task 2 lifecycle regression rerun
- **Issue:** The Headless Shell could report `visible` while the restored target was not the active page, so the runner’s pointer event did not reach Resume.
- **Fix:** The lifecycle route brings the page to front, checks focus, and focuses the Resume control before the trusted pointer action.
- **Files modified:** `tests/browser/cdp.mjs`
- **Verification:** The final pinned lifecycle route observed progress advance only after explicit Resume.
- **Committed in:** `fb7ab0c`

---

**Total deviations:** 2 auto-fixed (1 Rule 1, 1 Rule 3)
**Impact on plan:** Both changes make the planned browser evidence reliable; neither expands product scope.

## Issues Encountered

- A first UI-run attempt exposed a malformed test-side regex; the privacy assertion was changed to literal checks before the passing run.
- A visibility/audio timing guard ignores stale suspended-state notifications while a trusted audio resume is pending. Final lifecycle and UI routes verified the paused/restored and explicit-resume transitions.
- The pinned browser stage reconfigures a fresh snapshot, clones the pinned Muhtari source, and installs browser runtime packages on each route. The cached SDK image and browser archive were reused; no measured CI bottleneck was found and no CI changes were made in this plan.
- The UI audit found two implementation mismatches after the original plan route: the warning wrapped below all controls, and two values missed the approved spacing scale. Both were corrected and verified by the updated final route above; the earlier route remains historical evidence only.

## User Setup Required

None. No external service or local manual setup is required for these checks.

## Next Phase Readiness

All three Phase 2 plans have implementation summaries. This plan did not run phase verification or Phase 3 checks. BFCache remains outside the evidence claim. Continue with the GSD Phase 2 verification workflow before starting Phase 3.

---
*Phase: 02-real-browser-host*
*Completed: 2026-11-10*

## Self-Check: PASSED

- Summary file exists at the planned path.
- Task commits `6f4762d`, `d9330f2`, and `fb7ab0c` are ancestors of HEAD.
- `git diff --check` passed.

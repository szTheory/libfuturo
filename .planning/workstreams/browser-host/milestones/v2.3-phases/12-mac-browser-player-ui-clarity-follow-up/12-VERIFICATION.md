---
phase: 12-mac-browser-player-ui-clarity-follow-up
verified: 2026-11-23T00:30:46Z
status: passed
score: 15/15 must-haves verified
covered_files:
  - .planning/workstreams/browser-host/phases/12-mac-browser-player-ui-clarity-follow-up/12-01-PLAN.md
  - .planning/workstreams/browser-host/phases/12-mac-browser-player-ui-clarity-follow-up/12-01-SUMMARY.md
  - examples/web-player/player.css
  - scripts/check-browser-host-worktree.sh
  - tests/browser/mac-player-build.test.mjs
  - tests/browser/mac-player-host.test.mjs
  - .planning/workstreams/browser-host/phases/12.1-fix-localized-picker-status-at-320-css-pixels/evidence/mac-player-run/mac-player-200-percent.png
  - .planning/workstreams/browser-host/phases/12.1-fix-localized-picker-status-at-320-css-pixels/evidence/mac-player-run/mac-player-320.png
  - .planning/workstreams/browser-host/phases/12.1-fix-localized-picker-status-at-320-css-pixels/evidence/mac-player-run/mac-player-build.json
  - .planning/workstreams/browser-host/phases/12.1-fix-localized-picker-status-at-320-css-pixels/evidence/mac-player-run/mac-player-qualification.json
  - .planning/workstreams/browser-host/phases/12.1-fix-localized-picker-status-at-320-css-pixels/evidence/mac-player-run/snapshot.txt
  - examples/web-player/player.css
  - scripts/check-browser-host-worktree.sh
  - tests/browser/mac-player-build.test.mjs
  - tests/browser/mac-player-host.test.mjs
covered_digest: "v4:sha256:bf5cc4127518305a5331034d84e5f246147211bb697f07f9b83a04312c638385"
behavior_unverified: 0
overrides_applied: 0
decision_coverage:
  honored: 0
  total: 0
  not_honored: []
re_verification:
  previous_status: gaps_found
  previous_score: 14/15
  gaps_closed:
    - "The picker remains understandable at 320 CSS pixels through its readable native button label and fixed page state; clipped browser-owned status is suppressed."
  gaps_remaining: []
  regressions: []
advisory: []
---

# Phase 12: Mac Browser Player UI Clarity Follow-Up — Verification

**Phase Goal:** Make the local API 7 player’s running controls easier to scan, keep the native picker readable at narrow widths, and explain the supported Atari 7800 NTSC `.a78` profile without expanding compatibility claims.
**Verified:** 2026-11-23
**Status:** PASS — 15/15 observable truths verified on the current browser-player source. This is a re-verification after Phase 12.1 closed the sole gap from the original 14/15 report.

The original Phase 12 run correctly showed clipped French browser-owned picker status; that historical result remains documented below. Phase 12.1 now hides that browser-owned text only at narrow widths and keeps the native button label plus fixed page-level selection state readable. The focused regression test, current-source pinned Chrome route, and inspected report-bound captures verify this resolution. The configured full suite still has an unrelated installed macOS app-bundle notice failure. The separate Phase 12 validation record was subsequently refreshed and is now `status: validated` and `nyquist_compliant: true`; this goal verification predates that validation refresh.

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | Running Pause/Resume and Stop actions are grouped; console and audio actions remain separate. | VERIFIED | `index.html:47-76`, `player.css:90-123`; the qualified report has all five `running_actions.hierarchy` checks true and the running crop shows Pause primary, Stop secondary, Reset/Select separate, and audio status separate. |
| 2 | Pause is primary while running; Resume is primary when resumable; Stop remains secondary. | VERIFIED | `player.mjs:97-100`; host state tests and installed-route pause observation pass. |
| 3 | The native picker keeps its accessible name and fixed profile hint in its initial and rebuilt accessible descriptions. | VERIFIED | `index.html:32-42`, `player.mjs:89-92`; the host test checks empty, running, paused, replacement-warning, and cleared descriptions. |
| 4 | At widths up to 360 CSS pixels the selector spacing is compact, nearby copy wraps, and controls retain their minimum sizing. | VERIFIED | `player.css:156-165`; `mac-player-host.test.mjs` checks 4px selector margin, 8px horizontal padding and 44px minimum height. The 320px and actual 200% rendered captures have no horizontal overflow. |
| 5 | Invalid-file retry, Start/Stop, and reopen retain one live session without stale session state. | VERIFIED | Existing host lifecycle tests pass; the installed route's `picker_admission_retry` and `pause_visibility_resume_stop` scenarios pass. |
| 6 | A late file read or interrupted start cannot claim a stale selection or expose/persist file bytes, basename, or path. | VERIFIED | Existing `newer selection owns the guest when an earlier file read completes late` and page-hide start tests pass; the installed `privacy_network_storage` scenario reports zero storage calls/entries and no content names shown. |
| 7 | Repeated Pause/Resume actions retain the current session without duplicate callbacks. | VERIFIED | Existing pause lifecycle tests pass; the installed lifecycle/oracle scenario passes with no stale callbacks or queued work after Stop. |
| 8 | Hide, Stop, and reopen clear held inputs and prevent old frame/audio work from returning. | VERIFIED | Existing host lifecycle tests and the installed `pause_visibility_resume_stop` scenario pass; Stop leaves an empty input set, zero pending work, and closed audio contexts. |
| 9 | Focus and page/session transitions keep game keys focused-only and clear held keys. | VERIFIED | Existing focused-key and transition tests pass; the installed keyboard scenario confirms Tab/Escape and modified shortcuts remain available and focus is visible. |
| 10 | The supported layout works at 320 CSS pixels with no document overflow. | VERIFIED | The qualification report records viewport width 320 and scroll width 320; the native picker button and fixed profile hint are visible in the inspected capture. |
| 11 | Actual browser zoom reaches 200% and preserves the 320 CSS-pixel/no-overflow boundary. | VERIFIED | The `browser_zoom_200` report records DPR 2→4, ratio 2, CSS width 320 and scroll width 320; the actual-zoom capture was inspected. |
| 12 | The running-state screenshot includes the action groups and excludes the full native picker row. | VERIFIED | `mac-player.mjs:301-350`; `mac-player-build.test.mjs` passes the guard/order test. The report records positive geometry checks and `picker_row_excluded: true`; the crop was inspected. |
| 13 | Qualification evidence stays bound to its source/build/consumer/assets; concurrent runs use run-specific output and browser paths. | VERIFIED | The current native report is `qualified` on source revision `1842f3195d2508b355a774c590791adc6872c9f7`, tree `af6ebd4b07c7640c7f90c28cab513d9e38d2b340`; its UI asset digests match the preserved report. `check-browser-macos-player.sh:48-57` assigns each process a timestamp/PID run ID and rejects an existing run directory before writing it. |
| 14 | The run preserves one running crop and three layout images, each bound to the report. | VERIFIED | All four screenshot SHA-256 values in the current `mac-player-qualification.json` match their PNGs; the wrapper allowlist in `check-browser-host-worktree.sh:99-105` retains all four. The final route's cleanup scenario passed. |

| 15 | At 320 CSS pixels, the picker remains understandable through its readable native button label and fixed page state; clipped browser-owned status is suppressed. | VERIFIED | Current-source `mac-player-320.png` was inspected: French “Choisir un fichier” and the fixed “No cartridge selected” state are readable; browser-owned status text is absent by design at this breakpoint. The report binds the image SHA-256 and records a 320px viewport and scroll width. The focused regression test passes; the current pinned Chrome route passed all 10 scenarios. |

**Score:** 15/15 must-haves verified; 0 behavior-unverified.

### Re-verification History

The first Phase 12 verification on 2026-11-22 correctly recorded 14/15 and the clipped French status as failed. Phase 12.1 then changed only the narrow native picker text presentation and added regression coverage. This refresh preserves that original finding as historical evidence and closes it based on the follow-up's current-source route, focused test, inspected screenshots, and integrity checks. It does not rewrite the earlier screenshot or claim the original source passed.

The current route is bound to snapshot revision `4da5c5e0c80f6e68937bd2eb6d7a7fce6c811662`, tree `7a00e620d22ebb7ad680571ef8e6d98cf0ed01c9`, and checkout head `0aa6378f4846598826c712e55cb4ade0b821b5d1`. Its pinned visible Chrome for Testing 158.0.8127.36/mac-arm64 qualification passed 10/10; the copied 320px and actual-200%-zoom PNG hashes match the qualification report. The focused test `node --test --test-name-pattern='profile copy and selected-file emphasis match the UI contract' tests/browser/mac-player-host.test.mjs` passed 1/1 during this refresh.

### Required Artifacts

The GSD artifact check passed **11/11** plan-declared paths. All UI, test, route, and runner artifacts exist and are substantive. The current Mac route report and four preserved screenshots also exist and match their recorded digests.

### Key Link Verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| `player.mjs` | `index.html` | DOM IDs and rebuilt input description | VERIFIED | The update code uses the existing control IDs, adds `file-profile-hint` to `aria-describedby`, and toggles primary classes based on session state; matching HTML elements and state tests exist. |
| `index.html` | `player.css` | linked stylesheet and action/picker classes | VERIFIED | The document links the existing stylesheet; the action groups and file input use the classes styled by the responsive rules. |
| `mac-player.mjs` | live player DOM | DOM queries and geometry guard | VERIFIED | The route measures the live action groups and complete picker row, asserts the crop is below the picker and on-screen, then captures before Pause. |
| `mac-player.mjs` | worktree wrapper | fixed report key/name and preservation allowlist | VERIFIED | The route records the four fixed screenshot names and report digests; wrapper copies them byte-for-byte and its contract test checks the allowlist. |

The generic key-link query returned `0/4` because it looked for direct textual target references across HTML, CSS, and browser-runner boundaries. Manual inspection of the actual selectors, stylesheet link, report handoff, allowlist, and passing focused contract tests verifies all four connections.

### Data-Flow Trace

| Rendered value | Source | Flow | Status |
|---|---|---|---|
| Pause/Resume emphasis | Player session state | `updateControls()` derives the current state and updates button visibility/classes | VERIFIED by state tests and installed route |
| Profile hint | Fixed HTML copy | Native input `aria-describedby` points to the fixed hint on initial load and after updates | VERIFIED by markup and host tests |
| Running crop evidence | Live DOM geometry and CDP screenshot bytes | Route validates the clip, hashes the saved bytes, writes the report key; wrapper copies the fixed file | VERIFIED by contract test, 10/10 route, and digest checks |

## Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|---|---|---|---|
| Session visibility, focused controls, and fixed profile copy | `node --test --test-name-pattern='console actions remain hidden until the guest is running|profile copy and selected-file emphasis match the UI contract|focused keys and console buttons reach one frame, and pause releases work' tests/browser/mac-player-host.test.mjs` | 3 passed, 0 failed/skipped | PASS |
| Running-crop geometry/ordering contract | `node --test --test-name-pattern='running actions are checked and cropped below the full picker row before Pause' tests/browser/mac-player-build.test.mjs` | 1 passed, 0 failed/skipped | PASS |
| Installed API 7 player | `scripts/check-browser-host-worktree.sh mac-player` | 10/10 scenarios passed on source tree `af6ebd4b07c7640c7f90c28cab513d9e38d2b340` | PASS |
| Separate API 8 Linux/Chrome route | `scripts/check-browser-host-worktree.sh all` | 8/8 scenarios passed on source tree `f5a7397a7f7f9f53d178013a2f0ea09d2abc593a` | PASS |
| Phase 12 focused host/build tests | `node --test tests/browser/mac-player-build.test.mjs tests/browser/mac-player-host.test.mjs` | 44/44 passed | PASS |
| Current workflow-contract checks | `node --test tests/browser/workflow-contract.test.mjs` | 13/13 overall; API7/API8 route subset 2/2 | PASS |

## Probe Execution

Not applicable. The phase does not declare or imply a probe script.

## Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|---|---|---|---|---|
| HOST-12 | 12-01 | Preserve local native selection, retry, one-session admission and privacy while clarifying the picker. | SATISFIED | Player description/state tests; installed retry and privacy scenarios pass. |
| HOST-13 | 12-01 | Preserve readiness, truthful audio state, pause/hide/stop/reopen lifecycle. | SATISFIED | Existing lifecycle tests and installed frame/audio/lifecycle scenarios pass. |
| ACCESS-01 | 12-01 and 12.1-01 | Keep named keyboard controls, focus, 320 CSS-pixel width and actual 200% zoom usable. | SATISFIED for this scoped criterion | Keyboard/focus, no-overflow layout, actual browser zoom, and readable localized native-picker presentation pass in current-source evidence. No full WCAG claim. |
| VERIFY-07 | 12-01 | Bind the installed visible Mac route and retained screenshots to the exact source and assets. | SATISFIED | Final route report is qualified 10/10; current UI asset hashes and all four PNG hashes match. |

## Test Quality Audit

| Test File | Linked Req | Disabled | Circular | Assertion Level | Verdict |
|---|---|---:|---:|---|---|
| `mac-player-host.test.mjs` | HOST-12, HOST-13, ACCESS-01 | 0 | 0 | Exact state/copy assertions and multi-step behavior | PASS |
| `mac-player-build.test.mjs` | ACCESS-01, VERIFY-07 | 0 | 0 | Exact capture count/order, crop guards, run identity and preservation assertions | PASS |
| `workflow-contract.test.mjs` | VERIFY-07 regression contract | 0 | 0 | Exact route order/build count/labels | Full test passes 13/13 after reconciling the protected shared-script digest |

No disabled requirement-linked tests or implementation debt markers were found. Tests compare fixed copy and layout against the approved UI contract and use the installed consumer's separate runtime/oracles; no circular expectation generation was found in the inspected linked test paths.

## Anti-Patterns Found

None in the phase implementation and linked tests. The routine `mktemp` patterns are temporary-directory templates, not `TODO`/`FIXME` markers.

## Security and Code Review

The separate [Phase 12 security review](./12-SECURITY.md) is `SECURED` with 3/3 declared threats closed and zero blocking threats. The [code review](./12-REVIEW.md) is clean with no findings. These phase-owned reviews are not implementation inputs to the source/evidence fingerprint above.

## Human Verification Required

No user-run verification is required for the captured checks. The agent inspected the four preserved native Chrome images directly. At 320 CSS pixels, French “Choisir un fichier” and the fixed “No cartridge selected” page state are readable; the clipped browser-owned status text is suppressed by the narrow-width rule. The running crop shows the intended action hierarchy with the entire picker row excluded. The actual 200% capture retains the measured 320 CSS-pixel viewport without overflow. The original clipping is preserved as historical evidence and is resolved in the current UI.

## Known Project-Level Check Limits

- `./scripts/check.sh` was run once after implementation and failed: 89/90 CTest cases passed; `installed_macos_host/product_bundle_boundary` reported a missing required app-bundle notice. This is outside the browser-player files and prevents claiming the configured full-suite gate is green.
- The full workflow-contract test now passes 13/13 after the browser-host expected digest was reconciled to the current protected `scripts/check.sh` state. The API 7/API 8 route subset passes 2/2. The successful API 8 route and native Mac route are separate qualifications on trees `f5a7397a7f7f9f53d178013a2f0ea09d2abc593a` and `af6ebd4b07c7640c7f90c28cab513d9e38d2b340`; they are not reported as a same-tree paired run.
- The separate [Phase 12 validation artifact](12-VALIDATION.md) was refreshed after this goal verification and now reports `status: validated`, `nyquist_compliant: true`, and `wave_0_complete: true`. Phase 12.1's closure validation is also complete. The project-suite failure remains outside this phase's implementation scope.

## Decision Coverage

The GSD decision-coverage query reported: “No trackable decisions in CONTEXT.md.” There are no decision-coverage warnings to carry forward.

## Gaps Summary

The running control groups and supported NTSC `.a78` explanation are present and visually verified. The native Mac route passed 10/10, and the separate API 8 route passed 8/8 on its recorded source tree. Phase 12's former picker-status gap is closed by Phase 12.1 and ACCESS-01 is satisfied for the scoped criterion. Phase 12's current Nyquist validation is compliant. The full configured suite failure and hosted exact-source binding remain separate project-level limits.

### Advisory (New Scope, Unevidenced)

None. No new-scope anti-pattern concern was raised during this re-verification.

---

_Verified: 2026-11-23T00:30:46Z_
_Verifier: gsd-verifier_

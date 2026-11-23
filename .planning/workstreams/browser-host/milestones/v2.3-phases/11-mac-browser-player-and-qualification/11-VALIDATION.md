---
phase: "11"
slug: "mac-browser-player-and-qualification"
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-21"
audited: "2026-11-22"
---

# Phase 11 validation strategy

This map covers all six Phase 11 plans. Repeatable source checks and both browser routes are automated. No user-run UAT is needed for behavior an agent can establish. The Shift+Tab gap identified in this audit is now covered by the successful current-source native route.

## Evidence and limits

- The current-source `scripts/check-browser-host-worktree.sh all` route passed the API 7 installed package/relocated consumer and all eight API 8 scenarios on source tree `96ba1b2d8618c70778843ea40b7f11a321663fe2`. See [the canonical route report](evidence/11-final-source-api7-api8-canonical-route.json).
- The latest native Mac route passed all ten scenarios on source tree `af6ebd4b07c7640c7f90c28cab513d9e38d2b340`, revision `1842f3195d2508b355a774c590791adc6872c9f7`. Its preserved report is `build/browser-host-worktree/mac-player-20261122T211655Z-45963/mac-player-build/evidence/mac-player-qualification.json`; captures are beside it. The keyboard scenario records `shift_tab_unhandled: true`, `shift_tab_target: select-console`, and `forward_tab_unhandled: true`.
- A preceding attempt on the same source tree stopped before Chrome launch because it could not inspect the frontmost process ID. Its report at `build/browser-host-worktree/mac-player-20261122T210649Z-26011/mac-player-build/evidence/mac-player-qualification.json` is `qualification-incomplete` with zero scenarios. The later host-capable run passed and supersedes that incomplete attempt for browser behavior. Its temporary resources were cleaned up.
- The native report records `keychain_mode: mock`, which describes the launch configuration only. It does not establish whether an OS dialog appeared or prove isolation from the system Keychain.
- Hosted exact-source binding, hardware, release, physical speaker output, and the full `scripts/check.sh` gate were not run or claimed. The API 8 route remains separate from the native API 7 route. Existing Firefox, NES, and Playstead stops are unchanged.

## Checks run for this audit

| Check | Observed result | What it establishes |
|---|---|---|
| `node --check tests/browser/mac-player.mjs && node --check tests/browser/mac-player-evidence.mjs` | Passed | The updated native scenario and evidence validator parse. |
| `node --test tests/browser/mac-player-build.test.mjs tests/browser/mac-player-evidence.test.mjs` | 48/48 passed | The route contract includes Shift+Tab and forward-Tab assertions; the strict evidence validator rejects reports missing those outcomes. This does not execute a browser scenario. |
| `node --test tests/browser/workflow-contract.test.mjs` | 13/13 passed | The current workflow-command and canonical-route contracts pass. |
| `scripts/check-browser-host-worktree.sh all` | API 7 package/relocated consumer and API 8 8/8 passed on tree `96ba1b2d8618c70778843ea40b7f11a321663fe2` | The installed package boundary and separate Linux/API 8 regression passed. It does not cover the native Shift+Tab interaction. |
| `scripts/check-browser-host-worktree.sh mac-player` | Initial host attempt stopped before launch; subsequent host-capable run passed 10/10 on tree `af6ebd4b07c7640c7f90c28cab513d9e38d2b340` | The successful report covers the current test harness, including Shift+Tab. The earlier incomplete report remains recorded separately and has zero scenarios. |

The local checks are intentionally ordered from fast syntax/contracts to the slower package/browser route. No Docker image or volume was pruned; the pinned SDK image is reusable project tooling.

## Per-task validation map

| Task | Requirements | Agent-run check and evidence | Observed result | Status |
|---|---|---|---|---|
| 11-01-01 — render a generated A78 frame | HOST-12, HOST-13 | API 7 installed consumer in the current `all` route; native `frame_audio_oracle` scenario in the latest report | API 7 package/consumer passed on tree `96ba1…`; current native report records the expected frame/PCM path on tree `af6ebd…`. | COVERED |
| 11-01-02 — build and serve the installed package | HOST-12, VERIFY-07 | Current `all` API 7 consumer; latest native report and matching build evidence | Package/relocated consumer passed; current player build and visible browser qualification passed. | COVERED |
| 11-02-01 — session controls and restart lifecycle | HOST-12, HOST-13, ACCESS-01 | Focused host tests; current native `pause_visibility_resume_stop` scenario | Focused tests and current native lifecycle scenario passed; no product implementation changed in this audit. | COVERED |
| 11-02-02 — named, reachable controls and responsive layout | HOST-12, ACCESS-01 | Host/build tests; current native accessibility/zoom/keyboard scenarios and retained captures | Current route passed layout and actual 200% zoom; Shift+Tab moved focus to `select-console`, and forward Tab left the playfield. | COVERED |
| 11-03-01 — observe the player journey in pinned visible Chrome | HOST-12, HOST-13, ACCESS-01, VERIFY-07 | Latest native report at `build/browser-host-worktree/mac-player-20261122T211655Z-45963/mac-player-build/evidence/mac-player-qualification.json` | Current test-harness snapshot qualified 10/10 in visible pinned Chrome for Testing on macOS arm64. | COVERED |
| 11-03-02 — strictly validate and preserve qualification evidence | VERIFY-07 | `node --test tests/browser/mac-player-build.test.mjs tests/browser/mac-player-evidence.test.mjs` | 48/48 passed, including the negative control for evidence missing Shift+Tab outcomes. Incomplete current route evidence remains rejected. | COVERED |
| 11-04-01 — document the local API 7 player | DOC-05 | Existing documentation contract suite and Phase 11 Plan 11-04 evidence | Product guides and scope limits are documented and their contracts passed. Hosted execution remains pending. | COVERED |
| 11-04-02 — run native Mac and separate API 8 qualifications | HOST-12, HOST-13, ACCESS-01, VERIFY-07, VERIFY-08, DOC-05 | Current `all` route; latest native report; documentation contracts | API 7 consumer and API 8 8/8 route passed, and the current native report passed 10/10 including Shift+Tab. The two route reports preserve their distinct scopes. | COVERED |
| 11-05-01 — diagnose the saved readiness timeout | HOST-12, VERIFY-07 | Historical bounded Linux readiness diagnostic and its evidence validator; `11-05-readiness-isolation.md` | The historical failure and its earliest supported boundary are preserved; the probe does not establish native Keychain behavior. | COVERED WITH LIMITS |
| 11-05-02 — harden browser preflight and compare installed assets | VERIFY-07 | `mac-player-build.test.mjs`; latest native build/qualification report | Metadata preflight contract passed; current package/player build and native browser qualification passed. | COVERED |
| 11-05-03 — reconcile saved evidence about the native stop | VERIFY-07 | `11-05-readiness-isolation.md`, security note, incomplete attempt, and successful current report | The prelaunch failure and successful rerun are both recorded; OS-dialog attribution and system-Keychain isolation remain unproven. | COVERED WITH LIMITS |
| 11-06-01 — capture empty-state desktop and narrow layouts | ACCESS-01 | `11-06-linux-ui-capture.json`, its validator, and the retained 1200/320 captures | Local Linux/headless captures and width checks are source-bound. They do not establish native macOS rendering or actual 200% zoom. | COVERED WITH LIMITS |
| 11-06-02 — critique rendered evidence and preserve triggers | ACCESS-01, VERIFY-07 | `11-06-linux-ui-review.md`, `11-UI-REVIEW.md`, and `11-VERIFICATION.md` | Review distinguishes Linux rendered evidence from native/zoom/keyboard sign-off; native and hosted limits remain explicit. | COVERED WITH LIMITS |

## Resolved validation gap

**ACCESS-01 — Shift+Tab from the playfield.** The native browser runner sends a real Shift+Tab key event, checks that the event is not prevented and that focus reaches `select-console`, then checks forward Tab leaves the playfield. The current native report records all three outcomes as passing in `keyboard_console_input`. The strict evidence validator requires those observations, and its negative control rejects a report missing them.

The prior incomplete attempt remains recorded as a prelaunch environment failure; it is superseded by the later successful host-capable route on the same source tree. A mock-Keychain flag alone is not proof of Keychain isolation.

## Validation audit 2026-11-22

| Gap | Test type | Test/evidence change | Result |
|---|---|---|---|
| Shift+Tab browser behavior was absent from the native journey | Native browser integration | Added Shift+Tab and forward-Tab behavior assertions to `tests/browser/mac-player.mjs`; strengthened `tests/browser/mac-player-evidence.mjs`; added contract and negative-control coverage in `tests/browser/mac-player-build.test.mjs` and `tests/browser/mac-player-evidence.test.mjs`. | Contract tests passed 48/48; the later native route passed 10/10 and recorded the required focus outcomes. |

**Audit outcome:** 1/1 browser-behavior gaps filled. The current native route and API 7/API 8 routes provide automated coverage for all Phase 11 requirements. No product implementation was changed. No user action is required.

## Validation Audit 2026-11-22

| Metric | Count |
|---|---|
| Gaps found | 1 |
| Resolved | 1 |
| Escalated | 0 |

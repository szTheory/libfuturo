---
phase: "12"
slug: "mac-browser-player-ui-clarity-follow-up"
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-22"
validated: "2026-11-22"
---

# Phase 12 — Validation Strategy

> Per-phase validation contract for the local API 7 browser-player UI clarity follow-up.

**Audit status:** all Phase 12 task requirements have current automated checks and source-bound rendered evidence. The localized picker finding recorded below was resolved by Phase 12.1: narrow layouts hide only the clipped browser-owned status while retaining the readable native button and fixed page-level selection state. The original clipped capture remains historical. The unrelated full `scripts/check.sh` failure remains a separate project-level limit.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Node.js built-in test runner, `node --check`, Bash syntax check, and pinned visible Chrome for Testing route |
| **Config file** | None required for focused browser-host tests |
| **Quick run command** | `bash -n scripts/check-browser-host-worktree.sh scripts/check-browser-package.sh scripts/check-browser-api7-consumer.sh scripts/check-browser-macos-player.sh && node --check examples/web-player/player.mjs && node --check tests/browser/mac-player.mjs && node --test tests/browser/mac-player-host.test.mjs tests/browser/mac-player-build.test.mjs tests/browser/workflow-contract.test.mjs` |
| **Full suite command** | `./scripts/check.sh` |
| **Observed focused runtime** | 0.37 seconds for 58 host/build/workflow-contract tests in this audit |

---

## Sampling Rate

- **After a UI or route implementation change:** Run the focused command above.
- **After the plan wave:** Run `./scripts/check.sh` and the installed Mac player route. The latest exact-source route evidence is reused below; no unchanged long route was rerun for this validation audit.
- **Before phase sign-off:** All scoped requirements have passing focused checks and rendered evidence. The full-suite failure remains a separate project-level limitation.
- **Max feedback latency:** Focused checks completed in under one second in this environment. The visible-browser route is a longer phase gate.

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 12-01-01 | 12-01 | 1 | HOST-12, HOST-13, ACCESS-01 | T-12-01 | Keep native selection/session behavior and fixed accessible copy; never echo a selected path or basename. | unit / DOM | `node --check examples/web-player/player.mjs && node --test tests/browser/mac-player-host.test.mjs` | ✅ existing suite | ✅ pass — included in the current 58/58 host/build/workflow-contract run |
| 12-01-02 | 12-01 | 1 | ACCESS-01, VERIFY-07 | T-12-01 | Keep the running-actions screenshot picker-free and retain source-bound installed Mac evidence. | contract / native browser | `node --test tests/browser/mac-player-build.test.mjs tests/browser/workflow-contract.test.mjs && scripts/check-browser-host-worktree.sh mac-player` | ✅ existing suite and route | ✅ pass — contract tests pass; current-source pinned route is 10/10 in Phase 12.1 evidence |

---

## Wave 0 Requirements

Existing Node tests, pinned Chrome, and installed-player scripts cover the phase’s automated checks. No new test file, dependency, or fixture infrastructure was needed. Native picker text varies by browser and locale; fixed page copy is tested directly, while rendered captures verify the narrow layout and native control presentation.

---

## Agent-Run Visual Inspection (no user UAT)

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| Rendered action hierarchy, localized native-picker state, and profile copy | ACCESS-01 | The native input’s browser-owned status has no stable page DOM text oracle and varies by locale. Agent inspection of report-bound captures verifies the fixed page state and narrow presentation; no user-run check is needed. | Inspect the 320 CSS-pixel and actual 200% zoom captures plus the action-only crop. Confirm the readable selector and fixed page state, no overflow, and the intended action hierarchy. The active crop must exclude the complete picker row and any selected basename/path. |

---

## Executed Checks and Rendered Inspection

- **Focused current-worktree checks:** Bash syntax checks, `node --check` for the player and native route, and `node --test tests/browser/mac-player-host.test.mjs tests/browser/mac-player-build.test.mjs tests/browser/workflow-contract.test.mjs` passed: 58 tests, 0 failed, 0 skipped (0.37 seconds).
- **Current-source installed Mac route:** The successful Phase 12.1 report is `qualified` with 10/10 scenarios and binds to worktree snapshot revision `4da5c5e0c80f6e68937bd2eb6d7a7fce6c811662`, tree `7a00e620d22ebb7ad680571ef8e6d98cf0ed01c9`. This bounded route was reused; it was not rerun during this validation audit. Its 320px and actual-200%-zoom screenshots are retained with Phase 12.1 evidence. The report-bound running-actions and default PNG digests match the retained Phase 11 PNG bytes. All four digests were checked against the qualification report.
- **Rendered inspection:** The 320 CSS-pixel capture shows the French “Choisir un fichier” button and fixed “No cartridge selected” state; the browser-owned status is hidden at this narrow width. The actual 200% capture keeps the copy readable at 320 CSS pixels without horizontal overflow. The action crop shows primary Pause, secondary Stop, separate Reset/Select controls, and distinct audio status; it excludes the picker row. The route report records visible focus and successful cleanup. No user-run UAT is needed.
- **Resolved historical finding:** The original Phase 12 capture showed a clipped localized browser-owned status. Phase 12.1 added the narrow-only suppression and fixed page-level selection state, and its CSS contract plus current-source rendered evidence close that finding. No requirement remains escalated.
- **Configured suite:** `./scripts/check.sh` **failed** during Phase 12 execution: outer result `required=103, failed=2, ctest_exit=8`; CTest passed 89/90. The identified failure was `installed_macos_host`, at `product_bundle_boundary`, due to a missing required installed macOS bundle license notice. This is outside the Phase 12 browser-player UI scope. The full suite was not rerun during this audit and is not claimed green.
- **Workflow contract:** The current workflow-contract suite passes 13/13 while retaining the canonical route identity guard and API 7-before-API 8 order.
- **API 8 scope:** API 8 is a separate Phase 11 regression row. Its preserved local route passed all eight scenarios under [Phase 11 API 7/API 8 evidence](../11-mac-browser-player-and-qualification/evidence/11-current-source-api7-api8-20261122T202927Z-70627/) on source tree `f5a7397a7f7f9f53d178013a2f0ea09d2abc593a`. It is not substituted for Phase 12’s Mac UI evidence.

---

## Validation Sign-Off

- [x] All plan tasks have automated verification commands or Wave 0 dependencies.
- [x] Sampling continuity: no three consecutive tasks lack automated verification.
- [x] Wave 0 covers all automated references; no setup is required.
- [x] No watch-mode flags are used.
- [x] Focused feedback latency is under 30 seconds.
- [x] All acceptance behavior has automated verification or source-bound rendered evidence.
- [x] `nyquist_compliant: true`: the historical localized-status finding is closed by Phase 12.1.

**Sign-off:** validation complete. No user-run UAT is required. The unrelated full-suite failure remains recorded above and does not leave a Phase 12 Nyquist coverage gap.

### Historical Finding (Closed)

| Requirement | Classification | Observed behavior | Resolution |
|-------------|----------------|-------------------|------------|
| ACCESS-01 — localized native-picker presentation at 320 CSS pixels | CLOSED in Phase 12.1 | The original Phase 12 capture showed Chromium truncating the browser-owned French status. | Phase 12.1 suppresses that browser-owned status only at narrow widths while preserving the readable native button and fixed page state. The focused CSS contract, 10/10 current-source route, and inspected screenshot close the finding. |

## Validation Audit 2026-11-23

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |

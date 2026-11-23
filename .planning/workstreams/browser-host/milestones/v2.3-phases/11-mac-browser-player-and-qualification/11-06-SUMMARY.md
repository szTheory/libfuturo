---
phase: 11-mac-browser-player-and-qualification
plan: "06"
subsystem: testing
tags: [api7, linux-headless, chrome, screenshots, ui-review]

# Dependency graph
requires:
  - phase: 11-mac-browser-player-and-qualification
    provides: Current-source API 7 player bundle, pinned network-disabled headless runner, and explicit native Keychain stop.
provides:
  - Digest-bound current-source Linux screenshots at desktop and 320 CSS-pixel viewports.
  - Hardened screenshot/report finalization and PNG validation with fail-closed path and scope checks.
  - Impeccable critique and an honest rendered-evidence record that preserves native, zoom, keyboard, and hosted gaps.
affects: [11-VERIFICATION, browser-host-v2.3, ui-polish]

# Actuals (#2632)
actuals:
  tokens: 12000
  tasks: 2
  commits: 0
plan_head_before: 0aa6378f4846598826c712e55cb4ade0b821b5d1
plan_head_after: 0aa6378f4846598826c712e55cb4ade0b821b5d1

# Tech tracking
tech-stack:
  added: []
  patterns:
    - Keep screenshot evidence tied to the exact installed source/build/assets, pinned Linux headless browser, viewport, and cleanup results.
    - Preserve legacy evidence schema honestly while requiring stronger content-width observations in new schema versions.

key-files:
  created:
    - tests/browser/api7-headless-readiness.test.mjs
    - .planning/workstreams/browser-host/phases/11-mac-browser-player-and-qualification/evidence/11-06-linux-ui-capture.json
    - .planning/workstreams/browser-host/phases/11-mac-browser-player-and-qualification/evidence/11-06-linux-ui-1200x900.png
    - .planning/workstreams/browser-host/phases/11-mac-browser-player-and-qualification/evidence/11-06-linux-ui-320x900.png
    - .planning/workstreams/browser-host/phases/11-mac-browser-player-and-qualification/evidence/11-06-linux-ui-review.md
    - .planning/workstreams/browser-host/phases/11-mac-browser-player-and-qualification/11-06-REVIEW.md
  modified:
    - tests/browser/api7-headless-readiness.mjs
    - .planning/workstreams/browser-host/phases/11-mac-browser-player-and-qualification/11-UI-REVIEW.md
    - .planning/workstreams/browser-host/phases/11-mac-browser-player-and-qualification/11-VERIFICATION.md

key-decisions:
  - "Keep the native Chrome route stopped because the maintainer cannot attribute the system Keychain dialog to a process; never reset the system Keychain."
  - "Treat the one isolated Linux run as local empty-state visual evidence only; do not call it Mac, actual-zoom, keyboard, gameplay, audio, or hosted qualification."
  - "Carry concrete UI-SPEC mismatches forward; do not change product source in this evidence-only plan."

patterns-established:
  - "Use schema v2 for future screenshots that record and validate the narrow content width; retain schema v1 only for existing reports that lack that observation."
  - "Recheck exact evidence-directory identity before reads and screenshot/report publication, and reject incomplete PNG streams rather than trusting dimensions alone."

requirements-completed: []

coverage:
  - id: D1
    description: "One isolated pinned Linux/amd64 headless run produced desktop and narrow empty-player screenshots bound to exact current source, build assets, browser, readiness, and cleanup evidence."
    verification:
      - kind: integration
        ref: "node tests/browser/api7-headless-readiness.mjs --verify-ui-capture .planning/workstreams/browser-host/phases/11-mac-browser-player-and-qualification/evidence/11-06-linux-ui-capture.json"
        status: pass
    human_judgment: false
  - id: D2
    description: "The Impeccable review records current-source visual and contract findings, detector availability, and platform/zoom/keyboard limits."
    verification:
      - kind: other
        ref: ".planning/workstreams/browser-host/phases/11-mac-browser-player-and-qualification/evidence/11-06-linux-ui-review.md"
        status: pass
    human_judgment: false
  - id: D3
    description: "The finalizer, path safety, PNG integrity, unavailable-input reporting, and screenshot-scope contracts fail closed."
    verification:
      - kind: unit
        ref: "node --test tests/browser/api7-headless-readiness.test.mjs"
        status: pass
      - kind: other
        ref: ".planning/workstreams/browser-host/phases/11-mac-browser-player-and-qualification/11-06-REVIEW.md"
        status: pass
    human_judgment: false
  - id: D4
    description: "The phase verification remains truthful: native Mac qualification is unresolved and ACCESS-01 remains partial despite current Linux screenshots."
    verification:
      - kind: other
        ref: ".planning/workstreams/browser-host/phases/11-mac-browser-player-and-qualification/11-VERIFICATION.md"
        status: pass
    human_judgment: false

# Metrics
duration: "not recorded"
completed: 2026-11-21
status: complete
---

# Phase 11 Plan 06: Isolated current-source UI evidence and critique

**Two source-bound Linux screenshots are tied to the pinned headless run, with capture tooling hardened and the Mac, zoom, and keyboard gates explicit at that plan's close.**

**Superseding status (2026-11-22):** The maintainer clarified that the earlier Keychain screenshot was old and the dialog had not appeared for a long time, and that the shared Mac is GUI-capable. The initial shell Crashpad denial was a sandbox boundary; the authorized host-capable run subsequently passed native Mac qualification (10/10) and the separate API 8 route (8/8). Plan 06's Linux screenshots remain historical evidence; current native screenshots and reports are preserved under [final local qualification](evidence/11-local-qualification.md). The report's mock-Keychain field describes configuration only and does not record whether a dialog appeared.

## Performance

- **Duration:** Not recorded.
- **Started:** Not recorded.
- **Completed:** 2026-11-22T01:54:15Z.
- **Tasks:** 2.
- **Files modified:** 9 plan-owned artifacts, including two PNGs, plus this summary.

## Accomplishments

- Captured the empty player at 1200x900 and 320x900 CSS pixels in one network-disabled Linux/amd64 headless Chrome run. The report binds the screenshot hashes to the current source bundle, six served assets, build report, browser archive, readiness observation, and confirmed process/container cleanup. No file was selected and Start was not clicked.
- Recorded the critique against the approved UI-SPEC. The narrow view visibly stacks without obvious clipping, but its legacy scroll-width measurement is only 305px versus `innerWidth` 320px; the run did not record `clientWidth`. The review does not claim strict no-overflow from that measurement.
- Recorded actionable source findings for a 40px control, Shift-modified game keys, two copy mismatches, selected-state accent emphasis, and the monospaced Linux rendering. Product source was not changed in this plan.
- Addressed all adversarial code-review findings: symlinked evidence parents are rejected, finalization binds to the exact failed run, PNG data is structurally validated, bundle setup failure can be recorded as not-run, and schema v2 requires the narrow content-width measurement. The legacy schema v1 capture remains supported and its missing measurement is documented.
- Kept Phase 11 `gaps_found`: Linux screenshots do not qualify native macOS, actual 200% browser zoom, keyboard flow, gameplay/audio, screen-reader behavior, or hosted execution.

## Verification

- `node --check tests/browser/api7-headless-readiness.mjs` — pass.
- `node --check tests/browser/api7-headless-readiness.test.mjs` — pass.
- `node --test tests/browser/api7-headless-readiness.test.mjs` — 11 passed, 0 failed.
- `node tests/browser/api7-headless-readiness.mjs --verify-ui-capture .planning/workstreams/browser-host/phases/11-mac-browser-player-and-qualification/evidence/11-06-linux-ui-capture.json` — pass for the existing local Linux capture.
- Plan artifact checks, `git diff --check`, and independent adversarial code review — pass; the reviewer closed all findings.

## Issues Encountered

The first report publication rejected the screenshot map because object key order differed even though the asset digests matched. The validator was corrected to compare canonical key/value order and the same run's already-captured images were finalized without another browser launch. A later adversarial review found additional finalizer/PNG/schema gaps; these were fixed and covered by the 11 focused tests without repeating the browser run.

The stored screenshots predate the stronger content-width measurement. Keep the captured report immutable as schema v1; future captures use schema v2 and validate `scrollWidth <= clientWidth`.

## User Setup Required

None.

## Next Phase Readiness

Plan 11-06 is complete. **Historical at plan close:** Phase 11 was `gaps_found`; the native route was stopped and actual zoom evidence was outstanding. The final current-source Mac run later passed 10/10, including actual 200% zoom and keyboard journey checks, and API 8 passed 8/8 on the same source tree. Phase verification is the current closeout step; the v2.3 milestone audit follows Phase 11 completion.

---
*Phase: 11-mac-browser-player-and-qualification*  
*Completed: 2026-11-21*

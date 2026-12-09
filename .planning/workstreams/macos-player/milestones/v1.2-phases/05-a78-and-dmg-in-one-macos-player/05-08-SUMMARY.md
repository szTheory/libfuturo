---
phase: 05-a78-and-dmg-in-one-macos-player
plan: "08"
subsystem: macos-host
tags: [AppKit, DMG, binary-boundary, installed-sdk, security]
requires:
  - phase: "05-07"
    provides: [ordered host shutdown, native test runner, installed host lifecycle coverage]
provides:
  - Fixture-free signed player with test metadata and progress instrumentation gated from production.
  - Installed DMG result controls for contradictory completed stop reasons and a mutated zero-work STOP wait.
affects: [macos-player, Phase 5 security re-audit, Phase 5 verification refresh]
actuals:
  tasks: 2
  commits: 0
  # tokens omitted: owned files contained earlier uncommitted Phase 5 edits, so this plan's chars/4 diff was not isolatable.
tech-stack:
  added: []
  patterns:
    - Gate harness-only Objective-C state and assertions at each shared production method.
    - Mutate one real installed SDK result field and assert no native media side effects.
key-files:
  created:
    - .planning/workstreams/macos-player/phases/05-a78-and-dmg-in-one-macos-player/05-08-SUMMARY.md
  modified:
    - src/macos-host/LFHostApplication.m
    - tests/installed-macos-host/check-product-boundary.py
    - tests/installed-macos-host/LFHostTests.m
key-decisions:
  - Keep user feedback, alerts, accessibility notifications, Open behavior, input cleanup, and shutdown in the fixture-free product.
  - Keep the existing headless product boundary and host DMG session targets as the plan's verification boundary.
requirements-completed: [HOST-05, HOST-06, HOST-07, HOST-08, REG-02]
coverage:
  - id: D1
    description: The signed fixture-free player excludes host test state and progress markers while retaining production alerts, accessibility, Open behavior, and shutdown.
    requirement: HOST-05
    verification:
      - kind: integration
        ref: build/macos-player/05-08-product-build-final.log; build/macos-player/05-08-product-boundary-calibration.log; build/macos-player/05-08-product-boundary-final.log
        status: pass
    human_judgment: false
  - id: D2
    description: Rejected and unknown completed DMG results, plus a contradictory zero-work STOP wait, fail without audio scheduling or frame publication.
    requirement: HOST-07
    verification:
      - kind: integration
        ref: build/macos-player/05-08-host-tracer-build-final.log; build/macos-player/05-08-host-dmg-session-final.log
        status: pass
    human_judgment: false
  - id: D3
    description: Existing DMG STOP/wake and A78/DMG production presentation regressions remain passing in the focused installed host session.
    requirement: HOST-06
    verification:
      - kind: integration
        ref: build/macos-player/05-08-host-dmg-session-final.log
        status: pass
    human_judgment: false
  - id: D4
    description: The selected A78 and DMG audio paths and ordered lifecycle regressions remain passing in the focused installed host session.
    requirement: HOST-08
    verification:
      - kind: integration
        ref: build/macos-player/05-08-host-dmg-session-final.log
        status: pass
    human_judgment: false
  - id: D5
    description: Verified A78 controls, pause/resume, mute, reset, open/close, and ordered shutdown regressions remain passing.
    requirement: REG-02
    verification:
      - kind: integration
        ref: build/macos-player/05-08-host-dmg-session-final.log
        status: pass
    human_judgment: false
duration: not isolated
completed: 2026-11-20
status: complete
---

# Phase 05 Plan 08: Signed product boundary and DMG rejection controls

**The signed fixture-free product now retains production host behavior without shipping harness-only metadata, and the installed host rejects three isolated DMG result mutations without publishing audio or video.**

## Accomplishments

- Put test-only properties, accessors, counters, progress output, test Open verification, and test-only state transitions behind `LF_MACOS_HOST_TESTING`. Production feedback, alert presentation, accessibility announcements, Open behavior, input release, and ordered shutdown remain compiled into the product.
- Gated only harness paths inside the shared feedback/announcement helper, `handleSchedulerStart:`, `handlePresentedFrame:`, `updateOpenAction`, `openContent:`, `showOpenPanel`, `completeOpenPanel:`, and `beginOpenContentAtPath:`. Kept the actual notifications, error sheet, picker completion, session opening, and production audio output path intact; test-only verifier methods remain entirely guarded.
- Tightened the product boundary checker with ten independent contamination controls and positive checks for production behavior. Fixed its ARM64 symbol-address pattern to accept hexadecimal addresses.
- Added installed-host cases for rejected and unknown completed stop reasons and a nonzero sampled mask in a genuine zero-work STOP wait. Each verifies its isolated mutation and empty native media effects, with a single destruction and buffer release.

## Verification

| Check | Result |
|---|---|
| Fixture-free signed product build: `cmake --build build/macos-player-product-only --target sign_libfuturo_player --parallel 2` | Passed; `05-08-product-build-final.log` |
| Checker calibration against the rebuilt app | Passed; ten independent mutations rejected; `05-08-product-boundary-calibration.log` |
| Macro-enabled product and installed host build | Passed; `05-08-macro-host-build.log` |
| Focused product boundary: `./scripts/check-macos-player.sh --tests '^product_bundle_boundary$'` | Passed, 1/1; `05-08-product-boundary-final.log` |
| `host_tracer` build | Passed; two existing unused-function warnings in `LFHostTests.m`; `05-08-host-tracer-build-final.log` |
| Focused installed DMG session: `./scripts/check-macos-player.sh --tests '^host_dmg_session$'` | Passed, 1/1 in 0.08 seconds; `05-08-host-dmg-session-final.log` |

The restricted runner aborted before assertions because AudioToolbox could not construct an `AVAudioPlayerNode` (`comp != nullptr`). The same focused target passed with the documented native runner. No broad suite or UI journey was run.

Before rebuilding, the product strings contained `testPanelFlow`, `_testDrainCompletionSeen`, and `announcement: count=%lu text=%@`; the macro-enabled host supplied the positive announcement example. The checker calibration continued to pass all ten isolated controls after the ARM64 address-pattern correction.

## Deviations from Plan

### Auto-fixed issues

1. **Rule 1 — ARM64 boundary checker address pattern.** The product behavior check's 16-character address regex did not accept hexadecimal symbol addresses. Updated the checker pattern without relaxing its contamination threshold or production behavior assertions. Verified by the clean product boundary run.
2. **Rule 1 — test mutation trace markers.** The two new completed-result mutation cases did not record the existing one-shot mutation event, causing their mutation-count assertions to fail on the first native run. Added the trace records and failure diagnostics; the final focused session passed.

The macro guards are planned implementation. The checker correction and mutation event trace were the only discovered deviations. No new trust boundary or production behavior was introduced.

## Remaining Phase 5 Gates

- `05-SECURITY.md` remains `status: open`; the security register still has open findings whose descriptions predate this implementation. Run the Phase 5 security re-audit against the current source and retain its exact closure evidence.
- `05-VERIFICATION.md` remains `status: gaps_found` at 2/6. Refresh the goal-backward verification against the signed product and focused installed test evidence; do not infer the phase is verified from this plan alone.
- No phase state or roadmap files were changed. No commits were made in this shared checkout per parent coordination.

## Self-Check: PASSED

- This summary and all six cited dedicated build/test logs exist.
- Product build, ten-control calibration, focused product boundary test, host tracer build, and focused host DMG session results match the recorded outcomes.
- The security audit and Phase 5 verification refresh remain explicitly open.


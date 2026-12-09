---
phase: a78-and-dmg-in-one-macos-player
plan: "05-06"
subsystem: macos-player
tags: [macos, objective-c, appkit, accessibility, lifecycle, product-boundary]
requires:
  - phase: 05-05
    provides: Profile-aware run-result validation and DMG STOP behavior.
provides:
  - Fixture-free product alert, accessibility announcement, dismissal cleanup, and retry path.
  - Fixture-free close and quit delegates wired to ordered drain and held-input cleanup.
  - Product-binary assertions for compiled implementations and their call sites.
affects: [macos-player, phase-05-verification]
actuals:
  tokens: 44851
  tasks: 2
  commits: 0
  plan_head_before: cef893e39ad5e4c5aa9b09bf37059b12bf1f2883
  plan_head_after: cef893e39ad5e4c5aa9b09bf37059b12bf1f2883
tech-stack:
  added: []
  patterns:
    - Inspect Objective-C method disassembly and required call sites in the fixture-free executable.
    - Keep shared production alert and lifecycle behavior outside test-only guards.
key-files:
  created:
    - .planning/workstreams/macos-player/phases/05-a78-and-dmg-in-one-macos-player/05-06-SUMMARY.md
  modified:
    - src/macos-host/LFHostApplication.m
    - tests/installed-macos-host/check-product-boundary.py
key-decisions:
  - "Keep failed-open feedback reset, alert presentation, accessibility announcement, retry enablement, and focus restore in the production compile path; retain only harness controls and assertions under LF_MACOS_HOST_TESTING."
  - "Keep the real close and quit delegates in the product build and verify their drain and input-cleanup call sites from disassembly."
patterns-established:
  - "Product boundary checks bind behavior to inspected method implementations and calls, rather than selector strings alone."
requirements-completed: [HOST-05, HOST-07, HOST-09, REG-02]
coverage:
  - id: D1
    description: "The fixture-free player presents approved failed-open feedback, announces it, resets feedback state, and restores Open after dismissal."
    requirement: HOST-05
    verification:
      - kind: integration
        ref: "./scripts/check-macos-player.sh --tests '^product_bundle_boundary$'"
        status: pass
      - kind: automated_ui
        ref: "./scripts/check-macos-player.sh --tests '^native_open_retry$'"
        status: pass
    human_judgment: false
  - id: D2
    description: "CGB-only content receives the supported-profile refusal and the profile journey confirms the native retryable sheet."
    requirement: HOST-07
    verification:
      - kind: automated_ui
        ref: "./scripts/check-macos-player.sh --tests '^native_profile_player$'"
        status: pass
      - kind: integration
        ref: "./scripts/check-macos-player.sh --tests '^product_bundle_boundary$'"
        status: pass
    human_judgment: false
  - id: D3
    description: "Window close and app quit defer to the serial session drain and release held input in both supported profiles."
    requirement: HOST-09
    verification:
      - kind: automated_ui
        ref: "./scripts/check-macos-player.sh --tests '^native_lifecycle$'"
        status: pass
      - kind: integration
        ref: "./scripts/check-macos-player.sh --tests '^host_dmg_input$'"
        status: pass
      - kind: integration
        ref: "./scripts/check-macos-player.sh --tests '^product_bundle_boundary$'"
        status: pass
    human_judgment: false
  - id: D4
    description: "The fixture-free binary excludes harness controls while containing the alert, accessibility, drain, and teardown implementations."
    requirement: REG-02
    verification:
      - kind: integration
        ref: "./scripts/check-macos-player.sh --tests '^product_bundle_boundary$'"
        status: pass
    human_judgment: false
duration: "not measured"
completed: 2026-11-20
status: complete
---

# Phase 5 Plan 05-06 Summary

**The fixture-free macOS player now contains its failed-open feedback and retry flow plus ordered close and quit cleanup, with binary checks tied to implementation call sites.**

## Accomplishments

- Narrowed `LF_MACOS_HOST_TESTING` around harness-only behavior so production builds compile the common failed-open state reset, approved alert copy, accessibility announcement, sheet dismissal, Open re-enable, and focus restoration.
- Compiled the production window-close and app-termination delegates with their drain, observer-stop, and frame-clear behavior.
- Extended the fixture-free product checker to inspect method disassembly and require the alert, accessibility, retry, drain, and teardown calls in their implementations. The prior product binary failed the new alert-implementation gate; the rebuilt product passed.
- Fixed the test-only announcement assertion ordering exposed by the first native retry run. Both prior per-error assertions now compare against the one shared production announcement after it is posted.

## Verification

- `cmake --build build/macos-player --target libfuturo_player --parallel 2` — passed; `sign_libfuturo_player` was then run to refresh the app signature.
- `./scripts/check-macos-player.sh --tests '^product_bundle_boundary$'` — passed 1/1 on the rebuilt product.
- Harness targets `installed_macos_host` and `native_smoke_supervisor` built successfully; the `host_dmg_input` target also built.
- `native_open_retry` — passed 1/1 in 13.42s via the documented native route.
- `native_profile_player` — passed 1/1 in 4.79s via the native route.
- `native_lifecycle` — passed 1/1 in 1.14s via the native route.
- `host_dmg_input` — passed 1/1 in 0.30s.
- `git diff --check` for the two owned source files passed. No attributable player process remained after native journeys.

## Deviations and Issues

- The first sandboxed retry attempt could not launch through LaunchServices (`kLSNoExecutableErr`) before assertions. Bundle plist, executable path and mode, and codesign verification were valid; the single exact-target native-route reproduction then launched.
- That first launched retry run found a real harness assertion-order regression: the shared announcement was posted after the test comparison. The assertions were moved after the common announcement call, and the exact retry journey then passed. No error expectation was relaxed.
- The requested native journeys were run sequentially. The prior full-screen evidence was reused as directed; no broad phase suite, external CI, or repeated journey was run.
- No source or plan commit was created because the parent executor specified that `.git` is read-only and prohibited staging/committing in this shared worktree. The source edits and summary are saved in the workspace; `HEAD` remains `cef893e39ad5e4c5aa9b09bf37059b12bf1f2883`.

## Next Phase Readiness

The planned production alert, retry, close/quit, and held-input checks pass. The parent executor can proceed with Phase 5 verification and closure using the recorded evidence. No user action is needed for these checks.

## Self-Check: PASSED

- This summary and both owned source files exist.
- All listed focused product and native checks passed after the final source change.
- No commit hashes are claimed; the unchanged `HEAD` and no-commit constraint are recorded above.

---
*Phase: a78-and-dmg-in-one-macos-player*
*Completed: 2026-11-20*

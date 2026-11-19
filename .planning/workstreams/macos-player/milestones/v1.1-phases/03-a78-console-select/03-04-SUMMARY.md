---
phase: 03-a78-console-select
plan: "04"
subsystem: ui
tags: [A78, Muhtari, API-7, Select, macOS, AppKit]
requires:
  - phase: 03-01
    provides: Exact pinned-core generated-guest Select timing gate
  - phase: 03-02
    provides: API 7 NTSC Select public input and relocated consumer proof
  - phase: 03-03
    provides: API 8 NTSC/PAL refusal and SDK contract checks
provides:
  - Session-owned Select pulse tied to successful guest progress
  - Native Game > Select action for a ready supported NTSC session
  - Documented player behavior and fixture evidence limits
affects: [HOST-03, HOST-04, VERIFY-03, DOC-02, REG-01]
actuals:
  tokens: 24000
  tasks: 3
  commits: 2
tech-stack:
  added: []
  patterns:
    - Pending one-shot input is owned and synchronized by the serialized session.
    - Native AppKit menu tests dispatch the real target/action and observe completed guest advances.
key-files:
  created: []
  modified:
    - src/macos-host/LFHost.h
    - src/macos-host/LFHostSession.m
    - src/macos-host/LFHostApplication.m
    - tests/installed-macos-host/LFHostSessionTesting.h
    - tests/installed-macos-host/LFHostInputTests.m
    - tests/installed-macos-host/LFHostTests.m
    - tests/installed-macos-host/run-native-open-retry.sh
    - tests/installed-macos-host/check-product-boundary.py
    - tests/installed-consumer/muhtari_session.c
    - tests/installed-consumer/muhtari_save.c
    - tests/installed-consumer/relocate-consumer.sh
    - cmake/CheckMacOSHostEvidence.cmake
    - cmake/ValidateRequiredResults.cmake
    - scripts/check-macos-player.sh
    - scripts/check.sh
    - docs/native-macos-host.md
key-decisions:
  - Keep Select as a single pending pulse; consume it only after one successful guest advance and clear it on terminal stop or session replacement.
  - Expose the native menu item only for a ready, advancing API 7 NTSC session; AppKit owns its presentation and disabled state.
patterns-established:
  - Assert one-shot host input at the serialized sampling boundary and strip it from held keyboard state.
  - Test native menu actions through the real AppKit target/action path and installed public package.
requirements-completed: [HOST-03, HOST-04, VERIFY-03, DOC-02, REG-01]
coverage:
  - id: session-select-pulse
    description: The session coalesces Select requests, preserves a pending pulse across non-progress work, consumes it after successful progress, and clears it on stop or replacement.
    requirement: HOST-04
    verification:
      - kind: integration
        ref: "./scripts/check-macos-player.sh --tests '^(host_input|host_input_session|host_timing)$'"
        status: pass
    human_judgment: false
  - id: native-game-menu
    description: The actual AppKit Game menu invokes Select for an eligible session, disables it when unavailable or paused, and does not expose it in PAL.
    requirement: HOST-03
    verification:
      - kind: integration
        ref: "./scripts/check-macos-player.sh --tests '^native_open_retry$'"
        status: pass
      - kind: integration
        ref: "./scripts/check-macos-player-pal.sh --tests '^host_pal_view$'"
        status: pass
    human_judgment: false
  - id: player-guidance
    description: Player documentation describes Game > Select, its supported profile and its generated-fixture evidence limits.
    requirement: DOC-02
    verification:
      - kind: unit
        ref: "./scripts/check-macos-player.sh --docs"
        status: pass
    human_judgment: false
  - id: installed-and-canonical-evidence
    description: The final installed public consumer observes the generated guest's high/low/high Select sequence and the canonical local suite passes.
    requirement: VERIFY-03
    verification:
      - kind: integration
        ref: "sh tests/installed-consumer/relocate-consumer.sh --muhtari-session"
        status: pass
      - kind: integration
        ref: "./scripts/check.sh (90/90 CTests; 103/103 required results)"
        status: pass
    human_judgment: false
duration: "continued across session context; wall time not captured"
completed: 2026-11-19
status: complete
---

# Phase 03 Plan 04: Native Select Pulse Summary

**The macOS Game menu now sends a one-advance Select pulse through the serialized host session, with automated NTSC behavior and PAL absence checks.**

## Accomplishments

- Added synchronized session-owned pending Select state. Held keyboard publication cannot synthesize Select; repeated requests coalesce, non-progress and recoverable failures preserve the pulse, and a successful guest advance consumes it once.
- Added Game > Select to the native AppKit menu with an accessible title and no shortcut. Readiness and pause are checked both during menu validation and at dispatch; the PAL menu omits the action.
- Extended installed host input and native retry checks to exercise generated guest output and the real AppKit action. Updated player guidance and the documentation assertions to state profile availability and evidence limits.
- Corrected supporting installed-consumer and CTest evidence plumbing exposed by the full host route, including expected input masks, result markers, test ordering, and fake audio capacity.
- The code review's redundant oracle guard was removed. A clean standard re-review followed.

## Checks

- Strict Objective-C syntax preflights for the session/input tests and AppKit host sources — passed.
- `./scripts/check-macos-player.sh --build` — passed; installed the fixture-free product app.
- `./scripts/check-macos-player.sh --tests '^(host_input|host_input_session|host_timing)$'` — passed.
- `./scripts/check-macos-player.sh --tests '^native_open_retry$'` — passed through the actual native menu action and guest advance markers.
- `ctest --test-dir build/check --output-on-failure --verbose -R '^installed_macos_host$'` — passed with the exact host evidence marker.
- `./scripts/check-macos-player.sh --docs` — passed.
- `./scripts/check-macos-player-pal.sh --configure`, `--tests '^host_pal_view$'`, and `--tests '^host_pal_session$'` — passed.
- `sh tests/installed-consumer/relocate-consumer.sh --save-restart` and, after the review cleanup, `sh tests/installed-consumer/relocate-consumer.sh --muhtari-session` — passed.
- Final `./scripts/check.sh` after the last source edit — passed: 90/90 CTests and 103/103 required-result checks, plus the scripted save/restart and fresh-process snapshot consumer routes.
- Standard review of 20 scoped files — clean; the one redundant guard found in the first pass was removed and re-reviewed.

The installed consumer route requires the authorized out-of-sandbox execution context because its isolation test cannot prove checkout/build denial from inside the workspace sandbox. No app process remained after the native retry route.

## Decisions and Deviations

- Select remains a single coalesced pulse rather than a queued count because the contract is one action on one successful guest advance.
- Updated test harness assumptions only where the selected profile's real input mask, sample capacity, and CTest/report inventory required it. No product dependency or profile scope was broadened.
- No per-task source commit was made because the shared worktree contains unrelated project work. The separate review report was committed as `9a32e42`.

## Task Commits

No per-task source commits were made because the relevant shared source files also contain unrelated workstream edits. The planning summary is committed separately; review and audit reports have their own documentation commits.

## Limits

Evidence covers the selected pinned Muhtari API 7 NTSC profile and project-authored generated fixture. It does not qualify retail titles, physical controllers, other platforms, hosted CI, or release signing/notarization. The separate A78 v1.0 release gates remain pending; no release or tag was created.

## Next Phase Readiness

All four Phase 3 plans and the goal-backward verification passed. The v1.1 milestone audit remains.

## Self-Check: PASSED

- All listed modified files exist. Each plan acceptance criterion is represented by a passing focused, installed-consumer, native-menu, PAL, documentation, or canonical check above.
- The plan-level verification commands passed; the final canonical suite was rerun after the last source change.
- Source changes remain in the shared worktree because relevant files also contain unrelated edits. This summary is committed as planning evidence without staging those source files.

---
*Phase: 03-a78-console-select*
*Completed: 2026-11-19*

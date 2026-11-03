---
phase: 07-silent-interactive-host
plan: "03"
subsystem: native-host
tags: [appkit, objective-c, input, muhtari, ctest]

requires:
  - phase: 07-silent-interactive-host
    provides: Relocated native host, common content reader, and retry path from 07-01/02
provides:
  - Fixed two-port AppKit key responder with focus-loss release and accessible mapping help
  - Thread-safe latest-mask publication sampled immediately before each installed-core advance
  - Native-event and real Muhtari input/raw-frame checks under a deterministic owner-queue barrier
affects: [07-04, installed-macos-host]

actuals:
  tokens: 12598
  tasks: 2
  commits: 6

tech-stack:
  added: []
  patterns: [physical-keycode responder mapping, synchronized latest-input sampling, real-core frame oracle under queue barrier]

key-files:
  created:
    - tests/installed-macos-host/LFInputState.h
    - tests/installed-macos-host/LFInputState.m
    - tests/installed-macos-host/LFInputTests.m
    - tests/installed-macos-host/LFHostInputTests.m
    - .planning/phases/07-silent-interactive-host/07-03-null-event-red-evidence.json
  modified:
    - tests/installed-macos-host/LFHost.h
    - tests/installed-macos-host/LFHostSession.m
    - tests/installed-macos-host/LFHostTests.m
    - tests/installed-macos-host/main.m
    - tests/installed-macos-host/CMakeLists.txt

key-decisions:
  - "Use physical US keyboard positions for W/A/S/D/F and show that choice in accessible host help."
  - "Handle mapped native key events without forwarding them to NSResponder's default key handling, preventing the reported system-style key beeps."
  - "Publish button state synchronously under a lock and sample it on the serialized owner immediately before lf_set_input and one lf_advance."

patterns-established:
  - "Main-thread AppKit responder updates publish immutable logical masks to the session; the owner samples the newest value at advance start."
  - "A deterministic queue barrier checks cross-thread input changes against an independent installed-core raw-image oracle while the main run loop remains responsive."

requirements-completed: [HOST-04, HOST-06]

coverage:
  - id: D1
    description: All ten selected keyboard controls map through the native responder, repeated and opposing transitions retain independent bits, nil and unknown events leave state unchanged, and each focus-loss path releases held controls.
    requirement: HOST-04
    verification:
      - kind: unit
        ref: "host_input in build/check/host-debug-build: 6 TAP assertions; ten mappings, repeat/interleave/opposing/unknown/nil cases, and first-responder/window/app focus loss"
        status: pass
      - kind: integration
        ref: "./scripts/check.sh: relocated installed_macos_host passed; 30/30 top-level CTests and 34/34 required results"
        status: pass
    human_judgment: false
  - id: D2
    description: The visible and accessible legend explains both ports, the physical-key choice, and advance-start sampling, including that a tap shorter than a frame can be missed.
    requirement: HOST-04
    verification:
      - kind: automated_ui
        ref: "tests/installed-macos-host/main.m accessibility help and visible port labels; installed native-window smoke in ./scripts/check.sh"
        status: pass
    human_judgment: false
  - id: D3
    description: A changed native mask and focus-loss release made while the guest owner is blocked affect the next real Muhtari input call; all ten controls and release/both-fire/mixed/held/later-change results match independent raw-frame expectations, with PCM storage valid and AppKit sentinels running during the barriers.
    requirement: HOST-06
    verification:
      - kind: integration
        ref: "host_input_session in build/check/host-debug-build: samples=16 native=10 release/both/mixed/held/later-change/focus-loss/call-order pass, main-sentinel=2, PCM storage valid"
        status: pass
      - kind: e2e
        ref: "./scripts/check.sh after final source commit 5a7d852: 30/30 CTests and 34/34 required rows; installed_macos_host passed"
        status: pass
    human_judgment: false

assumptions:
  - requirement_id: HOST-04
    category: adjacency
    status: unresolved
    flagged: true
    statement: "Spec-less key-transition probe remains an implementation assumption; finite tests cover repeated and opposing controls without claiming a broader event-order contract."
  - requirement_id: HOST-04
    category: empty
    status: unresolved
    flagged: true
    statement: "Spec-less empty/single/null input probe remains flagged; tests cover released startup, one supported key, unknown events, and nil NSEvent no-mutation."
  - requirement_id: HOST-04
    category: ordering
    status: unresolved
    flagged: true
    statement: "Spec-less equal-time ordering remains flagged; tests establish main-thread event processing and latest-mask sampling at the owner boundary for the selected sequence."

duration: 28 min
completed: 2026-11-03
status: complete
---

# Phase 7 Plan 03: Native Keyboard Input Summary

**Both joystick ports now use silent native key handling, with focus-safe release and advance-start sampling verified against installed Muhtari output.**

## Performance

- **Duration:** 28 min
- **Started:** 2026-11-03T00:48:34-05:00
- **Completed:** 2026-11-03T01:16:54-05:00
- **Tasks:** 2
- **Files modified:** 9

## Accomplishments

- Mapped arrows and Space to port 0 and the physical W/A/S/D/F positions to port 1; mapped controls are consumed by the game view instead of reaching the system's default key handling.
- Cleared all held bits on first-responder loss, window-key loss, and app deactivation. Accessible help explains the physical-key choice and frame-start sampling behavior.
- Verified every mapping and transition in native responder tests, including nil/unknown events, then verified delayed changes and focus release against the real installed core's independent raw-image oracle while the main event loop stayed responsive.

## Task Commits

1. **Task 1: native responder controls** — `702e751` (test), `d1ac7b7` (implementation).
2. **Task 2: latest-mask sampling at the installed advance boundary** — `9777aa9` (red evidence and test harness), `da0ad58` (implementation).
3. **Nil-event regression found during plan verification** — `5fe6cc3` (test), `5a7d852` (fix).

## Files Created/Modified

- `tests/installed-macos-host/LFInputState.m` — fixed physical key map, event consumption, nil-event guard, and focus-loss clearing.
- `tests/installed-macos-host/LFHostSession.m` — synchronized latest-mask sampling immediately before the public input/advance call pair.
- `tests/installed-macos-host/LFInputTests.m` and `LFHostInputTests.m` — native responder cases plus the installed real-core barrier/oracle sequence.
- `tests/installed-macos-host/main.m` — focus wiring and accessible mapping/sampling help.
- `.planning/phases/07-silent-interactive-host/07-03-null-event-red-evidence.json` — verified failing assertion for the nil-event regression.

## Decisions Made

- W/A/S/D/F use physical US keyboard positions; the user-facing help states that explicitly.
- The responder consumes mapped keys without calling the superclass, which prevents mapped presses from falling through to the macOS beep behavior reported by the maintainer.
- Key state is sampled at the start of an advance; taps shorter than one frame may be missed, and no finer-time queue was added.

## Deviations from Plan

Found and fixed a nil-event edge case while evaluating the plan's null-input probe: Objective-C nil property access returned key code 0 (A), which could spuriously set a joystick bit. Added a failing assertion, verified RED evidence, then added the null guard and confirmed GREEN.

**Total deviations:** 1 correctness fix within the planned input scope.

## Verification

- `host_input` passed all six TAP assertions, including all ten mappings, repeat/interleaved/opposing transitions, unknown/nil events, and three focus-loss paths.
- `host_input_session` passed the 16-frame real-core sequence: ten controls, release, both-fire, mixed and held masks, a later change, delayed focus loss, setter/advance ordering, main-thread sentinels, and valid PCM scratch.
- Final `./scripts/check.sh` passed all 30 top-level CTests and all 34 required result rows on the selected local macOS arm64 profile. The relocated installed native host passed.

## Issues Encountered

- The first canonical pass preceded the nil-event fix, so it was rerun after the final source commit; the rerun passed.
- Plan-provided spec-less input probes remain flagged in the plan. The recorded tests establish the proposed finite behaviors but do not turn them into broader API guarantees.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

The keyboard path and the reported mapped-key beeps are addressed. The black canvas still needs independent palette/surface pixel verification in 07-05. Proceed to 07-04 for cadence and ordered shutdown coverage.

---
*Phase: 07-silent-interactive-host*
*Completed: 2026-11-03*

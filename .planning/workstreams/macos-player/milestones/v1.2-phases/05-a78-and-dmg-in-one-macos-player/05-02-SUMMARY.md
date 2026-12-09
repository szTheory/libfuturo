---
phase: 05-a78-and-dmg-in-one-macos-player
plan: "02"
subsystem: testing
tags: [macos, installed-sdk, gabbaboy, dmg, a78, keyboard, display]

# Dependency graph
requires:
  - phase: 04-gabbaboy-dmg-consumer-qualification
    provides: Qualified selected GabbaBoy DMG profile and generated installed-consumer fixture route.
  - phase: 05-a78-and-dmg-in-one-macos-player
    provides: Installed profile-aware session owner from Plan 05-01.
provides:
  - Profile-selected A78/DMG RGBA conversion with a literal four-shade DMG palette and validated 160×144 frames.
  - Fixed DMG keyboard map with independent held-key state and profile-specific input masks.
  - Installed guest-visible evidence for all eight DMG controls, held input, releases, focus loss, and observer shutdown.
affects: [05-03, 05-04, phase-6-local-dmg-battery-saves]

# Actuals (#2632)
actuals:
  tokens: 1070
  tasks: 2
  commits: 0

# Tech tracking
tech-stack:
  added: []
  patterns: [session-selected indexed display palette, profile-specific AppKit key tracking, guest-visible input timing]

key-files:
  created: []
  modified:
    - src/macos-host/LFDisplayAdapter.h
    - src/macos-host/LFDisplayAdapter.m
    - src/macos-host/LFHostSession.m
    - src/macos-host/LFInputState.h
    - src/macos-host/LFInputState.m
    - tests/installed-macos-host/CMakeLists.txt
    - tests/installed-macos-host/LFDisplayTests.m
    - tests/installed-macos-host/LFInputTests.m
    - tests/installed-macos-host/LFHostInputTests.m

key-decisions:
  - "Use #E0F8D0, #88C070, #346856, and #081820 for DMG indices 0–3; keep the existing A78 conversion as the default route."
  - "Use arrows for directions, Z/X for A/B, Return for Start, and either Shift key for Select; track both Shift keys independently."
  - "Compare guest-rendered controls after three guest frames, matching the generated installed-consumer diagnostic while checking the sampled input on every frame."

patterns-established:
  - "Choose presentation palette from the immutable validated session profile and reject invalid DMG indices before publishing a frame."
  - "Route key-down, key-up, repeat, modifier changes, and focus clearing through one profile-aware input state."

requirements-completed: [HOST-06, HOST-07, REG-02]

coverage:
  - id: D1
    description: "Installed DMG frames use the four literal shades at 160×144 with aspect-preserving nearest-neighbor fit and black letterboxing; A78 presentation remains intact."
    requirement: HOST-06
    verification:
      - kind: integration
        ref: "CI=1 ./scripts/check-macos-player.sh --tests '^(host_display|host_dmg_display|host_dmg_session|host_tracer)$'"
        status: pass
    human_judgment: false
  - id: D2
    description: "The fixed arrows/Z/X/Return/Shift map reaches the installed DMG guest; held state, releases, independent Shift keys, app focus loss, and observer shutdown are checked."
    requirement: HOST-07
    verification:
      - kind: integration
        ref: "host_dmg_input and host_dmg_input_controls in CI=1 ./scripts/check-macos-player.sh --tests '^(host_display|host_dmg_display|host_dmg_session|host_input|host_dmg_input_controls|host_dmg_input|host_input_session|host_tracer)$'"
        status: pass
    human_judgment: false
  - id: D3
    description: "Existing A78 keyboard, session input, and display regression cases continue to pass alongside the DMG route."
    requirement: REG-02
    verification:
      - kind: integration
        ref: "host_input, host_input_session, host_display, host_tracer in CI=1 ./scripts/check-macos-player.sh --tests '^(host_display|host_dmg_display|host_dmg_session|host_input|host_dmg_input_controls|host_dmg_input|host_input_session|host_tracer)$'"
        status: pass
    human_judgment: false

# Metrics
duration: 17min
completed: 2026-11-20
status: complete
---

# Phase 5 Plan 2: literal DMG palette and fixed keyboard controls

**The installed dual-profile host now presents the four DMG shades and delivers the fixed keyboard map to the generated guest.**

## Performance

- **Duration:** 17 min
- **Started:** 2026-11-20T04:03:09Z
- **Completed:** 2026-11-20T04:19:59Z
- **Tasks:** 2
- **Files modified:** 9

## Accomplishments

- Added session-selected palette conversion: DMG indices 0–3 map to the approved literal colors, and invalid DMG geometry or shades are rejected. The A78 palette remains the default.
- Added the fixed DMG key map, independent tracking for left and right Shift, repeat and release handling, and held-state clearing on focus loss, profile transition, and observer shutdown.
- Added literal palette/geometry controls and an installed generated-guest test covering all eight buttons, simultaneous holds, releases, app focus loss, and shutdown. The guest pixels are checked after three frames while every sampled input mask is checked.

## Task Commits

No source commits were created because these files contain unrelated shared-worktree changes. The Plan 05-02 summary and GSD tracking updates are committed separately.

## Files Created/Modified

- `LFDisplayAdapter.h` and `LFDisplayAdapter.m` — profile-specific shade conversion and fixed DMG colors.
- `LFHostSession.m` — selects the display palette from the validated active profile.
- `LFInputState.h` and `LFInputState.m` — profile-specific masks, key mapping, independent Shift tracking, and focus clearing.
- `tests/installed-macos-host/CMakeLists.txt`, `LFDisplayTests.m`, `LFInputTests.m`, and `LFHostInputTests.m` — installed profile rendering and input coverage.

## Decisions Made

- Implemented the user-selected arrows, Z=A, X=B, Return=Start, Shift=Select map.
- Kept the palette in host presentation; the public guest frame remains indexed shade data.
- Matched the guest-pixel assertion to the fixture's established three-frame observation window rather than treating a one-frame old image as a mapping failure.

## Deviations from Plan

None. The test timing adjustment follows the existing installed-consumer diagnostic, which checks its visible input result after three frame advances.

## Issues Encountered

The first guest assertion sampled the host's correct pressed mask after one frame but compared pixels before the guest diagnostic had rendered that input. The existing installed-consumer check advances three frames. The host test now checks the expected input mask at each of those frames and compares the independent guest pixel oracle on the third; all controls pass.

## User Setup Required

None.

## Next Phase Readiness

Plan 05-03 can add the DMG stereo audio path while preserving the A78 mono path. The GSD phase inventory reports the earlier Phase 4 verification fingerprint as stale after subsequent source changes; its original qualification passed before Phase 5 integration. Refresh that exact-source evidence after Phase 5's final source changes and before milestone closeout.

---
*Phase: 05-a78-and-dmg-in-one-macos-player*
*Completed: 2026-11-20*

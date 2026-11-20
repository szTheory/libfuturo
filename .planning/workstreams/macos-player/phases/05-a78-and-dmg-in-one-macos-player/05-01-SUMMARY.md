---
phase: 05-a78-and-dmg-in-one-macos-player
plan: "01"
subsystem: testing
tags: [macos, installed-sdk, gabbaboy, dmg, a78, native-host]

# Dependency graph
requires:
  - phase: 04-gabbaboy-dmg-consumer-qualification
    provides: Fresh exact-pin source, fixture, and relocated installed-consumer qualification for the selected GabbaBoy DMG route.
provides:
  - One serialized macOS host session selects the A78 or qualified DMG public profile from bounded content evidence.
  - Installed DMG diagnostic, STOP/wake, refusal, and routing regression coverage.
  - Dual-profile installed SDK build, product notices, and fixture-free bundle/archive boundaries.
affects: [05-02, 05-03, 05-04, phase-6-local-dmg-battery-saves]

# Actuals (#2632)
actuals:
  tokens: 12824
  tasks: 2
  commits: 0

# Tech tracking
tech-stack:
  added: []
  patterns: [serialized profile-aware session routing, test-only generated DMG diagnostics, installed-prefix dual-profile validation]

key-files:
  created: []
  modified:
    - src/macos-host/LFHost.h
    - src/macos-host/LFHostSession.m
    - src/macos-host/CMakeLists.txt
    - scripts/check-macos-player.sh
    - tests/installed-macos-host/CMakeLists.txt
    - tests/installed-macos-host/LFHostTests.m
    - tests/installed-macos-host/check-product-boundary.py
    - tests/installed-macos-host/check-product-archive.py

key-decisions:
  - "Select a route from bounded content signatures and structural checks, then validate the exact public SDK profile tuple before opening a session."
  - "Treat the supported DMG STOP result as a scheduler wait that publishes no new frame or audio and continues polling input."
  - "Keep generated DMG diagnostics in test/build output; the production bundle remains fixture-free and carries both selected core notices."

patterns-established:
  - "Route selection is based on one immutable bounded file read; filename extensions do not select a core."
  - "DMG session tests use generated guest diagnostics and assert independent raw video and PCM observations through the installed public SDK."

requirements-completed: [HOST-05, REG-02]

coverage:
  - id: D1
    description: "The installed macOS session opens the selected A78 and DMG profiles, validates their public profile contracts, and routes based on content rather than extension."
    requirement: HOST-05
    verification:
      - kind: integration
        ref: "./scripts/check-macos-player.sh --tests '^(host_tracer|host_dmg_session|host_content|product_bundle_boundary(_controls)?)$'"
        status: pass
    human_judgment: false
  - id: D2
    description: "DMG STOP waits without publishing output, accepts wake input, and distinguishes CGB-only and malformed content refusals."
    requirement: HOST-05
    verification:
      - kind: integration
        ref: "host_dmg_session (installed generated DMG STOP/wake, CGB-only, malformed, and extension-routing cases)"
        status: pass
    human_judgment: false
  - id: D3
    description: "The dual-profile product uses the pinned installed SDK and both core notices while keeping generated fixtures out of the product bundle and local archive."
    requirement: REG-02
    verification:
      - kind: integration
        ref: "./scripts/check-macos-player.sh --package --skip-launch"
        status: pass
      - kind: integration
        ref: "bash tests/installed-macos-host/check-product-archive-controls.sh (accepted=1, rejected=20, cleanup confirmed)"
        status: pass
    human_judgment: false

# Metrics
duration: 46min
completed: 2026-11-20
status: complete
---

# Phase 5 Plan 1: Install and prove the dual-profile session route

**The installed native player now routes A78 and the qualified GabbaBoy DMG profile through one serialized session owner, with guest-visible DMG STOP/wake coverage.**

## Performance

- **Duration:** 46 min
- **Started:** 2026-11-20T03:00:38Z
- **Completed:** 2026-11-20T03:46:43Z
- **Tasks:** 2
- **Files modified:** 8

## Accomplishments

- Added bounded content routing for the selected A78 and DMG profiles, exact public tuple/capability validation, profile-specific run/result checks, and the supported DMG STOP wait behavior.
- Added generated installed-consumer DMG battery, stereo, STOP/wake, extension-independence, CGB-only, and malformed-content cases while preserving the A78 regression route.
- Bound product-only and installed test builds to the same pinned dual-profile SDK prefix, bundled both selected core notices, and extended fixture-free product and archive controls.

## Task Commits

No source task commits were created. These files already contained unrelated shared-worktree changes, so staging the complete files would have included edits outside this plan. The source changes and checks are preserved in the shared worktree; this summary and GSD tracking updates are recorded separately.

## Files Created/Modified

- `src/macos-host/LFHost.h` and `src/macos-host/LFHostSession.m` — selected profile state, bounded route selection, validation, DMG STOP handling, and a pre-open audio output seam for Plan 3.
- `src/macos-host/CMakeLists.txt` and `scripts/check-macos-player.sh` — exact dual-profile installed-prefix build and generated diagnostics.
- `tests/installed-macos-host/CMakeLists.txt` and `LFHostTests.m` — installed DMG session and negative-control tests.
- `tests/installed-macos-host/check-product-boundary.py` and `check-product-archive.py` — dual-profile notice and fixture boundary checks.

## Decisions Made

- Content evidence selects the route; a filename extension cannot change it.
- The supported DMG zero-work STOP result leaves the last published frame unchanged while the host scheduler advances and keeps sampling input.
- The canonical script was run with `CI=1` so the intermediate, incomplete Phase 5 app was not installed or launched during this plan.

## Deviations from Plan

The archive boundary validator checks the product binary marker before validating the signature. This preserves the intended negative-control assertion when a mutation deliberately changes the product marker; all archive controls pass with that ordering.

## Issues Encountered

The native `host_timing` test aborted once inside the restricted sandbox while initializing AVFAudio. A single authorized run outside that sandbox passed 1/1, confirming the failure was environmental; the native test was not repeatedly retried. Focused installed tests and archive controls passed.

## User Setup Required

None.

## Next Phase Readiness

Plan 05-02 can add the literal DMG palette and fixed keyboard map to the validated selected-profile route. The user selected arrows for directions, Z/X for A/B, Return for Start, and Shift for Select.

---
*Phase: 05-a78-and-dmg-in-one-macos-player*
*Completed: 2026-11-20*

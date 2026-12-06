---
phase: 08-ubuntu-window-picker-audio-feasibility
plan: "01"
subsystem: environment-qualification
tags: [ubuntu-24.04, linux-desktop, target-readiness]
requires:
  - phase: 07-exact-a78-and-dmg-consumer-qualification
    provides: Exact A78 and DMG source/relocated-consumer evidence, kept separate from desktop qualification
provides:
  - Current Ubuntu desktop service-readiness trigger recorded separately from native behavior
affects: [HOST-13, QUAL-05, macos-player-v1.3]
actuals:
  tokens: 650
  tasks: 2
  commits: 0
tech-stack:
  added: []
  patterns: [Keep target availability separate from target behavior and qualification]
key-files:
  created:
    - .planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-01-SUMMARY.md
  modified:
    - .planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-ENVIRONMENT-GATE.md
key-decisions:
  - "The existing Ubuntu session meets the service-readiness trigger; only the separate native plan may establish window, picker, and audio behavior."
patterns-established:
  - "Record readiness and native qualification as distinct evidence."
requirements-completed: []
requirements-deferred: [HOST-13, QUAL-05]
coverage:
  - id: D1
    description: "The access gate records the existing Ubuntu 24.04 x86_64 desktop services as ready while keeping all native behavior unrun."
    verification:
      - kind: other
        ref: ".planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-ENVIRONMENT-GATE.md#2026-12-02-resume-trigger-met"
        status: pass
    human_judgment: false
status: complete
---

# Phase 8 Plan 01: Ubuntu desktop readiness gate

The existing Ubuntu 24.04 x86_64 VM now has a ready graphical session, compositor, session D-Bus, portal, and audio route. That satisfies the access prerequisite for the separate native feasibility plan; it does not establish window, picker, or audio behavior.

## Accomplishments

- Recorded the resumed desktop-service readiness in [the environment gate](08-ENVIRONMENT-GATE.md).
- Kept `window_fullscreen`, `portal_picker`, and `audio_stream` as `not_run`; SDL 3.4.20 remains unselected.
- Preserved the first blocked-access history in [the initial summary](08-01-INITIAL-BLOCKED-SUMMARY.md) and routed native work through [Plan 08-02](08-02-PLAN.md).

## Requirement status

`HOST-13` and `QUAL-05` remain deferred until the native Ubuntu window, picker/event-loop, and A78/DMG audio checks pass. This access-gate summary does not complete Phase 8.

## Next phase readiness

The reviewed Plan 08-02 is the only remaining Phase 8 plan. It preserves the inconclusive first attempt, requires a fresh read-only overlap audit, and allows at most the single replacement authorized in the phase amendment.

---
*Phase: 08-ubuntu-window-picker-audio-feasibility*
*Plan: 01*
*Completed: 2026-12-02*

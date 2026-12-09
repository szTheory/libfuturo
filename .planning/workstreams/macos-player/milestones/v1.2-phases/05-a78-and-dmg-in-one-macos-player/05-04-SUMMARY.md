---
phase: 05-a78-and-dmg-in-one-macos-player
plan: "04"
subsystem: macos-player
tags: [macos, appkit, gabbaboy, dmg, a78, fullscreen, verification]

requires:
  - phase: 04-gabbaboy-dmg-consumer-qualification
    provides: Fresh exact-pin source, generated-fixture, and relocated installed-consumer qualification.
provides:
  - One ordinary production picker for the supported A78 and DMG profiles, with retryable CGB-only refusal.
  - Production view/help, fixed profile controls, native full-screen continuity, and local arm64 installed-host evidence.
  - Current-source Phase 4 qualification refresh and complete Phase 5 integration record.
affects: [phase-6-local-dmg-battery-saves]

actuals:
  tokens: 0
  tasks: 3
  commits: 0

requirements-completed: [HOST-05, HOST-06, HOST-07, HOST-08, HOST-09, REG-02]

coverage:
  - id: D1
    description: "The ordinary app picker opens either supported profile, gives the approved CGB-only refusal, returns to a retryable state, and preserves replacement/cancel behavior."
    requirement: HOST-05
    verification:
      - kind: integration
        ref: "build/macos-player/phase-05-final-full.junit.xml — native_profile_player, native_open_retry, host_dmg_session"
        status: pass
    human_judgment: false
  - id: D2
    description: "The production view presents the selected DMG raster and palette with the correct fit/accessibility help, while the A78 presentation remains intact."
    requirement: HOST-06
    verification:
      - kind: integration
        ref: "build/macos-player/phase-05-final-full.junit.xml — native_profile_player, host_dmg_display, host_display"
        status: pass
    human_judgment: false
  - id: D3
    description: "DMG keys follow arrows, Z=A, X=B, Return=Start, Shift=Select; focus and session transitions release held input."
    requirement: HOST-07
    verification:
      - kind: integration
        ref: "build/macos-player/phase-05-final-full.junit.xml — host_dmg_input_controls, host_dmg_input, host_input_session, native_profile_player"
        status: pass
    human_judgment: false
  - id: D4
    description: "DMG stereo signed-16 PCM reaches the installed native graph at 48 kHz with distinct channels, and the A78 audio path remains intact."
    requirement: HOST-08
    verification:
      - kind: integration
        ref: "build/macos-player/phase-05-final-full.junit.xml — host_dmg_audio, host_audio, host_tracer"
        status: pass
    human_judgment: false
  - id: D5
    description: "Real AppKit full-screen entry and exit for both profiles preserve the same session while guest progress advances; supervised processes exit cleanly."
    requirement: HOST-09
    verification:
      - kind: integration
        ref: "build/macos-player/phase-05-final-full.junit.xml — native_full_screen_a78, native_full_screen_dmg, native_smoke_cleanup_controls"
        status: pass
    human_judgment: false
  - id: D6
    description: "Existing A78 control, pause/resume, mute, reset, open/close, and ordered shutdown behavior continues to pass without exposing CGB support."
    requirement: REG-02
    verification:
      - kind: integration
        ref: "build/macos-player/phase-05-final-full.junit.xml — complete 24-case installed-host suite; details and identities in 05-INTEGRATION.md"
        status: pass
    human_judgment: false

completed: 2026-11-20
status: complete
---

# Phase 5 Plan 4: Production picker and native full-screen continuity

**The same macOS player now opens the selected A78 and DMG routes, keeps each active through real full-screen transitions, and has a passing final arm64 installed-host gate.**

## Accomplishments

- Completed production picker, CGB-only refusal/retry, profile presentation and accessible help checks.
- Verified actual AppKit full-screen entry and exit for A78 and DMG with continuing guest progress. A restricted sandbox launch error was resolved by using the documented native runner; no interactive-session action was required.
- Fixed repeated retry-test sheets and malformed-load cleanup, resolved the review's A78 accessibility-help finding, and passed the final focused and full installed-host suites.
- Refreshed current-source Phase 4 consumer evidence before Phase 6 and recorded all artifact/test identities in [05-INTEGRATION.md](05-INTEGRATION.md).

## Verification

- Final focused set: 5/5 passed.
- Final serial installed-host suite: 24/24 passed in 26.14 seconds; final inventory, JUnit, and log are retained under `build/macos-player/`.
- Product-only local package, 20 archive mutation refusals, documentation checks, current-source relocated consumer validator, and code review passed.
- `git diff --check` passed after the final tracked changes.

## Deviations and limitations

The standard restricted runner rejected native LaunchServices activation before app launch with `NSCocoaErrorDomain:259`; the same exact two native full-screen checks passed through the authorized native runner. This was an environment launch boundary, not a player failure. No source commit was created because this shared worktree contains unrelated edits. Battery-save behavior is intentionally Phase 6 scope; the local package is not a qualified release.

## Next

Phase 5 is ready to verify and close. Phase 6 covers local DMG battery-save persistence and the final player guide.

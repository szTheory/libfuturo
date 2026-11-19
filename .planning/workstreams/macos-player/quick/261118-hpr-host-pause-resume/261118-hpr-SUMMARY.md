---
phase: quick-261118-hpr
plan: "01"
subsystem: macos-host
tags: [macos, player, pause-resume, audio, scheduler]
requires: []
provides:
  - Ready-session Game menu Pause/Resume with no keyboard shortcut.
  - Owner-queue pause/resume that stops guest scheduling and reanchors resumed deadlines.
  - Audio pause/resume that retains queued buffers and the current mute preference.
affects: [macos-player]
requirements-completed: []
actuals:
  tasks: 3
  commits: 0
key-files:
  created:
    - .planning/workstreams/macos-player/quick/261118-hpr-host-pause-resume/261118-hpr-SUMMARY.md
  modified:
    - src/macos-host/LFHost.h
    - src/macos-host/LFHostSession.m
    - src/macos-host/LFAudioOutput.h
    - src/macos-host/LFAudioOutput.m
    - src/macos-host/LFHostApplication.m
    - tests/installed-macos-host/LFHostSessionTesting.h
    - tests/installed-macos-host/LFHostTimingTests.m
    - tests/installed-macos-host/LFAudioOutputTesting.h
    - tests/installed-macos-host/LFHostAudioTests.m
    - docs/native-macos-host.md
    - scripts/check-macos-player.sh
    - .planning/workstreams/macos-player/STATE.md
    - .planning/workstreams/playstead-integration/STATE.md
    - .planning/PRODUCT-ROADMAP.md
    - docs/coordination/playstead-v1.5-phase-13-resume-note-2026-11-18.md
key-decisions:
  - Keep host Pause separate from the Atari guest-visible Pause input; do not change the public C API, ABI, core inputs, or profile masks.
  - Pause and resume serialize on the host owner queue. Resume starts audio first and anchors the next frame deadline to current monotonic time.
  - Treat resume failure as a scheduler failure and stop the session before reporting the existing retryable error.
  - Keep the manual-rendering test engine deterministic by gating offline renders while paused; production builds pause and resume the actual player node and audio engine.
coverage:
  - id: Q1
    description: A ready host session stops guest frame advances while paused and resumes on a fresh deadline without resetting output sequence or catching up.
    requirement: "Focused macOS host scheduler pause/resume behavior."
    verification:
      - kind: test
        ref: "./scripts/check-macos-player.sh --tests '^(host_timing|host_audio|native_lifecycle)$' — host_timing passed; deterministic fake-clock coverage confirms no paused advance, a fresh first deadline, and close while paused."
        status: pass
      - kind: integration
        ref: "./scripts/check-macos-player.sh --build — product-only and relocated installed-host targets built; bundle notices/content checks passed."
        status: pass
    human_judgment: false
  - id: Q2
    description: Paused audio retains its queued buffer leases and sample order, keeps the mute state, and remains paused after an injected resume error.
    requirement: "Focused macOS host audio pause/resume behavior."
    verification:
      - kind: test
        ref: "host_audio passed within the focused CTest run; manual-render coverage checked pending buffers, paused-render refusal, ordered resumed samples, mute preservation, and injected failure recovery."
        status: pass
    human_judgment: false
  - id: Q3
    description: The native Game menu exposes an enabled Pause/Resume action only for a ready running session, with no shortcut, and the guide distinguishes it from console Pause.
    requirement: "Focused macOS player menu and documentation contract."
    verification:
      - kind: integration
        ref: "native_lifecycle passed in the focused CTest run; its menu contract checks the dynamic title, action, shortcut, and readiness-driven enabled state."
        status: pass
      - kind: documentation
        ref: "./scripts/check-macos-player.sh --docs and scoped git diff --check passed."
        status: pass
    human_judgment: false
completed: 2026-11-18
status: complete
---

# Quick 261118-hpr: Host Pause/Resume for the macOS Player

The native player now offers **Game > Pause** and **Game > Resume** for ready sessions. Pause waits behind any in-flight guest advance, cancels future timer deadlines, and pauses audio; Resume starts audio first and schedules the next frame from a fresh monotonic origin. It does not inject the Atari console's guest Pause switch or change the public LibFuturo API/ABI.

## Accomplishments

- Added serial session pause state, a stopped timer deadline while paused, and a fresh deadline origin on resume.
- Added resumable audio controls that preserve queued buffers and mute preference. A native resume failure stops the session and uses the existing retryable scheduler error path.
- Added a ready-session Game menu toggle with no keyboard shortcut and menu-state regression assertions.
- Documented the distinction between host Pause and the guest-visible console Pause switch; the docs check now guards that contract.
- Updated the local ad-hoc development app after the successful full local build.
- Parked Playstead Phase 13 remains explicitly incomplete; a paste-ready handoff is saved separately for when its owning session is available.

## Verification

- `./scripts/check-macos-player.sh --build` passed for the product-only and relocated installed-host builds, package notices, and content boundary. The local ad-hoc app install passed at `~/Applications/LibFuturo.app`.
- `./scripts/check-macos-player.sh --tests '^(host_timing|host_audio|native_lifecycle)$'` passed 3/3 outside sandbox restrictions. The timing and audio tests cover pause/resume state; the lifecycle check covers menu action, title, and readiness state.
- `./scripts/check-macos-player.sh --docs` and scoped `git diff --check` passed.

## Remaining Limits

The audio queue and mute behavior are tested through AVFAudio manual rendering. The production path calls the real player-node and engine pause/resume methods, but this task did not run a live hardware-audio pause/resume qualification or a user listening check. The macOS public release remains gated by exact source/ref/workflow mapping and notarization access. Playstead Phase 13 remains parked at unrelated target-wide gates.

The shared working tree was preserved without staging or committing, as requested.

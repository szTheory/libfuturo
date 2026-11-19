---
phase: quick-261118-hpr
plan: "01"
type: execute
wave: 1
depends_on: []
files_modified:
  - src/macos-host/LFHost.h
  - src/macos-host/LFHostSession.m
  - src/macos-host/LFAudioOutput.h
  - src/macos-host/LFAudioOutput.m
  - src/macos-host/LFHostApplication.m
  - tests/installed-macos-host/LFHostSessionTesting.h
  - tests/installed-macos-host/LFHostTimingTests.m
  - tests/installed-macos-host/LFHostAudioTests.m
  - docs/native-macos-host.md
  - scripts/check-macos-player.sh
  - .planning/workstreams/macos-player/STATE.md
  - .planning/PRODUCT-ROADMAP.md
  - docs/coordination/README.md
  - docs/coordination/playstead-v1.5-phase-13-resume-note-2026-11-18.md
autonomous: true
gap_closure: false
requirements: []
tags: [macos, player, pause-resume, audio, scheduler]
must_haves:
  truths:
    - A ready player session can pause guest frame advancement and resume without a catch-up burst or frame-order reset.
    - Pause also suspends scheduled audio playback while retaining queued PCM and preserves the existing mute setting.
    - Audio restart failure leaves guest advancement stopped and uses the app's recoverable error path.
    - The Game menu exposes an accessible Pause/Resume toggle only for the ready session.
    - The guide distinguishes host Pause/Resume from the guest-visible Atari console Pause switch.
    - No public LibFuturo API/ABI, core input, dependency, controller, Settings, release, or Playstead behavior changes.
  artifacts:
    - path: src/macos-host/LFHostSession.m
      provides: Serial pause state, stopped deadline scheduling while paused, and re-anchored first deadline on resume.
    - path: src/macos-host/LFAudioOutput.m
      provides: Resumable AVAudioPlayerNode and AVAudioEngine pause/resume without clearing queued buffers.
    - path: src/macos-host/LFHostApplication.m
      provides: Ready-session Game menu toggle and stateful accessible Pause/Resume label.
    - path: tests/installed-macos-host/LFHostTimingTests.m
      provides: Deterministic pause, no-advance, re-anchor, and close-while-paused coverage.
    - path: tests/installed-macos-host/LFHostAudioTests.m
      provides: Audio queue pause/resume, mute preservation, and restart-failure coverage.
    - path: docs/native-macos-host.md
      provides: User guidance for host Pause/Resume and its difference from console Pause.
  key_links:
    - from: LFHostApplication menu action
      to: LFHostSession pause state
      via: Owner-queue serialized Pause/Resume completion updates the accessible menu label.
    - from: LFHostSession deadline handler
      to: LFAudioOutput
      via: Pause cancels future timer deadlines and pauses queued audio; resume starts audio before a freshly anchored deadline.
---

# Quick 261118-hpr: Host Pause/Resume for the macOS Player

## Goal

Add a host-level Pause/Resume action to the native Mac player while Playstead Phase 13 is parked. Keep pause separate from Muhtari's guest-visible console switch.

## Accepted implementation contract

- Serialize pause and resume through `LFHostSession`'s existing owner queue. Pause completes only after any in-flight advance has returned; no later guest advance starts until resume.
- Stop scheduling timer wakeups while paused. On resume, start the audio engine and player node, then anchor deadline 1 to the current monotonic time; do not replay elapsed wall-clock deadlines.
- Pause both `AVAudioPlayerNode` sample-time progression and `AVAudioEngine` hardware. Preserve already scheduled audio, pending buffer callbacks, and the user's mute setting.
- If audio cannot restart, leave guest advancement stopped and send the error through the existing recoverable scheduler failure path.
- Show one `Game > Pause` / `Game > Resume` toggle for a ready session. Do not add a keyboard shortcut that could collide with gameplay controls.
- Keep the public C API and ABI, profile masks/revisions, guest console Reset behavior, and dependency graph unchanged. Console Pause, Select, physical controllers, Settings, release work, and Playstead edits are out of scope.

## Tasks

1. Add session pause/resume and audio node/engine pause/resume with deterministic owner-queue and timer testing seams.
2. Add the accessible ready-session Game menu toggle and recoverable handling for resume failures.
3. Add focused scheduler/audio tests, update user documentation, and run cheap compile/docs checks before the focused native suite.

## Verification

1. Compile the changed host/test targets before launching native checks.
2. Run `./scripts/check-macos-player.sh --tests '^(host_timing|host_audio|native_lifecycle)$'`.
3. Run `./scripts/check-macos-player.sh --docs` and scoped `git diff --check`.
4. Do not run a ROM, full release route, hosted CI, hardware, or Playstead operation for this Quick task.

## Working-tree boundary

The maintainer explicitly stopped commits. Preserve all existing user changes; do not stage, commit, reset, clean, branch, or create a worktree. Record the actual result in the companion summary and in `macos-player/STATE.md` without claiming a commit.

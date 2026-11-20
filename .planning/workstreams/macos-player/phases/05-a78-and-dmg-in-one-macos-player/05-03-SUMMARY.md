---
phase: 05-a78-and-dmg-in-one-macos-player
plan: "03"
subsystem: audio
tags: [macos, avfaudio, gabbaboy, dmg, stereo, a78]

# Dependency graph
requires:
  - phase: 05-a78-and-dmg-in-one-macos-player
    provides: Profile-selected session owner, DMG keyboard/palette route, and validated GabbaBoy fixture.
provides:
  - Channel-aware 48 kHz native audio output supporting DMG stereo and A78/PAL mono.
  - Exact selected-profile audio metadata checks and complete-frame result validation before scheduling.
  - Installed DMG guest PCM evidence through the stereo AVAudio render graph, including invalid metadata and odd-sample controls.
affects: [05-04, phase-6-local-dmg-battery-saves]

# Actuals (#2632)
actuals:
  tokens: 4300
  tasks: 2
  commits: 0

# Tech tracking
tech-stack:
  added: []
  patterns: [scalar-capacity-to-frame conversion, profile-selected channel validation, planar native render verification]

key-files:
  created: []
  modified:
    - src/macos-host/LFAudioOutput.h
    - src/macos-host/LFAudioOutput.m
    - src/macos-host/LFHostAudioMetadata.h
    - src/macos-host/LFHostSession.m
    - tests/installed-macos-host/CMakeLists.txt
    - tests/installed-macos-host/LFAudioOutputTesting.h
    - tests/installed-macos-host/LFHostAudioTests.m
    - tests/installed-macos-host/LFHostTests.m

key-decisions:
  - "Keep the host API capacity in scalar samples and derive AVAudio frame counts only after exact profile validation."
  - "Use manual rendering of the real AVAudio graph to compare installed DMG guest PCM independently in left and right channels."
  - "Preserve zero-sample scheduling as a no-op; reject null, odd, oversized, and profile-mismatched audio before native submission."

patterns-established:
  - "Validate profile and result channel metadata against the selected profile, then require scalar sample counts to fit capacity and divide evenly into frames."
  - "Keep the five-slot frame-based audio pool and drop-newest behavior while deinterleaving S16 input into planar Float32 channels."

requirements-completed: [HOST-08, REG-02]

coverage:
  - id: D1
    description: "DMG signed 16-bit stereo reaches the native 48 kHz graph as 804 complete frames with left and right channels preserved; malformed packets and metadata are rejected before scheduling."
    requirement: HOST-08
    verification:
      - kind: integration
        ref: "./scripts/check-macos-player.sh --tests '^(host_tracer|host_dmg_session|host_timing|host_audio|host_dmg_audio)$' — host_dmg_session and host_dmg_audio"
        status: pass
    human_judgment: false
  - id: D2
    description: "The existing A78 mono path, mute, pause, ordered stop, and session lifecycle continue to pass regression checks."
    requirement: REG-02
    verification:
      - kind: integration
        ref: "./scripts/check-macos-player.sh --tests '^(host_tracer|host_dmg_session|host_timing|host_audio|host_dmg_audio)$' — host_tracer, host_timing, and host_audio"
        status: pass
    human_judgment: false

# Metrics
duration: 20min
completed: 2026-11-20
status: complete
---

# Phase 5 Plan 3: DMG stereo through native audio

**The installed DMG guest's signed stereo PCM now reaches independent left and right channels in the native 48 kHz AVAudio graph, while the A78 mono route remains intact.**

## Performance

- **Duration:** 20 min
- **Started:** 2026-11-20T04:20:11Z
- **Completed:** 2026-11-20T04:40:13Z
- **Tasks:** 2
- **Files modified:** 8

## Accomplishments

- Added channel-aware native audio graph construction. DMG's 1,608 scalar samples map to 804 stereo frames; S16 interleaved guest samples are deinterleaved into planar Float32 channels without losing sign or order.
- Required exact selected-profile channel metadata for both profile and result tuples. Odd or oversized packets are rejected before the native buffer pool, while zero samples remain a no-op.
- Routed the generated installed DMG guest PCM through the actual AVAudio manual-render path and checked every rendered channel sample against the guest's interleaved PCM. Added wrong-channel and odd-count session mutations, plus exact-capacity, malformed packet, mute, five-slot saturation, drop-newest, and drain checks.
- Kept the A78 mono route and its timing, mute, pause, and lifecycle regressions passing.

## Task Commits

No source commit was created because the changed source files contain shared-worktree edits from other workstreams. This summary and its GSD tracking updates are committed separately.

## Files Created/Modified

- `src/macos-host/LFAudioOutput.h` and `LFAudioOutput.m` — mono/stereo graph formats, scalar-to-frame bounds, deinterleaving, and channel access.
- `src/macos-host/LFHostAudioMetadata.h` and `LFHostSession.m` — selected channel tuple validation, output-factory compatibility, mute-state transfer, and result count checks.
- `tests/installed-macos-host/CMakeLists.txt`, `LFAudioOutputTesting.h`, `LFHostAudioTests.m`, and `LFHostTests.m` — independent stereo graph and installed DMG guest evidence, metadata faults, pool saturation, and A78 regression coverage.

## Decisions Made

- Kept the host capacity contract in scalar samples and derived AVAudio frame capacity from the validated channel count.
- Used the production AVAudio graph in offline manual-render mode so generated guest output could be compared without depending on physical speakers.
- Preserved zero-sample scheduling as a successful no-op; it creates no buffer lease.

## Deviations from Plan

None. A test-only injected mono output was updated to report its channel count explicitly so the new profile validation continues to accept preconstructed mono test adapters.

## Issues Encountered

- The managed runner could not instantiate AVFAudio components (`comp != nullptr`), so the audio CTests aborted before exercising the graph. The approved outer runner passed the complete focused set.
- The stereo test confirmed the existing API treats a zero-sample packet as a no-op. The check now verifies that no buffer or callback lease is created, while odd and oversized packets are rejected.

## User Setup Required

None.

## Next Phase Readiness

Plan 05-04 can connect the validated profile-aware factory to the production picker and verify full-screen continuity for both profiles. The Phase 4 exact-source consumer qualification still needs a fresh run after all Phase 5 source edits and before milestone closeout.

---
*Phase: 05-a78-and-dmg-in-one-macos-player*
*Completed: 2026-11-20*

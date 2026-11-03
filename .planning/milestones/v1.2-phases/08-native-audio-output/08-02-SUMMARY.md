---
phase: 08-native-audio-output
plan: "02"
subsystem: testing
tags: [macos, AVFAudio, C, CMake, installed-consumer, audio]

# Dependency graph
requires:
  - phase: 08-native-audio-output/08-01
    provides: Five-slot audio pool, AVAudioPlayerNode output path, live-smoke evidence, and session teardown integration
provides:
  - Deterministic fixed-pool and AVAudioEngine manual-render regression tests
  - Identity-bound live-audio evidence validation and negative controls
  - Audio-active close ordering coverage and bounded host audio claims
affects: [native-macos-host, installed-consumer, phase-08-verification]

# Actuals (#2632)
actuals:
  tokens: 15706
  tasks: 2
  commits: 2
commits: 2
plan_head_before: 1a67f293d28a69cb2c1f1dadfe7d1477ccf4c334
plan_head_after: 1a2535390f9337e8642391a07c8bcf826ba186b0

# Tech tracking
tech-stack:
  added: []
  patterns:
    - Manual rendering through the production PlayerNode schedule path remains offline-only evidence.
    - Live-audio fields are copied from one native-smoke result and checked against relocated artifact identities.

key-files:
  created:
    - tests/installed-macos-host/LFHostAudioTests.m
  modified:
    - tests/installed-macos-host/CMakeLists.txt
    - tests/installed-macos-host/LFAudioOutput.h
    - tests/installed-macos-host/LFAudioOutput.m
    - tests/installed-macos-host/LFHostTimingTests.m
    - tests/installed-consumer/relocate-consumer.sh
    - cmake/CheckMacOSHostEvidence.cmake
    - scripts/check.sh
    - docs/native-macos-host.md

key-decisions:
  - "Keep manual rendering as deterministic source/order coverage; only the live relocated run qualifies the system output path."
  - "Retain five fixed slots and report drop and prime measurements without treating them as targets."
  - "Close coverage pauses after owner-call reservation immediately before the actual core call; it does not imply cancellation or bounded shutdown for a hung core."

patterns-established:
  - "Check every completion atomic for lock freedom and refuse startup when the check fails."
  - "Require nonzero live output format, playback completion, and separate player/engine stopped states in identity-bound evidence."

requirements-completed: [HOST-05]

# Coverage metadata
coverage:
  - id: D1
    description: "Fixed-pool bounds, completion token behavior, lock-free atomics, and ordered S16 mono 48 kHz offline rendering are executable regression checks."
    requirement: HOST-05
    verification:
      - kind: integration
        ref: "./scripts/check.sh: relocated host_audio CTest"
        status: pass
    human_judgment: false
  - id: D2
    description: "The relocated live report requires system-path completion, nonzero output format, stopped player and engine, and matching smoke evidence; negative controls reject missing or contradictory fields."
    requirement: HOST-05
    verification:
      - kind: e2e
        ref: "./scripts/check.sh: native_window_smoke and required_result_controls"
        status: pass
    human_judgment: false
  - id: D3
    description: "Audio close closes schedule admission and drains active submission leases plus a reserved owner call, verifies separate stop states and callback quiescence before destruction, and documents the unbounded hung-core limitation."
    requirement: HOST-05
    verification:
      - kind: integration
        ref: "./scripts/check.sh: relocated host_audio CTest"
        status: pass
      - kind: integration
        ref: "./scripts/check.sh: host_timing CTest"
        status: pass
    human_judgment: false

# Metrics
duration: 30 min
completed: 2026-11-03
status: complete
---

# Phase 08 Plan 02: Deterministic Audio and Close Evidence Summary

**Added deterministic pool and offline-render coverage, required identity-bound live output evidence, and verified reserved-call audio teardown before destruction.**

## Performance

- **Duration:** About 30 minutes; exact start time was not recorded.
- **Started:** 2026-11-03, after Plan 08-02 was unblocked at approximately 17:38 UTC.
- **Completed:** 2026-11-03T18:05:53Z.
- **Tasks:** 2
- **Files modified:** 9

## Accomplishments

- Added a required `host_audio` test for five-slot bounds, 54/800/801-frame packets, newest-packet drops, token/generation checks, concurrent retirement, and all ten completion atomics being lock-free. AVAudioEngine manual rendering verifies ordered known blocks through the production scheduling path, exact frame lengths, retirement, and stopped states.
- Required the relocated evidence report to carry the unique live marker from `native_window_smoke`; parser controls reject missing or altered format, completion, player-stop, engine-stop, and identity fields.
- Added close ordering coverage for a reserved owner call with scheduled audio: stop disarms future schedules, the pending call is allowed to return, player and engine postconditions are checked separately, callback accounting reaches quiescence, and core destruction/release happen once.
- Closed the review-found schedule/disarm race with an atomic admission gate and short-lived scheduling leases held through AVAudio submission. Disarm seals admission and waits for admitted submissions; a concurrent regression test proves the gate rejects new leases and waits for the held lease.
- Updated the host guide to distinguish the live system-output boundary from offline rendering and physical audibility, and to retain the unbounded wait if trusted in-process `lf_advance` hangs.

## Verification

- Final `./scripts/check.sh` passed after the final code change: CTest **30/30**, relocated required results **35/35**, and the evidence validator reported success.
- The relocated live marker recorded native S16 mono 48 kHz input, 48 kHz stereo system output, one `.dataPlayedBack` completion, one pool drop, 363 ms prime delay, and both player and engine stopped. Drop and prime values are observations, not acceptance targets.
- The relocated `host_audio` marker includes `close=lease-drained`; the audio test passed in 0.20 s, and the native output smoke passed in 1.87 s.
- `host_audio` and `host_timing` focused tests passed during implementation; `contract_traceability` passed after the documentation-only wrap change.
- The initial in-sandbox AVFAudio test attempt could not initialize the framework. The focused and final canonical runs passed outside the workspace sandbox under the authorized Phase 08 check scope.

The close barrier is at the owner-call reservation boundary immediately before the actual C call. The test proves stop ordering and that the reserved call returns before destruction; it does not insert a hook inside Muhtari's function or bound a genuinely hung call. No PCM bytes, caller content, or private paths are logged or persisted by these checks.

## Task Commits

1. **Task 1: Verify fixed-pool bounds, completion tokens, and offline scheduled PCM** — `295ffae` (`test`)
2. **Task 2: Prove audio-active close ordering and document the qualified boundary** — `1a25353` (`test`)

**Plan metadata:** recorded separately after roadmap, requirement, and state updates.

## Decisions Made

- Reused Apple AVFAudio and the existing relocated host path; no package dependency or public API was added.
- Kept manual rendering device-independent and insufficient by itself to qualify HOST-05.
- Described playback completion and active output-node format only as system-path evidence. Physical speaker audibility and bounded shutdown for a hung core remain unproven.

## Deviations from Plan

None - plan executed within its accepted scope. The close test uses the existing owner-call reservation seam immediately before the C call, and this boundary is stated explicitly rather than presented as an in-core pause.

## Issues Encountered

The AVFAudio manual-render initialization did not work inside the workspace sandbox. Running the focused host checks and final canonical relocated check outside the sandbox resolved the environment limitation; no app-open or LaunchServices failure occurred during this plan. The final evidence run is `libfuturo-relocate.Rrt9gQ`; it carries the live audio result in `relocate-libfuturo-relocate.Gv882y.txt`.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

Plan 08-02 implementation and required checks are complete. Phase 08 is ready for its planned verification review. Evidence remains local macOS arm64; the test does not claim physical audibility or bounded close if the trusted core hangs.

## Self-Check: PASSED

- The summary file exists at the expected phase path.
- Both task commits are ancestors of the plan head recorded above.
- Structured coverage records passing automated evidence for all three deliverables.

---
*Phase: 08-native-audio-output*
*Completed: 2026-11-03*

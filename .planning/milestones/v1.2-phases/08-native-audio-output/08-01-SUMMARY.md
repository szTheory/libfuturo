---
phase: 08-native-audio-output
plan: "01"
subsystem: native-audio
tags: [AVFAudio, AVAudioEngine, AVAudioPlayerNode, macOS, PCM]
requires:
  - phase: 07-native-interactive-host
    provides: Relocated AppKit host, serialized session owner, and supervised native smoke
provides:
  - Bounded generation-tagged PCM pool and private AVAudioPlayerNode output for Muhtari S16 mono 48 kHz audio
  - Live smoke acceptance gated on playback completion, active output format, and independent player/engine stopped states
affects: [08-02, native-macos-host]
actuals:
  tokens: 17708
  tasks: 2
  commits: 3
plan_head_before: f162b723046089b3da2f1926401d2f50f3e6ff99
plan_head_after: 88b6106d2e8ccf0640950b4ab3b724513f0cd8de
tech-stack:
  added: [Apple AVFAudio system framework]
  patterns:
    - AVFAudio-independent fixed-slot C accounting with generation-tagged completion tokens
    - Serialized session-owner scheduling and control-path audio teardown
key-files:
  created:
    - tests/installed-macos-host/LFAudioBufferPool.h
    - tests/installed-macos-host/LFAudioBufferPool.c
    - tests/installed-macos-host/LFAudioOutput.h
    - tests/installed-macos-host/LFAudioOutput.m
    - tests/installed-macos-host/native-app-bundle-preflight.sh
    - tests/installed-macos-host/test-native-app-bundle-preflight.sh
  modified:
    - tests/installed-macos-host/LFHost.h
    - tests/installed-macos-host/LFHostSession.m
    - tests/installed-macos-host/CMakeLists.txt
    - tests/installed-macos-host/main.m
    - tests/installed-macos-host/run-native-smoke.sh
    - tests/installed-macos-host/native-smoke-cleanup.sh
    - tests/installed-macos-host/test-native-smoke-cleanup.sh
    - tests/installed-macos-host/native-smoke-supervisor.m
    - tests/installed-consumer/relocate-consumer.sh
key-decisions:
  - "Use preallocated AVAudioPlayerNode scheduled buffers; keep libfuturo off audio completion handlers."
  - "Drop the newest whole packet on pool exhaustion without blocking the session owner."
  - "Keep the five-slot pool and three-buffer startup prime provisional; observed timing and drops are not product targets."
  - "Treat playback completion and output-node format as system-path evidence, not proof of physical audibility."
patterns-established:
  - "Completion handlers perform bounded lock-free token retirement only; player/engine stop stays on a control path."
  - "The live app cannot write a success result without playback completion, nonzero output format, and separate stopped-state checks."
requirements-completed: [HOST-05]
coverage:
  - id: D1
    description: "The relocated Muhtari host scheduled generated signed-16 mono 48 kHz PCM through the macOS system output path and closed cleanly."
    requirement: HOST-05
    verification:
      - kind: e2e
        ref: ".planning/phases/08-native-audio-output/08-01-EXECUTION-STATUS.md#verification"
        status: pass
      - kind: integration
        ref: "build/check/relocation-reports/relocate-libfuturo-relocate.PlDphE.txt#macos-host-ctest-test=native_window_smoke"
        status: pass
    human_judgment: false
  - id: D2
    description: "The native smoke rejects missing or contradictory playback, active-format, and player/engine stopped-state evidence."
    requirement: HOST-05
    verification:
      - kind: integration
        ref: "build/check/relocation-reports/relocate-libfuturo-relocate.PlDphE.txt#macos-host-ctest-test=native_smoke_cleanup_controls"
        status: pass
      - kind: other
        ref: "./scripts/check.sh#30/30 CTests and 35/35 required route results"
        status: pass
    human_judgment: false
metrics:
  duration: 79min
  completed: 2026-11-03
status: complete
---

# Phase 08 Plan 01: Live Muhtari Audio Summary

**A bounded AVAudioPlayerNode path now carries the installed Muhtari session's PCM to macOS output, with live success gated on playback and stop evidence.**

## Performance

- **Duration:** 79 min from the earliest durable execution status; the exact implementation start was not recorded.
- **Started:** 2026-11-03T16:15:51Z (earliest durable status)
- **Completed:** 2026-11-03
- **Tasks:** 2
- **Files modified:** 15

## Accomplishments

- Added a fixed five-slot C pool and preallocated AVAudioPCMBuffer-backed AVAudioPlayerNode scheduling for native-endian signed-16 mono 48 kHz Muhtari output. The session owner copies the exact produced sample count, while completion handlers only retire their checked generation/slot token.
- Audio teardown disarms new scheduling, drains the active session call, stops the player and engine on the control path, and verifies each stopped state before the smoke result is written.
- Required live evidence includes a `.dataPlayedBack` completion and a nonzero active output-node format. Parser controls reject missing or false output and stopped-state fields.
- Added no-launch bundle preflight and exact failure-bundle preservation to resolve the LaunchServices blocker without changing bundle identity or adding dependencies.
- One focused run observed `dataPlayedBack=1`, 48 kHz stereo output, one dropped packet, and a 380 ms startup prime delay. Those last two values remain measurements, not latency targets.

## Task Commits

1. **Task 1: Deliver generated Muhtari PCM through the live relocated macOS host** — `cb4f3dd` (`feat`)
2. **Task 2: Reject incomplete live-audio smoke results before the app reports success** — `0d1f211` (`test`), `88b6106` (`fix`)

**Plan metadata:** separate summary/state commit after roadmap and requirement updates.

## Files Created/Modified

- `tests/installed-macos-host/LFAudioBufferPool.{h,c}` — bounded C-only slot ownership, generation tokens, and drop accounting.
- `tests/installed-macos-host/LFAudioOutput.{h,m}` — private AVAudioEngine/AVAudioPlayerNode output and retained scheduled buffers.
- `tests/installed-macos-host/LFHostSession.m` — exact-count PCM copy/scheduling and audio-aware close order.
- `tests/installed-macos-host/main.m`, `run-native-smoke.sh`, and cleanup controls — live completion, format, stop, and exact-instance cleanup checks.
- `tests/installed-macos-host/native-app-bundle-preflight.sh` and `tests/installed-consumer/relocate-consumer.sh` — no-launch audit and preservation of the exact failing bundle/evidence.
    - `tests/installed-macos-host/native-smoke-supervisor.m` — privacy-safe LaunchServices error domain/code reporting.

## Decisions Made

- Used the existing Apple system framework rather than adding a package dependency or public SDK surface.
- Kept the output pool and startup-prime values provisional. The smoke reports system-path completion only; it does not claim physical speaker audibility.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Added exact-bundle diagnostics to unblock the required live run**
- **Found during:** Task 1 live verification
- **Issue:** LaunchServices failed inside the workspace sandbox before returning an app instance; earlier failures had not preserved the exact relocated bundle.
- **Fix:** Added a read-only bundle preflight, negative controls, complete `NSError` reporting, and preservation of the exact bundle/audit on future failures. The same retained bundle passed in the focused out-of-sandbox smoke and in the canonical run. The sandbox-boundary explanation is an inference; no app-bundle code change was identified.
- **Files modified:** `tests/installed-consumer/relocate-consumer.sh`, `tests/installed-macos-host/native-app-bundle-preflight.sh`, `tests/installed-macos-host/test-native-app-bundle-preflight.sh`, `tests/installed-macos-host/native-smoke-supervisor.m`
- **Verification:** Focused smoke and final `./scripts/check.sh` passed on macOS 26.6.2 arm64.
- **Committed in:** `0d1f211`

**2. [Rule 2 - Privacy] Kept LaunchServices error logs free of private paths**
- **Found during:** Task 2 review
- **Issue:** Printing the full `NSError.userInfo` could include the temporary bundle URL.
- **Fix:** Log only the error domain/code and underlying error domain/code; omit description and userInfo values.
- **Files modified:** `tests/installed-macos-host/native-smoke-supervisor.m`
- **Verification:** Final `./scripts/check.sh` passed; failure reports preserve only sanitized path evidence.
- **Committed in:** `88b6106`

**3. [Rule 1 - Test timing] Extended the bounded exact-instance exit observation**
- **Found during:** Task 2 canonical rerun
- **Issue:** The app wrote a valid result, but the runner's 5-second wait expired just before the supervisor reported the exact instance as terminated.
- **Fix:** Allow a bounded 20-second observation window, still below the existing 120-second CTest timeout.
- **Files modified:** `tests/installed-macos-host/run-native-smoke.sh`
- **Verification:** Final `./scripts/check.sh` passed with the relocated app smoke and lifecycle suite.
- **Committed in:** `88b6106`

**Total deviations:** 3 auto-fixed (Rule 3 blocking, Rule 2 privacy, Rule 1 test timing)
**Impact on plan:** Added diagnostics and a bounded app-exit observation needed for reliable live acceptance; no dependency, bundle identity, or product scope change.

## Issues Encountered

LaunchServices attempts from the workspace sandbox returned an error before app startup. A speculative `LSRegisterURL` probe also failed before app open and was removed. The retained bundle passed preflight and the same smoke passed outside the workspace sandbox; this remains an inference. One canonical rerun then showed the smoke's 5-second exact-instance termination wait was too short, although cleanup subsequently observed termination. After extending that bounded wait, the canonical run passed.

## User Setup Required

None - no external service configuration required.

## Self-Check: PASSED

- Summary and execution-status artifacts exist at the expected phase paths.
- All three task commits are ancestors of the recorded plan head.
- Structured coverage classifies both Plan 08-01 deliverables as automated passes.
- The final canonical report and parser-control results are present in the recorded verification artifacts.

## Next Phase Readiness

Plan 08-01's live output and smoke protocol are passing. Plan 08-02 remains necessary for deterministic pool/manual-render tests, identity-bound audio evidence, and the audio-active close race. Evidence is local macOS arm64 only; physical speaker audibility and bounded close for a hung trusted core call are not claimed.

---
*Phase: 08-native-audio-output*
*Completed: 2026-11-03*

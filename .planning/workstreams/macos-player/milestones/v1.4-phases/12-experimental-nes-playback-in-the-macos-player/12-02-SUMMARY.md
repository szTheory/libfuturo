---
phase: 12-experimental-nes-playback-in-the-macos-player
plan: "02"
subsystem: macos-player
tags: [macOS, AppKit, Nesturbator, NES, input, audio]

requires:
  - phase: 12-experimental-nes-playback-in-the-macos-player
    provides: Plan 12-01's exact Nesturbator package route and installed-session oracle
provides:
  - Bounded NES content admission and typed retry feedback
  - Fixed NES keyboard mapping through the installed host
  - Supervised AppKit playback, audio, picker-error and retry journeys
affects: [macos-player, phase-12]

actuals:
  tokens: 22475
  tasks: 3
  commits: 2
plan_head_before: 3ac63efb3af3b0dcbe81d86d5e209c0b16dac165
plan_head_after: dc1c827fe587ebc2726a37ec2cd573e021c4f3ea

tech-stack:
  added: []
  patterns:
    - Generated scratch fixtures exercise public APIs and the normal AppKit picker without storing ROM bytes
    - Native audio readiness is polled within a bounded window before the test closes the app

key-files:
  created: []
  modified:
    - src/macos-host/LFHostApplication.m
    - tests/installed-macos-host/LFContentTests.m
    - tests/installed-macos-host/LFHostAudioTests.m
    - tests/installed-macos-host/LFHostInputTests.m
    - tests/installed-macos-host/CMakeLists.txt
    - tests/installed-macos-host/run-native-smoke.sh

key-decisions:
  - Keep the v0.1.15 macOS arm64 NES route experimental and use generated private scratch fixtures only.
  - Wait for the final output object's valid format, lock-free atomics and played-buffer evidence before closing the native journey.
  - Preserve overlapping first-wave host changes and leave Task 3 implementation hunks uncommitted rather than force a mixed commit.

patterns-established:
  - Native picker journeys run under the supervised background harness with bounded result and termination waits.
  - Error feedback is validated by fixed category copy and privacy sentinels, while generated ROM bytes stay in scratch.

requirements-completed: [PLAYER-01, PLAYER-02, PLAYER-03]

coverage:
  - id: D1
    description: NES admission limits and generated malformed, unsupported, oversized and profile-mismatch cases
    requirement: PLAYER-01
    verification:
      - kind: integration
        ref: "LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 ./scripts/check-macos-player.sh --tests '^(host_content|host_nes_(admission|session|display|timing))$'"
        status: pass
    human_judgment: false
  - id: D2
    description: Fixed NES key masks and installed-session input behavior
    requirement: PLAYER-03
    verification:
      - kind: unit
        ref: "LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 ./scripts/check-macos-player.sh --tests '^(host_input|host_nes_input)$'"
        status: pass
    human_judgment: false
  - id: D3
    description: Generated fixture playback through the AppKit picker, public API frame oracle and native audio output
    requirement: PLAYER-02
    verification:
      - kind: automated_ui
        ref: "LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 ./scripts/check-macos-player.sh --tests '^native_nes_(playback|interaction)$'"
        status: pass
      - kind: integration
        ref: "LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 ./scripts/check-macos-player.sh --tests '^host_nes_audio$'"
        status: pass
    human_judgment: false
  - id: D4
    description: Typed errors, dismissal and retry work through the native application and keep the selected path out of evidence
    requirement: PLAYER-01
    verification:
      - kind: automated_ui
        ref: "native_nes_interaction: four typed alerts, retry, privacy sentinel check and confirmed app termination"
        status: pass
    human_judgment: false
  - id: D5
    description: Replacement picker cancellation and held-input cleanup pass through the real native cancellation response
    requirement: PLAYER-05
    verification:
      - kind: automated_ui
        ref: "final native_nes_interaction run: replacement-cancel=native-callback,session,picture,audio,focus=preserved; replacement-input=nes-a-held then released-at-boundary"
        status: pass
    human_judgment: false
    rationale: "The final host-capable Plan 12-05 run verified the real AppKit callback and held-input release; see the final 39/39 suite evidence."

duration: 115min
completed: 2026-12-07
status: complete
---

# Phase 12 Plan 02: Experimental NES AppKit Journey Summary

**Generated NES content now opens through the installed AppKit route, with bounded admission, fixed input tests, native frame/audio evidence, and supervised retry coverage.**

## Performance

- **Duration:** 115 min
- **Started:** 2026-12-07T06:51:04Z
- **Completed:** 2026-12-07T08:45:53Z
- **Tasks:** 3
- **Files modified:** 6 plan-owned files

## Accomplishments

- Added generated-fixture evidence for the NES admission boundary and distinct malformed, unsupported, oversized and profile-mismatch outcomes.
- Verified the fixed NES key map and installed-session route using the focused input tests.
- Added native audio format/capacity checks and supervised AppKit playback/retry journeys. The playback test matched the independent public API frame oracle and confirmed scheduled audio without storing ROM data.
- Reworked the interaction test to wait, within its existing deadline, for the final output instance's device format, lock-free callback atomics and played-buffer evidence before app shutdown.

## Task Commits

1. **Task 1: Reject invalid NES files at the right boundary** — `5527c08` (`feat(12-02)`)
2. **Task 2: Connect the fixed NES map and release held keys** — `dc1c827` (`feat(12-02)`)
3. **Task 3: Verify native playback, audio bounds and picker recovery** — implementation is present in the worktree but was not committed.

Task 3's changes overlap the pre-existing first-wave host/profile edits. The plan-specific temp-index patch did not apply to HEAD without those prerequisite hunks, so I left the implementation unstaged instead of mixing first-wave work into this plan commit.

## Files Created/Modified

- `src/macos-host/LFHostApplication.m` — native NES picker, presentation/accessibility assertions, replacement cleanup and bounded audio-ready shutdown.
- `tests/installed-macos-host/LFContentTests.m` — generated NES admission boundary cases.
- `tests/installed-macos-host/LFHostInputTests.m` — installed-session NES input assertions.
- `tests/installed-macos-host/LFHostAudioTests.m` — signed 16-bit mono 48 kHz format, 799-sample limit and invalid-format checks.
- `tests/installed-macos-host/CMakeLists.txt` — focused NES and supervised native test registration.
- `tests/installed-macos-host/run-native-smoke.sh` — private generated fixtures, supervised native journeys and privacy checks.

The Task 3 implementation remains uncommitted in `src/macos-host/LFHostApplication.m`, `tests/installed-macos-host/LFHostAudioTests.m`, `tests/installed-macos-host/CMakeLists.txt` and `tests/installed-macos-host/run-native-smoke.sh`. These files also carry pre-existing first-wave edits; they were preserved as-is.

## Verification

- `cmake --build build/macos-player-nes --target installed_macos_host --parallel 2` — passed.
- `git diff --check` and `sh -n tests/installed-macos-host/run-native-smoke.sh` — passed.
- `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 ./scripts/check-macos-player.sh --tests '^host_nes_audio$'` — passed via the approved native CoreAudio route.
- `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 ./scripts/check-macos-player.sh --tests '^native_nes_(playback|interaction)$'` — both supervised native tests passed; the last run confirmed exact app termination and cleaned its own scratch directory.
- Admission and input CTests for Tasks 1 and 2 passed in their focused runs.

The restricted sandbox could not initialize the host's native AudioToolbox path; the narrowly scoped CoreAudio test run succeeded with the approved escalation. This is an execution-environment boundary, not a product failure.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Wait for native audio evidence before declaring retry success**
- **Found during:** Task 3
- **Issue:** The interaction oracle sampled output state on the first neutral frame, before the new AVAudioEngine had published a device format and lock-free callback evidence.
- **Fix:** Keep the native app open and poll for the existing bounded interval until the final output instance reports valid format, lock-free atomics and a played buffer.
- **Files modified:** `src/macos-host/LFHostApplication.m`
- **Verification:** The combined `native_nes_playback|native_nes_interaction` CTests passed.
- **Committed in:** Not committed; overlaps the pre-existing first-wave host changes.

## Known Limitations

- The initial idle picker cancellation reached AppKit's completion handler. During live replacement, `[NSOpenPanel cancel:nil]` did not deliver a completion within one second; the harness logged `completion-fallback`, ordered the sheet out and invoked the shared completion path. The run therefore verifies the application's cancellation/recovery state handling but **does not prove that a second native Cancel response was delivered**.
- The interaction test clears the input state during replacement, but it does not press and hold a NES key immediately before replacement. The installed input tests cover the mapping and focus/release logic separately; the interaction-level held-key cleanup assertion remains unverified.
- The native NES journey checks the minimum window size, but does not exercise full-screen geometry with a long basename.
- Three older test scratch directories were retained because their supervisor files report `unknown`: `libfuturo-host-smoke.LNthd0`, `libfuturo-host-smoke.UK2QLq` and `libfuturo-host-smoke.dhajVm`. Scratch from runs with confirmed `terminated` status was removed. The latest successful supervised run confirmed its own app exited.

At this plan's original run, the replacement Cancel callback and held-key injection were not yet verified, so its historical run correctly recorded an evidence gap. Plan 12-05 later requalified the final source and v0.1.20 candidate: the host-capable `native_nes_interaction` test passed with a native replacement-cancel callback, preserved session/picture/audio/focus, an NES A key held through replacement and released at the transition boundary, and the full-screen/long-basename checks. PLAYER-05 is now covered by final agent-run evidence.

## Next Phase Readiness

The playback and audio path is available for local experimental dogfooding. Plan 12-03 and Plan 12-05 subsequently completed the phase. The final host-capable app suite confirmed the native replacement-cancel callback, held-key release, install and readback; see `12-05-SUMMARY.md` and the final evidence files.

## Self-Check: PASSED

- Summary file exists at the planned path.
- Task commits `5527c08` and `dc1c827` are ancestors of HEAD.
- The measured plan commit count is 2, from `3ac63ef` through `dc1c827`.

---
*Phase: 12-experimental-nes-playback-in-the-macos-player*
*Completed: 2026-12-07*

---
phase: pal-host-runtime-and-presentation
plan: "02"
subsystem: audio
tags: [macos, objective-c, avfaudio, pal, testing]

requires:
  - phase: pal-host-runtime-and-presentation
    provides: Validated PAL profile capacity and configured API 8 host build from Plan 01.
provides:
  - Profile-capacity bounded audio pool and AVAudio buffers
  - PAL 962/963 and API 7 801/802 sample-boundary checks
  - PAL-sized callback drain coverage during output shutdown
affects: [01-03, PAL-06, PAL-08]

actuals:
  tokens: null # Not measured; the no-Git boundary prevented diff-based sizing.
  tasks: 2
  commits: 0

tech-stack:
  added: []
  patterns:
    - Audio pool capacity is explicit per instance and derived from the selected host profile build.
    - Session profile validation cross-checks the audio output's configured capacity.
    - Completion-callback blocking is available only through an audio-test seam.

key-files:
  created: []
  modified:
    - scripts/check-macos-player-pal.sh
    - src/macos-host/LFAudioBufferPool.h
    - src/macos-host/LFAudioBufferPool.c
    - src/macos-host/LFAudioOutput.h
    - src/macos-host/LFAudioOutput.m
    - src/macos-host/LFHostSession.m
    - tests/installed-macos-host/CMakeLists.txt
    - tests/installed-macos-host/LFAudioOutputTesting.h
    - tests/installed-macos-host/LFHostAudioTests.m

key-decisions:
  - "Compile the PAL audio test target separately so the API 7 control stays at 801 samples."
  - "Run AVFAudio integration checks outside the restricted sandbox after its component factory aborts in-sandbox."

patterns-established:
  - "A pool rejects claims above its configured maximum before copying or scheduling audio."
  - "Shutdown waits for an admitted completion callback before reconciling and releasing slots."

requirements-completed: [PAL-06]

coverage:
  - id: D1
    description: "PAL audio output accepts and renders 962 samples and refuses 963; API 7 accepts 801 and refuses 802."
    requirement: PAL-06
    verification:
      - kind: integration
        ref: "host_audio_pal and host_audio"
        status: pass
      - kind: integration
        ref: "./scripts/check-macos-player-pal.sh --build"
        status: pass
    human_judgment: false
  - id: D2
    description: "The PAL-sized completion callback drains before audio storage is reconciled on stop."
    requirement: PAL-08
    verification:
      - kind: integration
        ref: "host_audio_pal maximum-capacity callback close case"
        status: pass
    human_judgment: false

duration: not-recorded
completed: 2026-11-19
status: complete
---

# Plan 02: PAL audio capacity and callback drain

**The native audio path now accepts the selected profile's exact packet limit and drains PAL-sized callbacks before releasing storage.**

## Accomplishments

- Replaced the global 801-frame pool limit with an explicit configured maximum per audio pool and output.
- Sized AVAudio buffers and manual rendering from the profile-specific maximum; the PAL product target uses 962 and the API 7 control remains at 801.
- Added tests proving 961/962 are accepted and 963 rejected for PAL, and 800/801 accepted and 802 rejected for API 7.
- Added a test-only callback barrier that holds a 962-sample completion callback while stop waits, then verifies callback and slot counts reconcile to zero.
- Split the PAL audio test target from the API 7 target so the API 7 control is not accidentally selected from the PAL build directory.

## Verification

- The PAL runner passed its shell syntax check.
- `./scripts/check-macos-player-pal.sh --configure` — passed against the existing pinned API 8 cache/prefix; regenerated the 16,512-byte fixture with SHA-256 `783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256` and compiled `host_audio_pal`.
- `./scripts/check-macos-player-pal.sh --tests 'host_audio'` — its first in-sandbox run could not construct AVAudioPlayerNode (`comp != nullptr`); it also selected an API 7 test binary absent from the PAL build, which was corrected by profile-specific CTest registration.
- `ctest --test-dir build/macos-player-pal/host --output-on-failure --no-tests=error -R '^host_audio_pal$'` — passed 1/1 outside the restricted sandbox.
- API 7 `host_audio` was rebuilt from current sources and passed 1/1 outside the restricted sandbox.
- `./scripts/check-macos-player-pal.sh --build` — passed 3/3 outside the restricted sandbox: PAL session, PAL timing, and PAL audio. The PAL runner also passed its shell syntax check and explicitly reported the canonical API 8 route as unrun.

## Deviations and remaining limits

- AVFAudio component creation aborts inside the restricted sandbox before assertions execute. The same PAL and API 7 tests passed in one bounded out-of-sandbox run each; these are environment-limited in-sandbox failures, not product failures.
- The canonical `check-muhtari-api8.sh` source/relocation route remains unrun because it invokes Git and the maintainer's no-Git boundary remains active. This plan's host checks use the existing validated API 8 cache and installed prefix.
- This plan proves the audio side of PAL-08 shutdown. App-level LaunchServices close/quit remains for Plan 03, so PAL-08 is not yet complete at the milestone level.
- No Git commands, commits, installs, hosted CI, releases, or sibling-repository operations were performed. No dependencies were added.

## Next plan readiness

Plan 01-03 can proceed with profile-specific audio capacity and callback teardown in place. It still needs the visible 320×292 PAL presentation, supported-only controls and explicit capability guidance, plus API 7 UI regression evidence.

## Self-Check: PASSED

- This summary exists and records the exact integrated PAL suite result.
- The PAL audio boundary, maximum-size callback drain, and API 7 control all passed.
- No test stubs or placeholder markers were found in the audio implementation and test files.
- Git-based commit verification was intentionally not run under the maintainer's no-Git boundary.

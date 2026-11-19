---
phase: quick-261115-xbn
plan: "01"
subsystem: input
tags: [macos, atari-7800, proline, keyboard]
requires: []
provides:
  - API 7 defaults to two-button ProLine input on both controller ports.
  - X/G and Space/F reach independently verified guest-visible fire pins.
  - Native macOS controls and documentation describe the right/left fire bindings.
affects: [macos-player, muhtari-profile, native-host-input]
actuals:
  # Counted targeted diff bytes / 4; overlapping pre-existing shared hunks are included.
  tokens: 37444
  tasks: 3
  # Task instructions prohibited commits in this shared working tree.
  commits: 0
tech-stack:
  added: []
  patterns:
    - Generated guest program reads each ProLine pin and encodes its active-low state in raw video.
    - Native input is verified through a fresh installed-core session, not only sampled-mask echo.
key-files:
  created:
    - tests/installed-consumer/muhtari_two_button_fixture.h
  modified:
    - src/muhtari_adapter.c
    - src/macos-host/LFInputState.m
    - tests/installed-macos-host/LFHostInputTests.m
    - docs/muhtari-profile.md
    - docs/native-macos-host.md
key-decisions:
  - "Keep the historical API 7 configuration identifier while documenting its promoted two-button ProLine topology."
  - "Preserve API 8 masks and the API 7 battery diagnostic's joystick/SaveKey topology."
patterns-established:
  - "Assert controller behavior at the guest-visible pin boundary with generated content."
requirements-completed: [INPUT-01, DOC-01]
coverage:
  - id: D1
    description: Both fire buttons on both ports reach their guest-visible ProLine pins, including simultaneous holds and release.
    requirement: INPUT-01
    verification:
      - kind: integration
        ref: "ctest --test-dir build/macos-player-sdk -R '^(muhtari_session|muhtari_load_refusals|muhtari_frame_boundaries)$'"
        status: pass
      - kind: automated_ui
        ref: "./scripts/check-macos-player.sh --tests '^(host_input|host_input_session|native_open_retry)$'"
        status: pass
    human_judgment: false
  - id: D2
    description: User-facing controls and Muhtari topology documentation match the implemented bindings and retain the title-qualification limit.
    requirement: DOC-01
    verification:
      - kind: unit
        ref: "./scripts/check-macos-player.sh --docs"
        status: pass
      - kind: unit
        ref: "cmake -DPROJECT_ROOT=. -P cmake/ValidateMuhtariDocs.cmake"
        status: pass
    human_judgment: false
duration: "not measured; execution continued after context compaction"
completed: 2026-11-16
status: complete
---

# Quick 261115-xbn Summary: Expose Atari 7800 Button 2 on Both Ports

**API 7 now drives both ProLine fire buttons on both ports, with X/G native bindings verified through generated guest code.**

## Accomplishments

- Promoted the API 7 default from one-button joystick to ProLine on both ports and expanded its input mask to `0x1F3F3`. Button 1 remains right fire; Button 2 is left fire. API 8 and the battery diagnostic retain their prior masks and device selections.
- Added X and G for left fire while retaining Space and F for right fire, R for Reset, and existing directional controls. Native tests cover independent presses, simultaneous holds, releases, and focus loss.
- Added a generated 7800 fixture that reads all four active-low pins and encodes each result in deterministic guest-visible raw video. Source consumer and native installed-session checks exercise all 16 combinations; the existing fixture and startup/PCM oracle remain unchanged.
- Updated the visible macOS footer, accessible control help, profile guide, and native host guide. Commando and Double Dragon actions are described from their manuals as guidance; no retail-title compatibility claim is made.

## Verification

- `./scripts/check-macos-player.sh --docs` — passed.
- `./scripts/check-macos-player.sh --build` — passed, including product-only build, installed-consumer checks, notices, content-free checks, and local install.
- `ctest --test-dir build/macos-player-sdk --no-tests=error -R '^(muhtari_session|muhtari_load_refusals|muhtari_frame_boundaries)$' --output-on-failure` — 3/3 passed.
- `./scripts/check-macos-player.sh --tests '^(host_input|host_input_session|native_open_retry)$'` — 3/3 passed. The LaunchServices test required running outside filesystem isolation; the restricted run returned `kLSNoExecutableErr`, while the same test passed outside isolation with the bundle executable and metadata verified.
- `cmake -DPROJECT_ROOT=. -P cmake/ValidateMuhtariDocs.cmake` — API 7, API 8, and API 8 PAL documentation contracts passed.
- `git diff --check HEAD` over task-touched tracked paths — passed. The new generated fixture also has no whitespace errors.
- Negative control: temporarily removed only the new Button 2 mapping, rebuilt `muhtari_session`, and ran its test. The generated guest-pin check failed on the left-fire-only case (`expected 0x42`, observed `0x40`). The mapping was restored immediately, then the complete focused build and tests above passed.
- Local install hook: `macos_player_install: result=pass location=~/Applications/LibFuturo.app`. The product GUI was not manually launched, and no private game path or bytes were used.

## Files Created or Modified

- Created `tests/installed-consumer/muhtari_two_button_fixture.h`.
- Modified the public input mask and Muhtari adapter, macOS key/session/application code, installed consumer and host input tests, profile assertions, documentation, and their CTest/output contracts.
- Synchronized exact changed-output markers in `scripts/check.sh`, `cmake/ValidateRequiredResults.cmake`, `cmake/ExpectMuhtariOracleFailure.cmake`, `cmake/CheckMacOSHostEvidence.cmake`, and `tests/installed-consumer/relocate-consumer.sh` so the existing verification contracts match the updated markers and counts. These small additions were necessary test-contract dependencies outside the plan's initial file list.

## Issues Encountered

- The first restricted `native_open_retry` run could not launch its test bundle through LaunchServices. Re-running the same test outside filesystem isolation passed; this did not require a source change.
- The build hook initially could not stage the per-user application under filesystem isolation. The authorized final build was run with the required filesystem access and installed successfully.

## Deferred Limitation

The generated fixture proves keyboard-to-core-to-ProLine-pin behavior, and the docs cite the manuals for named-game actions. Retail Commando and Double Dragon gameplay was not used as a compatibility test.

## Shared Working Tree

All changes and this summary remain uncommitted, as instructed for the shared working tree. No staging, commits, branch changes, resets, cleans, or unrelated workstream state updates were made. The `actuals.tokens` count is the measured targeted diff size divided by four; it includes pre-existing hunks in shared files that overlapped this task, so it should not be interpreted as an isolated estimate of this task's authored text.

## Task Commits

None. Task instructions explicitly prohibited commits in the shared main working tree.

## Next Step

No action is required to complete this task. Title-specific dogfooding remains a separate future check if the maintainer wants to qualify retail game behavior.

---
*Quick task: 261115-xbn*
*Completed: 2026-11-16*

## Self-Check: PASSED

- The summary exists at the required task path, and whitespace checking produced no errors.
- All three planned tasks are implemented and the recorded final verification commands passed.
- No task commits are expected because shared-tree commit operations were explicitly prohibited.

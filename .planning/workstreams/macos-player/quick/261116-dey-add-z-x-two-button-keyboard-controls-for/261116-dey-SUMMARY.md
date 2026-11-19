---
phase: quick-261116-dey
plan: "01"
subsystem: macos-host
tags: [macos, atari-7800, controls]
requires: []
provides:
  - Player 1 Z/X right- and left-fire bindings, with Space retained as a right-fire alias.
  - Input-state and installed-session coverage for Z, X, Space, releases, and focus clearing.
  - Matching visible, accessible, and documented control guidance.
affects: [macos-player]
requirements-completed: []
actuals:
  tasks: 1
  commits: 0
key-files:
  created:
    - .planning/workstreams/macos-player/quick/261116-dey-add-z-x-two-button-keyboard-controls-for/261116-dey-SUMMARY.md
    - .planning/workstreams/macos-player/quick/261116-dey-add-z-x-two-button-keyboard-controls-for/261116-dey-tdd-red.json
  modified:
    - src/macos-host/LFInputState.m
    - src/macos-host/LFHostApplication.m
    - tests/installed-macos-host/LFInputTests.m
    - tests/installed-macos-host/LFHostInputTests.m
    - docs/native-macos-host.md
    - scripts/check-macos-player.sh
key-decisions:
  - Prefer a recognized typed letter and use its physical key position as fallback, so alternate layouts keep working when a physical key code overlaps a newly mapped key.
coverage:
  - id: Q1
    description: Player 1 can use Z and X independently or together; Space continues as right-fire alias, with focus-loss clearing and unchanged Player 2/Reset behavior.
    requirement: "Focused macOS player keyboard-controls fix."
    verification:
      - kind: test
        ref: "TAP RED record 261116-dey-tdd-red.json passed gsd check tdd-red-evidence; GREEN ./build/macos-player/host_input passed 9/9 assertions."
        status: pass
      - kind: integration
        ref: "./scripts/check-macos-player.sh --tests '^(host_input|host_input_session|native_open_retry)$': host_input and host_input_session passed; `./scripts/check-macos-player.sh --tests '^(native_open_retry)$'` passed outside filesystem isolation."
        status: pass
      - kind: integration
        ref: "The --build product and host targets compiled; its local installer step was sandbox-denied. Running scripts/install-macos-player-local.sh with approved external access installed ~/Applications/LibFuturo.app successfully."
        status: pass
      - kind: documentation
        ref: "./scripts/check-macos-player.sh --docs and scoped git diff --check passed."
        status: pass
    human_judgment: false
completed: 2026-11-16
status: complete
---

# Quick 261116-dey: Z/X Atari 7800 Fire Controls

Player 1 now uses **Z for right fire** and **X for left fire**. Space remains an equivalent right-fire alias; Player 2 and Reset bindings are preserved.

## Accomplishments

- Mapped physical key code 6 and typed `z` to Player 1 Button 1, while retaining X on Button 2 and Space on Button 1.
- Added tests for physical and typed Z, simultaneous Z/X, independent release, Space composition, and first-responder/window/application focus clearing.
- Extended the generated two-button guest session to prove Space reaches right fire and Z/X reach the expected combined input state.
- Updated both footer strings, accessibility help, the native guide, manual examples, and the documentation assertions.
- Kept Player 2 F/G, Reset R/Command-R, and the public input masks unchanged.

## Verification

The new TAP assertion failed for the intended missing-Z behavior in RED; the project classifier returned `RED_EVIDENCE_OK`. After implementation, `host_input` passed 9/9 assertions and `host_input_session` passed. The product and installed-host targets compiled, the documentation check passed, and scoped whitespace validation passed.

The initial restricted `native_open_retry` run returned `kLSNoExecutableErr` from LaunchServices. The same focused check passed outside filesystem isolation; its CTest log records the test window closed and the harness exited. No app processes remained afterward.

The build's documented local installer initially could not create its staging directory under `~/Applications` from the workspace sandbox. Running the installer with the required external access succeeded: `macos_player_install: result=pass location=~/Applications/LibFuturo.app`. The installed executable SHA-256 matches the product-only build; the app was not launched.

## Remaining Limits

No game ROM was used in this task. Automated input and installed-session checks passed; no extra title-specific game run was needed. The shared tree was preserved without staging or committing; the summary and RED record remain uncommitted.

## Self-Check: PASSED

The plan, RED evidence, summary, and all six implementation files exist. The new summary and RED record contain no trailing whitespace. No task commit was expected or created under the shared-tree instruction.

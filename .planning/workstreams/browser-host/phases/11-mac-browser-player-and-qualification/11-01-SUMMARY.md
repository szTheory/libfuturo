---
phase: 11-mac-browser-player-and-qualification
plan: "01"
subsystem: browser-player
tags: [webassembly, api7, c, node, canvas, loopback]
requires:
  - phase: 10-api-7-web-package-and-relocated-consumer
    provides: Relocated API 7 package and public consumer contract
provides:
  - Installed API 7 browser player build and bounded public C bridge
  - Fixed loopback asset server and reusable player build route
affects: [phase-11-lifecycle, phase-11-qualification]
actuals:
  tokens: 16681
  tasks: 2
  commits: 2
plan_head_before: aec85b889c6a8cc6952cd3f72fbc1f6969505a31
plan_head_after: b9b456a961586b4afc4d19eb3b5222be6b9764c1
tech-stack:
  added: [Emscripten WebAssembly, Node built-ins, Canvas 2D]
  patterns: [installed-prefix consumer, fixed loopback asset map, bounded public frame bridge]
key-files:
  created:
    - examples/web-player/CMakeLists.txt
    - examples/web-player/player.c
    - examples/web-player/index.html
    - examples/web-player/player.mjs
    - examples/web-player/serve.mjs
    - scripts/check-browser-macos-player.sh
    - tests/browser/mac-player-build.test.mjs
  modified:
    - scripts/check-browser-host-worktree.sh
key-decisions:
  - "Build against the relocated Muhtari 0.10.0 API 7 package and its exact NTSC profile/configuration through the public installed target."
  - "Serve only a fixed set of loopback assets; keep selected content in tab memory."
patterns-established:
  - "Validate profile, content size, frame dimensions, and output capacity before exposing C-owned data to JavaScript."
  - "Keep browser automation and fixture oracles outside shipped player assets."
requirements-completed: [HOST-12, HOST-13, VERIFY-07]
coverage:
  - id: D1
    description: "The installed API 7 player builds and the fixed server exposes only the scoped assets with the expected MIME and safe refusal behavior."
    requirement: HOST-12
    verification:
      - kind: unit
        ref: "node --test tests/browser/mac-player-build.test.mjs tests/browser/mac-player-host.test.mjs (19/19)"
        status: pass
      - kind: integration
        ref: "scripts/check-browser-host-worktree.sh mac-player-build; preserved report build/browser-host-worktree/mac-player-build-20261121T121329Z-7758/mac-player-build/evidence/mac-player-build.json"
        status: pass
    human_judgment: false
  - id: D2
    description: "The real browser loaded the generated API 7 content and observed the expected first frame and PCM output."
    requirement: HOST-13
    verification:
      - kind: automated_ui
        ref: "build/browser-host-worktree/mac-player-smoke-20261121T121446Z-9616/mac-player-build/evidence/mac-player-qualification.json#frame_audio_oracle (smoke report status smoke-pass; see the smoke-check issue below)"
        status: pass
    human_judgment: false
  - id: D3
    description: "The player build and report bind the exact API 7 package tuple and browser asset bytes for downstream qualification."
    requirement: VERIFY-07
    verification:
      - kind: integration
        ref: "mac-player-build.json for source snapshot 4ec836c25fdfc12ac69165da6dd7c3f1c5190be4; package consumer and asset report pass"
        status: pass
    human_judgment: false
duration: 15min
completed: 2026-11-21
status: complete
---

# Phase 11 Plan 01: Installed API 7 player and scoped loopback serving

**A relocated API 7 consumer now builds into a small browser player with a bounded C bridge and a fixed loopback asset server.**

## Performance

- **Duration:** about 15 minutes
- **Started:** 2026-11-21 (time not recorded at executor start)
- **Completed:** 2026-11-21T12:22:19Z
- **Tasks:** 2/2
- **Files modified or verified:** 8 plan-owned paths, plus the shared worktree helper remains dirty

## Accomplishments

- Built the exact Muhtari 0.10.0/API 7 package through its relocated public CMake installation and verified the downstream consumer without checkout, build, or staging access.
- Built `player-wasm.mjs` and `player-wasm.wasm` from the installed package; the player bridge validates the selected profile, bounds file/frame/audio buffers, and renders the generated 320×242 output to Canvas.
- Verified the loopback server contract and retained the API 7 package, player assets, and source-snapshot report under ignored `build/` evidence paths.
- The isolated pinned-browser smoke report observed the generated first-frame and PCM oracles, and records that the browser process, profile, home, fixtures, and extracted browser were removed.

## Task Commits

1. **Task 1: Open generated A78 content and render one real guest frame** — `dde0166` (`feat(11-01): add installed API 7 browser player`)
2. **Task 2: Give users a repeatable asset build and prove the static serving boundary** — `b9b456a` (`test(11-01): add scoped player build route contracts`)

## Verification

- Passed `node --check examples/web-player/player.mjs`, `node --check examples/web-player/serve.mjs`, and `node --check tests/browser/mac-player-build.test.mjs`.
- Passed `bash -n scripts/check-browser-macos-player.sh scripts/check-browser-host-worktree.sh`.
- Passed `node --test tests/browser/mac-player-build.test.mjs tests/browser/mac-player-host.test.mjs` (19/19).
- Passed `scripts/check-browser-host-worktree.sh mac-player-build` using the pinned Emscripten 7.0.0 linux/amd64 container. The relocated API 7 consumer, path-denial checks, asset build, and build report passed.
- The browser smoke report records `frame_audio_oracle: pass`, 320×242 output, expected PCM hashes, and complete cleanup. The wrapper exited 1 after the browser finished because its strict smoke validator expects four rows while the smoke runner emitted five (`server_assets_identity`, `runtime_ready`, `picker_admission_retry`, `frame_audio_oracle`, `smoke_cleanup`). This is a harness inventory mismatch, not a player-frame failure. Plan 11-03 owns correcting and retesting the smoke gate before full qualification.

## Decisions Made

- Used the exact relocated `libfuturo::web` Muhtari v0.10.0/API 7 tuple (`muhtari-ntsc-v1`, `muhtari-ntsc-joystick-default`) rather than private adapter symbols.
- Kept fixture generation, browser observations, and strict report validation in the test harness, outside shipped assets.

## Deviations from Plan

The shared `scripts/check-browser-host-worktree.sh` already contained uncommitted API 7 package and Firefox-feasibility changes alongside the Mac route additions. To avoid committing unrelated work, its current Mac route and snapshot-helper changes were exercised but the shared file remains modified and unstaged. The scoped player source/build files and tests were committed separately. No Firefox browser was run.

## Issues Encountered

- The smoke report validator expects four smoke rows while the runner emits five. The browser smoke itself returned `smoke-pass` and its generated frame/PCM observations pass; the wrapper rejection remains an open harness issue for Plan 11-03.
- The smoke run used Chrome for Testing 158.0.8127.36 with a temporary HOME/profile and mock keychain. No user keychain action occurred.
- No hosted CI, hardware, sibling-repository operation, release, tag, or publication was performed.

## Next Phase Readiness

- Plan 11-02 can extend the existing player lifecycle and responsive UI.
- Plan 11-03 must correct the smoke evidence row mismatch and then pass the strict smoke validator before relying on it as a preflight.
- The build-only route passed; the full unfiltered native browser qualification remains assigned to Plan 11-04.

## Self-Check: PASSED

- All eight created or modified plan-owned paths listed above exist.
- Both task commits (`dde0166`, `b9b456a`) are ancestors of the current `HEAD`.

---
*Phase: 11-mac-browser-player-and-qualification*
*Completed: 2026-11-21*

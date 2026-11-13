---
phase: 01-product-a78-playback-app
plan: "02"
subsystem: native-macos-host
tags: [macos, appkit, cmake, audio, display, a78]

requires:
  - phase: 01-product-a78-playback-app
    provides: Initial product app/session target and native host checks from Plan 01
provides:
  - Single product-owned display and audio source manifest
  - Standalone installed-package player build and focused checker
  - Product notice resources, picker-only user guide, and relocated documentation contract check
affects: [01-product-a78-playback-app, native-macos-release]

actuals:
  tokens: 9017
  tasks: 3
  commits: 3
  plan_head_before: 60bb862c5ab6c335dbba5ba42d210ca7c4689b85
  plan_head_after: 93886ba12c178e18dd50007428d26ab9e01577b9

tech-stack:
  added: []
  patterns:
    - Shared production source manifest consumed by product and test targets
    - Standalone product target links the installed public package only
    - Explicit allowlist for notices copied into the app bundle

key-files:
  created:
    - scripts/check-macos-player.sh
  modified:
    - src/macos-host/CMakeLists.txt
    - tests/installed-macos-host/CMakeLists.txt
    - tests/installed-consumer/relocate-consumer.sh
    - docs/native-macos-host.md
  moved:
    - tests/installed-macos-host/LFDisplayAdapter.h -> src/macos-host/LFDisplayAdapter.h
    - tests/installed-macos-host/LFDisplayAdapter.m -> src/macos-host/LFDisplayAdapter.m
    - tests/installed-macos-host/LFHostAudioMetadata.h -> src/macos-host/LFHostAudioMetadata.h
    - tests/installed-macos-host/MUHTARI-PALETTE-NOTICES.md -> src/macos-host/MUHTARI-PALETTE-NOTICES.md
    - tests/installed-macos-host/LFAudioOutput.h -> src/macos-host/LFAudioOutput.h
    - tests/installed-macos-host/LFAudioOutput.m -> src/macos-host/LFAudioOutput.m
    - tests/installed-macos-host/LFAudioBufferPool.h -> src/macos-host/LFAudioBufferPool.h
    - tests/installed-macos-host/LFAudioBufferPool.c -> src/macos-host/LFAudioBufferPool.c

key-decisions:
  - "Keep the production app fixture-free and consume only the installed public LibFuturo package."
  - "Bundle only an explicit list of project, core, and palette notices; keep generated diagnostic content in build output."
  - "Describe release signing, notarization, and Applications installation as pending release gates without exposing workflow phase labels in user documentation."

patterns-established:
  - "The product and test app compile the same promoted host source manifest with separate target settings."
  - "The focused helper creates its diagnostic through the existing muhtari_session generator and validates its provenance, extent, and digest."

requirements-completed: [VIDEO-01, AUDIO-01, DOC-01]

coverage:
  - id: D1
    description: The display adapter and palette provenance have one product-owned source location shared by production and tests.
    requirement: VIDEO-01
    verification:
      - kind: integration
        ref: "./scripts/check-macos-player.sh --tests '^host_display$'"
        status: pass
    human_judgment: false
  - id: D2
    description: Native audio output and buffer-pool code have one product-owned source location shared by production and tests.
    requirement: AUDIO-01
    verification:
      - kind: integration
        ref: "./scripts/check-macos-player.sh --tests '^host_audio$'"
        status: pass
    human_judgment: false
  - id: D3
    description: A product-only app builds from the installed public package without test fixture or oracle configuration, and the bundle contains notices but no A78 content.
    verification:
      - kind: integration
        ref: "./scripts/check-macos-player.sh --build"
        status: pass
    human_judgment: false
  - id: D4
    description: Picker-only A78 instructions, controls, supported target, and product limits satisfy the read-only documentation contract.
    requirement: DOC-01
    verification:
      - kind: unit
        ref: "./scripts/check-macos-player.sh --docs"
        status: pass
      - kind: integration
        ref: "CTest product_documentation"
        status: pass
    human_judgment: false
  - id: D5
    description: The product launch, documentation, tracer, display, and audio smoke checks pass on the local macOS arm64 host.
    verification:
      - kind: integration
        ref: "./scripts/check-macos-player.sh --tests '^(host_tracer|host_display|host_audio|product_launch_smoke|product_documentation)$'"
        status: pass
    human_judgment: false

duration: 42min
completed: 2026-11-12
status: complete
---

# Phase 1 Plan 2: Product Ownership and Standalone Build Summary

The display and audio code now live in the product source tree, and a focused command builds the local app independently from test fixtures while preserving notices and picker-only guidance.

## Performance

- **Duration:** 42 minutes
- **Started:** 2026-11-12T21:35:45Z
- **Completed:** 2026-11-12T22:17:04Z
- **Tasks:** 3
- **Files modified:** 11 implementation, test, and guide paths (including eight source relocations)

## Accomplishments

- Promoted the existing display, palette attribution, audio output, and fixed-capacity buffer pool into `src/macos-host`; product and tests consume the shared manifest.
- Added a standalone CMake app build against the installed public package and `scripts/check-macos-player.sh` with build, selected-test, and documentation-contract modes.
- Added an explicit notice resource allowlist, verified that generated A78 content stays out of the bundle, updated relocated-consumer wiring, and documented picker-only local playback and release limits.

## Task Commits

1. **Task 1: Promote the existing display and attribution together** — `cbf3f01`
2. **Task 2: Promote native audio ownership without changing its real-time boundary** — `0c63b3f`
3. **Task 3: Provide independent product construction, focused checks and user guidance** — `93886ba`

## Evidence

- Task 1: build plus `product_launch_smoke`, `host_display`, and `native_window_smoke` passed (3/3).
- Task 2: build plus `host_audio`, `host_timing`, and `native_window_smoke` passed (3/3).
- Task 3: `./scripts/check-macos-player.sh --build` passed its API 7 SDK build, fixture provenance/size/digest checks, install, product-only build, installed-consumer build, notice checks, and content-free bundle check.
- `./scripts/check-macos-player.sh --docs` passed; the final selected CTest run passed `product_launch_smoke`, `product_documentation`, `host_tracer`, `host_display`, and `host_audio` (5/5).
- Shell syntax checks for `scripts/check-macos-player.sh` and `tests/installed-consumer/relocate-consumer.sh`, plus `git diff --check`, passed.
- The full `./scripts/check.sh` and relocated-consumer end-to-end route were not run; Plan 03 owns canonical qualification and its expanded evidence inventory. The native tests were run in the established outside-sandbox execution context. One existing unused-function compiler warning in `LFHostTests.m` remains unchanged from Plan 01.

## Decisions Made

- The player build configures a dedicated Muhtari API 7 SDK build and uses the existing fixture generator, so the normal local app build has no full-suite prerequisite.
- User guidance describes public distribution, Developer ID signing, hardened runtime, notarization, and `~/Applications` installation as pending release gates; it avoids internal workflow phase labels.
- APP-02 remains incomplete until Plan 03 verifies the actual product binary and bundle do not expose test-only controls.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking build issue] Restored the test include path after audio source promotion**
- **Found during:** Task 2
- **Issue:** Existing host audio tests could not locate promoted audio headers after their source directory changed.
- **Fix:** Added the promoted host source directory to the audio test target's include paths.
- **Verification:** `host_audio`, `host_timing`, and `native_window_smoke` passed.
- **Committed in:** `0c63b3f`

**2. [Rule 3 - Blocking build issue] Made the focused helper recover from stale player build caches**
- **Found during:** Task 3
- **Issue:** Existing player build directories cached an older compiler/SDK configuration, and CMake regeneration failed before the standalone build could use the requested install prefix.
- **Fix:** The helper checks only its dedicated player build caches and resets a cache when its compiler, SDK, or architecture differs from the current arm64 toolchain.
- **Verification:** The self-contained `--build` path passed through product-only and installed-consumer builds.
- **Committed in:** `93886ba`

**Total deviations:** 2 auto-fixed blocking build issues. The fixes stay within the planned build/test ownership boundary.

## Known Deferred Acceptance

- APP-02's negative checks for test-only selectors, evidence writers, fault injection, and forced shutdown remain with Plan 03. No full canonical run was performed here.

## Next Phase Readiness

Plan 03 can now confine test-only seams, inspect the actual product binary and bundle, extend relocation evidence controls, and run the canonical `./scripts/check.sh` once. No user action is needed before that sequential plan.

---
*Phase: 01-product-a78-playback-app*
*Completed: 2026-11-12*

## Self-Check: PASSED

The summary exists, all three task commits are ancestors of HEAD, the measured task commit count is 3, and `git diff --check` passed.

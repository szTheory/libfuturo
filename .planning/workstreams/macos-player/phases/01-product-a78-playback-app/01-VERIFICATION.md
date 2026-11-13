---
phase: 01-product-a78-playback-app
verified: 2026-11-13T02:19:52Z
status: passed
score: 5/5 must-haves verified
covered_files:
  - .planning/workstreams/macos-player/phases/01-product-a78-playback-app/01-01-PLAN.md
  - .planning/workstreams/macos-player/phases/01-product-a78-playback-app/01-01-SUMMARY.md
  - .planning/workstreams/macos-player/phases/01-product-a78-playback-app/01-02-PLAN.md
  - .planning/workstreams/macos-player/phases/01-product-a78-playback-app/01-02-SUMMARY.md
  - .planning/workstreams/macos-player/phases/01-product-a78-playback-app/01-03-PLAN.md
  - .planning/workstreams/macos-player/phases/01-product-a78-playback-app/01-03-SUMMARY.md
  - .planning/workstreams/macos-player/phases/01-product-a78-playback-app/01-03-task01-red-evidence.json
  - .planning/workstreams/macos-player/phases/01-product-a78-playback-app/01-03-task02-red-evidence.json
  - .planning/workstreams/macos-player/phases/01-product-a78-playback-app/01-REVIEW.md
  - .planning/workstreams/macos-player/phases/01-product-a78-playback-app/01-UAT.md
  - CMakeLists.txt
  - build/check/ctest-results.junit.xml
  - build/check/relocation-reports/host-artifacts/libfuturo-relocate.Cp5HyH/ctest-junit.xml
  - build/check/relocation-reports/host-artifacts/libfuturo-relocate.Cp5HyH/ctest-log.txt
  - build/check/relocation-reports/host-artifacts/libfuturo-relocate.Cp5HyH/ctest-process-facts.txt
  - build/check/relocation-reports/relocate-libfuturo-relocate.Cp5HyH.txt
  - build/check/required-results.tsv
  - build/check/verification-identity.txt
  - cmake/CheckMacOSHostEvidence.cmake
  - cmake/ValidateGabbaBoyResults.cmake
  - docs/native-macos-host.md
  - scripts/check-macos-player.sh
  - scripts/check.sh
  - src/macos-host/CMakeLists.txt
  - src/macos-host/LFAudioBufferPool.c
  - src/macos-host/LFAudioBufferPool.h
  - src/macos-host/LFAudioOutput.h
  - src/macos-host/LFAudioOutput.m
  - src/macos-host/LFContentReader.h
  - src/macos-host/LFContentReader.m
  - src/macos-host/LFDisplayAdapter.h
  - src/macos-host/LFDisplayAdapter.m
  - src/macos-host/LFHost.h
  - src/macos-host/LFHostApplication.h
  - src/macos-host/LFHostApplication.m
  - src/macos-host/LFHostAudioMetadata.h
  - src/macos-host/LFHostSession.m
  - src/macos-host/LFInputState.h
  - src/macos-host/LFInputState.m
  - tests/gabbaboy_result_controls.cmake
  - tests/installed-consumer/relocate-consumer.sh
  - tests/installed-consumer/relocate-gabbaboy.sh
  - tests/installed-macos-host/CMakeLists.txt
  - tests/installed-macos-host/LFAudioOutputTesting.h
  - tests/installed-macos-host/LFContentReaderTesting.h
  - tests/installed-macos-host/LFContentTests.m
  - tests/installed-macos-host/LFDisplayTests.m
  - tests/installed-macos-host/LFHostAudioTests.m
  - tests/installed-macos-host/LFHostInputTests.m
  - tests/installed-macos-host/LFHostSessionTesting.h
  - tests/installed-macos-host/LFHostTests.m
  - tests/installed-macos-host/LFHostTimingTests.m
  - tests/installed-macos-host/LFInputTests.m
  - tests/installed-macos-host/check-product-boundary.py
  - tests/installed-macos-host/main.m
  - tests/installed-macos-host/product-app-supervisor.m
covered_digest: "v4:sha256:cdc34ff1479ac35476286c2af9a660481b10f28a4e86f45a9351f73608864bc0"
behavior_unverified: 0
overrides_applied: 0
---

# Phase 1: Product A78 Playback App Verification Report

**Phase goal:** A macOS arm64 user can run a locally built product app, open their own A78 content, play through the selected Muhtari NTSC host and recover from errors without exposing the test harness controls.

**Verified:** 2026-11-13 02:19 UTC  
**Status:** Passed. All five phase success criteria and all eight assigned requirements have agent-run evidence.

## Goal Achievement

### Observable truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | The product opens caller-selected A78 content through its picker; initial cancellation stays idle, replacement cancellation preserves the active session, invalid content produces bounded accessible feedback, and retry succeeds without disclosing private paths or content. | ✓ VERIFIED | The canonical run passed the content, picker-contract, picker-control, and `native_open_retry` checks. The relocated installed macOS host route passed; its exact report is `build/check/relocation-reports/relocate-libfuturo-relocate.Cp5HyH.txt`, with nested JUnit and process facts under the matching `host-artifacts` directory. |
| 2 | Both documented keyboard layouts reach the selected ports, focus loss clears held input, input is sampled at guest advancement, and unmapped keys do not become text input. | ✓ VERIFIED | Canonical host input and input-session checks passed. The final input oracle checks each actual core advance and its image while allowing delivered frame sequences to skip values when the host coalesces pending main-queue invalidations. |
| 3 | The production view presents the selected 320×242 raster with nearest-neighbor scaling and letterboxing; profile-valid audio reaches the native path and the mute control works while guest work continues. | ✓ VERIFIED | Canonical display and audio checks passed, including the relocated installed host route. The evidence establishes the selected local macOS audio path, not physical audibility. |
| 4 | Replacement, close, quit, and load-error recovery stop new guest work, drain admitted work, and release resources once; no containment or bounded shutdown for a hung trusted core is claimed. | ✓ VERIFIED | Canonical lifecycle, timing, content-failure, and relocated host checks passed. The phase claims only the tested orderly lifecycle and failure paths; trusted in-process core hangs remain outside scope. |
| 5 | The product executable and bundle exclude test controls and game fixtures, and user guidance accurately describes caller-owned A78 content, controls, profile limits, and the verified target. | ✓ VERIFIED | The product bundle boundary and contamination controls passed in the canonical run. The product guide contract check passed; product and test targets share production host sources while test-only seams remain confined to test builds. |

**Score:** 5/5 phase success criteria verified.

### Required artifacts

| Artifact | Status | Evidence |
|---|---|---|
| Product-owned macOS app and shared native host source | ✓ VERIFIED | Product launch smoke and the relocated installed consumer passed; the product uses the installed public package and selected `muhtari-ntsc-v1` behavior. |
| Bounded content, keyboard, view, audio, and lifecycle checks | ✓ VERIFIED | Canonical CTest reports 51 tests, zero failures, and zero skips; the relocated macOS host route passed. |
| Product/test boundary and calibrated negative controls | ✓ VERIFIED | Actual bundle inspection and deliberate contamination controls passed; the product has no test-only command-line modes or bundled diagnostic content. |
| User guidance and canonical check entry points | ✓ VERIFIED | `docs/native-macos-host.md`, `scripts/check-macos-player.sh`, and the canonical check route are included in the covered set; the contract check passed. |

### Wiring

The native picker calls the shared product controller, which uses the bounded reader and serialized session. The session samples input at guest advancement and sends frames/audio to the production display/audio adapters. The relocated consumer compiles these same product sources against installed packages; the external supervisor observes the actual product bundle and owns launch evidence and cleanup. The canonical route requires the relocated macOS host report rather than relying on source-only tests.

## Requirements coverage

| Requirement | Status | Evidence |
|---|---|---|
| APP-02 | ✓ SATISFIED for the local product boundary | Product bundle boundary checks and contamination controls passed. |
| HOST-01 | ✓ SATISFIED for the selected local A78 route | Picker, initial/replacement cancellation, selected Muhtari profile, and relocated consumer checks passed. |
| HOST-02 | ✓ SATISFIED for the tested failure and retry cases | Bounded reader, privacy, accessible feedback, cleanup, and successful retry checks passed. |
| INPUT-01 | ✓ SATISFIED for the documented keyboard behavior | Input mapping, focus-loss, sampling, unmapped-key, and per-advance image checks passed. |
| VIDEO-01 | ✓ SATISFIED for the selected display path | Production-view output, geometry, nearest-filtering, and letterbox checks passed. |
| AUDIO-01 | ✓ SATISFIED for the selected macOS output path | PCM metadata, playback completion, mute behavior, continued guest progress, and orderly shutdown checks passed. |
| LIFECYCLE-01 | ✓ SATISFIED for the exercised orderly and error transitions | Replacement, close/quit, failed-load cleanup, and exact-once ownership checks passed. Hung-core containment is not claimed. |
| DOC-01 | ✓ SATISFIED | User guidance contract check passed and states the actual platform/profile and save/snapshot limits. |

**Coverage:** 8/8 Phase 1 requirements satisfied. Phase 2 requirements APP-01, REL-01, REL-02, and VERIFY-01 remain pending by design.

## Verification evidence and limits

The final recorded canonical local run passed all 51 CTests and all 64 required-result validations. Its source identity records commit `0fdeeb0` plus the exact dirty-worktree fingerprint used by that run. The final Plan 03 commits did not change the tested source bytes; the summary and source-route record preserve that relationship. Phase 2 must independently qualify the final clean source and exact release artifact before publication or installation.

This is local macOS arm64 evidence for the selected A78 diagnostic route and `muhtari-ntsc-v1`. It does not establish named commercial-game compatibility, another core/profile, another operating system or architecture, public distribution signing/notarization, or physical audibility. No user-run UAT is needed for Phase 1: all assigned engineering behavior has passing automated evidence.

## Review and gaps

The scoped code review and focused follow-up reported no blocking or nonblocking findings. No Phase 1 gaps were found. The release and `~/Applications` installation remain Phase 2 gates; local packaging, artifact checks, and release-readiness work can proceed without those external gates being resolved.

---
*Phase: 01-product-a78-playback-app*

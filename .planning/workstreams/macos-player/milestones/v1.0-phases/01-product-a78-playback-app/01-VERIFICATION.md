---
phase: 01-product-a78-playback-app
verified: 2026-12-08T17:32:41Z
status: passed
score: 5/5 must-haves verified
covered_files:
  - .planning/workstreams/macos-player/milestones/v1.0-REQUIREMENTS.md
  - .planning/workstreams/macos-player/milestones/v1.0-ROADMAP.md
  - .planning/workstreams/macos-player/milestones/v1.0-phases/01-product-a78-playback-app/01-01-PLAN.md
  - .planning/workstreams/macos-player/milestones/v1.0-phases/01-product-a78-playback-app/01-01-SUMMARY.md
  - .planning/workstreams/macos-player/milestones/v1.0-phases/01-product-a78-playback-app/01-02-PLAN.md
  - .planning/workstreams/macos-player/milestones/v1.0-phases/01-product-a78-playback-app/01-02-SUMMARY.md
  - .planning/workstreams/macos-player/milestones/v1.0-phases/01-product-a78-playback-app/01-03-PLAN.md
  - .planning/workstreams/macos-player/milestones/v1.0-phases/01-product-a78-playback-app/01-03-SUMMARY.md
  - .planning/workstreams/macos-player/milestones/v1.0-phases/01-product-a78-playback-app/01-CONTEXT.md
  - .planning/workstreams/macos-player/milestones/v1.0-phases/01-product-a78-playback-app/01-REVIEW-DISPOSITION.md
  - .planning/workstreams/macos-player/milestones/v1.0-phases/01-product-a78-playback-app/01-REVIEW.md
  - .planning/workstreams/macos-player/milestones/v1.0-phases/01-product-a78-playback-app/01-SECURITY.md
  - .planning/workstreams/macos-player/milestones/v1.0-phases/01-product-a78-playback-app/01-UAT.md
  - .planning/workstreams/macos-player/milestones/v1.0-phases/01-product-a78-playback-app/01-UI-REVIEW.md
  - .planning/workstreams/macos-player/milestones/v1.0-phases/01-product-a78-playback-app/01-UI-SPEC.md
  - .planning/workstreams/macos-player/milestones/v1.0-phases/01-product-a78-playback-app/01-VALIDATION.md
  - .planning/workstreams/macos-player/phases/13-deterministic-nes-replay/13-02-SUMMARY.md
  - docs/native-macos-host.md
  - include/libfuturo/libfuturo.h
  - scripts/check-macos-player.sh
  - scripts/install-macos-player-local.sh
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
  - src/macos-host/MUHTARI-PALETTE-NOTICES.md
  - src/muhtari_adapter.c
  - tests/installed-consumer/relocate-consumer.sh
  - tests/installed-macos-host/CMakeLists.txt
  - tests/installed-macos-host/LFContentTests.m
  - tests/installed-macos-host/LFDisplayTests.m
  - tests/installed-macos-host/LFHostAudioTests.m
  - tests/installed-macos-host/LFHostInputTests.m
  - tests/installed-macos-host/LFHostTests.m
  - tests/installed-macos-host/LFInputTests.m
  - tests/installed-macos-host/check-product-boundary.py
  - tests/installed-macos-host/main.m
  - tests/installed-macos-host/product-app-supervisor.m
  - tests/installed-macos-host/run-native-open-retry.sh
  - tests/installed-macos-host/run-native-smoke.sh
covered_digest: "v4:sha256:f3f82e99db20dd8a6c169b3915eaac43ad8f7d24fc6ad11455b07334fc0378d8"
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: passed
  previous_score: 5/5
  previous_verified: 2026-11-16T15:48:27Z
  previous_covered_digest: "v4:sha256:089423eb30a1e55fc85b0f0ca814aa035678e46d34f43fa17b1662adf74bd229"
  previous_source_commit: 0fdeeb0eadccc8eafcf256427050c345c968bed5
  gaps_closed: []
  gaps_remaining: []
  regressions: []
decision_coverage:
  honored: 10
  total: 10
  not_honored: []
---

# Phase 1: Product A78 Playback App Verification Report

**Phase goal:** A macOS arm64 user can run a locally built product app, open their own A78 content, play through the selected Muhtari NTSC host and recover from errors without exposing the test harness's controls.

**Verified:** 2026-12-08 17:32 UTC
**Status:** Passed. The archived Phase 01 acceptance criteria and all 12 recorded UAT checks are complete; no manual UAT action or implementation gap remains.

## Goal Achievement

The contract below comes from the archived v1.0 roadmap and requirements. Active v1.5 requirements are not used to expand or reinterpret this phase.

### Observable truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | The product opens caller-selected A78 content through the native picker and `muhtari-ntsc-v1`; cancellation, invalid-content feedback, privacy limits, and retry behavior match the archived contract. | ✓ VERIFIED | Current `LFHostApplication` routes picker selection through the shared bounded reader/session path. The Phase 13 canonical build's content, product-launch, and `native_open_retry` CTests passed individually. The current replay integration additionally proves the installed test app's bounded guest I/O and refusal paths, but its generated NES scenario is not evidence of A78 title compatibility. |
| 2 | Both documented ProLine ports work; focus loss clears held input, input is sampled at guest advancement, and unmapped keys are consumed. | ✓ VERIFIED | Current `LFInputState` mappings and session sampling/clear paths were inspected. The current Phase 13 CTest run included the host input/session checks; all registered tests passed individually after one targeted retry of the unrelated NES fullscreen activation test. |
| 3 | The 320×242 raster uses aspect-preserving nearest-neighbor scaling and letterboxing; profile-valid PCM reaches native output, and mute leaves guest work running. | ✓ VERIFIED | Current display/audio implementation and host adapter data path were inspected. The current Phase 13 display and audio CTests passed individually; measurable geometry/pixel and PCM/output checks cover the contract. This verifies the native output path, not physical speaker audibility. |
| 4 | Replacement, close, quit, and load-error recovery stop new guest work, drain admitted work, and release owned resources once; the app makes no hung-core containment promise. | ✓ VERIFIED | Current session queue and resource cleanup paths were inspected. The current Phase 13 lifecycle, retry, and replay shutdown checks passed. The replay integration confirmed app shutdown; the cleanup follow-up probe verified scratch removal on the missing-build preflight branch. No bounded shutdown or containment claim is made. |
| 5 | The product executable excludes test controls and game fixtures, shares production host sources, and user guidance accurately states controls, notices, target, and limits. | ✓ VERIFIED | Current CMake target definitions keep test-only macros on test targets. Product launch and bundle-boundary tests, their contamination controls, and the documentation contract passed in the Phase 13 checks. Current source retains the shared production source manifest and product identity; docs preserve the A78, privacy, notice, and compatibility limits. |

**Score:** 5/5 roadmap success criteria verified.
The completed UAT record contains 12/12 passing automated checks and explicitly lists no manual maintainer action. The UI review's missing screenshot is retained below as an evidence limit; it is not an additional Phase 01 acceptance criterion.

### Required artifacts

| Artifact | Expected | Status | Details |
|---|---|---|---|
| `src/macos-host/LFHostApplication.m` | Native picker, product UI, session wiring, bounded feedback | ✓ VERIFIED | Substantive picker and state flow connects to the shared host/session path; product launch and retry tests exercise the app boundary. |
| `src/macos-host/LFHostSession.m`, `LFContentReader.m` | Serialized guest lifecycle and bounded caller-content read | ✓ VERIFIED | Current source has size/type limits and cleanup paths; the current host content, retry, lifecycle, and replay shutdown evidence exercises the corresponding boundaries. |
| `src/macos-host/LFInputState.m` | Documented input mapping, sampling, and focus-loss clearing | ✓ VERIFIED | Mappings and wiring to serialized guest advancement are present; host input/session checks passed. |
| `src/macos-host/LFDisplayAdapter.m`, `LFAudioOutput.m` | Raster presentation and native PCM output | ✓ VERIFIED | Current implementation is wired to host frame/audio data; display/audio checks passed. Visual balance and physical audibility are not claimed by these checks. |
| `src/macos-host/CMakeLists.txt` | Product-owned bundle and shared production source boundary | ✓ VERIFIED | Product and test targets compile the shared source manifest with test-only definitions isolated to the test target. Bundle-boundary checks passed. |
| `tests/installed-macos-host/check-product-boundary.py` | Actual bundle and test-control exclusion checks | ✓ VERIFIED | Wired into product boundary CTests, including contamination controls; both passed individually. |
| `docs/native-macos-host.md`, `scripts/check-macos-player.sh` | User guidance and repeatable local checks | ✓ VERIFIED | Current docs contract and shell syntax checks passed; wording preserves macOS arm64, A78, no-save, palette, and no broad compatibility limits. |

### Key link verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| `LFHostApplication.m` | `LFContentReader.m` and `LFHostSession.m` | Picker selection → bounded read → serialized open | ✓ WIRED | Traced in current source; content/retry tests exercise the open and recovery route. |
| `LFInputState.m` | guest advancement in `LFHostSession.m` | Input masks sampled immediately before advance | ✓ WIRED | Current host input/session tests cover mappings, focus clearing, and sampling. |
| AppKit display callback | `LFDisplayAdapter.m` and native audio output | Host frame/PCM callbacks feed rendered pixels and output buffers | ✓ WIRED | Current display and audio checks passed; current implementation paths were inspected. |
| Product and installed-host CMake targets | shared macOS host source manifest | Same production files; test-only compile definitions stay on test target | ✓ WIRED | Current target declarations and product bundle-boundary tests establish the split. |
| `relocate-consumer.sh` | installed public package and copied host consumer | Isolated configure/build and consumer checks | ✓ WIRED | Existing phase evidence establishes the relocated-consumer route. Phase 13's replay integration provides additional current public-consumer evidence for its NES profile only. |

### Data-flow trace

| Artifact | Data variable | Source | Produces real data | Status |
|---|---|---|---|---|
| Product host session | Selected content bytes | Caller-selected filesystem path through bounded reader | Yes; the reader owns a bounded buffer and passes it into the selected core open path | ✓ FLOWING |
| Display adapter | Raster frame | Current guest frame callback | Yes; frame pixels flow through the adapter into the AppKit game layer | ✓ FLOWING |
| Audio output | PCM buffers | Current guest audio callback and profile metadata | Yes; samples flow to the native output queue | ✓ FLOWING |
| Product-boundary evidence | Bundle and executable metadata | Built product bundle and compile commands | Yes; checker inspects the actual bundle and test-control boundary | ✓ FLOWING |

## Current Evidence and Behavioral Spot-Checks

No tests or native apps were run for this report refresh. The following results are cited from the current Phase 13 verification record and the focused follow-up evidence; they remain accurately bound to their recorded source identities.

| Behavior | Recorded command/evidence | Result | Status |
|---|---|---|---|
| Current macOS host and product test suite | Phase 13 canonical build CTest run | 40/41 passed initially. `native_full_screen_nes` missed window activation once and exited cleanly; its single targeted retry passed 1/1. All 41 tests passed individually, but not in one uninterrupted suite invocation. | ✓ PASS with transient retry |
| Replay contract | `/usr/bin/python3 -B tests/installed-macos-host/test_replay_evidence.py` | 30 contract tests passed. | ✓ PASS |
| Consumer/app replay integration | `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 python3 -B tests/installed-macos-host/test_replay_evidence.py --integration` | Two canonical runs matched; app shutdown was confirmed; wrong RGB failed at checkpoint 1 and skipped the app; invalid scenario was refused early; task scratch was removed. | ✓ PASS |
| Replay-context validation | `native_nes_replay_context_validation` focused CTest | Passed 1/1 after CTest was changed to honor the script exit status. | ✓ PASS |
| Missing-build preflight scratch cleanup in `e8770c9` | Disposable copied-tree probe reached the missing-build refusal branch | Probe confirmed the replay scratch directory was removed; shell syntax passed; disposable tree was removed and absence verified. | ✓ PASS |
| Documentation and shell syntax | `./scripts/check-macos-player.sh --docs`; `bash -n` checks | Passed. | ✓ PASS |
| Local app installation | Phase 13 record | Explicitly skipped; no release or `~/Applications` install is claimed. | Not run |

**Source identity limit:** The 41-test canonical run and replay integration preceded cleanup-only follow-up commit `e8770c9`. The focused disposable probe exercised the updated missing-build cleanup branch on that follow-up source. The broad suite was not rerun after `e8770c9`; the change is in replay preflight cleanup and does not alter the A78 host path.

The replay evidence uses the pinned Nesturbator profile and generated NROM fixture. It establishes that bounded evidence, public-consumer checks, app shutdown, and negative controls work in that NES route. It does not establish A78 or named-game compatibility and does not broaden Phase 01's accepted scope.

## Requirements coverage

| Requirement | Status | Evidence |
|---|---|---|
| APP-02 | ✓ SATISFIED | Product boundary and contamination controls inspect the built executable/bundle; test-only definitions remain isolated. |
| HOST-01 | ✓ SATISFIED | Current picker → bounded reader → selected Muhtari session path; content/retry test evidence. |
| HOST-02 | ✓ SATISFIED | Generic failure/retry and cleanup paths are present and exercised by retry controls; no private path/content disclosure is specified. |
| INPUT-01 | ✓ SATISFIED | Host input/session tests and current mapping/sampling/focus-clear source. |
| VIDEO-01 | ✓ SATISFIED | Display CTest and current pixel/geometry implementation; palette remains described as approximate. |
| AUDIO-01 | ✓ SATISFIED | Audio CTest and current PCM/native-output path; no claim of physical audibility. |
| LIFECYCLE-01 | ✓ SATISFIED | Lifecycle/retry checks and current serialized cleanup path; hung trusted core containment remains explicitly excluded. |
| DOC-01 | ✓ SATISFIED | Current docs contract passed and user guide retains archived controls/platform/feature limits. |

No orphaned Phase 01 requirements were found. Phase 02 release requirements remain outside this phase and pending by design.

## Anti-patterns and review

No unresolved `TBD`, `FIXME`, or `XXX` debt marker or stub was found in the Phase 01 implementation artifacts. The refreshed Phase 01 code review is clean; its earlier scratch-cleanup finding was resolved in `e8770c9` and checked with the focused disposable probe. The recorded security review is secured, the Nyquist audit found no missing validation, and the tracked Phase 01 decision audit honored 10/10 decisions.

## Evidence limits

The UI review did not capture a screenshot, so it did not re-score live visual balance by eye. This is an evidence limitation rather than an unmet Phase 01 requirement: the archived criteria specify measurable raster, scaling, letterboxing, controls, and minimum geometry behavior; the UAT record shows all 12 automated checks passed and no manual action remains. No additional user task is created from that review note.

## Gaps and limits

No implementation gap was found in the archived Phase 01 scope. This phase proves a local macOS arm64 A78 app path with the selected `muhtari-ntsc-v1` host; it does not qualify a signed/notarized release, exact release archive, release installation, other cores/profiles, named games, physical speaker output, saves, snapshots, or hung-core containment.

---
_Verified: 2026-12-08T17:32:41Z_
_Verifier: gsd-verifier_

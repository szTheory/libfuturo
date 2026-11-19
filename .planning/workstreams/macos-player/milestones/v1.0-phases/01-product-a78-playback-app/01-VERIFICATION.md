---
phase: 01-product-a78-playback-app
verified: 2026-11-16T15:48:27Z
status: passed
score: 5/5 must-haves verified
covered_files:
  - .planning/workstreams/macos-player/phases/01-product-a78-playback-app/01-01-PLAN.md
  - .planning/workstreams/macos-player/phases/01-product-a78-playback-app/01-01-SUMMARY.md
  - .planning/workstreams/macos-player/phases/01-product-a78-playback-app/01-02-PLAN.md
  - .planning/workstreams/macos-player/phases/01-product-a78-playback-app/01-02-SUMMARY.md
  - .planning/workstreams/macos-player/phases/01-product-a78-playback-app/01-03-PLAN.md
  - .planning/workstreams/macos-player/phases/01-product-a78-playback-app/01-03-SUMMARY.md
  - .planning/workstreams/macos-player/phases/01-product-a78-playback-app/01-REVIEW.md
  - .planning/workstreams/macos-player/phases/01-product-a78-playback-app/01-SECURITY.md
  - .planning/workstreams/macos-player/phases/01-product-a78-playback-app/01-UI-REVIEW.md
  - .planning/workstreams/macos-player/phases/01-product-a78-playback-app/01-UI-SPEC.md
  - .planning/workstreams/macos-player/phases/01-product-a78-playback-app/01-VALIDATION.md
  - docs/native-macos-host.md
  - include/libfuturo/libfuturo.h
  - scripts/check-macos-player.sh
  - scripts/install-macos-player-local.sh
  - src/macos-host/LFHost.h
  - src/macos-host/LFHostApplication.m
  - src/macos-host/LFHostSession.m
  - src/macos-host/LFInputState.m
  - src/muhtari_adapter.c
  - tests/installed-macos-host/CMakeLists.txt
  - tests/installed-macos-host/LFHostInputTests.m
  - tests/installed-macos-host/LFHostTests.m
  - tests/installed-macos-host/LFInputTests.m
covered_digest: "v4:sha256:089423eb30a1e55fc85b0f0ca814aa035678e46d34f43fa17b1662adf74bd229"
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: passed
  previous_score: 5/5
  previous_verified: 2026-11-13T02:19:52Z
  previous_covered_digest: "v4:sha256:cdc34ff1479ac35476286c2af9a660481b10f28a4e86f45a9351f73608864bc0"
  previous_source_commit: 0fdeeb0eadccc8eafcf256427050c345c968bed5
  gaps_closed: []
  gaps_remaining: []
  regressions: []
---

# Phase 1: Product A78 Playback App Verification Report

**Phase goal:** A macOS arm64 user can run a locally built product app, open their own A78 content, play through the selected Muhtari NTSC host and recover from errors without exposing the test harness's controls.

**Verified:** 2026-11-16 15:48 UTC
**Status:** Passed. The five roadmap truths remain supported; current controls, documentation, build, and product-boundary checks passed.
**Refresh:** The prior passing report was stale after local source and documentation changes. This refresh does not rerun completed plans or the full canonical suite.

## Goal Achievement

### Observable truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | The product opens caller-selected A78 content through the native picker and selected `muhtari-ntsc-v1` path; cancellation and invalid-content recovery preserve the documented idle/retry states without copying content or exposing private paths. | ✓ VERIFIED | The previous canonical run at commit `0fdeeb0` plus its recorded dirty-source fingerprint passed the content, picker, retry, and relocated-consumer checks. Current source inspection confirms the picker still enters the shared bounded-reader/session path; recent changes did not alter that path. The previous report and Plan 03 summary retain the exact historical identity. |
| 2 | Documented keyboard controls reach both ProLine ports, held input clears on focus loss, input is sampled at guest advancement, and unmapped keys are consumed. | ✓ VERIFIED | Current `host_input` and `host_input_session` checks passed 2/2 after the Button 2, Z/X, Space alias, typed-letter precedence, and Reset changes. They exercise port mappings, independent releases, focus loss, per-advance sampling, and one-frame reset input. |
| 3 | The production view presents the 320×242 raster with aspect-preserving nearest-neighbor scaling and letterboxing; profile-valid audio reaches the native output path, and mute does not stop guest work. | ✓ VERIFIED | The previous exact-identity canonical run passed the display and audio checks. The current build passed, and display/audio implementation files are unchanged by this refresh. Evidence establishes the selected macOS audio path, not physical speaker audibility. |
| 4 | Replacement, close, quit, and load-error recovery stop new guest work, drain admitted work, and release owned resources exactly once; no containment or bounded shutdown of a hung trusted core is claimed. | ✓ VERIFIED | The prior exact-identity canonical run passed lifecycle, timing, load-recovery, and relocated host checks. Current changes add a queued console-reset pulse while retaining the existing serialized lifecycle; no current full lifecycle rerun is claimed. |
| 5 | The product bundle excludes test controls and game fixtures, uses the product-owned app/source boundary, and user guidance describes supported controls, target, notices, and limits accurately. | ✓ VERIFIED | Current product build passed. Current `product_bundle_boundary` and its contamination controls passed 2/2 against the built bundle; the current documentation contract passed. The source manifest and relocation script still compile the shared product implementation against installed public packages. |

**Score:** 5/5 roadmap success criteria verified.

### Required artifacts

| Artifact | Expected | Status | Details |
|---|---|---|---|
| `src/macos-host/LFHostApplication.m` | Shared production controller and view | ✓ VERIFIED | Contains the picker/session path and product menus; test-only orchestration remains behind the test compile boundary. Current app build passed. |
| `src/macos-host/CMakeLists.txt` | Product-owned source manifest and bundle target | ✓ VERIFIED | Product and test consumers use the source manifest; current product build and bundle inspection passed. |
| `tests/installed-macos-host/product-app-supervisor.m` | External product launch/cleanup oracle | ✓ VERIFIED | Substantive supervisor remains wired to the app smoke target; its prior exact-source launch smoke passed. |
| `tests/installed-macos-host/check-product-boundary.py` | Actual bundle and contamination checks | ✓ VERIFIED | Current built bundle and negative controls passed 2/2. |
| `src/macos-host/MUHTARI-PALETTE-NOTICES.md` | Palette provenance and notices | ✓ VERIFIED | Current product-bundle boundary check reports complete notices. |
| `scripts/check-macos-player.sh`, `scripts/install-macos-player-local.sh` | Reproducible local app build and requested development-copy update | ✓ VERIFIED | The app build target passed; documentation describes the local ad-hoc install and runtime home-directory resolution. This does not qualify a release artifact or claim a successful install from this refresh. |
| `docs/native-macos-host.md` | Accurate controls, platform, content, and feature limits | ✓ VERIFIED | Current documentation contract passed after control/help updates. |

### Key link verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| `LFHostApplication.m` | `LFHostSession.m` / `LFContentReader.m` | Picker selection enters bounded read and serialized open | ✓ WIRED | Manually traced in current source; the previous canonical picker/retry and relocated-consumer tests exercised this route. |
| `LFInputState.m` | `LFHostSession.m` | Button mask publication and sampling before `lf_advance` | ✓ WIRED | Current `host_input` and `host_input_session` checks passed, including the added mappings and reset pulse. |
| Product and installed-host CMake targets | `src/macos-host` source manifest | Shared production implementation with test-only definitions isolated to tests | ✓ WIRED | Current build and actual bundle boundary checks passed. |
| `relocate-consumer.sh` | copied macOS host source tree | Runtime staging followed by installed-package configure/build | ✓ WIRED | The path is dynamic, so the static key-link heuristic does not resolve it reliably. Script inspection plus the previous passing relocated-consumer report support the link; this refresh did not rerun that route. |
| Product docs | `scripts/check-macos-player.sh --docs` | Contract checker | ✓ WIRED | Current documentation check passed. |

### Behavioral spot-checks

| Behavior | Command/evidence | Result | Status |
|---|---|---|---|
| Product source and input targets build | `cmake --build build/macos-player --target libfuturo_player host_input host_input_session --parallel 2` | Build passed; local ad-hoc bundle linked and signed. | ✓ PASS |
| Updated keyboard and session input behavior | `./scripts/check-macos-player.sh --tests '^(host_input|host_input_session)$'` | 2/2 passed on current source. | ✓ PASS |
| Product bundle boundary and calibrated negatives | `ctest --test-dir build/macos-player --no-tests=error -R '^product_bundle_boundary(_controls)?$' --output-on-failure` | 2/2 passed on current built bundle. | ✓ PASS |
| Updated user guidance | `./scripts/check-macos-player.sh --docs` | Passed on current documentation. | ✓ PASS |
| Canonical host, picker, display, audio, lifecycle, and relocated-consumer route | Prior Phase 1 report and Plan 03 report at commit `0fdeeb0` plus recorded dirty-source fingerprint | 51/51 CTests and 64/64 required-result checks passed at that recorded identity; not rerun for this refresh. | ✓ PASS (historical identity) |
| Scoped whitespace check | Parent's current scoped `git diff --check` | Passed. | ✓ PASS |

### Requirements coverage

| Requirement | Status | Evidence |
|---|---|---|
| APP-02 | ✓ SATISFIED | Current built-bundle inspection and contamination controls passed. |
| HOST-01 | ✓ SATISFIED | Prior exact-identity picker/cancel/load and relocated-consumer evidence; current picker/session path inspected. |
| HOST-02 | ✓ SATISFIED | Prior exact-identity failure/retry/cleanup evidence; implementation path remains unchanged in the current follow-up. |
| INPUT-01 | ✓ SATISFIED | Current focused mapping/session checks pass; original Arrow/Space and WASD/F behavior remains alongside the added actions. |
| VIDEO-01 | ✓ SATISFIED | Prior exact-identity display oracle passed; current product rebuild passed. |
| AUDIO-01 | ✓ SATISFIED | Prior exact-identity audio path and mute checks passed; no claim of physical audibility. |
| LIFECYCLE-01 | ✓ SATISFIED | Prior exact-identity lifecycle and drain checks passed; current source build passed. Hung-core containment remains excluded. |
| DOC-01 | ✓ SATISFIED | Current documentation contract passed. |

No orphaned Phase 1 requirements were found. Phase 2 release and exact-artifact requirements remain pending by design.

### Probe execution

Not applicable: Phase 1 declares no migration/tooling probe script.

### Anti-patterns found

No blocking debt markers or stub implementations were found in the reviewed phase files. The current native build emitted compiler warnings in test-only portions of `LFHostApplication.m`; compilation and the focused checks passed. The refreshed code review records no findings.

## Limits and gaps

No Phase 1 requirement gap was found. The current local source has not rerun the full canonical suite or relocated-consumer route; those results remain historical evidence bound to the identity recorded above. Current-source evidence is limited to the focused build, input/session checks, product bundle boundary checks, docs contract, and scoped diff check. The local ad-hoc development app is not a public release, and this report does not qualify notarization, an exact release archive, `~/Applications` release installation, other cores/profiles, physical audio, or named game compatibility.

---
_Verified: 2026-11-16T15:48:27Z_
_Verifier: gsd-verifier_

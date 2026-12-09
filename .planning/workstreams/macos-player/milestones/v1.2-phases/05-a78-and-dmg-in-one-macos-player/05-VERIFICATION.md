---
phase: 05-a78-and-dmg-in-one-macos-player
verified: 2026-11-20T23:43:30Z
status: passed
score: 6/6 must-haves verified
covered_files:
  - .planning/workstreams/macos-player/phases/05-a78-and-dmg-in-one-macos-player/05-01-PLAN.md
  - .planning/workstreams/macos-player/phases/05-a78-and-dmg-in-one-macos-player/05-01-SUMMARY.md
  - .planning/workstreams/macos-player/phases/05-a78-and-dmg-in-one-macos-player/05-02-PLAN.md
  - .planning/workstreams/macos-player/phases/05-a78-and-dmg-in-one-macos-player/05-02-SUMMARY.md
  - .planning/workstreams/macos-player/phases/05-a78-and-dmg-in-one-macos-player/05-03-PLAN.md
  - .planning/workstreams/macos-player/phases/05-a78-and-dmg-in-one-macos-player/05-03-SUMMARY.md
  - .planning/workstreams/macos-player/phases/05-a78-and-dmg-in-one-macos-player/05-04-PLAN.md
  - .planning/workstreams/macos-player/phases/05-a78-and-dmg-in-one-macos-player/05-04-SUMMARY.md
  - .planning/workstreams/macos-player/phases/05-a78-and-dmg-in-one-macos-player/05-05-PLAN.md
  - .planning/workstreams/macos-player/phases/05-a78-and-dmg-in-one-macos-player/05-05-SUMMARY.md
  - .planning/workstreams/macos-player/phases/05-a78-and-dmg-in-one-macos-player/05-06-PLAN.md
  - .planning/workstreams/macos-player/phases/05-a78-and-dmg-in-one-macos-player/05-06-SUMMARY.md
  - .planning/workstreams/macos-player/phases/05-a78-and-dmg-in-one-macos-player/05-07-PLAN.md
  - .planning/workstreams/macos-player/phases/05-a78-and-dmg-in-one-macos-player/05-07-SUMMARY.md
  - .planning/workstreams/macos-player/phases/05-a78-and-dmg-in-one-macos-player/05-08-PLAN.md
  - .planning/workstreams/macos-player/phases/05-a78-and-dmg-in-one-macos-player/05-08-SUMMARY.md
  - build/macos-player/phase6/focused-ctest-final.log
  - build/macos-player/phase6/native-dmg-app-save-restart.WVTl8M/first-result.txt
  - build/macos-player/phase6/native-dmg-app-save-restart.WVTl8M/restart-result.txt
  - docs/native-macos-host.md
  - scripts/check-macos-player.sh
  - src/macos-host/CMakeLists.txt
  - src/macos-host/LFHostApplication.m
  - src/macos-host/LFHostBatterySave.h
  - src/macos-host/LFHostBatterySave.m
  - src/macos-host/LFHostSession.m
  - tests/fixtures/gabbaboy/README.md
  - tests/installed-macos-host/CMakeLists.txt
  - tests/installed-macos-host/LFHostBatterySaveTests.m
  - tests/installed-macos-host/LFHostTests.m
  - tests/installed-macos-host/LFHostSessionTesting.h
  - tests/installed-macos-host/run-native-dmg-save-app-restart.sh
  - tests/installed-macos-host/run-native-dmg-save-restart.sh
covered_digest: "v4:sha256:587b524025c7a3ddcd31c4d5b3d6c70c085f6c4864860a8e923e2cb615f6c993"
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: passed
  previous_score: 6/6
  gaps_closed: []
  gaps_remaining: []
  regressions: []
gaps: []
---

# Phase 5: A78 and DMG in One macOS Player — Verification

**Phase goal:** A user can play either supported profile from one native app and enter or leave full-screen during either session.  
**Verified:** 2026-11-20T23:43:30Z  
**Status:** passed  
**Evidence boundary:** The Phase 4 fresh-source, fixture, and relocated-consumer prerequisite is recorded in [its current refresh report](../04-gabbaboy-dmg-consumer-qualification/04-POST-PHASE6-REFRESH.md). The final Phase 5 build and checks are tied to the source and binary identities in [integration evidence](05-INTEGRATION.md).

**Current-source re-verification:** 2026-11-20T23:43:30Z. Phase 6 added DMG battery-store integration to the session load/stop path and the app's existing drain flow. The supported fingerprint above covers the current overlapping host/test sources and retained final Phase 6 evidence.

## Goal Achievement

| # | Observable truth | Status | Evidence |
|---|---|---|---|
| 1 | The ordinary production picker opens A78 or DMG content, gives a useful unsupported-content error, and leaves a retry path after failure. | VERIFIED | `native_profile_player`, `native_open_retry`, `host_dmg_session`, `host_tracer`; fixture-free product build and identity in `05-INTEGRATION.md`; product-boundary review confirmed error UI and retry are in production compilation. |
| 2 | DMG is presented at 160×144 using the literal approved shades and correct aspect fit while A78 presentation remains intact. | VERIFIED | `native_profile_player`, `host_dmg_display`, `host_display`; final 24-case serial run recorded in `05-INTEGRATION.md`. |
| 3 | The fixed DMG keyboard map reaches the guest, held inputs clear on focus loss and close, and A78 controls remain intact. | VERIFIED | `host_dmg_input_controls`, `host_dmg_input`, `host_input_session`, `host_input`, `native_profile_player`, `native_lifecycle`; production close and termination callbacks are compiled into the fixture-free app. |
| 4 | DMG signed 16-bit stereo reaches the native 48 kHz output with channels intact, and A78 audio, mute, timing, and drain behavior remain correct. | VERIFIED | `host_dmg_audio`, `host_dmg_session`, `host_audio`, `host_timing`, `host_tracer`; final suite plus source validation order in `LFHostSession.m`. |
| 5 | Full-screen entry and exit preserve active A78 and DMG sessions; A78 pause, reset, open/close, and ordered shutdown still work. | VERIFIED | `native_full_screen_a78`, `native_full_screen_dmg`, `native_profile_player`, `native_input_session`, `native_lifecycle`; the supervised suite confirmed application cleanup. |
| 6 | The session rejects contradictory stop-reason and sampled-input metadata before scheduling audio or publishing a frame. | VERIFIED | `host_dmg_session` includes invalid-result controls; `LFHostSession.m` validates the accepted stop reason, sampled buttons, output bounds, and DMG display surface before audio scheduling/frame publication. |

**Score:** 6/6 observable truths verified.  
**Behavior unverified:** 0.

## Required Artifacts and Key Links

| Artifact or link | Result | Evidence |
|---|---|---|
| `src/macos-host/LFHostApplication.m` production picker, error/retry, and lifecycle | VERIFIED | Product-only build and installed bundle identity are recorded in `05-INTEGRATION.md`; test-only code is narrowly guarded and does not remove the production alert or lifecycle delegates. |
| `src/macos-host/LFHostSession.m` profile routing, result validation, scheduling, and stop | VERIFIED | Six-tuple validation precedes audio/frame side effects; installed-host tests cover valid and rejected results. |
| Display, input, and audio adapters | VERIFIED | Installed-host cases cover A78/DMG display, fixed keys, input cleanup, stereo routing, and existing A78 audio. |
| Fixture-free product boundary | VERIFIED | `product_bundle_boundary` and mutation controls; exact product and installed executable hashes are in `05-INTEGRATION.md`. |
| Picker → session → error feedback/retry | WIRED | Production picker chooses profile from content, session failures call production error feedback, and retry returns the app to an available state. |
| Window/app close → session drain → input cleanup | WIRED | Production AppKit delegates request ordered drain and clear observed/held input before shutdown completes. |
| Valid run result → audio and frame | WIRED | Route-specific stop reason, sampled input, flags, extents, counts, and shade surface are validated before output work. |

## Verification Evidence

- Final canonical macOS arm64 product build passed and refreshed `~/Applications/LibFuturo.app`. The installed executable matches the recorded product-only SHA-256 and code-signing identity; strict signature verification passed.
- The final serial installed-host CTest run passed **24/24** in 28.57 seconds, with zero failures or skips. Its JUnit, inventory, and log hashes are listed in `05-INTEGRATION.md`; supervisors checked app cleanup after native journeys.
- Focused `native_open_retry` passed **1/1** in 13.32 seconds after its watchdog bound was corrected. The focused Phase 4 source/oracle/package/result regression set passed **7/7** against the freshly built SDK. The current-source relocated-consumer prerequisite is retained from Phase 4's separate 41-case qualification refresh.
- `./scripts/check-macos-player.sh --docs` and scoped Phase 5 `git diff --check` passed. The repository-wide `scripts/check.sh` was not run because it would rebuild and rerun unrelated snapshot/profile suites.
- No GitHub Actions run was needed for this local native macOS gate. The maintained workflow records focused/headless test selection and evidence-led CI/CD efficiency guidance.

These checks cover the selected A78 and GabbaBoy DMG software paths on macOS arm64. They do not establish CGB support, named-game compatibility, physical-hardware behavior, another platform, DMG battery persistence, or release readiness. Battery persistence is Phase 6 scope.

## Current-source re-verification after Phase 6

- Traced the added production path: only an accepted DMG load prepares/imports matching battery media, before guest advancement; the serialized session stop exports it immediately before `lf_destroy`. A78 sessions bypass this DMG-only persistence hook. The existing app drain routes active or retiring sessions through `stopWithCompletion`.
- The current-source Phase 6 focused CTest gate passed **6/6 in 1.81 seconds**: `host_tracer`, `host_dmg_battery_session`, `host_dmg_battery_save`, `native_dmg_save_restart`, `native_dmg_save_app_restart`, and `product_bundle_boundary`. This covers the shared A78 session regression, DMG import/export ordering, save-store failures, fresh-process recovery, and fixture-free product boundary without rerunning the broad Phase 5 suite.
- The retained hidden app-restart results show checkpoint 1 saved on normal close and checkpoint 2 restored before the next guest advance after a fresh app process. The Phase 6 verification records the updated `--docs` contract pass for the player guide.
- The final Phase 5 24-case installed-host run remains evidence for the picker/retry, display/input/audio, and ordered app lifecycle. Both A78 and DMG full-screen transitions were confirmed by the maintainer after the native journeys. Phase 6 did not change those rendering, input, audio, or full-screen paths; neither the full suite nor full-screen UI was rerun.

**Re-verification result:** No regression or uncovered Phase 5 truth was found. Current Phase 6 evidence covers the later shared-session changes; the prior Phase 5 evidence remains valid for unchanged behaviors.

## Requirement Coverage

| Requirement | Status | Evidence |
|---|---|---|
| HOST-05 | SATISFIED | Production picker routes supported profiles, rejects CGB-only content with retry, and preserves cancel/replacement behavior. |
| HOST-06 | SATISFIED | Production profile presentation and installed display tests. |
| HOST-07 | SATISFIED | Fixed map, focus/replacement/close input release, and preserved A78 controls. |
| HOST-08 | SATISFIED | DMG stereo path and A78 audio/mute/timing regression cases. |
| HOST-09 | SATISFIED | Native A78 and DMG full-screen continuity journeys. |
| REG-02 | SATISFIED | A78 controls, pause/reset, open/close, ordered shutdown, and product fixture exclusion. |

## Human Verification Required

None. The automated AppKit journeys cover both full-screen paths; no manual foreground app interaction is required for this phase gate.

---

_Verified: 2026-11-20T23:43:30Z_  
_Verifier: current-source re-verification against Phase 6 focused evidence and retained Phase 5 user-journey evidence_

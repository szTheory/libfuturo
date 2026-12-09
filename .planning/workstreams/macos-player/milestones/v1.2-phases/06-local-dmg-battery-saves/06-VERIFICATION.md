---
phase: 06-local-dmg-battery-saves
verified: 2026-11-20T23:01:37Z
status: passed
score: 10/10 must-haves verified
covered_files:
  - .planning/workstreams/macos-player/REQUIREMENTS.md
  - .planning/workstreams/macos-player/phases/06-local-dmg-battery-saves/06-01-PLAN.md
  - .planning/workstreams/macos-player/phases/06-local-dmg-battery-saves/06-01-SUMMARY.md
  - .planning/workstreams/macos-player/phases/06-local-dmg-battery-saves/06-02-PLAN.md
  - .planning/workstreams/macos-player/phases/06-local-dmg-battery-saves/06-02-SUMMARY.md
  - .planning/workstreams/macos-player/phases/06-local-dmg-battery-saves/06-03-PLAN.md
  - .planning/workstreams/macos-player/phases/06-local-dmg-battery-saves/06-03-SUMMARY.md
  - .planning/workstreams/macos-player/phases/06-local-dmg-battery-saves/06-CONTEXT.md
  - .planning/workstreams/macos-player/phases/06-local-dmg-battery-saves/06-DISCUSSION-LOG.md
  - .planning/workstreams/macos-player/phases/06-local-dmg-battery-saves/06-PLAN-CHECK.md
  - .planning/workstreams/macos-player/phases/06-local-dmg-battery-saves/06-REVIEW.md
  - .planning/workstreams/macos-player/phases/06-local-dmg-battery-saves/06-SECURITY.md
  - .planning/workstreams/macos-player/phases/06-local-dmg-battery-saves/06-VALIDATION.md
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
  - tests/installed-macos-host/LFHostSessionTesting.h
  - tests/installed-macos-host/LFHostTests.m
  - tests/installed-macos-host/run-native-dmg-save-app-restart.sh
  - tests/installed-macos-host/run-native-dmg-save-restart.sh
covered_digest: "v4:sha256:4898a140709193895c8c4c851edcbb3d5625c8778dcab54671bda290ad304665"
behavior_unverified: 0
overrides_applied: 0
decision_coverage:
  honored: 7
  total: 7
  not_honored: []
---

# Phase 6: Local DMG Battery Saves — Verification Report

**Phase Goal:** The selected DMG route resumes its game-written battery progress after an orderly app close and relaunch, and users can find the supported routes and their limits in the player guide.
**Verified:** 2026-11-20
**Status:** passed
**Re-verification:** Yes — refreshed after the save-store rollback and stale-session fixes

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | The generated DMG guest's battery checkpoint survives the app's normal close and a fresh app process restores it before guest advancement. | ✓ VERIFIED | Final `native_dmg_save_app_restart` result: first process observed checkpoint 1 and exported before destruction; second observed checkpoint 2 with `import=3`, `first-advance=10`, `export=13`, `destroy=14`. Both app processes exited. The app remained accessory/ordered out; its test-only bootstrap invoked the presentation handler once because ordered-out windows receive no Core Animation presentation callback. |
| 2 | A malformed or mismatched save is refused without import or overwrite; an injected local write failure preserves the last valid save and a later process can load it. | ✓ VERIFIED | `host_dmg_battery_save` rejected 11 envelope mutations, preserved bytes, refused a FIFO save path, rejected a stale record version without replacing a newer save, and verified that an injected post-rename readback failure rolls back to the prior record (or removes a first unconfirmed record). It also confirmed a pre-rename write failure leaves the committed record unchanged with no staged file. `host_dmg_battery_session` opened at default RAM, observed no import/export, one rejected outcome, and unchanged record bytes. `native_dmg_save_restart` passed its three-process recovery journey: checkpoint 1 remained after process 2's injected write failure and process 3 restored it before advancing. |
| 3 | The player guide explains supported routes and limits, fixed DMG keys, full-screen, orderly local saves, and the distinction from machine snapshots. | ✓ VERIFIED | `./scripts/check-macos-player.sh --docs` returned `product_documentation: result=pass`; the guide states `gabbaboy-dmg-v1` / `gabbaboy-dmg-default`, the generated 8 KiB MBC1 fixture boundary, platform/title limits, A78 behavior, and no snapshot or power-loss guarantee. |
| 4 | A matching DMG save is imported after load and before the first positive guest advance. | ✓ VERIFIED | `host_dmg_battery_session` asserts import event precedes first core advance. The hidden app restart result independently asserts import precedes first advance (`import=3`, `first-advance=10`). `LFHostSession` prepares the save only after accepted `lf_load`; the first advancement follows that preparation. |
| 5 | Orderly session close, application quit, and content replacement use the serialized stop path that exports the quiescent battery media before destroying the instance. | ✓ VERIFIED | `saveBatteryMediaBeforeDestroy` copies and validates the 8,192-byte SDK media span and writes it from the serialized stop queue immediately before `lf_destroy`. The no-audio `host_dmg_battery_session` asserts export event precedes destroy, and the app restart journey exercises normal app close. The app's quit and replacement routes are wired through the same drain/stop completion path; prior Phase 5 lifecycle evidence covers those triggers. A separate Phase 6 app-level battery restart is not run for quit/replacement. |
| 6 | The guide gives the supported A78/DMG paths, fixed keys, standard full-screen and local orderly-close save behavior. | ✓ VERIFIED | Checked the route, fixed keyboard mapping, View/full-screen behavior and save lifecycle text in `docs/native-macos-host.md`; the documentation contract passed. |
| 7 | The guide identifies the exact profile/fixture/platform limits and distinguishes cartridge battery RAM from snapshots. | ✓ VERIFIED | The guide limits persistence to the generated DMG MBC1 battery fixture, does not claim retail-title or other-platform qualification, and explicitly says machine snapshots remain unsupported. The `--docs` contract passed. |
| 8 | Invalid records leave guest defaults active, disable persistence for that session, and report one save-specific warning. | ✓ VERIFIED | `host_dmg_battery_session` checked default RAM (`byte 0 = 0`, remaining bytes `$FF`), no import, no export, one rejected outcome callback, and unchanged tampered bytes. The app maps that outcome to the concise footer/accessibility text “DMG save could not be restored. Starting fresh.” |
| 9 | A pre-rename write failure preserves the prior record, completes stop, and permits later recovery. | ✓ VERIFIED | The 11/20 final headless three-process output reports `failure=old-save-preserved shutdown=pass recovery=pass`; the failure stage records `export-before-destroy=failed-preserved`, and the third stage restores the previous checkpoint and advances. |
| 10 | Verification stays focused: DMG save/session checks, the A78 regression and product boundary pass without broad/full-screen UI reruns. | ✓ VERIFIED | The final six-test CTest gate passed in 1.81 s: `host_tracer`, `host_dmg_battery_session`, `host_dmg_battery_save`, `native_dmg_save_restart`, `native_dmg_save_app_restart`, and `product_bundle_boundary`. No full-screen or full Phase 5 UI suite was run. |

**Score:** 10/10 must-haves verified.

### Required Artifacts

| Artifact | Expected | Status | Details |
|---|---|---|---|
| `src/macos-host/LFHostBatterySave.m` | Versioned identity-bound DMG save store | ✓ VERIFIED | Exact profile/configuration/content key; envelope revalidates profile, configuration, cartridge digest, SDK media identity, 8,192-byte extent, and payload digest. FIFO paths are opened nonblocking then rejected as non-regular. Writes lock the store, compare the version observed on restore, stage and validate before rename, then reopen/read back; a failed readback restores the prior record or removes a first unconfirmed record. |
| `src/macos-host/LFHostSession.m` | Serialized import/export lifecycle | ✓ VERIFIED | Imports after successful load before first advance; exports from orderly stop after audio/core work is quiescent and before instance destruction. |
| `tests/installed-macos-host/run-native-dmg-save-app-restart.sh` | Hidden actual app normal close and fresh-process restore | ✓ VERIFIED | Uses `open -g -n -a`, accessory mode and ordered-out window; requires literal independent checkpoint results and exact-process exit. |
| `tests/installed-macos-host/run-native-dmg-save-restart.sh` | Headless failure/recovery | ✓ VERIFIED | Three fresh `host_tracer` processes with an isolated save root and exact stage results. |
| `docs/native-macos-host.md` | Supported route and limit guidance | ✓ VERIFIED | Documentation contract passed. |
| `tests/fixtures/gabbaboy/README.md` | Fixture provenance and independent checkpoints | ✓ VERIFIED | Records exact generated fixture digest, MBC1 8 KiB battery span, and independent 0→1→2 literals. |

All declared artifact existence/substance checks passed (06-01: 4/4; 06-02: 2/2; 06-03: 4/4). The key-link command's literal-text heuristic did not recognize Objective-C type/method wiring; manual source tracing confirmed the session/store calls, app drain ownership, app bundle runner arguments, and independent fixture oracle linkage.

### Key Link Verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| `LFHostSession.m` | `LFHostBatterySave.m` | SDK media copy, validated import and staged export | ✓ WIRED | Session constructs store/identity after accepted load, invokes `readPayloadForIdentity` then `lf_import_media`, and on stop invokes `writePayload` before `lf_destroy`. |
| `LFHostApplication.m` | `LFHostSession.m` | close/quit/replacement drain and save outcome | ✓ WIRED | App binds the single save-outcome callback and routes close, terminate and replacement through the session's stop/drain completion path. |
| `run-native-dmg-save-app-restart.sh` | product app/session | background LaunchServices start and exact-process result tracking | ✓ WIRED | Runner launches the actual bundle for both stages and validates checkpoint, lifecycle marker, result path and process exit. |
| `LFHostBatterySaveTests.m` | `LFHostBatterySave.m` | parser and pre-rename failure seam | ✓ WIRED | Store test exercises mutation cases and the injected pre-rename failure against an isolated scratch root. |
| `run-native-dmg-save-restart.sh` | `host_tracer` / session | direct fresh processes and independent checkpoints | ✓ WIRED | Three stage arguments select first/failure/recovery paths; each process must write its exact expected result. |
| fixture README | generated fixture / oracle | literal progress checkpoints | ✓ WIRED | Fixture oracle checks byte zero and the remaining RAM span against independent constants. |

### Data-Flow Trace

| Artifact | Data | Source | Produces real data | Status |
|---|---|---|---|---|
| `LFHostSession.m` → `LFHostBatterySaveStore` | 8 KiB battery span | `lf_copy_media` and SDK-reported media identity/extent | Yes | ✓ FLOWING |
| `LFHostBatterySaveStore` → `lf_import_media` | Validated persisted payload | Identity-bound envelope reader | Yes | ✓ FLOWING |
| `LFHostSession.m` stop path → store | Quiescent guest battery bytes | SDK media export before `lf_destroy` | Yes | ✓ FLOWING |

### Behavioral Spot-Checks

| Behavior | Command/evidence | Result | Status |
|---|---|---|---|
| Focused save/session, A78 and product-boundary gate | `ctest --test-dir build/macos-player --no-tests=error -R '^(host_tracer|host_dmg_battery_session|host_dmg_battery_save|native_dmg_save_restart|native_dmg_save_app_restart|product_bundle_boundary)$' --output-on-failure --output-log build/macos-player/phase6/focused-ctest-final.log` | 6/6 passed; 1.81 s | ✓ PASS |
| Guide contract | `./scripts/check-macos-player.sh --docs` | `product_documentation: result=pass` | ✓ PASS |
| Restart and store evidence | `build/macos-player/Testing/Temporary/LastTest.log` | App checkpoint 1→2; headless failure-preservation and third-process recovery pass. Store assertions report `stale=preserved fifo=refused post-rename-readback=rollback-preserved`. | ✓ PASS |
| Runner syntax | `sh -n` on both new restart runners | Exit 0 | ✓ PASS |

The tests contain no disabled cases in the scoped battery test files. The fixture's expected progress bytes are independent literal values, not copied from exported save data. No probe is declared by these plans.

### Requirements Coverage

| Requirement | Source Plan | Status | Evidence |
|---|---|---|---|
| SAVE-07 | 06-01 | SATISFIED | Hidden app normal-close/fresh-process restart reaches the independent next checkpoint after import-before-advance. |
| VERIFY-05 | 06-01, 06-03 | SATISFIED | Malformed/mismatched envelope refusal preserves bytes; injected pre-rename failure preserves prior save and a distinct process restores it. |
| DOC-03 | 06-02, 06-03 | SATISFIED | Focused docs contract passes; guide includes controls, full-screen, exact profile/fixture/platform limits, and snapshot distinction. |

### Decision Coverage

The GSD decision-coverage check reports **7/7 trackable Phase 6 decisions honored**. The verification honors the test-only hidden presentation bootstrap and does not claim it is production behavior.

### Anti-Patterns Found

None in the scoped save store, tests, runners, fixture guide or player guide. The implementation does not call `fsync`; neither the code nor guide claims power-loss durability. Same-directory atomic replacement and readback are demonstrated for the tested process/write failure boundary only.

## Limits and Remaining Coverage

- Evidence is limited to the generated 32 KiB DMG MBC1 test cartridge with an 8 KiB battery span on macOS arm64. It does not establish named retail-game compatibility, another profile/platform, hardware behavior, or public-release qualification.
- The app-level restart journey exercises normal window close. Quit and content replacement reach the same tested serialized stop/save path and are covered by prior Phase 5 drain-lifecycle evidence, but no separate Phase 6 app-level restart is run for those two triggers.
- The store test injects a post-rename readback failure and verifies rollback, but this is not an OS crash or power-loss simulation. The per-store `flock` and stale-version conflict path are implemented; simultaneous lock contention itself was not separately stress-tested. Machine snapshots, periodic writes, and save history remain unsupported.
- The full Phase 5 GUI suite and full-screen tests were not rerun. This phase did not start hosted CI; the exact focused gate completed locally in 1.81 seconds, so no CI bottleneck was measured.

### Human Verification Required

None for the Phase 6 roadmap success criteria. The one app-level restart criterion is automated and stayed hidden; the warning copy and accessible status are deterministic and directly checked in implementation/session coverage. Quit/replacement use the already-verified common drain and save path, with their prior lifecycle evidence retained.

### Gaps Summary

No gaps against the Phase 6 roadmap criteria or requirements. All three requirements and all seven trackable Phase 6 decisions are satisfied within the stated generated-fixture and ordinary-write boundaries.

---

_Verified: 2026-11-20T22:38:40.642Z_  
_Verifier: gsd-verifier_

---
phase: "05"
slug: a78-and-dmg-in-one-macos-player
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-20"
---

# Phase 5 Validation Audit

## Test infrastructure

The phase uses the existing installed macOS host CTests registered by `tests/installed-macos-host/CMakeLists.txt`. The canonical macOS arm64 build supplies generated test fixtures; the product-only bundle is checked separately for fixture and test-harness leakage. The accepted UI contract and execution evidence are in [05-UI-SPEC.md](05-UI-SPEC.md), [05-VERIFICATION.md](05-VERIFICATION.md), and [05-INTEGRATION.md](05-INTEGRATION.md).

This is a retrospective coverage audit. The final serial suite was rerun after the review fixes and final product compile-guard change. I checked the current ordered CTest inventory, JUnit, and run log against one another; all contain the same 24 tests with no failures or skips.

## Requirement verification map

| Requirement | Observable behavior | Exact final-suite tests | Result |
|---|---|---|---|
| HOST-05 | The normal picker routes A78 and DMG content to their selected sessions, rejects CGB-only content with a retry path, preserves cancel/replacement behavior, and does not let a filename extension select a route. | `native_profile_player`, `native_open_retry`, `host_dmg_session`, `host_tracer`, `host_content` | Pass |
| HOST-06 | The production view presents DMG at 160×144 with the approved four-shade palette, aspect fit, nearest-neighbor scaling, and black letterboxing; the A78 view remains intact. | `native_profile_player`, `host_dmg_display`, `host_display` | Pass |
| HOST-07 | Arrows, Z, X, Return, and Shift reach the DMG guest; releases, independent Shift keys, focus loss, profile replacement, and shutdown clear held input. A78 controls remain intact. | `host_dmg_input_controls`, `host_dmg_input`, `host_input_session`, `host_input`, `native_profile_player` | Pass |
| HOST-08 | Generated DMG signed-16 interleaved stereo reaches the 48 kHz native graph with left/right channels intact; malformed metadata and incomplete frames are refused. A78 mono, mute, timing, and drain behavior remain intact. | `host_dmg_audio`, `host_dmg_session`, `host_audio`, `host_timing`, `host_tracer` | Pass |
| HOST-09 | Actual AppKit full-screen entry and exit preserve the active A78 or DMG session and guest advancement; supervised app cleanup completes. | `native_full_screen_a78`, `native_full_screen_dmg`, `native_smoke_cleanup_controls`, `native_window_smoke`, `native_lifecycle` | Pass |
| REG-02 | A78 controls, pause/resume, mute, reset, open/close, and ordered shutdown regressions pass, and no CGB route or test fixture enters the product bundle. | Complete 24-case suite; especially `host_tracer`, `host_input`, `host_input_session`, `host_timing`, `host_display`, `host_audio`, `native_profile_player`, `native_open_retry`, `native_lifecycle`, `product_bundle_boundary`, `product_bundle_boundary_controls` | Pass |

The exact test cases were present in the final inventory and each appears once in the JUnit report. The tests cross the required boundaries: installed public SDK session, real generated guest observations, native audio render graph, production picker/view, and real AppKit full-screen transitions. The product boundary controls exercise fixture/test-switch exclusions. The local developer archive mutation controls separately accepted one valid archive and rejected 20 mutations, as recorded in the integration evidence.

## Final evidence

The recorded phase gate used the canonical installed-host build and one serial CTest run. Its output reports 24/24 passed in 28.57 seconds. The inventory and JUnit contain the same 24 tests in the same order; JUnit records zero failures, errors, or skips. `native_open_retry` also passed 1/1 in 13.32 seconds after its test timeout was raised; the supervisor verified the app process exited. The full suite then passed on the final compile-guard source.

| Artifact | Path | SHA-256 |
|---|---|---|
| Full serial run log | `build/macos-player/phase-05-final-full.log` | `b0ff068f7ae7effafdb7f37bf120da53e55639b0d3672ef16bc1855fbc75452b` |
| Full serial JUnit | `build/macos-player/phase-05-final-full.junit.xml` | `c999fb0db87ee27c184910dcd57c8b950f18f6f590db80fe0fed2b82520c9a65` |
| Full test inventory | `build/macos-player/phase-05-final-inventory.json` | `6875d2e451797de657ccb6ffa86a976c4143f1b6667fcae6e6f4d4249616ddf2` |

The source, package, fixture, executable, and app identities for this run are recorded in [05-INTEGRATION.md](05-INTEGRATION.md). The Phase 4 current-source relocated-consumer prerequisite is recorded in [04-POST-PHASE5-REFRESH.md](../04-gabbaboy-dmg-consumer-qualification/04-POST-PHASE5-REFRESH.md).

## Audit result

| Metric | Count |
|---|---:|
| Gaps found | 0 |
| Resolved by new tests | 0 |
| Escalated | 0 |
| Manual-only acceptance items | 0 |

Every Phase 5 requirement has passing behavioral coverage and retained final-run evidence. No test file was needed or added. No test suite was run solely for this audit. Battery-save persistence remains Phase 6 scope.

## Validation Audit 2026-11-20

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |

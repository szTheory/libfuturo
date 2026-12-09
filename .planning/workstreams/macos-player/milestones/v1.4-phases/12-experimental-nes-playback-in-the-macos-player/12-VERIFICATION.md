---
phase: 12-experimental-nes-playback-in-the-macos-player
verified: 2026-12-07T21:35:13Z
status: passed
score: 6/6 must-haves verified
covered_files:
  - .planning/workstreams/macos-player/phases/12-experimental-nes-playback-in-the-macos-player/12-01-PLAN.md
  - .planning/workstreams/macos-player/phases/12-experimental-nes-playback-in-the-macos-player/12-01-SUMMARY.md
  - .planning/workstreams/macos-player/phases/12-experimental-nes-playback-in-the-macos-player/12-02-PLAN.md
  - .planning/workstreams/macos-player/phases/12-experimental-nes-playback-in-the-macos-player/12-02-SUMMARY.md
  - .planning/workstreams/macos-player/phases/12-experimental-nes-playback-in-the-macos-player/12-03-PLAN.md
  - .planning/workstreams/macos-player/phases/12-experimental-nes-playback-in-the-macos-player/12-03-SUMMARY.md
  - .planning/workstreams/macos-player/phases/12-experimental-nes-playback-in-the-macos-player/12-04-PLAN.md
  - .planning/workstreams/macos-player/phases/12-experimental-nes-playback-in-the-macos-player/12-04-SUMMARY.md
  - .planning/workstreams/macos-player/phases/12-experimental-nes-playback-in-the-macos-player/12-05-PLAN.md
  - .planning/workstreams/macos-player/phases/12-experimental-nes-playback-in-the-macos-player/12-05-SUMMARY.md
  - .planning/workstreams/macos-player/phases/12-experimental-nes-playback-in-the-macos-player/12-CONTEXT.md
  - .planning/workstreams/macos-player/phases/12-experimental-nes-playback-in-the-macos-player/12-REVIEW.md
  - .planning/workstreams/macos-player/phases/12-experimental-nes-playback-in-the-macos-player/12-SECURITY.md
  - .planning/workstreams/macos-player/phases/12-experimental-nes-playback-in-the-macos-player/12-UI-REVIEW.md
  - .planning/workstreams/macos-player/phases/12-experimental-nes-playback-in-the-macos-player/12-UI-SPEC.md
  - .planning/workstreams/macos-player/phases/12-experimental-nes-playback-in-the-macos-player/12-VALIDATION.md
  - .planning/workstreams/macos-player/phases/12-experimental-nes-playback-in-the-macos-player/evidence/experimental-nes-v0120-native.json
  - .planning/workstreams/macos-player/phases/12-experimental-nes-playback-in-the-macos-player/evidence/nesturbator-v0120-consumer-postreview.json
  - CMakeLists.txt
  - cmake/NesturbatorReleasePackage.cmake
  - cmake/NesturbatorReleaseReceipt.cmake
  - cmake/libfuturoConfig.cmake.in
  - docs/native-macos-host.md
  - docs/nesturbator-profile.md
  - scripts/check-macos-player.sh
  - scripts/check-nesturbator-archive-architecture.sh
  - scripts/check-nesturbator-package.sh
  - scripts/install-macos-player-local.sh
  - scripts/nesturbator-package-acquisition.sh
  - src/macos-host/CMakeLists.txt
  - src/macos-host/LFAudioOutput.h
  - src/macos-host/LFAudioOutput.m
  - src/macos-host/LFContentReader.h
  - src/macos-host/LFContentReader.m
  - src/macos-host/LFDisplayAdapter.h
  - src/macos-host/LFDisplayAdapter.m
  - src/macos-host/LFHost.h
  - src/macos-host/LFHostApplication.m
  - src/macos-host/LFHostSession.m
  - src/macos-host/LFInputState.h
  - src/macos-host/LFInputState.m
  - src/macos-host/NesturbatorNoticeVerification.cmake
  - src/nesturbator_adapter.c
  - tests/installed-consumer/nesturbator-package/CMakeLists.txt
  - tests/installed-consumer/nesturbator-package/session.c
  - tests/installed-macos-host/CMakeLists.txt
  - tests/installed-macos-host/LFContentTests.m
  - tests/installed-macos-host/LFDisplayTests.m
  - tests/installed-macos-host/LFHostAudioTests.m
  - tests/installed-macos-host/LFHostInputTests.m
  - tests/installed-macos-host/LFHostTests.m
  - tests/installed-macos-host/LFHostTimingTests.m
  - tests/installed-macos-host/LFInputTests.m
  - tests/installed-macos-host/check-product-boundary.py
  - tests/installed-macos-host/native-smoke-cleanup.sh
  - tests/installed-macos-host/native-smoke-supervisor.m
  - tests/installed-macos-host/run-native-smoke.sh
  - tests/installed-macos-host/test-local-player-installer.sh
  - tests/installed-macos-host/test-native-smoke-cleanup.sh
  - tests/installed-macos-host/verify-local-player-install.py
covered_digest: "v4:sha256:bd2b7679f37e8d2dfec9be6eb61fb723e48d2c7386fd5c25c626af3557f7295c"
behavior_unverified: 0
overrides_applied: 0
decision_coverage:
  honored: 9
  total: 9
  not_honored: []
---

# Phase 12 verification — Experimental NES playback on macOS

**Passed.** A user can open a local NES file in the installed Apple Silicon player using Nesturbator v0.1.20. Native acceptance exercised generated NROM content through the player’s AppKit playback path. The installed product opened its system picker and returned to its idle window when the picker was canceled. The signed product and the test host use the same production playback implementation. No personal game was opened.

## Goal achievement and requirements coverage

| Requirement | Verified outcome | Evidence |
|---|---|---|
| PLAYER-01 | A selected file reaches the exact NTSC profile. Admission enforces the 64 MiB limit and explains failures with a usable retry. | Independently ran `host_content --nes-admission` at 64 MiB minus one, at the limit and one byte above it. Independently ran `host_tracer --nes-session` and observed profile mismatch rejection before instance creation. The final `native_nes_interaction` journey exercises malformed, unsupported, oversized and mismatched selections followed by retry. |
| PLAYER-02 | The native game view receives the expected 256 × 240 RGB24 frame. Mono signed 16-bit PCM at 48 kHz reaches system audio. | The session tracer compared the first surface with an independent public-API instance. `host_display --nes-display` checked literal pixel conversion, stride, extent and geometry. `native_nes_playback` recorded layer output and a system playback completion. The audio check exercised both 798- and 799-sample input blocks, a non-silent ramp and 800 output frames per host interval. |
| PLAYER-03 | Arrow keys move, Z and X operate A and B, Return starts and Shift selects. Focus loss and teardown release input. The app maintains its own nominal 60 Hz presentation deadlines. | The native input and interaction checks exercise presses, simultaneous keys, release, focus loss and replacement. Lifecycle checks exercise orderly close and quit. `host_nes_timing` verifies short and long deadline sequences against 60/1 with the public core cadence at 0/0. The footer and accessibility help give the key mappings. |
| PLAYER-04 | The UI and guide identify Experimental NES, Nesturbator v0.1.20 and the profile. The bundle contains its required notices. The guide and accessibility help explain the save limitation. | The product inventory requires exactly the expected resources, rejects game and test content and checks notice hashes. The installed app passed strict signature verification. The visible footer shows the keys and exact package. The save warning is in accessibility help and the guide. |
| PLAYER-05 | Canceling the native picker preserves the current session. A failed replacement drains it and offers another Open action with cleared display, audio and input. | The recorded AppKit interaction checks the session generation, continued guest advancement, live audio, frame retention and focus through a real cancel callback. The failure and retry journeys check stale-output removal, held-key release, sanitized messages and a successful subsequent selection. Startup and steady terminal JAM controls verify one teardown and retry availability. |
| PLAYER-06 | The pinned macOS arm64 package, paired receipt, source revision, public consumer and installed app can be traced to the tested artifacts. | The package verifier recorded successful upstream and local attestation checks for both files. The relocated consumer ran with the checkout, package build and original stage inaccessible. It checked concrete frame, input, audio and buffer outcomes. Independently verified the installed bundle’s executable, full inventory, notices and signature against the qualified product. |

The six roadmap truths and each plan-specific installation or regression condition passed. All nine tracked decisions have implementation evidence. Plans 12-01 through 12-03 document the initial v0.1.15 work. Plans 12-04 and 12-05 repeat the package and host checks for the selected v0.1.20. The final result uses the later package. The installed SDK’s schema-v3 receipt independently hashes to the accepted receipt digest, declares `receipt_kind=provider-release-asset` and identifies release source `939bfbed1c72586fa101959794b60039f31754e8`. The installed static Nesturbator library matches the relocated consumer record.

## Artifacts, wiring and data flow

All 20 declared plan artifact checks passed. The textual link checker followed four links directly. Six other links use Objective-C dispatch or generated CMake configuration. Source inspection and executable checks establish those connections:

- **File to session.** The Open button and menu call `openContent:`. The AppKit sheet supplies the selected URL, the replacement lifecycle creates the session, and `openContentAtPath:completion:` calls the bounded reader. The accepted bytes reach the public load API.
- **Input to core.** The window installs input handlers on the game view. They call `setInputButtons:` on the session. Each advance masks the sampled buttons and invokes `lf_set_input` before `lf_advance`.
- **Core to screen and speaker.** The serial session validates the public frame result, stride, extent, owned pixel data and audio count. The host display adapter converts the actual RGB24 result into a display surface. The native game view presents that surface. The audio output resamples accepted NES packets to the host interval and schedules the data in the native engine.
- **Release to installed consumer.** The package build validates the receipt and archive before importing the provider. CMake generates and installs the LibFuturo configuration with relative paths and hashes. Both the standalone consumer and host load that installed config. The host enables the experimental route only when its identity fields match.
- **Candidate to local app.** The installer checks exact target activity after staging, verifies the placed bundle and preserves the prior bundle on rollback. Fourteen isolated controls exercised active deferral, inconclusive process status, concurrency, interrupted replacement and recovery. The product launch smoke and the installed product had identical executable digests.

## Independent spot checks

| Command or record | Result |
|---|---|
| `build/macos-player-nes/host_content --nes-admission` | Passed. Oversize content was refused before allocating or reading its body. |
| `build/macos-player-nes/host_display --nes-display` | Passed. Literal pixel, geometry and malformed-input assertions held. |
| `build/macos-player-nes/host_tracer --nes-session build/macos-player-nes/nesturbator-fixture-emitter/nesturbator_package_consumer` | Passed. Expected pixels and PCM, exact core ID, terminal outcomes and fixture cleanup were observed. |
| `verify-local-player-install.py` against the recorded candidate and `~/Applications/LibFuturo.app` | Passed. The signed executable, product file inventory and designated requirement matched. |
| Final native CTest log | Inspected the 39-test run, including product launch, playback, live audio, picker, retry, full-screen, lifecycle, and prior Atari and Game Boy paths. The restricted workspace’s earlier LaunchServices and CoreAudio failures were superseded by the passing native run. |
| Phase 11 public-consumer regression | The Phase 12 post-review invocation of the canonical package verifier reran isolation, real generated-frame observations and refusal controls for v0.1.20. Its published result was `exact-package-moved-consumer-pass`. |

No additional probe script or deferred human-check block was declared. The agent-run native journeys cover the agreed acceptance checks. The project’s case-specific rendered UI review records the subjective presentation observations already made.

## Negative checks and limits

The package verifier rejects substituted content, architecture, release identity and imported paths. The product boundary and install checks refuse ROM resources or test-only surfaces, and verify the three upstream notices. Fixed player errors and private-path sentinel checks protect selected file information. NES battery RAM and snapshots have no player persistence route. The active-app checks exercise safe deferral before replacement. These controls and the guide cover the plans’ explicit prohibitions.

The requirement-linked tests use literal expectations for pixels and sample limits, an independent public API instance for host presentation, and multi-step lifecycle assertions. The review found no circular fixture generation, unresolved debt marker or disabled requirement test. Earlier `XXXXXX` matches are temporary-file templates. The UI review records three follow-ups for the save warning, idle keyboard legend and footer layout. The verified scope is one local macOS arm64 experimental profile with generated content. Named-game compatibility, persistent NES saves, broad formal support and public distribution remain outside the phase.

[Package and relocated consumer evidence](evidence/nesturbator-v0120-consumer-postreview.json) · [Native and install evidence](evidence/experimental-nes-v0120-native.json) · [UI review](12-UI-REVIEW.md) · [Validation](12-VALIDATION.md) · [Security](12-SECURITY.md) · [Code review](12-REVIEW.md)

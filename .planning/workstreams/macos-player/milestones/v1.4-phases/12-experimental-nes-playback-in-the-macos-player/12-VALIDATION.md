---
phase: "12"
slug: experimental-nes-playback-in-the-macos-player
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-12-07"
---

# Phase 12 — Validation Strategy

## Test Infrastructure

| Property | Value |
|---|---|
| **Framework** | CMake/CTest; Objective-C and C behavioral executables; supervised native AppKit journeys; Bash package/build drivers; Python bundle readback |
| **Config** | `tests/installed-macos-host/CMakeLists.txt`, package verifier scripts, and the phase's dedicated `build/macos-player-nes` tree |
| **Quick run** | `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 ./scripts/check-macos-player.sh --tests '^(host_nes_admission|host_nes_session|host_nes_display|host_nes_timing|host_nes_audio|host_nes_input)$'` |
| **Full no-install run** | `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 LIBFUTURO_SKIP_LOCAL_PLAYER_INSTALL=1 ./scripts/check-macos-player.sh --build` |
| **Package/relocation run** | `bash scripts/check-nesturbator-package.sh --verify --evidence .planning/workstreams/macos-player/phases/12-experimental-nes-playback-in-the-macos-player/evidence/nesturbator-v0120-consumer-postreview.json` |
| **Required host** | macOS arm64 with AppKit, LaunchServices, and CoreAudio access for native UI/audio cases |

## Sampling Rate

- Use the focused CTest group after changes to a player boundary; keep the complete native suite as the phase acceptance gate.
- The complete host-capable suite recorded for the exact v0.1.20 candidate passed **39/39**. The fourteen isolated installer controls and exact installed-bundle verifier also passed.
- The rendered generated-NROM UI and accessibility tree were inspected on the native candidate. No user ROM was used.
- The native acceptance tests require a host-capable macOS context. An earlier restricted-workspace run reported five AVFAudio component failures; it is superseded by the recorded full host-capable 39/39 run. The retained local CTest failure file corresponds to that restricted attempt, not the final qualification.

## Per-Requirement Verification Map

| Requirement | Observable behavior | Automated coverage | Final observed result | Status |
|---|---|---|---|---|
| PLAYER-01 | Bounded `.nes` admission, exact profile selection, distinct malformed/unsupported/oversize/mismatch handling, and retry after errors | `host_nes_admission`, `host_nes_session`, `native_nes_interaction`, `native_open_retry` | Native suite 39/39; reader checks 64 MiB minus one, exact limit, and limit plus one before read/allocation; native retry/error journey passed | green |
| PLAYER-02 | Verified RGB24/256×240 frame reaches AppKit/CoreGraphics; mono signed-16-bit 48 kHz audio obeys the 799-sample bound and generated fixture oracle | `host_nes_session`, `host_nes_display`, `host_nes_audio`, `native_nes_playback` | Native suite 39/39; first-frame oracle, rendered fixture, scheduled PCM, display geometry and 798/799 acceptance with 800 refusal passed | green |
| PLAYER-03 | Fixed accessible key map, focus/replacement/error/close release, and explicit host 60/1-Hz timing independent of provider 0/0 cadence | `host_nes_input`, `host_input`, `host_nes_timing`, `native_nes_interaction`, `native_full_screen_nes`, `product_documentation` | Native suite 39/39; interaction, timing and documentation checks passed; rendered UI/accessibility inspection confirmed controls | green |
| PLAYER-04 | Experimental identity and exact provider/profile, license notices, timing/save limits, and ROM-free product bundle | `product_documentation`, `product_bundle_boundary`, `product_bundle_boundary_controls`, exact installed-bundle verifier | Native suite 39/39; product boundary and installed readback passed; rendered UI/accessibility inspection confirmed the profile label and caveats | green |
| PLAYER-05 | Real picker cancellation preserves the active session; failed replacement clears stale output/input, sanitizes feedback, and allows retry | `native_nes_interaction`, `native_open_retry`, `host_nes_admission` | Native suite 39/39; actual AppKit cancel callback, preserved session/picture/audio, held-key release at replacement, safe typed errors, and retry passed | green |
| PLAYER-06 | Only the immutable v0.1.20 arm64 archive and paired receipt bind to the source digest; relocated public consumer and installed native app use those exact bytes | `bash scripts/check-nesturbator-package.sh --verify --evidence .planning/workstreams/macos-player/phases/12-experimental-nes-playback-in-the-macos-player/evidence/nesturbator-v0120-consumer-postreview.json`, `host_nes_session`, `native_nes_playback`, `experimental_nes_installer_controls`, `python3 tests/installed-macos-host/verify-local-player-install.py <evidence.json> <candidate.app> <installed.app>` | Package/receipt verifier and moved-prefix consumer passed; native suite 39/39; installer controls 14/14; installed-bundle identity, executable, notices, and signature readback passed | green |

The complete suite is available with `ctest --test-dir build/macos-player-nes --no-tests=error --output-on-failure`; the canonical full command above also checks the package, product boundary and no-install candidate before CTest. The exact package run additionally checks refusal controls and the relocated public consumer.

## Manual and Host-Only Evidence

The native rendered-UI/accessibility inspection is an observed host-only check rather than a deterministic CI assertion. It passed against the generated synthetic NROM and confirmed the rendered frame, **Experimental NES** identity, keyboard guide, and persistence caveat. This judgment does not leave a PLAYER requirement unresolved; app labels, documentation, bundle resources, and accessibility behavior also have automated checks. No user-content compatibility judgment was part of this phase.

## Gap Audit

No validation gaps remain within PLAYER-01 through PLAYER-06. The earlier replacement-cancel, held-input, full-screen/long-basename and receipt-binding gaps are covered by the later Phase 12 plans and their passing checks. No test or implementation file was changed for this audit; all implementation and test behavior was already exercised by the exact-candidate qualification. The recorded external limit remains scope: **Experimental NES** does not claim broad title/board support, persistent NES saves, or public release readiness.

## Validation Sign-Off

- [x] Each PLAYER requirement has executable behavioral coverage and a recorded passing result.
- [x] The complete native CTest run passed 39/39 in the required host-capable context.
- [x] Installer controls passed 14/14 and the installed-bundle readback passed.
- [x] Rendered generated-NROM UI and accessibility evidence passed; no personal ROM was used.
- [x] No additional test file was needed; the existing suite fills the identified gaps.
- [x] Implementation files were left read-only; no files were staged or committed.

**Audit result:** 0 unresolved PLAYER requirement gaps. The verification outcomes and artifact identities are recorded in `evidence/nesturbator-v0120-consumer-postreview.json` and `evidence/experimental-nes-v0120-native.json`.

## Validation Audit 2026-12-07

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |

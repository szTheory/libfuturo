---
phase: "01"
slug: "product-a78-playback-app"
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-12"
---

# Phase 01 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CTest with standalone Objective-C/C checks and bounded macOS app supervisors |
| **Config file** | `tests/installed-macos-host/CMakeLists.txt` |
| **Quick run command** | `./scripts/check-macos-player.sh --tests '<focused CTest regex>'` |
| **Full suite command** | `./scripts/check.sh` |
| **Estimated runtime** | Canonical `./scripts/check.sh`: 289.85 seconds on local macOS arm64; final run passed 51/51 CTests and 64/64 required-result validations |

---

## Sampling Rate

- **While iterating on a task:** Run the narrowest relevant CTest selection through `scripts/check-macos-player.sh`; rebuild only changed targets.
- **After each plan wave:** Run its focused CTest subset and verify native-app cleanup. Do not repeat the full SDK/package route for each dependent source extraction.
- **Before `$gsd-verify-work`:** The final canonical suite and installed product-bundle checks passed; results are preserved in the phase verification report and its covered evidence set.
- **Max feedback latency:** 120 seconds for a focused individual test; bounded longer app lifecycle tests report their own timeout.

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 01-01 | 01 | 1 | APP-02 | T-01-02, T-01-03 | Product launches through the shared controller into its picker and exits under exact-process supervision | installed app smoke | `ctest --test-dir build/macos-player --no-tests=error -R '^product_launch_smoke$' --output-on-failure` | ✅ | ✅ passed |
| 01-02 | 01 | 1 | HOST-01, INPUT-01, LIFECYCLE-01 | T-01-01, T-01-10 | Product and tests use one serialized session implementation and preserve relocation isolation | session/relocation integration | `ctest --test-dir build/macos-player --no-tests=error -R '^(host_tracer|host_timing|product_launch_smoke)$' --output-on-failure` | ✅ | ✅ passed |
| 01-03 | 01 | 1 | HOST-02, INPUT-01 | T-01-07, T-01-10 | Bounded content rejection, keyboard mapping and guest-boundary sampling survive product-source promotion | content/input integration | `ctest --test-dir build/macos-player --no-tests=error -R '^(host_content|host_input|host_input_session|product_launch_smoke)$' --output-on-failure` | ✅ | ✅ passed |
| 02-01 | 02 | 2 | VIDEO-01 | T-01-04 | Product-owned display adapter retains independent pixel, scaling, and geometry checks | display integration | `ctest --test-dir build/macos-player --no-tests=error -R '^(host_display|native_window_smoke|product_launch_smoke)$' --output-on-failure` | ✅ | ✅ passed |
| 02-02 | 02 | 2 | AUDIO-01 | T-01-06 | Native PCM scheduling, mute, callback retirement, and shutdown remain ordered | audio/session integration | `ctest --test-dir build/macos-player --no-tests=error -R '^(host_audio|host_timing|native_window_smoke)$' --output-on-failure` | ✅ | ✅ passed |
| 02-03 | 02 | 2 | DOC-01 | T-01-04, T-01-05 | Standalone construction uses installed packages and allowlisted notices; user guidance matches scope | build + contract checks | `./scripts/check-macos-player.sh --build && ./scripts/check-macos-player.sh --docs` | ✅ | ✅ passed |
| 03-01 | 03 | 3 | APP-02, HOST-02 | T-01-09 | Session and reader injection exists only in test compilation | target-confinement integration | `./scripts/check-macos-player.sh --tests '^(host_tracer|host_content|host_input_session|host_timing|product_launch_smoke)$'` | ✅ | ✅ passed |
| 03-02 | 03 | 3 | APP-02, AUDIO-01 | T-01-05, T-01-09 | Actual bundle rejects test surfaces, forbidden arguments, fixtures, and missing/altered resources | bundle negative controls | `./scripts/check-macos-player.sh --tests '^(product_bundle_boundary|product_bundle_boundary_controls|host_audio|product_launch_smoke)$'` | ✅ | ✅ passed |
| 03-03 | 03 | 3 | HOST-01, HOST-02 | T-01-07, T-01-08, T-01-10 | Picker cancel/replacement, invalid content, privacy, cleanup and retry are proven through the installed consumer | installed app end-to-end | `./scripts/check-macos-player.sh --tests '^(host_content|host_tracer|native_open_retry|product_picker_contract|product_picker_controls|product_bundle_boundary|product_launch_smoke)$'` | ✅ | ✅ passed |

The final canonical run exercised the required source, installed-package, and relocated macOS-host routes after these focused plan checks. It passed all 51 CTests and all 64 required-result validations; no coverage gap was found.

### Current control follow-up coverage — 2026-11-16

The post-phase Atari 7800 control changes reuse Phase 1's host-input test boundary; this supplement records their current evidence without changing Phase 1's original requirement scope or historical canonical result.

| Follow-up behavior | Current check | Evidence |
|---|---|---|
| Z/X and Space aliases, both fire buttons, typed-letter and US physical-position mappings, independent held keys, releases, focus loss, and typed-letter precedence on a conflicting key event | `./scripts/check-macos-player.sh --tests '^(host_input|host_input_session)$'` | Current-source host input checks passed 2/2. `LFInputTests.m` includes the conflict case where key code 6 and typed `s` resolve to Player 2 Down, and `LFHostInputTests.m` exercises all 16 two-button masks through the generated Muhtari session, including X, Space, G, and F. |
| Keyboard Reset and Game-menu Reset pulse/release | Same `host_input_session` check | The session oracle checks keyboard and menu Reset, one-frame release, input sampling, and subsequent guest progress. |
| Updated user guide and in-app accessible controls help | `./scripts/check-macos-player.sh --docs`; product target build | The guide check and product build pass. The in-app `accessibilityHelp` text is source/review checked; no automated assertion currently reads that runtime accessibility string. |

These follow-up checks do not establish DualSense/controller input, console Pause/Select, or pause support; those remain outside Phase 1's acceptance scope.

---

## Wave 0 Requirements

- [x] Product-owned AppKit host source/target and clean app entry point.
- [x] Test-only controls moved behind test drivers; product bundle absence negative control.
- [x] Existing focused CTest route adapted so it builds and observes the product-owned bundle.

---

## Manual-Only Verifications

All Phase 1 behavior has an agent-runnable automated check. No maintainer-run acceptance task is required. Physical speaker audibility and compatibility with particular retail titles are not claims in this phase.

---

## Validation Sign-Off

- [x] All planned tasks have an `<automated>` verify command or Wave 0 dependency.
- [x] No more than two consecutive tasks lack focused automated verification.
- [x] Wave 0 covers all missing product-boundary checks.
- [x] No watch-mode flags.
- [x] `nyquist_compliant: true` set after checks pass.

**Approval:** validated 2026-11-13

## Validation Audit 2026-11-13

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |

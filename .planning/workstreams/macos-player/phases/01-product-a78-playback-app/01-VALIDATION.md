---
phase: "01"
slug: "product-a78-playback-app"
status: draft
nyquist_compliant: false
wave_0_complete: false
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
| **Estimated runtime** | Focused checks: measured per subset; one canonical route at phase gate |

---

## Sampling Rate

- **While iterating on a task:** Run the narrowest relevant CTest selection through `scripts/check-macos-player.sh`; rebuild only changed targets.
- **After each plan wave:** Run its focused CTest subset and verify native-app cleanup. Do not repeat the full SDK/package route for each dependent source extraction.
- **Before `$gsd-verify-work`:** Full suite must be green, followed by installed product-bundle checks in the phase verification route.
- **Max feedback latency:** 120 seconds for a focused individual test; bounded longer app lifecycle tests report their own timeout.

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 03-02 | 03 | 3 | APP-02 | T-01-09 | Product bundle excludes test controls and evidence writers | source/bundle negative control | `./scripts/check-macos-player.sh --tests '^(product_bundle_boundary|product_bundle_boundary_controls|product_launch_smoke)$'` | ❌ W0 | ⬜ pending |
| 03-03 | 03 | 3 | HOST-01 | T-01-07, T-01-08 | Picker cancellation and user-selected content preserve ownership and path privacy; product has no content-path CLI | app smoke + session integration | `./scripts/check-macos-player.sh --tests '^(native_open_retry|product_picker_contract|product_launch_smoke)$'` | ✅ partial | ⬜ pending |
| 03-03 | 03 | 3 | HOST-02 | T-01-07, T-01-10 | Invalid content is bounded, rejected and released once before retry | unit + app integration | `./scripts/check-macos-player.sh --tests '^(host_content|native_open_retry|product_picker_controls)$'` | ✅ partial | ⬜ pending |
| 01-03 | 01 | 1 | INPUT-01 | T-01-01 | Mappings, focus release and guest-boundary samples stay deterministic | unit + session integration | `ctest --test-dir build/macos-player --no-tests=error -R '^(host_input|host_input_session|host_timing)$' --output-on-failure` | ✅ partial | ⬜ pending |
| 02-01, 03-03 | 02, 03 | 2, 3 | VIDEO-01 | T-01-04 | Product view pixels and geometry match independent generated-diagnostic oracles | unit + app smoke | `./scripts/check-macos-player.sh --tests '^(host_display|native_window_smoke|product_launch_smoke)$'` | ✅ partial | ⬜ pending |
| 02-02, 03-02 | 02, 03 | 2, 3 | AUDIO-01 | T-01-06 | Native PCM scheduling, mute and shutdown remain orderly | unit + app integration | `./scripts/check-macos-player.sh --tests '^(host_audio|host_timing|native_window_smoke|product_launch_smoke)$'` | ✅ partial | ⬜ pending |
| 01-02, 03-03 | 01, 03 | 1, 3 | LIFECYCLE-01 | T-01-03, T-01-10 | Replace/close/quit/error paths drain admitted work and release once | session + app lifecycle integration | `./scripts/check-macos-player.sh --tests '^(host_timing|native_lifecycle|product_picker_controls)$'` | ✅ partial | ⬜ pending |
| 02-03 | 02 | 2 | DOC-01 | — | User guide covers controls, target and unsupported saves without game-compatibility claims | documentation contract | `./scripts/check-macos-player.sh --docs` | ❌ W0 | ⬜ pending |

*The focused CTest names are inherited from the current host route; Phase 1 must adapt them to product-owned sources and the bundle, or update this table with exact replacement names before validation.*

---

## Wave 0 Requirements

- [ ] Product-owned AppKit host source/target and clean app entry point.
- [ ] Test-only controls moved behind test drivers; product bundle absence negative control.
- [ ] Existing focused CTest route adapted so it builds and observes the product-owned bundle.

---

## Manual-Only Verifications

All Phase 1 behavior has an agent-runnable automated check. No maintainer-run acceptance task is required. Physical speaker audibility and compatibility with particular retail titles are not claims in this phase.

---

## Validation Sign-Off

- [ ] All planned tasks have an `<automated>` verify command or Wave 0 dependency.
- [ ] No more than two consecutive tasks lack focused automated verification.
- [ ] Wave 0 covers all missing product-boundary checks.
- [ ] No watch-mode flags.
- [ ] `nyquist_compliant: true` set after checks pass.

**Approval:** pending

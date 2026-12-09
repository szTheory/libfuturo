---
phase: "06"
slug: "local-dmg-battery-saves"
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-20"
---

# Phase 06 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CMake/CTest, Objective-C host tests, and focused shell runners |
| **Config file** | `tests/installed-macos-host/CMakeLists.txt` |
| **Quick run command** | `ctest --test-dir build/macos-player --no-tests=error -R '^(host_dmg_battery_session|host_dmg_battery_save)$' --output-on-failure` |
| **Full suite command** | `./scripts/check.sh` (not run; broader than this phase's accepted gate) |
| **Estimated runtime** | 1.81 s for the final six-test gate; docs check runtime not separately measured |

## Sampling Rate

- **After every task commit:** Each plan task includes a focused `<automated>` check; no commits were made in the shared worktree.
- **After every plan wave:** The final six-case CTest gate and static guide contract ran after implementation fixes.
- **Before `$gsd-verify-work`:** Use the focused phase gate; do not substitute the repository-wide suite.
- **Max feedback latency:** 1.81 s for the final CTest gate; the hidden app restart is 1.18 s within that run.

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 06-01-01 | 01 | 1 | SAVE-07, VERIFY-05 | T-06-01, T-06-02 | Validate identity/extent; import before guest advance and export before destroy. | integration | `ctest ... -R '^(host_dmg_battery_session|host_dmg_battery_save)$'` | ✅ | ✅ green |
| 06-01-02 | 01 | 1 | SAVE-07 | T-06-02, T-06-05 | Save on orderly close and restore in a fresh app process. | e2e | `ctest ... -R '^native_dmg_save_app_restart$'` | ✅ | ✅ green |
| 06-02-01 | 02 | 1 | DOC-03 | T-06-03 | Document supported routes, controls, full-screen, and save limits. | unit | `./scripts/check-macos-player.sh --docs` | ✅ | ✅ green |
| 06-02-02 | 02 | 1 | DOC-03 | T-06-03 | Reject missing or contradictory DMG save and compatibility claims. | unit | `./scripts/check-macos-player.sh --docs` | ✅ | ✅ green |
| 06-03-01 | 03 | 2 | VERIFY-05 | T-06-04, T-06-06 | Refuse malformed, mismatched, FIFO, and stale records without replacing committed bytes. | unit | `ctest ... -R '^host_dmg_battery_save$'` | ✅ | ✅ green |
| 06-03-02 | 03 | 2 | VERIFY-05, SAVE-07 | T-06-02, T-06-05 | Preserve prior data after injected failures and restore it in a fresh process. | e2e | `ctest ... -R '^native_dmg_save_restart$'` | ✅ | ✅ green |
| 06-03-03 | 03 | 2 | SAVE-07, VERIFY-05, DOC-03 | T-06-06 | Retain A78 tracer and fixture-free product boundary while checking save behavior. | integration | `ctest ... -R '^(host_tracer|host_dmg_battery_session|host_dmg_battery_save|native_dmg_save_restart|native_dmg_save_app_restart|product_bundle_boundary)$'` | ✅ | ✅ green |

## Wave 0 Requirements

Existing CMake/CTest infrastructure covers all phase requirements; no new framework or Wave 0 test files were needed.

## Manual-Only Verifications

All Phase 6 roadmap behaviors have automated verification. The hidden app restart keeps its window ordered out and does not qualify visible rendering or full-screen behavior; those remain covered by Phase 5 evidence.

## Validation Sign-Off

- [x] All tasks have an automated verification command.
- [x] Sampling continuity is maintained across all seven tasks.
- [x] No Wave 0 dependencies are missing.
- [x] No watch-mode flags are used.
- [x] `nyquist_compliant: true` set in frontmatter.

**Approval:** approved 2026-11-20

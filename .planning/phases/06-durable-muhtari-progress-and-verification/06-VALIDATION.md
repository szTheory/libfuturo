---
phase: "06"
slug: "durable-muhtari-progress-and-verification"
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-11-02"
---

# Phase 06 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | C17 tests registered with CTest |
| **Config file** | `CMakeLists.txt` |
| **Quick run command** | `cmake --build build/check --target conformance muhtari_session muhtari_media_contract required_result_controls muhtari_save_oracle_negative_control && ctest --test-dir build/check --output-on-failure -R '^(conformance|muhtari_session|muhtari_media_contract|required_result_controls|muhtari_save_oracle_negative_control)$' --no-tests=error` |
| **Full suite command** | `./scripts/check.sh` |
| **Estimated runtime** | Not measured for Phase 6; record timing on the first canonical run. |

---

## Sampling Rate

- **After every task commit:** Run the targeted build and CTest command above for changed API, adapter, consumer, or result-validation behavior.
- **After every plan wave:** Run `./scripts/check.sh`, including the relocated installed consumer and required-result aggregation.
- **Before `$gsd-verify-work`:** Run the full canonical command and retain its report/artifact identities.
- **Max feedback latency:** Measure from the first local run; do not assume the full relocated route is a quick check.

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 06-01-01 | 01 | 1 | SAVE-05 | T-06-01 / — | Config discovery reports the selected input mask and media support; null selection preserves the Phase 5 default. | API contract | `cmake --build build/check --target conformance muhtari_media_contract && ctest --test-dir build/check --output-on-failure -R '^(conformance|muhtari_media_contract)$' --no-tests=error` | Existing conformance; new Muhtari config assertions required | ⬜ pending |
| 06-01-02 | 01 | 1 | SAVE-05 | T-06-01 / — | Invalid envelope identity or extent is rejected before import and leaves active media unchanged; compatible import occurs before positive guest advance. | Installed consumer | `cmake --build build/check --target muhtari_session && ctest --test-dir build/check --output-on-failure -R '^muhtari_session$' --no-tests=error` | Existing Muhtari session; save/media assertions required | ⬜ pending |
| 06-01-03 | 01 | 1 | SAVE-06 | T-06-01 / — | A fresh restorer recovers the committed bytes; a failed pre-rename update preserves the prior save and a second fresh process recovers it. | Multi-process installed consumer | `./scripts/check.sh` | Existing relocation/save harness; Muhtari process modes required | ⬜ pending |
| 06-01-04 | 01 | 1 | AUTO-04 | T-06-02 / — | Session and save/restart are distinct required results; a raw wrong battery/progress expectation fails and the canonical route requires that failure. | Result aggregation and negative control | `cmake --build build/check --target required_result_controls muhtari_save_oracle_negative_control && ctest --test-dir build/check --output-on-failure -R '^(required_result_controls|muhtari_save_oracle_negative_control)$' --no-tests=error && ./scripts/check.sh` | Existing result controls; new save result and negative control required | ⬜ pending |

---

## Wave 0 Requirements

- [ ] Extend the installed Muhtari consumer with battery configuration, copy/import rejection, independent full-span oracle, and fresh-process save modes.
- [ ] Register the new media contract, save/restart required result, and wrong-save/progress oracle control in the existing CMake/CTest route.
- [ ] Extend the relocated consumer report with source pin and installed executable/core artifact identities for the new save proof.

---

## Manual-Only Verifications

All Phase 6 behaviors have automated verification on the selected local macOS arm64 profile. No user-run UAT task is planned. Other platforms, hosted CI, and hardware remain unsupported or unqualified for this phase.

---

## Validation Sign-Off

- [ ] Every implementation task has an automated verification command or an explicit Wave 0 dependency.
- [ ] Sampling continuity: no three consecutive implementation tasks lack automated verification.
- [ ] Wave 0 covers each missing test or report reference.
- [ ] Commands do not use watch mode.
- [ ] Set `nyquist_compliant: true` only after the plan and validation audit confirm the coverage map.

**Approval:** pending

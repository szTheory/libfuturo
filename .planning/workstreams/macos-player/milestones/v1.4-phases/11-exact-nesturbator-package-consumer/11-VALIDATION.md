---
phase: "11"
slug: exact-nesturbator-package-consumer
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-12-06"
---

# Phase 11 — Validation Strategy

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Existing Bash integration driver, CMake, and native C public-API consumer; no additional test framework |
| **Config file** | `CMakeLists.txt` package route and dedicated consumer `CMakeLists.txt` |
| **Quick run command** | `bash -n scripts/check-nesturbator-package.sh` |
| **Full suite command** | `bash scripts/check-nesturbator-package.sh --verify --evidence <fresh phase-local path>` |
| **Estimated runtime** | About 27 seconds on the recorded macOS arm64 host |

## Sampling Rate

- After a driver change, run its Bash syntax check and the focused evidence-path refusal control.
- After the plan wave and before phase verification, run the full exact-package relocated-consumer gate.
- The full gate checks archive identity and architecture, installed imports after relocation, process/path isolation, generated NROM A/V behavior, and refusal controls.
- Expected feedback latency is under 30 seconds on the recorded host.

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 11-01-01 | 11-01 | 1 | PKG-01, PKG-02 | T-11-01, T-11-02, T-11-03 | Pin the exact archive; refuse wrong identity and prove the consumer works from the moved prefix under path denial. | native integration | `bash scripts/check-nesturbator-package.sh --verify --evidence <fresh phase-local path>` | Yes | ✅ green |
| 11-01-02 | 11-01 | 1 | PKG-01, PKG-02 | T-11-02, T-11-03 | Reject altered package inputs, architecture, metadata, imported archive, foreign target, and stale locations without falling back. | refusal integration | `bash scripts/check-nesturbator-package.sh --verify --evidence <fresh phase-local path>` | Yes | ✅ green |
| 11-01-03 | 11-01 | 1 | PKG-01, PKG-02 | T-11-04, T-11-05, T-11-06, T-11-SC | Keep the generated fixture memory-only, bound the run, clean scratch, and record actual identities without claiming a receipt. | evidence integration | `bash scripts/check-nesturbator-package.sh --verify --evidence <fresh phase-local path>` | Yes | ✅ green |

## Wave 0 Requirements

Existing infrastructure covers all phase requirements. The plan's exact-package consumer driver and generated public-API consumer provide the required positive, relocation, isolation, and negative-control checks. No new test file or dependency was needed.

## Manual-Only Verifications

All Phase 11 behaviors have automated verification. The upstream receipt remains an external prerequisite for formal NES support, not a manual Phase 11 test.

## Validation Sign-Off

- [x] All tasks have automated verification.
- [x] No three consecutive tasks lack automated verification.
- [x] Existing infrastructure covers all Phase 11 requirements; no Wave 0 test was needed.
- [x] No watch-mode flags.
- [x] Feedback latency is under 30 seconds on the recorded host.
- [x] `nyquist_compliant: true` set in frontmatter.

**Audit result:** 0 gaps, 0 added tests, 0 manual-only Phase 11 behaviors. The final full-gate result is recorded in the canonical [consumer evidence](evidence/exact-package-consumer.json) and [verification](11-VERIFICATION.md). No test was run solely for this audit.

**Approval:** validated 2026-12-06

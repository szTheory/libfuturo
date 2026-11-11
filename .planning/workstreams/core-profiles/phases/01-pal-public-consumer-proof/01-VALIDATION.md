---
phase: "01"
slug: "pal-public-consumer-proof"
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-11-11"
---

# Phase 01 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | C17, CMake, and CTest with the existing public source/installed consumer and identity result manifests |
| **Config file** | Root `CMakeLists.txt`; API 8 consumer registration in `tests/installed-consumer/CMakeLists.txt` |
| **Quick run command** | `./scripts/check-muhtari-api8.sh --focus profile` (sample only; does not qualify the route) |
| **Full suite command** | `./scripts/check-muhtari-api8.sh` plus `./scripts/check.sh` on macOS arm64 |
| **Estimated runtime** | Not measured for the new PAL checks. Measure focused and full-route timing during implementation; prior full-route timings are baselines only. |

## Sampling Rate

- **After each task change:** Run the narrowest supported focus (`profile`, `fixture`, or `installed`) that covers the changed behavior; run focused CTest directly only when its target is known and the canonical script adds no useful route evidence.
- **After each plan wave:** Run the narrow focused group(s) named by its changed behavior; combine identical groups rather than repeating a full route for overlapping tasks.
- **Before phase verification:** Run the unfiltered `./scripts/check-muhtari-api8.sh` and `./scripts/check.sh` after the final relevant change on macOS arm64; preserve both results and exact artifact identity. The API 8 route must pass both source and relocated installed consumers.
- **Max feedback latency:** Unmeasured for this phase; capture focused and full-route timings without repeating successful runs solely to refresh timing.

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 01-01-01 | 01-01 | 1 | PROFILE-01 | T-01-01 | Public PAL identity, PAL joystick-default configuration, exact release metadata, and unchanged NTSC selectors. | public profile consumer | `./scripts/check-muhtari-api8.sh --focus profile` | Existing profile route; extend with PAL public consumer. | ⬜ pending |
| 01-01-02 | 01-01 | 1 | PROFILE-02 | T-01-02 | All PAL rows and exact bounded fixture video/audio, 960-sample first output, 961/962 carry, and public logical input sampling. | public fixture/input consumer | `./scripts/check-muhtari-api8.sh --focus fixture` | Existing generated fixture; add PAL consumer and independent oracle. | ⬜ pending |
| 01-02-01 | 01-02 | 2 | PROFILE-03 | T-01-03 | Unknown/cross-profile configs, undersized spans, PAL snapshot requests, and NTSC-identity PAL battery copy/import refuse before progress or caller writes. | public refusal controls | `./scripts/check-muhtari-api8.sh --focus profile` | PAL public consumer from Plan 01 gains guarded negative controls. | ⬜ pending |
| 01-02-02 | 01-02 | 2 | PROFILE-03, COMPAT-01 | T-01-04 | Failed PAL load preserves live NTSC continuation; API 7/default-off and API 8 NTSC snapshot behavior pass. | state-preservation and regression | `./scripts/check.sh && ./scripts/check-muhtari-api8.sh --focus snapshot` | Existing NTSC controls and regressions remain required. | ⬜ pending |
| 01-03-01 | 01-03 | 3 | CONS-01 | T-01-05, T-01-06 | Same PAL consumer/oracle passes against the moved installed package with source/build leakage rejected. | relocated installed consumer | `./scripts/check-muhtari-api8.sh --focus installed` | Existing relocation route extends to shared PAL consumer. | ⬜ pending |
| 01-03-02 | 01-03 | 3 | CONS-01 | T-01-05 | Canonical route requires exact source/installed release, profile/config, fixture, binary and result evidence. | evidence validator and compatibility route | `./scripts/check-muhtari-api8.sh && ./scripts/check.sh` | Existing required inventory and validator extended for PAL. | ⬜ pending |

This map matches the three reviewed plans and their task IDs/waves. Preserve its requirement and failure-oracle coverage if plan tasks are revised.

## Wave 0 Requirements

- [x] Task 01-01-02 creates the generated PAL fixture and independent literal pixel/audio/cadence oracle; Plan 01-03 registers that same consumer and oracle for installed execution.
- [x] Existing CMake/CTest, relocation, and evidence-validation infrastructure covers the phase; no new dependency or test framework is expected.

## Manual-Only Verifications

All phase behaviors are agent-verifiable through the public API, generated fixture and installed package. No maintainer-run UAT is required. Physical hardware, retail-game playability and Linux qualification are outside this phase.

## Validation Sign-Off

- [ ] All tasks have an automated command or Wave 0 dependency.
- [ ] Sampling continuity has no three consecutive tasks without automated verification.
- [ ] Wave 0 supplies all missing fixture/oracle infrastructure before dependent checks.
- [ ] No watch-mode flags are used.
- [ ] `nyquist_compliant: true` is set after the plan's required automated coverage is implemented and checked.

**Approval:** Pending plan review and automated phase verification.

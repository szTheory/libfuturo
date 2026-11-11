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
- **After every plan wave:** Run the unfiltered `./scripts/check-muhtari-api8.sh` and `./scripts/check.sh` on macOS arm64; preserve both results and exact artifact identity.
- **Before phase verification:** Both full commands must pass after the final relevant change. The API 8 route must pass both source and relocated installed consumers.
- **Max feedback latency:** Unmeasured for this phase; capture focused and full-route timings without repeating successful runs solely to refresh timing.

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 01-01-01 | 01-01 | 1 | PROFILE-01 | — | Report selected PAL identity and metadata; preserve NTSC/default selectors. | public profile consumer | `./scripts/check-muhtari-api8.sh --focus profile` | Existing profile consumer; extend for PAL. | ⬜ pending |
| 01-01-02 | 01-01 | 1 | PROFILE-02 | — | Complete PAL rows and bounded audio match independent fixture pixels, PCM, initial partial interval and fractional carry. | public fixture consumer | `./scripts/check-muhtari-api8.sh --focus fixture` | Existing generated fixture and NTSC oracle; add PAL oracle. | ⬜ pending |
| 01-01-03 | 01-01 | 1 | PROFILE-03 | — | Invalid configuration, short buffers and snapshot calls fail before progress or output mutation; failed load preserves the prior session. | refusal and continuation | `./scripts/check-muhtari-api8.sh --focus profile` | Existing refusal/continuation patterns; add PAL cases. | ⬜ pending |
| 01-01-04 | 01-01 | 2 | CONS-01 | — | Source and relocated installed consumers use the same oracle and exact dependency/source/build/fixture/binary identity. | installed consumer | `./scripts/check-muhtari-api8.sh --focus installed` | Existing source/relocation consumers and evidence inventory; extend both. | ⬜ pending |
| 01-01-05 | 01-01 | 2 | COMPAT-01 | — | API 7/default-off and API 8 NTSC snapshot routes remain unchanged; PAL cannot gain battery/snapshot support. | compatibility regression | `./scripts/check.sh` and unfiltered `./scripts/check-muhtari-api8.sh` | Existing required regression suites. | ⬜ pending |

Task identifiers and wave boundaries are provisional until the planner assigns final plans/tasks; update this map to match the accepted plan without dropping any requirement or failure oracle.

## Wave 0 Requirements

- [ ] A generated PAL fixture and independent literal pixel/audio/cadence oracle are available to both source and installed consumers.
- [ ] Existing CMake/CTest, relocation, and evidence-validation infrastructure covers the phase; no new dependency or test framework is expected.

## Manual-Only Verifications

All phase behaviors are agent-verifiable through the public API, generated fixture and installed package. No maintainer-run UAT is required. Physical hardware, retail-game playability and Linux qualification are outside this phase.

## Validation Sign-Off

- [ ] All tasks have an automated command or Wave 0 dependency.
- [ ] Sampling continuity has no three consecutive tasks without automated verification.
- [ ] Wave 0 supplies all missing fixture/oracle infrastructure before dependent checks.
- [ ] No watch-mode flags are used.
- [ ] `nyquist_compliant: true` is set after the plan's required automated coverage is implemented and checked.

**Approval:** Pending plan review and automated phase verification.

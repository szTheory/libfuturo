---
phase: "11"
slug: "in-process-snapshot-capture-and-restore"
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-05"
---

# Phase 11 — Validation Strategy

> Validation coverage for the accepted in-process snapshot route.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | C17, CMake, CTest |
| **Config files** | `CMakeLists.txt`, `tests/installed-consumer/CMakeLists.txt` |
| **Focused source command** | `cmake --build build/check --target nesturbator_session && ctest --test-dir build/check --output-on-failure -R '^nesturbator_snapshot_'` |
| **Installed-consumer command** | `./scripts/check.sh` (uses the existing single `--save-restart` relocation route) |
| **Full suite command** | `./scripts/check.sh` |
| **Measured runtime** | 129.22 seconds for the final 33-test CTest run; relocation and required-result validation also passed in the same canonical command. |

## Sampling Rate

- **After snapshot source changes:** Run the focused source CTests.
- **After installed-consumer or required-result changes:** Run `./scripts/check.sh`.
- **Before phase verification:** Run `./scripts/check.sh` after the final implementation commit.
- **Max measured CTest latency:** 129.22 seconds.

## Requirement Verification Map

| Requirement | Observable behavior and oracle | Test type | Automated command | Coverage status |
|-------------|--------------------------------|-----------|-------------------|-----------------|
| SNAP-01 | Only the accepted Nesturbator route reports snapshot capability; unloaded and unsupported routes return their documented statuses. | Public C consumer | `./scripts/check.sh` — `nesturbator_snapshot_replay` | PASS |
| SNAP-02 | Exact extent and caller-owned capture do not advance execution; short capacity and battery-backed refusal preserve buffers and machine state. | Public C consumer / adapter boundary | `./scripts/check.sh` — `nesturbator_snapshot_replay`, `nesturbator_snapshot_refusals` | PASS |
| SNAP-03 | Same-instance restore and replay match independent literal frame/tick and A/V expectations; the wrong-oracle control detects a false expectation. Source and relocated installed consumers exercise the public API. | Real-core source and relocated installed consumers | `./scripts/check.sh` | PASS |
| SNAP-04 | Malformed, truncated, identity-mismatched, and native-rejected snapshots preserve continuation; preflight failures stop before native restore and epoch exhaustion stops before native load. | Refusal tests and required-result controls | `./scripts/check.sh` — snapshot CTests, `required_result_controls`, relocated snapshot row | PASS |
| SNAP-05 | Public header, shared contract, selected profile, and executable traceability agree on ownership, refusal effects, same-process limits, and persistence boundaries. | Contract traceability | `./scripts/check.sh` — `contract_traceability` | PASS |

The final canonical run after source commit `f78aed3` passed all 33 CTests, the relocated save/restart route with the required snapshot row, and required-result validation (`required=39 passed=39`). The relocated report records source commit `f78aed302aac43c525abd640473129e67aef34e0`, the exact core pin/profile/configuration/fixture, child exit 0, and installed archive/executable hashes.

## Plan-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 11-01-01 | 11-01 | 1 | SNAP-01, SNAP-02, SNAP-03 | T-11-01 | Bounded capture and literal same-instance replay | integration | `./scripts/check.sh` | ✅ | ✅ green |
| 11-02-01 | 11-02 | 2 | SNAP-04 | T-11-02 | Preflight refusals and native failure preserve continuation | integration | `./scripts/check.sh` | ✅ | ✅ green |
| 11-02-02 | 11-02 | 2 | SNAP-05 | T-11-02 | Public contract, profile rules, and traceability stay aligned | integration | `./scripts/check.sh` | ✅ | ✅ green |
| 11-03-01 | 11-03 | 3 | SNAP-03, SNAP-04 | T-11-03 | Moved-prefix consumer proves replay and refusal preservation | integration | `./scripts/check.sh` | ✅ | ✅ green |
| 11-04-01 | 11-04 | 4 | SNAP-01–SNAP-05 | T-11-04 | Required evidence fails closed on missing or mismatched results | integration | `./scripts/check.sh` | ✅ | ✅ green |

## Wave 0 Requirements

- [x] Required source CTests cover capability, exact extent, replay, refusal preservation, epoch exhaustion, and the wrong-oracle control.
- [x] The installed public consumer runs against moved-prefix artifacts in the existing relocation stage.
- [x] Required test/target/result inventories and negative controls reject missing, skipped, failed, or mismatched evidence.
- [x] Contract traceability links the public declaration, normative rules, profile constraints, and named assertions.

## Manual-Only Verifications

None. All behavior in the accepted local macOS arm64 scope has automated evidence. Other platforms and browser/hardware qualification are outside this phase.

## Validation Sign-Off

- [x] Every planned task has an executable verification command and observable failure condition.
- [x] Every plan wave has automated verification.
- [x] Wave 0 covers the planned harness and manifest work.
- [x] No watch-mode flags are used.
- [x] `nyquist_compliant: true` is set after the final implementation checks passed.

**Approval:** validated 2026-11-05

## Validation Audit 2026-11-05

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |

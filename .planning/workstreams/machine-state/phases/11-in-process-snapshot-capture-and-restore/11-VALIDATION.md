---
phase: "11"
slug: "in-process-snapshot-capture-and-restore"
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-11-05"
---

# Phase 11 — Validation Strategy

> Drafted from the accepted-pin research. All new snapshot checks remain pending until implemented and run.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | C17, CMake, and CTest |
| **Config files** | `CMakeLists.txt`, `tests/installed-consumer/CMakeLists.txt` |
| **Focused source command** | `cmake --build build/check --target nesturbator_snapshot && ctest --test-dir build/check --output-on-failure -R '^nesturbator_snapshot$'` (target to be added) |
| **Installed-consumer command** | `./scripts/check.sh` (must include the snapshot consumer in the existing relocated install stage) |
| **Full suite command** | `./scripts/check.sh` |
| **Runtime** | Not measured for the proposed snapshot checks. |

## Sampling Rate

- After each implementation task, run the focused snapshot CTest when that task changes the source snapshot API or consumer behavior.
- After the installed-consumer and required-result changes, run `./scripts/check.sh` to exercise the relocated package boundary and canonical evidence checks.
- Before phase verification, rerun `./scripts/check.sh` after the final relevant change. Keep the local macOS arm64 route as the only qualification target for this phase.
- **Max feedback latency:** Not measured; establish it from the first focused and canonical runs rather than estimating it.

## Requirement Verification Map

| Requirement | Observable behavior and oracle | Test type | Automated command | Coverage status |
|-------------|--------------------------------|-----------|-------------------|-----------------|
| SNAP-01 | The selected Nesturbator route reports snapshot support; synthetic, Muhtari, and unqualified routes remain unsupported. | Public C consumer | Focused source command; `./scripts/check.sh` | Pending — assertions and target do not exist yet. |
| SNAP-02 | The exact extent is queried after load; capture uses caller-owned bytes, does not advance progress, and a short span preserves destination canaries and machine state. | Public C consumer / adapter boundary | Focused source command | Pending — test the exact and insufficient-capacity paths. |
| SNAP-03 | Same-instance restore and replay match independently fixed frame/tick and audio/video expectations; a deliberately wrong continuation expectation fails. | Real-core source and relocated installed consumers | `./scripts/check.sh` | Pending — source and installed snapshot coverage do not exist yet. |
| SNAP-04 | Malformed, truncated, and profile/config/build/format/content/session-mismatched snapshots reject before mutation; the same running instance then follows its independent expected continuation. | Refusal and negative controls | `./scripts/check.sh` | Pending — wrapper refusal and continuation controls do not exist yet. |
| SNAP-05 | Header, shared contract, and Nesturbator profile agree on ownership, identity, refusal effects, and same-process/same-instance limits; battery-backed restore and portability are not claimed. | Contract and documentation traceability | `./scripts/check.sh` (includes contract checks) | Pending — contract declarations and traceability need implementation. |

The focused command is proposed from the existing required-consumer CMake pattern. The planner must align task-level verification rows with the final plan tasks before planning is committed; every runnable `<automated>` command in a plan must have an adjacent `<fails_when>` observable failure condition.

## Wave 0 Requirements

- [ ] Add a required CTest source consumer for capability, exact extent, capture/restore continuation, buffer canaries, and refusal preservation, using the generated battery-free NROM fixture and independent literal expectations.
- [ ] Add snapshot assertions to a separate public installed consumer and include them in the existing relocated install stage; do not link installed evidence against the build tree.
- [ ] Extend required test/target/result manifests and negative controls so missing, skipped, failed, or identity-mismatched snapshot evidence cannot pass the canonical route.
- [ ] Extend contract traceability for the public declaration, ownership/error contract, and profile constraints.

## Manual-Only Verifications

None expected. The accepted local public-consumer and relocated-consumer route can verify the phase behaviors. Other platforms, browser behavior, hardware accuracy, and durable recovery remain outside this phase.

## Validation Sign-Off

- [ ] Every planned task has an executable verification command and observable failure condition.
- [ ] Required Wave 0 harness and manifest work is represented in the plans.
- [ ] Source and relocated installed consumers exercise the same accepted pin, fixture, and independent result oracle.
- [ ] Negative controls prove wrong expectations and missing/invalid evidence are detected.
- [ ] No watch-mode flags are used.
- [ ] `nyquist_compliant: true` is set only after the implementation checks pass.

**Current status:** Draft. No Phase 11 acceptance tests or builds have been run.

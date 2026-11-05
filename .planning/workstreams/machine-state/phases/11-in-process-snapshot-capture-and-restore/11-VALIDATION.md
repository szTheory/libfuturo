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
| **Focused source command** | `cmake --build build/check --target nesturbator_session && ctest --test-dir build/check --output-on-failure -R '^nesturbator_session$'` (tracked required target, extended for snapshot proof) |
| **Installed-consumer command** | `./scripts/check.sh` (extends its single existing `--save-restart` relocated install stage with snapshot and save proof) |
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
| SNAP-01 | The selected Nesturbator route reports snapshot support; synthetic, Muhtari, and unqualified routes remain unsupported, and unloaded operations return `LF_INVALID_ARGUMENT`. | Public C consumer | Focused source command; `./scripts/check.sh` | Pending — public capability and unloaded-operation assertions are planned in 11-01 Task 1. |
| SNAP-02 | The exact extent is queried after load; capture uses caller-owned bytes, does not advance progress, and a short span or generated battery-backed content returning `LF_UNSUPPORTED` preserves destination canaries and machine state. | Public C consumer / adapter boundary | Focused source command | Pending — exact, insufficient-capacity, unloaded, and generated battery-backed paths are planned in 11-01 Task 1. |
| SNAP-03 | Same-instance restore and replay match independently fixed frame/tick and audio/video expectations; a deliberately wrong continuation expectation fails. | Real-core source and relocated installed consumers | `./scripts/check.sh` | Pending — source and installed snapshot coverage do not exist yet. |
| SNAP-04 | Malformed, truncated, identity-mismatched, and valid-envelope/corrupted-native-payload snapshots are refused; envelope failures stop before native load, native refusal preserves machine and adapter state, and load-epoch exhaustion fails before native content load. | Refusal and negative controls | Focused source command; `./scripts/check.sh` | Pending — source refusal controls, corrupted native payload continuation, and the private/test-only epoch boundary check are planned in 11-01 and 11-02. |
| SNAP-05 | Header, shared contract, and Nesturbator profile agree on ownership, identity, refusal effects, and same-process/same-instance limits; battery-backed restore and portability are not claimed. | Contract and documentation traceability | `./scripts/check.sh` (includes contract checks) | Pending — contract declarations and traceability need implementation. |

The following plan-aligned task map supersedes the draft rows above for execution. The focused source command reuses the tracked required `nesturbator_session` target; every plan task has an adjacent `<fails_when>` observable failure condition. Commands are planned only; no Phase 11 build or test has run.

| Requirement | Plan/task | Automated command | Failure signal |
|---|---|---|---|
| SNAP-01 | 11-01 Task 1; 11-04 Task 1 | `cmake --build build/check --target nesturbator_session && ctest --test-dir build/check --output-on-failure -R '^nesturbator_session$'`; final `./scripts/check.sh` | Selected capability, unsupported-route, or unloaded `LF_INVALID_ARGUMENT` assertion fails; or a required test/target is missing, disabled, or skipped. |
| SNAP-02 | 11-01 Task 1; 11-02 Task 1 | `cmake --build build/check --target nesturbator_session && ctest --test-dir build/check --output-on-failure -R '^nesturbator_session$'` | Extent is not exact/bounded, capture advances guest state, or short capacity, unloaded refusal, or generated battery-backed `LF_UNSUPPORTED` refusal changes canaries or machine state. |
| SNAP-03 | 11-01 Task 1; 11-03 Task 1; 11-04 Task 1 | Focused source command above; `cmake --build build/check --target install && sh tests/installed-consumer/relocate-consumer.sh --save-restart`; final `./scripts/check.sh` | Either source or relocated route misses literal frame/tick/A/V expectations, wrong-oracle control fails to fail, installed consumer resolves build-tree artifacts, or report/child evidence is absent. |
| SNAP-04 | 11-01 Task 1; 11-02 Task 1; 11-03 Task 1; 11-04 Task 1 | Focused source command above; relocated command above; final `./scripts/check.sh` | An envelope failure reaches native restore, a corrupted native payload refusal changes native or adapter continuation, epoch exhaustion reaches native content load or alters the active instance, or the required-result validator accepts missing/mismatched evidence. |
| SNAP-05 | 11-02 Task 2; 11-04 Task 1 | `ctest --test-dir build/check --output-on-failure -R '^contract_traceability$'`; final `./scripts/check.sh` | Contract/profile/header clauses or executable traceability markers are missing, stale, or claim durability, portability, or battery-backed restore. |

## Wave 0 Requirements

- [ ] Add a required CTest source consumer for capability, exact extent, unloaded operations, generated battery-backed eligibility refusal, capture/restore continuation, buffer canaries, restore refusal preservation, and a private/test-only `UINT64_MAX` load-epoch exhaustion boundary check, using generated fixtures and independent literal expectations.
- [ ] Add snapshot assertions to a separate public installed consumer and include them in the existing relocated install stage; do not link installed evidence against the build tree.
- [ ] Extend required test/target/result manifests and negative controls so missing, skipped, failed, or identity-mismatched snapshot evidence cannot pass the canonical route.
- [ ] Extend contract traceability for the public declaration, ownership/error contract, and profile constraints.

## Manual-Only Verifications

None expected. The accepted local public-consumer and relocated-consumer route can verify the phase behaviors. Other platforms, browser behavior, hardware accuracy, and durable recovery remain outside this phase.

## Validation Sign-Off

- [ ] Every planned task has an executable verification command and observable failure condition.
- [ ] Required Wave 0 harness and manifest work is represented in the plans.
- [ ] Source and relocated installed consumers exercise the same accepted battery-free pin, fixture, and independent result oracle; relocated snapshot and save proof share the existing `--save-restart` stage.
- [ ] Negative controls prove wrong expectations and missing/invalid evidence are detected.
- [ ] No watch-mode flags are used.
- [ ] `nyquist_compliant: true` is set only after the implementation checks pass.

**Current status:** Plan-aligned draft. Nyquist remains `nyquist_compliant: false`; no Phase 11 acceptance tests or builds have been run.

---
phase: "16"
slug: "muhtari-api-8-linux-qualification"
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-11-11"
---

# Phase 16 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CMake/CTest, shell supervisors, CMake-script mutation controls |
| **Config file** | `CMakeLists.txt`; downstream consumer CMake at `tests/installed-consumer/CMakeLists.txt` |
| **Quick run command** | `./scripts/check-muhtari-api8.sh --focus contract` (sample only; never qualifies the route) |
| **Full suite command** | `./scripts/check-muhtari-api8.sh` on Ubuntu 24.04 x86_64 and macOS arm64, plus `./scripts/check.sh` on macOS arm64 |
| **Estimated runtime** | v0.12.0 full route not yet measured; prior macOS API 8 CTest was about 44 seconds excluding configure/build/install. Linux Docker emulation adds unmeasured cost. |

## Sampling Rate

- **After every task commit:** Run the smallest relevant focused CTest group; use `./scripts/check-muhtari-api8.sh --focus contract` for workflow, report-validator, documentation-contract, and source-contract changes.
- **After every plan wave:** Run `./scripts/check-muhtari-api8.sh` with no filter on the relevant platform. Preserve separate Linux and macOS reports.
- **Before `$gsd-verify-work`:** Run both complete API 8 target routes and `./scripts/check.sh` on macOS arm64; run the new workflow contract and all result mutation controls.
- **Max feedback latency:** Use focused sampling for fast iteration; full-route timing is to be measured for v0.12.0 and reported per target.

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 16-01-01 | 16-01 | 1 | PORT-01 | T-16-01 | Private Linux declarations precede headers; incompatible predefinition fails; native/web/API7 pin selection is tested | build/contract | Direct CMake public-profile tracer and `cmake -DPROJECT_ROOT=. -DBUILD_DIR=build/muhtari-api8 -P tests/muhtari_native_route_contract.cmake` | ❌ new invariant; existing consumer | ⬜ pending |
| 16-01-02 | 16-01 | 1 | SNAP-23 | T-16-02 | Source A/B route preserves literal continuation and all refusal state | integration | `./scripts/check-muhtari-api8.sh --focus fresh-process`; complete acceptance in 16-04-01 | ✅ existing; target support pending | ⬜ pending |
| 16-02-01 | 16-02 | 2 | SNAP-24 | T-16-04 | Effective source/build isolation and moved-prefix-only package resolution; independent installed A/B report | integration | `./scripts/check-muhtari-api8.sh --focus installed`; complete acceptance in 16-04-01 | ✅ existing; Linux support pending | ⬜ pending |
| 16-02-02 | 16-02 | 2 | QUAL-05 | T-16-05, T-16-06 | Exact target/source/fixture/artifact identity and complete current outcomes are mandatory | mutation/contract | `cmake -DPROJECT_ROOT=. -P tests/muhtari_api8_result_controls.cmake`; focused evidence group | ✅ existing; target/schema extension pending | ⬜ pending |
| 16-03-01 | 16-03 | 2 | Hosted-route prerequisite; owner is 16-04-02 | T-16-08, T-16-09 | Dedicated single unconditional least-privilege workflow rejects structural bypasses | workflow contract | `cmake -DPROJECT_ROOT=. -P tests/muhtari-api8-workflow-contract.cmake` | ❌ new contract | ⬜ pending |
| 16-03-02 | 16-03 | 2 | DOC-05 | T-16-11 | Native API8 claims match selected identity/scope; browser stays v0.11.1; unrun evidence stays pending | documentation contract | `cmake -P cmake/CheckContract.cmake`; focused contract group | ✅ existing; claim update pending | ⬜ pending |
| 16-04-01 | 16-04 | 3 | COMPAT-01 | T-16-13, T-16-15 | API7/default-off and exact v0.12.0 macOS API8 regressions; separate complete target reports | regression/acceptance | `./scripts/check-muhtari-api8.sh` on each selected target and `./scripts/check.sh` on macOS arm64 | ✅ existing; full target results unrun | ⬜ pending |
| 16-04-02 | 16-04 | 3 | CI-01 | T-16-12, T-16-14 | Exact-source real hosted Ubuntu 24.04 x64 result required; structural/Docker success cannot substitute | hosted acceptance | Dedicated workflow contract plus actual resolved hosted run of `./scripts/check-muhtari-api8.sh` and source/job/report inspection | ❌ hosted path unresolved | ⬜ pending |

Each of the seven requirements has exactly one owning executable task. The workflow-building task is an explicit prerequisite for the final hosted acceptance task. Plans 16-02 and 16-03 run in parallel after 16-01 with disjoint file ownership; 16-04 depends on both. All current statuses remain pending implementation and execution.

## Wave 0 Requirements

- [ ] Add a structural contract and mutation tests for the dedicated Linux workflow.
- [ ] Extend existing report mutation controls to cover the Linux/macOS target tuple and route-scoped v0.12.0 native API identity while retaining browser v0.11.1.
- [ ] Plan 16-01 task 16-01-01 creates the actual-selector/native-versus-browser pin invariant and Linux feature-level controls before relying on their results; plan 16-03 task 16-03-01 creates workflow controls before final hosted acceptance.
- [ ] Existing CMake/CTest infrastructure covers the current API 8 consumer, relocation, evidence and documentation contracts; no new production dependency or test framework is needed.

## Manual-Only Verifications

All phase behaviors have automated verification. The maintainer does not need to run UAT. A hosted GitHub Actions run is agent-owned and required to close CI-01; local Docker evidence is not a substitute.

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] `nyquist_compliant: true` set in frontmatter after completed validation

**Approval:** pending automated plan and phase validation

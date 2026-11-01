---
phase: "04"
slug: "reproducible-installed-consumer"
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-11-01"
---

# Phase 04 — Validation Strategy

> Validation contract for the installed-consumer acceptance slice. All automated checks are to be run by the agent on the selected local macOS arm64 profile; hosted CI dispatch remains unauthorized.

## Test Infrastructure

| Property | Value |
|----------|-------|
| Framework | C17, CMake 3.25 minimum, CTest/JUnit; no added test framework |
| Config file | `CMakeLists.txt` and the staged external consumer's CMake project |
| Canonical command | `./scripts/check.sh` |
| Focused command | `ctest --test-dir <phase-build-dir> --output-on-failure -R <exact-test-name>` (name and build dir must be established by the plan) |
| Runtime | Not measured for the Phase 4 route; record actual timing during execution |

The canonical route must build the real adapter and installed consumer, run the fresh-process save/restart journey, emit fresh CTest/JUnit evidence, and validate the required-result manifest. Never treat an unsupported target profile as a pass.

## Sampling Rate

- After a task commit: run its exact focused CTest or deterministic source/package check and record the command and result in the summary.
- After each plan wave: run `./scripts/check.sh` when the wave changes a shared package, consumer, fixture, or result-aggregation seam; otherwise run the focused checks for that wave.
- Before phase verification: run `./scripts/check.sh` after the final change and inspect its fresh CTest/JUnit and identity outputs.
- Feedback latency: not measured yet; use focused checks during implementation and record observed full-route time.

## Requirement-to-Evidence Map

| Requirement | Observable proof | Automated command / oracle | Existing coverage | Status |
|-------------|------------------|----------------------------|-------------------|--------|
| SPEC-01 | Each stable normative obligation maps to its public declaration, profile rule, example and assertion; profile-specific facts remain in their existing source of truth. | `./scripts/check.sh`; contract traceability assertions and exact obligation diagnostics | Partial; shared behavior exists but baseline/index is new | Pending |
| CONF-03 | Baseline conformance passes; each selected deliberate violation fails for its intended obligation and names that ID plus mismatch. | `./scripts/check.sh`; positive conformance case and isolated negative controls | Missing | Pending |
| CONS-01 | A separate C consumer configures, builds and runs using imported targets from the moved prefix while original checkout/build/stage paths are unavailable; it completes real input/A/V and fresh-process save restoration. | `./scripts/check.sh`; imported-target location assertions and independently expected consumer/save outputs | Missing | Pending |
| CONS-02 | Public inputs and commands identify exact source/core, build, compiler, SDK, target profile, fixture, installed public bytes, consumer executable and result references. | `./scripts/check.sh`; identity-record field and digest validation, plus documentation assertions | Partial; current build identity and route exist | Pending |
| AUTO-01 | One local route covers the real adapter, relocated installed consumer and fresh-process save/restart seams. | `./scripts/check.sh` | Partial; route currently covers real adapter and save/restart before relocation | Pending |
| AUTO-02 | Every required acceptance behavior has agent-executed evidence references; advisory and unsupported applicability remain distinct. | `./scripts/check.sh`; per-check evidence references in its result record | Partial; canonical CTest/JUnit route exists | Pending |
| AUTO-03 | Required failed, disabled, skipped, cancelled, missing or evidence-free checks fail aggregation; advisory/unsupported checks remain visibly non-passing. | `./scripts/check.sh`; controlled validator inputs for each required negative status | Missing | Pending |

For every runnable `<automated>` command in the plans, state a neighboring `<fails_when>` observable. A nonzero exit, absent expected evidence, incorrect obligation ID, or resolved path outside the moved prefix must be named explicitly where applicable.

## Wave 0 Requirements

- [ ] Add CMake install/export/config files and stage the separately identified pinned Nesturbator package and notices.
- [ ] Add an independent installed-consumer fixture/oracle and a cleanup-safe relocation-isolation probe before making it part of the canonical route.
- [ ] Add the normative obligation baseline/index and targeted positive/negative conformance controls.
- [ ] Add structured required-result validation and controlled failed/disabled/skipped/cancelled/missing inputs.
- [ ] Emit a relative-path installed-byte and consumer digest record with source/core/toolchain/profile and result references.
- [ ] Reconcile the documented nine-test list with the ten tests registered by `scripts/check.sh`.

## Manual-Only Verifications

None for the selected local macOS arm64 engineering behavior. Other operating systems, hardware, browser use and hosted CI are unsupported/unrun profiles and must remain labeled that way; they are not user-run UAT tasks.

## Validation Sign-Off

- [ ] Each planned task has a runnable automated check or an explicit Wave 0 dependency.
- [ ] No three consecutive tasks lack automated verification.
- [ ] Required negative controls demonstrate non-vacuous obligation and aggregation checks.
- [ ] The final canonical route passes from fresh relevant state and emits truthful evidence.
- [ ] Record actual feedback latency; do not claim unmeasured performance.

**Approval:** pending plan verification

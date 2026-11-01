---
phase: "02"
slug: "real-core-session-and-defined-failures"
status: validated
nyquist_compliant: false
wave_0_complete: false
created: "2026-10-31"
---

# Phase 02 — Validation Strategy

> Reconciled after all three plans. The final local `./scripts/check.sh` run passed all nine required CTests on macOS 26.6.2 arm64 with Apple Clang 21.0.1.101, CMake/CTest 4.4.3, and macOS SDK 26.5. No hosted action or hardware run was made.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CMake 3.25+ / CTest with project-owned C17 consumers |
| **Config file** | `CMakeLists.txt`, `cmake/NesturbatorProbe.cmake` |
| **Quick run command** | `./scripts/check.sh` |
| **Full suite command** | `./scripts/check.sh` |
| **Observed warm runtime** | 5.1–6.7 seconds for local runs, including configure, required-target build, workflow-contract checks, and nine CTests; no cold-cache or hosted timing claim |

## Sampling Rate

- **After each implementation task:** Focused CTests supported diagnosis; `./scripts/check.sh` was run after the task changes and again after all three plans.
- **After each plan wave:** The canonical command passed for the completed work through the final Phase 02 run.
- **Before `$gsd-verify-work`:** The final source passed `./scripts/check.sh` with all nine required tests and sanitizer checks.
- **Hosted CI:** Remains unauthorized under the spent one-time run allowance; local verification must not imply hosted evidence.
- **Max feedback latency:** The latest warm local route took 5.1 seconds overall, with a 2.61-second CTest suite; an earlier warm route took 6.7 seconds. Cold dependency-fetch and hosted timings remain unmeasured.

## Requirement Verification Map

| Requirement | Planned automated check | Execution result | Evidence and remaining limit |
|-------------|-------------------------|------------------|-----------------------------|
| CORE-03 | `./scripts/check.sh` with a public C consumer and controlled allocator case | Named load cases pass; requirement remains pending | `nesturbator_load_failures` checks valid load, named refusals, and injected allocation failure against same-history controls. The previously flagged broad parser edge is not claimed complete. |
| CORE-08 | `./scripts/check.sh` with public status/result assertions | Pass for documented Phase 02 behavior | `synthetic_boundaries`, `nesturbator_load_failures`, and `nesturbator_frame_failures` distinguish classes and verify state/output effects; JAM does not publish partial frame progress. |
| CONF-02 | `./scripts/check.sh` with deterministic synthetic boundary scenarios | Pass | `synthetic_boundaries` checks unsupported/invalid operations, missing and empty load spans, limits, buffer pressure, allocator failures, canaries, and same-history continuation without a real game. |
| REAL-01 | `./scripts/check.sh` with the exact pinned real adapter and a public C host | Pass for the selected pin/profile | `nesturbator_session` and `nesturbator_oracle_negative_control` load the generated NROM through the public consumer and calibrate the literal RGB comparison. This does not claim general title/board compatibility or another target. |

All required cases use project-authored generated content. No ROM payload is tracked and no test framework dependency was added.

## Exact Plan / Task / Wave Map

| Task ID | Wave | Requirement | Observable behavior / oracle | Required test or gate created/extended | Command | Execution |
|---------|------|-------------|------------------------------|----------------------------------------|---------|-----------|
| 02-01-01 | 1 | REAL-01, CORE-03, CORE-08 | Original C-generated NROM loads through public calls; input selects literal RGB output; explicit PCM/count/frame/tick metadata; close and ownership | `nesturbator_session`, required target and exact-pin session marker | `./scripts/check.sh` | Pass — Phase 02 Plan 02-01 summary and final route |
| 02-01-02 | 1 | REAL-01, CORE-08 | Zero/one/two frames, both input ports, sequential instance interleaving, stride/tails and retained output | `nesturbator_session` expanded, thin backend/private declarations | `./scripts/check.sh` | Pass — Phase 02 Plan 02-01 summary and final route |
| 02-02-01 | 2 | CORE-03, CORE-08 | Same-history continuation and caller-buffer/metadata comparison after malformed/refused/config/limit/forwarded allocation-failed load | `nesturbator_load_failures` via `--load-failures` | `./scripts/check.sh` | Pass — Phase 02 Plan 02-02 summary and final route |
| 02-02-02 | 2 | CORE-08, REAL-01 | Exact/one-under/one-over A/V extents, checked overflow, incomplete JAM invalid output, latched repeat/reload recovery and seam/provenance recipe | `nesturbator_frame_failures` via `--frame-failures` | `./scripts/check.sh` | Pass — Phase 02 Plan 02-02 summary and final route |
| 02-03-01 | 3 | CONF-02, CORE-08 | Synthetic invalid/unsupported/limit/resource/pressure cases, missing/empty load spans, canaries and unchanged continuation | Extended `synthetic_boundaries` | `./scripts/check.sh` | Pass — final 9/9 local CTests, including post-review load-span assertions |
| 02-03-02 | 3 | REAL-01, CONF-02 | Normal real literal oracle succeeds; one wrong expected byte fails the identical comparison with exit 1 and exact diagnostic; every scoped test is required | `nesturbator_oracle_negative_control`, canonical manifests/markers and existing workflow contract | `./scripts/check.sh` | Pass — final 9/9 local CTests and manual fixture identity check |

Wave 1 created the real consumer, fixture and backend; Wave 2 added transactional-load and frame-failure cases; Wave 3 completed synthetic pressure, real-oracle calibration and canonical aggregation. The scoped implementation is present and passes. No separate Wave 0 execution is recorded, so `wave_0_complete` remains false; later passing tests do not prove a historical preparation wave ran.

All task gates include an observable `<fails_when>`. Missing tests, failures, timeouts, unexpected skips or absent real-session/failure/calibration markers prevent acceptance. Each CTest has an explicit timeout; the calibration wrapper bounds both children to 10 seconds and distinguishes expected mismatch from crashes or unrelated failures. The latest CTest run completed in 2.61 seconds; earlier warm runs completed in 3.35 seconds.

## Resolved Planning Choices and Pending Experiments

The selected refused-content mapping, RGB24 literals, complete-frame progress fields, and generated NROM path have local runtime evidence through the exact public pin. The real fixture experiment remains bounded to at most 120 completed frames per input case and a 30-second CTest timeout. The independent wrong-byte control confirms the RGB oracle rejects an altered expected red byte. No raw-index fallback was needed. The broad CORE-03 parser edge and near-lifetime maxima remain unqualified; save/restart and installed-consumer evidence remain in later phases.

Seam/provenance documentation now belongs to Plan 02-02 Task 2 (five files); Plan 02-03 consumes its recipe and links it, completing optional fixture emission in Task 2. Plan 02-03 modifies nine unique files. All three waves and all six automated task gates are preserved. Each threat model applies the scoped ASVS level 1 lens, disclaims certification and blocks acceptance on unresolved high- or critical-severity findings.

## Edge Probe Disposition

| Original probe item | Plan representation | Resolution / remaining limit |
|---------------------|---------------------|------------------------------|
| CORE-03 unclassified | 02-01 and 02-02 `must_haves.assumptions` | Named malformed/refused/allocation cases preserve state; broad parser-input space remains flagged and CORE-03 stays pending |
| CORE-08 boundary | 02-01/02-02 plain-string truths; tasks 02-01-02 and 02-02-01/02 | Pass: bounded work, exact/short/excess capacities, checked overflow and state effects are covered by required CTests |
| CORE-08 precision | 02-01/02-02 plain-string truths and task 02-02-02 | Pass for tested frames and JAM: no partial frame/ticks are reported; near-lifetime maximum remains unqualified |
| CONF-02 concurrency | 02-03 plain-string truth plus assumption; tasks 02-01-02 and 02-03-01 | Resolved only for the serialized synchronous contract and explicit unsupported capability; interruption/parallel safety remains unsupported/unqualified |
| REAL-01 unclassified | 02-01/02-03 assumptions and first tracer | Pass for the exact pin, one generated NROM and public consumer path; no general compatibility/accuracy/save/installed/other-target claim |

No probe item is treated as verified only by planning. The preserved-authority prohibition remains in force: no hosted dispatch, hardware run, or sibling/upstream operation was made. Generic memory safety/content validation is handled by the per-plan threat models, not duplicated as values prohibitions.

## Source Coverage and Planning Checks

The mandatory four-source mapping is in `02-SOURCE-AUDIT.md`: roadmap goal/success criteria, all four requirements, research recommendations/constraints, and absent phase-specific CONTEXT decisions. All accepted source items map to tasks; later-phase and deferred scope is excluded explicitly.

The deterministic API-coverage scan examined the Phase 02 roadmap section plus all three complete plan bodies and returned `detected: false`, `signals: []`. No coverage matrix is required by that result. No ORM schema is in scope. Plans introduce no npm/PyPI/crates package; the existing exact-public-git source gate remains mandatory. No new one-way decision, publication, persistent format or deployment change is introduced; public experimental record changes are rated costly.

## Manual-Only Verifications

None expected. The approved product behaviors are agent-verifiable through the public consumer and local canonical route. A hosted CI run is not part of this phase's authorized evidence.

## Validation Sign-Off

- [x] Every planned task has an automated verify command and a concrete failure signal.
- [x] No three consecutive tasks lack automated verification.
- [x] Wave 1 tracer creates missing consumer/fixture support before dependent expansion checks.
- [x] The exact source/artifact identity is used by the real adapter test.
- [x] Required checks reject a deliberately wrong consequential result.
- [ ] Full requirement coverage: CORE-03 remains partial; `nyquist_compliant` is false until bounded follow-up closes the parser-input gap.

## Validation Audit 2026-11-01

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |

## Current-Source Refresh — 2026-11-01

The current `./scripts/check.sh` exited 0: fourteen CTests and the separate relocated installed-consumer journey passed. Evidence: [check log](evidence/refresh-check.log), [JUnit](evidence/refresh-ctest.junit.xml), [required outcomes](evidence/refresh-required-results.tsv), and [identity](evidence/refresh-identity.txt). The local profile is macOS 26.6.2 arm64, Apple Clang 21.0.0, CMake/CTest 4.4.3 and SDK 26.5. The identity truthfully records a dirty tree because this refresh log was created before the check; no production source was edited by this refresh.

All six planned automated task gates retain passing executable coverage. CORE-03's already-recorded broader parser-input gap remains unresolved engineering work, not manual UAT or accepted risk. This refresh adds no test-expansion scope and assigns no user-run product tests. `nyquist_compliant: false` records partial requirement coverage; `status: validated` records that the audit ran. Historical nine-test observations above remain historical. Current hosted execution is unsupported/unrun and no allowance was renewed.

## Validation Audit 2026-11-01

| Metric | Count |
|---|---|
| Gaps found | 1 |
| Resolved | 0 |
| Escalated | 1 |

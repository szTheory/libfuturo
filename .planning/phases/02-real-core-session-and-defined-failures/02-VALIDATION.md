---
phase: "02"
slug: "real-core-session-and-defined-failures"
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-10-31"
---

# Phase 02 — Validation Strategy

> Reconciled with three plans and three sequential waves. All implementation checks below are pending. Planning performed source inspection and plan-structure validation only; no configure, build, test, core launch or hosted action ran.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CMake 3.25+ / CTest with project-owned C17 consumers |
| **Config file** | `CMakeLists.txt`, `cmake/NesturbatorProbe.cmake` |
| **Quick run command** | `./scripts/check.sh` after implementation; no Phase 02 quick target exists yet |
| **Full suite command** | `./scripts/check.sh` |
| **Estimated runtime** | Not measured for Phase 02; the existing Phase 01 warm CTest suite ran in under one second, but real-core cold configure/build cost remains unknown |

## Sampling Rate

- **After each implementation task:** Run `./scripts/check.sh` as required by each plan; use focused already-built CTest targets only for failure diagnosis, without replacing the canonical task gate.
- **After each plan wave:** Run `./scripts/check.sh` when the wave's code is integrated.
- **Before `$gsd-verify-work`:** Run the full local canonical route against the final source.
- **Hosted CI:** Remains unauthorized under the spent one-time run allowance; local verification must not imply hosted evidence.
- **Max feedback latency:** Measure the Phase 02 route during implementation; keep CTest feedback distinct from cold dependency-fetch and build time.

## Requirement Verification Map

| Requirement | Planned automated check | Existing coverage | Required evidence |
|-------------|-------------------------|-------------------|-------------------|
| CORE-03 | `./scripts/check.sh` with a public C consumer and controlled allocator case | Synthetic load behavior exists; real cartridge load and failed-load preservation are untested | Valid load succeeds; refused and injected allocation-failed loads preserve adapter/core state and caller buffers, compared against an untouched same-sequence control |
| CORE-08 | `./scripts/check.sh` with public status/result assertions | Synthetic invalid, bounds, and allocator patterns exist; real frame-stop behavior is untested | Invalid, unsupported, over-limit, and resource exhaustion remain distinguishable; only complete frames advance reported frame progress; incomplete JAM output is invalid |
| CONF-02 | `./scripts/check.sh` with deterministic synthetic boundary scenarios | Existing short-buffer and allocation-failure cases provide patterns; unsupported and output-pressure coverage is incomplete | Exact and one-under capacities, unsupported requests, bounded-output pressure, and selected allocation failures each assert status, state, and buffer effects |
| REAL-01 | `./scripts/check.sh` with the exact pinned real adapter and a public C host | The exact public pin's create/destroy probe exists; full session coverage does not | Generated project-owned cartridge, logical input, completed frame progress, independently literal A/V oracle, and close all pass through the public consumer boundary |

The test harnesses and new cases above are required implementation work, not existing proof. Use project-owned generated content; do not add ROM binaries or introduce a test framework dependency.

## Exact Plan / Task / Wave Map

| Task ID | Wave | Requirement | Observable behavior / oracle | Required test or gate created/extended | Command | Execution |
|---------|------|-------------|------------------------------|----------------------------------------|---------|-----------|
| 02-01-01 | 1 | REAL-01, CORE-03, CORE-08 | Original C-generated NROM loads through public calls; input selects literal RGB output; explicit PCM/count/frame/tick metadata; close and ownership | `nesturbator_session`, required target and exact-pin session marker | `./scripts/check.sh` | Pending |
| 02-01-02 | 1 | REAL-01, CORE-08 | Zero/one/two frames, both input ports, sequential instance interleaving, stride/tails and retained output | `nesturbator_session` expanded, thin backend/private declarations | `./scripts/check.sh` | Pending |
| 02-02-01 | 2 | CORE-03, CORE-08 | Same-history continuation and caller-buffer/metadata comparison after malformed/refused/config/limit/forwarded allocation-failed load | `nesturbator_load_failures` via `--load-failures` | `./scripts/check.sh` | Pending |
| 02-02-02 | 2 | CORE-08, REAL-01 | Exact/one-under/one-over A/V extents, checked overflow, incomplete JAM invalid output, latched repeat/reload recovery and seam/provenance recipe | `nesturbator_frame_failures` via `--frame-failures` | `./scripts/check.sh` | Pending |
| 02-03-01 | 3 | CONF-02, CORE-08 | Synthetic invalid/unsupported/limit/resource/pressure cases, canaries and unchanged continuation | Existing `synthetic_boundaries` extended | `./scripts/check.sh` | Pending |
| 02-03-02 | 3 | REAL-01, CONF-02 | Normal real literal oracle succeeds; one wrong expected byte fails the identical comparison with exit 1 and exact diagnostic; every scoped test is required | `nesturbator_oracle_negative_control`, canonical manifests/markers and existing workflow contract | `./scripts/check.sh` | Pending |

Wave 1 creates the missing real consumer, fixture and backend in executable tracer/expansion tasks. Wave 2 consumes that proven route; Wave 3 consumes the real failure route and calibrates its oracle. Shared implementation/test/CMake files force serial waves; no same-wave plan has overlapping ownership. No separate foundation-only Wave 0 task is needed. `wave_0_complete` remains false until the missing support actually exists and passes.

All task gates include an observable `<fails_when>`. Missing tests, failures, timeouts, unexpected skips or absent real-session markers prevent acceptance. Current harnesses do not exist yet; new test names are implementation deliverables, not present proof. Each CTest has an explicit timeout; the calibration wrapper bounds both children and distinguishes expected mismatch from crashes/unrelated failures. The canonical configure/build bounds remain distinct from the under-60-second test feedback target; Phase 02 runtime remains unmeasured.

## Resolved Planning Choices and Pending Experiments

The four research questions are resolved as execution choices, not observed results: one refused-content category versus unsupported API/configuration requests; provisional RGB24 with independent literals and the explicit raw-index fallback rule; complete-frame work separate from successful cumulative ticks; and original generated NROM with input-visible video and prescribed PCM silence/counts. The real fixture experiment is bounded to at most 120 completed frames per input case and a 30-second CTest timeout. Failure requires defect investigation and truthful unverified status; format fallback requires the source-supported condition plus an independently passing raw-index oracle and synchronized declarations/extents/docs before acceptance. See the research's resolved-planning-decision section and Plan 02-01 Task 1 for exact oracles and failure actions. A1/A2/A3, unclassified parser boundaries and lifetime maxima remain pending/unqualified.

Seam/provenance documentation now belongs to Plan 02-02 Task 2 (five files); Plan 02-03 consumes its recipe and links it, completing optional fixture emission in Task 2. Plan 02-03 modifies nine unique files. All three waves and all six automated task gates are preserved. Each threat model applies the scoped ASVS level 1 lens, disclaims certification and blocks acceptance on unresolved high- or critical-severity findings.

## Edge Probe Disposition

| Original probe item | Plan representation | Resolution / remaining limit |
|---------------------|---------------------|------------------------------|
| CORE-03 unclassified | 02-01 and 02-02 `must_haves.assumptions` | Flagged-unverified; planned transaction comparisons cover named postconditions, not every parser input |
| CORE-08 boundary | 02-01/02-02 plain-string truths; tasks 02-01-02 and 02-02-01/02 | Explicit planned checks for zero/one/two work, 64 MiB admission edges, exact/short/excess capacities and overflow; pending execution |
| CORE-08 precision | 02-01/02-02 plain-string truths and task 02-02-02 | Exact checked integer extents, frame counts separate from successful cumulative ticks, no fabricated partial JAM ticks; near-lifetime maximum remains flagged |
| CONF-02 concurrency | 02-03 plain-string truth plus assumption; tasks 02-01-02 and 02-03-01 | Serialized synchronous calls and unsupported concurrency are explicit; interruption/parallel safety remains unsupported/unqualified |
| REAL-01 unclassified | 02-01/02-03 assumptions and first tracer | Generated fixture/RGB suitability pending decisive public-consumer check; no general compatibility/accuracy/save/installed/other-target claim |

No probe item was silently dismissed or marked verified by planning. No backstop edge was invented. Bespoke transparency and preserved-authority prohibitions are descriptor-less, flagged-unverified frontmatter items. Generic memory safety/content validation is handled by the per-plan threat models, not duplicated as values prohibitions.

## Source Coverage and Planning Checks

The mandatory four-source mapping is in `02-SOURCE-AUDIT.md`: roadmap goal/success criteria, all four requirements, research recommendations/constraints, and absent phase-specific CONTEXT decisions. All accepted source items map to tasks; later-phase and deferred scope is excluded explicitly.

The deterministic API-coverage scan examined the Phase 02 roadmap section plus all three complete plan bodies and returned `detected: false`, `signals: []`. No coverage matrix is required by that result. No ORM schema is in scope. Plans introduce no npm/PyPI/crates package; the existing exact-public-git source gate remains mandatory. No new one-way decision, publication, persistent format or deployment change is introduced; public experimental record changes are rated costly.

## Manual-Only Verifications

None expected. The approved product behaviors are agent-verifiable through the public consumer and local canonical route. A hosted CI run is not part of this phase's authorized evidence.

## Validation Sign-Off

- [x] Every planned task has an automated verify command and a concrete failure signal.
- [x] No three consecutive tasks lack automated verification.
- [x] Wave 1 tracer creates missing consumer/fixture support before dependent expansion checks.
- [ ] The exact source/artifact identity is used by the real adapter test.
- [ ] Required checks reject a deliberately wrong consequential result.
- [ ] `nyquist_compliant: true` is set only after implementation checks pass.

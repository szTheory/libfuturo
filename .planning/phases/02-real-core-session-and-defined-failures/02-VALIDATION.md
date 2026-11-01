---
phase: "02"
slug: "real-core-session-and-defined-failures"
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-10-31"
---

# Phase 02 — Validation Strategy

> Drafted from Phase 02 research before task assignment. Task-to-plan mapping will be reconciled with the generated plans; no Phase 02 behavior has been run yet.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CMake 3.25+ / CTest with project-owned C17 consumers |
| **Config file** | `CMakeLists.txt`, `cmake/NesturbatorProbe.cmake` |
| **Quick run command** | `./scripts/check.sh` after implementation; no Phase 02 quick target exists yet |
| **Full suite command** | `./scripts/check.sh` |
| **Estimated runtime** | Not measured for Phase 02; the existing Phase 01 warm CTest suite ran in under one second, but real-core cold configure/build cost remains unknown |

## Sampling Rate

- **After each implementation task:** Run the smallest relevant CTest target after the task is implemented.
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

## Wave 0 Requirements

- Add the thin real-core adapter and public consumer session path.
- Add a project-owned generated cartridge fixture and independent literal expected results.
- Extend deterministic synthetic public-boundary cases for unsupported operations, output pressure, and controlled allocation failures.
- Add a negative control proving an incorrect consequential real-session expectation fails through the same canonical route.

The planner will assign these prerequisites to executable plans and waves. No Phase 02 test has been run yet.

## Manual-Only Verifications

None expected. The approved product behaviors are agent-verifiable through the public consumer and local canonical route. A hosted CI run is not part of this phase's authorized evidence.

## Validation Sign-Off

- [ ] Every planned task has an automated verify command or a documented harness prerequisite.
- [ ] No three consecutive tasks lack automated verification.
- [ ] Wave 0 creates any missing consumer and fixture support before dependent checks.
- [ ] The exact source/artifact identity is used by the real adapter test.
- [ ] Required checks reject a deliberately wrong consequential result.
- [ ] `nyquist_compliant: true` is set only after implementation checks pass.

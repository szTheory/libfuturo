---
phase: "03"
slug: "game-progress-across-process-restart"
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-01"
---

# Phase 03 — Validation Strategy

> Validation map reconciled against all three completed plans and the final canonical route.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CMake 3.25+ / CTest with project-owned C17 consumers |
| **Config file** | `CMakeLists.txt`, `cmake/NesturbatorProbe.cmake`, `cmake/ExpectNesturbatorSaveRestart.cmake` |
| **Quick run command** | `./scripts/check.sh` |
| **Full suite command** | `./scripts/check.sh` |
| **Observed final route** | `./scripts/check.sh` exited 0 after final changes; configure/build passed, all 10 required CTests passed, and the save route emitted all three required markers. Phase 3 runtime was not measured. |

## Sampling Rate

- **After each implementation task:** Run the focused CTest introduced or extended by that task; use `./scripts/check.sh` when the change affects the canonical route or shared behavior.
- **After each plan wave:** Run `./scripts/check.sh` and record the actual result and runtime.
- **Before `$gsd-verify-work`:** Run `./scripts/check.sh` after the final relevant change; hosted CI and upstream workflows are outside this phase's authority.
- **Max feedback latency:** Phase 2 measured 5.1–6.7 seconds warm for the existing canonical route; Phase 3 additions must be measured rather than assumed to fit that baseline.

## Requirement Verification Map

| Requirement | Observable behavior / oracle | Test type | Automated command | Coverage status |
|-------------|------------------------------|-----------|-------------------|-----------------|
| SAVE-01 | Real media identity/exact extent and bytes/generation are copied together; guest generation advances after a guest write and earlier caller-owned bytes remain stable after a later write. | Public consumer integration | `./scripts/check.sh` | COVERED — `nesturbator_session` passes |
| SAVE-02 | Compatible bytes import after successful load and before positive advance; wrong identity, extent, malformed, over-limit, and late import reject without changing live bytes; host import does not increment guest generation. | Real adapter integration + synthetic boundary | `./scripts/check.sh` | COVERED — `nesturbator_session` and `synthetic_boundaries` pass |
| SAVE-03 | Writer commits the generated MMC1 battery fixture; two isolated fresh restorer processes given the same envelope each check independent literal save bytes and continuation. | Process-level integration | `./scripts/check.sh` requiring `nesturbator_save_restart` | COVERED — required process test passes with fixture, save, and continuation markers |
| SAVE-04 | Partial staging failure before rename preserves the old committed file and acknowledgment for a fresh process; successful acknowledgment identifies exact payload and captured generation. | Host storage integration + fresh process | `./scripts/check.sh` requiring `nesturbator_save_restart` | COVERED — required process test passes exact acknowledgment and recovery markers |
| REAL-02 | Fixture generation inputs, identity/digest, rights, and notices are recorded; canonical route requires fixture and save proof. | Reproducibility / required-check aggregation | `./scripts/check.sh` requiring `nesturbator_save_restart` | COVERED — fixture digest and provenance checks pass |

The Phase 3 process CTest is `nesturbator_save_restart`; Plan 03-03 Task 1 registers it with an explicit timeout, adds it to the required target/test manifests, and adds exact save-result marker checks to `scripts/check.sh` before that task runs its verification. That task's `./scripts/check.sh` therefore executes and requires the process-level failure/recovery behavior. Plan 03-03 Task 2 updates seam documentation and reruns the same canonical route. Existing required CTests are `synthetic_tracer`, `synthetic_session`, `synthetic_boundaries`, `oracle_negative_control`, `nesturbator_probe`, `nesturbator_session`, `nesturbator_load_failures`, `nesturbator_frame_failures`, and `nesturbator_oracle_negative_control`.

## Wave 0 Requirements

- [x] Add the bounded public media-import operation and document identity, extent, timing, ownership, and postconditions.
- [x] Add the selected single bounded successful synthetic test-content path and preserve malformed/unsupported failure coverage, as resolved in `03-RESEARCH.md` and Plan 03-02 Task 1.
- [x] Add an owned MMC1 battery-fixture generator and independent literal save/continuation oracle; do not track generated ROM or save bytes.
- [x] Add real-consumer checks for writable-span extent, copy lifetime, generation behavior, import timing, and refusal controls.
- [x] Add bounded host-envelope validation, unique same-directory staging, and a controlled partial-write failure before rename.
- [x] Add a process driver that runs writer and restorer in distinct invocations and checks successful and failed-stage paths; Plan 03-03 Task 1 registers `nesturbator_save_restart`, adds required manifests/markers, and verifies it before task completion.
- [x] Align focused API/profile/seam documentation with implementation and fixture provenance.

## Plan Task Verification Map

| Plan task | Added/extended test | Verification command | Required observable failure signal | Final status |
|-----------|--------------------|----------------------|------------------------------------|--------------|
| 03-01 Task 1 | `nesturbator_session` | `./scripts/check.sh` | Guest write fails to advance generation; an earlier owned copy changes after a later write; either of two separate restorers differs from its literal continuation; or the save marker is absent. | COVERED |
| 03-01 Task 2 | `nesturbator_session` fixture digest/oracle | `./scripts/check.sh` | Fixture digest differs from separately recorded identity or generated bytes are used to derive the literal oracle. | COVERED |
| 03-02 Task 1 | `synthetic_boundaries` | `./scripts/check.sh` | Invalid/late import mutates live media or generation, or repeat import changes either. | COVERED |
| 03-02 Task 2 | Existing profile contract checks in canonical route | `./scripts/check.sh` | Profile static/dynamic extent meaning conflicts with exact loaded extent semantics. | COVERED |
| 03-03 Task 1 | `nesturbator_save_restart` | `./scripts/check.sh` (new CTest registration and required markers occur in this task before the command) | Partial staging changes prior file/acknowledgment, a fresh restorer cannot recover the prior literal continuation, or acknowledgment precedes successful rename. | COVERED |
| 03-03 Task 2 | `nesturbator_save_restart` remains required | `./scripts/check.sh` | Required process marker or documented scope diverges from runtime behavior. | COVERED |

## Manual-Only Verifications

None expected. These engineering behaviors are verifiable by the agent through the public consumer and local canonical route. No hosted CI, hardware, OS-crash, or power-loss claim is part of this phase.

## Validation Sign-Off

- [x] Every planned task has an executable verification command and observable failure signal.
- [x] No three consecutive tasks lack automated verification.
- [x] Wave 0 creates the required synthetic and real consumer harnesses before dependent checks.
- [x] The real proof is tied to the exact pinned core and generated fixture identity.
- [x] Required checks reject missing, skipped, failed, or wrong-result save proof.
- [x] No watch-mode flags.
- [x] `nyquist_compliant: true` is set only after implementation checks pass.

**Validation audit:** All six plan tasks have automated verification commands and explicit failure signals. All five phase requirements are covered by passing evidence on the selected local macOS arm64 route. No manual-only behavior was identified; hosted CI, hardware, OS-crash, and power-loss claims remain outside the phase scope.

## Validation Audit 2026-11-01

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |

## Current-source verification refresh — 2026-11-02

The final canonical route `libfuturo-relocate.lVXlbr` passed `./scripts/check.sh`
on the selected macOS 26.6.2 arm64 profile. Its identity records source commit
`c4d908401ba4b89471812c8edb9e80dff44fd3ff` and a dirty worktree. All 20 CTests
and 22 required result rows passed, including fresh-process save/restart,
prior-commit recovery, and both installed-consumer proofs. The route's
identity, result reports, and logs are preserved in the shared current-run
evidence at
[`Phase 02 evidence`](../02-real-core-session-and-defined-failures/evidence/verify-2026-11-02/).

This is local macOS arm64 evidence for the selected exact pin. The hosted row
remains unsupported and unrun; other platforms, power-loss recovery, and
stronger durability guarantees remain unqualified.

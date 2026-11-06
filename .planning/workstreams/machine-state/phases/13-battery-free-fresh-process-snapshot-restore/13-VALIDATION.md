---
phase: "13"
slug: "battery-free-fresh-process-snapshot-restore"
# status lifecycle: draft (seeded by plan-phase) → validated (set by validate-phase §6)
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-11-05"
---

# Phase 13 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CTest in the existing CMake project |
| **Config file** | `CMakeLists.txt` |
| **Quick run command** | `ctest --test-dir build/check --output-on-failure -R '^nesturbator_fresh_process_snapshot$'` (the Phase 13 source lifecycle test must be registered under this name) |
| **Full suite command** | `./scripts/check.sh` |
| **Estimated runtime** | Not measured; the canonical command configures, builds, runs CTest, and qualifies the relocated consumer. |

---

## Sampling Rate

- **After every task commit:** Run the focused CTest target that covers the changed behavior; use the command above for source lifecycle changes.
- **After every plan wave:** Run `./scripts/check.sh` when the wave changes consumer behavior, required-result validation, or the relocated route; otherwise run the relevant focused CTest target.
- **Before `$gsd-verify-work`:** Run `./scripts/check.sh` and require complete source and relocated installed evidence.
- **Max feedback latency:** Not measured. Keep each new required CTest explicitly time-bounded and record its elapsed time in the first canonical run.

---

## Phase Requirements → Verification Map

| Requirement | Observable behavior | Test type | Automated command | Existing coverage |
|-------------|---------------------|-----------|-------------------|-------------------|
| SNAP-09 | Process A successfully writes and closes, destroys its instance, and exits before Process B reopens exact bytes and restores into a fresh instance. | Two-process integration | `./scripts/check.sh` | No Phase 13 A/B lifecycle yet. |
| SNAP-10 | Public restore accepts only matching envelope, LibFuturo/core build, native format, profile, effective configuration/options, and exact-content digest; the load epoch is not cross-process identity. | Adapter and consumer integration | `./scripts/check.sh` | Existing same-instance envelope exists; stable cross-process identity is new. |
| SNAP-11 | Wrong build/profile/configuration/options and different same-length content are refused before receiver mutation, with independent literal continuation after each refusal. | Negative consumer controls | `./scripts/check.sh` | Existing same-instance refusal patterns exist; Phase 13 controls are new. |
| SNAP-12 | Truncated envelope and corrupt native payload are separately refused without receiver mutation, followed by independent literal continuation. | Negative consumer integration | `./scripts/check.sh` | Existing same-instance refusal patterns exist; fresh-process coverage is new. |
| SNAP-13 | Process B matches independent literal frame, tick, video, and audio expectations after restore, and a wrong-oracle control fails. | Consumer oracle and negative control | `./scripts/check.sh` | Literal source oracle patterns exist; Process B use is new. |
| QUAL-02 | Source and relocated installed routes require ordered process, exact identity, target, checkpoint, and consumer/package artifact evidence; missing, mismatched, failed, or skipped evidence rejects qualification. | Qualification/report integration | `./scripts/check.sh` | Required-result and relocation infrastructure exist; Phase 13 evidence rows and controls are new. |
| DOC-02 | The public contract and Nesturbator profile state the same identity fields, epoch limit, host-owned I/O, orderly-restart boundary, and evidence limits. | Documentation traceability | `./scripts/check.sh` | Existing contract traceability exists; Phase 13 text is new. |

---

## Wave 0 Requirements

- [ ] Add an owned SHA-256 helper or document any copied helper's provenance/license; add independent known-answer vectors.
- [ ] Extend adapter identity with the successfully loaded content digest and deterministic LibFuturo build fingerprint; keep the epoch same-instance only.
- [ ] Add the public Process A/Process B consumer modes and one shared bounded shell supervisor for source and relocated installed routes.
- [ ] Extend required-result validation for process order/close, exact bytes and identities, artifacts, refusal-preservation controls, and wrong-oracle controls.
- [ ] Update the public contract and Nesturbator profile consistently.

---

## Manual-Only Verifications

All Phase 13 behaviors have agent-run automated verification. No user-run test is required.

---

## Validation Sign-Off

- [ ] All plan tasks have `<automated>` verify commands or explicit Wave 0 dependencies.
- [ ] Sampling continuity: no 3 consecutive tasks without automated verification.
- [ ] Wave 0 covers all missing test and harness references.
- [ ] No watch-mode flags.
- [ ] `nyquist_compliant: true` set in frontmatter after validation.

**Approval:** pending plan review

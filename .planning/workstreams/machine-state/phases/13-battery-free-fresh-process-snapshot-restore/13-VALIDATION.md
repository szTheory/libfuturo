---
phase: "13"
slug: "battery-free-fresh-process-snapshot-restore"
# status lifecycle: draft (seeded by plan-phase) → validated (set by validate-phase §6)
status: validated
nyquist_compliant: true
wave_0_complete: true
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
| **Estimated runtime** | About four minutes in the final local macOS arm64 run: 180 seconds for CTest, 33 seconds for the save/restart relocation, and 21 seconds for the fresh-process relocation, plus setup and other checks. |

---

## Sampling Rate

- **After every task commit:** Run the focused CTest target that covers the changed behavior; use the command above for source lifecycle changes.
- **After every plan wave:** Run `./scripts/check.sh` when the wave changes consumer behavior, required-result validation, or the relocated route; otherwise run the relevant focused CTest target.
- **Before `$gsd-verify-work`:** Run `./scripts/check.sh` and require complete source and relocated installed evidence.
- **Max feedback latency:** Not measured. Keep each new required CTest explicitly time-bounded and record its elapsed time in the first canonical run.

---

## Phase Requirements → Verification Map

| Requirement | Observable behavior | Test type | Automated command | Final coverage |
|-------------|---------------------|-----------|-------------------|----------------|
| SNAP-09 | Process A successfully writes and closes, destroys its instance, and exits before Process B reopens exact bytes and restores into a fresh instance. | Two-process integration | `./scripts/check.sh` | COVERED — `nesturbator_fresh_process_snapshot` and `installed_consumer_fresh_process_snapshot`; both reports require close/exit before B starts. |
| SNAP-10 | Public restore accepts only matching envelope, LibFuturo/core build, native format, profile, effective configuration/options, and exact-content digest; the load epoch is not cross-process identity. | Adapter and consumer integration | `./scripts/check.sh` | COVERED — source and installed fresh-process routes report exact identity; wrong identity fields are refused with preserved continuation. |
| SNAP-11 | Wrong build/profile/configuration/options and different same-length content are refused before receiver mutation, with independent literal continuation after each refusal. | Negative consumer controls | `./scripts/check.sh` | COVERED — source and installed refusal matrices include identity and same-length content controls with literal continuation. |
| SNAP-12 | Truncated envelope and corrupt native payload are separately refused without receiver mutation, followed by independent literal continuation. | Negative consumer integration | `./scripts/check.sh` | COVERED — source and installed fresh-process evidence includes truncated and native-corruption cases with preserved continuation. |
| SNAP-13 | Process B matches independent literal frame, tick, video, and audio expectations after restore, and a wrong-oracle control is detected. | Consumer oracle and negative control | `./scripts/check.sh` | COVERED — both source and installed fresh-process reports require literal continuation and Process B wrong-oracle rejection. |
| QUAL-02 | Source and relocated installed routes require ordered process, exact identity, target, checkpoint, and consumer/package artifact evidence; incomplete evidence rejects qualification. | Qualification/report integration | `./scripts/check.sh` | COVERED — the current canonical run passed 48/48 required results, including source/installed reports and required-result controls. |
| DOC-02 | The public contract and Nesturbator profile state the same identity fields, epoch limit, host-owned I/O, orderly-restart boundary, and evidence limits. | Documentation traceability | `./scripts/check.sh` | COVERED — `contract_traceability` and the final documentation review passed. |

---

## Wave 0 Requirements

- [x] Add an owned SHA-256 helper or document any copied helper's provenance/license; add independent known-answer vectors.
- [x] Extend adapter identity with the successfully loaded content digest and deterministic LibFuturo build fingerprint; keep the epoch same-instance only.
- [x] Add the public Process A/Process B consumer modes and one shared bounded shell supervisor for source and relocated installed routes.
- [x] Extend required-result validation for process order/close, exact bytes and identities, artifacts, refusal-preservation controls, and wrong-oracle controls.
- [x] Update the public contract and Nesturbator profile consistently.

---

## Manual-Only Verifications

All Phase 13 behaviors have agent-run automated verification. No user-run test is required.

---

## Validation Sign-Off

- [x] All plan tasks have `<automated>` verify commands or explicit Wave 0 dependencies.
- [x] Sampling continuity: no 3 consecutive tasks without automated verification.
- [x] Wave 0 covers all missing test and harness references.
- [x] No watch-mode flags.
- [x] `nyquist_compliant: true` set in frontmatter after validation.

**Approval:** Complete — every Phase 13 requirement has automated verification in the final canonical gate.

## Validation Audit 2026-11-06

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |

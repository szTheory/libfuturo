---
phase: "14"
slug: "battery-backed-fresh-process-restore-and-save-recovery"
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-11-07"
---

# Phase 14 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CMake/CTest; native C consumer assertions and shell process supervisor |
| **Config file** | `CMakeLists.txt` and registered CTest scripts |
| **Quick run command** | `ctest --test-dir build/check -R nesturbator_battery_snapshot_recovery --output-on-failure` |
| **Full suite command** | `./scripts/check.sh` |
| **Estimated runtime** | Not measured for Phase 14; record timing from the first canonical run. |

---

## Sampling Rate

- **After each implementation task:** Run its focused CTest target; use the existing battery recovery target above while implementing that seam.
- **After each plan wave:** Run the source and relocated installed consumer checks added by that wave, including their required-result validation.
- **Before `$gsd-verify-work`:** Run `./scripts/check.sh` after the final relevant change.
- **Max feedback latency:** Not measured yet. Record actual focused and canonical command durations; do not infer a runtime target from prior phases.

---

## Per-Task Verification Map

Exact plan/task IDs and any new focused CTest names are assigned during planning. The full canonical command must exercise the new Phase 14 result rows for both source and relocated installed routes.

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| TBD | TBD | TBD | SNAP-14, SAVE-09 | Assign in PLAN.md | A closes the R2 checkpoint before B starts; B validates/imports R3 before positive guest work. | integration | `./scripts/check.sh` | Existing A/B seams; Phase 14 coverage to add | pending |
| TBD | TBD | TBD | SNAP-15, SNAP-17 | Assign in PLAN.md | Identity mismatch and malformed input refuse before receiver mutation and preserve continuation, full battery span, B generation, save bytes, and acknowledgment. | negative control | `./scripts/check.sh` | Existing refusal seams; battery-backed B coverage to add | pending |
| TBD | TBD | TBD | SNAP-16 | Assign in PLAN.md | Both consumers match independent literal frame/tick/video/audio expectations and the complete R2 battery span; generation comparison is B-local and profile-defined. | integration | `./scripts/check.sh` | Existing literal oracles; fresh-process battery assertions to add | pending |
| TBD | TBD | TBD | SAVE-10 | Assign in PLAN.md | Pre-rename staging failure preserves R3 and its acknowledgment; successful R2 commit is reopened and verified before acknowledgment advances. | failure and recovery | `./scripts/check.sh` | Existing staging/readback helpers; A/B composition to add | pending |
| TBD | TBD | TBD | QUAL-03 | Assign in PLAN.md | Source and relocated installed evidence binds the exact core/profile/configuration, fixture, target, and artifacts; missing or skipped evidence does not qualify. | package integration | `./scripts/check.sh` | Existing relocation and required-result infrastructure; Phase 14 rows to add | pending |
| TBD | TBD | TBD | DOC-03 | Assign in PLAN.md | Header, shared contract, Nesturbator profile, and fixture guidance state the same exact exception and limits. | contract | `./scripts/check.sh` | Existing contract checks; Phase 14 assertions to add if needed | pending |

---

## Wave 0 Requirements

- [ ] Extend the existing CMake/CTest consumers, A/B supervisor, generated fixture, and required-result inventory with Phase 14 source and relocated-installed evidence before using those new tests as acceptance proof.
- [x] Reuse the repository's CMake/CTest and generated-fixture infrastructure; no new test framework or runtime dependency is needed.

---

## Manual-Only Verifications

All Phase 14 acceptance behaviors can be verified by agent-run source and relocated installed consumers on the selected local macOS arm64 host. No user-run verification or UAT is required.

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify commands or explicit Wave 0 dependencies.
- [ ] Sampling continuity: no 3 consecutive tasks without automated verification.
- [ ] Wave 0 covers any MISSING references.
- [ ] No watch-mode flags.
- [ ] Feedback latency is recorded from real runs.
- [ ] `nyquist_compliant: true` set after the plan's checks and validation evidence are complete.

**Approval:** pending

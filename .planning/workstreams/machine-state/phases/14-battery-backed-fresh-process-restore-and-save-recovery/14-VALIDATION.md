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

Plan/task IDs and new focused CTest names are assigned below. New names are explicit Plan 01/02 deliverables before they serve as acceptance proof. The full canonical command must exercise both separately required Phase 14 source and relocated installed result rows.

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 14-01-1 | 14-01 | 1 | SNAP-14, SNAP-16, SAVE-09, SAVE-10 | T-14-02,03,04 | Actual A/B lifecycle, import-before-work, full media/generation, R3 custody and verified R2 commit | integration | `ctest --test-dir build/check --no-tests=error -R '^nesturbator_battery_fresh_process_snapshot$' --output-on-failure` | Created by tracer; configure/build command in plan | pending |
| 14-01-2 | 14-01 | 1 | SNAP-15, SNAP-17 | T-14-01 | Malformed/identity refusal preserves full receiver/save vector; wrong literals are rejected | negative control | `ctest --test-dir build/check --no-tests=error -R '^(nesturbator_battery_fresh_process_snapshot\|nesturbator_battery_snapshot_recovery\|nesturbator_battery_snapshot_oracle_control)$' --output-on-failure` | Existing and tracer tests; extra supervisor control command in plan | pending |
| 14-02-1 | 14-02 | 2 | SNAP-14, SNAP-16, SAVE-09, SAVE-10, QUAL-03 | T-14-05,06 | Moved public package completes exact A/B/save journey independently | installed integration | `sh tests/installed-consumer/relocate-consumer.sh --battery-fresh-process-snapshot` | Mode created by task | pending |
| 14-02-2 | 14-02 | 2 | SNAP-15, SNAP-17, QUAL-03 | T-14-06,07 | Installed refusals and wrong-oracle controls prove full vector preservation | installed negative control | `sh tests/installed-consumer/relocate-consumer.sh --battery-fresh-process-snapshot` | Installed handler/control expansion | pending |
| 14-03-1 | 14-03 | 3 | QUAL-03 | T-14-08,09,11 | Both exact source/installed identities and required rows bind actual runtime proof | canonical integration | `./scripts/check.sh` | Existing canonical command; new rows to add | pending |
| 14-03-2 | 14-03 | 3 | QUAL-03 | T-14-09,10 | Missing/wrong/reordered/false evidence is decisively rejected | evidence controls | `ctest --test-dir build/check --no-tests=error -R '^(required_result_controls\|nesturbator_fresh_process_supervisor_controls)$' --output-on-failure` | Existing named tests extended | pending |
| 14-04-1 | 14-04 | 4 | DOC-03 | T-14-12 | Public header/shared/profile/fixture describe the same exact exception and limits | contract traceability | `cmake -P cmake/CheckContract.cmake` | Existing checker extended | pending |
| 14-04-2 | 14-04 | 4 | DOC-03, QUAL-03 | T-14-13,14 | Final current source/installed artifacts pass all canonical checks; no raw saves tracked | final acceptance | `./scripts/check.sh` | Existing canonical command | pending |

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

---
phase: "14"
slug: "battery-backed-fresh-process-restore-and-save-recovery"
status: validated
nyquist_compliant: true
wave_0_complete: true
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
| **Quick run command** | `ctest --test-dir build/check --no-tests=error -R '^nesturbator_battery_fresh_process_snapshot$' --output-on-failure` |
| **Full suite command** | `./scripts/check.sh` |
| **Measured runtime** | Final canonical post-review-fix run: CTest 168.60 seconds (40 tests); focused source battery CTest 1.08 seconds. The standalone installed battery relocation also passed. The script does not emit one aggregate wall-time value. See [14-EVIDENCE.md](14-EVIDENCE.md). |

---

## Sampling Rate

- **After each implementation task:** Run its focused CTest or contract checker; the source battery CTest and installed battery relocation mode are recorded below.
- **After each plan wave:** Run the source and relocated installed consumer checks added by that wave, including their required-result validation.
- **Before `$gsd-verify-work`:** Run `./scripts/check.sh` after the final relevant change.
- **Max feedback latency:** After WR-01, the focused source battery CTest took 1.08 seconds; the final canonical CTest suite took 168.60 seconds. The standalone installed battery relocation passed. Full command wall time is not emitted; current run identities and artifact hashes are recorded in [14-EVIDENCE.md](14-EVIDENCE.md).

---

## Per-Task Verification Map

Plan/task IDs and new focused CTest names are assigned below. New names are explicit Plan 01/02 deliverables before they serve as acceptance proof. The full canonical command must exercise both separately required Phase 14 source and relocated installed result rows.

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 14-01-1 | 14-01 | 1 | SNAP-14, SNAP-16, SAVE-09, SAVE-10 | T-14-02,03,04 | Actual A/B lifecycle, import-before-work, full media/generation, R3 custody and verified R2 commit | integration | `ctest --test-dir build/check --no-tests=error -R '^nesturbator_battery_fresh_process_snapshot$' --output-on-failure` | CTest `nesturbator_battery_fresh_process_snapshot` | pass |
| 14-01-2 | 14-01 | 1 | SNAP-15, SNAP-17 | T-14-01 | Malformed/identity refusal preserves full receiver/save vector; wrong literals are rejected | negative control | `ctest --test-dir build/check --no-tests=error -R '^(nesturbator_battery_fresh_process_snapshot|nesturbator_battery_snapshot_recovery|nesturbator_battery_snapshot_oracle_control)$' --output-on-failure` | CTest battery route and controls | pass |
| 14-02-1 | 14-02 | 2 | SNAP-14, SNAP-16, SAVE-09, SAVE-10, QUAL-03 | T-14-05,06 | Moved public package completes exact A/B/save journey independently | installed integration | `sh tests/installed-consumer/relocate-consumer.sh --battery-fresh-process-snapshot` | Required installed battery row and report | pass |
| 14-02-2 | 14-02 | 2 | SNAP-15, SNAP-17, QUAL-03 | T-14-06,07 | Installed refusals and wrong-oracle controls prove full vector preservation | installed negative control | `sh tests/installed-consumer/relocate-consumer.sh --battery-fresh-process-snapshot` | Required installed battery row and mutation controls | pass |
| 14-03-1 | 14-03 | 3 | QUAL-03 | T-14-08,09,11 | Both exact source/installed identities and required rows bind actual runtime proof | canonical integration | `./scripts/check.sh` | Required source and installed battery rows | pass |
| 14-03-2 | 14-03 | 3 | QUAL-03 | T-14-09,10 | Missing/wrong/reordered/false evidence is decisively rejected | evidence controls | `ctest --test-dir build/check --no-tests=error -R '^(required_result_controls|nesturbator_fresh_process_supervisor_controls)$' --output-on-failure` | Both CTest evidence-control tests | pass |
| 14-04-1 | 14-04 | 4 | DOC-03 | T-14-12 | Public header/shared/profile/fixture describe the same exact exception and limits | contract traceability | `cmake -P cmake/CheckContract.cmake` | Focused checker passed; also CTest `contract_traceability` passed | pass |
| 14-04-2 | 14-04 | 4 | DOC-03, QUAL-03 | T-14-13,14 | Final current source/installed artifacts pass all canonical checks; no raw saves tracked | final acceptance | `node $HOME/.codex/gsd-core/bin/gsd-tools.cjs run-with-timeout 600 -- bash -c './scripts/check.sh'` | Exit 0; 40/40 CTests and 51/51 required results passed | pass |

---

## Wave 0 Requirements

- [x] Extend the existing CMake/CTest consumers, A/B supervisor, generated fixture, and required-result inventory with Phase 14 source and relocated-installed evidence before using those new tests as acceptance proof.
- [x] Reuse the repository's CMake/CTest and generated-fixture infrastructure; no new test framework or runtime dependency is needed.

---

## Manual-Only Verifications

All Phase 14 acceptance behaviors can be verified by agent-run source and relocated installed consumers on the selected local macOS arm64 host. No user-run verification or UAT is required.

---

## Validation Sign-Off

- [x] All tasks have `<automated>` verify commands or explicit Wave 0 dependencies.
- [x] Sampling continuity: no 3 consecutive tasks without automated verification.
- [x] Wave 0 covers any MISSING references.
- [x] No watch-mode flags.
- [x] Feedback latency is recorded from real runs.
- [x] `nyquist_compliant: true` set after the plan's checks and validation evidence are complete.

**Automated sign-off:** Complete for the Phase 14 validation map on 2026-11-07. Agent-owned phase review and goal verification remain separate workflow steps. No user-run UAT is required.

## Validation Audit 2026-11-07

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |

## Post-Review Retest 2026-11-07

Review warning WR-01 was fixed in commit `e4b9b0e`. The source and installed routes now check the complete preservation vector after each rejected restore in a consecutive repeated-invalid sequence. The focused source battery CTest passed 1/1, the standalone relocated installed battery route passed, and the final canonical gate passed all 40 CTests and 51 required results on `454dc20` (including the fix from `e4b9b0e`). See [14-EVIDENCE.md](14-EVIDENCE.md) for current identities and hashes.

---
phase: "05"
slug: "installed-muhtari-session"
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-11-02"
---

# Phase 05 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | C17, CMake, and CTest with required-test, target, and result manifests |
| **Config file** | `CMakeLists.txt`; canonical test inventory in `scripts/check.sh` |
| **Quick run command** | `./scripts/check.sh` |
| **Full suite command** | `./scripts/check.sh` |
| **Estimated runtime** | Not measured; record the first tracer run before setting a latency target |

---

## Sampling Rate

- **After every task commit:** Run that task's focused commands from the finalized plan; the table below maps all eight tasks.
- **After every plan wave:** Run `./scripts/check.sh`.
- **Before `$gsd-verify-work`:** `./scripts/check.sh` must be green.
- **Max feedback latency:** Not measured yet; record task and full-suite timings during the first tracer execution.

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 05-01-01 | 01 | 1 | CORE-09, REAL-03, CONS-03 | T-05-01, T-05-04 | Truthful metadata, exact candidate, declared moved artifacts and owned fixture | installed tracer | `./scripts/check.sh` | Existing harness; Muhtari route pending | pending |
| 05-01-02 | 01 | 1 | CORE-10 | T-05-03 | Both ports and initial/steady A/V match separate expectations | public and installed consumer | `ctest --test-dir build/check --output-on-failure -R '^muhtari_session$' --no-tests=error`; focused relocation | Phase-specific modes pending | pending |
| 05-02-01 | 02 | 2 | REAL-03 | T-05-06 | Refusal preserves prior state and independent continuation | public and installed consumer | `build/check/muhtari_session --load-refusals`; focused relocation | Phase-specific mode pending | pending |
| 05-02-02 | 02 | 2 | CORE-09, CORE-10 | T-05-07, T-05-08 | Exact thresholds reject before mutation; ordinary comparator detects wrong index | boundary and control | `build/check/muhtari_session --frame-boundaries`; `cmake -DMUHTARI_SESSION_EXE=build/check/muhtari_session -P cmake/ExpectMuhtariOracleFailure.cmake` | Phase-specific modes pending | pending |
| 05-02-03 | 02 | 2 | CORE-09, CORE-10, CONS-03 | T-05-07, T-05-08 | Cumulative limit and incomplete required-proof rejection are calibrated | private boundary and canonical inventory | `./scripts/check.sh` | Phase-specific test pending | pending |
| 05-03-01 | 03 | 3 | CONS-03 | T-05-09 | Fresh default-off installed SDK works; source override is rejected | installed package control | `ctest --test-dir build/check --output-on-failure -R '^muhtari_package_modes$' --no-tests=error` | Phase-specific test pending | pending |
| 05-03-02 | 03 | 3 | CORE-09, CORE-10 | T-05-10 | Public example uses tested metadata and lawful emitted diagnostic | example smoke | `ctest --test-dir build/check --output-on-failure -R '^muhtari_example$' --no-tests=error` | Phase-specific test pending | pending |
| 05-03-03 | 03 | 3 | CORE-09, REAL-03, CORE-10, CONS-03 | T-05-10 | Contract, assertions and exact final local evidence agree | conformance and full route | `./scripts/check.sh` | Existing baseline; additions pending | pending |

---

## Wave 0 Requirements

No separate Wave 0 is required. The first tracer plan must add the Muhtari-specific tests and fixture/oracle support before the installed-consumer acceptance route can pass.

---

## Manual-Only Verifications

All Phase 5 behaviors are agent-verifiable through source, package, and installed-consumer checks. No user-run verification is planned.

---

## Validation Sign-Off

- [ ] All plan tasks have an automated verify command or a preceding test-scaffold task.
- [ ] Sampling continuity: no 3 consecutive tasks without automated verification.
- [ ] Wave 0 covers all missing references.
- [ ] No watch-mode flags.
- [ ] Feedback latency is measured and remains suitable for the task split.
- [ ] `nyquist_compliant: true` set after validation.

**Approval:** pending

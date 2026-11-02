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

- **After every task commit:** Run the focused CTest route added by that task; the exact target is assigned in `05-01-PLAN.md`.
- **After every plan wave:** Run `./scripts/check.sh`.
- **Before `$gsd-verify-work`:** `./scripts/check.sh` must be green.
- **Max feedback latency:** Not measured yet; record task and full-suite timings during the first tracer execution.

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 05-01-01 | 01 | 1 | CORE-09 | T-05-01 | Profile metadata, limits, and unsupported capabilities are exact and queryable | installed consumer | `./scripts/check.sh` | Phase-specific test pending | pending |
| 05-01-02 | 01 | 1 | REAL-03 | T-05-02 | Exact public pin and permitted fixture are proven; refused load preserves the active session | installed consumer | `./scripts/check.sh` | Phase-specific test pending | pending |
| 05-01-03 | 01 | 1 | CORE-10 | T-05-03 | Guest-visible input, independent indexed/audio values, and caller buffer bounds are checked | installed consumer and oracle control | `./scripts/check.sh` | Phase-specific test pending | pending |
| 05-01-04 | 01 | 1 | CONS-03 | T-05-04 | Relocated consumer resolves installed artifacts without source, build, or sibling paths | relocated consumer | `./scripts/check.sh` | Existing harness; Muhtari route pending | pending |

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

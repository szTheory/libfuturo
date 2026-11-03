---
phase: "07"
slug: "silent-interactive-host"
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-11-02"
---

# Phase 07 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CMake / CTest; C17 baseline, Objective-C in the separate host consumer |
| **Config file** | Root `CMakeLists.txt` plus a dedicated installed-host consumer CMake project |
| **Quick run command** | `./scripts/check.sh` (canonical; no shorter host command exists yet) |
| **Full suite command** | `./scripts/check.sh` |
| **Estimated runtime** | Not measured for the new host route |

---

## Sampling Rate

- **After every task commit:** Run `./scripts/check.sh` while no focused host-consumer command exists.
- **After every plan wave:** Run `./scripts/check.sh`.
- **Before `$gsd-verify-work`:** The full canonical command must be green.
- **Max feedback latency:** Not measured; use the bounded configure/build and required-result reporting already enforced by the canonical command.

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 07-01/T1, 07-06/T1 | 01, 06 | 1, 6 | HOST-01 | T-07-01 | Host configures and links only from relocated installed artifacts | Installed consumer | `./scripts/check.sh` | ❌ Planned | ⬜ pending |
| 07-01/T1, 07-02/T1–T2, 07-06/T1 | 01, 02, 06 | 1, 2, 6 | HOST-02 | T-07-04, T-07-05, T-07-06 | Shared bounded reader rejects invalid input before unbounded allocation; generated diagnostic uses the same load path | Integration + boundary | `./scripts/check.sh` | ❌ Planned | ⬜ pending |
| 07-01/T1, 07-05/T1–T2, 07-06/T1 | 01, 05, 06 | 1, 5, 6 | HOST-03 | T-07-12, T-07-13 | Raw INDEX8 remains unchanged; display conversion has explicit channel, extent, and geometry checks | Unit + offscreen presentation | `./scripts/check.sh` | ❌ Planned | ⬜ pending |
| 07-03/T1–T2, 07-06/T1 | 03, 06 | 3, 6 | HOST-04 | T-07-07, T-07-08 | Every supported key maps to the selected logical mask; focus loss clears held input before sampling | Unit + host integration | `./scripts/check.sh` | ❌ Planned | ⬜ pending |
| 07-01/T1, 07-03/T2, 07-04/T1–T2, 07-05/T2, 07-06/T1 | 01, 03, 04, 05, 06 | 1, 3, 4, 5, 6 | HOST-06 | T-07-02, T-07-09, T-07-10, T-07-11 | Immediate partial startup, exact rational deadlines, one in-flight call, and no catch-up burst are observable | Deterministic scheduler + integration | `./scripts/check.sh` | ❌ Planned | ⬜ pending |
| 07-01/T1, 07-02/T2, 07-04/T2, 07-06/T1 | 01, 02, 04, 06 | 1, 2, 4, 6 | HOST-07 | T-07-03, T-07-06, T-07-09, T-07-11 | Close/error stops new reservations, waits for an in-flight call, destroys once, frees buffers, and returns to idle | Lifecycle + file boundary | `./scripts/check.sh` | ❌ Planned | ⬜ pending |

Task references use each plan's task order (for example, `07-01/T1` is task 1 in plan 07-01). Threat IDs refer to the corresponding plan threat models.

---

## Wave 0 Requirements

- [ ] Dedicated CMake/CTest installed-host consumer with host-only Objective-C and Apple framework linkage.
- [ ] Relocated installed-host route with package/imported-path assertions and original source/build/stage paths unavailable during consumer configure, build, and run.
- [ ] Independent literal RGB, channel-packing, and first-partial-frame presentation checks alongside the existing raw INDEX8 oracle.
- [ ] Injectable monotonic scheduler clock and controlled in-flight-call barrier for deadline skipping and close ordering.
- [ ] Shared bounded-reader cases for empty, non-regular, unreadable, truncated, and over-limit content, plus native error/idle-retry assertions.
- [ ] Register host consumer targets and required results in `scripts/check.sh` so absent, failed, skipped, cancelled, or evidence-free host checks fail the canonical command.

---

## Manual-Only Verifications

All phase behaviors are expected to have agent-run automated verification in the local macOS arm64 environment. No user-run UAT is a completion gate. A separate local title try is optional dogfooding only and does not establish a compatibility claim.

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verification or explicit Wave 0 dependencies.
- [ ] No three consecutive tasks lack automated verification.
- [ ] Wave 0 covers all missing host-test references.
- [ ] No watch-mode flags.
- [ ] Set `nyquist_compliant: true` only after the phase validation gate confirms coverage.

**Approval:** pending

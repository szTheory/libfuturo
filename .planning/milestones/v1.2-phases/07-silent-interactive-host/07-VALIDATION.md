---
phase: "07"
slug: "silent-interactive-host"
status: validated
nyquist_compliant: true
wave_0_complete: true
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
| **Estimated runtime** | About 138 seconds for the final canonical run on macOS 26.6.2 arm64 |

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
| 07-01/T1, 07-06/T1 | 01, 06 | 1, 6 | HOST-01 | T-07-01, T-07-14, T-07-15, T-07-SC | Host configures and links only from relocated installed artifacts | Installed consumer + identity-bound report | `./scripts/check.sh` | ✅ verified | ✅ pass |
| 07-01/T1, 07-02/T1–T2, 07-06/T1 | 01, 02, 06 | 1, 2, 6 | HOST-02 | T-07-04, T-07-05, T-07-06, T-07-14, T-07-16 | Shared bounded reader rejects invalid input before unbounded allocation; generated diagnostic uses the same load path | Integration + boundary | `./scripts/check.sh` | ✅ verified | ✅ pass |
| 07-01/T1–T2, 07-05/T1–T2, 07-06/T1, 07-07/T1 | 01, 05, 06, 07 | 1, 5–6, 6, 7 | HOST-03 | T-07-12, T-07-13, T-07-14, T-07-16, T-07-17, T-07-18, T-07-19, T-07-20 | Raw INDEX8 remains unchanged; separate test-layer RGB/geometry checks are distinguished from relocated production LFHostView literal RGBA, actual-frame fit/letterbox, nearest-pixel replication, required marker controls, and bounded owned-app cleanup | Unit + separate-layer + relocated production-view integration and cleanup control | `./scripts/check.sh` | ✅ verified | ✅ pass |
| 07-03/T1–T2, 07-06/T1 | 03, 06 | 3, 6 | HOST-04 | T-07-07, T-07-08, T-07-14, T-07-15 | Typed letters and US physical positions map to ten logical controls; aliases hold independently, unmapped keys are consumed, and focus loss clears held input | Unit + relocated host integration | `./scripts/check.sh` | ✅ verified | ✅ pass |
| 07-01/T1, 07-03/T2, 07-04/T1–T2, 07-05/T2, 07-06/T1 | 01, 03, 04, 05, 06 | 1, 3, 4, 5, 6 | HOST-06 | T-07-02, T-07-09, T-07-10, T-07-11, T-07-14, T-07-15, T-07-SC | Immediate partial startup, exact rational deadlines, one in-flight call, and no catch-up burst are observable | Deterministic scheduler + relocated host | `./scripts/check.sh` | ✅ verified | ✅ pass |
| 07-01/T1, 07-02/T2, 07-04/T2, 07-06/T1 | 01, 02, 04, 06 | 1, 2, 4, 6 | HOST-07 | T-07-03, T-07-06, T-07-09, T-07-11, T-07-14, T-07-15, T-07-16 | Close/error stops new reservations, waits for an in-flight call, destroys once, frees buffers, and returns to idle | Lifecycle + file boundary | `./scripts/check.sh` | ✅ verified | ✅ pass |
| 07-06/T2, 07-07/T2 | 06, 07 | 6, 7 | HOST-01, HOST-02, HOST-03, HOST-04, HOST-06, HOST-07 | T-07-14, T-07-15, T-07-16 | Public host instructions and phase evidence records match the moved-package behavior; coverage and unresolved assumption/prohibition flags remain explicit | Documentation + full canonical route | `./scripts/check.sh` plus review of the phase artifacts and `docs/native-macos-host.md` against the relocated consumer and host report | ✅ verified | ✅ pass |

Task references use each plan's task order (for example, `07-01/T1` is task 1 in plan 07-01). Threat IDs refer to the corresponding plan threat models.

---

## Wave 0 Requirements

- [x] Dedicated CMake/CTest installed-host consumer with host-only Objective-C and Apple framework linkage.
- [x] Relocated installed-host route with package/imported-path assertions and original source/build/stage paths unavailable during consumer configure, build, and run.
- [x] Independent literal RGB, channel-packing, and first-partial-frame checks on the test-created layer alongside the existing raw INDEX8 oracle.
- [x] Relocated native smoke captures the actual production `LFHostView` at its first completed partial presentation, checks literal RGBA / 320:242 fit and letterboxing, and requires digest-bound marker plus corruption/missing-evidence controls.
- [x] Injectable monotonic scheduler clock and controlled in-flight-call barrier for deadline skipping and close ordering.
- [x] Shared bounded-reader cases for empty, non-regular, unreadable, truncated, and over-limit content, plus native error/idle-retry assertions.
- [x] Register host consumer targets and required results in `scripts/check.sh` so absent, failed, skipped, cancelled, or evidence-free host checks fail the canonical command.

---

## Manual-Only Verifications

All phase behaviors are expected to have agent-run automated verification in the local macOS arm64 environment. No user-run UAT is a completion gate. A separate local title try is optional dogfooding only and does not establish a compatibility claim.

---

## Validation Sign-Off

- [x] All tasks have `<automated>` verification or explicit Wave 0 dependencies.
- [x] No three consecutive tasks lack automated verification.
- [x] Wave 0 covers all missing host-test references.
- [x] No watch-mode flags.
- [x] Set `nyquist_compliant: true` only after the phase validation gate confirms coverage.

**Approval:** all six requirements and all tasks through Plan 07-07 have automated or documentation-bound verification; the latest canonical run identity is recorded in `build/check/verification-identity.txt`.

## Validation Audit 2026-11-03

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |

## G-07-1 Closure Audit 2026-11-03

| Metric | Count |
|---|---|
| Gaps found | 1 (previously diagnosed as UAT test 25) |
| Resolved by Plan 07-07 | 1 |
| Escalated | 0 |

The new row above distinguishes the earlier `host_display` test-layer capture from the relocated production-view capture. Plan 07-07's canonical route and sanitized artifact identities are recorded in `07-07-SUMMARY.md`; Phase 7 verification remains open for the phase verifier.

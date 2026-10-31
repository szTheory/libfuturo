---
phase: "01"
slug: "executable-synthetic-session"
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-10-31"
---

# Phase 01 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CMake 3.25+ / CTest with project-owned C assertions |
| **Config file** | `CMakeLists.txt` — Wave 0 creates it |
| **Quick run command** | `./scripts/check.sh` — Wave 0 creates it |
| **Full suite command** | `./scripts/check.sh` |
| **Estimated runtime** | Target ≤60 seconds; unmeasured until Wave 0 exists |

---

## Sampling Rate

- **After every task commit:** Run `./scripts/check.sh`
- **After every plan wave:** Run `./scripts/check.sh`
- **Before `$gsd-verify-work`:** Full suite must be green
- **Max feedback latency:** Target ≤60 seconds; measure in Wave 0

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 01-01 task 2; 01-04 task 1 | 01,04 | 1,4 | SPEC-02 | T-01-12 | Compatibility claims distinguish source API, ABI, behavior, saves and snapshots | documentation + integration | `./scripts/check.sh` | ❌ pending creation | ⬜ pending |
| 01-01 task 1 | 01 | 1 | SDK-01 | T-01-01 | C consumer uses public declarations only | compile + integration | `./scripts/check.sh` | ❌ pending creation | ⬜ pending |
| 01-01 task 2 | 01 | 1 | CORE-01 | T-01-01 | Identity, capabilities, limits and unsupported results are explicit | contract | `./scripts/check.sh` | ❌ pending creation | ⬜ pending |
| 01-03 task 1 | 03 | 3 | CORE-02 | T-01-08 | Owned lifecycle, serialized calls and partial-init cleanup are checked | contract + failure | `./scripts/check.sh` | ❌ pending creation | ⬜ pending |
| 01-01 task 2; 01-03 task 1 | 01,03 | 1,3 | CORE-04 | T-01-07 | Fixed logical input sequence follows declared sampling/order | contract | `./scripts/check.sh` | ❌ pending creation | ⬜ pending |
| 01-01 task 2; 01-03 task 1 | 01,03 | 1,3 | CORE-05 | T-01-07 | Literal progress, stop reason and permitted overshoot are checked | contract | `./scripts/check.sh` | ❌ pending creation | ⬜ pending |
| 01-03 task 1 | 03 | 3 | CORE-06 | T-01-07 | Video metadata, extent, lifetime and preflight short-buffer rejection are checked | boundary | `./scripts/check.sh` | ❌ pending creation | ⬜ pending |
| 01-03 task 1 | 03 | 3 | CORE-07 | T-01-07 | Audio encoding, rate, layout, count and capacity are checked | boundary | `./scripts/check.sh` | ❌ pending creation | ⬜ pending |
| 01-01 task 2; 01-03 task 2 | 01,03 | 1,3 | CONF-01 | T-01-09 | Synthetic public consumer matches independent literals and the wrong-value control fails its named assertion | integration + control | `./scripts/check.sh` | ❌ pending creation | ⬜ pending |
| 01-02 tasks 1–2 | 02 | 2 | SDK-01, CORE-02 | T-01-04,T-01-05 | Exact public static core pin builds/links/creates/destroys without cartridge/frame or upstream campaign execution | bounded feasibility | `./scripts/check.sh` | ❌ pending creation | ⬜ pending |
| 01-04 task 2 | 04 | 4 | SDK-01, CONF-01 | T-01-10,T-01-11,T-01-12 | Prepared CI calls the canonical route; local config checker is calibrated; actual-account activation remains gated | local configuration | `./scripts/check.sh` | ❌ pending creation | ⬜ pending |

*Concrete plan/task assignments are above. Runtime evidence remains pending. The first tracer task creates the canonical script and runnable harness; no separate foundation-only plan is required. Later plan waves preserve shared build/script file ownership.*

---

## Wave 0 Requirements

- [ ] Public C declarations and experimental/compatibility notes
- [ ] CMake project, synthetic core, C host example and CTest registration
- [ ] Generated fixture and independent literal oracle
- [ ] Partial-init cleanup, invalid/buffer-boundary cases and wrong-expectation control
- [ ] Canonical `./scripts/check.sh` and macOS arm64 GitHub workflow invoking it
- [ ] Full-SHA nesturbator FetchContent declaration and bounded build/link/create/destroy probe

---

## Manual-Only Verifications

All Phase 1 product behaviors have an automated verification path. Account-specific CI billing review is an activation prerequisite, not a user-run product test; no repository activation is part of this planning workflow.

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 60 seconds, measured in Wave 0
- [ ] `nyquist_compliant: true` set in frontmatter after validation

**Approval:** pending

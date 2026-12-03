---
phase: "08"
slug: "ubuntu-window-picker-audio-feasibility"
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-12-03"
---

# Phase 08 — Validation Strategy

> Refreshed for the delivery-diagnosis amendment. Attempts 1–3 and their evidence remain historical and immutable. A fourth fixed operation is only eligible after read-only signals, offline preflight, independent review, and the maintainer's explicit approval. No signal or native result has been checked in this planning step.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Python standard-library checks, CMake/CTest native probe, and the existing fixed Ubuntu guest runner |
| **Config file** | `CMakeLists.txt` for the test-only native probe; no new service or IAM configuration |
| **Quick run command** | `python3 scripts/check-ubuntu-desktop-feasibility.py --preflight` |
| **Full suite command** | `./scripts/check.sh` |
| **Estimated runtime** | Under 60 seconds locally; the already bounded VM probe has a 900-second guest limit |

## Sampling Rate

- After each diagnostic schema change, run its focused offline refusal controls.
- After each local probe or evidence change, run the fixed local preflight.
- Before any future reservation, finish the offline audit and independent review.
- Before any SSM dispatch, require all read-only gates and a separate explicit approval; any post-reservation failure consumes the one opportunity.
- Before Phase 8 completion, require the real Ubuntu window/fullscreen, picker/event-loop, and A78/DMG audio evidence. Local or headless checks cannot replace them.

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 08-04-01 | 04 | 3 | HOST-13, QUAL-05 | T-08-11 | Offline schema and writer round-trip an eligible or blocked fixture without accessing AWS or changing historical evidence | offline | `PYTHONDONTWRITEBYTECODE=1 python3 tests/ubuntu-desktop-feasibility/delivery-diagnostic-test.py --round-trip` | Planned | ⬜ pending |
| 08-04-02 | 04 | 3 | HOST-13, QUAL-05 | T-08-11, T-08-12 | Missing, inconsistent, stale and unsafe inputs fail closed; console fields are strictly bounded | offline | `PYTHONDONTWRITEBYTECODE=1 python3 tests/ubuntu-desktop-feasibility/delivery-diagnostic-test.py`; `python3 scripts/check-ubuntu-desktop-feasibility.py --preflight` | Partial | ⬜ pending |
| 08-05-01 | 05 | 4 | HOST-13, QUAL-05 | T-08-13, T-08-14, T-08-15 | Exact read-only route yields a zero-send snapshot or the first required-gate blocker | read-only service check with offline validation | Exact approved selector if available; `python3 scripts/check-ubuntu-desktop-feasibility.py --validate-delivery-diagnostic-evidence` | Validator planned; live route unproven | ⬜ pending |
| 08-05-02 | 05 | 4 | HOST-13, QUAL-05 | T-08-13, T-08-14 | Immutable prior result and read-only summary agree with the actual allowed disposition | offline | `python3 scripts/check-ubuntu-desktop-feasibility.py --validate-native-attempt-3-evidence`; `python3 scripts/check-ubuntu-desktop-feasibility.py --validate-delivery-diagnostic-evidence` | Partial | ⬜ pending |
| 08-06-01 | 06 | 5 | HOST-13, QUAL-05 | T-08-16, T-08-17, T-08-18, T-08-SC | Verify the exact approved route or stop before preparation, reservation or approval; exercise the conditional result adapter offline | offline and independent review | `python3 scripts/check-ubuntu-desktop-feasibility.py --preflight`; if route is proven, `PYTHONDONTWRITEBYTECODE=1 python3 tests/ubuntu-desktop-feasibility/attempt-4-evidence-test.py` | Partial, conditional | ⬜ pending |
| 08-06-02 | 06 | 5 | HOST-13, QUAL-05 | T-08-16 | Only the maintainer's explicit approval of the final reviewed operation unlocks the still-unreserved send | decision | `python3 scripts/check-ubuntu-desktop-feasibility.py --validate-delivery-diagnostic-evidence`; explicit approval required separately | Planned | ⬜ pending |
| 08-06-03 | 06 | 5 | HOST-13, QUAL-05 | T-08-16, T-08-18, T-08-SC | Fresh gates and a distinct reservation bind at most one send; exact terminal native result and cleanup gate SDL selection | gated native integration | Exact approved selector if available; `python3 scripts/check-ubuntu-desktop-feasibility.py --validate-native-attempt-4-evidence`; `./scripts/check.sh` after a passing native result | Partial, conditional | ⬜ pending |

## Wave 0 Requirements

- [ ] A strict separate diagnostic record/validator for exact attempt-3 `StatusDetails`, EC2 health, already-permitted SSM heartbeat, and optional fixed console marker fields.
- [ ] Offline controls for missing, stale, mismatched, ambiguous, and malformed signals; marker redaction; and proof that any failed gate cannot dispatch.
- [ ] Confirm the approved helper's existing permission/capability surface without adding an IAM action; no heartbeat means stop.
- [ ] A reviewed, explicit approval checkpoint before any future fixed SSM send.

## Agent-Run Native Verifications After Approval

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|-----------|-------------------|
| Real Ubuntu 24.04 x86_64 window resize and standard fullscreen entry/exit | HOST-13, QUAL-05 | Requires the accepted live desktop session | Run only through the reviewed fixed runner after all read-only gates, local checks, independent review, and explicit approval. |
| Real portal picker open/cancel/retry/quit and event-loop progress | HOST-13, QUAL-05 | Requires the actual Ubuntu portal and desktop | Capture only the bounded sanitized guest result; do not use browser, Xvfb, or container results as acceptance. |
| A78/DMG stream format, rate, channel layout, and device-loss behavior | HOST-13, QUAL-05 | Requires the candidate stream on the accepted Ubuntu desktop | Record stream and degraded-state results; do not claim physical audibility. |

## Validation Sign-Off

- [ ] All plan tasks have an automated verify command or explicit Wave 0 dependency.
- [ ] No three consecutive tasks lack automated verification.
- [ ] No watch-mode flags.
- [ ] Local feedback latency remains under 60 seconds.
- [ ] `nyquist_compliant: true` only after exact plan commands and all required native evidence are verified.

**Approval:** pending

## History

The prior Plan 08-01 through Plan 08-03 validation record is preserved in `08-VALIDATION-PRE-DELIVERY.md`.

---
phase: "08"
slug: "ubuntu-window-picker-audio-feasibility"
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-12-04"
---

# Phase 08 — Validation Strategy

> Current planning state: Plan 08-08 completed two fixed read-only observations, both blocked. They showed the same VM running with EC2 instance health impaired and SSM heartbeat ConnectionLost/stale; no claim is made about later health. D8-09 keeps the VM untouched, prohibits periodic polling, and keeps attempt 4 unreserved and undispatched. HOST-13 and QUAL-05 remain unqualified.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Python standard library, CMake/CTest native probe, fixed Ubuntu guest runner |
| **Config file** | `CMakeLists.txt` for the test-only native probe; no new service or IAM configuration |
| **Quick run command** | `python3 scripts/check-ubuntu-desktop-feasibility.py --preflight` |
| **Full suite command** | `./scripts/check.sh` (after a passing native result; it does not replace the Ubuntu evidence) |
| **Estimated runtime** | Under 60 seconds locally; any separately approved guest probe has a 900-second guest limit |

## Sampling Rate

- After any local evidence-schema change, run its focused offline refusal controls and the local preflight.
- Run no periodic AWS/SSM polling. A later fixed read is useful only when there is a reason to check for changed state; it must stop if any required signal is missing, stale, ambiguous, or unhealthy.
- Before any future reservation, require the same VM running, both EC2 checks `ok`, consistent exact attempt-3 invocation details, and SSM `Online` with last ping no older than five minutes; also complete local preflight and independent review.
- A separate explicit approval of the exact reviewed operation remains required before any guest command. Any failure or ambiguity after a reservation consumes the one opportunity.
- Before Phase 8 completion, require real Ubuntu window/fullscreen, picker/event-loop, and A78/DMG stream evidence. Headless, browser, container, and hosted checks cannot substitute.

## Current native outcome

The combined managed-console run passed. It qualifies SDL 3.4.20 for Phase 8 at the Ubuntu backend boundary. AWS readback verified removal of all three temporary grants and cleanup of the temporary template transport. [Grant cleanup](08-14-GRANT-CLEANUP-REVIEW.md) The older SSM task map below records the superseded delivery route and its historical results. [Decision and verification command](08-MANAGED-DESKTOP-DECISION.md) · [Native evidence](evidence/desktop-feasibility-private-ssh-14-managed-quit.json)

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 08-06-01 | 06 | 4 | HOST-13, QUAL-05 | T-08-16, T-08-17, T-08-18, T-08-SC | Stop before code or operation review unless the current delivery gate and exact fixed helper capability are established; offline fixtures cannot call AWS or write authoritative live evidence | offline | `python3 scripts/check-ubuntu-desktop-feasibility.py --preflight`; conditional: `PYTHONDONTWRITEBYTECODE=1 python3 tests/ubuntu-desktop-feasibility/attempt-4-evidence-test.py` | Preflight exists; attempt-4 fixture conditional | ⬜ pending |
| 08-06-02 | 06 | 4 | HOST-13, QUAL-05 | T-08-16 | Bind any approval only to the exact reviewed operation after all fresh read-only gates; with the current blocked observations, do not ask for approval | decision and local evidence validation | Existing 08-08 base/follow-up validators; separate explicit approval only if all gates later pass | Existing validators; approval not applicable while blocked | ⬜ blocked by D8-09 gate |
| 08-06-03 | 06 | 4 | HOST-13, QUAL-05 | T-08-16, T-08-18, T-08-SC | One separately approved fixed send at most; preserve consumed reservation on uncertainty; select SDL only from complete native evidence and verified cleanup | gated native integration | Conditional: `python3 scripts/check-ubuntu-desktop-feasibility.py --validate-native-attempt-4-evidence`; after a passing native result: `./scripts/check.sh` | Attempt-4 validator/evidence conditional | ⬜ blocked by D8-09 and separate approval |

## Wave 0 Requirements

- [x] The reviewed fixed read-only diagnostic, immutable base/follow-up records, validators, and independent review exist. Both snapshots are blocked and do not establish present-day health. See `08-08-SUMMARY.md`, `08-08-REVIEW.md`, and the two `desktop-feasibility-delivery-diagnostic-08-08*.json` records.
- [ ] Preserve the no-polling stop. Do not create a reservation, dispatch, or run guest actions while any required delivery signal is blocked.
- [ ] Before any future attempt-4 review, prove the exact fixed helper route and reservation/readback safeguards from tracked source and offline controls without adding permissions or changing the sibling repository.
- [ ] Before any future send, obtain a useful fresh read satisfying all D8-09 resume conditions, complete local preflight and independent review, and then obtain the separate explicit approval for that exact operation.

## Agent-Run Native Verifications After Approval

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|-----------|-------------------|
| Real Ubuntu 24.04 x86_64 window resize and standard fullscreen entry/exit | HOST-13, QUAL-05 | Requires the accepted live desktop session | Run only through a reviewed fixed operation after every read-only gate, local preflight, independent review, and separate explicit approval pass. |
| Real portal picker open/cancel/retry/accept/quit and event-loop progress | HOST-13, QUAL-05 | Requires the actual Ubuntu portal and desktop | Capture only the bounded sanitized guest result; browser, Xvfb, container, or hosted output is not acceptance. |
| A78/DMG stream format, rate, channel layout, drain/progress, and device-loss behavior | HOST-13, QUAL-05 | Requires the candidate stream on the accepted Ubuntu desktop | Record only tested stream behavior and degraded-state results; make no physical-audibility claim. |

## Validation Sign-Off

- [ ] Every active plan task has an automated check or an explicit external/native gate.
- [ ] No three consecutive tasks lack automated verification.
- [ ] Wave 0 items needed for a future attempt are satisfied before that branch is entered.
- [ ] No watch-mode flags.
- [ ] Local feedback latency remains under 60 seconds.
- [ ] `nyquist_compliant: true` only after exact plan checks and all required native evidence are verified.

**Approval:** pending

## History

The prior Plan 08-01 through Plan 08-03 validation record is preserved in `08-VALIDATION-PRE-DELIVERY.md`. Plans 08-04, 08-05, 08-07, and 08-08 have completed; their historical evidence and summaries remain unchanged.

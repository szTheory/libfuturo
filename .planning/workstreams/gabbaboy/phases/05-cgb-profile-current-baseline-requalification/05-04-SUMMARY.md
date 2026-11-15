---
phase: 05-cgb-profile-current-baseline-requalification
plan: 04
subsystem: testing
tags: [gabbaboy, cgb, qualification, installed-consumer, macos-sandbox]
requires:
  - phase: 05-cgb-profile-current-baseline-requalification
    provides: Source CGB behavior, generated fixtures, installed consumer, and the canonical identity validator.
provides:
  - Separate record of the successful host-permitted MBC5 sandbox preflight and the sole Plan 05-04 canonical invocation.
  - Phase validation and Gabbaboy metadata reconciled to the failed required-result outcome.
affects: [gabbaboy-cgb, phase-05-qualification]
actuals:
  tokens: 8286
  tasks: 3
  commits: 3
plan_head_before: c08f5162122f5f04b74598dba859f73ccbe0d119
plan_head_after: 6d3144358d0cae971fdc4c8a6777d2fb8550e6fc
tech-stack:
  added: []
  patterns: [single-run qualification records, explicit blocked requirement reconciliation]
key-files:
  created:
    - .planning/workstreams/gabbaboy/phases/05-cgb-profile-current-baseline-requalification/05-04-QUALIFICATION.md
    - .planning/workstreams/gabbaboy/phases/05-cgb-profile-current-baseline-requalification/05-04-SUMMARY.md
  modified:
    - .planning/workstreams/gabbaboy/phases/05-cgb-profile-current-baseline-requalification/05-VALIDATION.md
    - .planning/workstreams/gabbaboy/STATE.md
    - .planning/workstreams/gabbaboy/ROADMAP.md
    - .planning/workstreams/gabbaboy/REQUIREMENTS.md
key-decisions:
  - "The preflight passed, but the sole canonical run failed required-result validation; preserve the failure and do not retry."
  - "Keep CONS-05, COMPAT-05, and CHECK-01 pending until source and installed identities validate together."
patterns-established:
  - "A successful isolated route execution does not qualify when the required identity report pair fails validation."
requirements-completed: [PROFILE-09, CONTENT-03, OUTPUT-04, REFUSAL-01, DOC-05]
coverage:
  - id: D1
    description: "The MBC5 preflight confirmed the child sandbox denied checkout and build reads before the canonical route."
    verification:
      - kind: integration
        ref: "05-04-QUALIFICATION.md: preflight_invocation_count=1 and exact denial marker"
        status: pass
    human_judgment: false
  - id: D2
    description: "The sole canonical source and installed route passed their tests, but required-result validation failed because the source report omitted a separate target identity."
    requirement: CONS-05
    verification:
      - kind: integration
        ref: "05-04-QUALIFICATION.md: ./scripts/check.sh, one invocation, exit 1, required results 78/80"
        status: fail
    human_judgment: true
    rationale: "The required report identity pair failed validation, so the phase cannot claim installed-consumer qualification."
duration: 27min
completed: 2026-11-15
status: halted
---

# Phase 5 Plan 4: Preflight-Gated CGB Qualification Summary

**The MBC5 isolation preflight passed, but the sole canonical run exited 1 because two required source/installed identity rows failed validation.**

## Performance

- **Duration:** 27 min
- **Started:** 2026-11-15T14:28:24Z
- **Completed:** 2026-11-15T14:51:41Z
- **Tasks:** 3 executed; qualification halted on the required-result failure
- **Files modified:** 6

## Accomplishments

- Ran the relocated MBC5 preflight once with host permission. It exited 0 and emitted the exact marker proving child sandbox launch and checkout/build read denial.
- Ran `./scripts/check.sh` once after the preflight. CTest passed 67/67, including the source and 19-case installed CGB routes, but final validation reported 78/80 required results and exited 1.
- Recorded exact source, fixture, package, consumer, report identities and the two failed required rows in [05-04-QUALIFICATION.md](05-04-QUALIFICATION.md). The source route report lacks a separate `target` field; the installed report has one.
- Kept the prior Plan 05-03 sandbox failure intact and updated phase validation, requirements, roadmap, and state to show the current blocker and spent invocation limit.

## Task Commits

1. **Task 1: Prove relocated sandbox launch before qualification** — `3b2497d` (`docs`).
2. **Task 2: Run the sole separately authorized canonical qualification** — `05fcb80` (`docs`).
3. **Task 3: Reconcile phase validation and status from the recorded outcome** — `6d31443` (`docs`).

**Plan metadata:** recorded in the final metadata commit.

## Files Created/Modified

- [05-04-QUALIFICATION.md](05-04-QUALIFICATION.md) — Captures the preflight, the one canonical invocation, exact identities, and failure reason.
- [05-VALIDATION.md](05-VALIDATION.md) — Retains the historical Plan 05-03 failure and adds the separate Plan 05-04 outcomes.
- [STATE.md](../../STATE.md), [ROADMAP.md](../../ROADMAP.md), and [REQUIREMENTS.md](../../REQUIREMENTS.md) — Mark the phase blocked and leave route-dependent requirements pending.

## Decisions Made

- Preserve both Plan 05-03 and Plan 05-04 failures independently. Both canonical invocation limits are spent; D-08 authorizes no further route.
- Keep `CONS-05`, `COMPAT-05`, and `CHECK-01` pending. Route tests passed, but final source/installed identity validation did not.

## Deviations from Plan

None. The preflight and canonical route each ran once as specified. The canonical failure is recorded without retrying or changing source, permissions, or CI.

## Issues Encountered

- The canonical route exited 1 after 315 seconds. The source CGB and installed CGB cases passed, and checkout/build isolation was recorded, but the validator rejected `consumer|source_gabbaboy_dmg` and `consumer|installed_gabbaboy_dmg` with `source-source-identity-or-status-target`. The source report concatenated `target=Darwin/arm64` to the preceding marker instead of emitting a separate field.
- No retry is authorized. A new plan and explicit bounded authorization are required before another canonical invocation.

## Next Phase Readiness

Phase 5 remains blocked. `PROFILE-09`, `CONTENT-03`, `OUTPUT-04`, `REFUSAL-01`, and `DOC-05` remain complete; `CONS-05`, `COMPAT-05`, and `CHECK-01` remain pending. The next useful step is `$gsd-discuss-phase 5 --ws gabbaboy` to review the report-format defect and decide whether a new plan and route should be authorized. No additional checks or route runs are part of this plan.

## Self-Check

PASSED — summary and qualification artifacts exist; task commits `3b2497d`,
`05fcb80`, and `6d31443` are ancestors of the recorded plan head.

---
*Phase: 05-cgb-profile-current-baseline-requalification*
*Completed: 2026-11-15 (halted after required-result validation failure)*

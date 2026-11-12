---
phase: 07-pal-browser-qualification-and-guidance
plan: 01
subsystem: testing
tags: [node, cdp, browser-qualification, profiles]
requires:
  - phase: 06-multi-profile-browser-consumer
    provides: Runtime host profile selection, relocated browser consumer and pinned Chrome route
provides:
  - Runtime-selected profile/configuration evidence for all eight browser scenarios
  - Exact validation and privacy-safe projection for scenario profile evidence
affects: [07-02-historical-save-compatibility, 07-03-final-browser-qualification]
actuals:
  tokens: 2246.5
  tasks: 2
  commits: 2
plan_head_before: 84d0a2d57a2c9159764453ec0c48cce60c22707e
plan_head_after: 3999452a327960154700395b8d64d861b737db46
tech-stack:
  added: []
  patterns:
    - Observe selected profile/configuration at the actual host/public-consumer boundary
    - Validate and project exact profile pairs independently from declared package capability
key-files:
  created: []
  modified:
    - tests/browser/cdp.mjs
    - tests/browser/qualification.mjs
    - tests/browser/qualification-fixtures.mjs
    - tests/browser/qualification.test.mjs
key-decisions:
  - Keep declared package profile configurations separate from each scenario's runtime-selected evidence.
  - Require the exact NTSC/PAL/NTSC tracer sequence and one exact NTSC pair for every other scenario.
  - Keep the installed host-tracer run as focused diagnostic evidence; final all-scenario qualification remains in Plan 07-03.
patterns-established:
  - Runtime evidence uses only profile and configuration identifiers and is independently observed per scenario.
  - Aggregate projection allow-lists exactly the two public profile-pair fields.
requirements-completed: []
coverage:
  - id: D1
    description: Every browser scenario reports its runtime-selected profile/configuration, and aggregate validation rejects missing, malformed, forged, reordered, or privacy-widened evidence.
    requirement: VERIFY-04
    verification:
      - kind: unit
        ref: node --test tests/browser/profile-contract.test.mjs tests/browser/qualification.test.mjs
        status: pass
      - kind: integration
        ref: bash scripts/check-browser-host-worktree.sh host-tracer (diagnostic snapshot 05805ad55d99ee54a2fa75169daf573cf4edde6f)
        status: pass
    human_judgment: false
duration: 19min
completed: 2026-11-12
status: complete
---

# Phase 7 Plan 1: Runtime-Selected Profile Evidence Summary

**Each browser scenario now proves which profile it exercised, with strict validation and privacy-safe aggregate reporting.**

## Performance

- **Duration:** 19 minutes
- **Started:** 2026-11-12T06:25:40Z (planning baseline commit time)
- **Completed:** 2026-11-12T06:44:46Z
- **Tasks:** 2
- **Files modified:** 4 implementation/test files

## Accomplishments

- Added a common `selected_profiles` observation to all eight browser scenarios. Identity derives its pair from the successful public-consumer result; host scenarios capture the active pair from the host report at the point each route exercises it.
- Required exact ordered NTSC→PAL→NTSC evidence for `host-tracer`, one NTSC pair for every other scenario, and equality between the common tracer evidence and its independently observed transition sequence.
- Added mutation controls for missing/drifted evidence in every scenario, malformed and crossed pairs, extra pairs, tracer omission/order/duplication, and private fields stripped by exact pair projection.

## Verification Evidence

- `node --test tests/browser/profile-contract.test.mjs tests/browser/qualification.test.mjs` passed after Task 1 and again after Task 2, including the tracer feedback gate.
- `bash scripts/check-browser-host-worktree.sh host-tracer` passed on the relocated installed consumer with pinned Emscripten 7.0.0 and Chrome for Testing 157.0.8103.50 on Linux/amd64.
- The focused browser report is `build/browser-host-worktree/host-tracer-20261112T063710Z-36726/browser-report.json`. It reports `browser-pass`, source snapshot commit `05805ad55d99ee54a2fa75169daf573cf4edde6f` (synthetic snapshot tree `80361d2f2fd006b40a5ec0002aa5e5a547c6b4d1`), and matching common/tracer profile sequences: NTSC `muhtari-ntsc-v2` / `muhtari-ntsc-battery-diagnostic`, PAL `muhtari-pal-v1` / `muhtari-pal-joystick-default`, then NTSC again.
- No content digest, save bytes, filename, or session-private identifier was copied into this summary.

## Task Commits

1. **Task 1: Carry actual scenario profile selection through the browser report and strict aggregate** — `2f7309f` (`feat`)
2. **Task 2: Prove profile evidence cannot be omitted, forged or lost during projection** — `3999452` (`test`)

The plan ledger measured two task commits from `84d0a2d57a2c9159764453ec0c48cce60c22707e` through `3999452a327960154700395b8d64d861b737db46`. The summary and sequential state update are committed separately.

## Files Created/Modified

- `tests/browser/cdp.mjs` — captures runtime-selected profile evidence for each route.
- `tests/browser/qualification.mjs` — strictly validates and safely projects selected profile pairs.
- `tests/browser/qualification-fixtures.mjs` — supplies per-scenario evidence to synthetic validator fixtures.
- `tests/browser/qualification.test.mjs` — covers exact evidence requirements, mutation failures, and privacy projection.

## Decisions Made

- Runtime-selected profile evidence is distinct from the package's declared supported profile set.
- The exact source-bound all-scenario qualification remains the final Plan 07-03 acceptance step; this focused tracer snapshot does not complete VERIFY-04 by itself.

## Deviations from Plan

### Auto-fixed test fixture issue

The first mutation used array reversal to test tracer order, but NTSC→PAL→NTSC is symmetric and therefore remained unchanged. The focused suite exposed that ineffective control. The mutation now swaps the first two entries and decisively verifies rejection.

### TDD marker scope

Task 2 adds negative controls for behavior already implemented and verified in Task 1. No production behavior was reverted to manufacture a red test; the focused run caught and corrected the symmetric test mutation before the passing run.

### Auto-fixed state pointer

The supported `state.advance-plan` command advanced the current-position prose to Plan 2 but left the STATE frontmatter `current_plan` at 1. The frontmatter now also points to Plan 2 so both representations agree. VERIFY-04 remains pending because final phase acceptance has not run.

## Issues Encountered

The focused tracer route passed on the worktree snapshot created from Task 1's committed source. No attributable product or harness failure remains.

## User Setup Required

None.

## Next Phase Readiness

Plan 07-02 can use the common per-scenario evidence and strict aggregate validator. The final unfiltered, exact-source all-scenario route remains for Plan 07-03 after the save-compatibility and guidance changes.

---
*Phase: 07-pal-browser-qualification-and-guidance*
*Completed: 2026-11-12*

## Self-Check: PASSED

- Summary file exists at the required workstream phase path.
- Task commits `2f7309f` and `3999452` are ancestors of the current HEAD.

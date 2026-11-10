---
phase: 03-browser-qualification-and-linux-ci
plan: "03"
subsystem: infra
tags: [github-actions, cmake, browser, ci]

requires:
  - phase: 03-browser-qualification-and-linux-ci
    provides: canonical native and browser qualification commands
provides:
  - recurring native and Linux browser workflows for pull requests, main pushes, manual dispatch, and merge queue checks
  - dependency-free strict workflow contracts and browser preflight discovery for qualification and contract tests
  - current CI documentation with historical evidence and the branch-protection visibility limit
affects: [03-browser-qualification-and-linux-ci, VERIFY-02, ci]

actuals:
  tokens: 6779
  tasks: 2
  commits: 2
  plan_head_before: 53f17a1106f339bf0f57b5f31fcf5e2eadf88ba4
  plan_head_after: e9170d1030739c33a8ed7cf333cbb6a4dfc62af7

tech-stack:
  added: []
  patterns: [strict authored workflow contracts, fast Node contract preflight before browser compilation]

key-files:
  created: [.github/workflows/browser.yml, tests/browser/workflow-contract.test.mjs]
  modified: [.github/workflows/native.yml, cmake/CheckWorkflow.cmake, scripts/check-browser-package.sh, docs/ci-activation.md]

key-decisions:
  - "Use one unconditional job per qualification workflow with stable names and the same four trigger routes."
  - "Keep GitHub administration out of workflow scope; branch-protection requirements remain unverified after the available read path returned HTTP 403."

patterns-established:
  - "Workflow policy is checked by a narrow exact contract and dependency-free mutation tests."
  - "Run fast qualification and contract tests in the SDK container before package compilation."

requirements-completed: [VERIFY-02]
coverage:
  - id: D1
    description: "Recurring native qualification preserves its macOS runner, command, least privilege, and existing concurrency behavior."
    requirement: VERIFY-02
    verification:
      - kind: unit
        ref: "node --test tests/browser/workflow-contract.test.mjs"
        status: pass
      - kind: integration
        ref: "cmake -DWORKFLOW_FILE=.github/workflows/native.yml -P cmake/CheckWorkflow.cmake"
        status: pass
    human_judgment: false
  - id: D2
    description: "A separate unconditional Linux browser job runs the canonical browser qualification command and rejects coverage or privilege mutations."
    requirement: VERIFY-02
    verification:
      - kind: unit
        ref: "node --test tests/browser/qualification.test.mjs tests/browser/workflow-contract.test.mjs"
        status: pass
      - kind: other
        ref: "bash -n scripts/check-browser-package.sh"
        status: pass
    human_judgment: false
  - id: D3
    description: "CI documentation distinguishes current recurring configuration, earlier native hosted evidence, pending hosted evidence, and unknown branch-protection enforcement."
    verification:
      - kind: other
        ref: "git diff --check"
        status: pass
    human_judgment: false

metrics:
  duration: 12min
  completed: 2026-11-10
  status: complete
---

# Phase 3 Plan 03: Recurring qualification workflows Summary

**Separate recurring native and Linux browser checks now use strict, tested workflow contracts and preserve the existing qualification commands.**

## Performance

- **Duration:** 12 minutes
- **Started:** 2026-11-10T17:17:27Z
- **Completed:** 2026-11-10T17:29:45Z
- **Tasks:** 2
- **Files modified:** 6

## Accomplishments

- Enabled recurring pull request, `main` push, manual, and merge-queue `checks_requested` coverage for the existing native command and the new single-job Linux browser workflow.
- Replaced the native workflow checker with a strict contract for both workflows and added positive/mutation tests, including the five unchanged `scripts/check.sh` negative controls.
- Added fast `qualification.test.mjs` and discovered `*-contract.test.mjs` preflight in the SDK container before compilation, and documented current configuration separately from historical native hosted evidence.

## Task Commits

1. **Task 1: Enable recurring native coverage without changing the native route** - `926b39e` (`feat(03-03): enable recurring native validation`)
2. **Task 2: Add one recurring Linux browser check and calibrate its workflow contract** - `e9170d1` (`feat(03-03): add recurring Linux browser qualification`)

Plan task commits measured from `53f17a1106f339bf0f57b5f31fcf5e2eadf88ba4` to `e9170d1`: 2.

## Files Created/Modified

- `.github/workflows/native.yml` - Recurring native workflow while retaining its runner, command, permissions, checkout pin, timeout, and concurrency policy.
- `.github/workflows/browser.yml` - Unconditional Linux browser qualification job with the canonical no-argument package route.
- `cmake/CheckWorkflow.cmake` - Strict exact contracts for the recurring native and browser workflows.
- `tests/browser/workflow-contract.test.mjs` - Positive checks and isolated mutations for event coverage, commands, credentials, permissions, runner, timeout, and failure visibility.
- `scripts/check-browser-package.sh` - Runs fast qualification and discovered contract tests before building, excluding the lifecycle TDD route.
- `docs/ci-activation.md` - Current recurring setup, stable check names, historic manual run, pending hosted result, and HTTP 403 branch-rule visibility limit.

## Verification

- `node --test tests/browser/workflow-contract.test.mjs` passed; CMake accepted the native workflow and rejected all five existing `check.sh` event mutations with the expected diagnostic.
- `node --test tests/browser/qualification.test.mjs tests/browser/workflow-contract.test.mjs` passed all 126 tests.
- `bash -n scripts/check-browser-package.sh` and `git diff --check` passed.
- `scripts/check.sh` remained byte-identical at the SHA-256 required by the plan.
- No hosted workflow was run here; Plan 03-05 owns hosted evidence. Branch-protection requirements remain unverified because the available read path returned HTTP 403.

## Decisions Made

- Used the same four trigger routes for native and browser checks, with no job or step conditions, path filters, or success-masking behavior.
- Kept the existing native same-ref cancellation policy; added no browser concurrency, cache, matrix, aggregator, dependency, or artifact action.
- Kept repository branch-rule administration outside this plan and described the 403 limitation without claiming required-check enforcement.

## Deviations from Plan

None - plan tasks executed as written. The canonical native runtime and hosted routes remain assigned to Plan 03-05.

## Issues Encountered

An optional supplemental test-discovery command was accidentally invoked under zsh even though it uses Bash's `mapfile`; it did not produce a usable result. The specified task checks completed successfully, the container script passed `bash -n`, and no tracked changes came from that probe.

## User Setup Required

None - no external service configuration is required for these workflow definitions. Hosted qualification is planned in Plan 03-05.

## Next Phase Readiness

Plan 03-03 is ready for phase-level reconciliation. Plan 03-05 still needs to run the committed candidate locally and on hosted GitHub Actions, record timing evidence, and review the exact status checks. No user UAT or branch-protection assertion is included in this plan.

---
*Phase: 03-browser-qualification-and-linux-ci*
*Completed: 2026-11-10*

## Self-Check: PASSED

- Summary file exists at the required plan output path.
- Task commits `926b39e` and `e9170d1` are ancestors of the recorded plan head.
- The measured plan range contains exactly two task commits.

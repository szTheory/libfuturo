---
phase: 16-muhtari-api-8-linux-qualification
plan: "03"
subsystem: ci-and-documentation
tags: [github-actions, cmake, api8, linux, workflow-contract, support-guidance]
requires:
  - phase: 16-01
    provides: Current v0.12.0/API 8 identity and canonical source route
  - phase: 16-02
    provides: Relocated installed consumer and paired evidence validator
provides:
  - Dedicated unconditional Linux API 8 workflow with a structural mutation contract
  - Native support guidance scoped to the selected release, targets, fixture, and evidence status
affects: [16-04, CI-01, DOC-05]
actuals:
  tokens: 6891
  tasks: 2
  commits: 3
plan_head_before: 52cc0d0c3c4eab01c6718176a082c4d769f87cdc
plan_head_after: 87811d55cd96fac0d837eb0d28df30bbc7ae4a0f
tech-stack:
  added: []
  patterns:
    - Restricted ordered YAML parsing with explicit structural mutation controls
    - Keep native v0.12.0 and browser v0.11.1 documentation identities section-scoped
key-files:
  created:
    - .github/workflows/muhtari-api8-linux.yml
    - cmake/CheckMuhtariApi8Workflow.cmake
    - tests/muhtari-api8-workflow-contract.cmake
  modified:
    - CMakeLists.txt
    - scripts/check-muhtari-api8.sh
    - docs/muhtari-profile.md
    - cmake/ValidateMuhtariDocs.cmake
key-decisions:
  - The Linux workflow accepts only the unfiltered canonical API 8 command in one least-privilege Ubuntu 24.04 job.
  - Public guidance names the selected v0.12.0 native identity and keeps the v0.11.1 browser identity separate; it marks full route and hosted evidence pending.
requirements-completed: [DOC-05]
requirements-deferred: [CI-01]
coverage:
  - id: D1
    description: The required Linux workflow and structural controls enforce triggers, runner, timeout, read-only permissions, pinned checkout, credential handling, and one unmasked canonical command.
    requirement: CI-01
    verification:
      - kind: unit
        ref: "cmake -DPROJECT_ROOT=. -P tests/muhtari-api8-workflow-contract.cmake (positive baseline and 27 structural mutations)"
        status: pass
      - kind: integration
        ref: "./scripts/check-muhtari-api8.sh --focus contract (docs, native-route, and workflow contracts; 3/3)"
        status: pass
      - kind: integration
        ref: "Exact-source hosted Ubuntu 24.04 run (Plan 16-04)"
        status: unknown
    human_judgment: false
  - id: D2
    description: Native support guidance records the exact selected profile and boundaries while preserving separate browser claims.
    requirement: DOC-05
    verification:
      - kind: unit
        ref: "cmake -P cmake/CheckContract.cmake"
        status: pass
      - kind: integration
        ref: "./scripts/check-muhtari-api8.sh --focus contract (documentation and browser/native pin assertions; 3/3)"
        status: pass
    human_judgment: false
duration: 21min
completed: 2026-11-11
status: complete
---

# Phase 16 Plan 03: Linux Workflow Contract and Native Support Guidance

The dedicated Linux API 8 workflow is now structurally guarded, and native documentation identifies the exact v0.12.0 route without claiming unrun qualification.

## Performance

- **Duration:** 21 minutes
- **Started:** 2026-11-11T14:37:09Z
- **Completed:** 2026-11-11T14:58:02Z
- **Tasks:** 2/2
- **Files modified:** 7

## Accomplishments

- Added one Ubuntu 24.04 workflow for pull requests, `main` pushes, manual dispatch, and merge-queue `checks_requested`. It grants only `contents: read`, pins checkout, disables persisted credentials, and runs the full API 8 command without a focus filter or retry.
- Added a restricted YAML structure checker and a positive-baseline-first mutation suite. It rejects missing or filtered triggers, wrong runner/timeout/permissions, pin or credential drift, conditional/masked/focused commands, extra jobs or steps, and misleading comments or scalar tokens.
- Registered the contract in CTest, the API 8 required-test manifest, the canonical script inventory, and the `muhtari-api8-contract` focus group.
- Updated only the native API 8 profile section to identify Muhtari v0.12.0/source `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a`, the exact profile/configuration/generated fixture, Linux and separate macOS targets, canonical commands, and pending full-route evidence. The browser section remains on v0.11.1.

## Task Commits

1. **Task 1: Wire the dedicated Linux workflow through a mandatory structural contract** — `d8a4d3e` (`feat`)
2. **Task 1 review fixes: enforce workflow hierarchy and align contract checks** — `ef3ca59` (`fix`)
3. **Task 2: Align native support guidance and its executable contract** — `87811d5` (`docs`)

## Verification

- `cmake -DPROJECT_ROOT=. -P tests/muhtari-api8-workflow-contract.cmake` passed: valid baseline accepted and all 27 structural mutations rejected for their expected reasons.
- `cmake -P cmake/CheckContract.cmake` passed with the v0.12.0 native pin, fixture, target, command, pending-status, exclusion, and browser v0.11.1 assertions.
- `./scripts/check-muhtari-api8.sh --focus contract` passed 3/3 after the final parser change: documentation contract, native route contract, and workflow contract. The focused group is sampling; no source scenarios ran.
- `git diff --check` passed before the task commits.
- No hosted workflow was triggered. CI-01 remains pending for the exact-source hosted run in Plan 16-04; the local/emulated Linux evidence from earlier plans is not hosted qualification.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Corrected a stale documentation-contract CTest marker**
- **Found during:** Task 2 focused contract verification
- **Issue:** `muhtari_api8_contract` expected the old `local evidence limits` marker, while the documentation validator emits `recovery limits`.
- **Fix:** Aligned the CTest pass expression with the existing validator success marker.
- **Files modified:** `CMakeLists.txt`
- **Verification:** Final focused contract group passed 3/3.
- **Committed in:** `ef3ca59`

**Total deviations:** 1 auto-fixed bug. The correction was required for the planned focused check; no hosted or product qualification scope was added.

## Issues Encountered

- Tightening the workflow parser to bind keys to reviewed order exposed a missing-event diagnostic precedence issue. The checker now reports a missing expected field before a later section, and the final 27-mutation direct suite and focused CTest passed.

## User Setup Required

None. The existing repository/PR trigger path is available for Plan 16-04; no hosted action was performed here.

## Next Phase Readiness

Plan 16-04 can run the exact local source/installed acceptance and the hosted Linux workflow against the selected source. SNAP-24, QUAL-05, and CI-01 remain incomplete until their measured acceptance gates pass. No software release or broader support claim is made.

---
*Phase: 16-muhtari-api-8-linux-qualification*
*Plan: 03*
*Completed: 2026-11-11*

## Self-Check: PASSED

- Summary exists at the expected phase path.
- Task 1, its review fix, and Task 2 commits are ancestors of `plan_head_after`.
- The persisted plan ledger measured 3 commits from `plan_head_before` through `plan_head_after`.

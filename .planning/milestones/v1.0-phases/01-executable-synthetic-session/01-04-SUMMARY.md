---
phase: 01-executable-synthetic-session
plan: "04"
subsystem: documentation-and-ci
tags: [C17, CMake, CTest, GitHub-Actions, macOS-arm64]

requires:
  - phase: 01-executable-synthetic-session
    provides:
      - Experimental C SDK, synthetic profile, and public host
      - Exact-pin nesturbator lifecycle probe and seam documentation
      - Public-boundary suite and calibrated session-oracle negative control
provides:
  - Checkout-local developer instructions and evidence boundaries
  - Manual-only activation-gated macOS arm64 workflow using the canonical command
  - Local workflow contract checker and pending account-activation record
affects: [01-05, GitHub-Actions-activation]

actuals:
  tokens: 5899
  tasks: 2
  commits: 2
commits: 2
plan_head_before: 60367b5da3515d99c795899b0b8c776dde64b42a
plan_head_after: 6b8c3f2ad8a0cb04fec1fcf6f449ebac64bc3f4a

tech-stack:
  added: [GitHub Actions workflow, CMake script-mode workflow check]
  patterns:
    - Keep local and prepared hosted verification on the same canonical script
    - Check the narrow workflow contract without adding a YAML parser dependency

key-files:
  created:
    - README.md
    - docs/development.md
    - docs/ci-activation.md
    - .github/workflows/native.yml
    - cmake/CheckWorkflow.cmake
    - .planning/phases/01-executable-synthetic-session/01-USER-SETUP.md
  modified:
    - scripts/check.sh

key-decisions:
  - "Select the standard macos-15 arm64 runner and record actual image and toolchain identity on each run; provider image patches remain mutable."
  - "Pin official actions/checkout v7.0.1 to full commit 3d3c42e5aac5ba805825da76410c181273ba90b1 and disable credential persistence."
  - "Keep the workflow manual-only and guarded by LIBFUTURO_CI_ACTIVATED until actual account facts and separate authorization are available."
  - "Configure no cache or artifact upload; timing and account retention evidence are not available or needed for this phase."

patterns-established:
  - "A local CMake source check protects the selected workflow runner, permissions, trigger, action pin, activation guard, and canonical command."

requirements-completed: [SPEC-02, SDK-01, CONF-01]

coverage:
  - id: D1
    description: A host author can find the public C example and reproduce the selected source-tree build using the documented prerequisites and checkout-root command.
    requirement: SDK-01
    verification:
      - kind: integration
        ref: "./scripts/check.sh — CTest synthetic_tracer; the example compiles against the public include directory"
        status: pass
    human_judgment: false
  - id: D2
    description: Public documentation separates experimental source API, binary ABI, core behavior, persistent-media, and snapshot claims and names the later acceptance boundaries.
    requirement: SPEC-02
    verification:
      - kind: other
        ref: "README.md, docs/synthetic-profile.md, docs/nesturbator-seams.md, and docs/development.md reviewed against prior plan evidence and current phase scope"
        status: pass
    human_judgment: false
  - id: D3
    description: The full local route builds the source consumer, exercises the five named required CTests, detects the wrong-value oracle case, and keeps the real-core probe limited to create/destroy.
    requirement: CONF-01
    verification:
      - kind: integration
        ref: "./scripts/check.sh — synthetic_tracer, synthetic_session, oracle_negative_control, synthetic_boundaries, and nesturbator_probe; all five passed"
        status: pass
    human_judgment: false
  - id: D4
    description: The prepared single-job workflow uses the selected macOS arm64 runner, immutable read-only checkout, explicit activation gate, and the canonical local command; its local checker rejects a changed command.
    verification:
      - kind: other
        ref: "cmake -DWORKFLOW_FILE=.github/workflows/native.yml -P cmake/CheckWorkflow.cmake; pass for authored file and fail for temporary changed-command copy"
        status: pass
      - kind: integration
        ref: "./scripts/check.sh — workflow contract check ran before configure/build and the five required CTests passed"
        status: pass
    human_judgment: false
  - id: D5
    description: The authenticated GitHub login is szTheory; target repository existence/visibility, plan and billing state, run volume, spend cap, publication approval, and hosted execution remain unresolved and unclaimed.
    requirement: SPEC-02
    verification:
      - kind: other
        ref: "docs/ci-activation.md#account-and-cost-evidence and the authorized read-only account facts: login szTheory, metadata HTTP 404 inconclusive, no billing/Actions-usage tool"
        status: unknown
    human_judgment: true
    rationale: "Resolving the remaining facts requires access to the actual owner repository and billing settings, and publication/activation requires separate maintainer authorization. No hosted run was permitted or performed."

duration: 10 min
completed: 2026-10-31
status: complete
---

# Phase 01 Plan 04: Executable Synthetic Session Summary

**Checkout-local instructions and a locally checked, activation-gated macOS arm64 workflow use the same required test route; account-bound activation remains pending.**

## Performance

- **Duration:** 10 min
- **Started:** 2026-10-31T23:08:39Z
- **Completed:** 2026-10-31T23:18:17Z
- **Tasks:** 2
- **Files modified:** 7, including the plan's required user-setup record

## Accomplishments

- Added a public README and developer guide with the checkout-root command, prerequisites, build outputs, actual local toolchain identity, five required CTests, and the distinction between the synthetic session and bounded nesturbator create/destroy probe.
- Prepared one manual-dispatch `macos-15` arm64 job with a 20-minute timeout, same-workflow/same-ref cancellation, `contents: read`, `persist-credentials: false`, an exact checkout action SHA, and the `LIBFUTURO_CI_ACTIVATED == 'true'` job guard.
- Added `CheckWorkflow.cmake` to protect the selected runner and canonical route before local configure/build; extended `scripts/check.sh` to print hosted image metadata when available and local Clang/CMake/CTest/SDK identity.
- Recorded the connected GitHub login and inconclusive repository lookup while leaving all unavailable billing, visibility, usage, volume, spend-cap, and authorization facts pending.

## Verification

- The full final `./scripts/check.sh` route passed. It checked the authored workflow, configured and built locally, and passed `synthetic_tracer`, `synthetic_session`, `oracle_negative_control`, `synthetic_boundaries`, and `nesturbator_probe`; no sanitizer diagnostics were reported.
- The workflow checker passed for `.github/workflows/native.yml`. A temporary copy with only `./scripts/check.sh` changed to a different command failed with exit 1 and the expected canonical-command diagnostic; the temporary file was removed.
- Local evidence is macOS 26.6.2 arm64, Apple Clang 21.0.0 (`clang-2100.1.1.101`), CMake/CTest 4.4.3, and macOS SDK 26.5. `ImageOS` and `ImageVersion` were not provided for the local run. No hosted image, hosted test, or GitHub-side YAML validation was observed.
- The public `actions/checkout` v7.0.1 tag resolved read-only to `3d3c42e5aac5ba805825da76410c181273ba90b1`. Current official workflow syntax, contexts, runner, billing, and action documentation were consulted; links are kept in `docs/ci-activation.md`.

## Task Commits

1. **Task 1:** `ba994e9` — `docs(01-04): document local consumer and activation gate`
2. **Task 2:** `6b8c3f2` — `chore(01-04): prepare gated macos arm64 workflow`

## Files Created/Modified

- `README.md` — public entry point to the experimental consumer and evidence limits.
- `docs/development.md` — reproducible local source build, test meanings, and profile boundaries.
- `docs/ci-activation.md` — workflow design, official references, verified action pin, account facts, and activation stop.
- `.github/workflows/native.yml` — manual-only, guarded standard macOS arm64 job.
- `cmake/CheckWorkflow.cmake` — narrow local workflow invariant check and canonical command enforcement.
- `scripts/check.sh` — image/toolchain identity logging and early workflow-contract validation.
- `.planning/phases/01-executable-synthetic-session/01-USER-SETUP.md` — required incomplete record of the unavailable account facts and future approval boundary.

## Decisions Made

- Kept the workflow manual-dispatch only. The remote variable's current value is unknown; this plan did not set it or inspect repository settings.
- Used the standard `macos-15` arm64 runner label, while documenting that provider-managed image/compiler patches can change and must be recorded per hosted run.
- Used a full verified action commit and disabled persisted checkout credentials. The job has read-only contents permission and no secrets, cache, artifact upload, or additional shell recipe.
- Treated the HTTP 404 for `szTheory/libfuturo` as inconclusive. The connected login is known, but repository existence/access, visibility, owner plan, included usage, billing/overage/payment state, expected volume, measured hosted minutes, and spend cap remain pending.
- Public standard-runner compute may be free under current published policy only if the destination is public; no account-specific forecast or paid execution is supported by the available evidence.

## Deviations from Plan

None. The incomplete user-setup record was generated because the plan declares a `user_setup` block; it preserves the same pending facts documented in `docs/ci-activation.md`.

## Issues Encountered

None. Task commits used the authorized repository-local escalation path and normal Git hooks. The pre-existing `.planning/config.json` edit and untracked `.planning/state.json` were preserved and not staged.

## User Setup Required

GitHub account and billing review, repository owner/visibility confirmation, a bounded cost estimate and spend cap, and separate approval for repository publication and hosted workflow activation remain pending. See [01-USER-SETUP.md](./01-USER-SETUP.md) and [docs/ci-activation.md](../../../docs/ci-activation.md). The workflow was not uploaded, the activation variable was not set, and no hosted CI was dispatched.

## Next Phase Readiness

Plan 01-05 has the locally reviewable code/CI package and the specific missing account facts. Keep its publication/activation decision stopped until the actual account details and required separate authorization are available. Local synthetic and create/destroy probe results do not complete the phase's hosted or later real-core acceptance.

---
*Phase: 01-executable-synthetic-session*
*Completed: 2026-10-31*

## Self-Check: PASSED

The summary and required user-setup record exist, task commits `ba994e9` and
`6b8c3f2` are ancestors of the current branch, the plan ledger measures two
task commits from `60367b5da3515d99c795899b0b8c776dde64b42a` through
`6b8c3f2ad8a0cb04fec1fcf6f449ebac64bc3f4a`, and coverage classification
reported five entries with no schema errors. Hosted/account-dependent coverage
remains unknown and routed for human judgment.

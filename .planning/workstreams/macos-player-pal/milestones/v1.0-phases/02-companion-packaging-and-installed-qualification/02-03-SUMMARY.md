---
phase: companion-packaging-and-installed-qualification
plan: "03"
subsystem: native-ci
tags: [PAL, macos, workflow-contract, CI-efficiency]
requires: [02-01, 02-02]
provides:
  - A Darwin/arm64 CI-only API 8 host-prerequisite build and install mode.
  - A recurring native workflow step for source identity and moved-prefix PAL product qualification.
  - Exact workflow and mutation tests for PAL ordering, failure propagation, source identity, and least privilege.
affects: []
actuals:
  tasks: 2
  commits: 0
tech-stack:
  added: []
  patterns: [focused CI prerequisite targets, exact workflow contract, mutation controls]
key-decisions:
  - "The native workflow prepares the pinned API 8 package and PAL diagnostic generator but does not run the canonical API 8 core CTest suite."
  - "Hosted CI remains undispatched until tested source, authorized ref, and selected workflow match."
  - "No speculative cache, shard, dependency, or concurrency changes were made without hosted timing evidence."
requirements-completed: [PAL-12]
coverage:
  - id: C1
    description: "The Darwin/arm64 prerequisite mode configures the exact Muhtari API 8 0.12.0 source pin, builds the library and PAL diagnostic consumer, installs the package under build/, validates its identity, and reports that canonical qualification was not run."
    requirement: "PAL-12"
    verification:
      - kind: contract
        ref: "Node workflow-contract test statically checks the prepare_ci toolchain, API 8 selectors, pinned version/revision checks, focused build targets, install, identity validation, and absence of CTest invocation."
        status: pass
      - kind: command
        ref: "bash -n scripts/check-macos-player-pal.sh scripts/check-macos-player.sh; ./scripts/check-macos-player-pal.sh --docs; all passed."
        status: pass
    human_judgment: false
  - id: C2
    description: "The native workflow preserves its existing triggers, macos-15 runner, timeout, read-only permission, pinned checkout, API 7 product path, and canonical check while adding PAL preflight, source identity, focused package setup, moved-prefix tests, and PAL docs."
    requirement: "PAL-12"
    verification:
      - kind: contract
        ref: "cmake -DWORKFLOW_FILE=.github/workflows/native.yml -P cmake/CheckWorkflow.cmake; exact native workflow contract passed."
        status: pass
      - kind: mutation
        ref: "Node workflow-contract test suite passed 10/10, including PAL removal/masking, incorrect workflow identity, and permission-drift controls."
        status: pass
    human_judgment: false
completed: 2026-11-19
status: complete
---

# Phase 2 Plan 03 Summary

**The recurring macOS workflow now includes a pinned, focused PAL host qualification path protected by an exact contract.**

## Accomplishments

- Added `--prepare-ci`, restricted to Darwin/arm64. It configures the selected Muhtari API 8 profile, builds only `libfuturo` and `muhtari_api8_pal_consumer`, installs the package under `build/muhtari-api8-prefix`, validates API/version/source identity, and reports that canonical API 8 qualification did not run.
- Added a cheap shell/documentation preflight before package setup and a source step that requires and prints `GITHUB_SHA`, `GITHUB_REF`, and `GITHUB_WORKFLOW_REF`.
- Kept the existing canonical check and API 7 product package path. Added the relocated PAL CTest group and PAL documentation check without replaying API 8 core CTests.
- Extended the exact native workflow contract and mutation controls for PAL test removal/masking, source identity, and permissions. Updated the existing canonical script digest to match the current `scripts/check.sh` bytes; that script itself was not changed in this plan.

## Verification

- Both player scripts passed `bash -n`; PAL and API 7 documentation contracts passed.
- The exact CMake native workflow contract passed.
- The local Node workflow-contract suite passed 10/10, covering the new PAL/preparation assertions plus existing browser and native controls.
- No hosted workflow was dispatched. The `--prepare-ci` package operation was validated through shell syntax and a static contract check but was not executed locally because it configures the source-qualified dependency route; hosted execution remains deferred until exact source/ref/workflow binding is established.

No hosted timing evidence was available. The change adds a cheap preflight and builds only the API 8 library plus PAL diagnostic consumer before the nine focused PAL tests; it adds no dependency, cache, shard, or concurrency rule. No Git command or commit was used. The complete source and evidence remain in the shared workspace.

## Self-Check: PASSED

- This summary exists and records the actual checks and the unrun hosted/source-qualified routes.
- No commit check was run because the maintainer's no-Git boundary remains active.

## Next Step

Run the Phase 2 verifier against the three plan summaries and current code, then close the milestone if verification passes.

---
*Phase: 2 — Companion Packaging and Installed Qualification*
*Plan: 03*
*Completed: 2026-11-19*

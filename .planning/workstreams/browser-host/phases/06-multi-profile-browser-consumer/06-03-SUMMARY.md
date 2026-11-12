---
phase: 06-multi-profile-browser-consumer
plan: "03"
subsystem: browser-host
tags: [PAL, NTSC, Wasm, Chrome, TDD, IndexedDB]

# Dependency graph
requires:
  - phase: 06-01
    provides: Relocated web package identity and public profile query contracts
  - phase: 06-02
    provides: PAL-aware browser host, output limits, no-storage guard, and NTSC host regressions
provides:
  - Focused installed-consumer PAL/NTSC browser evidence and strict report mutation controls
  - Current-core fixture metadata aligned with the selected Muhtari release
  - NTSC persistence/lifecycle evidence and saved-acknowledgment continuity across Pause
  - Current-source route reports, root causes, and the exact Phase 7 verification boundary
affects: [browser-host phase 06 verifier, browser-host phase 7]

actuals:
  tasks: 2
  commits: 17
plan_head_before: 7152cbd9cd988378dc048b71e2ba0fa18f628507
plan_head_after: 35f67175d564b41317d8e5a32c5e24ebd0376396

# Tech tracking
tech-stack:
  added: []
  patterns:
    - Exact ordered profile/configuration pairs are validated separately from the selected profile.
    - Licensed battery fixture provenance remains independent from the current released core revision.
    - Async save completion is bound to the selected store and identity, not the pause-sensitive frame generation.

key-files:
  created:
    - .planning/workstreams/browser-host/phases/06-multi-profile-browser-consumer/evidence/06-focused-checks.md
    - .planning/workstreams/browser-host/phases/06-multi-profile-browser-consumer/evidence/06-03-tdd-red/task1-profile-mutations-red.tap
    - .planning/workstreams/browser-host/phases/06-multi-profile-browser-consumer/evidence/06-03-tdd-red/task1-fixture-provenance-red.tap
  modified:
    - tests/browser/cdp.mjs
    - tests/browser/qualification.mjs
    - tests/browser/qualification-fixtures.mjs
    - tests/browser/qualification.test.mjs
    - tests/web-consumer/consumer-host.js
    - tests/browser/battery-save-contract.test.mjs
    - .planning/workstreams/browser-host/phases/06-multi-profile-browser-consumer/06-VALIDATION.md
    - .planning/workstreams/browser-host/STATE.md

key-decisions:
  - "Keep the licensed fixture's source commit, digest, and manifest provenance independent of the released core source revision."
  - "Bind save completion to the current store and profile/content identity so pause does not discard a committed acknowledgment and profile changes still reject stale completion."
  - "Focused helper runs are diagnostic worktree snapshots; keep hosted CI, the final canonical route, and old-build compatibility journey separate."

requirements-completed: [BUILD-04, HOST-06, HOST-07, HOST-08]
coverage:
  - id: D1
    description: "Strict profile-set, selected-profile, PAL output, and privacy mutation controls reject drift."
    requirement: BUILD-04
    verification:
      - kind: unit
        ref: "06-focused-checks.md — final 303-test contract group, 303 passed"
        status: pass
      - kind: integration
        ref: "build/browser-host-worktree/host-tracer-20261112T050419Z-20768/browser-report.json"
        status: pass
    human_judgment: false
  - id: D2
    description: "The relocated browser consumer produces actual NTSC/PAL identity and PAL raster, cadence, PCM, input, and no-storage evidence in pinned Chrome."
    requirement: HOST-07
    verification:
      - kind: integration
        ref: "build/browser-host-worktree/host-tracer-20261112T050419Z-20768/browser-report.json"
        status: pass
    human_judgment: false
  - id: D3
    description: "Existing NTSC lifecycle and save scenarios pass against the final host source."
    requirement: HOST-08
    verification:
      - kind: integration
        ref: "build/browser-host-worktree/host-lifecycle-20261112T052945Z-48444/browser-report.json"
        status: pass
      - kind: integration
        ref: "build/browser-host-worktree/host-saves-20261112T052651Z-31776/browser-report.json"
        status: pass
    human_judgment: false

# Metrics
duration: 141min
completed: 2026-11-12
status: complete
---

# Phase 6 Plan 06-03: Installed PAL Browser Evidence Summary

**The installed-consumer PAL/NTSC route and the final-source NTSC persistence and lifecycle routes now pass. Phase 6 focused evidence is complete; Phase 7 still owns the one final unfiltered route and old-build compatibility journey.**

## Accomplishments

- Added the actual relocated-consumer PAL/NTSC probe, exact ordered profile-pair validation, strict evidence mutation controls, and the corrected Muhtari v0.12.0 fixture expectation while retaining the battery fixture's independent source, digest, manifest, size, and license provenance.
- Diagnosed and fixed the browser identity gate, including the missing runtime profile-string export and mismatched browser profile metadata. Pinned Chrome now produces positive and deliberate mismatch identity evidence.
- Corrected a real save-completion bug: Pause increments the host's frame/session generation, which used to discard a later acknowledgment even after IndexedDB commit and fresh readback. Completion now follows the exact store and identity that initiated the write, preserving Pause behavior while rejecting stale profile/content completions.
- Added a failing-then-passing regression for a successful save that completes across Pause. The existing stale NTSC completion versus new PAL state regression also passes.
- The valid file-load helper waits for read settlement before testing Start; the Start visibility/enabled/in-viewport checks remain in place. An additional focused `host-content` route confirms the actual restored content path.

## Task commits

The 17 commits from `5143c08` through `35f6717` are listed in the evidence and Git history. They cover mutation controls and PAL tracing, fixture metadata correction, identity diagnostics/fixes, guarded tracer interactions and audio evidence, save transaction diagnosis, and the final save-acknowledgment fix.

## Check Results

- Final focused Node group: **303 passed, 0 failed**, 13.42 seconds.
- Pinned Chrome `host-tracer`: pass for actual NTSC→PAL→NTSC, full 320×292 pixels, PAL timing and PCM, input, disabled save UI, attribution and zero PAL media/storage operations.
- Pinned Chrome `host-lifecycle`: pass on the final host source.
- Pinned Chrome `host-saves`: pass on the final host source, including transaction completion, exact readback, restore before advancement, continuation, stale-writer, rollback, refusal, deletion and privacy controls.
- Additional pinned Chrome `host-content`: pass on the final host source.
- Relocated Emscripten package and downstream C consumer build/link checks pass in the focused runs.
- No maintainer UAT is needed for these agent-verifiable checks.

See [focused checks](evidence/06-focused-checks.md) for route paths, worktree snapshot identities, report details, source boundaries, earlier failed attempts, and exact remaining scope.

## Remaining boundaries

- Hosted CI remains pending because this checkout has no authorized exact tested-source/ref/workflow mapping. No hosted job was dispatched, and local Docker evidence is not a hosted result.
- Phase 7 still owns the final unfiltered canonical run, old-build v0.11.1 save refusal and preservation journey, and aligned browser guidance. These checks were not run early.
- Browser qualification remains the pinned Chrome Linux/amd64 row and orderly same-origin lifecycle; it does not establish power-loss recovery, eviction resistance, private-mode retention, another browser or hardware behavior.

## Next phase readiness

Phase 6 implementation checks and installed-browser seams pass. The phase verifier should confirm requirement coverage from the phase's acceptance criteria and focused evidence, then the autonomous workflow should enter Phase 7. No user action or UAT is required for this transition.

## Self-Check: PASSED

The summary's structured coverage matches the passed Phase 6 verification. All route reports referenced above exist and report `browser-pass`; the report identities and final-source boundaries are recorded in [focused checks](evidence/06-focused-checks.md). The 17 task commits are present from `5143c08` through `35f6717`.

---
*Phase: 06-multi-profile-browser-consumer*
*Completed: 2026-11-12*

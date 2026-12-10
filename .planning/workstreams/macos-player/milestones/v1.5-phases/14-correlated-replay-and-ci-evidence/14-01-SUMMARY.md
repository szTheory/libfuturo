---
phase: 14-correlated-replay-and-ci-evidence
plan: "01"
subsystem: testing
tags: [macos, nes, replay, timing, png, privacy, python, cmake]

requires:
  - phase: 13-deterministic-nes-replay
    provides: Generated NROM scenario and independent relocated-consumer and installed-player oracles
provides:
  - Versioned replay report with monotonic guest and host callback events
  - Three correlated core-output and app-rendered PNG pairs
  - Bounded, private, metadata-free capture validation and regression tests
affects: [14-02-ci-failure-evidence, 15-local-player-diagnostics]

actuals:
  tokens: 27562
  tasks: 2
  commits: 742
commits: 742
plan_head_before: e71c427fbd9229f08237292156d823404fe4f139
plan_head_after: b56db782e2e1f2d8603a68c8a84fc1ef804d511a

tech-stack:
  added: []
  patterns:
    - Test-only monotonic session observer with separate guest and callback identities
    - Bounded 1x logical-point PNG capture for replay evidence
    - Independent consumer and installed-player fixture oracles

key-files:
  created:
    - .planning/workstreams/macos-player/phases/14-correlated-replay-and-ci-evidence/14-01-SUMMARY.md
  modified:
    - tests/installed-macos-host/LFHostSessionTesting.h
    - src/macos-host/LFHostSession.m
    - src/macos-host/LFHostApplication.m
    - tests/installed-macos-host/replay_evidence.py
    - scripts/check-macos-player.sh
    - tests/installed-macos-host/test_replay_evidence.py
    - tests/installed-macos-host/test_replay_app_context.py
    - docs/native-macos-host.md
    - .planning/workstreams/macos-player/phases/14-correlated-replay-and-ci-evidence/14-01-PLAN.md
    - .planning/workstreams/macos-player/phases/14-correlated-replay-and-ci-evidence/14-VALIDATION.md

key-decisions:
  - Keep the existing first-frame production oracle at native backing scale; use the bounded 1x raster only for replay PNG evidence.
  - Keep core and app images diagnostic; the relocated consumer and installed player must each pass their own generated-fixture checks.
  - Associate a pre-advance input receipt with the first positive guest advance identity; reject zero guest identities.
  - Keep CI-01 open until Plan 14-02 implements failure-artifact retention.

patterns-established:
  - Capture source is the app-owned host layer; no WindowServer or display capture is used.
  - Replay PNGs are metadata-free, private, reopen-checked, and capped at 1,024 pixels per dimension before allocation.

requirements-completed: [TIME-01, FRAME-01]

coverage:
  - id: D1
    description: Replay events correlate input, guest advancement, audio, invalidation, rendering, and callback identities.
    requirement: TIME-01
    verification:
      - kind: unit
        ref: tests/installed-macos-host/test_replay_evidence.py
        status: pass
      - kind: integration
        ref: canonical --replay plus replay_evidence.py verify --expect-app-checkpoints 3
        status: pass
    human_judgment: false
  - id: D2
    description: Three core-output and app-rendered PNG pairs are bounded and linked to their report events.
    requirement: FRAME-01
    verification:
      - kind: unit
        ref: tests/installed-macos-host/test_replay_evidence.py
        status: pass
      - kind: integration
        ref: canonical --replay plus replay_evidence.py verify --expect-app-checkpoints 3
        status: pass
    human_judgment: false
  - id: D3
    description: Capture-context, schema, privacy, size, and PNG integrity failures are rejected.
    requirement: FRAME-01
    verification:
      - kind: unit
        ref: tests/installed-macos-host/test_replay_evidence.py and test_replay_app_context.py
        status: pass
    human_judgment: false

duration: not-measured
completed: 2026-12-08
status: complete
---

# Phase 14 Plan 01: Correlated Replay and CI Evidence Summary

**Installed NES replay now produces bounded, correlated event and frame evidence while preserving independent correctness checks.**

## Performance

- **Duration:** Not measured; execution resumed from a long-running shared-tree session.
- **Started:** Not recorded.
- **Completed:** 2026-12-08
- **Tasks:** 2
- **Files modified:** 10 plan and validation files, excluding this summary and state receipts.

## Accomplishments

- Added report schema v2 with monotonic event timing, distinct guest and host callback identities, and three timestamped core/app PNG pairs.
- Added fail-closed validation for event order, frame links, PNG integrity, privacy fields, file permissions, and evidence limits. The contract suite now passes 42 tests.
- Preserved both independent generated-fixture oracles. The final canonical replay and schema verifier pass, including the selected advances 8, 16, and 24.
- Updated the plan's temporary report command to create a task-specific directory under `${TMPDIR:-/tmp}` and remove that whole directory in its trap; the verification scratch containing six PNGs was removed after the successful run.

## Task Commits

1. **Task 2 RED:** `49c6a83` — `test(14-01): reject boolean guest frame sequence`
2. **Task 1:** `cf273ee` — `feat(14-01): capture correlated NES replay evidence`
3. **Task 2 GREEN:** `b56db78` — `test(14-01): enforce correlated replay evidence contract`

The persisted shared-tree plan ledger reports 742 commits since `plan_head_before`; three are the Plan 14-01 task commits above. The ledger predates substantial unrelated sequential work, so it was preserved without rewriting its baseline.

## Files Created/Modified

- `LFHostSessionTesting.h` and `LFHostSession.m` — test-only timing and callback observation seams.
- `LFHostApplication.m` — app-render capture, independent first-frame oracle, and checkpoint evidence.
- `replay_evidence.py` — report contract, bounds, privacy checks, and publication.
- `check-macos-player.sh` — canonical report aggregation and verification.
- `test_replay_evidence.py` and `test_replay_app_context.py` — report and context regression coverage.
- `native-macos-host.md` — report schema, limits, capture boundaries, and software-only evidence scope.
- `14-01-PLAN.md` and `14-VALIDATION.md` — task-specific temporary report directory and cleanup trap.

## Decisions Made

- Keep the existing first-frame production-view oracle at native backing scale and its 4,096-pixel cap. Use a bounded 1x logical-point raster only for selected replay evidence PNGs, with the existing 1,024-pixel cap checked before allocation.
- Keep images diagnostic. Replay success still requires the relocated public consumer and installed-player checkpoint observations to independently match the generated fixture.
- Record the pre-first-advance input receipt with guest identity 1 so every non-null guest identity is positive and the report remains valid.
- Leave CI-01 pending: this plan provides the report foundation; Plan 14-02 still needs to implement and verify failure-artifact retention.

## Deviations from Plan

None. During verification, the implementation was narrowed to preserve the existing native-scale first-frame oracle, and two event/frame bookkeeping defects were corrected within the planned evidence contract.

## Issues Encountered

- Applying the 1x raster to the first-frame production oracle changed the RGB comparison. The oracle now uses its original native backing scale; only the selected replay PNG captures use the bounded raster.
- The checkpoint count guard treated the combined core/app frame array as one entry per checkpoint. It now expects two entries per completed checkpoint.
- The first captured `input-received` event occurred before guest advance 1 and was recorded with ID 0, which the schema correctly rejects. The observer now assigns that event the first positive guest identity.
- One focused playback invocation used a stale app binary after the raster scope change. The rebuilt focused playback passed, and the later canonical replay plus schema verification passed. No further app tests were run after the final canonical pass.

## Verification

- `python3 -B tests/installed-macos-host/test_replay_evidence.py` — **PASS**, 42 tests.
- `python3 -B tests/installed-macos-host/test_replay_app_context.py ...` — **PASS**, including malformed and unsafe capture-context refusals.
- `./scripts/check-macos-player.sh --docs` — **PASS**.
- `cmake --build build/macos-player-nes --target host_input_session --parallel 2` — **PASS**.
- `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 ./scripts/check-macos-player.sh --tests '^host_nes_input$'` — **PASS**.
- `cmake --build build/macos-player-nes --target installed_macos_host --parallel 2` — **PASS** after the final event-identity fix.
- Focused `native_nes_playback` — **PASS** after rebuilding the corrected native-scale first-frame oracle.
- Canonical generated replay and `replay_evidence.py verify --expect-app-checkpoints 3` — **PASS**, with all three core/app frame pairs and both independent fixture oracles.
- The plan's exact verification shell body passed syntax validation; its task-specific temporary directory was removed after verification.

## User Setup Required

None.

## Next Plan Readiness

TIME-01 and FRAME-01 are complete. Plan 14-02 remains responsible for retaining compact, redacted replay evidence when CI replay fails; CI-01 remains pending until that work passes.

---
*Plan: 14-01*
*Completed: 2026-12-08*

## Self-Check: PASSED

The summary file exists, and commits `49c6a83`, `cf273ee`, and `b56db78` are ancestors of the current HEAD.

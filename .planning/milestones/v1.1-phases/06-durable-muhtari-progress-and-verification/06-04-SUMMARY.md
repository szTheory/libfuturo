---
phase: 06-durable-muhtari-progress-and-verification
plan: 04
subsystem: api, testing
tags: [c17, configuration-aware-api, synthetic, nesturbator, muhtari]

# Dependency graph
requires:
  - phase: 06-durable-muhtari-progress-and-verification
    provides:
      - Configuration-aware profile and capability discovery signatures
      - Relocated installed-consumer route with Muhtari save support
provides:
  - Explicit NULL/default discovery selection across remaining examples and source consumers
  - Config-aware query compatibility for synthetic, Nesturbator, and optional Muhtari-disabled consumers
affects: [SAVE-05, AUTO-04, phase-06-canonical-verification]

# Actuals (#2632)
actuals:
  tokens: 3115
  tasks: 2
  commits: 2
commits: 2
plan_head_before: 290f6d90ca00d59d58273bd58a167e4a7461e4a0
plan_head_after: 305e6b2fa2c60f8bc66fd9a1e8d88bf587235e52

# Tech tracking
tech-stack:
  added: []
  patterns:
    - Default-path profile and capability calls explicitly pass NULL to retain the selected configuration.

key-files:
  created:
    - .planning/phases/06-durable-muhtari-progress-and-verification/deferred-items.md
  modified:
    - examples/synthetic/main.c
    - examples/muhtari/main.c
    - tests/synthetic_session.c
    - tests/conformance.c
    - tests/nesturbator_load_corpus.c
    - tests/synthetic_boundaries.c
    - tests/nesturbator_session.c
    - tests/installed-consumer/muhtari_disabled.c

key-decisions:
  - "Pass NULL at every remaining default-path discovery call so config-aware queries retain each consumer's previous selection and assertions."

requirements-completed: [SAVE-05]
coverage:
  - id: D1
    description: Synthetic and Muhtari examples plus source conformance, session, boundary, and Nesturbator consumers explicitly select the unchanged default configuration and preserve their existing expectations.
    requirement: SAVE-05
    verification:
      - kind: integration
        ref: "cmake --build build/check --target synthetic_host muhtari_host synthetic_session synthetic_boundaries nesturbator_session nesturbator_load_corpus conformance_positive --parallel 2"
        status: pass
      - kind: integration
        ref: "ctest --test-dir build/check --output-on-failure -R '^(synthetic_tracer|synthetic_session|synthetic_boundaries|muhtari_example|nesturbator_session|nesturbator_load_positives|conformance)$' --no-tests=error"
        status: pass
    human_judgment: false
  - id: D2
    description: The installed Muhtari-disabled consumer retains unknown-profile and unsupported-capability behavior with explicit NULL selection; the installed Nesturbator load consumer migrated in 06-01 remains unchanged.
    requirement: SAVE-05
    verification:
      - kind: integration
        ref: "ctest --test-dir build/check/muhtari-package-modes-c20553517551/consumer-build --output-on-failure -R '^muhtari_disabled_consumer$' --no-tests=error"
        status: pass
      - kind: e2e
        ref: "06-01-SUMMARY.md verification: sh tests/installed-consumer/relocate-consumer.sh --muhtari-save-restart"
        status: pass
    human_judgment: false

# Metrics
duration: 8min
completed: 2026-11-02
status: complete
---

# Phase 06 Plan 04: Default Discovery Caller Migration Summary

**Existing synthetic, Nesturbator, and Muhtari callers now pass NULL through configuration-aware discovery while retaining their prior default selections.**

## Performance

- **Duration:** 8 minutes
- **Started:** 2026-11-02T22:38:01Z
- **Completed:** 2026-11-02T22:45:22Z
- **Tasks:** 2
- **Files modified or added:** 9

## Accomplishments

- Migrated all remaining listed `lf_get_profile` and `lf_get_capability` calls to pass `NULL`, including synthetic invalid-record and unknown-capability cases.
- Preserved the existing profile IDs, capability values, expected outputs, optional-core guards, and assertions.
- Preserved the already committed `tests/installed-consumer/nesturbator_load.c` migration from Plan 06-01 without duplicate edits.
- Recorded an out-of-scope package-mode test-harness failure in `deferred-items.md` and `.planning/WINDOWS.md`.

## Task Commits

Each task was committed atomically:

1. **Task 1: Preserve defaults in examples and core conformance consumers** - `5793a29` (fix)
2. **Task 2: Preserve defaults across Nesturbator and optional installed consumers** - `305e6b2` (fix)

## Files Created/Modified

- `examples/synthetic/main.c`, `examples/muhtari/main.c` - Pass explicit default selectors for profile and capability queries.
- `tests/synthetic_session.c`, `tests/conformance.c`, `tests/synthetic_boundaries.c` - Preserve synthetic/conformance expectations using the new signatures.
- `tests/nesturbator_session.c`, `tests/nesturbator_load_corpus.c`, `tests/installed-consumer/muhtari_disabled.c` - Preserve Nesturbator and optional Muhtari consumer defaults.
- `deferred-items.md` - Records the unrelated package-mode source-copy failure discovered during canonical verification.

## Decisions Made

Kept all legacy consumers on the NULL-selected default. The plan's remaining API migration did not change profile choice or expected values. Plan 06-03 depends on 06-04, so the current state position remains Plan 3 of 4, which is now runnable.

## Deviations from Plan

No implementation deviations. The installed Nesturbator load consumer was already migrated in Plan 06-01 and was left unchanged.

## Issues Encountered

The canonical `./scripts/check.sh` run configured and built the changed targets, then passed 27 of 28 CTests. `muhtari_package_modes` failed when it configured the enabled relocated consumer because its temporary source-copy list omits tracked `muhtari_save.c` and `muhtari_save_oracle.h`, which the copied installed-consumer CMake file now requires. Its default-off downstream consumer configured, built, and passed before that later failure. The issue predates this plan and lies outside its caller-migration files; it is recorded in `deferred-items.md` and the broken-windows ledger. The canonical script stopped before its remaining relocation and result-aggregation stages.

The GSD `state.update-progress` handler also returned `updated: false` because milestone phase scope resolved as `unscoped`; it deliberately withheld the visible percentage update. STATE frontmatter now records 6/7 plans, its current pointer remains Plan 3 of 4 (the next incomplete plan), and the roadmap row records 3/4. The body progress line remains 71% until GSD can resolve the milestone phase scope.

### Same-phase resolution

The package-mode omission was fixed after this plan by adding `muhtari_save.c` and `muhtari_save_oracle.h` to the source-copy list in `cmake/ExpectMuhtariPackage.cmake`. The focused `muhtari_package_modes` CTest passes with that fix. The full canonical check will be rerun after Plan 06-03 integrates its required-result gates.

## Verification

- The changed source/example targets built successfully with CMake.
- The focused CTest set passed 7/7: synthetic tracer/session/boundaries, Muhtari example, Nesturbator session/load positives, and conformance.
- The installed Muhtari-disabled consumer passed its focused CTest.
- After the package-mode source-copy fix, `ctest --test-dir build/check --output-on-failure -R '^muhtari_package_modes$' --no-tests=error` passed 1/1.
- `git diff --check` passed before the task commits.
- The full canonical check did **not** pass: one unrelated `muhtari_package_modes` test failed for the source-copy omission above; no claim is made that the remaining script stages ran.
- The relocated installed Nesturbator load consumer was verified in Plan 06-01 after its migration and was not changed here.

## User Setup Required

None.

## Next Phase Readiness

Caller migration is complete, and Plan 06-03 is now runnable. The package-mode staging defect is fixed and its focused CTest passes; the full canonical check remains to be rerun after Plan 06-03. No user-run test or external action is needed.

## Self-Check: PASSED

The summary and deferred item exist. Task commits `5793a29` and `305e6b2` are ancestors of `HEAD`.

---
*Phase: 06-durable-muhtari-progress-and-verification*
*Completed: 2026-11-02*

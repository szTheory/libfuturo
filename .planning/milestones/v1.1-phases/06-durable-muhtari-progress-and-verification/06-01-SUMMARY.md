---
phase: 06-durable-muhtari-progress-and-verification
plan: 01
subsystem: api, testing
tags: [c17, muhtari, battery-media, installed-consumer, save-restart]

# Dependency graph
requires:
  - phase: 05-installed-muhtari-session
    provides:
      - Pinned Muhtari installed package and relocated consumer path
provides:
  - Configuration-aware Muhtari profile and capability discovery with unchanged NULL/default behavior
  - Caller-owned copy/import for the validated 34,816-byte diagnostic battery span
  - Relocated installed writer and fresh-process restorer proving 1/1 to 2/2 progress
affects: [06-02, 06-03, 06-04, muhtari-save-verification]

# Actuals (#2632)
actuals:
  tokens: 13910
  tasks: 2
  commits: 2
commits: 2
plan_head_before: e5f639ef28e866be242a1267faaed5d2f9fb3d77
plan_head_after: 6aa05fdd42e5170ade51c7a7cc375dbc8ed0ca05

# Tech tracking
tech-stack:
  added: []
  patterns:
    - Configuration selection is shared by Muhtari discovery and loading
    - Battery spans are validated before copying or importing and remain caller-owned
    - Installed save evidence compares the complete span against literal expectations

key-files:
  created:
    - tests/installed-consumer/muhtari_save.c
    - tests/installed-consumer/muhtari_save_oracle.h
  modified:
    - include/libfuturo/libfuturo.h
    - src/libfuturo_internal.h
    - src/muhtari_adapter.c
    - src/synthetic.c
    - tests/installed-consumer/muhtari_session.c
    - tests/installed-consumer/CMakeLists.txt
    - tests/installed-consumer/nesturbator_load.c
    - tests/installed-consumer/relocate-consumer.sh

key-decisions:
  - "Keep one Muhtari profile; NULL and the named joystick selector preserve Phase 5 defaults, while the battery diagnostic exposes only port-0 joystick input."
  - "Expose the diagnostic's layout-v1 aggregate as muhtari-battery-v1 after validating topology and exact 34,816-byte extent."
  - "Use a separate relocated writer/restorer journey with full-span expectations and ordinary process relaunch."

requirements-completed: []
coverage:
  - id: D1
    description: Muhtari discovery distinguishes default and battery diagnostic configurations and rejects unknown selectors.
    requirement: SAVE-05
    verification:
      - kind: integration
        ref: "cmake --build build/check --target muhtari_session && ctest --test-dir build/check --output-on-failure -R '^muhtari_session$' --no-tests=error"
        status: pass
    human_judgment: false
  - id: D2
    description: The diagnostic exposes an owned copy/import bridge for the exact HSC-plus-SaveKey battery span.
    requirement: SAVE-05
    verification:
      - kind: e2e
        ref: "sh tests/installed-consumer/relocate-consumer.sh --muhtari-save-restart"
        status: pass
    human_judgment: false
  - id: D3
    description: A relocated installed writer commits independent 1/1 progress and a fresh process imports it before guest work and continues to 2/2.
    requirement: SAVE-06
    verification:
      - kind: e2e
        ref: "sh tests/installed-consumer/relocate-consumer.sh --muhtari-save-restart"
        status: pass
    human_judgment: false

# Metrics
duration: 9min
started: 2026-11-02T22:10:23Z
completed: 2026-11-02T22:19:32Z
status: complete
---

# Phase 06 Plan 01: Muhtari Battery Progress Summary

**Configuration-aware discovery now selects an owned 34,816-byte Muhtari battery span, and a relocated consumer restores 1/1 progress in a fresh process and continues to 2/2.**

## Performance

- **Duration:** 9 minutes
- **Started:** 2026-11-02T22:10:23Z
- **Completed:** 2026-11-02T22:19:32Z
- **Tasks:** 2
- **Files modified:** 10

## Accomplishments

- Added configuration-aware profile and capability queries. `NULL` retains the Phase 5 default, the battery diagnostic reports only port-0 joystick input and media-copy support, and unknown configurations return `LF_UNSUPPORTED`.
- Added Muhtari battery copy/import using the pinned layout-v1 span. The adapter validates attachment topology, identity, exact extent, load state, and the pre-advance import window before touching bytes.
- Added a relocated installed writer/restorer using the pinned MIT fixture. The consumer compares all 34,816 bytes and proves committed 1/1 counters restore before guest work and continue to 2/2; its report includes fixture and installed artifact identities.

## Task Commits

Each task was committed atomically:

1. **Task 1: Add configuration-aware Muhtari discovery and owned media bridge** - `e9bacf0` (`feat`)
2. **Task 2: Complete the relocated installed battery-progress tracer** - `6aa05fd` (`feat`)

## Files Created/Modified

- `include/libfuturo/libfuturo.h`, `src/libfuturo_internal.h`, `src/synthetic.c` - Configuration-aware public discovery and internal routing.
- `src/muhtari_adapter.c` - Diagnostic load topology and owned aggregate media copy/import.
- `tests/installed-consumer/muhtari_session.c` - Default, diagnostic, and unknown-selector assertions.
- `tests/installed-consumer/muhtari_save.c`, `tests/installed-consumer/muhtari_save_oracle.h` - Installed writer/restorer, envelope, fixture provenance, and independent full-span expectations.
- `tests/installed-consumer/CMakeLists.txt`, `tests/installed-consumer/relocate-consumer.sh` - Installed target, moved-prefix route, process evidence, and artifact identities.
- `tests/installed-consumer/nesturbator_load.c` - Passes `NULL` to preserve the default profile query after the public signature change.

## Decisions Made

- Kept one `muhtari-ntsc-v1` profile with the existing joystick default and one named battery diagnostic configuration.
- Used `muhtari-battery-v1` for the single validated layout-v1 HSC-plus-EEPROM span; native media pointers never leave or remain retained by the adapter.
- Kept save identity and commit handling in the installed host consumer, with explicit configuration/content/media fields and same-directory staging followed by rename and exact readback.
- Limited evidence to serialized calls and the specified fresh-process journey. This does not establish retry idempotency, interrupted-write recovery, concurrent use, or crash/power-loss durability.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking issue] Migrated the installed Nesturbator load consumer early**
- **Found during:** Task 2 (relocated consumer build)
- **Issue:** The public query signature changed in Task 1, and the relocated Task 2 build compiles `nesturbator_load.c` before the planned 06-04 caller migration.
- **Fix:** Passed `NULL` as its configuration selector, preserving the existing default behavior.
- **Files modified:** `tests/installed-consumer/nesturbator_load.c`
- **Verification:** `sh tests/installed-consumer/relocate-consumer.sh --muhtari-save-restart` passed after the change.
- **Committed in:** `6aa05fd` (part of Task 2)

**Total deviations:** 1 auto-fixed blocking issue (Rule 3)
**Impact on plan:** The compatibility migration was limited to the installed target required by this plan; remaining source callers stay assigned to Plan 06-04.

## Issues Encountered

The first relocated build exposed the old query call in the installed Nesturbator load/refusal consumer. It was migrated to the new API with `NULL`, after which the relocated route passed.

The SDK progress-bar updater withheld its write because the milestone phase scope is not complete. The plan counters and roadmap row were updated through the SDK; the visible state percentage was recalculated from the authoritative 4-of-7 plan counters.

## Verification

- `cmake --build build/check --target muhtari_session` and the targeted `muhtari_session` CTest passed.
- `sh tests/installed-consumer/relocate-consumer.sh --muhtari-save-restart` passed on local Darwin arm64 after the final commit. The report proves moved-prefix package resolution, pinned fixture identity, exact 1/1 commit, fresh-process pre-work import, full-span comparison, and 2/2 continuation.
- No user-run verification is needed for this plan.

## User Setup Required

None.

## Next Phase Readiness

Plan 06-02 can add invalid-envelope rejection and controlled failed-commit recovery around the proven installed media path. SAVE-05 and SAVE-06 remain open until those remaining acceptance behaviors are implemented and verified. The implementation evidence remains limited to the local macOS arm64 profile and ordinary process relaunch.

## Self-Check: PASSED

The summary and both new consumer artifacts exist, and task commits `e9bacf0` and `6aa05fd` are ancestors of `HEAD`.

---
*Phase: 06-durable-muhtari-progress-and-verification*
*Completed: 2026-11-02*

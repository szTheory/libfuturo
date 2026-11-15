---
phase: 06-cgb-mbc5-battery-save-and-restart
plan: "02"
subsystem: persistence
tags: [gabbaboy, cgb, mbc5, media-refusal, save-recovery, ctest]
requires:
  - phase: 06-01
    provides: Exact CGB MBC5 battery media and source-consumer save/restart journey
provides:
  - Exact native CGB MBC5 admission and neighboring-topology refusal coverage
  - Invalid media and hostile save-record preservation checks
  - Controlled pre-rename failure with fresh-process restoration of the prior save
  - Independent progress, tail, identity, and helper-failure oracle controls
affects: [06-03, 06-04, gabbaboy-source-consumer, gabbaboy-installed-consumer]
actuals:
  tokens: 10278
  tasks: 2
  commits: 3
  plan_head_before: bc540c9592b4ff74e73fe59d9b7d6adec00f17f3
  plan_head_after: c2e188b68c0528f615ac56f601148eb019b9676f
tech-stack:
  added: []
  patterns:
    - Refusal checks compare complete live media, generation, continuation, caller outputs, and prior save state
    - Controlled pre-rename failure is followed by a distinct fresh process restoring the prior complete record
    - Negative oracle controls require ordinary exit 1, exact diagnostics, and no success marker
key-files:
  created:
    - .planning/workstreams/gabbaboy/phases/06-cgb-mbc5-battery-save-and-restart/06-02-01-red.json
    - .planning/workstreams/gabbaboy/phases/06-cgb-mbc5-battery-save-and-restart/06-02-01-red.xml
  modified:
    - src/gabbaboy_adapter.c
    - tests/installed-consumer/gabbaboy_session.c
    - cmake/ExpectGabbaBoySaveRestart.cmake
    - CMakeLists.txt
key-decisions:
  - "Require the exact CGB flag $80 and enhanced support mode; neighboring flag combinations are refused."
  - "Keep save state host-owned and make the prior complete record the recovery oracle after injected replacement failure."
  - "Keep all checks at the source-consumer boundary in this plan; installed and canonical qualification remain in later plans."
requirements-completed: [CONTENT-04, MEDIA-06, SAVE-08, SAVE-09]
coverage:
  - id: D1
    description: "The exact native CGB MBC5 cartridge is admitted while neighboring and compatibility-mode candidates are refused."
    requirement: CONTENT-04
    verification:
      - kind: integration
        ref: "gabbaboy_source_cgb_mbc5_admission and gabbaboy_source_cgb_mbc5_refusals"
        status: pass
    human_judgment: false
  - id: D2
    description: "Invalid media calls preserve the live guest, caller outputs, full media, and generation as specified."
    requirement: MEDIA-06
    verification:
      - kind: integration
        ref: "gabbaboy_source_cgb_mbc5_refusals"
        status: pass
    human_judgment: false
  - id: D3
    description: "Hostile save records are rejected before import while the live guest and prior complete save remain usable."
    requirement: SAVE-08
    verification:
      - kind: integration
        ref: "gabbaboy_source_cgb_mbc5_save_envelope_refusals"
        status: pass
    human_judgment: false
  - id: D4
    description: "A fresh process restores the prior complete record after controlled pre-rename replacement failure."
    requirement: SAVE-09
    verification:
      - kind: e2e
        ref: "gabbaboy_source_cgb_mbc5_save_recovery"
        status: pass
    human_judgment: false
  - id: D5
    description: "Independent progress, tail, identity, and helper-failure controls reject bad expectations through ordinary failures."
    requirement: SAVE-08
    verification:
      - kind: integration
        ref: "gabbaboy_source_cgb_mbc5_save_oracle_controls"
        status: pass
    human_judgment: false
duration: 40min
completed: 2026-11-15
status: complete
---

# Phase 06 Plan 02: Refusal and Save-Recovery Summary

**CGB MBC5 refusal matrices preserve the live guest and prior save, including fresh-process recovery after a controlled replacement failure.**

## Performance

- **Duration:** 40 min
- **Started:** 2026-11-15T21:15:24Z
- **Completed:** 2026-11-15T21:55:03Z
- **Tasks:** 2
- **Files modified:** 6

## Accomplishments

- Added source-consumer matrices for exact native admission, neighboring cartridge refusal, invalid media calls, and preservation of guest continuation, caller outputs, complete media, and generation.
- Added hostile save-envelope cases that prove zero imports and retain the exact previous record and acknowledgment.
- Added controlled pre-rename failure and a separate fresh-process restore; the four writer/restorer process IDs were distinct.
- Added positive writer/restorer controls plus deliberate progress, tail, identity, copy/import helper, and replacement-helper failures.
- Tightened adapter admission to require the exact CGB flag `$80` and enhanced support mode after the new neighboring-topology check exposed an overly broad match.

## Task Commits

1. **Task 1 RED evidence:** `5c7a7fb` — add CGB MBC5 refusal RED tests.
2. **Task 1 implementation:** `b542609` — reject neighboring CGB MBC5 media.
3. **Task 2:** `c2e188b` — qualify CGB save refusal and recovery.

## Files Created/Modified

- `src/gabbaboy_adapter.c` — exact CGB flag and enhanced-mode admission predicate.
- `tests/installed-consumer/gabbaboy_session.c` — admission, media, envelope, recovery, and negative-oracle drivers.
- `cmake/ExpectGabbaBoySaveRestart.cmake` — CGB process/recovery assertions and helper-failure propagation.
- `CMakeLists.txt` — required focused source CTests.
- `06-02-01-red.json` and `06-02-01-red.xml` — validated TDD RED evidence for the intended failing tests.

## Checks Run

| Check | Result |
| --- | --- |
| RED evidence validator for `06-02-01-red.json` | Passed; exactly the intended refusal tests failed before implementation. |
| `cmake -S . -B build/gabbaboy && cmake --build build/gabbaboy --target gabbaboy_source_consumer --parallel 2` | Passed. |
| `bash scripts/check-gabbaboy-cgb-mbc5-preflight.sh --source build/gabbaboy` | Passed fixture/header, exact-identity, adapter-object, and consumer-object preflight. |
| `ctest --test-dir build/gabbaboy -R '^gabbaboy_source_cgb_mbc5_' --output-on-failure --timeout 45` | Passed all 8 focused source CTests. |
| `git diff --check` | Passed. |

The recovery test reported distinct writer, first-restorer, failed-writer, and recovery process IDs. The hostile-record checks retained the prior record and acknowledgment with zero media imports. This is source-consumer evidence only; no relocated-installed route or canonical `scripts/check.sh` run occurred in this plan.

## Decisions Made

- Require exact native topology and mode values for CGB MBC5 admission.
- Compare complete public media and host-owned save state after each refusal rather than relying on return codes alone.
- Treat controlled orderly replacement recovery as the only recovery claim; this does not establish crash or power-loss durability.

## Deviations from Plan

None. The adapter predicate correction implements the exact admission behavior already required by the plan.

## Issues Encountered

- The initial admission matrix found that a CGB flag value of `$C0` was admitted. The adapter was tightened to exact `$80` plus enhanced support, and the complete focused source CGB MBC5 test set passed afterward.

## User Setup Required

None.

## Next Phase Readiness

Plan 06-03 can now qualify the same refusal, save, recovery, and oracle cases through the relocated installed consumer, then strengthen paired evidence validation. Plan 06-04 and the final canonical route remain unrun.

---
*Phase: 06-cgb-mbc5-battery-save-and-restart*
*Completed: 2026-11-15*

## Self-Check: PASSED

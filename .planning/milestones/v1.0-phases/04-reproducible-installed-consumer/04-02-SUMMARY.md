---
phase: 04-reproducible-installed-consumer
plan: 02
subsystem: testing
tags: [cmake, c17, macos, relocation, nesturbator, save-restart]

requires:
  - phase: 03-game-progress-across-process-restart
    provides: Generated MMC1 battery fixture, literal save oracle, and fresh-process recovery controls.
  - phase: 04-reproducible-installed-consumer
    provides: Relocatable installed package and isolated external consumer build.
provides:
  - Consumer-owned generated MMC1 fixture and independent literal save/continuation oracle.
  - Full installed-boundary real-core input/audio/video and save/restart journey.
  - Explicit checkout/build/staging isolation evidence for each downstream process stage.
affects: [04-04, canonical verification]

actuals:
  tokens: 14962
  tasks: 2
  commits: 2

tech-stack:
  added: []
  patterns: [Consumer-owned lawful fixtures, literal independent save oracle, per-stage relocated-prefix checks]

key-files:
  created:
    - tests/installed-consumer/nesturbator_save_fixture.h
    - tests/installed-consumer/nesturbator_save_oracle.h
  modified:
    - tests/installed-consumer/nesturbator_session.c
    - tests/installed-consumer/CMakeLists.txt
    - tests/installed-consumer/relocate-consumer.sh

key-decisions:
  - "Keep generated fixture construction and literal save expectations in separate consumer-owned headers so expected continuation is independent of the generator."
  - "Run fixture generation, writer, committed restorer, failed update, and recovery restorer as distinct bounded processes against the moved installation."

patterns-established:
  - "Each relocated consumer child stage records checkout, build, and original staging path unavailability alongside its result."
  - "Save journey reports carry generated fixture digest, provenance, notice, and per-process result markers without absolute local paths."

requirements-completed: [CONS-01, AUTO-01]
coverage:
  - id: D3
    description: "A separate consumer builds and runs the real Nesturbator input/audio/video session, generated battery save, fresh committed restoration, controlled failed update, and prior-save recovery from the moved installation."
    requirement: CONS-01
    verification:
      - kind: integration
        ref: "sh tests/installed-consumer/relocate-consumer.sh --save-restart"
        status: pass
    human_judgment: false
  - id: D4
    description: "The consumer reports the fixture digest and provenance separately from its literal save/continuation oracle, and records path isolation for each downstream stage."
    requirement: AUTO-01
    verification:
      - kind: integration
        ref: "build/check/relocation-reports/relocate-libfuturo-relocate.tzOJaa.txt"
        status: pass
    human_judgment: false

duration: 8min
completed: 2026-11-01
status: complete
---

# Phase 4 Plan 2: Installed Save Restart Journey Summary

**The relocated C consumer now completes the real Nesturbator save/restart journey with separate fixture/oracle sources and path-isolation evidence for each process stage.**

## Performance

- **Duration:** 8 min
- **Started:** 2026-11-01T15:12:01Z
- **Completed:** 2026-11-01T15:19:58Z
- **Tasks:** 2
- **Files modified:** 5

## Accomplishments

- Moved the lawful MMC1 battery fixture generator and the independent literal save/continuation oracle into separate installed-consumer source files.
- Extended the consumer to generate the fixture, commit a save, restore it in a fresh process, inject a failed update, and verify a second fresh process recovers the previous commit.
- Required checkout, build, and original staging paths to be unavailable for configure, build, A/V run, fixture generation, writer, both restorer runs, and failed-update stages. The report records each stage and its result markers.

## Task Commits

1. **Task 1: Carry the generated save journey into the installed consumer** — `dc8f1ea` (`test: run installed save restart journey`)
2. **Task 2: Require path isolation for every full-journey consumer stage** — `7dec669` (`test: record isolation for save journey stages`)

## Files Created/Modified

- `tests/installed-consumer/nesturbator_save_fixture.h` — generated project-authored MMC1 battery test image and SHA-256 implementation.
- `tests/installed-consumer/nesturbator_save_oracle.h` — independent literal media bytes, identity, and expected continuation.
- `tests/installed-consumer/nesturbator_session.c` — fixture-generation, writer, failed-update, and fresh-restorer process modes.
- `tests/installed-consumer/CMakeLists.txt` — includes the consumer-owned fixture and oracle sources in the separate downstream project.
- `tests/installed-consumer/relocate-consumer.sh` — `--save-restart` route, bounded stage execution, marker checks, cleanup, and per-stage isolation records.

## Decisions Made

- Kept the fixture generator and expected save values separate so the generator cannot supply its own expected continuation.
- Ran the normal public input/audio/video session plus each save stage from the moved package, with original checkout/build/staging paths checked unavailable at each stage.

## Deviations from Plan

None — both planned tasks completed within the selected macOS arm64 profile.

## Issues Encountered

None.

## User Setup Required

None — no external service configuration is needed.

## Next Phase Readiness

Plan 04-03 can define the shared normative contract and calibrate its positive and targeted negative conformance checks. The installed consumer and save/restart path are ready for the canonical route added in Plan 04-04.

---
*Phase: 04-reproducible-installed-consumer*
*Completed: 2026-11-01*

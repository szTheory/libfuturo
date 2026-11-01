---
phase: 04-reproducible-installed-consumer
plan: 01
subsystem: testing
tags: [cmake, c17, macos, relocation, nesturbator, installed-consumer]

requires:
  - phase: 03-game-progress-across-process-restart
    provides: Real Nesturbator public-session and generated-content verification patterns.
provides:
  - Relocatable installed CMake package for libfuturo with an explicit pinned Nesturbator dependency.
  - Independent public C consumer that runs a generated real-core input/audio/video session from a moved prefix.
  - Cleanup-tested path blocking and unique relocation evidence for sequential smoke runs.
affects: [04-02, 04-04]

actuals:
  tokens: 7484
  tasks: 2
  commits: 2

tech-stack:
  added: []
  patterns: [Relocatable CMake package config with find_dependency, external installed-consumer verification]

key-files:
  created:
    - cmake/libfuturoConfig.cmake.in
    - tests/installed-consumer/CMakeLists.txt
    - tests/installed-consumer/nesturbator_session.c
    - tests/installed-consumer/relocate-consumer.sh
  modified:
    - CMakeLists.txt

key-decisions:
  - "Resolve the pinned Nesturbator package before importing libfuturo targets, and assert both package configs, both archives, and the public include path stay under the moved prefix."
  - "Use reversible directory permission blocking for this local relocation check, with normal and SIGTERM restoration controls before running consumer configure, build, and execution."

requirements-completed: [CONS-01, AUTO-01]
coverage:
  - id: D1
    description: "An out-of-tree C consumer links the installed libfuturo target and runs the real generated Nesturbator input/audio/video session from a moved package prefix."
    requirement: CONS-01
    verification:
      - kind: integration
        ref: "sh tests/installed-consumer/relocate-consumer.sh --smoke"
        status: pass
    human_judgment: false
  - id: D2
    description: "Original checkout, build, and stage paths are blocked during consumer stages; cleanup restores paths and sequential runs leave separate relative-path reports."
    requirement: AUTO-01
    verification:
      - kind: integration
        ref: "Two sequential sh tests/installed-consumer/relocate-consumer.sh --smoke invocations; distinct build/check/relocation-reports entries"
        status: pass
    human_judgment: false

duration: 12 min
completed: 2026-11-01
status: complete
---

# Phase 4 Plan 1: Relocated Installed Consumer Summary

**A public C consumer now resolves the installed libfuturo and pinned Nesturbator packages from a moved prefix and completes the real input/audio/video session.**

## Performance

- **Duration:** 12 min
- **Started:** 2026-11-01T14:59:00Z
- **Completed:** 2026-11-01T15:11:20Z
- **Tasks:** 2
- **Files modified:** 5

## Accomplishments

- Added install/export rules and a relocatable `libfuturoConfig.cmake` that finds the separately installed Nesturbator dependency.
- Added a standalone consumer project that links only `libfuturo::libfuturo`, checks the imported package locations, and runs a generated real-core input/audio/video session from the moved prefix.
- Added normal and deliberate-interruption path-blocking controls, bounded consumer stages, cleanup, and unique relative-path reports for sequential reruns.

## Task Commits

1. **Task 1: Trace a real installed consumer through a moved prefix** — `6939458` (`feat: add relocated installed consumer smoke`)
2. **Task 2: Register the installed smoke tracer and prove clean sequential reruns** — `e1b4ceb` (`test: isolate relocated consumer reruns`)

## Files Created/Modified

- `CMakeLists.txt` — install/export the library, public header, package config and libfuturo notice.
- `cmake/libfuturoConfig.cmake.in` — resolve the pinned Nesturbator package before importing the libfuturo target.
- `tests/installed-consumer/CMakeLists.txt` — validate moved config/archive/header locations and build the independent consumer.
- `tests/installed-consumer/nesturbator_session.c` — generate lawful content and independently assert input, RGB video and audio output.
- `tests/installed-consumer/relocate-consumer.sh` — stage and move packages, block original paths, run bounded consumer stages, and write fresh evidence.

## Decisions Made

- The consumer resolves only the moved libfuturo package and requires the declared Nesturbator package through its config; both archives, both configs and the public header are checked under that prefix.
- The local path control temporarily removes directory traversal permissions and restores their exact prior modes on normal and SIGTERM exits. This demonstrates isolation for the child commands in the selected local profile; it is not a sandbox against privileged or hostile same-user processes.

## Deviations from Plan

None. The package target and real-core consumer passed after correcting the public-header path assertion during implementation.

## Issues Encountered

The initial consumer configure expected the public header directly under `include`; the installed public layout is `include/libfuturo/libfuturo.h`. The assertion was corrected, and the relocated configure/build/run then passed repeatedly.

## User Setup Required

None.

## Next Phase Readiness

Plan 04-02 can extend the installed consumer through the fresh-process save/restart journey. The smoke driver has distinct scratch and report paths for sequential executions.

---
*Phase: 04-reproducible-installed-consumer*
*Completed: 2026-11-01*

---
phase: 11-in-process-snapshot-capture-and-restore
plan: 01
subsystem: api
tags: [snapshot, nesturbator, adapter, consumer-test]

requires: []
provides:
  - Public size, capture, and restore operations for the qualified Nesturbator route.
  - A versioned identity-bound envelope with per-instance successful-load session binding.
  - A source consumer replay with fixed frame, tick, video, and audio expectations.
affects: [11-02, 11-03, 11-04, snapshot]

actuals:
  tokens: 10994
  tasks: 1
  commits: 2

tech-stack:
  added: []
  patterns:
    - Encode snapshot envelope fields explicitly in little-endian byte order.
    - Restore native state before publishing saved adapter continuation fields.
    - Keep test-only state boundary controls out of the public ABI.

key-files:
  created: []
  modified:
    - include/libfuturo/libfuturo.h
    - src/libfuturo_internal.h
    - src/synthetic.c
    - src/nesturbator_adapter.c
    - tests/nesturbator_session.c
    - CMakeLists.txt

key-decisions:
  - "Snapshot support is limited to the qualified Nesturbator NULL-configuration route and battery-free loaded content."
  - "The envelope binds native state to profile, configuration, build, state format, content extent, and the successful-load epoch of the same live instance."
  - "The successful-load epoch is private adapter state and rejects further loads at UINT64_MAX before calling the native core."

requirements-completed: [SNAP-01, SNAP-02, SNAP-03]

coverage:
  - id: D1
    description: Consumers discover snapshot support only on the qualified Nesturbator default route; unloaded and other-owner calls preserve caller output.
    requirement: SNAP-01
    verification:
      - kind: integration
        ref: "ctest --test-dir build/check --output-on-failure -R '^nesturbator_session$'"
        status: pass
    human_judgment: false
  - id: D2
    description: Loaded battery-free instances report an exact extent and capture caller-owned bytes without guest progress; short buffers and battery-backed content are refused safely.
    requirement: SNAP-02
    verification:
      - kind: integration
        ref: "ctest --test-dir build/check --output-on-failure -R '^nesturbator_session$'"
        status: pass
    human_judgment: false
  - id: D3
    description: A same-instance restore replays the fixed continuation at frame 3 and 2,144,304 half master ticks with literal video and silent audio expectations.
    requirement: SNAP-03
    verification:
      - kind: integration
        ref: "ctest --test-dir build/check --output-on-failure -R '^nesturbator_session$'"
        status: pass
    human_judgment: false

duration: 24min
completed: 2026-11-05
status: complete
---

# Phase 11 Plan 01: Public Snapshot Replay Summary

The public snapshot path now captures and restores a bounded Nesturbator checkpoint in the same live instance, with fixed source-consumer replay evidence.

## Performance

- **Duration:** 24 minutes
- **Started:** 2026-11-05 14:22 UTC
- **Completed:** 2026-11-05 14:46 UTC
- **Tasks:** 1
- **Files modified:** 6

## Accomplishments

- Added public snapshot size, capture, and restore operations and enabled capability discovery only for the selected Nesturbator NULL-configuration route.
- Added an explicit versioned envelope that binds the native state and adapter continuation to the selected build, configuration, content extent, and successful-load session.
- Extended the public source consumer to cover unloaded calls, unsupported routes, battery-backed refusal, short capacity, load-epoch exhaustion, and a same-instance literal replay.

## Task Commits

1. **Task 1: Wire and prove public Nesturbator checkpoint replay** — `9f071b4` (`feat(11-01): add Nesturbator snapshot replay`)

The plan summary and tracking metadata are committed separately after this task commit.

## Files Created/Modified

- `include/libfuturo/libfuturo.h` — declares snapshot operations and ownership, eligibility, and serialization limits.
- `src/libfuturo_internal.h` — declares adapter operations and the private test-only load-epoch hook.
- `src/synthetic.c` — routes the public operations and reports the selected capability.
- `src/nesturbator_adapter.c` — implements the bounded envelope, native save/restore, adapter continuation, and load-epoch guard.
- `tests/nesturbator_session.c` — proves public API behavior and fixed replay through the exact pinned core.
- `CMakeLists.txt` — enables the private test seam only in the test library and exposes the internal header to its consumer test.

## Decisions Made

- The encoded header has a fixed 212-byte size and uses explicit little-endian integer fields; the native payload remains opaque and is not a portable format.
- The adapter commits pending input, frame/tick history, and session flags only after native restore succeeds.
- Battery-backed content remains unsupported for snapshot operations, avoiding persistent-media generation changes in this phase.

## Deviations from Plan

The plan action required a private load-epoch exhaustion seam but its file list omitted `CMakeLists.txt`. Added test-only compile definitions and an internal include path there; the public ABI is unchanged.

## Issues Encountered

The first configure after wiring the test seam found a duplicate CMake compile-definition line. It was removed before the required focused build and test passed.

## User Setup Required

None.

## Next Phase Readiness

Plan 11-02 can add malformed-envelope, identity-mismatch, and rejected-restore continuation checks against this public API.

---
*Phase: 11-in-process-snapshot-capture-and-restore*
*Completed: 2026-11-05*

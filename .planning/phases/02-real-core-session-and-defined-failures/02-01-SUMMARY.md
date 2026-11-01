---
phase: 02-real-core-session-and-defined-failures
plan: "01"
subsystem: core
tags: [c17, nesturbator, nes, rgb24, ctest]

# Dependency graph
requires:
  - phase: 01-executable-synthetic-session
    provides: [experimental public C SDK, synthetic-v1 consumer, canonical macOS arm64 check]
provides:
  - Exact-pin generated Nesturbator NROM session through the public C API
  - Literal RGB24, silent PCM, frame/tick, ownership, and allocator evidence
  - Typed private Nesturbator adapter isolated from the common owner and public headers
affects: [02-02, 02-03, nesturbator-profile, public-c-api]

# Actuals (#2632), chars/4 over the realized source diff
actuals:
  tokens: 18679
  tasks: 2
  commits: 3
plan_head_before: 7cb345d88a4146b10aa20a0bb8ce332bb00eb57b
plan_head_after: ae140fd8b710b547633e99bebc917935e9fe37c8

# Tech tracking
tech-stack:
  added: []
  patterns: [typed private core adapter, public-only C consumer, generated literal-oracle cartridge fixture]

key-files:
  created: [src/nesturbator_adapter.c, src/libfuturo_internal.h, tests/nesturbator_session.c]
  modified: [include/libfuturo/libfuturo.h, src/synthetic.c, CMakeLists.txt, scripts/check.sh, examples/synthetic/main.c]

key-decisions:
  - "Retain RGB24 after the generated fixture matched independent literal palette expectations from the pinned public palette API."
  - "Keep successful frame counts separate from directly reported NES half-master-clock ticks."
  - "Keep Nesturbator calls and real-only state behind a typed private adapter; consumers include only the libfuturo public header."

patterns-established:
  - "Real-core expected A/V values are fixed literals independent of adapter conversion code."
  - "Core-specific allocation, conversion, load, input, and frame calls stay inside the private backend."

requirements-completed: [REAL-01, CORE-03, CORE-08]

# Coverage metadata
coverage:
  - id: D1
    description: "A public-only consumer loads generated NROM data, samples both controller ports, advances the exact pinned core, and checks literal RGB24 and silent PCM output."
    requirement: REAL-01
    verification:
      - kind: integration
        ref: "./scripts/check.sh — nesturbator_session; source 2338608ab184f040620a30d17756f5e06a42d4e3; marker reports load,input,frame,av,close result=pass"
        status: pass
    human_judgment: false
  - id: D2
    description: "Frame budget, zero-work behavior, two-port sampling, padded output stride, audio tails/counts, tick units, per-instance state, and retained host copies are checked at the public boundary."
    requirement: CORE-08
    verification:
      - kind: integration
        ref: "./scripts/check.sh — nesturbator_session boundary assertions"
        status: pass
    human_judgment: false

# Metrics
commits: 3
duration: 12min
completed: 2026-10-31
status: complete
---

# Phase 2 Plan 1: Real Core Session and Defined Failures Summary

**The pinned Nesturbator core now runs a generated NROM through the public C API, with literal RGB24/PCM checks and a separate typed adapter.**

## Performance

- **Duration:** 12 min
- **Started:** 2026-11-01T02:31:49Z
- **Completed:** 2026-11-01T02:43:35Z
- **Tasks:** 2
- **Files modified:** 8

## Accomplishments

- Added `lf_load` and the real `nesturbator-ntsc-v1` profile, then proved create/load/input/frame/audio/video/destroy using generated cartridge bytes and only public libfuturo calls.
- Confirmed the exact upstream source revision `2338608ab184f040620a30d17756f5e06a42d4e3`; the literal fixture colors matched its public palette contract. The session produced 8 frames, 5,718,168 source-reported half-master-clock ticks, and 799 samples on its last frame.
- Isolated real-core state and calls in `src/nesturbator_adapter.c`; the common implementation no longer includes the upstream header. Added checks for both controller ports, zero and over-budget work, padded video rows, audio tails, interleaved instances, tick monotonicity, allocator cleanup, and host copies surviving core destruction.
- Preserved the existing synthetic session and boundary checks. The canonical local command passed all six registered tests on macOS 26.6.2 arm64 with Apple Clang 21.0.0, CMake 4.4.3, CTest 4.4.3, and macOS SDK 26.5. The JUnit report is `build/check/ctest-results.junit.xml`; detailed output is `build/check/ctest-output.log`.

## Task Commits

1. **Task 1: Add failing real-profile consumer** — `82cb673` (test)
2. **Task 1: Add generated real-core session** — `8f7531c` (feat)
3. **Task 2: Isolate Nesturbator adapter** — `ae140fd` (refactor)

## Files Created/Modified

- `tests/nesturbator_session.c` — Generates an original NROM fixture and verifies public session behavior against independent literal expectations.
- `src/nesturbator_adapter.c` — Owns Nesturbator state and translates core calls/results behind a private interface.
- `src/libfuturo_internal.h` — Declares the typed backend operations without exposing them to consumers.
- `include/libfuturo/libfuturo.h` — Defines load, frame/tick, video-format, and stop-result contract additions.
- `src/synthetic.c` — Keeps common ownership/profile dispatch and routes real-core operations through the private adapter.
- `CMakeLists.txt`, `scripts/check.sh` — Build the adapter and require the real-session test and exact-pin marker.
- `examples/synthetic/main.c` — Handles the newly defined halted stop reason in its exhaustive switch.

## Decisions Made

- Kept RGB24 after literal expected colors matched the pinned core's public palette values: `$06` → `69 0A 00`, `$2B` → `41 E5 A1`, `$16` → `BA 31 00`.
- Reported completed frames and cumulative half-master-clock ticks separately; tick totals come from the core's frame results rather than a reconstructed frame-rate calculation.
- Kept in-process ownership and the plan's explicit unsupported media-copy, snapshot, hardware-video, and concurrency capabilities.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Build issue] Updated the synthetic example for the new stop enum**
- **Found during:** Task 1 implementation
- **Issue:** Adding `LF_STOP_CORE_HALTED` made the example's exhaustive stop-reason switch incomplete under the project's warning policy.
- **Fix:** Added an explicit case that prints the halted status.
- **Files modified:** `examples/synthetic/main.c`
- **Verification:** `./scripts/check.sh` built the example without warnings and passed all six tests.
- **Committed in:** `8f7531c`

**Total deviations:** 1 auto-fixed (Rule 1)
**Impact on plan:** Required for a warning-clean build after extending the public stop enum; no scope expansion.

## Issues Encountered

The first test-first run failed only at the expected missing real-profile query; the remaining existing tests and pinned lifecycle check passed. After implementing the profile, the real consumer passed with literal output checks. No unresolved implementation issue remains within this plan.

## Remaining Scope and Evidence Limits

- The failed-load transaction guarantee is not fully established here; same-history control comparisons and remaining load/frame failure cases are assigned to Plan 02-02. CORE-03 and CORE-08 remain pending at the project requirement level until the phase's remaining plans complete.
- The result is local macOS arm64 evidence for the exact source pin. No hosted CI was dispatched and no hardware accuracy, installed-consumer, save/restart, or cross-platform qualification is claimed.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

The real-core public path and its early frame/input boundary evidence are ready for Plan 02-02's transactional-load and defined-failure work. Continue only within the authorized phase; the orchestrator owns shared state and roadmap updates.

---
*Phase: 02-real-core-session-and-defined-failures*
*Completed: 2026-10-31*

## Self-Check: PASSED

The summary exists, all three task commits are ancestors of the current plan head, `git diff --check` passes, and the required-test manifest includes all six expected checks.

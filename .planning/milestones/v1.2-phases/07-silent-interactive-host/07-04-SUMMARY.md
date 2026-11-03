---
phase: 07-silent-interactive-host
plan: "04"
subsystem: native-host
tags: [appkit, dispatch, timing, lifecycle, muhtari]

requires:
  - phase: 06-durable-muhtari-progress-and-verification
    provides: Installed Muhtari profile and relocated-consumer route
provides:
  - Checked absolute rational pacing with one in-flight guest reservation
  - Asynchronous AppKit shutdown that drains reserved work before destruction
  - Deterministic scheduler and native lifecycle regressions
affects: [07-05, 07-06, installed-macos-host]

actuals:
  tokens: 19387
  tasks: 2
  commits: 1

tech-stack:
  added: []
  patterns: [checked rational deadlines, synchronized stop/reservation, stale-generation callback filtering]

key-files:
  created:
    - tests/installed-macos-host/LFHostTimingTests.m
    - tests/installed-macos-host/run-native-lifecycle.sh
    - .planning/phases/07-silent-interactive-host/07-04-red-evidence.json
  modified:
    - tests/installed-macos-host/LFHostSession.m
    - tests/installed-macos-host/main.m
    - tests/installed-macos-host/CMakeLists.txt
    - tests/installed-consumer/relocate-consumer.sh

key-decisions:
  - "Compute steady deadlines from one monotonic origin using checked integer rational arithmetic; skip expired targets without catch-up frames."
  - "Use asynchronous close and terminate-later so AppKit remains responsive while reserved synchronous guest work drains."
  - "Keep the lifecycle watchdog scoped to a child process carrying the current test's unique result-file path."

requirements-completed: [HOST-06, HOST-07]

coverage:
  - id: D1
    description: The installed host starts immediately, follows the exact profile ratio, runs no more than one frame per reservation, skips expired deadlines, and rejects deadline overflow.
    requirement: HOST-06
    verification:
      - kind: unit
        ref: "ctest --test-dir build/check/host-debug-build --output-on-failure --verbose -R '^host_timing$'"
        status: pass
      - kind: integration
        ref: "./scripts/check.sh — 30/30 CTests and 34/34 required rows; relocated macOS host passed"
        status: pass
    human_judgment: false
  - id: D2
    description: Close, application quit, and close during load failure keep AppKit responsive, drain reserved work, and destroy the session exactly once.
    requirement: HOST-07
    verification:
      - kind: automated_ui
        ref: "ctest --test-dir build/check/host-debug-build --output-on-failure --verbose -R '^native_lifecycle$'"
        status: pass
      - kind: integration
        ref: "./scripts/check.sh — relocated installed-host lifecycle acceptance"
        status: pass
    human_judgment: false

duration: 30 min
completed: 2026-11-03
status: complete
---

# Phase 7 Plan 04: Exact Pacing and Responsive Shutdown

**The native host now uses checked absolute cadence targets and drains in-flight work asynchronously while AppKit continues processing events.**

## Performance

- **Duration:** 30 min
- **Started:** 2026-11-03T06:17:55Z
- **Completed:** 2026-11-03T06:47:30Z
- **Tasks:** 2
- **Files modified:** 8

## Accomplishments

- Added an independently checked rational deadline model, boundary and long-ordinal coverage, overload skipping, overflow rejection, and deliberate catch-up failure controls.
- Serialized timer reservation with stop; the tests cover both stop/reservation orders, blocked-call responsiveness, exactly-once cleanup, and stale callbacks.
- Added native close, application quit, and load-error-close checks through the relocated installed-host route.
- Scoped watchdog cleanup to the test process identified by its unique result path, avoiding unrelated interactive host processes.

## Task Commits

Tasks 1 and 2 were committed together because scheduler, stop coordination, and their test registration share production files: `b1af4c3` (`feat(07-04): enforce cadence and drain native shutdown`). The commit also preserves the overflow RED evidence.

## Files Created/Modified

- `LFHostTimingTests.m` — deterministic production-scheduler and stop-order histories.
- `run-native-lifecycle.sh` — bounded native close, quit, and load-error-close process checks.
- `LFHostSession.m`, `LFHost.h`, and `main.m` — checked scheduling and asynchronous native cleanup.
- `CMakeLists.txt` and `relocate-consumer.sh` — lifecycle registration and relocated evidence requirements.
- `07-04-red-evidence.json` — captured overflow failure before the scheduler fix.

## Decisions Made

- The cadence is an exact target derived from the profile ratio; an overloaded process can lag in wall time, and expired targets are skipped.
- A close drains an already reserved synchronous core call before destroying the instance and buffers. The AppKit thread never waits synchronously for that call.

## Deviations from Plan

The two tasks use one implementation commit because their changes overlap in the production session and registered test targets. No product scope changed.

## Issues Encountered

LaunchServices tests need the authorized GUI execution context in this environment. The final canonical run used that context and passed.

## Preserved Scope Limits and Open Probe Flags

- No real-time delivery, wall-clock deadline, or bounded cancellation guarantee is made. If trusted synchronous core work hangs, shutdown can wait indefinitely.
- The flagged spec-less probes about deadline equality, idle/no-timer behavior, and duplicate/stale ordering remain recorded as unresolved in `07-04-PLAN.md`; this implementation's tests document behavior without converting those probes into a new public guarantee.
- The watchdog timeout is only a finite test-harness cleanup bound, not a core-call cancellation promise.

## User Setup Required

None.

## Next Phase Readiness

07-05 can now compare raw indices with pixels captured from the actual native display surface. That is the remaining work needed to diagnose the reported black canvas.

---
*Phase: 07-silent-interactive-host*
*Completed: 2026-11-03*

## Self-Check: PASSED

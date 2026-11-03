---
phase: 07-silent-interactive-host
plan: "01"
subsystem: native-host
tags: [appkit, objective-c, cmake, muhtari, dispatch]

requires:
  - phase: 06-durable-muhtari-progress-and-verification
    provides: Installed public Muhtari profile, generated fixture, and relocated-consumer route
provides:
  - Separate installed-package macOS host with a real AppKit window
  - Serial session owner with immutable raw/display frame snapshots
  - Independent installed-core startup/steady tracer and relocated native-window smoke
affects: [07-02, 07-03, 07-04, 07-05, installed-macos-host]

actuals:
  tokens: 17675
  tasks: 2
  commits: 4

tech-stack:
  added: [Objective-C, AppKit, QuartzCore]
  patterns: [serial core-owner queue, one-slot immutable frame mailbox, visible-layer transaction smoke]

key-files:
  created:
    - tests/installed-macos-host/LFHostSession.m
    - tests/installed-macos-host/main.m
    - tests/installed-macos-host/run-native-smoke.sh
  modified:
    - tests/installed-macos-host/CMakeLists.txt
    - tests/installed-macos-host/LFHost.h
    - tests/installed-macos-host/LFHostTests.m
    - tests/installed-consumer/relocate-consumer.sh
    - CMakeLists.txt
    - scripts/check.sh

key-decisions:
  - "Use a consumer-local .app bundle because the plain executable could not activate the native AppKit window in the selected macOS launch environment."
  - "Keep all public core calls, timing, input state, and output buffers on one serial session queue; deliver immutable snapshots and completions on a configured callback queue."

requirements-completed: [HOST-01, HOST-02, HOST-03, HOST-06, HOST-07]

coverage:
  - id: D1
    description: The standalone macOS host resolves and links only the relocated installed SDK and pinned core archives while the original checkout and build paths are inaccessible.
    requirement: HOST-01
    verification:
      - kind: integration
        ref: "ctest --test-dir build/check --output-on-failure --verbose --no-tests=error -R '^installed_macos_host$'"
        status: pass
      - kind: integration
        ref: "./scripts/check.sh (installed_macos_host; 30 CTests and 34 required results)"
        status: pass
    human_judgment: false
  - id: D2
    description: A caller-supplied A78 path opens through the default Muhtari profile and the generated diagnostic produces independently checked partial and steady raw frames and PCM.
    requirement: HOST-02
    verification:
      - kind: unit
        ref: "host_tracer in build/check/host-debug-build: startup=partial, steady=pass, pcm=pass, capacity=801"
        status: pass
      - kind: e2e
        ref: "./scripts/check.sh (relocated --content launch and exact installed_macos_host marker)"
        status: pass
    human_judgment: false
  - id: D3
    description: The visible native window completes presentation transactions with non-null layer contents for the startup and steady frames, then follows the ordinary asynchronous close path and exits with its success result.
    verification:
      - kind: automated_ui
        ref: "native_window_smoke in tests/installed-macos-host/run-native-smoke.sh"
        status: pass
      - kind: e2e
        ref: "./scripts/check.sh (installed_macos_host)"
        status: pass
    human_judgment: false
  - id: D4
    description: The session submits one frame at a time, offers the full 801-sample scratch capacity, preserves an earlier frame snapshot, and destroys the instance exactly once after stop.
    requirement: HOST-06
    verification:
      - kind: unit
        ref: "host_tracer in tests/installed-macos-host/LFHostTests.m"
        status: pass
      - kind: e2e
        ref: "./scripts/check.sh (installed host tracer and native close smoke)"
        status: pass
    human_judgment: false

duration: 68 min
completed: 2026-11-03
status: complete
---

# Phase 7 Plan 01: Relocated Native Host Summary

The relocated macOS consumer now opens the generated A78 in a real AppKit window, presents startup and steady frames, and closes after ordered session teardown; the independent tracer checks the real installed core at the same boundary.

## Performance

- **Duration:** 68 min
- **Started:** 2026-11-03T04:07:14Z
- **Completed:** 2026-11-03T05:15:06Z
- **Tasks:** 2
- **Files modified:** 10

## Accomplishments

- Added a separate C/Objective-C consumer that links only imported artifacts from the moved installation and runs while checkout/build paths are denied.
- Extracted a serial session owner that performs public core work off the AppKit thread and publishes copied raw/RGBA snapshots.
- Added a real visible-window smoke and a real-core oracle for the immediate partial frame, steady frame/audio, retained snapshot, full scratch capacity, serialized advances, and one-time destruction.

## Task Commits

1. **Task 1: relocated native-window smoke** — RED test `96b89ae`; implementation `8c934a4`.
2. **Task 2: reusable session and installed tracer** — RED test `7da3149`; implementation `8c934a4`.

## Files Created/Modified

- `tests/installed-macos-host/LFHostSession.m` — serial core owner, bounded file read, rational scheduler, and immutable frame publication.
- `tests/installed-macos-host/main.m` — AppKit window, layer-backed presentation, and ordered close controller.
- `tests/installed-macos-host/LFHostTests.m` — installed Muhtari partial/steady image and PCM oracle.
- `tests/installed-macos-host/CMakeLists.txt` and `run-native-smoke.sh` — standalone consumer and actual native launch test.
- `tests/installed-consumer/relocate-consumer.sh` — moved-prefix host build, tracer, and AppKit smoke route.
- `CMakeLists.txt` and `scripts/check.sh` — required canonical test and marker registration.

## Decisions Made

- Used a consumer-local `.app` bundle after the plain executable could not activate an AppKit window in this macOS launch environment.
- Kept the interactive host initially released; the tracer briefly selects port 0 fire only to match the fixture's independent partial-frame oracle, then releases it before the steady interval.
- Added the serialized input-update method to the session owner so the native responder work in 07-03 can publish masks without racing a guest advance.

## Deviations from Plan

The plan allowed a bundle only if the plain executable failed to activate AppKit. That failure was observed, so the separate consumer builds a minimal `.app` and the same visible-window smoke passes through LaunchServices. The root SDK remains C-only.

**Total deviations:** 1 necessary adaptation. **Impact:** no public SDK or scope change.

## Issues Encountered

- A sandboxed LaunchServices attempt returned before opening the app; the bounded native CTest was rerun with the authorized scoped GUI execution and passed.
- Initial tracer setup used released controls while the partial-image oracle expects port 0 fire. The tracer now applies that mask before open and releases it before steady output; the interactive host still starts released.
- The smoke proves visible-window layer presentation and the tracer proves raw output; independent verification of displayed palette pixels and scaling remains in 07-05.

## User Setup Required

None.

## Next Phase Readiness

07-02 can add the shared bounded reader and native Open panel on top of the session owner. The screenshot's keypress beeps are scheduled for the 07-03 responder/focus work; 07-05 will add the actual-surface pixel oracle to investigate the black-canvas report.

---
*Phase: 07-silent-interactive-host*
*Completed: 2026-11-03*

## Self-Check: PASSED

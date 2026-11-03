---
phase: 07-silent-interactive-host
plan: "02"
subsystem: native-host
tags: [appkit, objective-c, content-reader, cmake, muhtari]

requires:
  - phase: 07-silent-interactive-host
    provides: Relocated installed macOS host, serialized session owner, and real window presentation from 07-01
provides:
  - One bounded regular-file reader shared by --content and the native picker
  - Ordered generic-error cleanup and idle retry after content/profile failures
  - Installed-consumer coverage for native panel, CLI failure, and valid retry
affects: [07-03, 07-05, installed-macos-host]

actuals:
  tokens: 26655
  tasks: 2
  commits: 4

tech-stack:
  added: []
  patterns: [same-descriptor bounded read, generic errors after serialized teardown, AppKit event-loop retry driver]

key-files:
  created:
    - tests/installed-macos-host/LFContentReader.m
    - tests/installed-macos-host/LFContentTests.m
    - tests/installed-macos-host/run-native-open-retry.sh
    - .planning/phases/07-silent-interactive-host/07-02-red-evidence.json
  modified:
    - tests/installed-macos-host/LFContentReader.h
    - tests/installed-macos-host/LFHost.h
    - tests/installed-macos-host/LFHostSession.m
    - tests/installed-macos-host/LFHostTests.m
    - tests/installed-macos-host/main.m
    - tests/installed-macos-host/CMakeLists.txt
    - tests/installed-consumer/relocate-consumer.sh

key-decisions:
  - "Route picker-selected URLs and --content through the same bounded reader and session-open command so validation and cleanup stay consistent."
  - "Keep file paths and core details out of native error text; show the alert only after session teardown completes."
  - "Drive selected URLs through the production panel-completion method in the AppKit test process; this proves the real event-loop path without relying on accessibility automation."

patterns-established:
  - "Open file descriptors nonblocking, validate regular-file metadata on that descriptor before allocation, then read the checked extent exactly."
  - "Exercise native failure recovery in an event-loop process, including panel cancel, alert dismissal, retry, and frame presentation."

requirements-completed: [HOST-02, HOST-07]

coverage:
  - id: D1
    description: The native host uses a shared bounded regular-file reader for caller content, rejects invalid extents and file kinds before allocating, and reports failures without leaking the selected path.
    requirement: HOST-02
    verification:
      - kind: unit
        ref: "host_content in build/check/host-debug-build (generated boundary, FIFO, unreadable, truncation, growth, and allocation cases)"
        status: pass
      - kind: integration
        ref: "./scripts/check.sh (30 CTests passed; 34/34 required-result rows passed)"
        status: pass
    human_judgment: false
  - id: D2
    description: The installed AppKit host can cancel its initial picker without creating a session, recover to idle after reader and profile-load errors, then open generated valid content and present a frame.
    requirement: HOST-07
    verification:
      - kind: automated_ui
        ref: "native_open_retry: picker=present cancel=idle reader=6 load=2 allocation=1 retry=presented result=pass"
        status: pass
      - kind: integration
        ref: "./scripts/check.sh (installed consumer native panel and error/retry markers; relocated report relocate-libfuturo-relocate.keCdZ9.txt)"
        status: pass
    human_judgment: false
  - id: D3
    description: Invalid --content startup follows the same reader and cleanup path, presents a native error, and accepts a later valid picker selection in the installed host process.
    requirement: HOST-07
    verification:
      - kind: automated_ui
        ref: "native_open_retry: cli=invalid-load error=after-cleanup retry=presented result=pass"
        status: pass
      - kind: integration
        ref: "./scripts/check.sh (30 CTests passed; 34/34 required-result rows passed)"
        status: pass
    human_judgment: false

prohibitions:
  - statement: "MUST NOT persist caller-supplied title paths or bytes in logs, fixtures, reports, or tracked artifacts."
    status: unresolved
assumptions:
  - requirement_id: HOST-07
    category: unclassified
    status: unresolved
    flagged: true
    statement: "Spec-less edge probe: unclassified — review manually. Assumption: the explicit error/close matrix and blocked-call histories define this finite cleanup boundary; core crash containment and hung-call cancellation remain outside it."

duration: 25 min
completed: 2026-11-03
status: complete
---

# Phase 7 Plan 02: Bounded content opening and native retry Summary

**Caller content now opens through one bounded reader, and the installed native host recovers from load failures to a working retry.**

## Performance

- **Duration:** 25 min
- **Started:** 2026-11-03T05:17:46Z
- **Completed:** 2026-11-03T05:42:53Z
- **Tasks:** 2
- **Files modified:** 11

## Accomplishments

- Added a nonblocking, same-descriptor reader with bounds-before-allocation, exact reads, mutation checks, and generated boundary tests.
- Routed both `--content` and the AppKit picker through the same session command; native failures now finish ordered teardown before a generic alert and restore the Open action.
- Added installed-consumer tests for panel presentation/cancel, six reader refusals, profile-load refusals, allocation failure, retry after picker failure, and retry after invalid `--content` startup.

## Task Commits

1. **Task 1: Open caller-selected content through a bounded common file reader** — `7527e01` (test), `0a59f43` (implementation).
2. **Task 2: Recover the actual native host to idle after reader and profile-load failures** — `0a59f43` (implementation), `2203e76` (CLI retry regression coverage).

**Plan metadata:** summary and tracking commit follows.

## Decisions Made

- Picker selection and `--content` use the same bounded reader and session-open API.
- User-visible error text stays generic and is shown only after stop, destroy, and owned-buffer cleanup finish.
- The event-loop integration test presents the real panel and alert, cancels/dismisses them through AppKit, and passes generated URLs through the production completion method.

## Deviations from Plan

Added a separate malformed `--content` child-process retry case after reviewing the installed-consumer acceptance criteria. This closes the explicit CLI startup failure/retry proof while preserving the same native reader and production panel completion path.

## Issues Encountered

- An early native CLI retry case inherited the test-only output-allocation failure seam and hung instead of entering the intended malformed-load case. The driver now selects seams by test mode; the targeted `native_open_retry` case and final canonical run both pass.
- The broad caller-title path/bytes prohibition remains flagged for downstream review. Generated sentinel checks pass, but those checks do not resolve the broad prohibition contract.
- The panel was presented and initially canceled through AppKit; test-selected URLs were supplied to the production completion handler by a test driver rather than selected using external accessibility automation.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

The content open/retry path is ready for 07-03. The reported W/A/S/D/F OS-like beeps belong to that plan's native responder-chain and focus behavior; this plan did not claim to fix them. The displayed pixel/palette oracle remains assigned to 07-05.

---
*Phase: 07-silent-interactive-host*
*Completed: 2026-11-03*

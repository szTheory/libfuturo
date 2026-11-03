---
phase: 07-silent-interactive-host
plan: "05"
subsystem: native-host
tags: [appkit, display, palette, geometry, muhtari]

requires:
  - phase: 06-durable-muhtari-progress-and-verification
    provides: Relocated Muhtari profile and installed-consumer route
provides:
  - Immutable host-owned RGBA display surfaces preserving raw INDEX8 snapshots
  - Exact pinned warm NTSC palette with complete source and license notices
  - Actual layer capture, geometry, mailbox and independent pixel-oracle regressions
affects: [07-06, installed-macos-host]

actuals:
  tokens: 21895
  tasks: 2
  commits: 1

tech-stack:
  added: []
  patterns: [immutable display snapshots, nearest aspect-fit geometry, literal pixel oracles]

key-files:
  created:
    - tests/installed-macos-host/LFDisplayAdapter.h
    - tests/installed-macos-host/LFDisplayAdapter.m
    - tests/installed-macos-host/LFDisplayTests.m
    - tests/installed-macos-host/MUHTARI-PALETTE-NOTICES.md
  modified:
    - tests/installed-macos-host/LFHostSession.m
    - tests/installed-macos-host/main.m
    - tests/installed-macos-host/CMakeLists.txt
    - tests/installed-macos-host/run-native-open-retry.sh
    - tests/installed-macos-host/run-native-smoke.sh
    - tests/installed-consumer/relocate-consumer.sh

key-decisions:
  - "Copy the exact pinned Muhtari palette with complete MIT and BSD-3-Clause notices; describe it as an emulator approximation."
  - "Count ordered same-generation layer completions even when newer frames have arrived; reject duplicates and stale generations/sequence numbers."
  - "Keep retry and smoke process cleanup scoped to the current test's unique result path."

patterns-established:
  - "Convert raw INDEX8 snapshots into separately owned immutable opaque RGBA8 surfaces."
  - "Verify literal displayed pixels and backing-pixel geometry from actual layer captures at 1× and 2×."

requirements-completed: [HOST-03, HOST-06]

coverage:
  - id: D1
    description: The native display path maps the exact pinned palette into an immutable RGBA surface while preserving raw bytes and startup pixels; actual captured layer pixels match independent literal expectations.
    requirement: HOST-03
    verification:
      - kind: automated_ui
        ref: "ctest --test-dir build/check/host-debug-build --output-on-failure --verbose -R '^host_display$'"
        status: pass
      - kind: integration
        ref: "./scripts/check.sh — relocated native host passed, including exact host_display marker and actual window presentation"
        status: pass
    human_judgment: false
  - id: D2
    description: Backing-scale geometry preserves the 320:242 raster with centered letterboxing and nearest sampling; delayed main-thread delivery coalesces to the latest immutable frame with one invalidation.
    requirement: HOST-06
    verification:
      - kind: automated_ui
        ref: "ctest --test-dir build/check/host-debug-build --output-on-failure --verbose -R '^host_display$'"
        status: pass
      - kind: integration
        ref: "./scripts/check.sh — local macOS arm64 canonical route, 30/30 CTests and 34/34 required result rows"
        status: pass
    human_judgment: false

# Approximate elapsed time from Plan 07-04 close through the final canonical run.
duration: 34 min
completed: 2026-11-03
status: complete
---

# Phase 7 Plan 05: Independent Native Display Pixels

**The installed host now presents immutable, independently verified palette pixels through its native layer with stable 320:242 geometry.**

## Performance

- **Duration:** about 34 min
- **Started:** 2026-11-03T06:47:30Z (after Plan 07-04 close)
- **Completed:** 2026-11-03T07:21:40Z (final canonical check)
- **Tasks:** 2
- **Files modified:** 11

## Accomplishments

- Added a distinct immutable RGBA8 surface while retaining raw Muhtari INDEX8 snapshots unchanged.
- Copied the exact 256-entry warm NTSC palette from pinned Muhtari source commit `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`, with complete MIT and BSD-3-Clause notices and maintenance ownership.
- Verified literal RGB values, channel order, opaque alpha, startup pixels, row padding and orientation, raw immutability, layer captures at 1× and 2×, aspect/letterbox/downscale/nearest geometry, and delayed-delivery coalescing.
- Fixed completion accounting that discarded valid layer callbacks when a newer frame had already arrived. Same-generation ordered completions now count while duplicate and stale callbacks remain rejected.
- Added bounded, test-scoped LaunchServices result polling and path-free progress diagnostics for native smoke/retry failures.

## Task Commits

Tasks 1 and 2 were committed together because the adapter, native view, mailbox and their registered tests share production files: `ca62df3` (`feat(07-05): verify native display pixels and geometry`).

## Checks Run

- `cmake --build build/check/host-debug-build --parallel 2` — passed after the final callback-accounting fix.
- Focused `native_open_retry` — passed with the retry and presentation markers.
- Focused `native_window_smoke` — passed with actual presentation and close markers.
- Local installed-host suite — 9/9 CTests passed.
- `./scripts/check.sh` — passed locally on macOS arm64: 30/30 CTests, 34/34 required result rows, and relocated save/restart and host evidence routes.

## Decisions and Scope Limits

- The palette is an emulator approximation; tests do not qualify Atari hardware or CRT color accuracy.
- The screenshot showed a black canvas without visible loaded content. The layer capture tests establish that the verified native presentation path displays generated diagnostic pixels when supplied; the canonical installed route also exercises actual content launch and presentation.
- The spec-less HOST-03 presentation assumption remains flagged for Phase 7 verification review. No user-run UAT is needed for these automated checks.
- The selected evidence is local macOS arm64. No hosted CI, hardware, sibling repository operation, publication or release was run.

## Next Phase Readiness

Plan 07-06 can now require this display evidence, the actual native process results, and the remaining relocated-host checks through the canonical fail-closed validator. Phase 8 remains a separate boundary.

---
*Phase: 07-silent-interactive-host*
*Completed: 2026-11-03*

## Self-Check: PASSED

- Summary file and implementation commit are present in the repository.
- The final canonical check and relocated installed-host evidence are recorded above.
- Coverage classification reports both deliverables as automatically covered by passing checks.

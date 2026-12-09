---
phase: 15-local-player-diagnostics
plan: "01"
subsystem: native-macos-host
tags: [objc, diagnostics, file-io, privacy, cmake, appkit]

requires:
  - phase: 14-correlated-replay-and-ci-evidence
    provides: bounded replay evidence writer, metadata-free PNG encoder, SHA-256 helper, and event/frame record shape
provides:
  - bounded private diagnostics writer with JSONL sidecar, atomic finalize, INCOMPLETE marker, and versioned manifest
  - production diagnostics observer seam on LFHostSession plus retained at-open content digest
  - LF_HOST_DIAGNOSTICS and LF_HOST_BUILD_REVISION wiring on all production targets
affects: [15-02, 15-03, 15-04]

tech-stack:
  added: []
  patterns:
    - bounded fail-closed asymmetric-evidence writer (0700 dir / 0600 files, O_EXCL/O_NOFOLLOW)
    - append-only single-write JSONL sidecar with atomic finalize
    - dual-slot observer macro for test replay + production diagnostics

key-files:
  created:
    - src/macos-host/LFHostDiagnostics.h
    - src/macos-host/LFHostDiagnostics.m
    - tests/installed-macos-host/LFHostDiagnosticsTests.m
  modified:
    - src/macos-host/LFHost.h
    - src/macos-host/LFHostSession.m
    - src/macos-host/CMakeLists.txt
    - tests/installed-macos-host/CMakeLists.txt

key-decisions:
  - "Promote the Phase 14 PNG/SHA-256/replay-record mechanics into an always-compiled LF_HOST_DIAGNOSTICS component, not a test seam."
  - "Keep the dual installed-test build free of a test-header change by typing its diagnostics observer slot with the existing test block type."
  - "Record frame `file` as a relative bundle path (frames/core-frame-01.png), never an absolute path."
  - "Retain the content SHA-256 at open even when capture is inactive, so a later Start can identify content without re-reading."

patterns-established:
  - "Diagnostics bundle: manifest.json (status recording until finalize) + INCOMPLETE + events.jsonl while running; events.json + summary.txt + rewritten manifest and no sidecar/marker after clean finalize."
  - "Nil-observer path is structurally inert: no callback, no audio NSData, no allocation."

requirements-completed: [DIAG-01, DIAG-02]

actuals:
  tokens: 21447
  tasks: 2
  commits: 2
  plan_head_before: f279ca2444c857cb5fa5416de01b271b066255c8
  plan_head_after: 621838a8e5e686cb37201a963ba05880921cc7a2

coverage:
  - id: D1
    description: "Bounded private diagnostics writer produces complete-with-frames, complete-zero-frames, and interrupted bundles with the manifest/summary/events/frame shapes, private modes, and all three test injectors."
    requirement: DIAG-01
    verification:
      - kind: unit
        ref: "ctest --test-dir build/macos-player-nes -R '^host_diagnostics$'"
        status: pass
    human_judgment: false
  - id: D2
    description: "Production diagnostics observer seam and at-open content digest compile into the shipped product and installed test host, while ordinary playback with no observer performs no work; the replay contract is unchanged."
    requirement: DIAG-02
    verification:
      - kind: unit
        ref: "ctest --test-dir build/macos-player-nes -R '^host_diagnostics$' (nil-observer idle case)"
        status: pass
      - kind: integration
        ref: "cmake --build build/macos-player-nes --target installed_macos_host libfuturo_player"
        status: pass
      - kind: unit
        ref: "python3 -B tests/installed-macos-host/test_replay_evidence.py (56/56)"
        status: pass
    human_judgment: false

duration: not-measured
completed: 2026-12-09
status: complete
---

# Phase 15 Plan 01: Local Player Diagnostics Foundation Summary

**Always-compiled, off-by-default diagnostics writer and LFHostSession observer seam that turn Phase 14's test-only evidence mechanics into a production capture path, with a private bundle, JSONL sidecar, atomic finalize, and at-open content digest.**

## Performance

- **Duration:** not-measured (no start timestamp captured)
- **Tasks:** 2
- **Files modified:** 7
- **Measured commits:** 2 (`f279ca2..621838a`)

## Accomplishments

- Added `LFHostDiagnostics`, a bounded fail-closed writer that owns bundle creation (`0700`), files (`0600`), the append-only `events.jsonl` sidecar, atomic `events.json`/`summary.txt` publication, the `INCOMPLETE` marker, and the versioned `manifest.json`.
- Bundles are shape-correct for all three writer outcomes: complete-with-frames, complete-zero-frames, and interrupted/recording; the headless test proves each, plus the duration, write-failure, and diagnostics-root injectors.
- Added the production `LFHostSessionEvent` vocabulary and `LFHostDiagnosticsObserver`, widened `LF_HOST_SESSION_OBSERVE` to feed both the replay and diagnostics slots, and kept the nil-observer path inert.
- Retained a one-time SHA-256 digest and bounded byte length of the already-read content on the session at open, regardless of capture state.
- Wired `LFHostDiagnostics.m` into `LF_MACOS_HOST_PRODUCTION_SOURCES` and defined `LF_HOST_DIAGNOSTICS=1` and `LF_HOST_BUILD_REVISION` on the installed test target, the product target, and the standalone product target.

## Task Commits

1. **Task 1: bounded writer and CMake wiring** - `a074b5b` (feat)
2. **Task 2: production observer seam and content digest** - `621838a` (feat)

## Files Created/Modified

- `src/macos-host/LFHostDiagnostics.h` - stop-reason/error enums, writer API, test-only injectors.
- `src/macos-host/LFHostDiagnostics.m` - bounded writer, sidecar, atomic finalize, manifest/summary templates, promoted PNG and SHA-256 helpers.
- `src/macos-host/LFHost.h` - production event vocabulary, observer typedef, setter, retained content identity accessors.
- `src/macos-host/LFHostSession.m` - widened observe macro, diagnostics slot/setter, digest retention, audio-event delivery split.
- `src/macos-host/CMakeLists.txt` - diagnostics source, `LF_HOST_DIAGNOSTICS`, `LF_HOST_BUILD_REVISION`, ImageIO linkage.
- `tests/installed-macos-host/CMakeLists.txt` - `host_diagnostics` target/CTest, diagnostics defines, ImageIO linkage.
- `tests/installed-macos-host/LFHostDiagnosticsTests.m` - headless writer, injector, and nil-observer idle cases.

## Decisions Made

- Reused the Phase 14 frame/summary semantics rather than the scenario-specific schema-2 report validator.
- Kept the diagnostics bundle under the app-owned root and treated `mkdir` collisions with `-2`/`-3` suffixes; never used `NSFileManager` for creation.
- In the dual installed-test build the diagnostics slot is typed with the existing `LFHostSessionObserver` block, avoiding a change to `LFHostSessionTesting.h`.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Added ImageIO framework linkage**
- **Found during:** Task 1 (first `host_diagnostics` link)
- **Issue:** `UTTypePNG` / `CGImageSource*` symbols were unresolved because the new writer uses ImageIO APIs.
- **Fix:** Added `find_library(IMAGEIO_FRAMEWORK ImageIO REQUIRED)` and linked it into `host_diagnostics`, `installed_macos_host`, `libfuturo_player`, and the standalone product target.
- **Files modified:** `src/macos-host/CMakeLists.txt`, `tests/installed-macos-host/CMakeLists.txt`
- **Committed in:** `a074b5b`

**2. [Rule 3 - Blocking] Declared the dual-build observer setter without touching the test header**
- **Found during:** Task 2 (installed test host compile)
- **Issue:** `LFHost.h`'s production typedef is compiled out when `LF_HOST_SESSION_TESTING` is defined, but the plan forbids editing `LFHostSessionTesting.h`.
- **Fix:** Typed the dual-build `_diagnosticsObserver` ivar/setter with `LFHostSessionObserver` and declared the setter in the test file's local category; the product build still gets the `LFHost.h` declaration.
- **Files modified:** `src/macos-host/LFHostSession.m`, `tests/installed-macos-host/LFHostDiagnosticsTests.m`
- **Committed in:** `621838a`

**3. [Adjustment] Idle case exercises the input emission site**
- **Found during:** Task 2
- **Issue:** Driving an advance-finished callback requires an opened core and fixture, which the headless writer unit target does not link.
- **Fix:** The idle case installs a diagnostics observer, proves the widened macro delivers an input-received event, clears the observer, and proves no further callback fires. The advance-finished `NSData` deferral is structural (`LF_HOST_SESSION_HAS_OBSERVER`).
- **Files modified:** `tests/installed-macos-host/LFHostDiagnosticsTests.m`
- **Committed in:** `621838a`

---
**Total deviations:** 2 auto-fixed blocking, 1 test-scope adjustment
**Impact on plan:** No behavior or scope change; all deviations keep the declared public writer/observer contract.

## Issues Encountered

- The existing CMake build directory needed an explicit `cmake -S tests/installed-macos-host -B build/macos-player-nes` reconfigure before the new target was generated. No product change.

## Known Stubs

None. The frame `file` field is intentionally a relative bundle path (`frames/core-frame-01.png`); it contains no user content path or filename.

## Next Phase Readiness

- Plan 15-02 can install an app-side `LFHostDiagnosticsObserver`, pass the session's retained `contentDigest`/`contentByteLength` to the writer, and drive frames on the locked cadence.
- Plan 15-03 can validate the emitted manifest, summary, events, frames, and three bundle shapes against this writer's output.

---
*Phase: 15-local-player-diagnostics*
*Completed: 2026-12-09*

## Self-Check: PASSED

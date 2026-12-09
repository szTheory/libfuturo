---
phase: pal-host-runtime-and-presentation
plan: "01"
subsystem: api
tags: [macos, objective-c, muhtari-api-8, pal, testing]

requires: []
provides:
  - API 8 PAL host build configuration bound to the existing pinned package prefix
  - PAL profile validation, profile-derived frame bounds, and rational frame scheduling
  - PAL session, timing, and cleanup checks through the public API consumer
affects: [01-02, 01-03, PAL-04, PAL-08]

actuals:
  tokens: null # Not measured; the no-Git boundary prevented diff-based sizing.
  tasks: 3
  commits: 0

tech-stack:
  added: []
  patterns:
    - Profile metadata drives session geometry, input mask, audio capacity, and timing.
    - PAL tests use a generated diagnostic fixture and the installed public API.

key-files:
  created:
    - scripts/check-macos-player-pal.sh
  modified:
    - src/macos-host/CMakeLists.txt
    - src/macos-host/LFDisplayAdapter.h
    - src/macos-host/LFDisplayAdapter.m
    - src/macos-host/LFHostSession.m
    - tests/installed-consumer/muhtari_pal.c
    - tests/installed-macos-host/CMakeLists.txt
    - tests/installed-macos-host/LFHostTests.m
    - tests/installed-macos-host/LFHostTimingTests.m

key-decisions:
  - "Keep the API 7 NTSC player separate; this host build selects API 8 PAL at the package boundary."
  - "Use the existing pinned API 8 cache and prefix; do not run the Git-dependent canonical route under the no-Git boundary."

patterns-established:
  - "PAL session output dimensions and cadence are read from validated profile metadata."
  - "Generated PAL diagnostic bytes stay in the ignored build tree and are not bundled as game content."

requirements-completed: [PAL-04]

coverage:
  - id: D1
    description: "PAL profile metadata controls host validation, 320×292 frame bounds, and rational cadence."
    requirement: PAL-04
    verification:
      - kind: integration
        ref: "./scripts/check-macos-player-pal.sh --tests 'host_pal_(session|timing)'"
        status: pass
    human_judgment: false
  - id: D2
    description: "Session-level PAL failure, replacement, retry, stop, and cleanup paths are covered."
    verification:
      - kind: integration
        ref: "host_pal_session and host_pal_timing"
        status: pass
    human_judgment: false

duration: not-recorded
completed: 2026-11-19
status: complete
---

# Plan 01: PAL host runtime and profile scheduling

**The PAL host now validates API 8 profile metadata and schedules frames from the PAL rational cadence.**

## Accomplishments

- Added an isolated PAL host configure/build/test entry point that binds the host to the existing API 8 package prefix and generates a build-only diagnostic fixture.
- Made session validation, frame allocation, display-surface dimensions, input masking, and deadline calculations follow the selected profile.
- Added PAL profile refusal, cleanup/reopen, replacement, failed-load, advance-failure, exact cadence-boundary, and overdue-recovery coverage.
- Preserved the existing API 7 host as the regression control.

## Verification

- The PAL runner passed its shell syntax check.
- `./scripts/check-macos-player-pal.sh --configure` — passed against the existing API 8 cache/prefix; generated a 16,512-byte PAL diagnostic fixture and compiled the PAL session/timing targets.
- `./scripts/check-macos-player-pal.sh --tests 'host_pal_(session|timing)'` — passed, 2/2.
- `./scripts/check-macos-player-pal.sh --build` — passed, 2/2 focused PAL tests. The script explicitly reported the canonical API 8 route as unrun.
- `./scripts/check-macos-player-pal.sh --docs` — passed.
- API 7 `host_tracer` — passed against the existing API 7 build.
- API 7 `host_timing` — passed, 1/1 in one bounded run outside the restricted sandbox. Its initial in-sandbox abort occurred while AVFAudio created a player node and was environment-specific.

## Deviations and remaining limits

- The plan's canonical `check-muhtari-api8.sh` source/relocation route was not run because it invokes Git and the maintainer's no-Git boundary remains active. The host checks used the existing package prefix whose cached metadata identifies API 8, Muhtari 0.12.0, and source revision `363b2e…`; this does not independently qualify the source identity or relocation route.
- The PAL-specific CMake selection and explicit-size display-surface overload were added as necessary support, so `src/macos-host/CMakeLists.txt` and `LFDisplayAdapter.{h,m}` are additional changed files beyond the original plan list.
- Session-level cleanup is covered. App-level LaunchServices close/quit verification remains for the product-host work; PAL-08 is therefore not marked complete at the milestone requirement level yet.
- No Git commands, commits, app installs, hosted CI, releases, or sibling-repository operations were performed.

## Next plan readiness

Plan 01-02 can proceed using the configured PAL host build and validated profile capacity. It must add the 962/963 PAL and 801/802 API 7 audio boundaries; the missing canonical source/relocation evidence remains explicitly open.

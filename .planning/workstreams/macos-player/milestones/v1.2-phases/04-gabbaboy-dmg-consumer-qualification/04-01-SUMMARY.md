---
phase: 04-gabbaboy-dmg-consumer-qualification
plan: "01"
subsystem: testing
tags: [gabbaboy, dmg, cmake, ctest, macos, installed-consumer]

# Dependency graph
requires: []
provides:
  - Fresh exact-pin source-consumer proof for the selected GabbaBoy DMG profile
  - Relocated installed-consumer proof with package identity and effective path denial
  - Hash-bound Phase 4 qualification report and retained local raw evidence
affects: [05-a78-and-dmg-in-one-macos-player]

# Actuals
actuals:
  tokens: 9000
  tasks: 3
  commits: 3

# Tech tracking
tech-stack:
  added: []
  patterns:
    - Bind source and installed consumer evidence to a current effective-input fingerprint
    - Rehash locally retained artifacts before changing requirement status

key-files:
  created:
    - .planning/workstreams/macos-player/phases/04-gabbaboy-dmg-consumer-qualification/04-QUALIFICATION.md
    - .planning/workstreams/macos-player/phases/04-gabbaboy-dmg-consumer-qualification/evidence/source-route.json
    - .planning/workstreams/macos-player/phases/04-gabbaboy-dmg-consumer-qualification/evidence/qualification-manifest.json
  modified:
    - .planning/workstreams/macos-player/REQUIREMENTS.md

key-decisions:
  - "Used the exact current source-input tree and recorded its commit and fingerprint before configuring."
  - "Retried the installed route only after diagnosing the outer runner's nested-sandbox restriction; source and fixture inputs stayed unchanged."

patterns-established:
  - "Every manifest artifact has a unique safe relative path and an independently checked SHA-256."
  - "The installed consumer proves path denial in its child process while the moved package remains readable."

requirements-completed: [QUAL-01, VERIFY-04]
coverage:
  - id: D1
    description: "Fresh selected-pin DMG source route and moved installed package are bound to one source/build/profile identity, with package/result negative controls."
    requirement: QUAL-01
    verification:
      - kind: integration
        ref: "ctest --test-dir $BUILD_DIR -R '^gabbaboy_source_(session|input_stop|battery_media)$' --verbose --output-on-failure --output-junit $RUN_ROOT/source.junit.xml"
        status: pass
      - kind: integration
        ref: "ctest --test-dir $BUILD_DIR -R '^gabbaboy_installed_consumer$' --verbose --output-on-failure --output-junit $RUN_ROOT/relocation-retry.junit.xml; installed report: evidence/qualification-manifest.json"
        status: pass
      - kind: other
        ref: "python3 $RUN_ROOT/verify-qualification.py .planning/workstreams/macos-player/phases/04-gabbaboy-dmg-consumer-qualification/evidence/qualification-manifest.json"
        status: pass
    human_judgment: false
  - id: D2
    description: "The independently checked generated DMG MBC1 battery fixture passes input, video, stereo PCM and RAM observations through source and relocated installed consumers."
    requirement: VERIFY-04
    verification:
      - kind: other
        ref: "Independent Python stdlib check of dmg-mbc1-battery.gb bytes, header tuple, extent and SHA-256; evidence/source-route.json"
        status: pass
      - kind: integration
        ref: "Focused source CTest positives and four fault controls; relocation report records all 41 installed cases and checkout/build/stage read denials."
        status: pass
    human_judgment: false

# Metrics
duration: 31min
completed: 2026-11-20
status: complete
---

# Phase 4: GabbaBoy DMG Consumer Qualification Summary

**Fresh source and relocated installed consumers pass for the pinned GabbaBoy DMG profile.**

## Performance

- **Duration:** 31 minutes
- **Started:** 2026-11-20T00:54:44Z
- **Completed:** 2026-11-20T01:25:35Z
- **Tasks:** 3
- **Files added or changed by this plan:** 4 tracked files, plus the two verified requirement statuses

## Accomplishments

- Configured a fresh Darwin/arm64 build for GabbaBoy 0.3.0 at `a3f3390451f9a893aa47475f15a722ada86daaa6` and captured the effective source fingerprint, toolchain, build ID, and consumer executable hash.
- Independently checked the generated 32 KiB DMG MBC1 battery fixture and passed the focused source consumer and four oracle/package/result controls.
- Passed the relocated SDK consumer's full 41-case result set, verified its package and binary hashes, and proved checkout, source-build, and original-stage reads were denied to the child.
- Preserved the full artifact inventory and demonstrated that digest substitution and removal of a required manifest row are both rejected.

## Task Commits

1. **Task 1: Build the pinned source and prove the selected DMG session** — no tracked files; raw build and CTest evidence is retained under `build/macos-player-qualification/libfuturo-macos-player-04.kvV03vgb/`.
2. **Task 2: Run the fault controls and prove the moved installed SDK** — `e3e224f`.
3. **Task 3: Preserve the verified proof and close the Phase 4 gate** — `01ba5f5`.

## Files Created or Modified

- `04-QUALIFICATION.md` — scope, identities, route results, retry diagnosis, and evidence links.
- `.planning/workstreams/macos-player/phases/04-gabbaboy-dmg-consumer-qualification/evidence/source-route.json` — source and installed route identities and observations.
- `.planning/workstreams/macos-player/phases/04-gabbaboy-dmg-consumer-qualification/evidence/qualification-manifest.json` — 62 hash-bound evidence artifacts and requirement gate result.
- `REQUIREMENTS.md` — marks only `QUAL-01` and `VERIFY-04` complete.

## Decisions Made

Followed the accepted Phase 4 scope and the existing public source and installed-consumer harnesses. No product source files were changed.

## Deviations and Issues Encountered

- The first relocation attempt stopped before downstream execution because the outer command runner prevented nested `sandbox-exec`. After preserving its diagnostic and identifying the restriction, the same route passed with the outer restriction lifted; the test's own sandbox enforced all three denials.
- A temporary sidecar writer initially targeted the ROM pathname. The source consumer re-emitted the fixture from the unchanged build, and the final raw image was independently rechecked against the expected header and digest.
- CMake stored the compiler cache entry as a `STRING`; the evidence parser was adjusted to check unique cache values rather than assume a cache type.

## Issues Encountered

No source, fixture, package, oracle, or installed-isolation failures remained after the diagnosed same-input retry.

## User Setup Required

None.

## Next Phase Readiness

Phase 4 passed and `QUAL-01` plus `VERIFY-04` are complete. Phase 5 may now integrate the verified DMG route into the shared macOS player. Keep the work limited to the accepted A78/DMG profile-aware app, fixed DMG keyboard map, and native full-screen scope.

## Self-Check: PASSED

- Final manifest verifier passed: 62 expected paths, source/build/fixture identities, four controls, 41 nested installed cases, two distinct arm64 consumer binaries, and all three path denials.
- The changed-digest and missing-required-row mutations each exited nonzero.
- The installed-route pair validator accepted the retained report.
- `git diff --check` passed for the workstream planning changes.

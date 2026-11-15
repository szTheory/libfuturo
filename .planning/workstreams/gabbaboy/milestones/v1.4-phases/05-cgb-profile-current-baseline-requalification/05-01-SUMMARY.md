---
phase: 05-cgb-profile-current-baseline-requalification
plan: 01
subsystem: testing
tags: [gabbaboy, cgb, source-consumer, cmake, ctest]
requires:
  - phase: 04-dmg-mbc5-battery-save-consumer-proof
    provides: Existing public consumer, DMG behavior, and GabbaBoy integration patterns.
provides:
  - A source-built public CGB consumer path for native-CGB and DMG-compatibility generated fixtures.
  - Required source CTests for CGB session, refusal preservation, and output boundaries.
affects: [05-02-installed-consumer, 05-03-qualification, gabbaboy-cgb]
actuals:
  tokens: 15064
  tasks: 2
  commits: 2
plan_head_before: e69f64479a602bfe6059dd21adb06225c256744d
plan_head_after: e7f77b58c17d4874ffa071dcb71857bd54cf4e32
tech-stack:
  added: []
  patterns: [header-selected CGB mode through the public consumer, independent literal RGB24 oracle, caller-span sentinels for refusal checks]
key-files:
  created: []
  modified:
    - CMakeLists.txt
    - src/gabbaboy_adapter.c
    - src/libfuturo_internal.h
    - tests/installed-consumer/gabbaboy_fixture.h
    - tests/installed-consumer/gabbaboy_oracle.h
    - tests/installed-consumer/gabbaboy_session.c
key-decisions:
  - "Keep the CGB profile optional/default-off and let the ROM header select native or compatibility behavior."
patterns-established:
  - "Source CGB scenarios exercise the public lf_* consumer boundary and are required CTests."
  - "Independent expected pixels and sentinel spans prove output placement and refusal preservation."
requirements-completed: [PROFILE-09, CONTENT-03, OUTPUT-04, REFUSAL-01]
coverage:
  - id: D1
    description: Public source consumer reports the CGB profile contract and runs a generated native-CGB session.
    requirement: PROFILE-09
    verification:
      - kind: integration
        ref: "ctest --test-dir build/check --output-on-failure --no-tests=error -R '^gabbaboy_cgb_source_session$'"
        status: pass
    human_judgment: false
  - id: D2
    description: Generated ROM headers select native-CGB or DMG-compatibility behavior, and rejected replacement preserves the live guest.
    requirement: CONTENT-03
    verification:
      - kind: integration
        ref: "ctest --test-dir build/check --output-on-failure --no-tests=error -R '^gabbaboy_cgb_source_(session|refusals|boundaries)$'"
        status: pass
    human_judgment: false
  - id: D3
    description: Fixture output, RGB24 literals, audio/video capacity, stride, arithmetic, and padding boundaries pass in source consumers.
    requirement: OUTPUT-04
    verification:
      - kind: integration
        ref: "gabbaboy_cgb_source_session, gabbaboy_cgb_source_refusals, gabbaboy_cgb_source_boundaries"
        status: pass
    human_judgment: false
  - id: D4
    description: Invalid content, unsupported operations, and invalid output spans refuse while preserving guest state and caller spans where specified.
    requirement: REFUSAL-01
    verification:
      - kind: integration
        ref: "ctest --test-dir build/check --output-on-failure --no-tests=error -R '^gabbaboy_cgb_source_(session|refusals|boundaries)$'"
        status: pass
    human_judgment: false
duration: 27min
completed: 2026-11-15
status: complete
---

# Phase 05 Plan 01: Source CGB Tracer and Boundary Coverage Summary

**The current-source public consumer now exercises the pinned CGB profile with both generated ROM-header modes, independent pixel expectations, and bounded refusal/output checks.**

## Performance

- **Duration:** 27 min
- **Started:** 2026-11-15T06:44:16Z
- **Completed:** 2026-11-15T07:10:58Z
- **Tasks:** 2
- **Files modified:** 6

## Accomplishments

- Restored and traced the CGB-CPU-E profile through public source-consumer calls, checking profile metadata, frame/input behavior, RGB24 pixels, and stereo audio.
- Added required source CTests for native-CGB and DMG-compatibility fixtures, refusal/replacement preservation, and output boundaries.
- Isolated the short-audio-capacity case by making video capacity valid, so the 1607-scalar rejection is tested independently.

## Task Commits

Each task was committed atomically:

1. **Task 1: Trace one native-CGB session through the public source consumer** - `b434818` (`feat`)
2. **Task 2: Complete CGB refusal and output-boundary coverage in source consumers** - `e7f77b5` (`test`)

**Plan metadata:** included in the final plan documentation commit.

## Files Created/Modified

- `src/gabbaboy_adapter.c` - Adds current-source CGB profile selection, metadata, load probing, and RGB24 output handling.
- `src/libfuturo_internal.h` - Declares the internal CGB adapter interface.
- `tests/installed-consumer/gabbaboy_fixture.h` - Adds the fixture builders needed by the CGB source scenarios.
- `tests/installed-consumer/gabbaboy_oracle.h` - Adds independent generated-fixture RGB24 expectations.
- `tests/installed-consumer/gabbaboy_session.c` - Exercises public CGB sessions, refusals, and boundary behavior.
- `CMakeLists.txt` - Registers the required source CGB tests and their evidence markers.

## Decisions Made

- Keep the profile optional/default-off, with ROM headers selecting native-CGB versus compatibility behavior and no host mode switch.
- Leave the installed-consumer and canonical route to later plans; this plan establishes source-level evidence only.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Missing Critical Functionality] Added the omitted CGB fixture-builder hunks required by the source consumer.**
- **Found during:** Task 1
- **Issue:** The declared plan file list omitted `tests/installed-consumer/gabbaboy_fixture.h`, but the planned source CGB tests require its generated fixture builder and the committed baseline did not contain it.
- **Fix:** Included only the native-CGB fixture-builder hunk in Task 1 and the compatibility fixture-builder hunk in Task 2; unrelated dirty hunks in that file remain unstaged.
- **Files modified:** `tests/installed-consumer/gabbaboy_fixture.h`
- **Verification:** The source session test and all three source CGB CTests passed.
- **Committed in:** `b434818` and `e7f77b5`.

**Total deviations:** 1 auto-fixed (Rule 2).
**Impact on plan:** Required fixture setup was added without changing public API, dependency pins, or unrelated worktree changes.

## Verification

- Passed configure/build/source tracer: `cmake -S . -B build/check -DCMAKE_BUILD_TYPE=Debug -DCMAKE_C_COMPILER="$(xcrun --find clang)" -DCMAKE_OSX_ARCHITECTURES=arm64 -DCMAKE_OSX_SYSROOT="$(xcrun --show-sdk-path)" -DFETCHCONTENT_QUIET=OFF -DLIBFUTURO_ENABLE_MUHTARI=ON -DLIBFUTURO_ENABLE_GABBABOY=ON && cmake --build build/check --target gabbaboy_source_consumer --parallel 2 && ctest --test-dir build/check --output-on-failure --no-tests=error -R '^gabbaboy_cgb_source_session$'` (1/1 passed).
- Passed tracer feedback rerun after Task 1 commit: build plus `gabbaboy_cgb_source_session` (1/1 passed).
- Passed Task 2 build and `ctest --test-dir build/check --output-on-failure --no-tests=error -R '^gabbaboy_cgb_source_(session|refusals|boundaries)$'` (3/3 passed).
- Passed `git diff --check` for the scoped plan changes.
- Did not run `scripts/check.sh` or the downstream installed-consumer route; they are outside this plan and remain for subsequent phase plans.

## Issues Encountered

- The fixture-builder omission would prevent the planned CGB source consumer from building against the committed baseline; the minimal required fixture hunks resolved it.
- The user's downstream preflight failure details were not available here. The missing fixture builder can explain a clean-source CGB consumer compile/link failure. The separately recorded installed-test inventory mismatch (19 produced versus 16 expected) is not explained by this fixture omission and is scheduled for Plan 05-02.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

Source CGB consumer evidence is committed and ready for Plan 05-02's relocated installed-consumer qualification. Keep its path-isolation and identity checks separate from these source results.

---
*Phase: 05-cgb-profile-current-baseline-requalification*
*Completed: 2026-11-15*

## Self-Check: PASSED

- Summary file exists at the plan output path.
- Task commits `b434818` and `e7f77b5` are ancestors of the current HEAD.
- Scoped source diff passes `git diff --check`.

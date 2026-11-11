---
phase: 01-pal-public-consumer-proof
plan: 01
subsystem: api
tags: [muhtari, api8, pal, public-consumer, c]

# Dependency graph
requires: []
provides:
  - API 8 Muhtari PAL profile routing through the existing public API.
  - Public generated-fixture consumer with full-frame and literal PAL PCM oracle checks.
  - API 7 NTSC adapter creation compatibility.
affects: [01-02, 01-03, canonical-api8-route]

# Actuals use the measured realized diff (characters / 4).
actuals:
  tokens: 10987
  tasks: 2
  commits: 4
plan_head_before: 5b676bbe60feb9316bb3c0e901dd3f8bc92c7588
plan_head_after: 610373ebc1614c4a81d40e705edd14322ecdaa01
commits: 4

# Tech tracking
tech-stack:
  added: []
  patterns:
    - Preserve the existing NTSC create helper and route selected API 8 profiles through a separate internal entry point.
    - Keep fixture-specific PAL output literals and cadence derivation in a public-consumer oracle header.

key-files:
  created:
    - tests/installed-consumer/muhtari_pal_oracle.h
    - .planning/workstreams/core-profiles/phases/01-pal-public-consumer-proof/01-01-01-red-evidence.json
  modified:
    - CMakeLists.txt
    - src/libfuturo_internal.h
    - src/muhtari_adapter.c
    - src/synthetic.c
    - tests/installed-consumer/muhtari_fixture.h
    - tests/installed-consumer/muhtari_pal.c

key-decisions:
  - "Carry the selected Muhtari profile identity into adapter creation and retain the legacy NTSC create helper for API 7 callers."
  - "Keep PAL snapshot capability unsupported and assert reproducibility only across fresh sessions."

patterns-established:
  - "Profile identity is adapter state used consistently for configuration, region, metadata, allocation, and advance behavior."
  - "The PAL consumer uses only public lf_* calls and project-generated fixture bytes."

requirements-completed:
  - PROFILE-01
  - PROFILE-02

coverage:
  - id: D1
    description: "A public API 8 caller can select the PAL profile and PAL joystick-default configuration and observe the exact pinned release identity and PAL metadata."
    requirement: PROFILE-01
    verification:
      - kind: integration
        ref: "./scripts/check-muhtari-api8.sh --focus profile (3/3 passed: PAL, NTSC profile, package modes)"
        status: pass
    human_judgment: false
  - id: D2
    description: "The generated project-owned A78 fixture produces all PAL video rows and literal PCM points with the first partial output, steady cadence carry, input sampling, and fresh-session repeatability checked through public calls."
    requirement: PROFILE-02
    verification:
      - kind: integration
        ref: "./scripts/check-muhtari-api8.sh --focus fixture (3/3 passed: PAL oracle consumer, fixture boundary, oracle controls)"
        status: pass
    human_judgment: false
  - id: D3
    description: "The existing API 7 NTSC path and API 8 NTSC selectors remain intact alongside PAL routing."
    verification:
      - kind: integration
        ref: "./scripts/check-muhtari-api8.sh --focus profile; muhtari_api8_profile and muhtari_api8_package_modes passed"
        status: pass
      - kind: integration
        ref: "build/check/ctest-results.junit.xml#muhtari_guest_limit (passed)"
        status: pass
    human_judgment: false

# Metrics
duration: 46min
completed: 2026-11-11
status: complete
---

# Phase 01 Plan 01: PAL Public Consumer Proof Summary

**API 8 Muhtari PAL profile routing with a generated-fixture video, PCM cadence, and input oracle through the public consumer boundary.**

## Performance

- **Duration:** 46 minutes
- **Started:** 2026-11-11T18:01:17Z
- **Completed:** 2026-11-11T18:47:12Z
- **Tasks:** 2
- **Files modified:** 8 (seven implementation/consumer files and the RED evidence record)

## Accomplishments

- Added the distinct API 8 `muhtari-pal-v1` profile and `muhtari-pal-joystick-default` route while retaining API 8 NTSC selectors and the API 7 NTSC adapter entry point.
- Routed PAL identity through profile lookup, configuration, instance creation, load, metadata, and advance. PAL reports 320x292 INDEX8, 3546894/71051 cadence, 48000/1 mono S16 audio, and a 962-sample maximum; snapshot support remains refused.
- Added a public-only fixture consumer that checks every pixel across 292 rows, output bounds, input sampling, and literal PCM points across six frames and two fresh sessions. The fixture oracle checks the 960-sample first interval and observed 961/962-sample cadence with carried remainder.

## Task Commits

1. **Task 01-01-01 RED:** `1e6f2b6` — added the failing PAL public profile contract and retained its JUnit evidence.
2. **Task 01-01-01 GREEN:** `e121034` — routed selected API 8 profiles through the Muhtari adapter.
3. **API 7 compatibility correction:** `386d05f` — preserved the existing NTSC create helper and scoped the API 8 routing helper.
4. **Task 01-01-02:** `610373e` — added the generated-fixture PAL video and PCM cadence oracle consumer.

## TDD Evidence

- **Task 01-01-01 RED:** `./scripts/check-muhtari-api8.sh --focus profile` failed on the intended PAL `lf_get_profile` assertion (`LF_INVALID_ARGUMENT`) while the existing NTSC contract passed. The captured record is `01-01-01-red-evidence.json`; `gsd_run check tdd-red-evidence` returned `RED_EVIDENCE_OK`.
- **Task 01-01-01 GREEN:** the public profile route passed the focused profile check after profile-aware routing was implemented.
- **Task 01-01-02:** no separate RED commit was created. The profile-aware runtime load and advance path was already present from Task 01-01-01 GREEN so the selected profile remained consistent through the consumer lifecycle. The expanded fixture oracle then passed on its first focused run. No behavior was removed to manufacture another failure.

## Checks

- `./scripts/check-muhtari-api8.sh --focus fixture` — passed 3/3 after the final consumer correction, including PAL video/PCM cadence, fixture boundaries, and oracle negative controls.
- `./scripts/check-muhtari-api8.sh --focus profile` — passed 3/3 after the final consumer correction, including PAL, API 8 NTSC, and API 7/default-off package modes.
- `muhtari_guest_limit` from the full CTest run — passed; the API 7 boundary target compiled and ran successfully.
- Isolated `ctest --test-dir build/check --output-on-failure -R '^instrumentation_scope$'` — passed 1/1 in 8.75 seconds.
- `git diff --check` — passed before the task commits.
- The full `./scripts/check.sh` run with host AudioToolbox access still exited 1: 39/40 CTests passed and required-result validation reported 51 required rows with one failure. `instrumentation_scope` reached its 15-second timeout in the full run; its isolated retry passed. The installed macOS host route and `process_tree_cleanup` both passed in the host-access run. The initial sandboxed full run could not construct `AVAudioPlayerNode`; the read-only outside-sandbox component probe returned 134, and no host test was changed or weakened.

## Files Created/Modified

- `src/libfuturo_internal.h`, `src/synthetic.c`, and `src/muhtari_adapter.c` — carry PAL profile selection internally while preserving the NTSC creation helper.
- `tests/installed-consumer/muhtari_pal.c` — public API PAL metadata, fixture session, video/PCM, bounds, input, and fresh-session assertions.
- `tests/installed-consumer/muhtari_pal_oracle.h` — fixture-specific pixel, sample-count, and PCM literals derived from the pinned Muhtari v0.12.0 public API.
- `tests/installed-consumer/muhtari_fixture.h` — clarifies that the selected LibFuturo profile supplies the explicit region override.
- `CMakeLists.txt` — registers the PAL consumer in the profile and fixture focused groups.
- `01-01-01-red-evidence.json` — validated evidence for the planned PAL selector RED test.

## Decisions Made

The selected Muhtari profile remains internal runtime state so metadata and configuration cannot relabel an NTSC instance. The existing API 7 create helper delegates to the NTSC profile, preserving its internal call contract. PAL snapshot support remains unsupported, and repeatability is asserted only across fresh sessions.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking issue] Preserved API 7 adapter creation during API 8 profile routing**

- **Found during:** Task 01-01-01 after the API 7 boundary target was rebuilt.
- **Issue:** Replacing the internal create signature with a profile parameter broke existing API 7 callers and made an API 8-only helper unused in the API 7 test build.
- **Fix:** Kept the legacy NTSC helper and introduced a separate profile-aware helper used by the dispatcher; guarded the API 8 profile selector helper.
- **Files modified:** `src/libfuturo_internal.h`, `src/muhtari_adapter.c`, `src/synthetic.c`.
- **Verification:** The full run built and passed `muhtari_guest_limit`; final API 8 profile and fixture-focused runs passed 3/3 each.
- **Committed in:** `386d05f`.

**2. [Rule 1 - Bug] Made PAL consumer assertions fail the process**

- **Found during:** Task 01-01-02 consumer review.
- **Issue:** The shared `fail()` helper printed the assertion but returned success, allowing a regression to appear green.
- **Fix:** Return a nonzero status from the failure helper.
- **Files modified:** `tests/installed-consumer/muhtari_pal.c`.
- **Verification:** Final `--focus fixture` and `--focus profile` runs passed their PAL consumer tests and surrounding controls.
- **Committed in:** `610373e`.

**Total deviations:** 2 auto-fixed (one API compatibility correction and one test-harness correctness fix).
**Impact on plan:** Both fixes preserve the planned public contract and make API 7 and PAL test results reliable; no dependency or public ABI change was introduced.

## Issues Encountered

The restricted sandbox exposed no registered AudioToolbox components, causing the installed host child to abort before playback and the dependent process-tree route to fail. A read-only host-access probe returned 134 components. The unchanged canonical run outside the sandbox passed both affected routes. Its only remaining failure was the unrelated `instrumentation_scope` timeout, which passed in an isolated 8.75-second retry. The full canonical command therefore remains recorded as failed; the two plan-mandated focused API 8 commands passed after the last change.

The generic `.git/gsd-plan-head-before-01-01` file points to an older default-workstream plan from October 31. For this workstream, the measured plan baseline is the actual parent of its first task commit, `5b676bbe60feb9316bb3c0e901dd3f8bc92c7588`; four plan commits lead to `610373ebc1614c4a81d40e705edd14322ecdaa01`. The 10,987-token actual is measured from the 43,948-character diff across this plan's eight changed/evidence files, excluding the unrelated history.

## User Setup Required

None.

## Next Phase Readiness

Plan 01-01 is complete. Plans 01-02 and 01-03 remain pending and were not started. No user action is needed for this plan; the orchestrator can dispatch the next reviewed plan within Phase 1. Native Linux and hosted qualification remain assigned to Phase 2 and are not claimed here.

## Self-Check: PASSED

- Summary and RED evidence files exist.
- All four plan commits are ancestors of the current HEAD.
- `git diff --check` passes.

*Phase: 01-pal-public-consumer-proof*
*Completed: 2026-11-11*

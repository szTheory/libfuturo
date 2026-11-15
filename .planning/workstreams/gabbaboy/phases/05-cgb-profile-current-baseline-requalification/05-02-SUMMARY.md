---
phase: 05-cgb-profile-current-baseline-requalification
plan: 02
subsystem: testing
tags: [gabbaboy, cgb, installed-consumer, ctest, result-validation]
requires:
  - phase: 05-cgb-profile-current-baseline-requalification
    provides: Source CGB consumer scenarios, generated fixtures, and public output oracles.
provides:
  - Relocated installed-consumer registration for native-CGB and DMG-compatibility scenarios.
  - CGB source/installed result and fixture identity requirements in the canonical validator.
  - A consistent 19-test installed marker with a negative control for stale 16-test evidence.
affects: [05-03-final-qualification, gabbaboy-cgb]
actuals:
  tokens: 4588
  tasks: 2
  commits: 2
plan_head_before: c5189cef3220d5b61e93a920e5fe1a0f16583de7
plan_head_after: 8d3ef190a27b31fd65a99debcece4453922b4051
tech-stack:
  added: []
  patterns: [identity-bound relocated consumer evidence, required installed CTest inventory controls]
key-files:
  created: []
  modified:
    - tests/installed-consumer/CMakeLists.txt
    - tests/installed-consumer/relocate-gabbaboy.sh
    - cmake/ValidateGabbaBoyResults.cmake
    - scripts/check.sh
    - tests/gabbaboy_result_controls.cmake
key-decisions:
  - "Keep installed CGB tests and identity requirements in the existing relocation and result-validation route."
  - "Use the current 19-case inventory as the installed marker and reject the stale 16-case marker."
patterns-established:
  - "The relocated consumer stages generated fixture headers with digest provenance before configuring the moved package."
  - "A short installed preflight must prove checkout and the absolute source build path are denied to the child process."
requirements-completed: [CONS-05, COMPAT-05, CHECK-01]
coverage:
  - id: D1
    description: "The relocated consumer stages the MBC5 fixture header, registers the installed CGB scenarios, and preserves checkout/build denial evidence."
    requirement: CONS-05
    verification:
      - kind: integration
        ref: "bash tests/installed-consumer/relocate-gabbaboy.sh --preflight-mbc5 build/check"
        status: pass
      - kind: other
        ref: "cmake -DLIBFUTURO_SOURCE_DIR=\"$PWD\" -P tests/gabbaboy_result_controls.cmake"
        status: pass
    human_judgment: false
  - id: D2
    description: "The validator requires CGB source and installed results and keeps the existing compatibility inventory mandatory."
    requirement: COMPAT-05
    verification:
      - kind: other
        ref: "cmake -DLIBFUTURO_SOURCE_DIR=\"$PWD\" -P tests/gabbaboy_result_controls.cmake"
        status: pass
    human_judgment: false
  - id: D3
    description: "The canonical route accepts its 19-test installed marker and its result controls reject the stale 16-test count."
    requirement: CHECK-01
    verification:
      - kind: other
        ref: "cmake -DLIBFUTURO_SOURCE_DIR=\"$PWD\" -P tests/gabbaboy_result_controls.cmake"
        status: pass
      - kind: other
        ref: "bash -n scripts/check.sh && sh -n tests/installed-consumer/relocate-gabbaboy.sh"
        status: pass
    human_judgment: false
duration: 26min
completed: 2026-11-15
status: complete
---

# Phase 5 Plan 2: Relocated Installed CGB Consumer Evidence Summary

**The relocated consumer now stages the required fixtures, requires all three installed CGB scenarios, and binds route evidence to the 19-test inventory.**

## Performance

- **Duration:** 26 min
- **Started:** 2026-11-15T07:15:00Z
- **Completed:** 2026-11-15T07:40:43Z
- **Tasks:** 2
- **Files modified:** 5

## Accomplishments

- Staged and digest-checked `gabbaboy_mbc5_fixture.h` in the scratch consumer source, alongside the generated CGB and compatibility fixtures.
- Registered installed CGB session, refusal, and boundary CTests and required their route-local markers and current source/core/fixture identities.
- Corrected the canonical installed-result marker to 19 and added result controls proving that 16 is rejected while the existing 19-test inventory passes.
- Normalized a relative build argument before constructing the child deny profile, so the isolation probe checks the actual live build path after the script changes into scratch.

## Task Commits

Each task was committed atomically:

1. **Task 1: Exercise both CGB fixtures through the relocated installed consumer** — `0819f96`
2. **Task 2: Require identity-bound CGB results and reconcile the installed count** — `8d3ef19`

## Decisions Made

- Keep CGB installed tests and identity requirements in the existing relocation/report route; do not add CI jobs or a second inventory file.
- Use the current 19-case installed inventory as the route marker and reject the stale 16-case value.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Missing Critical Functionality] Ensure the relocation deny profile targets the actual build directory.**
- **Found during:** Task 1
- **Issue:** The short command passed `build/check` as a relative path. After the script changed to the scratch directory, the sandbox profile and probe could resolve that path under scratch and falsely report the live build as denied. The isolation report also had a literal `\\n` instead of a record newline.
- **Fix:** Resolve the build directory to a physical absolute path before profile creation and emit the isolation record with a real newline.
- **Files modified:** `tests/installed-consumer/relocate-gabbaboy.sh`
- **Commit:** `0819f96`
- **Verification:** Final short preflight passed and reported `checkout=denied build=denied`.

## Issues Encountered

- The retained diagnostic at `/private/tmp/libfuturo-gabbaboy-relocate.trJkp4em/consumer-build.build.log` showed the scratch consumer could not find `gabbaboy_mbc5_fixture.h`. The relocation staging list had omitted the header. Task 1 now copies it, verifies it is non-empty, and records its digest; the final short preflight passed.
- The first in-sandbox preflight could not launch `sandbox-exec` (`sandbox_apply: Operation not permitted`) before downstream compilation. The same bounded preflight was rerun with the child-only macOS profile permitted; it passed without changing checkout or build permissions.
- The result-control harness initially expected the wrong diagnostic prefix for a bad count. It was corrected to expect `installed-installed-test-count-mismatch`; the final positive/negative control run passed.

## Verification

- Passed `bash tests/installed-consumer/relocate-gabbaboy.sh --preflight-mbc5 build/check` — the MBC5 media and save-restart cases passed with checkout and build access denied to the downstream process.
- Passed `cmake -DLIBFUTURO_SOURCE_DIR="$PWD" -P tests/gabbaboy_result_controls.cmake` — the current 19-test inventory passed and the mutated 16-test report was rejected.
- Passed `bash -n scripts/check.sh` and `sh -n tests/installed-consumer/relocate-gabbaboy.sh`.
- Passed scoped `git diff --check` for the five Plan 02 implementation files.
- The full relocated CGB CTest set and `scripts/check.sh` canonical route were not run here; Plan 03 owns final current-source qualification.

## Next Phase Readiness

Plan 02's installed CGB registrations, report validation, and fast inventory controls are in place. Plan 03 must run the final source/installed CGB route and canonical compatibility checks before the phase requirements can be treated as fully qualified.

---
*Phase: 05-cgb-profile-current-baseline-requalification*
*Completed: 2026-11-15*

## Self-Check: PASSED

- Summary file exists at the Plan 02 output path.
- Task commits `0819f96` and `8d3ef19` are ancestors of the current HEAD.
- Summary actuals use the Gabbaboy-qualified ledger rooted at `c5189cef`; the shared unqualified `05-02` ledger from another workstream was preserved.

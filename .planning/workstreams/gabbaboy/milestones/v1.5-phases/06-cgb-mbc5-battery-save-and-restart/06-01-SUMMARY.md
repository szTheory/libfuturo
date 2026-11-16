---
phase: 06-cgb-mbc5-battery-save-and-restart
plan: "01"
subsystem: persistence
tags: [gabbaboy, cgb, mbc5, battery-media, save-restart, ctest]
requires:
  - phase: 05-cgb-profile-current-baseline-requalification
    provides: pinned native CGB profile and public consumer baseline
provides:
  - Exact native CGB MBC5 8 KiB battery-media capability through the public profile
  - Independent generated fixture/oracle and source-consumer save/restart journey
  - Three focused required source CTests for preflight, media, and fresh-process restore
affects: [06-02-invalid-media-and-content-refusal, gabbaboy-source-consumer]
actuals:
  tokens: 10578
  tasks: 2
  commits: 3
  plan_head_before: c4a7261aed3dc416d040de4f29515c47714e79ea
  plan_head_after: bc540c9592b4ff74e73fe59d9b7d6adec00f17f3
tech-stack:
  added: []
  patterns:
    - Generated native CGB fixture with independently authored full-span battery oracle
    - Fresh-process restore through caller-owned media and host-owned save envelope
key-files:
  created:
    - tests/installed-consumer/gabbaboy_cgb_mbc5_fixture.h
    - tests/installed-consumer/gabbaboy_cgb_mbc5_oracle.h
    - tests/installed-consumer/gabbaboy_cgb_mbc5_fixture_check.c
    - scripts/check-gabbaboy-cgb-mbc5-preflight.sh
  modified:
    - src/gabbaboy_adapter.c
    - src/synthetic.c
    - tests/installed-consumer/gabbaboy_session.c
    - CMakeLists.txt
    - cmake/ExpectGabbaBoySaveRestart.cmake
key-decisions:
  - "Keep the public API, structs, enums, and dependency pin unchanged; report CGB battery behavior revision 2."
  - "Admit only the selected native CGB MBC5 type/ROM/RAM topology and use a media identity distinct from DMG MBC5."
  - "Keep media caller-owned and save persistence host-owned, restoring before positive guest advance."
requirements-completed: [PROFILE-10, MEDIA-05, SAVE-07]
coverage:
  - id: D1
    description: Public CGB profile reports behavior revision 2 and admits the exact native MBC5 fixture.
    requirement: PROFILE-10
    verification:
      - kind: integration
        ref: "gabbaboy_source_cgb_mbc5_preflight via focused CTest"
        status: pass
    human_judgment: false
  - id: D2
    description: Caller-owned media copies/imports all 8,192 bytes under the distinct CGB identity with expected generation changes.
    requirement: MEDIA-05
    verification:
      - kind: integration
        ref: "gabbaboy_source_cgb_mbc5_media via focused CTest"
        status: pass
    human_judgment: false
  - id: D3
    description: A fresh process restores the literal checkpoint before advance and continues to the next literal checkpoint.
    requirement: SAVE-07
    verification:
      - kind: e2e
        ref: "gabbaboy_source_cgb_mbc5_save_restart via focused CTest"
        status: pass
    human_judgment: false
duration: 23min
completed: 2026-11-15
status: complete
---

# Phase 06 Plan 01: CGB MBC5 Battery Save and Restart Summary

**Native CGB MBC5 battery media with an independent 8 KiB oracle and a passing fresh-process source-consumer save/restart journey.**

## Performance

- **Duration:** 22m 37s
- **Started:** 2026-11-15T20:28:47Z
- **Completed:** 2026-11-15T20:51:24Z
- **Tasks:** 2
- **Files modified:** 9

## Accomplishments

- Added exact native CGB MBC5 admission for the generated `$80/$1B/$00/$02` cartridge and exposed behavior revision 2 with a CGB-specific media identity.
- Added a 32 KiB generated fixture and a separately authored oracle for all 8,192 battery bytes; the fixture digest is `sha256:0ae72990f785d63a4f7723edcf6c7c3833c7ffb2c4d1cf72a60c75a393537808`.
- Proved erased media, literal progress checkpoints, changed/identical import generation behavior, host save acknowledgment, idempotent replacement, distinct process IDs, import-before-advance, and continuation through the public source consumer.
- Registered focused preflight, media, and fresh-process save/restart CTests.

## Task Commits

1. **Task 1 RED evidence:** `de1bcd7` — add failing CGB MBC5 save journey.
2. **Task 1 implementation:** `263b24e` — admit CGB MBC5 battery media.
3. **Task 2:** `bc540c9` — register CGB MBC5 source journey checks.

## Files Created/Modified

- `tests/installed-consumer/gabbaboy_cgb_mbc5_fixture.h` — generated exact native CGB MBC5 cartridge.
- `tests/installed-consumer/gabbaboy_cgb_mbc5_oracle.h` — independent complete-span expected media.
- `tests/installed-consumer/gabbaboy_cgb_mbc5_fixture_check.c` — fixture header, size, and checksum verifier.
- `scripts/check-gabbaboy-cgb-mbc5-preflight.sh` — fixture-only, source-object, and journey preflight stages.
- `src/gabbaboy_adapter.c` and `src/synthetic.c` — exact topology admission and public CGB behavior/capability dispatch.
- `tests/installed-consumer/gabbaboy_session.c` — CGB media, save writer, and fresh restorer roles.
- `CMakeLists.txt` and `cmake/ExpectGabbaBoySaveRestart.cmake` — focused required tests and CGB driver route.

## Verification

| Command | Result |
| --- | --- |
| `bash scripts/check-gabbaboy-cgb-mbc5-preflight.sh --fixture-only` | Passed: 32,768-byte fixture, expected header and checksum, SHA-256 above. |
| `make -C build/gabbaboy -f CMakeFiles/libfuturo.dir/build.make CMakeFiles/libfuturo.dir/src/gabbaboy_adapter.c.o` | Passed: exact adapter object compiled. |
| `make -C build/gabbaboy -f CMakeFiles/gabbaboy_source_consumer.dir/build.make CMakeFiles/gabbaboy_source_consumer.dir/tests/installed-consumer/gabbaboy_session.c.o` | Passed: exact consumer object compiled. |
| `bash scripts/check-gabbaboy-cgb-mbc5-preflight.sh --source build/gabbaboy` before implementation | Expected TDD RED at `native-admission`: old adapter refused the exact fixture after fixture, pin, and object checks passed. |
| `bash scripts/check-gabbaboy-cgb-mbc5-preflight.sh --journey build/gabbaboy` after implementation | Passed: `api1/behavior2`, native `$80/$1B/$00/$02`, 8,192-byte media, generations `0,1,2`, changed import `+1`, fresh writer/restorer PIDs `29424`/`29430`, literal restore before advance, continuation `1→2`. |
| `cmake -S . -B build/gabbaboy` | Passed; existing build options retained, configure/generate completed in about 1.1 seconds. |
| `ctest --test-dir build/gabbaboy -R '^gabbaboy_source_cgb_mbc5_(preflight|media|save_restart)$' --output-on-failure --timeout 45` | Passed 3/3 tests in 0.06 seconds total. |

The initial fixture/object preflight and native journey stage timings were not retained by the earlier tool output; the focused CTest and configure timings above are measured. No `scripts/check.sh`, relocated-installed, or v1.4 route was run.

## Decisions Made

- Preserve the API and ABI and report the CGB battery behavior through the existing profile contract.
- Restrict admission to the selected native CGB MBC5 type `$1B`, 32 KiB ROM, and exactly 8 KiB battery RAM, with no RTC or rumble.
- Keep the CGB media identity separate from DMG MBC5 and use the existing caller-buffered media and host-owned save envelope.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Missing critical functionality] Added CGB profile dispatch for the new native capability**
- **Found during:** Task 1, public source-consumer journey.
- **Issue:** Adapter admission alone did not expose the CGB behavior/capability through the public consumer boundary.
- **Fix:** Updated the existing synthetic profile dispatch so the public CGB profile reports behavior revision 2 and exposes the supported battery capability.
- **Files modified:** `src/synthetic.c`.
- **Verification:** The preflight, CGB media test, and fresh-process source journey passed.
- **Committed in:** `263b24e`.

**Total deviations:** 1 auto-fixed (Rule 2). **Impact:** Required public-boundary integration; no API, ABI, dependency, or scope expansion.

## Issues Encountered

- The first pre-implementation run failed at the expected `native-admission` RED stage. After adding adapter and profile dispatch, the same source journey passed. There are no unresolved failures.
- The persisted plan-head ledger was stale and included unrelated earlier phase history. It was corrected to the verified parent of the first task commit (`c4a7261`), yielding a measured three plan task commits.
- The first `state.advance-plan` call declined because the existing state had no numeric plan position. After adding the missing current/total labels, the SDK advanced it to Plan 06-02. `state.update-progress` remained a no-op because the active phase scope is not complete; the plan counters and roadmap record 1/4 complete.
- The final GSD metadata commit could not stage files because `.git/index.lock` creation returned `Operation not permitted`. Per the SDK's `staging_failed` guidance, it was not retried; summary, requirements, and the deviation ledger remain on disk but uncommitted. STATE and ROADMAP also remain uncommitted to avoid including their pre-existing dirty hunks.

## User Setup Required

None.

## Next Phase Readiness

The source happy path is ready for Plan 06-02 to add invalid media/content and preservation controls. CONTENT-04 and MEDIA-06 remain pending until those refusal and preservation cases pass. The shared checkout still contains unrelated dirty work, preserved without staging or committing it.

---
*Phase: 06-cgb-mbc5-battery-save-and-restart*
*Completed: 2026-11-15*

## Self-Check: PASSED

- Summary file exists at the required plan path.
- Task commits `de1bcd7`, `263b24e`, and `bc540c9` are ancestors of HEAD.
- The changed lines contain no TODO/FIXME/placeholder stubs; `NULL` occurrences are ordinary C guards and initialization.

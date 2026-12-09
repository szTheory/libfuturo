---
phase: 07-cgb-mbc1-battery-save-and-restart
plan: "01"
subsystem: core-profiles
tags: [gabbaboy, cgb, mbc1, battery-media, save-restart, source-consumer]
requires:
  - phase: 06
    provides: CGB profile and public caller-owned media API
provides:
  - Exact native-CGB MBC1 battery admission with behavior revision 3 and a distinct media identity
  - Independent generated fixture, full-span oracle, fixture checker, and source preflight
  - Source-consumer profile, admission, media, refusal, and fresh-process save/restart evidence
affects: [07-02, 07-03, gabbaboy-cgb-support]
actuals:
  tokens: 11000
  tasks: 2
  commits: 0
  plan_head_before: 2f9c97c954a9c8489fc5ba59ba5b145ba38a7fea
  plan_head_after: 2f9c97c954a9c8489fc5ba59ba5b145ba38a7fea
tech-stack:
  added: []
  patterns:
    - Separate CGB fixture identity and digest with a core-free header/checksum checker
    - Public route descriptors reuse the existing host save envelope and full-span literal oracle
key-files:
  created:
    - tests/installed-consumer/gabbaboy_cgb_mbc1_fixture.h
    - tests/installed-consumer/gabbaboy_cgb_mbc1_oracle.h
    - tests/installed-consumer/gabbaboy_cgb_mbc1_fixture_check.c
    - scripts/check-gabbaboy-cgb-mbc1-preflight.sh
  modified:
    - src/gabbaboy_adapter.c
    - tests/installed-consumer/gabbaboy_session.c
    - CMakeLists.txt
    - scripts/check-gabbaboy-cgb-mbc5-preflight.sh
key-decisions:
  - CGB MBC1 `$03` battery media uses `gabbaboy-cgb-mbc1-battery-v1`; DMG MBC1 and CGB MBC5 identities remain distinct.
  - CGB profile behavior revision is 3; public API and ABI remain unchanged.
requirements-completed: [PROFILE-11, CONTENT-05, MEDIA-07, MEDIA-08, SAVE-10]
coverage:
  - id: D1
    description: The public CGB profile reports behavior revision 3 and admits only the selected native-CGB MBC1 battery tuple; tested neighboring tuples preserve the active guest.
    requirement: CONTENT-05
    verification:
      - kind: integration
        ref: "ctest --test-dir build/gabbaboy --no-tests=error --output-on-failure -R '^gabbaboy_source_cgb_mbc1_(preflight|media|admission|refusals)$'"
        status: pass
    human_judgment: false
  - id: D2
    description: Public media copies and imports enforce the distinct 8,192-byte CGB MBC1 identity, literal full-span contents, generation rules, caller sentinels, and the pre-advance import window.
    requirement: MEDIA-08
    verification:
      - kind: integration
        ref: "gabbaboy_source_cgb_mbc1_media and gabbaboy_source_cgb_mbc1_refusals CTests"
        status: pass
    human_judgment: false
  - id: D3
    description: A source-built writer stores the complete media record and a distinct restorer process imports it before advancing and reaches the next literal checkpoint.
    requirement: SAVE-10
    verification:
      - kind: e2e
        ref: "bash scripts/check-gabbaboy-cgb-mbc1-preflight.sh --journey build/gabbaboy"
        status: pass
    human_judgment: false
duration: "not recorded"
completed: 2026-11-18
status: complete
---

# Phase 7 Plan 01: Source CGB MBC1 Admission, Media, and Restart Summary

**The pinned source consumer now proves the native-CGB MBC1 battery route with behavior revision 3, full-span media checks, refusal controls, and a fresh-process restore.**

## Performance

- **Duration:** Not recorded; the executor did not capture a start timestamp.
- **Started:** Not captured.
- **Completed:** 2026-11-19T00:25Z (2026-11-18 local).
- **Tasks:** 2.
- **Code files created or modified for this plan:** 8.

## Accomplishments

- Added adapter admission for only the native CGB `$80/$03/$00/$02` cartridge, exposed behavior revision 3, and selected the CGB MBC1 media identity without changing the public API or ABI.
- Added a separately named 32,768-byte fixture, an independent 8,192-byte full-span oracle, and a core-free header/checksum checker. The fixture SHA-256 is `650f7d8d7782862ea07db1bcdf0c4c48ca72c096051af3d8ef51f266473d4fc2`.
- Added source-consumer tests for exact profile admission, neighboring and malformed cartridge refusals, instance ownership, copy/import capacity and timing boundaries, and host-owned save/restart through distinct processes.
- Registered four required source CTests and aligned the existing CGB MBC5 source preflight with the CGB profile's new behavior revision.

## Verification

- The standalone fixture checker compiled with strict C11 warnings and accepted the exact header, checksum, and 32 KiB extent.
- The pinned source journey passed on Darwin/arm64 with GabbaBoy `a3f3390451f9a893aa47475f15a722ada86daaa6` and Muhtari API 7. It emitted a complete save in one process and restored/continued in another.
- All four `gabbaboy_source_cgb_mbc1_(preflight|media|admission|refusals)` CTests passed.
- The existing CGB MBC5 source preflight script and its focused CTest passed with behavior revision 3.
- No installed-consumer, canonical aggregate, hosted CI, hardware, Playstead, or release checks were part of Plan 07-01.

## Task Commits

None. The maintainer's explicit no-commit boundary applies; all plan changes and evidence remain uncommitted in the shared checkout. The three pre-existing `07-01` commits from Browser-host were excluded from this workstream's results.

## Files Created/Modified

- `src/gabbaboy_adapter.c` — exact CGB MBC1 tuple, media identity, and profile behavior revision.
- `tests/installed-consumer/gabbaboy_cgb_mbc1_fixture.h` — independent CGB-named image builder using the deterministic guest program.
- `tests/installed-consumer/gabbaboy_cgb_mbc1_oracle.h` — literal media identity, extent, and full-span expected bytes.
- `tests/installed-consumer/gabbaboy_cgb_mbc1_fixture_check.c` — core-free fixture header, checksum, and extent check.
- `tests/installed-consumer/gabbaboy_session.c` — source preflight, media, admission, refusal, fixture emission, and save/restart routes.
- `scripts/check-gabbaboy-cgb-mbc1-preflight.sh` — fixture, pinned-build, exact-object, source, and journey stages.
- `scripts/check-gabbaboy-cgb-mbc5-preflight.sh` — CGB behavior-revision expectation updated to 3.
- `CMakeLists.txt` — source target inputs, build identity inputs, and four required CGB MBC1 source tests.

## Decisions Made

- The CGB MBC1 save identity is separate from both DMG MBC1 and CGB MBC5.
- The fixture is a CGB-specific output with its own header, checksum, digest, and oracle. Its deterministic guest instructions are reused from the project-authored MBC1 fixture.
- The evidence establishes this generated cartridge on the pinned software core only; it does not establish general CGB MBC1 or retail-game behavior.

## Deviations from Plan

**1. Rule 1 — Corrected the source marker ordering.** The first exact tracer-gate run found that the writer/restorer markers placed `pid` after `result=pass`, while the plan's positive-PID matcher requires `pid` before the final result field. The MBC1 markers were corrected and the exact Task 1 verification passed on rerun.

**2. No-commit boundary.** Per maintainer direction, task and metadata commits were omitted. The current Git HEAD was not changed by this executor; the summary, state, roadmap, requirements, and implementation remain in the shared working tree. The reason is recorded in `.planning/WINDOWS.md`.

**3. TDD ordering.** The plan marks both tasks `tdd="true"`, while workstream configuration reports `tdd_mode=false`. The implementation and planned checks were completed in the same uncommitted edit pass; no separate RED-first target run was captured. This process deviation is recorded in `.planning/WINDOWS.md`.

**Total deviations:** 3 (one Rule 1 marker fix, the explicit no-commit boundary, and the missing RED-first run).

## Issues Encountered

The first tracer-gate command failed only its PID marker matcher. The source fixture, pinned core load, media assertions, save envelope, and fresh-process restore passed. After correcting marker ordering, the tracer gate passed end-to-end.

The workstream `state.update-progress` helper declined to recalculate because the phase scope is unscoped. Its existing YAML count already recorded one of three plans; the current position and descriptive status were updated directly, while the scoped roadmap handler recorded 1/3 and the requirements handler marked only this plan's five requirements.

## User Setup Required

None.

## Next Phase Readiness

Plan 07-01 is complete for the source consumer. Plans 07-02 and 07-03 still own installed-consumer isolation/recovery, paired canonical evidence, and documentation. The CGB MBC1 core-backed route passed; overall v1.6 qualification remains pending. The next actor is the root GSD orchestrator, which will decide when to dispatch the remaining plans. No user action is needed for the checks already run.

---
*Phase: 07-cgb-mbc1-battery-save-and-restart*
*Completed: 2026-11-18 local*

## Self-Check: PASSED

- All eight Plan 07-01 code files and this summary exist.
- No Plan 07-01 task or metadata commit was created, as required by the no-commit boundary; no task target files are staged.
- The summary records the four passing CGB MBC1 source CTests, the passing source save/restart journey, and the passing CGB MBC5 revision preflight.

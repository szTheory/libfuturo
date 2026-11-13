---
phase: 03-dmg-battery-save-consumer-proof
plan: "01"
subsystem: core-api
tags: [gabbaboy, mbc1, battery-media, consumer-tests]
requires: []
provides:
  - DMG MBC1 battery media copy and import through the existing public API
  - Load-relative guest generation and exact 8192-byte consumer evidence
  - Independent media oracle, refusal matrix, and focused source CTests
affects: [03-02, 03-03, 03-04, gabbaboy-media]
actuals:
  tokens: 11293
  tasks: 2
  commits: 3
plan_head_before: ff482759ede84e88c35741d3eda70407133b70ce
plan_head_after: 6ca44ca6dac1f4cbd61fbfa5d0ceae45ea622a4d
commits: 3
tech-stack:
  added: []
  patterns:
    - Adapter copies complete native media to temporary storage before publishing caller bytes.
    - Guest generation is normalized against the successful-load native baseline.
key-files:
  created:
    - .planning/workstreams/gabbaboy/phases/03-dmg-battery-save-consumer-proof/evidence/tdd/03-01-task1-red.json
    - .planning/workstreams/gabbaboy/phases/03-dmg-battery-save-consumer-proof/evidence/tdd/03-01-task1-red.xml
  modified:
    - CMakeLists.txt
    - src/gabbaboy_adapter.c
    - src/libfuturo_internal.h
    - src/synthetic.c
    - tests/installed-consumer/gabbaboy_fixture.h
    - tests/installed-consumer/gabbaboy_oracle.h
    - tests/installed-consumer/gabbaboy_session.c
key-decisions:
  - "Qualify only DMG cartridge type 0x03 with 32 KiB ROM and 8 KiB RAM; keep ROM-only support and reject other battery topologies."
  - "Keep the profile-level media extent content-dependent at zero, report the loaded 8192-byte span through copy, and increment only the DMG behavior revision to 2."
  - "Do not change the public API layout or CGB behavior revision."
requirements-completed: [PROFILE-07, CONTENT-01, MEDIA-01, MEDIA-02]
coverage:
  - id: D1
    description: "A public consumer copies and restores the exact DMG battery span across deterministic guest checkpoints."
    requirement: MEDIA-01
    verification:
      - kind: integration
        ref: "ctest --test-dir build/check -R '^gabbaboy_source_battery_media$' --output-on-failure --no-tests=error"
        status: pass
    human_judgment: false
  - id: D2
    description: "Copy/import boundaries, generations, failed replacements, and reload reset preserve the selected state."
    requirement: MEDIA-02
    verification:
      - kind: integration
        ref: "ctest --test-dir build/check -R '^gabbaboy_source_battery_refusals$' --output-on-failure --no-tests=error"
        status: pass
    human_judgment: false
  - id: D3
    description: "ROM-only and existing CGB consumer routes remain usable, and CGB battery media remains refused."
    requirement: PROFILE-07
    verification:
      - kind: integration
        ref: "ctest --test-dir build/check -R '^(gabbaboy_source_session|gabbaboy_cgb_source_session|gabbaboy_source_refusals|gabbaboy_cgb_source_refusals)$' --output-on-failure --no-tests=error"
        status: pass
    human_judgment: false
  - id: D4
    description: "Exact MBC1 content admission and malformed replacement preservation are checked through the public consumer."
    requirement: CONTENT-01
    verification:
      - kind: integration
        ref: "gabbaboy_source_battery_refusals replacement matrix"
        status: pass
    human_judgment: false
duration: 33min
completed: 2026-11-13
status: complete
---

# Phase 03 Plan 01: DMG Battery Save Consumer Proof Summary

**The DMG profile now copies and restores an exact 8 KiB MBC1 battery image through the public API, with independent full-span and refusal checks.**

## Performance

- **Duration:** about 33 minutes
- **Started:** 2026-11-13T13:40:00-05:00 (estimated from the first captured execution state)
- **Completed:** 2026-11-13T14:12:54-05:00
- **Tasks:** 2
- **Files modified:** 9

## Accomplishments

- Admitted only DMG MBC1 battery type `0x03`, ROM size code `0x00`, and RAM size code `0x02`; the source consumer observed erased RAM, progress `0` then `1`, and a restored instance continuing from `1` to `2`.
- Added caller-owned copy/import handlers that stage the complete 8192-byte native copy before publishing it and report generation relative to the successful load baseline. The DMG behavior revision is 2, its profile media extent remains 0, and no public API layout changed.
- Added an independent full-span oracle, capacity/import/replacement refusal checks, reload-baseline checks, three deliberate oracle mismatches, fixture emission, and two required focused CTests.

## Verification

- `cmake -S . -B build/check` and `cmake --build build/check --target gabbaboy_source_consumer --parallel 2` passed against the tracked GabbaBoy pin.
- The focused battery CTests passed: `gabbaboy_source_battery_media` and `gabbaboy_source_battery_refusals`.
- The source DMG session, CGB session, ROM-only refusal route, and CGB battery/media refusal route passed in the shared checkout.
- The deliberate tail-byte, progress-literal, and identity oracle controls each exited 1 with the expected mismatch marker.
- `--emit-battery-fixture` wrote a 32,768-byte scratch image at `/private/tmp/gabbaboy-plan01-battery.gb` (SHA-256 `6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a`). No generated ROM was added to the repository.
- Task 1 RED evidence is preserved in the linked XML/JSON files; `check tdd-red-evidence` returned `RED_EVIDENCE_OK` before the implementation commit.

## Task Commits

1. **Task 1 RED:** `5f13425` — `test(03-01): add DMG battery media RED proof`
2. **Task 1 implementation:** `3de560c` — `feat(03-01): expose DMG MBC1 battery media`
3. **Task 2 boundaries:** `6ca44ca` — `test(03-01): verify DMG battery media boundaries`

The measured plan chain is `ff48275 → 5f13425 → 3de560c → 6ca44ca`; `ff48275` is the verified parent of the first task commit. The per-plan ledger initially captured an unrelated branch tip during shared-checkout activity and was corrected to this verified parent. No Git ref, index, or reflog was rewritten for that correction.

## Files Created/Modified

- `src/gabbaboy_adapter.c`, `src/libfuturo_internal.h`, and `src/synthetic.c` — exact DMG media admission and guarded public dispatch.
- `tests/installed-consumer/gabbaboy_fixture.h`, `gabbaboy_oracle.h`, and `gabbaboy_session.c` — generated fixture and public consumer proof.
- `CMakeLists.txt` — required focused source tests.
- `evidence/tdd/03-01-task1-red.xml` and `.json` — preserved RED report and classifier result.

## Decisions Made

- Restrict support to the selected DMG MBC1 battery topology. CGB battery media, other mappers, RTC, snapshots, filesystem ownership, and public ABI changes remain outside this slice.
- Preserve zero as the content-dependent profile-level media extent and expose the exact loaded extent only through successful media copy.
- Keep the already-dirty CGB changes out of these task commits. The combined shared-checkout CGB tests passed; those unrelated CGB hunks remain dirty and untouched.

## Deviations from Plan

Task 2 is a boundary and oracle expansion over the implementation completed by Task 1. Its new tests passed on their first run, so no separate Task 2 RED assertion was captured; Task 1's missing-capability RED report is preserved. No additional implementation change was needed for the Task 2 behaviors.

**Total deviations:** 1 workflow deviation. **Impact:** no implementation scope changed; the separate Task 2 RED evidence is absent.
This deviation is recorded in the cross-phase ledger at `.planning/WINDOWS.md` (entry 4).

## Issues Encountered

- The workspace sandbox initially denied `.git/index` writes. Scoped staging and commits succeeded with per-command approval; only task-owned paths were staged.
- A concurrent shared-checkout branch change briefly made the plan ledger point at a non-ancestor commit. The commit parents were checked and the ledger was corrected to `ff48275`; no refs, index contents, or reflogs were modified.
- No native host suite, hosted CI, hardware, other-platform, or sibling-repository check was run.

## User Setup Required

None.

## Next Phase Readiness

Plan 03-01 is complete. The exact public battery route and source boundary evidence are ready for Plans 03-02 through 03-04; none of those plans was started here. Existing CGB edits remain in the dirty shared worktree.

## Self-Check: PASSED

- Summary file and Task 1 RED evidence files exist.
- All three task commits are ancestors of `6ca44ca`.
- `ff48275..6ca44ca` contains the measured three plan commits.

---
*Phase: 03-dmg-battery-save-consumer-proof*
*Completed: 2026-11-13*

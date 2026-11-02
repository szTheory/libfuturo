---
phase: 02-real-core-session-and-defined-failures
plan: "05"
subsystem: testing
tags: [nesturbator, real-core, public-api, load-matrix, tdd]

requires:
  - phase: 02-real-core-session-and-defined-failures
    provides:
      - Exact-pin Nesturbator public consumer and bounded deterministic generator
      - 66 fixed A/H admission cases and same-history refusal observation path
provides:
  - Fixed 307-case A/H/S/B/R/I/E/X classification corpus in canonical order
  - Required `--all` public consumer path with duplicate, missing and unknown-ID rejection
  - 307-row canonical manifest with per-case content digests and SHA-256 identity
affects: [02-06, 02-07, 02-08, CORE-03 closure]

actuals:
  tokens: 15171
  tasks: 2
  commits: 4
plan_head_before: fc19d32e405c8bddf2d36e0878245bb11447cd95
plan_head_after: 6317ea2db3216143cec93ca46507c9b007c1681d

tech-stack:
  added: []
  patterns:
    - Literal matrix descriptors with a checked per-row ID inventory
    - Canonical partition-order execution and content-addressed manifest output

key-files:
  created: []
  modified:
    - tests/nesturbator_load_cases.h
    - tests/nesturbator_load_support.h
    - tests/nesturbator_load_corpus.c
    - CMakeLists.txt
    - scripts/check.sh

key-decisions:
  - "Run the complete corpus in A/H, S, B/R/I, E/X order; accepted classification images are loaded and destroyed without guest advancement."
  - "Every refused matrix case retains the existing unloaded check and warmed battery-backed same-history comparison."
  - "Treat shift values above 15, exponent widths at least 64 bits, and post-board-bound size-add overflow as unrepresentable/unreachable on this selected profile."

requirements-completed:
  - CORE-08
  - REAL-01
requirements-pending:
  - CORE-03

coverage:
  - id: D1
    description: "The fixed 307 A/H/S/B/R/I/E/X classifications execute with literal statuses, and the inventory rejects missing, duplicate, malformed, unknown, or unrecognized-status records."
    requirement: CORE-03
    verification:
      - kind: integration
        ref: "build/check/nesturbator_load_corpus --all; marker executed=307/expected=307"
        status: pass
      - kind: integration
        ref: "./scripts/check.sh; required nesturbator_load_corpus CTest"
        status: pass
    human_judgment: false
  - id: D2
    description: "The focused S/E/X size, trainer, extent, and interaction partition executes 62 cases without advancing classification payloads."
    verification:
      - kind: integration
        ref: "build/check/nesturbator_load_corpus --layouts; marker executed=62/expected=62"
        status: pass
    human_judgment: false
  - id: D3
    description: "The manifest emits all 307 unique IDs in canonical order with a reproducible SHA-256 over the complete literal inventory."
    verification:
      - kind: other
        ref: "build/check/load-matrix-manifest-final.log; 307-row uniqueness/order/hash check; SHA-256 a0ab6fbfea293088c18f415c3a39085d075bc52690b890e2289c02d1976f6b11"
        status: pass
    human_judgment: false
  - id: D4
    description: "Relevant pinned size, RAM, board, iNES implicit-RAM, trainer, and extent branches are mapped to rows; selected-profile unreachable boundaries are stated explicitly."
    verification:
      - kind: other
        ref: "02-LOAD-MATRIX.md B00-B50/R01-R08/I01-I03/S01-S09/E01-E05/X01-X04; verified Nesturbator cartridge.c size, RAM, board_profile_ok, and validate_image branches"
        status: pass
    human_judgment: false
  - id: D5
    description: "The canonical local route requires the complete corpus and preserves the existing installed consumer and other required regression checks."
    requirement: REAL-01
    verification:
      - kind: integration
        ref: "build/check/scripts-check-task2.log; ./scripts/check.sh; 15/15 CTests, relocated installed consumer, required results 16/16"
        status: pass
    human_judgment: false

metrics:
  duration: 23min
  completed: 2026-11-01
status: complete
---

# Phase 02 Plan 05: Complete Real-Core Load Matrix Summary

**The pinned Nesturbator consumer now executes and requires all 307 fixed load classifications, with canonical inventory and manifest checks.**

## Performance

- **Duration:** 23 minutes
- **Started:** 2026-11-01T19:32:09Z
- **Completed:** 2026-11-01T19:55:00Z
- **Tasks:** 2
- **Files modified:** 5

## Accomplishments

- Added the 62 S/E/X size, trainer, extent, and interaction descriptors with checked size arithmetic and the focused `--layouts` mode.
- Added 179 literal B/R/I cases for the selected NES 2 board and RAM policies plus iNES implied RAM behavior. The required `--all` mode now runs all 307 A/H/S/B/R/I/E/X records and rejects missing, duplicate, malformed, unknown, or unrecognized-status records before claiming success.
- Preserved the refusal protocol for all refused matrix cases: test once on an unloaded instance, then compare the warmed battery-backed public media and three matched continuation frames. Accepted classification images are loaded and destroyed without guest advancement.
- Expanded the canonical manifest to 307 rows in A/H, S, B/R/I, E/X order. Its complete SHA-256 is `a0ab6fbfea293088c18f415c3a39085d075bc52690b890e2289c02d1976f6b11`.
- Updated the existing required CTest and `scripts/check.sh` marker to require the complete 307-case result, retaining the existing 180-second CTest timeout and test inventory.

## Partition Accountability

| Source partition | Matrix evidence |
|---|---|
| Identification, format, header and admission | A01-A06 and H01-H09 from the dependency baseline |
| NES 2 linear and exponent size decoding | S01-S09 |
| Supported mapper layouts and boundary neighbors | B00-B01 (mapper 0), B20-B21 (mapper 2), B30-B31 (mapper 3), B70-B71 (mapper 7), B10-B13 (mapper 1), B40-B43 (mapper 4), B50 (unsupported mapper IDs) |
| RAM and CHR storage rules | R01-R08, including volatile/NVRAM sizes, battery consistency, CHR ROM/RAM/NVRAM, mixed work/NVRAM and board restrictions |
| iNES implied RAM | I01-I03 for mapper 1 and mapper 4 RAM behavior and invalid battery cases |
| Payload extent and interactions | E01-E05 and X01-X04 for exact/truncated/trailing content, trainer offsets and combined fields |

The selected pinned source was inspected after identity verification. Its size decoders, board policy, iNES implied RAM, and final extent checks correspond to the row groups above. The B50 “INVALID” expectations are `LF_INVALID_ARGUMENT`: the board policy rejects mapper IDs without a supported profile and the public adapter maps cartridge rejection to that status. This was checked against both the frozen matrix and the pinned source.

The explicitly excluded/unreachable boundaries are: RAM shift values greater than 15 cannot be encoded by the selected header format; exponent width of at least 64 bits is outside the selected 64-bit size domain; and size-add overflow after validated board/profile bounds cannot be reached. These are reported as exclusions, not executed coverage. The finite corpus does not replace the remaining allocation, positive execution, instrumentation, and focused installed work assigned to Plans 02-06 through 02-08.

## Task Commits

1. **Task 1 RED:** `0b5aac9` — `test(02-05): freeze 62 size and extent cases`
2. **Task 1 GREEN:** `129a668` — `feat(02-05): implement 62 layout classifications`
3. **Task 2 RED:** `9ae9076` — `test(02-05): freeze supported board and RAM cases`
4. **Task 2 GREEN:** `6317ea2` — `feat(02-05): execute all 307 classifications`

## Verification

- `./scripts/check.sh` passed after the final implementation change: all 15 required CTests passed, the relocated installed-consumer save/restart route passed, and the required-result validator accepted 16/16 results.
- `build/check/nesturbator_load_corpus --layouts` passed all 62 S/E/X rows and emitted the assertion-complete marker.
- `build/check/nesturbator_load_corpus --all` passed all 307 rows and emitted the pinned source, profile, recipe, immediate-media, continuation-frame, and completion fields.
- `build/check/nesturbator_load_corpus --manifest` emitted 307 unique rows. An independent check verified canonical group order and recomputed the complete manifest SHA-256 listed above.
- Task 1 RED evidence in `build/check/tdd-red-task1.json` passed `gsd_run check tdd-red-evidence` with `RED_EVIDENCE_OK`; its planned `--layouts` assertion failed because the focused mode was absent. The Task 1 GREEN evidence in `build/check/tdd-green-task1.tap` passed.
- Task 2 RED evidence in `build/check/tdd-red-task2.json` passed `gsd_run check tdd-red-evidence` with `RED_EVIDENCE_OK`; its only target failure was the missing `--all` marker. `build/check/tdd-green-task2.json` records the passing target assertion against the completed corpus.

## TDD Gate Compliance

| Task | RED commit and evidence | Semantic RED assessment | GREEN commit | Result |
|---|---|---|---|---|
| 1 | `0b5aac9`; `build/check/tdd-red-task1.json` (`RED_EVIDENCE_OK`) | The target exercised the planned 62-case marker assertion and failed because `--layouts` was not implemented. | `129a668`; passing GREEN TAP | Passed |
| 2 | `9ae9076`; `build/check/tdd-red-task2.json` (`RED_EVIDENCE_OK`) | The target invoked the public executable and failed only because `--all` did not yet exist. | `6317ea2`; `build/check/tdd-green-task2.json` | Passed |

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Corrected S/E/X descriptor fields to match the fixed matrix**
- **Found during:** Task 1
- **Issue:** Several initial literal fields did not match the matrix's CHR-RAM, battery, or trainer inputs.
- **Fix:** Corrected the affected S03/S08, E02, and X04 descriptors from the authored matrix values.
- **Files modified:** `tests/nesturbator_load_cases.h`
- **Verification:** Focused `--layouts` execution and the full required route passed.
- **Committed in:** `129a668`

**2. [Rule 1 - Bug] Corrected B50 expected statuses to the matrix's INVALID classification**
- **Found during:** Task 2
- **Issue:** Four unsupported mapper rows were initially given `LF_UNSUPPORTED`, while the authored matrix specifies INVALID and the pinned board classifier rejects these rows as cartridge-invalid.
- **Fix:** Set B50-01 through B50-04 to the literal `LF_INVALID_ARGUMENT` status.
- **Files modified:** `tests/nesturbator_load_cases.h`
- **Verification:** Full `--all` run and `./scripts/check.sh` passed with all 307 literal expectations.
- **Committed in:** `6317ea2`

**Total deviations:** 2 auto-fixed issues (Rule 1).  
**Impact on plan:** Both corrections restored literal agreement with the frozen matrix and pinned source; no runtime policy, dependency, or scope changed.

## Issues Encountered

An initial ad hoc manifest verifier encoded a literal backslash-n instead of line-feed separators and reported a digest mismatch. Correcting the verifier to hash the emitted newline-delimited rows produced the manifest SHA-256 above. No product or test failure remained.

## User Setup Required

None.

## Next Phase Readiness

Plan 02-05 is complete. Phase 02 remains executing: CORE-03 is still pending because the remaining allocation/positive-path, instrumentation, installed-proof and verifier work is assigned to Plans 02-06 through 02-08. This plan adds no hosted, hardware, or other-target qualification. The next approved action is for the phase orchestrator to continue with `$gsd-execute-phase 02 --gaps-only`; this executor did not start another plan or mark Phase 02 complete.

---
*Phase: 02-real-core-session-and-defined-failures*
*Plan: 05*
*Completed: 2026-11-01*

## Self-Check: PASSED

- Summary file exists at the expected phase path.
- Task commits 0b5aac9, 129a668, 9ae9076, and 6317ea2 are ancestors of HEAD.
- The complete 307-case and focused 62-case markers and 307-row manifest hash are present in fresh build evidence.


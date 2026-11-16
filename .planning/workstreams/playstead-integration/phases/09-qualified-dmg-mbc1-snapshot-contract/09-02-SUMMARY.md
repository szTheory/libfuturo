---
phase: 09-qualified-dmg-mbc1-snapshot-contract
plan: "02"
subsystem: emulation-state
tags: [gabbaboy, dmg, mbc1, snapshot, refusal, oracle]

requires:
  - phase: 09-qualified-dmg-mbc1-snapshot-contract/09-01
    provides: Identity-bound public snapshot capture, restore, and replay contract
provides:
  - Public snapshot refusal matrix with exact statuses and mutation-preservation checks
  - Independent continuation and media checks after rejected restores
  - Ordinary-exit controls for deliberately incorrect status and continuation expectations
affects: [phase-09-plan-03, phase-10-fresh-process-restore, phase-11-installed-qualification]

actuals:
  tokens: 17495
  tasks: 2
  commits: 2
plan_head_before: b3f17b175bec930bc6758015baf26112b500e535
plan_head_after: 78d56da7f384ac359c320e11a204e97524ceb7f7

tech-stack:
  added: []
  patterns: [independent-checksum-repair, exact-exit-and-diagnostic-negative-controls]

key-files:
  created:
    - cmake/ExpectGabbaBoySnapshotFailure.cmake
  modified:
    - CMakeLists.txt
    - src/gabbaboy_adapter.c
    - tests/installed-consumer/gabbaboy_session.c

key-decisions:
  - "Keep malformed and native-state checksum repair in the consumer test so semantic rejection is reached without a production codec hook."
  - "Require negative controls to fail with ordinary exit 1 and a kind-specific diagnostic, while rejecting any normal success marker."

patterns-established:
  - "Every refusal vector compares pre/post public captures, zero-work metadata, complete media bytes and generation, then checks a valid literal continuation against an independently advanced control."
  - "Test-side checksum and native CRC repair use independent consumer encoders; production snapshot payload remains opaque."

requirements-completed: [PROFILE-01, SNAP-02, SNAP-04, COMPAT-01]
coverage:
  - id: D1
    description: "Malformed, over-limit, incompatible identity, continuation-domain, native-CRC, and native-domain snapshots receive exact public statuses without changing receiver state, output sentinels, media, or generation."
    requirement: SNAP-04
    verification:
      - kind: integration
        ref: "ctest --test-dir build/gabbaboy-snapshot-phase9 --output-on-failure --no-tests=error -R '^gabbaboy_source_snapshot_(replay|capture|refusals)$'"
        status: pass
    human_judgment: false
  - id: D2
    description: "Loaded unsupported ROM-only, DMG MBC5, CGB native, CGB compatibility, and CGB MBC5 routes remain unsupported; unloaded and null/zero-extent calls preserve their established argument precedence."
    requirement: PROFILE-01
    verification:
      - kind: integration
        ref: "gabbaboy_source_consumer --snapshot-refusals; gabbaboy_source_snapshot_refusals CTest"
        status: pass
    human_judgment: false
  - id: D3
    description: "Identity-bound restores retain the selected build, pinned source, profile, configuration, ROM digest, native format, and continuation checks; wrong-content rejection also preserves a receiver with changed 8 KiB RAM and pending input."
    requirement: COMPAT-01
    verification:
      - kind: integration
        ref: "gabbaboy_source_snapshot_refusals CTest: repaired identity/native vectors and changed-RAM wrong-content continuation"
        status: pass
    human_judgment: false
  - id: D4
    description: "Independent negative controls detect wrong status, progress, input, video, audio, media tail, generation, and wrapper/native refusal-helper failures using exact ordinary exit classes and diagnostics."
    requirement: SNAP-02
    verification:
      - kind: integration
        ref: "ctest --test-dir build/gabbaboy-snapshot-phase9 --output-on-failure --no-tests=error -R '^gabbaboy_source_snapshot_(replay|capture|refusals|oracle_controls)$'"
        status: pass
    human_judgment: false

duration: 36min 34sec
completed: 2026-11-16
status: complete
---

# Phase 09 Plan 02: Qualified DMG MBC1 Snapshot Contract Summary

**The public MBC1 restore path now proves exact refusals, unchanged receiver state, and independently detectable oracle failures.**

## Performance

- **Duration:** 36min 34sec
- **Started:** 2026-11-16T19:37:06Z
- **Completed:** 2026-11-16T20:13:40Z
- **Tasks:** 2
- **Files changed by this plan:** 4

## Accomplishments

- Added 39 table-driven refusal vectors for malformed extents, repaired identity fields, continuation domains, native CRC/domain faults, and a valid snapshot captured from a different ROM with the same topology.
- Verified exact refusal status, source and caller-storage preservation, zero-work metadata, full media span and receiver-local generation, plus literal next-frame continuation against an independent control. Added separate checks for changed receiver RAM, pending input, unsupported routes, and unloaded/null argument precedence.
- Added exact ordinary-exit negative controls for status, progress, input, video, audio, media-tail, generation, and wrapper/native refusal-helper failures.

## Task Commits

1. **Task 1: Refuse one incompatible checkpoint without changing its receiver, then expand the matrix** — `c2d69a0` (`feat`).
2. **Task 2: Demonstrate status, preservation and continuation oracles fail independently** — `78d56da` (`test`).

**Plan commits measured from the persisted plan ledger:** 2. The ledger base is `b3f17b175bec930bc6758015baf26112b500e535`; task commits end at `78d56da7f384ac359c320e11a204e97524ceb7f7`.

## Files Created/Modified

- `tests/installed-consumer/gabbaboy_session.c` — public refusal vectors, changed-RAM wrong-content preservation, unsupported-route and argument checks, and test-side negative-control modes.
- `src/gabbaboy_adapter.c` — deterministic checksum input assembly and a checked final digest-input extent.
- `CMakeLists.txt` — required refusal and oracle-control tests.
- `cmake/ExpectGabbaBoySnapshotFailure.cmake` — positive markers, ordinary exit checks, kind-specific diagnostics, and success-marker rejection.

## Decisions Made

- Kept checksum and native CRC repair entirely in consumer-side test helpers; production continues to treat the native payload as opaque.
- Negative controls mutate only test expectations or return a forced helper failure after the relevant refusal and continuation checks have run.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Advanced the checksum assembly cursor over the copied header tail**
- **Found during:** Task 1
- **Issue:** Snapshot checksum assembly copied the header tail but did not advance its cursor before copying the native payload. The payload overwrote that tail and left part of the digest input uninitialized, so public captures could produce invalid or nondeterministic checksums.
- **Fix:** Advanced the cursor after each copied span and reject an unexpected final input extent.
- **Files modified:** `src/gabbaboy_adapter.c`
- **Verification:** All four focused snapshot CTests pass after rebuilding the consumer.
- **Committed in:** `c2d69a0`

**Total deviations:** 1 auto-fixed (Rule 1 - Bug).
**Impact on plan:** Required for the planned independent capture comparisons and checksum-repaired refusal matrix; no scope expansion.

## Issues Encountered

- The first video negative control used the base-frame literal, which also matched the measured input frame. The control returned success and the wrapper rejected that result. Changing the intentionally false expectation to the blank-frame literal made the control fail at the video oracle as intended; the full focused CTest set then passed.

## Verification

- Consumer object preflight and `cmake --build build/gabbaboy-snapshot-phase9 --target gabbaboy_source_consumer` passed.
- Task 1 tracer gate passed: `ctest --test-dir build/gabbaboy-snapshot-phase9 --output-on-failure --no-tests=error -R '^gabbaboy_source_snapshot_(replay|capture|refusals)$'` (3/3).
- Final required set passed: `ctest --test-dir build/gabbaboy-snapshot-phase9 --output-on-failure --no-tests=error -R '^gabbaboy_source_snapshot_(replay|capture|refusals|oracle_controls)$'` (4/4).
- No fresh-process R2/R3 or relocated installed snapshot qualification is claimed by this plan.

## Known Stubs

None found in the plan's committed changes.

## User Setup Required

None — no external configuration is required.

## Next Phase Readiness

Plan 09-02 is complete. Plan 09-03 remains next in the accepted Phase 9 sequence; it was not started here.

## Self-Check: PASSED

- All four implementation files and this summary exist.
- Task commits `c2d69a0` and `78d56da` are ancestors of the current HEAD.
- The plan commit scope resolves to those two commits with no unreachable commits.

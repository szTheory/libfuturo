---
phase: 09-qualified-dmg-mbc1-snapshot-contract
plan: "03"
subsystem: testing
tags: [gabbaboy, snapshot, mbc1, source-only, macos-arm64]

requires:
  - phase: 09-01
    provides: selected DMG MBC1 snapshot contract and compatibility requirements
  - phase: 09-02
    provides: public snapshot implementation and selected consumer tests
provides:
  - reproducible macOS arm64 source-only GabbaBoy snapshot gate
  - exact local source-consumer qualification and final clean code review
  - DMG-only VBlank-before-STOP publication with native/wrapper STOP identity checks
affects: [Phase 10 fresh-process restore, Phase 11 relocated installed qualification]

actuals:
  tokens: 25098
  tasks: 2
  commits: 6
commits: 6
plan_head_before: 77c6adc62106bb7d3edb5d5e4a44077f823639bd
plan_head_after: badd1c78b726553c7928c4e81fc1ebe419c8e9b2

tech-stack:
  added: []
  patterns:
    - source-only CTest inventory, source fingerprint, and JUnit membership gate
    - isolated scratch-core validation before live snapshot restore mutation
    - exact native-time-ceiling handling with a repaired-checksum consumer regression
key-files:
  created:
    - .planning/workstreams/playstead-integration/phases/09-qualified-dmg-mbc1-snapshot-contract/09-QUALIFICATION.md
    - .planning/workstreams/playstead-integration/phases/09-qualified-dmg-mbc1-snapshot-contract/09-REVIEW.md
  modified:
    - scripts/check-gabbaboy-snapshot.sh
    - CMakeLists.txt
    - cmake/ExpectGabbaBoySnapshotFailure.cmake
    - src/gabbaboy_adapter.c
    - tests/installed-consumer/gabbaboy_session.c
    - docs/gabbaboy-profile.md
key-decisions:
  - Keep the public API, ABI, and opaque snapshot payload unchanged; DMG behavior is revision 4 while CGB remains revision 2.
  - Use snapshot adapter API 1 / behavior 5, with a signed native-clock delta at envelope offset 444 to preserve timing through early STOP paths.
  - Normalize pre-advance native-state comparison by restoring the snapshot's battery bytes into the fresh scratch core.
  - At exactly 2^62 half-dots, preserve the wrapper STOP flag when the pinned core returns no progress; positive work is still rejected before guest execution.
  - Treat the snapshot SHA-256 as an integrity checksum, not authentication or provenance proof.
  - Limit frame publication when STOP follows a VBlank to the eligible DMG MBC1 snapshot route; preserve prior zero-work behavior on CGB and other routes.
  - Validate native STOP state against wrapper flags on an isolated scratch core and retain a bounded ROM copy only while an eligible DMG MBC1 cartridge is loaded.
  - Keep Phase 10 fresh-process R2/R3 proof and Phase 11 relocated installed proof pending.

requirements-completed: [PROFILE-01, SNAP-01, SNAP-02, SNAP-04, COMPAT-01]
coverage:
  - id: D1
    description: Canonical source-only gate preserves the optional/default-off route and selected compatibility controls.
    requirement: COMPAT-01
    verification:
      - kind: integration
        ref: "bash scripts/check-gabbaboy-snapshot.sh (48/48 main, 1/1 default-off, 9/9 API 8, 4/4 focused; zero skips)"
        status: pass
    human_judgment: false
  - id: D2
    description: Public profile declares the exact optional DMG MBC1 snapshot route at API 1 / behavior 4 and preserves CGB behavior 2.
    requirement: PROFILE-01
    verification:
      - kind: integration
        ref: "bash scripts/check-gabbaboy-snapshot.sh; gabbaboy_source_profile and gabbaboy_cgb_source_stop_compat"
        status: pass
    human_judgment: false
  - id: D3
    description: Selected-route snapshot sizing, capture, replay, STOP wake, exact native-time-ceiling restore, and continuation pass through the public consumer.
    requirement: SNAP-01
    verification:
      - kind: integration
        ref: "ctest --test-dir build/gabbaboy-snapshot-phase9 --output-on-failure --no-tests=error -R '^gabbaboy_source_snapshot_(replay|capture|refusals|oracle_controls)$' (4/4)"
        status: pass
    human_judgment: false
  - id: D4
    description: Restore accepts only the exact selected build, source, profile, native format, content identity, and bounds.
    requirement: SNAP-02
    verification:
      - kind: integration
        ref: "gabbaboy_source_snapshot_replay and gabbaboy_source_snapshot_refusals in the final focused CTest set (4/4)"
        status: pass
    human_judgment: false
  - id: D5
    description: Malformed and checksum-repaired semantic STOP mismatches are rejected before live mutation.
    requirement: SNAP-04
    verification:
      - kind: integration
        ref: "gabbaboy_source_snapshot_refusals: 46 exact refusal vectors; final focused CTest set (4/4)"
        status: pass
    human_judgment: false
  - id: D6
    description: Final code review found no open findings across the ten reviewed plan-scoped source and test files.
    verification:
      - kind: other
        ref: .planning/workstreams/playstead-integration/phases/09-qualified-dmg-mbc1-snapshot-contract/09-REVIEW.md
        status: pass
    human_judgment: false

duration: 4h 0m
completed: 2026-11-17
status: complete
---

# Phase 09 Plan 03: Qualified DMG MBC1 Snapshot Contract Summary

**A reproducible source-only gate qualifies the exact local DMG MBC1 snapshot route, including native STOP timing edges, while preserving CGB behavior.**

## Post-plan correctness closure

The final source review found that a valid stopped snapshot at the pinned core's exact `2^62` half-dot limit could not restore because the core's one-half-dot probe returned no progress. The adapter now preserves the wrapper STOP bit only for that exact ceiling case, while positive work is rejected before guest execution. A public-consumer regression repairs the native CRC and envelope checksum, restores the snapshot, verifies halted zero-work behavior, and checks unchanged output spans after the rejected positive advance. The same closure also preserves pre-advance snapshots with imported battery RAM and records a signed native-clock delta for timing paths not represented by frame count and debt alone.

The post-plan fixes passed the focused suite and the full canonical gate at source fingerprint `ece9487739e8342c969e97d625745360ae5b6da994e5f409627ae1d03310cebf`. The refreshed review is clean. Phase-level verification remains pending in the workstream state until its verifier completes.

## Performance

- **Duration:** 4h 0m
- **Started:** 2026-11-16T20:30:16Z
- **Completed:** 2026-11-17T00:30:45Z
- **Tasks:** 2
- **Files modified:** 8

## Accomplishments

- Added the canonical local source-only gate with exact test inventories, first-failure stages, source fingerprint checks, and main, default-off, API 8, and focused snapshot routes.
- Verified candidate snapshot native STOP state against wrapper STOP flags before any live restore; the one-half-dot probe is bounded to native time below `2^62`, with the exact ceiling covered by a checksum-repaired STOP snapshot regression.
- Preserved snapshots after pre-advance battery import by comparing the native payload against a fresh scratch state with the same battery RAM re-imported.
- Stored and validated a signed native-clock delta so restored wrapper debt remains consistent across post-STOP-wake continuation.
- Limited VBlank-before-STOP frame publication to the selected DMG MBC1 route and added a CGB regression for unchanged zero-work behavior and caller buffers.
- Recorded the exact qualified build, generated fixture, snapshot envelope, verification results, and remaining Phase 10/11 acceptance boundaries.

## Task Commits

1. **Task 1: Run the selected snapshot source route with compatibility controls** — `bc00c57` (feat).
2. **Task 2: Final qualification, review, and accepted review fixes** — `16e02a4`, `39fd7ba`, `09286a9`, `dbd50da`, `badd1c7` (fix/test).

All six implementation commits measured from the plan ledger are listed above. The closeout metadata commit is separate and follows this summary.

## Files Created/Modified

- `scripts/check-gabbaboy-snapshot.sh` — reproducible source-only preflight and test gate.
- `CMakeLists.txt`, `cmake/ExpectGabbaBoySnapshotFailure.cmake` — exact CGB regression registration and updated snapshot success markers.
- `src/gabbaboy_adapter.c` — scratch candidate STOP/timing consistency validation and DMG-only frame-before-STOP publication.
- `tests/installed-consumer/gabbaboy_session.c` — native/wrapper mismatch vectors, pre-advance battery self-restore, native-time-ceiling STOP restore, and CGB compatibility regression.
- `docs/gabbaboy-profile.md` — DMG behavior revision 4, ownership, eligibility, and STOP behavior disclosure; CGB remains revision 2.
- `09-QUALIFICATION.md` — exact local source/build/fixture/envelope evidence and scope limits.
- `09-REVIEW.md` — final clean review disposition.

## Executed Checks

The canonical local gate passed on macOS Darwin/arm64 using Xcode-selected Clang and SDK 26.5:

```sh
bash scripts/check-gabbaboy-snapshot.sh
```

It passed the main source inventory 48/48, default-off route 1/1, Muhtari API 8 route 9/9, and final focused snapshot set 4/4, with zero skips. Every recorded stage used the same source fingerprint `ece9487739e8342c969e97d625745360ae5b6da994e5f409627ae1d03310cebf`. The gate ran the exact changed consumer, adapter, and dispatcher object checks before dependency builds.

The focused command passed all four snapshot tests:

```sh
ctest --test-dir build/gabbaboy-snapshot-phase9 --output-on-failure --no-tests=error -R '^gabbaboy_source_snapshot_(replay|capture|refusals|oracle_controls)$'
```

The main 48-test inventory includes the 12 affected CGB and CGB MBC5 compatibility tests; all passed in the final gate.

The configured GSD code review completed clean with no findings across ten reviewed files, including the exact native-time-ceiling restore path. `git diff --check` passed on the scoped implementation, tests and phase documents. The complete source-only qualification evidence and build identities are in [09-QUALIFICATION.md](09-QUALIFICATION.md).

## Decisions Made

- A bounded 32 KiB ROM copy is retained only for an eligible loaded DMG MBC1 snapshot instance so restore can validate and continue an isolated candidate core.
- The scratch candidate must agree with wrapper STOP flags in both directions below the native-time ceiling; at exactly `2^62`, the core exposes no read-only STOP query, so restore uses the wrapper flag only when the one-half-dot probe returns no progress and positive work is independently limited.
- The outer SHA-256 and GabbaBoy CRC detect corruption but do not authenticate a snapshot; coordinated changes that form another valid state are outside this phase's provenance guarantee.
- A STOP call that publishes a new frame is supported only for the eligible DMG MBC1 snapshot route. CGB behavior revision 2 keeps its previous zero-work, invalid-output, unchanged-buffer result.
- Qualification is limited to the exact local source-consumer route and is not a fresh-process, relocated-package, hardware, hosted, release, or cross-platform result.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Reject wrapper/native STOP-state disagreement during restore.**
- **Found during:** Task 2 final review.
- **Issue:** Wrapper STOP flags could disagree with the native STOP bit while a checksum-repaired snapshot still passed timing checks.
- **Fix:** Probe the isolated scratch core by one half-dot, require exact agreement in both mismatch directions, reload the unchanged native payload, and add two semantic refusal vectors.
- **Files modified:** `src/gabbaboy_adapter.c`, `tests/installed-consumer/gabbaboy_session.c`, `CMakeLists.txt`, `cmake/ExpectGabbaBoySnapshotFailure.cmake`.
- **Verification:** Focused snapshot CTest 4/4; full source-only gate passed.
- **Committed in:** `badd1c7`.

**2. [Rule 1 - Regression] Keep frame-before-STOP behavior scoped to eligible DMG MBC1.**
- **Found during:** Task 2 final review.
- **Issue:** Publishing a VBlank that preceded STOP would otherwise change CGB behavior revision 2.
- **Fix:** Preserve the prior zero-work path for non-eligible routes and add a generated CGB test that checks result fields and full caller-buffer sentinels.
- **Files modified:** `src/gabbaboy_adapter.c`, `tests/installed-consumer/gabbaboy_session.c`, `CMakeLists.txt`, `scripts/check-gabbaboy-snapshot.sh`, `docs/gabbaboy-profile.md`.
- **Verification:** CGB/CGB MBC5 compatibility subset 12/12; full source-only gate passed.
- **Committed in:** `09286a9`, `dbd50da`, `badd1c7`.

**3. [Rule 2 - Missing critical functionality] Retain ROM ownership for safe scratch-core validation.**
- **Found during:** Task 2 final review.
- **Issue:** The adapter did not retain selected ROM bytes needed to build an isolated candidate core for transactional snapshot validation.
- **Fix:** Retain a bounded 32 KiB copy for eligible DMG MBC1 instances and document replacement/disposal ownership; restore still validates before mutating the live core.
- **Files modified:** `src/gabbaboy_adapter.c`, `docs/gabbaboy-profile.md`, `09-QUALIFICATION.md`.
- **Verification:** Focused snapshot CTest 4/4 and affected compatibility tests 16/16 during the initial fix; final focused set 4/4 and compatibility set 12/12 passed after the CGB scope correction.
- **Committed in:** `16e02a4`, `39fd7ba`, `09286a9`, `badd1c7`.

**Total deviations:** 3 auto-fixed correctness and compatibility findings. **Impact:** The approved bounded ownership change enables safe isolated validation; the public API and snapshot payload remain unchanged.

## Issues Encountered

- The CGB regression changed the selected inventory, while STOP and debt semantic controls brought the final refusal table to 46 vectors. The source gate markers and ordinary-failure control were updated and all final inventories passed.
- Final review found that the exact native-time ceiling prevented the one-half-dot STOP probe from classifying a valid STOP snapshot. Restore now handles only the exact no-progress-at-ceiling case, and a generated public snapshot regression repairs both checksums, restores it, checks halted zero-work behavior, and verifies positive work remains bounded.
- Ordinary Git index writes were denied by the shell sandbox. The exact selected hunks and artifact paths were staged with the maintainer-authorized escalation; the normal commit hooks ran. Pre-existing unrelated hunks remain unstaged.
- The workstream `state.update-progress` command declined to rewrite the progress bar because its repository-wide phase scan reported `unscoped`. The per-plan ledger and roadmap record 3/3 plans; phase completion remains pending verification.

## Known Limitations

- This qualifies only the exact generated DMG MBC1 type `$03` route: 32 KiB ROM, 8 KiB battery RAM, no RTC or rumble, GabbaBoy 0.3.0 pinned source, local macOS arm64 source consumer.
- No fresh-process R2/R3 save journey was run; that remains Phase 10.
- No relocated installed consumer journey was run; that remains Phase 11.
- No mGBA interoperability, broad Game Boy compatibility, hardware, browser, Linux/Windows, hosted CI, release, crash containment, or durable snapshot-format claim is made.
- Unrelated pre-existing working-tree changes were preserved and remain unstaged.

## Next Phase Readiness

Phase 9's selected local source-consumer contract is qualified and reviewed. Phase 10 and Phase 11 remain pending and were not started by this plan.

---
*Phase: 09-qualified-dmg-mbc1-snapshot-contract*
*Completed: 2026-11-17*

## Self-Check: PASSED

- Summary file exists and has no trailing whitespace.
- All six plan implementation commits are ancestors of `HEAD`.

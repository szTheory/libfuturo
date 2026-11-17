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
    description: Selected-route snapshot sizing, capture, replay, and continuation pass through the public consumer.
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
        ref: "gabbaboy_source_snapshot_refusals: 44 exact refusal vectors; final focused CTest set (4/4)"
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

**A reproducible source-only gate qualifies the exact local DMG MBC1 snapshot route and verifies that STOP restoration preserves CGB behavior.**

## Performance

- **Duration:** 4h 0m
- **Started:** 2026-11-16T20:30:16Z
- **Completed:** 2026-11-17T00:30:45Z
- **Tasks:** 2
- **Files modified:** 8

## Accomplishments

- Added the canonical local source-only gate with exact test inventories, first-failure stages, source fingerprint checks, and main, default-off, API 8, and focused snapshot routes.
- Verified candidate snapshot native STOP state against wrapper STOP flags before any live restore; checksum-repaired vectors exercise both mismatch directions.
- Limited VBlank-before-STOP frame publication to the selected DMG MBC1 route and added a CGB regression for unchanged zero-work behavior and caller buffers.
- Recorded the exact qualified build, generated fixture, snapshot envelope, verification results, and remaining Phase 10/11 acceptance boundaries.

## Task Commits

1. **Task 1: Run the selected snapshot source route with compatibility controls** — `bc00c57` (feat).
2. **Task 2: Final qualification, review, and accepted review fixes** — `16e02a4`, `39fd7ba`, `09286a9`, `dbd50da`, `badd1c7` (fix/test).

All six implementation commits measured from the plan ledger are listed above. The closeout metadata commit is separate and follows this summary.

## Files Created/Modified

- `scripts/check-gabbaboy-snapshot.sh` — reproducible source-only preflight and test gate.
- `CMakeLists.txt`, `cmake/ExpectGabbaBoySnapshotFailure.cmake` — exact CGB regression registration and updated 44-vector marker.
- `src/gabbaboy_adapter.c` — scratch candidate STOP consistency validation and DMG-only frame-before-STOP publication.
- `tests/installed-consumer/gabbaboy_session.c` — native/wrapper mismatch vectors and CGB compatibility regression.
- `docs/gabbaboy-profile.md` — DMG behavior revision 4, ownership, eligibility, and STOP behavior disclosure; CGB remains revision 2.
- `09-QUALIFICATION.md` — exact local source/build/fixture/envelope evidence and scope limits.
- `09-REVIEW.md` — final clean review disposition.

## Executed Checks

The canonical local gate passed on macOS Darwin/arm64 using Xcode-selected Clang and SDK 26.5:

```sh
bash scripts/check-gabbaboy-snapshot.sh
```

It passed the main source inventory 48/48, default-off route 1/1, Muhtari API 8 route 9/9, and final focused snapshot set 4/4, with zero skips. Every recorded stage used the same source fingerprint `71d33e0de5a10cbba781871dac6ed858a0e9f07e8245351772574a157e17a2b6`. The gate ran the exact changed consumer, adapter, and dispatcher object checks before dependency builds.

The focused command passed all four snapshot tests:

```sh
ctest --test-dir build/gabbaboy-snapshot-phase9 --output-on-failure --no-tests=error -R '^gabbaboy_source_snapshot_(replay|capture|refusals|oracle_controls)$'
```

The affected CGB and CGB MBC5 compatibility set passed 12/12:

```sh
ctest --test-dir build/gabbaboy-snapshot-phase9 --output-on-failure --no-tests=error -R '^(gabbaboy_cgb_source_(session|stop_compat|refusals|boundaries)|gabbaboy_source_cgb_mbc5_(preflight|media|admission|refusals|save_restart|save_envelope_refusals|save_recovery|save_oracle_controls))$'
```

The configured GSD code review completed clean with no findings across ten reviewed files. `git diff --cached --check` passed before the task commit. The complete source-only qualification evidence and build identities are in [09-QUALIFICATION.md](09-QUALIFICATION.md).

## Decisions Made

- A bounded 32 KiB ROM copy is retained only for an eligible loaded DMG MBC1 snapshot instance so restore can validate and continue an isolated candidate core.
- The scratch candidate must agree with wrapper STOP flags in both directions; a one-half-dot probe distinguishes native STOP without inspecting opaque native state bytes, then reloads the original candidate before later validation.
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

- The new CGB regression changed the exact expected test inventory, and the semantic STOP vectors increased the expected refusal count from 42 to 44. The gate markers were updated and all final inventories passed.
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

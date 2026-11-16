---
phase: 09-qualified-dmg-mbc1-snapshot-contract
plan: "01"
subsystem: emulation-state
tags: [gabbaboy, dmg, mbc1, snapshot]

requires: []
provides:
  - Identity-bound DMG MBC1 snapshot capture and restore through the existing public API
  - Public-consumer checks for exact sizing, refusal boundaries and adapter continuation
affects: [phase-09-plan-02, phase-10-fresh-process-restore, phase-11-installed-qualification]

actuals:
  tokens: 18163
  tasks: 2
  commits: 3
plan_head_before: 691cfbf54fc39b53e55b47b83469177f374a502b
plan_head_after: e41a2d4c63be4e7a49f990364ae4f8f8b2b86020

tech-stack:
  added: []
  patterns: [bounded-little-endian-snapshot-envelope, public-consumer-continuation-oracle]

key-files:
  created:
    - .planning/workstreams/playstead-integration/phases/09-qualified-dmg-mbc1-snapshot-contract/09-01-SUMMARY.md
    - .planning/workstreams/playstead-integration/phases/09-qualified-dmg-mbc1-snapshot-contract/deferred-items.md
  modified:
    - src/gabbaboy_adapter.c
    - src/libfuturo_internal.h
    - src/synthetic.c
    - CMakeLists.txt
    - tests/installed-consumer/gabbaboy_session.c
    - tests/installed-consumer/gabbaboy_fixture.h
    - tests/installed-consumer/gabbaboy_oracle.h

key-decisions:
  - "Keep the public ABI and API revision unchanged; raise only the DMG behavior revision to 4, leaving CGB at 2."
  - "Bind the fixed 512-byte little-endian wrapper to LF_BUILD_ID, GabbaBoy 0.3.0/source a3f3390451f9a893aa47475f15a722ada86daaa6, profile/configuration, exact ROM digest and serialized adapter continuation."
  - "Accept snapshots only for the loaded DMG MBC1 type $03 route with 32 KiB ROM, 8 KiB battery RAM and no RTC or rumble; cap the complete envelope at 1 MiB."

patterns-established:
  - "Snapshot metadata and opaque native bytes share one bounded SHA-256 checked envelope; checksum bytes are excluded from the digest input."
  - "Restore publishes adapter continuation only after native-state acceptance and retains the receiving instance's media-generation baseline."

requirements-completed: [PROFILE-01, SNAP-01, SNAP-02]
coverage:
  - id: D1
    description: "The DMG/default profile advertises snapshots, while only the loaded selected MBC1 battery topology supports instance operations; CGB and other cartridge routes remain unsupported."
    requirement: PROFILE-01
    verification:
      - kind: integration
        ref: "ctest --test-dir build/gabbaboy-snapshot-phase9 --output-on-failure --no-tests=error -R '^gabbaboy_source_snapshot_replay$'"
        status: pass
    human_judgment: false
  - id: D2
    description: "Snapshot size is independently fixed at 512-byte wrapper plus 197368-byte native payload; zero, short, exact and excess capacities preserve the required canaries and do not advance the guest."
    requirement: SNAP-01
    verification:
      - kind: integration
        ref: "ctest --test-dir build/gabbaboy-snapshot-phase9 --output-on-failure --no-tests=error -R '^gabbaboy_source_snapshot_capture$'"
        status: pass
    human_judgment: false
  - id: D3
    description: "Matching snapshots restore media and complete adapter continuation across frame replay, pending and delivered input, pre-first-frame state, STOP wait/wake and caller-buffer reuse."
    requirement: SNAP-02
    verification:
      - kind: integration
        ref: "ctest --test-dir build/gabbaboy-snapshot-phase9 --output-on-failure --no-tests=error -R '^gabbaboy_source_snapshot_(replay|capture)$'"
        status: pass
    human_judgment: false

duration: 45min
completed: 2026-11-16
status: complete
---

# Phase 09 Plan 01: Qualified DMG MBC1 Snapshot Contract Summary

**Identity-bound DMG MBC1 snapshots now replay through the public API with exact bounds and adapter continuation.**

## Performance

- **Duration:** 45 min
- **Started:** 2026-11-16T18:38:18Z
- **Completed:** 2026-11-16T19:23:01Z
- **Tasks:** 2
- **Files modified:** 7 implementation and consumer files, plus this summary and a deferred-check note

## Accomplishments

- Added snapshot discovery and dispatch for the selected DMG MBC1 battery route without changing public signatures or struct layouts.
- Added the 512-byte little-endian identity header, exact native-size query, 1 MiB total bound, full-envelope checksum and post-acceptance continuation restore.
- Added source-consumer replay and capture coverage for media generation, full-span canaries, successful and refused replacement, zero-work, pre-first-frame and input continuation, STOP wait/wake, and overwritten caller storage.

## Task Commits

Each task was committed atomically:

1. **Task 1: Discover, capture and replay one exact MBC1 checkpoint through the public API** — `4cf6a28` (test), `cde4b71` (feat)
2. **Task 2: Prove exact capture bounds and complete adapter continuation** — `e41a2d4` (test)

## Files Created/Modified

- `src/gabbaboy_adapter.c` — snapshot identity, bounds, checksum, native save/load and continuation state.
- `src/libfuturo_internal.h` and `src/synthetic.c` — private adapter declarations, public dispatch and DMG capability.
- `CMakeLists.txt` — registered the required capture regression.
- `tests/installed-consumer/gabbaboy_session.c` — replay, sizing and continuation checks through public calls.
- `tests/installed-consumer/gabbaboy_fixture.h` and `tests/installed-consumer/gabbaboy_oracle.h` — same-topology input/STOP fixtures and independent size, media and audio timing expectations.

## Decisions Made

- Preserved the existing public ABI and API revision; advanced only DMG behavior revision from 3 to 4, leaving CGB at 2.
- Bound snapshots to the exact selected cartridge tuple and to the current build, pinned core release/source, configuration/options, ROM extent/digest and native format/behavior.
- Kept native state opaque in production; test expectations independently derive the native extent and fixture progression.

## Deviations from Plan

None — the plan's two tasks and required checks completed as written.

## Issues Encountered

- The extra `gabbaboy_installed_consumer` CTest failed before its consumer ran: the local sandbox denied its relocation isolation probe (`sandbox-exec: Operation not permitted`). This is outside the plan's required check set and is recorded in [deferred-items.md](./deferred-items.md); no unrelated relocation changes were staged.
- The required replay and capture CTests both passed after the final consumer rebuild.

## User Setup Required

None — no external configuration is required.

## Next Phase Readiness

Plan 09-01 is complete. Plan 09-02 can add the malformed and incompatible snapshot refusal matrix; this executor did not start it.

---
*Phase: 09-qualified-dmg-mbc1-snapshot-contract*
*Completed: 2026-11-16*

## Self-Check: PASSED

- Summary file exists at the planned phase path.
- Task commits `4cf6a28`, `cde4b71`, and `e41a2d4` are ancestors of current HEAD.
- The staged Plan 09 task diffs passed `git diff --check`; whole-working-tree whitespace findings were pre-existing and are recorded in [deferred-items.md](./deferred-items.md).

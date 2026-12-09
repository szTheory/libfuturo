---
phase: 06-local-dmg-battery-saves
plan: 02
subsystem: documentation
tags: [macOS, DMG, battery-save, guide, documentation-contract]
requires:
  - phase: 05-a78-and-dmg-in-one-macos-player
    provides: [supported A78 and DMG player routes, fixed DMG keyboard controls, native full-screen]
  - phase: 06-01
    provides: [local DMG battery save behavior and fixture limits]
provides:
  - Player guide for the supported A78 and DMG routes, controls, full-screen, and save behavior.
  - Fast documentation contract for the supported profile and save limitations.
affects: [macos-player, milestone-closeout]
actuals:
  tokens: null # Not measured; shared uncommitted edits prevent isolating a reliable diff size.
  tasks: 2
  commits: 0
tech-stack:
  added: []
  patterns:
    - Keep product guidance concise and scope claims to tested generated fixtures.
    - Use a static docs contract to catch missing or contradictory user-facing claims cheaply.
key-files:
  created:
    - .planning/workstreams/macos-player/phases/06-local-dmg-battery-saves/06-02-SUMMARY.md
  modified:
    - docs/native-macos-host.md
    - scripts/check-macos-player.sh
key-decisions:
  - "Document the exact fixed DMG map: arrows, Z=A, X=B, Return=Start, Shift=Select."
  - "Limit save claims to the generated DMG MBC1 battery fixture on macOS and distinguish cartridge RAM from unsupported machine snapshots."
patterns-established:
  - "Run the static guide contract before broader player checks when documentation claims change."
requirements-completed: [DOC-03]
coverage:
  - id: D1
    description: "The guide explains both supported player routes, the selected DMG controls, and standard macOS full-screen."
    requirement: DOC-03
    verification:
      - kind: unit
        ref: "./scripts/check-macos-player.sh --docs"
        status: pass
    human_judgment: false
  - id: D2
    description: "The guide states the tested battery-save behavior and explicitly limits profile, fixture, platform, snapshot, and durability claims."
    requirement: DOC-03
    verification:
      - kind: unit
        ref: "./scripts/check-macos-player.sh --docs"
        status: pass
    human_judgment: false
duration: not isolated
completed: 2026-11-20
status: complete
---

# Phase 6 Plan 02: Player save and compatibility guide

**The macOS player guide now explains the supported A78 and DMG routes and sets clear limits for DMG battery saves.**

## Performance

- **Duration:** Not isolated from the shared session.
- **Tasks:** 2
- **Commits:** 0, per the shared-worktree instruction.
- **Files modified:** 2.

## Accomplishments

- Documented the A78 and selected `gabbaboy-dmg-v1` / `gabbaboy-dmg-default` routes, fixed keyboard controls, and standard macOS full-screen.
- Explained local battery-RAM restore and orderly save behavior, including stale-session conflict handling.
- Limited claims to the generated 8 KiB MBC1 battery fixture on macOS; machine snapshots, named-title compatibility, other platforms, and power-loss durability remain unclaimed.
- Extended the existing `--docs` contract to guard these claims.

## Files Created/Modified

- `docs/native-macos-host.md` — supported routes, controls, and save guidance.
- `scripts/check-macos-player.sh` — fast static documentation contract.

## Decisions Made

- Use the user-selected fixed map: arrows for directions, Z=A, X=B, Return=Start, Shift=Select.
- Keep the fixture and platform evidence boundary explicit and do not imply snapshots or power-loss durability.

## Deviations from Plan

None.

## Checks

- `./scripts/check-macos-player.sh --docs` passed with `product_documentation: result=pass`.
- The documentation contract was also included in the final focused Phase 6 evidence set.

## Issues Encountered

None.

## User Setup Required

None.

## Next Phase Readiness

The guide is aligned with the tested save behavior. Plan 03 retains the independent fixture checkpoints and negative-path regression evidence.

## Self-Check: PASSED

- The guide and contract-check paths exist.
- The recorded documentation contract result is passing.
- No commit or duration claim is inferred from the shared worktree.

---
*Phase: 06-local-dmg-battery-saves*
*Completed: 2026-11-20*

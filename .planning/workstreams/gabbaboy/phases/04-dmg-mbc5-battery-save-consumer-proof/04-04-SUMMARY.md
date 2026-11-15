---
phase: 04-dmg-mbc5-battery-save-consumer-proof
plan: "04"
subsystem: testing
tags: [gabbaboy, mbc5, qualification, muhtari-api8]
requires:
  - phase: 04-dmg-mbc5-battery-save-consumer-proof
    provides: MBC5 source and relocated installed consumers plus fail-closed evidence validation
provides:
  - Exact-source MBC5 and sequential API 8 qualification records
  - Completed Phase 4 validation map
affects: [gabbaboy-save, gabbaboy-milestone-audit]
actuals:
  tasks: 3
  commits: 2
tech-stack:
  added: []
  patterns:
    - Run long compatibility routes from a clean clone pinned to the exact source commit.
    - Diagnose slow native checks with short exact-source preflights and focused reruns.
key-files:
  created:
    - .planning/workstreams/gabbaboy/phases/04-dmg-mbc5-battery-save-consumer-proof/04-QUALIFICATION.md
    - .planning/workstreams/gabbaboy/phases/04-dmg-mbc5-battery-save-consumer-proof/04-04-SUMMARY.md
  modified:
    - .planning/workstreams/gabbaboy/phases/04-dmg-mbc5-battery-save-consumer-proof/04-VALIDATION.md
key-decisions:
  - Keep the dirty CGB/browser experiments outside the exact-source MBC5 evidence and scoped commits.
  - Keep API 8 as a sequential compatibility regression; local timing and transient network failures do not justify CI changes.
requirements-completed: [COMPAT-04, CI-03, DOC-04]
coverage:
  - id: D1
    description: Source and relocated installed MBC5 save routes pass on exact committed source.
    requirement: COMPAT-04
    verification:
      - kind: integration
        ref: bash scripts/check.sh (64/64 CTests; 77/77 required rows)
        status: pass
    human_judgment: false
  - id: D2
    description: API 8 NTSC/PAL compatibility passes after the canonical MBC5 route.
    requirement: COMPAT-04
    verification:
      - kind: integration
        ref: bash scripts/check-muhtari-api8.sh (17/17 tests, sequential)
        status: pass
    human_judgment: false
  - id: D3
    description: Public support claims and result evidence validation match the selected fixture and limits.
    requirement: DOC-04
    verification:
      - kind: unit
        ref: node --test tests/browser/browser-docs-contract.test.mjs
        status: pass
      - kind: unit
        ref: cmake -DLIBFUTURO_SOURCE_DIR="$PWD" -P tests/gabbaboy_result_controls.cmake
        status: pass
    human_judgment: false
  - id: D4
    description: No CI topology change is made without a measured benefit.
    requirement: CI-03
    verification:
      - kind: other
        ref: Exact-source local timing review recorded in 04-QUALIFICATION.md
        status: pass
    human_judgment: false
duration: multi-session; elapsed wall time not recorded
completed: 2026-11-14
status: complete
---

# Phase 04 Plan 04: Final compatibility and qualification

**The exact committed MBC5 source passed the canonical source/installed route and the sequential Muhtari API 8 regression.**

## Performance

- **Duration:** Executed across resumed sessions; aggregate wall time was not recorded.
- **Completed:** 2026-11-14
- **Tasks:** 3
- **Files changed for this closeout:** 3 planning records; existing product guidance remained consistent and passed its docs contract.

## Accomplishments

- Recorded source, installed package, fixture, provenance, license, executable, and source fingerprint identities for commit `22cb22b7340f881cabffe64a4923d67759b22479` in [04-QUALIFICATION.md](04-QUALIFICATION.md).
- Completed the validation map with all task rows and Wave 0 requirements passing.
- Verified the public docs and the final evidence pair with the Node docs contract and Gabbaboy result controls.
- Confirmed the posted consumer compile error came from the unrelated dirty CGB consumer rewrite; the exact committed source compiled and passed its relocated preflight.

## Task Commits

1. **Align the MBC5 evidence contract** — `236389c` (`test: align MBC5 consumer evidence contract`)
2. **Attribute battery recovery markers correctly** — `22cb22b` (`fix: attribute battery recovery markers to refusal route`)

These two focused fixes were validated by the final canonical run. No source or CI changes were needed after it.

## Checks

- MBC5 relocated preflight passed on the clean exact-source clone.
- `bash scripts/check.sh`: 64/64 CTests and 77/77 required evidence rows passed; source route 17/17 and relocated installed route 16/16; total CTest time 302.14 seconds.
- `bash scripts/check-muhtari-api8.sh`, run afterward: 17/17 tests passed in 73.58 seconds. The route covers Muhtari v0.12.0/API 8 NTSC and PAL package consumers and preserves API 7/default-off package behavior.
- `node --test tests/browser/browser-docs-contract.test.mjs`: 11/11 passed.
- `cmake -DLIBFUTURO_SOURCE_DIR="$PWD" -P tests/gabbaboy_result_controls.cmake`: valid evidence accepted and malformed, missing, substituted, failed, skipped, and mismatched evidence rejected.
- `bash -n scripts/check.sh`, `sh -n tests/installed-consumer/relocate-gabbaboy.sh`, and `cmake -P cmake/CheckContract.cmake` passed before the canonical run.

## Deviations and issues

The first full API 8 attempt was interrupted by slow GitHub transfer/DNS failures during package-mode configuration and three test timeouts. A short connectivity preflight then passed; the three affected controls passed individually, followed by a complete 17/17 API 8 run. This was an environment/network issue, not a Muhtari capability gap. No CI change was warranted.

The shared dirty worktree remains intact. The exact-source clone excluded the uncommitted CGB and browser experiments, and no live checkout/build permissions were changed.

## Scope limits

Evidence is local to Darwin/arm64 and the generated DMG MBC5 `$1B` fixture. It does not establish other MBC5 topologies, CGB battery behavior, RTC, snapshots, retail-game or hardware accuracy, other platforms, hosted CI, crash/power-loss durability, release readiness, or publication readiness. See [04-QUALIFICATION.md](04-QUALIFICATION.md) for exact identities and remaining limits.

## Next phase readiness

Phase 4's three requirements are complete. Run the Gabbaboy v1.3 milestone audit before archiving; do not start another milestone as part of this plan.

## Self-Check: PASSED

- Both final route reports bind to the same committed source and source fingerprint.
- Required result counts, fixture provenance, license identity, package identity, and local-only limits agree with the machine reports.
- All recorded automated checks passed after the final qualification artifacts were added.

---
*Phase: 04-dmg-mbc5-battery-save-consumer-proof*
*Completed: 2026-11-14*

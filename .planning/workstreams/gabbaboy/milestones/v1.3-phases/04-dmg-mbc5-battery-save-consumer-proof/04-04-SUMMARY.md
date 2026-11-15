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
  commits: 3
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

**The exact committed MBC5 source passed the canonical source/installed route and the sequential Muhtari API 8 regression, and the phase security audit closed all planned threats.**

## Performance

- **Duration:** Executed across resumed sessions; aggregate wall time was not recorded.
- **Completed:** 2026-11-14
- **Tasks:** 3
- **Files changed for this closeout:** 3 planning records; existing product guidance remained consistent and passed its docs contract.

## Accomplishments

- Recorded source, installed package, fixture, provenance, license, executable, and source fingerprint identities for commit `58dafe9d7670d925b8e629aa6c6c6d7b8df498a2` in [04-QUALIFICATION.md](04-QUALIFICATION.md).
- Completed the validation map with all task rows and Wave 0 requirements passing.
- Verified the public docs and the final evidence pair with the Node docs contract and Gabbaboy result controls.
- Diagnosed the earlier missing MBC5 fixture header in the relocated staging script and confirmed its committed staging guard; the current exact-source consumer passed the relocated preflight.
- Restricted the save-test scratch root and storage directory to owner-only `0700`, then verified the modes with a direct runtime probe. The security audit closed all nine unique planned threats; code review is clean.

## Task Commits

1. **Align the MBC5 evidence contract** — `236389c` (`test: align MBC5 consumer evidence contract`)
2. **Attribute battery recovery markers correctly** — `22cb22b` (`fix: attribute battery recovery markers to refusal route`)

These two focused fixes were validated by the canonical run. A later test-hardening fix was separately reviewed and then included in the final exact-source qualification. It did not change library behavior or CI topology.

3. **Restrict GabbaBoy save-test scratch permissions** — `58dafe9` (`fix(test): restrict GabbaBoy save scratch permissions`)

## Checks

- The MBC5 relocated preflight passed on exact committed source with checkout/build denied to the downstream process.
- `bash scripts/check.sh`: 64/64 CTests and 77/77 required evidence rows passed; source route 17/17 and relocated installed route 16/16, including all five installed MBC5 cases; total CTest time 373.18 seconds.
- `bash scripts/check-muhtari-api8.sh`, run afterward: 17/17 tests passed in 107.66 seconds. The route covers Muhtari v0.12.0/API 8 NTSC and PAL package consumers and preserves API 7/default-off package behavior.
- Four focused source save/recovery CTests passed, the exact-source contract check passed, and the mode probe observed `0700` on both generated directories.
- Security audit: 9/9 unique threats closed, no blocking or nonblocking threats open. Code review: clean.
- `node --test tests/browser/browser-docs-contract.test.mjs`: 11/11 passed.
- `cmake -DLIBFUTURO_SOURCE_DIR="$PWD" -P tests/gabbaboy_result_controls.cmake`: valid evidence accepted and malformed, missing, substituted, failed, skipped, and mismatched evidence rejected.
- `bash -n scripts/check.sh`, `sh -n tests/installed-consumer/relocate-gabbaboy.sh`, and `cmake -P cmake/CheckContract.cmake` passed before the canonical run.

## Deviations and issues

The first API 8 attempt was interrupted by slow GitHub transfer/DNS failures and three test timeouts. A short connectivity preflight then passed; the affected controls passed individually, followed by complete 17/17 API 8 runs. The final run is bound to commit `58dafe9` and the same fingerprint as the canonical MBC5 route. Local timing still does not justify a CI change.

The shared dirty `gabbaboy_session.c` CGB experiment still omits the MBC5 save CLI handlers and is not included in qualification. It was preserved without cleanup or reset. The canonical checks ran from a separate clean exact-source clone.

The shared dirty worktree remains intact. The exact-source clone excluded the uncommitted CGB and browser experiments, and no live checkout/build permissions were changed.

## Scope limits

Evidence is local to Darwin/arm64 and the generated DMG MBC5 `$1B` fixture. It does not establish other MBC5 topologies, CGB battery behavior, RTC, snapshots, retail-game or hardware accuracy, other platforms, hosted CI, crash/power-loss durability, release readiness, or publication readiness. See [04-QUALIFICATION.md](04-QUALIFICATION.md) for exact identities and remaining limits.

## Next phase readiness

Phase 4's three requirements are complete. Run the Gabbaboy v1.3 milestone audit before archiving; do not start another milestone as part of this plan.

## Self-Check: PASSED

- Both final route reports bind to commit `58dafe9d7670d925b8e629aa6c6c6d7b8df498a2` and source fingerprint `sha256:d97b456a32bf3d315c09702679729607dd6bb09798c07b988e85a73b574bff76`.
- Required result counts, fixture provenance, license identity, package identity, and local-only limits agree with the machine reports.
- All recorded automated checks passed after the final qualification artifacts were added.

---
*Phase: 04-dmg-mbc5-battery-save-consumer-proof*
*Completed: 2026-11-14*

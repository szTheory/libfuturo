---
phase: 11-mac-browser-player-and-qualification
plan: "03"
subsystem: testing
tags: [api7, mac-arm64, chrome-for-testing, cdp, evidence]
requires:
  - phase: 11-02
    provides: Installed API 7 player with lifecycle and accessible controls
provides:
  - Pinned native Chrome smoke harness with generated API 7 fixtures
  - Strict smoke evidence validation for scenario order and actual served asset digests
affects: [phase-11-plan-04, mac-browser-qualification]
actuals:
  tokens: 21494.25
  tasks: 2
  commits: 4
commits: 4
plan_head_before: 7b2ce40b7309eb62d512fe0b5bd4e6f31d596769
plan_head_after: 3cd2a4aac544bb976bdc5aa3cc25f9463c8ccdd2
tech-stack:
  added: []
  patterns:
    - Node built-in CDP observation for native Chrome smoke
    - Hash actual served response bodies before diagnostic early returns
key-files:
  created:
    - tests/browser/mac-player.mjs
    - tests/browser/mac-player-fixtures.c
    - .planning/workstreams/browser-host/phases/11-mac-browser-player-and-qualification/evidence/11-03-task1-red.tap
    - .planning/workstreams/browser-host/phases/11-mac-browser-player-and-qualification/evidence/11-03-task1-red.json
  modified:
    - tests/browser/mac-player-evidence.mjs
    - tests/browser/mac-player-evidence.test.mjs
    - scripts/check-browser-host-worktree.sh
key-decisions:
  - "Smoke accepts the runner's exact five ordered outcomes, including picker refusal and retry."
  - "The smoke report records CDP-measured asset body hashes before returning, so the strict validator can bind the actual served bytes."
  - "The final unfiltered native qualification and aggregate API 8 regression remain in Plan 11-04."
patterns-established:
  - "Native Chrome checks use the pinned mac-arm64 binary, --use-mock-keychain, a temporary HOME/profile, and generated fixtures."
requirements-completed: [HOST-12]
coverage:
  - id: D1
    description: Focused visible Chrome smoke exercises startup, invalid-file recovery, a real guest frame and PCM, and isolated-browser cleanup.
    requirement: HOST-12
    verification:
      - kind: e2e
        ref: scripts/check-browser-host-worktree.sh mac-player-smoke
        status: pass
    human_judgment: false
  - id: D2
    description: Strict evidence validation accepts the exact smoke inventory and rejects stale, unsafe, incomplete, or mismatched evidence.
    verification:
      - kind: unit
        ref: tests/browser/mac-player-evidence.test.mjs
        status: pass
    human_judgment: false
duration: 32min
completed: 2026-11-21
status: complete
---

# Phase 11 Plan 03: Visible Chrome Qualification Summary

**A pinned native Chrome smoke now validates five ordered API 7 outcomes and binds all six player assets to measured served bytes.**

## Performance

- **Duration:** 32 minutes
- **Started:** 2026-11-21T12:49:13Z
- **Completed:** 2026-11-21T13:21:07Z
- **Tasks:** 2
- **Files modified:** 7

## Accomplishments

- Added generated API 7 fixture emission and a native Chrome CDP harness that uses the pinned Chrome for Testing binary with `--use-mock-keychain`, temporary HOME/profile paths, and no user content.
- Corrected the smoke inventory to require the runner's five ordered rows, including `picker_admission_retry`; the validator now accepts only the exact smoke evidence shape.
- Recorded actual served response digests before the smoke route exits. The strict validator now sees all six asset hashes, including the direct palette notice read.
- Preserved the smoke report, built assets, and source identity in the local worktree evidence directory.

## Verification

| Check | Result |
|---|---|
| `node --test tests/browser/mac-player-evidence.test.mjs` | 17/17 pass, including negative controls |
| `node --check tests/browser/mac-player.mjs` | Pass |
| `bash -n scripts/check-browser-macos-player.sh scripts/check-browser-host-worktree.sh` | Pass |
| `cc -std=c17 -Wall -Wextra -Werror -I tests/installed-consumer -fsyntax-only tests/browser/mac-player-fixtures.c` | Pass |
| `scripts/check-browser-host-worktree.sh mac-player-smoke` | Pass: five scenarios, six served-asset digests, clean network observation, and browser/profile/HOME/fixture cleanup |

The smoke is local diagnostic evidence only. It does not claim the unfiltered native qualification, the separate Linux API 8 regression, hosted CI, hardware, or release evidence. The passing report is at `build/browser-host-worktree/mac-player-smoke-20261121T125507Z-88628/mac-player-build/evidence/mac-player-qualification.json`.

## Task Commits

1. **Task 1: Observe the product journey in pinned visible Chrome** — `db3c861` (feat)
2. **Task 2: Validate and preserve a fresh native qualification row** — `7b138d2` (test), `1993dc1` (fix), `3cd2a4a` (fix)

## Files Created/Modified

- `tests/browser/mac-player.mjs` — pinned native Chrome route and CDP observations.
- `tests/browser/mac-player-fixtures.c` — generated lawful test fixtures.
- `tests/browser/mac-player-evidence.mjs` — exact five-row smoke inventory and digest validation.
- `tests/browser/mac-player-evidence.test.mjs` — acceptance and rejection contract tests.
- `scripts/check-browser-host-worktree.sh` — Mac route, fixture snapshot allowlist, and retained Mac evidence.
- `evidence/11-03-task1-red.tap` and `evidence/11-03-task1-red.json` — saved TDD red evidence for the inventory mismatch.

## Decisions Made

- Kept smoke output strictly separate from final qualification. Plan 11-04 owns the one full native route and the API 8 aggregate regression.
- Kept physical speaker output, hosted CI, hardware, and release status unclaimed.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Reconciled smoke validator and runner inventory**
- **Found during:** Task 2
- **Issue:** The runner emitted five rows while the validator expected four, so the focused gate rejected the valid picker recovery result.
- **Fix:** Added a failing inventory acceptance test, then updated the validator to require the exact five ordered rows.
- **Files modified:** `tests/browser/mac-player-evidence.mjs`, `tests/browser/mac-player-evidence.test.mjs`
- **Verification:** RED evidence passed `gsd-tools check tdd-red-evidence`; the corrected suite passed 17/17.
- **Committed in:** `7b138d2`, `1993dc1`

**2. [Rule 1 - Bug] Preserve served-body digests on smoke early exit**
- **Found during:** Task 2
- **Issue:** Smoke returned before exporting the CDP body hashes, so the evidence validator could not verify `index.html` even though the harness had measured it.
- **Fix:** Publish the measured body hashes and clean-network result before the smoke branch returns.
- **Files modified:** `tests/browser/mac-player.mjs`
- **Verification:** The integrated pinned Chrome smoke passed and the report contains six served-asset hashes.
- **Committed in:** `db3c861`

**Total deviations:** 2 auto-fixed bugs. Both were directly within the planned validator and browser-evidence scope.

## Issues Encountered

- The first default-sandbox Chrome launch was blocked by Crashpad permissions before CDP startup. The same pinned route was rerun with approved local app execution; Chrome used `--use-mock-keychain` and a temporary HOME/profile, and no system keychain dialog appeared.
- The plan's standalone C syntax command omitted the fixture include path. Adding `-I tests/installed-consumer` resolved the command without source changes.
- Broader pre-existing worktree edits remain untouched. Only the Mac-specific helper hunks and files were committed.

## User Setup Required

None.

## Next Phase Readiness

Plan 11-04 can run the exact unfiltered Mac route once on final source, then the separate API 8 aggregate route. HOST-13, ACCESS-01, VERIFY-07, VERIFY-08, DOC-05, and hosted qualification remain pending until their respective checks pass. The preserved v2.2 Firefox stop remains unchanged. No user action is needed for the next plan.

---
*Phase: 11-mac-browser-player-and-qualification*
*Completed: 2026-11-21*

## Self-Check: PASSED

- Summary file exists and is non-empty.
- Task commits `7b138d2`, `1993dc1`, `db3c861`, and `3cd2a4a` are ancestors of the current HEAD.
- The preserved smoke report has five passing rows, six served-body digests, and successful isolated-browser cleanup.

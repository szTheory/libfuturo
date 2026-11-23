---
phase: 13-qualification-cleanup-and-process-exit
plan: "01"
subsystem: infra
tags: [bash, node-test, cleanup, exit-status]

# Dependency graph
requires: []
provides:
  - Browser worktree snapshots are removed even when evidence preservation fails.
  - Mac player cleanup attempts each run-owned temporary input independently and records actual cleanup state.
affects: [13-02-docker-process-lifecycle]

# Actuals
actuals:
  tokens: 7376
  tasks: 2
  commits: 2

# Tech tracking
tech-stack:
  added: []
  patterns: [status-preserving EXIT traps, scratch-only shell failure injection]

key-files:
  created:
    - tests/browser/qualification-shell-cleanup.test.mjs
  modified:
    - scripts/check-browser-host-worktree.sh
    - scripts/check-browser-macos-player.sh

key-decisions:
  - "Normal and EXIT Mac cleanup use one idempotent finalizer so resources are attempted once and the original route status remains authoritative."
  - "Mac cleanup evidence checks filesystem entries with lstat so a dangling symlink cannot be reported as removed."

patterns-established:
  - "Capture the incoming exit status before cleanup, disarm recursive EXIT handling, and select the original route failure before cleanup failures."
  - "Use isolated scratch repositories and exact-path command shims to inject filesystem failures without touching live build or cache data."

requirements-completed: [CLEAN-01, CLEAN-02]

coverage:
  - id: D1
    description: The browser worktree wrapper reports evidence failures and attempts exact snapshot removal while retaining route status.
    requirement: CLEAN-01
    verification:
      - kind: integration
        ref: "node --test tests/browser/qualification-shell-cleanup.test.mjs — wrapper success, copy and directory failures, snapshot failure, route-status precedence, and allocation failure"
        status: pass
    human_judgment: false
  - id: D2
    description: Mac cleanup independently attempts the fixture, Chrome extraction, and run-specific partial archive, then publishes truthful cleanup evidence.
    requirement: CLEAN-02
    verification:
      - kind: integration
        ref: "node --test tests/browser/qualification-shell-cleanup.test.mjs — Mac early exit, normal completion, injected removal failure, symlink truthfulness, pinned cache and unrelated sentinels"
        status: pass
    human_judgment: false

# Metrics
duration: 20min
completed: 2026-11-23
status: complete
---

# Phase 13 Plan 01: Shell Cleanup Summary

**Browser worktree and Mac player cleanup now attempt every owned cleanup operation without hiding the route result.**

## Performance

- **Duration:** 20 min
- **Started:** 2026-11-23T00:02:11-05:00
- **Completed:** 2026-11-23T00:22:39-05:00
- **Tasks:** 2
- **Files modified:** 3

## Accomplishments

- The worktree wrapper records preservation errors, continues later evidence writes, attempts to delete its exact temporary snapshot, and preserves an earlier route failure.
- The Mac player uses one cleanup routine on normal browser completion and early exit. It independently attempts the generated fixture, Chrome extraction directory, and run-specific partial archive.
- Cleanup reporting reflects actual filesystem entries, and the scratch matrix confirms pinned cache files and unrelated sentinels survive.

## Task Commits

1. **Regression coverage (TDD red step)** — `43a10e8` (`test(13-01)`)
2. **Tasks 1 and 2 implementation (TDD green step)** — `9aa60bd` (`fix(13-01)`)

## Files Created/Modified

- `tests/browser/qualification-shell-cleanup.test.mjs` — scratch Git repository and extracted Mac cleanup seam with exact-path failure injection.
- `scripts/check-browser-host-worktree.sh` — guarded evidence preservation and status-preserving snapshot removal.
- `scripts/check-browser-macos-player.sh` — independent owned-path cleanup, early-exit status handling, and truthful report publication.

## Decisions Made

- Normal and EXIT Mac cleanup share one idempotent finalizer; its cleanup result can fail a successful route while an existing browser failure keeps precedence.
- Cleanup evidence uses `lstat` to count dangling symlinks as entries that remain on disk.

## Deviations from Plan

None — the plan scope and verification boundaries were followed. A dangling-symlink case was added to make cleanup evidence truthful for all filesystem entries.

## Issues Encountered

The first scratch fixture setup raced while creating its cache directory and files. Cache creation was made sequential, and the isolated test suite then passed.

## User Setup Required

None — no external configuration or runtime service is required.

## Next Phase Readiness

Plan 13-01 is complete and CLEAN-01/CLEAN-02 are verified. Plan 13-02 can now implement and test Docker child exit and stdio lifecycle evidence; no browser or Docker route was needed for this plan.

## Self-Check: PASSED

- Summary, validation plan, and both implementation files exist.
- Commits `43a10e8` and `9aa60bd` are ancestors of the current `HEAD`.
- The focused shell cleanup test and both Bash syntax checks passed.

---
*Phase: 13-qualification-cleanup-and-process-exit*
*Completed: 2026-11-23*

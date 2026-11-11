---
phase: quick-261111-lkt
plan: "01"
subsystem: api
tags: [muhtari-api8, source-fingerprint, git, sha256]

requires: []
provides:
  - Shared deterministic SHA-256 fingerprinting for API8 build inputs.
  - API8 source and relocated-installed route reports use the same fingerprint function.
  - Required temporary-repository controls for fingerprint scope and mutation behavior.
affects: [core-profiles, muhtari-api8]

actuals:
  tokens: 3994
  tasks: 1
  commits: 2
commits: 2
plan_head_before: 5bb4b1beba1e078f4742003537dfaebf8078be9d
plan_head_after: 9b15ecca701db382582c4b420a2b0891c9906620

tech-stack:
  added: []
  patterns:
    - Git-sorted tracked and untracked path enumeration with path and content-digest framing.
key-files:
  created:
    - scripts/source-worktree-fingerprint.sh
    - tests/muhtari_api8_source_fingerprint_controls.sh
  modified:
    - CMakeLists.txt
    - scripts/check-muhtari-api8.sh
    - tests/installed-consumer/relocate-muhtari-api8.sh
key-decisions:
  - Both API8 report generators call one POSIX-shell helper and keep the existing report fields and SHA-256 prefix.
  - Include ignored untracked inputs inside the declared roots so ignore rules cannot hide build inputs.
requirements-completed: [CONS-01]
coverage:
  - id: D1
    description: API8 source and installed reports share a fail-closed fingerprint over the declared build inputs.
    requirement: CONS-01
    verification:
      - kind: integration
        ref: tests/muhtari_api8_source_fingerprint_controls.sh
        status: pass
      - kind: integration
        ref: ctest --test-dir build/muhtari-api8 -R '^muhtari_api8_source_fingerprint_controls$' --output-on-failure --no-tests=error
        status: pass
      - kind: integration
        ref: ./scripts/check-muhtari-api8.sh (post-commit exact-HEAD run; pending quick verifier)
        status: unknown
    human_judgment: false

duration: 10 min
completed: 2026-11-11
status: complete
---

# Quick 261111-lkt Plan 01 Summary

**API8 source and relocated-installed evidence now fingerprint every declared tracked and untracked build input through one digest-only helper.**

## Performance

- **Duration:** 10 min, from the RED test commit through the implementation commit
- **Started:** 2026-11-11T15:56:58-05:00
- **Completed:** 2026-11-11T16:06:53-05:00
- **Tasks:** 1
- **Files modified:** 5

## Accomplishments

- Added a no-dependency helper that hashes Git-sorted inputs from `CMakeLists.txt`, `cmake/`, `src/`, `include/`, `scripts/`, and `tests/`. It includes staged and unstaged tracked content plus ignored and ordinary untracked files, and fails closed on staged deletions, missing/unreadable files, unmerged entries, enumeration errors, or hashing errors.
- Replaced both API8 route generators' duplicated fixed path lists with the shared helper. `source_commit`, `source_worktree_fingerprint`, `build_fingerprint`, and the report schema remain unchanged.
- Registered the focused control under `muhtari-api8-contract` and in the required CTest and static API8 test inventories.

## Task Commits

1. **RED: source fingerprint mutation control** — `f31c429` (`test`)
2. **GREEN: shared API8 source fingerprinting** — `9b15ecc` (`fix`)

The summary remains uncommitted for the orchestrator.

## Files Created/Modified

- `scripts/source-worktree-fingerprint.sh` — Enumerates and hashes in-scope inputs, emitting only a 64-character SHA-256 digest.
- `tests/muhtari_api8_source_fingerprint_controls.sh` — Exercises tracked, staged, ordinary untracked, ignored untracked, outside-root, stability, failure, and sentinel controls in a temporary Git repository.
- `scripts/check-muhtari-api8.sh` — Calls the helper and requires the new control in the static API8 inventory.
- `tests/installed-consumer/relocate-muhtari-api8.sh` — Calls the same helper for installed-route evidence.
- `CMakeLists.txt` — Registers the control as a required API8 contract test.

## TDD Gate Compliance

- **RED:** The control exited 1 at its explicit assertion that the production helper was missing. Evidence is in `/private/tmp/libfuturo-api8-fingerprint-red.stdout` and `/private/tmp/libfuturo-api8-fingerprint-red.stderr`.
- **GREEN:** The shared implementation passed the direct control and its registered CTest invocation.
- **REFACTOR:** No separate refactor commit was needed; the final diff review and whitespace check passed.

## Verification

- `sh -n` on the helper, both API8 route scripts, and the focused control: passed.
- `tests/muhtari_api8_source_fingerprint_controls.sh`: passed; six tracked mutations and six untracked mutations changed the digest, repeated runs were stable, ignored in-scope files were included, out-of-root files were excluded, failures emitted no digest, and the source sentinel stayed hidden.
- API8 CMake configure with Muhtari API 8 enabled: passed.
- Registered `muhtari_api8_source_fingerprint_controls` CTest: passed (1/1).
- `git diff --check`: passed.
- **Pending:** The unfiltered `./scripts/check-muhtari-api8.sh` run is intentionally deferred to the post-commit quick verifier so its evidence binds the committed helper at `9b15ecc`. API7 was not rerun.

## Review Outcome

The change addresses Phase 1 review finding WR-01 by replacing both incomplete path lists with one shared enumeration. Self-review confirmed both call sites and the existing identity fields; no independent peer review was run for this quick task.

## Deviations from Plan

None. The control also covers ignored untracked files inside declared roots because they remain possible build inputs.

## Issues Encountered

The first GREEN run exposed a shell case-pattern parsing error in the helper. It was corrected before the focused control passed. No known issues remain in the focused scope.

## Next Step

The GSD quick verifier runs the unfiltered API8 route against the committed source identity. The phase verifier is holding its refresh until that route completes. No user action is needed.

## Self-Check: PASSED

The summary and both task commits are present and reachable from `HEAD`.

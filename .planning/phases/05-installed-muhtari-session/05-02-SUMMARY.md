---
phase: 05-installed-muhtari-session
plan: "02"
subsystem: core-integration
tags: [muhtari, c, cmake, installed-consumer, boundaries, oracle]

# Dependency graph
requires:
  - phase: 05-installed-muhtari-session
    provides: Plan 05-01's installed Muhtari session, owned fixture, and independent oracle
provides:
  - Installed public refusal and frame-boundary coverage with continuation checks
  - Normal-first indexed-oracle negative control and private cumulative-limit adjunct
  - Required Muhtari installed-proof classification in the canonical check
affects: [05-03, installed-consumer, verification]

# Actuals measured from the plan diff (chars / 4) and persisted plan ledger.
actuals:
  tokens: 25433
  tasks: 3
  commits: 6
plan_head_before: eda85bde1f72fa04a75efdabf77307f6ec92abb4
plan_head_after: e135fee74af1ebd037a216a19977c1c7ce80d783
commits: 6

# Tech tracking
tech-stack:
  added: []
  patterns:
    - Reuse the ordinary independent indexed comparator for both positive and negative controls
    - Compile private adapter test seams only into a noninstalled target
    - Require distinct installed child status, stage, marker, and artifact identity

key-files:
  created:
    - cmake/CheckMuhtariTestSeam.cmake
    - cmake/ExpectMuhtariOracleFailure.cmake
    - tests/muhtari_boundaries.c
  modified:
    - CMakeLists.txt
    - cmake/ValidateRequiredResults.cmake
    - scripts/check.sh
    - src/muhtari_adapter.c
    - tests/installed-consumer/CMakeLists.txt
    - tests/installed-consumer/muhtari_session.c
    - tests/installed-consumer/relocate-consumer.sh

key-decisions:
  - "The reachable public oversized-load preflight reports LF_LIMIT_EXCEEDED; the pinned native ERR_UNSUPPORTED_SIZE path is unreachable after the same host bound and remains unclaimed by public tests."
  - "Keep the cumulative UINT32_MAX test seam private and absent from the installed adapter."
  - "Preserve Plan 05-01's independent fixture and oracle values."

patterns-established:
  - "A deliberate oracle failure must first prove the normal installed run passes, then fail through the same ordinary comparator with its exact diagnostic."
  - "A private numeric-limit seam supplements public tests only for boundaries impractical to reach through billions of guest intervals."

requirements-completed: [REAL-03, CORE-10, CORE-09, CONS-03]

# Coverage metadata
coverage:
  - id: D1
    description: "Refused public loads preserve loaded or unloaded session state and independently expected continuation."
    requirement: REAL-03
    verification:
      - kind: integration
        ref: "build/check/muhtari_session --load-refusals"
        status: pass
      - kind: e2e
        ref: "sh tests/installed-consumer/relocate-consumer.sh --muhtari-session; report muhtari-load-refusal"
        status: pass
    human_judgment: false
  - id: D2
    description: "Public work, mask, stride, extent, and audio-capacity boundaries preserve buffers and continuation on rejection."
    requirement: CORE-10
    verification:
      - kind: integration
        ref: "build/check/muhtari_session --frame-boundaries"
        status: pass
      - kind: e2e
        ref: "sh tests/installed-consumer/relocate-consumer.sh --muhtari-session; report muhtari-frame-boundaries"
        status: pass
    human_judgment: false
  - id: D3
    description: "The indexed oracle detects one deliberately wrong expected byte after the normal session passes."
    requirement: CORE-10
    verification:
      - kind: integration
        ref: "cmake -DMUHTARI_SESSION_EXE=build/check/muhtari_session -P cmake/ExpectMuhtariOracleFailure.cmake"
        status: pass
      - kind: e2e
        ref: "sh tests/installed-consumer/relocate-consumer.sh --muhtari-session; report muhtari-oracle-negative-control"
        status: pass
    human_judgment: false
  - id: D4
    description: "The private adapter test reaches UINT32_MAX, rejects one over without advancing, and excludes its seam from production artifacts."
    requirement: CORE-10
    verification:
      - kind: unit
        ref: "ctest --test-dir build/check -R 'muhtari_guest_limit|muhtari_test_seam_scope' --output-on-failure"
        status: pass
    human_judgment: false
  - id: D5
    description: "The relocated consumer requires normal, refusal, boundary, oracle-control, fixture, and installed Muhtari archive evidence."
    requirement: CONS-03
    verification:
      - kind: e2e
        ref: "build/check/relocation-reports/relocate-libfuturo-relocate.kWiSD8.txt"
        status: pass
      - kind: integration
        ref: "build/check/required-results.tsv; installed_muhtari_session"
        status: pass
    human_judgment: false
  - id: D6
    description: "The installed profile/session proof remains identified as the selected Muhtari NTSC digital-joystick profile."
    requirement: CORE-09
    verification:
      - kind: e2e
        ref: "build/check/relocation-reports/relocate-libfuturo-relocate.kWiSD8.txt; muhtari-session-marker"
        status: pass
    human_judgment: false

# Metrics
duration: 29min
completed: 2026-11-02
status: complete
---

# Phase 5 Plan 2: Installed Muhtari Refusal and Boundary Proof Summary

**Installed Muhtari refusal continuation, exact public frame preflights, a calibrated indexed-output negative control, and a private cumulative guest-limit test are required by the canonical check.**

## Performance

- **Duration:** 29 min
- **Started:** 2026-11-02T18:33:03Z
- **Completed:** 2026-11-02T19:02:20Z
- **Tasks:** 3
- **Files modified:** 10 implementation, test, and verification files

## Accomplishments

- Added installed-consumer tests for eight refused-load cases, loaded and unloaded histories, repeated-load behavior, ownership, and three independently checked continuation intervals.
- Added public request and output boundary coverage, with canaries, pending-input preservation, post-rejection continuation, and an ordinary indexed-oracle control that proves a wrong expected byte is detected.
- Added a noninstalled exact cumulative-limit test seam and made the canonical verifier reject incomplete Muhtari installed evidence.
- The final `./scripts/check.sh` completed successfully: 26/26 CTests passed and the required-result validator accepted 29/29 cases. The relocated report contains successful normal, refusal, boundary, and oracle-control children, each tied to the same installed session executable.

## Evidence Identity

- Relocation report: `build/check/relocation-reports/relocate-libfuturo-relocate.kWiSD8.txt`.
- Exact Muhtari source: `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`.
- Owned fixture: 16,512 bytes, SHA-256 `783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256`.
- Installed consumer executable: SHA-256 `a86c8c5962b70e54c6ecc47605c35ec996b8df9bf0761fab32642f3dcc30143f`.
- Installed archives: `liblibfuturo.a` SHA-256 `5e551dda125a1ac176903fe5e575e43375300b19ed2c4f307d77f593e5453790`; `libmuhtari.a` SHA-256 `efccfd2c36107b98c56b8d13e74a91e2dc67898f8437b6ca0862125415a41c1a`; `libnesturbator.a` SHA-256 `b30d8e015103780bbceb8b69210bf494f7f7c49bbbae7347ce47c0d0ece79406`.

## Task Commits

The persisted plan ledger measures six commits between plan start and task completion:

1. **Task 1: Preserve independently expected continuation after refused installed loads** — `39bcc31` (test).
2. **Task 1 reachability adjustment:** `03dbd52` (temporary fix) followed by `01f52f9` (revert); see deviations below.
3. **Task 2: Exercise exact output thresholds and calibrate the indexed comparator** — `62c5cbb` (test), with canary assertion correction `b7999c1` (fix).
4. **Task 3: Require complete Muhtari proof and cover the cumulative limit** — `e135fee` (test).

**Plan metadata:** recorded in a separate documentation commit after summary and state updates.

## Files Created/Modified

- `tests/installed-consumer/muhtari_session.c` — public refusal, boundary, continuation, and oracle-control modes.
- `tests/installed-consumer/relocate-consumer.sh` and `tests/installed-consumer/CMakeLists.txt` — distinct installed child stages and CTest entries.
- `cmake/ExpectMuhtariOracleFailure.cmake` — normal-first expected-index mismatch control.
- `tests/muhtari_boundaries.c` and `cmake/CheckMuhtariTestSeam.cmake` — exact private limit behavior and proof that the seam is absent from the production archive.
- `src/muhtari_adapter.c` — test-only seed seam guarded by `LF_MUHTARI_TESTING`.
- `CMakeLists.txt`, `scripts/check.sh`, and `cmake/ValidateRequiredResults.cmake` — required tests, inventories, and complete installed-proof classification.

## Decisions Made

- The public request bound rejects maximum content plus one as `LF_LIMIT_EXCEEDED` before calling Muhtari. The exact pinned native `ERR_UNSUPPORTED_SIZE` cannot be reached after this identical bound, so no public test claims to cover it and no source-only remapping remains.
- The `UINT32_MAX` seam exists only in a noninstalled test build. Normal installed artifacts expose no seed symbol or test definition.
- Evidence remains finite and specific to the selected Muhtari source pin, owned diagnostic, and local macOS arm64 toolchain; it does not imply broad parser safety or other-target qualification.

## TDD Gate Compliance

The plan marked all three tasks TDD-applicable. Existing Plan 05-01 behavior already passed the selected public routes, so no adapter regression was introduced to manufacture RED evidence. Task 1's tests were added as characterization coverage; the attempted native size remapping was reverted once exact-pin reachability analysis showed the status could not occur through the public route. Task 2's intentional wrong-oracle child provides a real negative control: the normal child exits 0, while changing one expected indexed byte makes the same comparator exit 1 with `muhtari_oracle: index mismatch`. Review also found a test assertion gap for the byte just beyond the video touched extent; the canary check was corrected in `b7999c1` and passed the focused boundary test and final canonical run. Task 3 keeps its test seed seam private; no public behavior was altered to force a failing baseline.

## Deviations from Plan

### Auto-fixed and reachability adjustments

**1. Removed an unreachable native unsupported-size remapping.**
- **Found during:** Task 1
- **Issue:** The action proposed mapping the native `ERR_UNSUPPORTED_SIZE` status, but the adapter checks the identical maximum content extent first, making that core status unreachable through the public API.
- **Adjustment:** Reverted the source mapping in `01f52f9`; the public oversized request remains a tested `LF_LIMIT_EXCEEDED` preflight. Public tests make no claim about native unsupported-size coverage.
- **Verification:** Exact pinned status/bound analysis and the installed refusal route passed; the reachable max-plus-one case is included in that route.
- **Commits:** `03dbd52`, `01f52f9`.

**2. Fixed the valid plus-one video tail assertion.**
- **Found during:** Task 2 final boundary review
- **Issue:** The canary inspection began at the capacity boundary, which omitted the extra declared byte beyond the actual touched extent.
- **Fix:** Check the entire untouched suffix starting at the actual touched extent, so the plus-one declared byte is verified too.
- **Files modified:** `tests/installed-consumer/muhtari_session.c`.
- **Verification:** Focused frame-boundary test, installed relocation route, and final `./scripts/check.sh` passed.
- **Commit:** `b7999c1`.

**Total deviations:** 2 adjustments. No new dependency or production public API was added.

## Issues Encountered

No unresolved issues. The canonical route explicitly reports hosted current-profile qualification as unsupported; hosted CI, hardware, and other targets were outside this plan.

## User Setup Required

None.

## Next Phase Readiness

Plan 05-02's refusal, boundary, oracle, cumulative-limit, and installed-proof checks are complete. Plan 05-03 remains the next Phase 5 plan and is not part of this execution.

## Threat Flags

None. The test-only symbol is excluded from the installed production archive, and no new network, authentication, file-access, or schema boundary was added.

## Self-Check: PASSED

The summary and all newly created plan artifacts exist. All six measured plan commits, including the temporary mapping commit and its revert, are ancestors of the current HEAD.

---
*Phase: 05-installed-muhtari-session*
*Completed: 2026-11-02*

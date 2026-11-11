---
phase: 01-pal-public-consumer-proof
plan: 02
subsystem: api
tags: [muhtari, api8, pal, refusals, snapshots, compatibility, c]
requires:
  - phase: 01-pal-public-consumer-proof
    provides: API 8 PAL routing and generated-fixture consumer from Plan 01-01.
provides:
  - PAL public refusal controls for invalid configuration, buffers, snapshots, and NTSC battery-media operations.
  - NTSC failed-PAL-load continuation control and API 7/API 8 NTSC compatibility evidence.
affects: [01-03, canonical-api8-route]
actuals:
  tokens: 5979
  tasks: 2
  commits: 3
plan_head_before: 0e00dd6428db8c482e948f0feb50ef5d423f93bc
plan_head_after: 3ce7352178bf5ca3a72beaa1ce5fbd89b556c12f
commits: 3
tech-stack:
  added: []
  patterns:
    - Guard refusal buffers and compare subsequent subject/control output for hidden progress.
    - Emit the PAL success marker only after all assertions and cleanup succeed.
key-files:
  created:
    - .planning/workstreams/core-profiles/phases/01-pal-public-consumer-proof/01-02-01-red-evidence.json
  modified:
    - CMakeLists.txt
    - src/muhtari_adapter.c
    - tests/installed-consumer/muhtari_pal.c
key-decisions:
  - "PAL snapshot and NTSC battery-media operations remain unsupported; refuse before guest progress or caller-buffer writes."
  - "Use a live NTSC subject/control pair to prove a rejected PAL replacement load preserves continuation and output."
patterns-established:
  - "Refusal controls compare guarded output and later subject/control continuation."
requirements-completed: [PROFILE-03, COMPAT-01]
coverage:
  - id: D1
    description: "Invalid and cross-profile PAL configuration, short video/audio spans, PAL snapshots, and NTSC battery-media operations are refused without guest progress or caller-buffer mutation."
    requirement: PROFILE-03
    verification:
      - kind: integration
        ref: "./scripts/check-muhtari-api8.sh --focus profile (3/3: PAL refusal consumer, NTSC profile, package modes)"
        status: pass
    human_judgment: false
  - id: D2
    description: "A rejected PAL load leaves a live API 8 NTSC session's identity and continuation equal to an uninterrupted control."
    requirement: PROFILE-03
    verification:
      - kind: integration
        ref: "./scripts/check-muhtari-api8.sh --focus profile (four matched failed-load control frames)"
        status: pass
    human_judgment: false
  - id: D3
    description: "API 7/default-off and API 8 NTSC snapshot regressions pass while PAL snapshot support remains unavailable."
    requirement: COMPAT-01
    verification:
      - kind: integration
        ref: "./scripts/check.sh (CTest 40/40; required-result rows 51/51)"
        status: pass
      - kind: integration
        ref: "./scripts/check-muhtari-api8.sh --focus snapshot (1/1: muhtari_api8_snapshot_contract)"
        status: pass
    human_judgment: false
duration: 28min
completed: 2026-11-11
status: complete
---

# Phase 01 Plan 02: PAL Refusal and NTSC Compatibility Summary

**Public PAL refusal controls and a live NTSC load-preservation test, with API 7 and API 8 NTSC regressions passing.**

## Performance

- **Duration:** 28 minutes
- **Started:** 2026-11-11T18:56:23Z
- **Completed:** 2026-11-11T19:24:37Z
- **Tasks:** 2
- **Files modified:** 4 (three source/consumer files and the RED evidence record)

## Accomplishments

- Added public PAL controls for unknown/cross-profile configuration IDs, undersized video/audio spans, snapshot discovery and operations, and NTSC battery-media copy/import requests. They assert refusal, canaries, progress, and next output against a control.
- Fixed PAL media import returning `LF_INVALID_ARGUMENT` after guest progress instead of `LF_UNSUPPORTED`; the profile refusal now precedes progress-state checks.
- Added an API 8 NTSC subject/control pair that attempts and rejects a PAL replacement load, then matches four subsequent frames.
- Kept the API 7/default-off and API 8 NTSC snapshot contracts intact. The PAL success marker appears only after every control and cleanup step succeeds.

## Task Commits

1. **Task 01-02-01 RED and controls:** `83b8f78` — added PAL refusal controls and failing evidence.
2. **Task 01-02-01 GREEN:** `8d94f6c` — refused PAL battery-media imports before progress-state handling.
3. **Task 01-02-02:** `3ce7352` — added failed PAL replacement-load control against live NTSC continuation.

## TDD Evidence

- Task 01-02-01 RED: `muhtari_api8_pal_profile` returned `LF_INVALID_ARGUMENT` for progressed PAL import instead of expected `LF_UNSUPPORTED`. `01-02-01-red-evidence.json` records the result; `gsd_run check tdd-red-evidence` returned `RED_EVIDENCE_OK`.
- After the refusal-order fix, the focused profile route passed 3/3.
- Task 01-02-02 needed no production change or manufactured RED: the resolver already rejected PAL configuration before replacing NTSC state; this task added a public continuation comparison.

## Checks

- `./scripts/check-muhtari-api8.sh --focus profile` — passed 3/3 (PAL refusal consumer, NTSC profile, package modes).
- `./scripts/check.sh` — passed 40/40 CTests and 51/51 required-result rows. API 7/default-off checks passed; `instrumentation_scope` took 5.40 seconds under its 15-second limit; `installed_macos_host` and `process_tree_cleanup` passed.
- `./scripts/check-muhtari-api8.sh --focus snapshot` — passed 1/1 (`muhtari_api8_snapshot_contract`).
- `gsd_run check tdd-red-evidence` — `RED_EVIDENCE_OK`.
- `git diff --check` — passed before the final task commit.

## Files Created/Modified

- `tests/installed-consumer/muhtari_pal.c` — PAL refusal/canary/progress controls and NTSC failed-load comparison.
- `src/muhtari_adapter.c` — early PAL media-import refusal.
- `CMakeLists.txt` — requires the final PAL success marker after assertions and cleanup.
- `01-02-01-red-evidence.json` — validated RED evidence.

## Decisions Made

PAL remains without snapshot or NTSC battery-media capability. Public status, guarded buffers, and later subject/control output prove refusals preserve caller memory and guest time. API 7 and API 8 NTSC checks remain on established commands.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Refused PAL media imports before checking guest progress**

- **Found during:** Task 01-02-01 RED run.
- **Issue:** A PAL import after progress returned `LF_INVALID_ARGUMENT`, obscuring the unsupported-profile refusal.
- **Fix:** Return `LF_UNSUPPORTED` for PAL before progressed-session media rules.
- **Files modified:** `src/muhtari_adapter.c`.
- **Verification:** Focused profile route passed 3/3.
- **Committed in:** `8d94f6c`.

**2. [Rule 1 - Bug] Compared post-oracle frames against an arbitrary-length control**

- **Found during:** Task 01-02-01 consumer implementation.
- **Issue:** The literal oracle covers a fixed fixture window, but the refusal sequence continues beyond it.
- **Fix:** Keep literal checks within that window; compare later subject/control continuation directly.
- **Files modified:** `tests/installed-consumer/muhtari_pal.c`.
- **Verification:** Focused profile route passed 3/3.
- **Committed in:** `83b8f78`.

**Total deviations:** 2 auto-fixed (both Rule 1 correctness fixes).
**Impact on plan:** Both corrections strengthen refusal and continuation evidence without public API/ABI changes or added scope.

## Issues Encountered

The focused RED result exposed the PAL media-import refusal-order bug described above. The full API 7 check passed; `instrumentation_scope` completed in 5.40 seconds. No unresolved test failures remain.

## User Setup Required

None.

## Next Phase Readiness

Plan 01-02 is complete. Plan 01-03 remains to finish Phase 1 source/installed evidence and canonical route work. Linux and hosted qualification are not claimed. No user action is needed; continue with Plan 01-03.

## Self-Check: PASSED

- Summary and RED evidence files exist.
- Task commits `83b8f78`, `8d94f6c`, and `3ce7352` are ancestors of plan head `3ce7352`.
- Listed checks passed against the completed plan changes.

*Phase: 01-pal-public-consumer-proof*
*Completed: 2026-11-11*

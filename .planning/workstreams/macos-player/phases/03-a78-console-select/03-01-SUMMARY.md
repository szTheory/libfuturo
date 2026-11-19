---
phase: 03-a78-console-select
plan: "01"
subsystem: testing
tags: [A78, Muhtari, API-7, generated-fixture, direct-core, oracle]
requires: []
provides:
  - Exact pinned-core Select guest observations and negative-control evidence
affects: [VERIFY-02, "Phase 3 plans 02-04"]
commits: 2
plan_head_before: f64bcf1c428c70e5f2f041a4089dca8577f96c0d
plan_head_after: fc05d4db2808091221b9c7c4980e30e62099dd8b
actuals:
  tokens: 9908
  tasks: 2
  commits: 2
tech-stack:
  added: []
  patterns:
    - Direct Muhtari API 7 probe with generated A78 guest and independent full-frame oracle
key-files:
  created:
    - cmake/CheckMuhtariSelectProbe.cmake
    - tests/installed-consumer/muhtari_select_fixture.h
    - tests/installed-consumer/muhtari_select_oracle.h
    - tests/installed-consumer/muhtari_select_probe.c
    - .planning/workstreams/macos-player/phases/03-a78-console-select/03-SELECT-GATE.md
  modified:
    - CMakeLists.txt
    - .planning/workstreams/macos-player/ROADMAP.md
    - .planning/workstreams/macos-player/STATE.md
key-decisions:
  - Keep later Phase 3 work blocked because the third successful steady frame returned 800 samples against the required 801.
patterns-established:
  - Calibrate deliberate input mistakes through ordinary full-frame oracle mismatches with interval and pixel diagnostics.
requirements-completed: []
duration: "23m17s"
completed: 2026-11-19
status: halted
---

# Phase 03 Plan 01: Pinned A78 Select Timing Gate Summary

**The generated guest observed released/asserted/released on the pinned API 7 core, but the third successful steady advance returned 800 samples against the required 801, so the gate remains failed.**

## Performance

- **Duration:** 23m 17s
- **Started:** 2026-11-19T18:47:12Z
- **Completed:** 2026-11-19T19:10:29Z
- **Tasks:** 2 (result recorded; gate halted)
- **Files changed:** 9 plan/workstream artifacts including this summary

## Accomplishments

- Added a project-authored 16 KiB A78 fixture, direct Muhtari API 7 probe, independent 320 × 242 oracle, and focused CMake target. The probe links directly to `muhtari::muhtari`; it is excluded from the default build and CTest.
- Configured successfully with CMake 4.4.3, Apple clang, macOS arm64 SDK, Muhtari v0.10.0/API 7, and exact source `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`.
- Recorded the 54-sample partial frame as discarded. The steady guest-visible pin sequence was high/low/high with markers `0x35/0x62/0x35`; sample counts were `801/801/800`.
- Both controls exited 1 with ordinary mismatches at the intended intervals: assertion expected `0x62` but observed `0x35`; release expected `0x35` but observed `0x62`.
- Wrote the exact source, build configuration, observations, diagnostics, and failed gate decision to [03-SELECT-GATE.md](03-SELECT-GATE.md). The required successful gate marker is absent.

## Task Commits

1. **Task 1: Prove the generated guest sees one Select interval on the pinned core** — `ccfba66` (`test`)
2. **Task 2: Record the exact-source gate and unlock later plans only on a pass** — `fc05d4d` (`docs`)

## Files Created/Modified

- `CMakeLists.txt` — API 7-only direct-core executable and focused check target.
- `cmake/CheckMuhtariSelectProbe.cmake` — exact source/build checks and strict positive/negative child validation.
- `tests/installed-consumer/muhtari_select_fixture.h` — generated A78 guest that samples SWCHB D1 and writes literal markers.
- `tests/installed-consumer/muhtari_select_oracle.h` — independent literal whole-frame cases and interval/pixel mismatch diagnostics.
- `tests/installed-consumer/muhtari_select_probe.c` — direct-core input, advance, sample-count, and oracle driver.
- [03-SELECT-GATE.md](03-SELECT-GATE.md) — observed gate receipt.

## Verification

- **Configure:** passed with the plan’s exact command and requested arm64 SDK/API 7 options.
- **Focused build/probe target:** failed by design at the required positive gate. Core calls and all three full-frame comparisons succeeded, but the final frame returned 800 instead of the required 801 samples. Both negative controls ran and met their ordinary mismatch expectations.
- **Scope:** generated-fixture evidence for the exact pinned source only. No named game, physical hardware, public consumer, adapter, native menu, or guide behavior was qualified or changed.

## Decisions Made

- Kept the plan’s 801-sample condition unchanged. The pinned embedding documentation permits 800 or 801 samples on a full frame, but this plan explicitly requires 801 for each of its three measured intervals.
- Kept public Select, adapter support, consumer changes, host UI, and user documentation out of this plan after the gate failed.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Run both negative controls after a positive gate failure**
- **Found during:** Task 1
- **Issue:** The first wrapper version stopped after the positive child returned a sample-count error, so it did not run the requested negative controls.
- **Fix:** Run all three children and collect their output before validating the positive gate; retain distinct ordinary mismatch diagnostics and harness failure status.
- **Files modified:** `cmake/CheckMuhtariSelectProbe.cmake`, `tests/installed-consumer/muhtari_select_probe.c`
- **Verification:** The final focused target output contains exit 1 assertion and release diagnostics, then fails on the positive child’s 800-sample release frame.
- **Committed in:** `ccfba66`

---

**Total deviations:** 1 auto-fixed (Rule 1)
**Impact on plan:** The correction completed the requested control evidence. It did not relax the positive acceptance gate or begin later phase work.

## Issues Encountered

- The third successful steady advance produced 800 audio samples. The frame’s guest pin and every indexed pixel matched the released expectation, but this did not satisfy the plan’s explicit 801-sample requirement. The direct-core gate therefore remains failed.
- The generic `.git/gsd-plan-head-before-03-01` file contained a stale base from before this workstream’s plan commit. The plan-local count was measured from this plan’s actual pre-task HEAD, `f64bcf1c`, to `fc05d4d` (2 commits); the shared ledger was left untouched.
- `roadmap.update-plan-progress` treated the halted summary as a completed plan and reported 1/4. The state progress handler also skipped because this STATE.md body has no `Progress:` line. I corrected only the selected macos-player roadmap and state back to 0/4 blocked; no other workstream or global state was changed.

## Known Stubs

None. The generated guest and comparator are wired into the focused target and were executed.

## Next Phase Readiness

Plan 02 depends on this plan and remains blocked. The maintainer/planner must reconcile the strict 801-sample acceptance condition with the measured 800/801 full-frame cadence, then revise and rerun the direct-core gate before any public or host Select implementation proceeds. VERIFY-02 remains incomplete.

---
*Phase: 03-a78-console-select*
*Completed: 2026-11-19 (halted at the direct-core gate)*

## Self-Check: PASSED

All plan artifacts and both task commits exist. The receipt contains the measured 54 partial samples, `801/801/800` steady counts, and both expected interval-specific ordinary mismatch diagnostics; the exact successful gate marker is absent because the release interval did not meet the required sample count.

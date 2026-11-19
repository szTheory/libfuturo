---
phase: 03-a78-console-select
plan: "01"
subsystem: testing
tags: [A78, Muhtari, API-7, generated-fixture, direct-core, oracle]
requires: []
provides:
  - Exact pinned-core Select guest observations and negative-control evidence
affects: [VERIFY-02, "Phase 3 plans 02-04"]
commits: 3
plan_head_before: f64bcf1c428c70e5f2f041a4089dca8577f96c0d
actuals:
  tasks: 2
  commits: 3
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
    - .planning/workstreams/macos-player/phases/03-a78-console-select/03-01-PLAN.md
    - .planning/workstreams/macos-player/phases/03-a78-console-select/03-RESEARCH.md
    - .planning/workstreams/macos-player/phases/03-a78-console-select/03-VALIDATION.md
key-decisions:
  - Accept 800 or 801 samples for a successful full frame because the exact pinned core documents and implements fractional sample carry; keep full image matching and both controls as hard gates.
patterns-established:
  - Calibrate deliberate input mistakes through ordinary full-frame oracle mismatches with interval and pixel diagnostics.
requirements-completed: []
coverage:
  - id: generated-select-pulse
    description: The pinned API 7 core delivered a released/asserted/released Select observation through the generated guest.
    requirement: VERIFY-02
    verification:
      - kind: automated
        ref: "cmake --build build/macos-player-sdk --target check_muhtari_select_probe --parallel 2"
        status: passed
    human_judgment: false
duration: "Initial execution 23m17s; focused cadence rerun 0.6s"
completed: 2026-11-19
status: complete
---

# Phase 03 Plan 01: Pinned A78 Select Timing Gate Summary

**The exact pinned API 7 core and generated guest passed the Select pulse gate after aligning the sample-count check with the core’s documented 800/801 full-frame cadence.**

## Accomplishments

- Added a project-authored 16 KiB A78 fixture, direct Muhtari API 7 probe, independent 320 × 242 image oracle and focused CMake target. The probe links directly to `muhtari::muhtari`, is excluded from the default build and has no recurring CTest registration.
- Verified Muhtari v0.10.0/API 7 at exact source `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`, using CMake 4.4.3, Apple clang and the macOS arm64 SDK.
- Discarded the successful 54-sample partial frame. The three successful full frames matched independent markers `0x35/0x62/0x35`, showing the guest-visible sequence high/low/high. Their audio counts were `801/801/800`.
- Confirmed both controls exit 1 with ordinary full-frame mismatches at the intended intervals: assertion expected `0x62` but observed `0x35`; release expected `0x35` but observed `0x62`.
- Preserved the first harness run as history. The initial 801-only rule rejected a documented valid 800-sample frame; the revised 800-or-801 rule was independently checked and the focused target then passed.
- Recorded source rationale, initial measurements, focused rerun and exact pass marker in [03-SELECT-GATE.md](03-SELECT-GATE.md).

## Verification

- **Configure:** passed with the plan’s arm64/API 7 SDK command.
- **Focused gate:** passed. All three positive child advances returned success, full images matched, each steady count was 800 or 801, and both negative controls produced their expected interval-specific mismatches.
- **Plan validation:** the revised plan structure and its command failure conditions passed local GSD validation before the rerun.
- **Scope:** generated-fixture evidence for the exact pinned source. It does not qualify a named game or physical hardware. Public consumer, adapter and native menu behavior are covered by the remaining plans.

## Acceptance correction

The original harness treated 801 samples as the only acceptable full-frame result. The pinned embedding guide documents 800 or 801, and the frame implementation carries the fractional remainder into the next count. The correction changes only the measurement criterion: each frame still needs successful core status, a complete oracle match and a count in the documented range. The original high/low/high result and negative controls were not altered.

## Next Plan Readiness

The exact-source generated-fixture gate passes and Plan 02 is now runnable. Public Select remains unimplemented until the source and relocated installed-consumer checks pass.

---
*Phase: 03-a78-console-select*
*Completed: 2026-11-19*

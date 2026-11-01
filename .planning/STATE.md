---
gsd_state_version: "1.0"
current_phase: 03
current_phase_name: Game Progress Across Process Restart
status: executing
stopped_at: Phase 3 planning complete
last_updated: "2026-11-01T11:48:41Z"
last_activity: 2026-11-01
last_activity_desc: Phase 3 planned; three sequential plans ready to execute
state_head: 28f216ec84c1bd74bd21d763abd6d31ca5ff6f02
progress:
  total_phases: 4
  completed_phases: 2
  total_plans: 11
  completed_plans: 8
  percent: 50
---

# Project State

## Project Reference

See: .planning/PROJECT.md (updated 2026-11-01)

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** Phase 3 — Game Progress Across Process Restart

## Current Position

Phase: 03 (Game Progress Across Process Restart) — READY TO EXECUTE
Plan: 3 plans ready; execution not started
Status: Ready to execute
Last activity: 2026-11-01 — Phase 3 planning complete; three sequential plans are ready to execute

Progress: [█████░░░░░] 50%

## Performance Metrics

**Velocity:**
- Total plans completed: 8
- Average duration: 13.3 minutes
- Total execution time: 106 minutes

**By Phase:**

| Phase | Plans | Total | Avg/Plan |
|-------|-------|-------|----------|
| 1. Executable Synthetic Session | 5 | 63 min | 12.6 min |
| 2. Real-Core Session and Defined Failures | 3 | 43 min | 14.3 min |
| 3–4 | Not started | - | - |

**Recent Trend:**
- Last 5 plans: 01-04 (10 min), 01-05 (27 min), 02-01 (12 min), 02-02 (15 min), 02-03 (16 min)
- Trend: Five observations; too little data for a reliable trend

**Per-Plan Metrics:**

| Plan | Duration | Tasks | Files |
|------|----------|-------|-------|
| Phase 01 P01 | 8 min | 2 tasks | 9 files |
| Phase 01 P02 | 7 min | 2 tasks | 5 files |
| Phase 01 P03 | 11 min | 2 tasks | 6 files |
| Phase 01 P04 | 10 min | 2 tasks | 7 files |
| Phase 01 P05 | 27 min | 2 tasks | 7 files |
| Phase 02 P01 | 12min | 2 tasks | 8 files |
| Phase 02 P02 | 15min | 2 tasks | 4 files |
| Phase 02 P03 | 16min | 2 tasks | 13 files |

## Accumulated Context

### Decisions

Accepted product decisions are in [PROJECT.md](PROJECT.md#key-decisions); working defaults are in [WORKFLOW.md](WORKFLOW.md).

- The maintainer approved all 25 v1 requirements and the four-phase mvp vertical-slice roadmap; 12 requirements are verified and 13 remain pending, including CORE-03's broad parser-input space.
- The initial outcome is a native headless public consumer with a real nesturbator adapter and game-written saves across fresh processes. Phase 1's synthetic path and Phase 2's selected-profile real session are complete; save/restart remains mandatory.
- Trusted in-process source/static cores are accepted; plugins, isolation, browser/player GUI work and muhtari comparison are deferred. Snapshot restore remains unsupported unless rejection safety is established.
- Specification and automated checks co-evolve from Phase 1. Phase 4 owns complete installed-consumer/conformance/automation acceptance; this does not defer early testing.
- [Phase 01]: Keep the C API experimental, opaque-owned, synchronous, and serialized per instance.
- [Phase 01]: Define synthetic-v1 with integer steps, Gray8 video, native signed-16 mono audio, and in-memory media.
- [Phase 01]: Use the exact public nesturbator commit 2338608ab184f040620a30d17756f5e06a42d4e3 through the embedded static target.
- [Phase 01]: The approved create/destroy probe established the exact pin prerequisite; Phase 2 later completed the real session and named failure cases, while durable-save acceptance remains Phase 3 work.
- [Phase 01]: Track source API, binary ABI, behavior, persistent-media, and snapshot compatibility as separate claims.
- [Phase 01]: Kept `src/synthetic.c` unchanged after the Phase 1 lifecycle/boundary checks; Phase 2 later corrected malformed-load status classification and added regression coverage.
- [Phase 01]: Calibrate the independent session oracle with the same literal comparison, requiring a successful normal run and exact wrong-video mismatch.
- [Phase 01]: Use standard macos-15 arm64 hosted execution and log the actual provider image and toolchain versions on each run.
- [Phase 01]: Pin official actions/checkout v7.0.1 to full SHA 3d3c42e5aac5ba805825da76410c181273ba90b1 and disable credential persistence.
- [Phase 01]: Keep GitHub Actions manual-only and activation-gated. The one approved public macOS arm64 run succeeded and its allowance is spent; a later dispatch requires separate authorization.
- [Phase 01]: Publish only the approved 20-file source-only tree under Apache-2.0 without importing the planning/history-bearing repository; the initial public commit is `c11145bb5b4197c5a65ef8cc570f1eededdd7ea4`.
- [Phase 01]: Do not configure cache or artifact upload without measured timing value or an identified retention need.
- [Phase 02]: Keep the pinned Nesturbator adapter thin and report frame progress, source-reported ticks, and software A/V as separate measured values.
- [Phase 02]: Named refused-load and frame/JAM cases preserve the prior usable session; broader CORE-03 parser-input coverage remains pending.
- [Phase 02]: Classify missing or malformed synthetic load spans as invalid arguments; a well-formed request can still be unsupported.
- [Phase 02]: `./scripts/check.sh` is the canonical local/CI command and requires the nine scoped checks, including calibrated negative controls.
- [Phase 02]: Evidence is limited to the selected local macOS arm64 profile; no hosted Phase 2, hardware, persistence, installed-consumer, or other-target claim is made.

### Pending Todos

None yet.

### Blockers/Concerns

- **Phase 2 — CORE-03 parser coverage:** The named malformed/truncated/unsupported, size, and allocator cases pass with same-history checks. The broader unclassified parser-input space remains unverified, so CORE-03 stays pending. No later phase currently claims this gap; assign bounded follow-up verification or explicitly revise the requirement before milestone close. See [verification](phases/02-real-core-session-and-defined-failures/02-VERIFICATION.md).
- **Phases 3–4 — persistence and installation:** A save-capable generated fixture, fresh-process save restoration, host-write failure preservation, and relocated installed-consumer behavior remain untested.
- **Profile limits:** Phase 2 evidence is local macOS 26.6.2 arm64 only. Phase 2 hosted CI, hardware, and other targets were not run; the one approved hosted dispatch from Phase 1 remains spent.
- **Preserved authority limits:** No sibling changes or upstream CI/campaign/hardware runs are authorized. Existing nesturbator/muhtari stops remain intact; public consumer builds must not invoke them indirectly.
- **One-time publication/CI authority:** `szTheory/libfuturo` is public from the approved 20-file source-only tree under Apache-2.0. Run 41255584562 was the single approved hosted dispatch and succeeded. Its allowance is spent; no further hosted dispatch or retry is authorized by that approval.

## Deferred Items

Initial product deferrals live in [REQUIREMENTS.md](REQUIREMENTS.md#v2-requirements) and [PRODUCT-ROADMAP.md](PRODUCT-ROADMAP.md); none is silently promoted here.

| Category | Item | Status | Deferred At | Milestone |
|----------|------|--------|-------------|-----------|
| Milestone close | No milestone has closed | Not applicable | - | - |

## Session Continuity

Last session: 2026-11-01T11:48:41Z
Stopped at: Phase 3 plans verified and recorded
Resume file: .planning/phases/03-game-progress-across-process-restart/03-01-PLAN.md
Next useful action: Maintainer: run `$gsd-execute-phase 3` to execute the three verified save/restart plans. Before milestone close, separately assign bounded follow-up verification for open CORE-03; no hosted CI or upstream operation is authorized.

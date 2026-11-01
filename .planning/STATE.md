---
gsd_state_version: "1.0"
current_phase: 2
current_phase_name: Real-Core Session and Defined Failures
status: planning
stopped_at: Phase 01 complete, ready to plan Phase 2
last_updated: "2026-11-01T00:48:10.462Z"
last_activity: 2026-10-31
last_activity_desc: Phase 1 learnings and handoff rules recorded; Phase 2 MVP goal needs story-format update before planning
state_head: 6450f66e7c2afcb9af7cac526439b34099f5cc07
progress:
  total_phases: 4
  completed_phases: 1
  total_plans: 5
  completed_plans: 5
  percent: 25
---

# Project State

## Project Reference

See: .planning/PROJECT.md (updated 2026-10-31)

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** Phase 2 — Real-Core Session and Defined Failures

## Current Position

Phase: 2 — Real-Core Session and Defined Failures
Plan: Not started
Status: Ready to plan
Last activity: 2026-10-31 — Phase 1 learnings and handoff rules recorded

Progress: [███░░░░░░░] 25%

## Performance Metrics

**Velocity:**
- Total plans completed: 5
- Average duration: 12.6 minutes
- Total execution time: 63 minutes

**By Phase:**

| Phase | Plans | Total | Avg/Plan |
|-------|-------|-------|----------|
| 1. Executable Synthetic Session | 5 | 63 min | 12.6 min |
| 2–4 | Not started | - | - |

**Recent Trend:**
- Last 5 plans: 01-01 (8 min), 01-02 (7 min), 01-03 (11 min), 01-04 (10 min), 01-05 (27 min)
- Trend: Five observations; too little data for a reliable trend

**Per-Plan Metrics:**

| Plan | Duration | Tasks | Files |
|------|----------|-------|-------|
| Phase 01 P01 | 8 min | 2 tasks | 9 files |
| Phase 01 P02 | 7 min | 2 tasks | 5 files |
| Phase 01 P03 | 11 min | 2 tasks | 6 files |
| Phase 01 P04 | 10 min | 2 tasks | 7 files |
| Phase 01 P05 | 27 min | 2 tasks | 7 files |

## Accumulated Context

### Decisions

Accepted product decisions are in [PROJECT.md](PROJECT.md#key-decisions); working defaults are in [WORKFLOW.md](WORKFLOW.md).

- The maintainer approved all 25 v1 requirements and the four-phase mvp vertical-slice roadmap; all nine Phase 1 requirements are complete and the remaining 16 are pending.
- The initial outcome is a native headless public consumer with a real nesturbator adapter and game-written saves across fresh processes. Synthetic success is insufficient; start the real adapter probe during Phase 1.
- Trusted in-process source/static cores are accepted; plugins, isolation, browser/player GUI work and muhtari comparison are deferred. Snapshot restore remains unsupported unless rejection safety is established.
- Specification and automated checks co-evolve from Phase 1. Phase 4 owns complete installed-consumer/conformance/automation acceptance; this does not defer early testing.
- [Phase 01]: Keep the C API experimental, opaque-owned, synchronous, and serialized per instance.
- [Phase 01]: Define synthetic-v1 with integer steps, Gray8 video, native signed-16 mono audio, and in-memory media.
- [Phase 01]: Use the exact public nesturbator commit 2338608ab184f040620a30d17756f5e06a42d4e3 through the embedded static target.
- [Phase 01]: Keep the Phase 1 real-core probe to create/destroy; frame, A/V, and durable-save acceptance remain later work.
- [Phase 01]: Track source API, binary ABI, behavior, persistent-media, and snapshot compatibility as separate claims.
- [Phase 01]: Keep src/synthetic.c unchanged because public lifecycle and boundary cases passed against the existing implementation.
- [Phase 01]: Calibrate the independent session oracle with the same literal comparison, requiring a successful normal run and exact wrong-video mismatch.
- [Phase 01]: Use standard macos-15 arm64 hosted execution and log the actual provider image and toolchain versions on each run.
- [Phase 01]: Pin official actions/checkout v7.0.1 to full SHA 3d3c42e5aac5ba805825da76410c181273ba90b1 and disable credential persistence.
- [Phase 01]: Keep GitHub Actions manual-only and activation-gated. The one approved public macOS arm64 run succeeded and its allowance is spent; a later dispatch requires separate authorization.
- [Phase 01]: Publish only the approved 20-file source-only tree under Apache-2.0 without importing the planning/history-bearing repository; the initial public commit is `c11145bb5b4197c5a65ef8cc570f1eededdd7ea4`.
- [Phase 01]: Do not configure cache or artifact upload without measured timing value or an identified retention need.

### Pending Todos

None yet.

### Blockers/Concerns

- **Remaining real-core evidence:** Public nesturbator commit `2338608ab184f040620a30d17756f5e06a42d4e3` built as a static library and passed the create/destroy probe on macOS 26.6.2 arm64. Cartridge/frame behavior, the generated save fixture, host-write preservation, and relocated installation remain untested; the full real-core gate is pending. See [roadmap evidence limits](ROADMAP.md#coverage-and-evidence-limits).
- **Preserved authority limits:** No sibling changes or upstream CI/campaign/hardware runs are authorized. Existing nesturbator/muhtari stops remain intact; public consumer builds must not invoke them indirectly.
- **One-time publication/CI authority:** `szTheory/libfuturo` is public from the approved 20-file source-only tree under Apache-2.0. Run 41255584562 was the single approved hosted dispatch and succeeded. No further hosted dispatch, retry, repository change, or sibling/upstream operation is authorized by that approval.

## Deferred Items

Initial product deferrals live in [REQUIREMENTS.md](REQUIREMENTS.md#v2-requirements) and [PRODUCT-ROADMAP.md](PRODUCT-ROADMAP.md); none is silently promoted here.

| Category | Item | Status | Deferred At | Milestone |
|----------|------|--------|-------------|-----------|
| Milestone close | No milestone has closed | Not applicable | - | - |

## Session Continuity

Last session: 2026-11-01T00:48:10Z
Stopped at: Phase 01 complete, ready to plan Phase 2
Resume file: None
Next useful action: Maintainer: run `$gsd-mvp-phase 2` to set a valid user-story goal and begin Phase 2 planning. The current Phase 2 goal fails the MVP story-format check. Phase 2 has not started; Phase 1's hosted-run approval is spent, and no additional CI dispatch or upstream operation is authorized.

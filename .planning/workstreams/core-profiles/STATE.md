---
gsd_state_version: "1.0"
milestone: v1.0
milestone_name: Muhtari PAL Profile Qualification
current_phase: 1
current_phase_name: PAL Public Consumer Proof
current_plan: 3
status: executing
stopped_at: Completed 01-02-PLAN.md
last_updated: "2026-11-11T19:28:33.173Z"
last_activity: 2026-11-11
last_activity_desc: Plan 01-02 completed PAL refusal and NTSC load-preservation controls; Plan 01-03 remains pending.
state_head: 3ce7352178bf5ca3a72beaa1ce5fbd89b556c12f
progress:
  total_phases: 2
  completed_phases: 0
  total_plans: 3
  completed_plans: 2
  percent: 0
---

# Project State

## Project Reference

See: [PROJECT.md](../../PROJECT.md), [WORKFLOW.md](../../WORKFLOW.md), and [milestone context](MILESTONE-CONTEXT.md).

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** Phase 1 — PAL Public Consumer Proof in `core-profiles` v1.0.

## Current Position

Phase: 1 of 2 (PAL Public Consumer Proof)
Current Plan: 3
Total Plans in Phase: 3
Status: Ready to execute
Last activity: 2026-11-11 — Plan 01-02 completed PAL refusal and NTSC load-preservation controls; Plan 01-03 remains pending.

Progress: [░░░░░░░░░░] 0%

## Performance Metrics

- Total plans completed: 2
- Average duration / total execution time: 37 minutes / 74 minutes.

| Phase | Plans Complete | Status |
|-------|----------------|--------|
| 1. PAL Public Consumer Proof | 2/3 | In Progress |
| 2. Canonical Native Qualification | 0/TBD | Not started; Linux/hosted gate pending |
**Per-Plan Metrics:**

| Plan | Duration | Tasks | Files |
|------|----------|-------|-------|
| Phase 01 P01 | 46 | 2 tasks | 8 files |
| Phase 01 P02 | 28 | 2 tasks | 4 files |

## Accumulated Context

### Decisions

- Use released Muhtari v0.12.0 at `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a` for one separately named API 8 PAL joystick profile through existing public fields; no public API/ABI expansion or sibling-repository operations.
- Phase 1 owns the complete macOS arm64 source and relocated installed-consumer proof, generated project-owned A78 fixture, independent video/audio/timing oracle, refusal controls and API 7/default-off plus API 8 NTSC/snapshot regressions.
- PAL snapshots and battery-save/recovery remain unsupported. Keep the existing NTSC selectors, defaults, pins and accepted snapshot scope unchanged. No browser, hardware-calibration, retail-game or cross-build state claims.
- Phase 2 reuses those same consumers and evidence in the existing unfiltered `./scripts/check-muhtari-api8.sh`, manifest/validator and Linux workflow; no new dependency, duplicate job or scenario retry. The guide states actual target qualification.
- [Phase 01]: Carry the selected Muhtari profile identity internally and retain the legacy NTSC creation helper for API 7 callers.
- [Phase 01]: Keep PAL snapshot support unsupported and assert repeated output only across fresh sessions.
- [Phase 01]: Keep PAL snapshot and NTSC battery-media operations explicitly unsupported before guest progress; verify a rejected PAL load preserves live NTSC continuation.

### Pending Todos

None outside the selected roadmap.

### Blockers/Concerns

- Plans 01-01 and 01-02 establish PAL API 8 routing/oracle and refusal/NTSC-preservation evidence. Phase 1 is not complete until Plan 01-03 finishes the remaining source/installed evidence and canonical route work.
- Phase 2 native Linux/x86_64 and hosted qualification require the exact final source/ref/workflow mapping, which is currently absent. The maintainer establishes the intended remote branch/PR mapping; the agent then validates the exact binding and runs the existing canonical route. The unrelated browser-host PR and ARM-host emulation cannot close CI-01. Do not repeat unchanged remote discovery.
- Keep CI-01 and milestone acceptance pending until the selected native/hosted evidence passes. Other workstreams' existing gates and accepted scope remain unchanged.

## Deferred Items

Browser PAL playback, PAL snapshots/save recovery, additional profiles/targets and broader gameplay evidence remain outside this milestone. No software release or tag is selected.

## Session Continuity

Last session: 2026-11-11T19:28:33.143Z
Stopped at: Completed 01-02-PLAN.md
Resume file: phases/01-pal-public-consumer-proof/01-03-PLAN.md

Next actor: Orchestrator dispatches Plan 01-03; no user action is needed for local Phase 1 work.
Next command: `$gsd-execute-phase --ws core-profiles` — continue the final Phase 1 plan without starting Phase 2.
Context durability: Plan 01-01 implementation, RED evidence, summary and workstream records were committed in `0e00dd6`. Plan 01-02 implementation and RED evidence are committed in `83b8f78`, `8d94f6c` and `3ce7352`; this plan's summary and updated workstream records are included in its metadata commit.

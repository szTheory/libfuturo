---
gsd_state_version: "1.0"
milestone: v1.0
milestone_name: Muhtari PAL Profile Qualification
status: planning
last_updated: "2026-11-11T17:54:14Z"
last_activity: 2026-11-11
progress:
  total_phases: 2
  completed_phases: 0
  total_plans: 3
  completed_plans: 0
  percent: 0
---

# Project State

## Project Reference

See: [PROJECT.md](../../PROJECT.md), [WORKFLOW.md](../../WORKFLOW.md), and [milestone context](MILESTONE-CONTEXT.md).

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** Phase 1 — PAL Public Consumer Proof in `core-profiles` v1.0.

## Current Position

Phase: 1 of 2 (PAL Public Consumer Proof)
Plan: 3 plans reviewed; execution not started
Status: Planned
Last activity: 2026-11-11 — Three executable plans passed independent goal-backward review; public input, PAL battery refusal, 960-sample first output, and all edge-probe dispositions are covered.

Progress: [░░░░░░░░░░] 0%

## Performance Metrics

- Total plans completed: 0
- Average duration / total execution time: Not measured; implementation has not started.

| Phase | Plans Complete | Status |
|-------|----------------|--------|
| 1. PAL Public Consumer Proof | 0/3 | Planned |
| 2. Canonical Native Qualification | 0/TBD | Not started; Linux/hosted gate pending |

## Accumulated Context

### Decisions

- Use released Muhtari v0.12.0 at `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a` for one separately named API 8 PAL joystick profile through existing public fields; no public API/ABI expansion or sibling-repository operations.
- Phase 1 owns the complete macOS arm64 source and relocated installed-consumer proof, generated project-owned A78 fixture, independent video/audio/timing oracle, refusal controls and API 7/default-off plus API 8 NTSC/snapshot regressions.
- PAL snapshots and battery-save/recovery remain unsupported. Keep the existing NTSC selectors, defaults, pins and accepted snapshot scope unchanged. No browser, hardware-calibration, retail-game or cross-build state claims.
- Phase 2 reuses those same consumers and evidence in the existing unfiltered `./scripts/check-muhtari-api8.sh`, manifest/validator and Linux workflow; no new dependency, duplicate job or scenario retry. The guide states actual target qualification.

### Pending Todos

None outside the selected roadmap.

### Blockers/Concerns

- Phase 1 and local Phase 2 work can proceed. No PAL implementation or test result is established yet.
- Phase 2 native Linux/x86_64 and hosted qualification require the exact final source/ref/workflow mapping, which is currently absent. The maintainer establishes the intended remote branch/PR mapping; the agent then validates the exact binding and runs the existing canonical route. The unrelated browser-host PR and ARM-host emulation cannot close CI-01. Do not repeat unchanged remote discovery.
- Keep CI-01 and milestone acceptance pending until the selected native/hosted evidence passes. Other workstreams' existing gates and accepted scope remain unchanged.

## Deferred Items

Browser PAL playback, PAL snapshots/save recovery, additional profiles/targets and broader gameplay evidence remain outside this milestone. No software release or tag is selected.

## Session Continuity

Last session: 2026-11-11
Stopped at: Phase 1 plans are reviewed and ready to execute.
Resume file: phases/01-pal-public-consumer-proof/01-01-PLAN.md
Next actor: Agent continues Phase 1 implementation and automated verification; no user action is needed for local progress. The maintainer acts only if the exact-source remote mapping is needed to close Phase 2 native Linux/hosted qualification.
Next command: `$gsd-autonomous --ws core-profiles --auto` — execute the reviewed PAL profile plans and continue to Phase 2 while retaining its exact-source gate.
Context durability: Milestone and phase decisions, research, patterns, validation map, API coverage matrix, three plans, checker findings and state are saved under `.planning/workstreams/core-profiles`; commit the reviewed plans before execution.

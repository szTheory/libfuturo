---
gsd_state_version: "1.0"
milestone: v2.2
milestone_name: Firefox Browser Host Qualification
status: planning
last_updated: "2026-11-12"
last_activity: 2026-11-12
progress:
  total_phases: 2
  completed_phases: 0
  total_plans: 0
  completed_plans: 0
  percent: 0
---

# Project State

## Project Reference

See the shared [project](../../PROJECT.md), [product direction](../../PRODUCT-ROADMAP.md), selected [v2.2 context](milestones/v2.2-MILESTONE-CONTEXT.md), [requirements](REQUIREMENTS.md), and [roadmap](ROADMAP.md).

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** v2.2 Firefox Browser Host Qualification; Phase 8 consumer and scenario parity is ready to plan. All five requirements map once across Phases 8–9.

## Current Position

Phase: 8 (first of 2 in v2.2) — Firefox Consumer and Scenario Parity
Plan: Not started; plans TBD
Status: Ready to plan
Last activity: 2026-11-12 — v2.2 roadmap and complete requirement traceability created

Progress: [░░░░░░░░░░] 0%

## Performance Metrics

**Velocity:** No v2.2 plans completed; execution duration and trend not measured.

| Phase | Completed plans | Duration |
|-------|-----------------|----------|
| 8 | 0; total TBD | Not started |
| 9 | 0; total TBD | Not started |

## Accumulated Context

### Decisions

- Firefox adds one engine-only Linux/amd64 row using the same relocated Muhtari v0.12.0/API 8 NTSC/PAL consumer and all eight existing scenario outcomes; preserve the Chrome route and independent oracles.
- Phase 8 owns HOST-10/VERIFY-05; Phase 9 owns exact evidence, recurring CI and guidance (VERIFY-06/CI-02/DOC-04). No retries, skipped scenarios or smoke-as-support acceptance.
- Choose exact Firefox/driver/Node runtime/image identities during Phase 8 planning. Prefer Node built-ins and no runtime dependency; a test-only dependency requires concrete benefit.
- No Safari/mobile/hardware/broader portability, API/ABI/core/profile/save-schema expansion, release, tag or publication is selected. Preserve sibling-workstream gates.

### Pending Todos

None added; Phase 8 planning owns focused implementation research and executable acceptance design.

### Blockers/Concerns

- Hosted source/ref/workflow binding remains unavailable. Before dispatch, the orchestrator must establish a matching authorized remote ref containing the exact source and selected workflow; preserve pending status until evidence changes. No unchanged remote-discovery loop or hosted pass is authorized by a local result.
- Independent source implementation and permitted local checks can proceed now. Firefox qualification is unrun; exact version artifacts and attempt-one eight-scenario feasibility must be established before claiming support. Stop and record a limitation if BiDi cannot preserve the oracles without disproportionate machinery.
- Existing branch-protection enforcement and unrelated machine-state/core-profiles/Nesturbator gates remain unverified or blocked in their owning workstreams.

## Verified Baseline

v2.1 completed the relocated Muhtari v0.12.0/API 8 ordered NTSC/PAL consumer. Its exact source `d181005c536f2b466fed19e896f815be236242dc` / tree `15a76a34fb0413c0bfadad308c3f28de610fd885` passed all eight Chrome scenarios on attempt one and strict aggregation locally. This historical Chrome for Testing 157 Linux/amd64 evidence does not qualify Firefox, later source or hosted execution.

See the [v2.1 roadmap](milestones/v2.1-ROADMAP.md), [audit](milestones/v2.1-MILESTONE-AUDIT.md), [integration audit](v2.1-INTEGRATION.md), and [phase artifacts](milestones/v2.1-phases/). Ignored route evidence remains at `build/browser-package/phase07-d181005/final-evidence/`.

## Session Continuity

Last session: 2026-11-12
Stopped at: v2.2 roadmap and requirement mapping are committed; Phase 8 implementation has not started.
Resume file: None
**Next actor:** The orchestrator continues Phase 8 autonomously; the maintainer acts only if an exact source/ref/workflow mapping is needed for hosted CI.
**Next command:** `$gsd-autonomous --ws browser-host --auto` — discuss, plan, execute and verify the Firefox consumer route, then continue into evidence and CI work while preserving any external gate.
**Clear to clear context:** Yes. The phase mapping, decision context, historical Chrome evidence and pending hosted gate are committed in this workstream; unrelated pre-existing untracked files remain untouched.

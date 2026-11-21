---
gsd_state_version: "1.0"
milestone: v2.3
milestone_name: Mac Browser Player
status: planning
last_updated: "2026-11-21T02:56:56.740Z"
last_activity: 2026-11-20
progress:
  total_phases: 2
  completed_phases: 0
  total_plans: 0
  completed_plans: 0
  percent: 0
---

# Project State

## Project Reference

See the [project](../../PROJECT.md), [rolling product roadmap](../../PRODUCT-ROADMAP.md), [v2.3 context](milestones/v2.3-MILESTONE-CONTEXT.md), [research synthesis](research/v2.3-chrome-macos-player/SUMMARY.md), [requirements](REQUIREMENTS.md), and [roadmap](ROADMAP.md).

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** Prove Muhtari API 7 Web package feasibility through a relocated public consumer before building the local Mac browser player.

## Current Position

Phase: 10 (first of 2 in v2.3) — API 7 Web Package and Relocated Consumer
Plan: Not started
Status: Ready to plan
Last activity: 2026-11-20 — v2.3 scope and roadmap recorded

Progress: [░░░░░░░░░░] 0%

## Performance Metrics

**Velocity:** Zero v2.3 plans completed. Execution duration and trend are unmeasured.

| Phase | Completed plans | Duration |
|-------|-----------------|----------|
| 10 | 0/TBD | Not started |
| 11 | 0/TBD | Not started |

## Accumulated Context

### Decisions

- The portfolio review selected the Mac browser player first. A profile-aware Linux desktop player is the next candidate when its target and proof are actionable. See the [rolling product roadmap](../../PRODUCT-ROADMAP.md).
- The player uses exact Muhtari v0.10.0/API 7 `muhtari-ntsc-v1` and `muhtari-ntsc-joystick-default` for standard A78 two-button controls, Reset and Select. Selected files stay local and in session memory. The evidence covers one NTSC profile and generated A78 content.
- Phase 10 gates Phase 11 with the pinned Emscripten build, distinct API 7 package identity, installation relocation and public consumer execution. Phase 11 needs its own visible pinned Chrome for Testing run on native macOS arm64, plus the full separate API 8 Linux/amd64 Chrome regression.

### Pending Todos

None for this milestone beyond the roadmap.

### Blockers/Concerns

- API 7 Web feasibility is unproven. Diagnose the first failing stage and make an in-scope correction when supported. A materially disproportionate path requires a decision on scope. The API 8 one-button diagnostic demo would need its own scope decision.
- Hosted CI acceptance needs exact tested source, authorized ref, workflow and artifact identity. Treat absent binding as pending and continue the local route.
- Before the Phase 11 run, resolve and pin the Chrome for Testing mac-arm64 artifact, execution environment and checksum. Use a temporary browser profile and generated fixtures.

## Historical Browser Evidence

- v2.1 passed all eight API 8 NTSC/PAL scenarios in pinned Linux/amd64 Chrome at its recorded source. See the [v2.1 audit](milestones/v2.1-MILESTONE-AUDIT.md).
- v2.2 Phase 8 stopped at the trusted-input assertion on its single Firefox attempt. A harness ordering correction passed local checks, Firefox was not rerun, HOST-10/VERIFY-05 remain unqualified, and Phase 9 was not started. This history is independent of v2.3. See the [archived state](milestones/v2.2-STATE.md) and [Phase 8 summary](milestones/v2.2-phases/08-firefox-consumer-and-scenario-parity/08-01-SUMMARY.md).

## Session Continuity

Last session: 2026-11-20
Milestone setup: v2.3 scope and roadmap saved. Package and browser acceptance remain unrun.
Resume file: [v2.3 milestone context](milestones/v2.3-MILESTONE-CONTEXT.md)
**Next actor:** The orchestrator starts Phase 10. No maintainer action is needed to begin.
**Next command:** `$gsd-autonomous --ws browser-host` — discuss, plan and run Phase 10, then continue to Phase 11 when its package gate passes.
**Clear to clear context:** Yes. The selected scope, research, traceability, phase order and Firefox stop are preserved in the workstream files.

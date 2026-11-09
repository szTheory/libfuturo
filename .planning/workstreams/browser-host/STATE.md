---
gsd_state_version: "1.0"
milestone: v1.9
milestone_name: Browser Host Real-Core Proof
current_phase: 1
current_phase_name: Muhtari Emscripten Package and Consumer
status: Phase 1 discussion complete; planning and execution continuing.
stopped_at: Phase 1 context gathered; planning and execution continuing
last_updated: "2026-11-09T17:32:19.400Z"
last_activity: 2026-11-09
last_activity_desc: Phase 1 discussion and recommendation reconciliation complete.
state_head: 0c9b7190bbce967224f4bec50a02038e7914a905
progress:
  total_phases: 3
  completed_phases: 0
  total_plans: 0
  completed_plans: 0
  percent: 0
---

# Project State

## Project Reference

See: [shared PROJECT.md](../../PROJECT.md) and [product direction](../../PRODUCT-ROADMAP.md) (updated 2026-11-09).

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** v1.9 Browser Host Real-Core Proof — Phase 1: Muhtari Emscripten Package and Consumer.

## Current Position

Phase: 1 of 3 (Muhtari Emscripten Package and Consumer)
Plan: 0 of TBD in current phase
Status: Phase 1 discussion complete; planning and execution continuing.
Last activity: 2026-11-09 — Phase 1 discussion and recommendation reconciliation complete.

Progress: [░░░░░░░░░░] 0%

## Performance Metrics

**Velocity:**
- Total plans completed: 0 in this milestone
- Average duration: Not measured
- Total execution time: Not measured

**By Phase:**

| Phase | Plans | Total | Avg/Plan |
|-------|-------|-------|----------|
| 1 | 0/TBD | - | - |
| 2 | 0/TBD | - | - |
| 3 | 0/TBD | - | - |

**Recent Trend:** No implementation plans executed yet.

## Accumulated Context

### Decisions

- v1.9 uses released Muhtari v0.11.1/API 8, `muhtari-ntsc-v2`, the explicit battery-diagnostic configuration and its generated A78 fixture; exact identities are in [ROADMAP.md](ROADMAP.md#accepted-boundaries).
- Deliver three slices: distinct Muhtari-only installed Emscripten package/consumer; real Chromium host; canonical local check plus required Linux CI and documentation. This dedicated workstream resets numbering to Phase 1 and uses shared standard/sequential configuration.
- Start with the research-pinned Emscripten 7.0.0 image. Phase 1 establishes one exact Chromium build/launch route and prototypes Node built-in WebSocket/CDP first; a new test dependency needs concrete maintenance or flakiness evidence. No toolchain/browser library ships with LibFuturo.
- Battery media is session-only; no browser save/snapshot persistence, hardware audio, multi-browser, Safari, mobile, broad Wasm, stable ABI or software-release claim is selected.
- Preserve native defaults/API 7/default-off checks and separate macOS CI. The v1.3 NES gate remains blocked and unchanged; hosted LibFuturo checks for this recurring route are authorized under the standing workflow policy, with no sibling-project operations.

### Pending Todos

None in this workstream beyond the selected roadmap.

### Blockers/Concerns

- Phase 1 must compile the exact API 8 adapter under Emscripten and prove relocation; source inspection has not established compatibility. Follow the roadmap's early failure/continuation rule if a narrow local portability fix is insufficient.
- A working pinned Chromium environment is unvalidated; system Chrome headless aborted in the managed sandbox. Resolve the container/launch path in Phase 1 without treating an unavailable browser or Node-only run as qualification.
- No browser build, browser execution or Linux browser CI has run. Their scope remains unqualified; v1.8 evidence is native macOS arm64 only.

## Deferred Items

| Category | Item | Status | Deferred At | Milestone |
|----------|------|--------|-------------|-----------|
| Browser expansion | Persistent saves/snapshots, additional browsers/targets and advanced rendering/audio | Outside v1.9; see REQUIREMENTS.md | Scope selection | v1.9 |

## Session Continuity

Last session: 2026-11-09T17:31:32.288Z
Stopped at: Phase 1 context gathered; planning and execution continuing
Resume file: .planning/workstreams/browser-host/phases/01-muhtari-emscripten-package-and-consumer/01-CONTEXT.md
Next command after milestone review: $gsd-plan-phase 1 --auto --ws browser-host — create and execute the Phase 1 plan.
Durability: Phase 1 decisions and workflow policy are committed as 0c9b719; planning and execution are continuing.

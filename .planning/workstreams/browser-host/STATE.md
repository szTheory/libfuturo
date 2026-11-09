---
gsd_state_version: "1.0"
milestone: v1.9
milestone_name: Browser Host Real-Core Proof
status: planning
last_updated: "2026-11-09T17:14:24Z"
last_activity: 2026-11-09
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
Status: Roadmap written; awaiting milestone review, then Phase 1 discussion
Last activity: 2026-11-09 — Three-phase roadmap written; all 11 requirements mapped exactly once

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

Last session: 2026-11-09 17:14 UTC
Stopped at: Roadmap/state/traceability written for orchestrator review; no implementation started.
Resume file: None
Next command after milestone review: `$gsd-discuss-phase 1 --ws browser-host` — settle Phase 1 implementation/verification choices using the accepted boundaries and research.
Durability: Planning files are preserved on disk; the orchestrator will review and commit the complete milestone planning set. Safe to clear this agent's context after handoff; no unsaved decision remains.

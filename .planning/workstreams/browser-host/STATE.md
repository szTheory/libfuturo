---
gsd_state_version: "1.0"
milestone: v1.9
milestone_name: Browser Host Real-Core Proof
current_phase: 3
current_phase_name: Browser Qualification and Linux CI
current_plan: "03-02"
status: executing
stopped_at: Completed 03-01; ready for 03-02
last_updated: "2026-11-10T14:58:08Z"
last_activity: 2026-11-10
last_activity_desc: Completed Phase 3 Plan 03-01; continuing with Plan 03-02
state_head: 8161d597e3aa0075b0ba836d1cd0ddc9f178f285
progress:
  total_phases: 3
  completed_phases: 2
  total_plans: 10
  completed_plans: 6
  percent: 67
---

# Project State

## Project Reference

See: [shared PROJECT.md](../../PROJECT.md) and [product direction](../../PRODUCT-ROADMAP.md) (updated 2026-11-09).

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** v1.9 Browser Host Real-Core Proof — Phase 3 Plan 03-01 is complete; Plan 03-02 is next.

## Current Position

Phase: 3 — Browser Qualification and Linux CI
Current Plan: 03-02 — Bind observed provenance, actual link settings and stage timings
Status: Ready to execute
Last activity: 2026-11-10 — Completed Phase 3 Plan 03-01

Progress: [███████░░░] 67%

## Performance Metrics

**Velocity:**
- Total plans completed: 6 in this milestone
- Average duration: 84.7min
- Total execution time: 508min

**By Phase:**

| Phase | Plans | Total | Avg/Plan |
|-------|-------|-------|----------|
| 1 | 2/2 | 117min | 58.5min |
| 2 | 3/3 | 229min | 76.3min |
| 3 | 1/5 | 162min | 162min |

**Recent Trend:** Phases 1 and 2 are complete. Phase 3 Plan 03-01 passed its 42/42 controls and seven-scenario diagnostic; four plans remain.
**Per-Plan Metrics:**

| Plan | Duration | Tasks | Files |
|------|----------|-------|-------|
| Phase 01 P01 | 57min | 2 tasks | 10 files |
| Phase 01 P02 | 60min | 2 tasks | 5 files |
| Phase 02 P01 | 140min | 2 tasks | 7 files |
| Phase 02 P02 | 39min | 2 tasks | 5 files |
| Phase 02 P03 | 50min | 2 tasks | 8 files |
| Phase 03 P01 | 162min | 2 tasks | 9 files |

## Accumulated Context

### Decisions

- v1.9 uses released Muhtari v0.11.1/API 8, `muhtari-ntsc-v2`, the explicit battery-diagnostic configuration and its generated A78 fixture; exact identities are in [ROADMAP.md](ROADMAP.md#accepted-boundaries).
- Deliver three slices: distinct Muhtari-only installed Emscripten package/consumer; real Chromium host; canonical local check plus required Linux CI and documentation. This dedicated workstream resets numbering to Phase 1 and uses shared standard/sequential configuration.
- Start with the research-pinned Emscripten 7.0.0 image. Phase 1 establishes one exact Chromium build/launch route and prototypes Node built-in WebSocket/CDP first; a new test dependency needs concrete maintenance or flakiness evidence. No toolchain/browser library ships with LibFuturo.
- Battery media is session-only; no browser save/snapshot persistence, hardware audio, multi-browser, Safari, mobile, broad Wasm, stable ABI or software-release claim is selected.
- Preserve native defaults/API 7/default-off checks and separate macOS CI. The v1.3 NES gate remains blocked and unchanged; hosted LibFuturo checks for this recurring route are authorized under the standing workflow policy, with no sibling-project operations.
- [Phase 1]: Use Chrome for Testing Headless Shell 157.0.8103.50 with a verified official archive digest for the first browser consumer route.
- [Phase 1]: Keep the browser integration harness on Node built-ins and CDP; no new project dependency was needed.
- [Phase 1]: Automate the phase acceptance at the relocated public-consumer and actual browser boundary; the exact route does not claim gameplay or broader browser support.
- [Phase 02]: Keep browser behavior in a plain JavaScript test host and route guest operations through the installed public C consumer.
- [Phase 02]: Use generated local fixtures and bounded CDP observations; keep private file identifiers and bytes out of persisted evidence.
- [Phase 02]: Use worktree snapshots for selected scenarios while preserving the strict clean archived-HEAD no-argument route.
- [Phase 02]: Keep BFCache restoration unclaimed when the pinned headless delegate reports it disabled; verify actual minimize/restore visibility separately.
- [Phase 02]: Use integer-scaled rational phase carry and drop overdue browser frames; deterministic 60 Hz controls caught the prior phase-drift bug.
- [Phase 02]: Keep audio in the test host, gated by trusted Start/Resume, with frozen sample/PCM validation and a four-frame bounded queue; no new dependencies.
- [Phase 2]: Keep BFCache restoration unclaimed when pinned Headless Shell reports it disabled; separately verify actual minimize/restore visibility.
- [Phase 2]: Keep browser session controls dependency-free and derive control availability from host state.

### Pending Todos

None in this workstream beyond the selected roadmap.

### Blockers/Concerns

- Phase 1 is complete for the exact relocated Muhtari API 8 consumer and pinned Chrome for Testing route. Phase 2 plans cover generated-fixture loading, refusal/retry, Canvas output, input/cadence, PCM interruption, lifecycle teardown, stale callbacks and the approved accessible UI. Phase 2 still requires its GSD phase verification before the phase is marked complete.
- The pinned headless delegate disables BFCache. Plan 02-03 verified actual minimize-to-hidden and restore-to-visible behavior, with no auto-resume; BFCache restoration remains explicitly unclaimed.
- The required Linux browser CI route and consumer documentation remain assigned to Phase 3. No hosted browser CI run has occurred.
- The independent Nesturbator v1.3 release gate remains separate and unchanged.

## Deferred Items

| Category | Item | Status | Deferred At | Milestone |
|----------|------|--------|-------------|-----------|
| Browser expansion | Persistent saves/snapshots, additional browsers/targets and advanced rendering/audio | Outside v1.9; see REQUIREMENTS.md | Scope selection | v1.9 |

## Session Continuity

Last session: 2026-11-10T14:58:08Z
Stopped at: Completed Phase 3 Plan 03-01; ready for Plan 03-02
Resume file: None

Next command: $gsd-execute-phase 3 --ws browser-host — continue Phase 3 from Plan 03-02.
Durability: Plan 03-01 code and four task commits, the 42/42 aggregate controls, and the final seven-scenario diagnostic are preserved in the workstream phase artifacts and ignored `build/` evidence. The diagnostic is a worktree snapshot, not canonical archived-HEAD evidence. Phase 3 remains active; clean-source qualification, hosted Linux CI and consumer documentation remain for later plans. The blocked Nesturbator gate remains separate.

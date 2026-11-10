---
gsd_state_version: "1.0"
milestone: v1.9
milestone_name: Browser Host Real-Core Proof
status: Awaiting next milestone
stopped_at: Phase 3 complete — all phases complete
last_updated: "2026-11-10T23:26:32.198Z"
last_activity: 2026-11-10
last_activity_desc: Milestone v1.9 completed and archived
state_head: bfc3035baa2f766fbc15261bd372036940798fcf
progress:
  total_phases: 3
  completed_phases: 3
  total_plans: 10
  completed_plans: 10
  percent: 100
current_phase: 3
---

# Project State

## Project Reference

See: [shared PROJECT.md](../../PROJECT.md) and [product direction](../../PRODUCT-ROADMAP.md) (updated 2026-11-09).

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** v1.9 is audited and archived as a completed qualification candidate. PR #1 remains draft and unmerged, so no software release or tag was created. The next milestone is being selected from already accepted LibFuturo work; the blocked Nesturbator gate does not stop this workstream.

## Current Position

Phase: Milestone v1.9 complete
Plan: —
Status: Awaiting next milestone
Last activity: 2026-11-10 — Milestone v1.9 completed and archived

## Performance Metrics

**Velocity:**
- Total plans completed: 10 in this milestone
- Average duration: 80.6min across 8 timed plans (Plan 03-04 and Plan 03-05 durations were not recorded)
- Total recorded execution time: 645min across the earlier timed plans; the two unrecorded durations are not inferred

**By Phase:**

| Phase | Plans | Total | Avg/Plan |
|-------|-------|-------|----------|
| 1 | 2/2 | 117min | 58.5min |
| 2 | 3/3 | 229min | 76.3min |
| 3 | 5/5 | 299min recorded across 3 timed plans | 99.7min across those timed plans |

**Recent Trend:** All three phases and ten plans are complete. Final candidate `51a639c` passed seven browser scenarios locally and in first-attempt hosted Linux CI, and passed local and hosted native routes. Phase verification is 9/9 for Phase 2 and 18/18 for Phase 3; the final focused contract route passed 169/169.
**Per-Plan Metrics:**

| Plan | Duration | Tasks | Files |
|------|----------|-------|-------|
| Phase 01 P01 | 57min | 2 tasks | 10 files |
| Phase 01 P02 | 60min | 2 tasks | 5 files |
| Phase 02 P01 | 140min | 2 tasks | 7 files |
| Phase 02 P02 | 39min | 2 tasks | 5 files |
| Phase 02 P03 | 50min | 2 tasks | 8 files |
| Phase 03 P01 | 162min | 2 tasks | 9 files |
| Phase 03 P02 | 125min | 2 tasks | 4 files |
| Phase 03 P03 | 12min | 2 tasks | 6 files |
| Phase 03 P04 | not recorded | 2 tasks | 5 files |
| Phase 03 P05 | not recorded | 2 tasks | 3 files |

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

- Phases 1 and 2 are complete for the exact relocated Muhtari API 8 consumer and pinned Chrome for Testing route. Phase 2's verifier was refreshed against candidate `51a639c`; its earlier `1911a59` browser/native evidence is retained as historical.
- The pinned headless delegate disables BFCache. Plan 02-03 verified actual minimize-to-hidden and restore-to-visible behavior, with no auto-resume; BFCache restoration remains explicitly unclaimed.
- Phase 3's browser/native local routes and first-attempt hosted Linux/macOS jobs passed on candidate `51a639c`. Required-check enforcement remains unverified because repository administration access returned 403; apt runtime packages are not pinned.
- The independent Nesturbator v1.3 release gate remains separate and unchanged.

## Deferred Items

| Category | Item | Status | Deferred At | Milestone |
|----------|------|--------|-------------|-----------|
| Browser expansion | Persistent saves/snapshots, additional browsers/targets and advanced rendering/audio | Deferred from v1.9; see [archived requirements](milestones/v1.9-REQUIREMENTS.md) | Scope selection | v1.9 |

## Quick Tasks Completed

| Date | Quick | Result |
|------|-------|--------|
| 2026-11-10 | 261110-ipp | Replaced two stale links into local GSD evidence with a public source link and no private evidence URL. |

## Session Continuity

Last session: 2026-11-10
Stopped at: Phase 3 complete — all phases complete
Resume file: None

Next command: `$gsd-new-milestone --ws browser-host` — scope the next independently executable browser-host outcome from the accepted roadmap.
Durability: The v1.9 roadmap, requirements, audit, integration report, and all phase evidence are archived under `milestones/`. The exact candidate `51a639c` passed the recorded local and first-attempt hosted routes. PR #1 remains draft/unmerged, branch-rule enforcement is unverified, and no product tag or software release was created. The blocked Nesturbator gate remains separate.

## Operator Next Steps

- Start the next milestone with /gsd-new-milestone

---
gsd_state_version: "1.0"
milestone: v2.0
milestone_name: Browser Battery Save Persistence
status: planning
last_updated: "2026-11-10T23:59:14.721Z"
last_activity: 2026-11-10
progress:
  total_phases: 0
  completed_phases: 0
  total_plans: 0
  completed_plans: 0
  percent: 0
---

# Project State

## Project Reference

See: [shared PROJECT.md](../../PROJECT.md) and [product direction](../../PRODUCT-ROADMAP.md) (updated 2026-11-10).

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** v2.0 Browser Battery Save Persistence. The selected scope is the already deferred BROWSER-01, independent of the blocked Nesturbator gate. Requirements are defined; roadmap and phase execution remain.

## Current Position

Phase: Not started (defining requirements)
Plan: —
Status: Defining requirements
Last activity: 2026-11-10 — Milestone v2.0 started


## Performance Metrics

v2.0 is in requirements/roadmap planning. No product tests or CI have run for it. The archived v1.9 state contains its completed phase and timing details.

## Accumulated Context

### Decisions

- v1.9 uses released Muhtari v0.11.1/API 8, `muhtari-ntsc-v2`, the explicit battery-diagnostic configuration and its generated A78 fixture; exact identities are in [ROADMAP.md](ROADMAP.md#accepted-boundaries).
- Deliver three slices: distinct Muhtari-only installed Emscripten package/consumer; real Chromium host; canonical local check plus required Linux CI and documentation. This dedicated workstream resets numbering to Phase 1 and uses shared standard/sequential configuration.
- Start with the research-pinned Emscripten 7.0.0 image. Phase 1 establishes one exact Chromium build/launch route and prototypes Node built-in WebSocket/CDP first; a new test dependency needs concrete maintenance or flakiness evidence. No toolchain/browser library ships with LibFuturo.
- [v1.9]: Battery media was session-only; browser saves/snapshots, hardware audio, multi-browser, Safari, mobile, broad Wasm, stable ABI and software-release claims were excluded from that milestone.
- [v2.0]: Select host-owned IndexedDB persistence for changed Muhtari API 8 battery media from accepted BROWSER-01. Keep LibFuturo's public API unchanged and keep saves distinct from machine snapshots and host durable revisions.
- [v2.0]: Use the exact v1.9 Muhtari profile/fixture/Chrome row. Auto-save only when the public battery generation changes, coalesce work, restore before positive guest advancement, and report saved only after transaction completion plus exact fresh readback.
- [v2.0]: A content digest is required for identity and may be stored only in local IndexedDB metadata. Never persist ROM bytes, filenames or paths, or expose per-session data in requests, URLs, logs, reports or telemetry.
- [v2.0]: Preserve the last committed record on validation, quota, open, transaction or stale-writer failure. Browser storage is best-effort; no crash/power-loss or eviction-resistance claim is made.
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

Create the v2.0 roadmap and execute its browser-save phases.

### Blockers/Concerns

- v1.9 is audited and its roadmap, requirements, integration, audit and phase evidence are archived. The exact candidate `51a639c` passed the recorded local and first-attempt hosted routes; PR #1 remains draft/unmerged and no software release or tag was created.
- v2.0 qualification is limited to that same generated Muhtari/API 8/Chrome route. Browser storage can be cleared or evicted; process-crash, power-loss, private-mode retention and other browsers remain unsupported claims.
- Required-check enforcement for PR #1 remains unverified because repository administration access returned 403; its apt runtime packages are not pinned.
- The independent Nesturbator v1.3 release gate remains blocked and is not a prerequisite for v2.0.

## Deferred Items

| Category | Item | Status | Deferred At | Milestone |
|----------|------|--------|-------------|-----------|
| Browser expansion | Machine snapshots, extra browsers/targets and advanced rendering/audio | Deferred from v1.9; see [archived requirements](milestones/v1.9-REQUIREMENTS.md) | Scope selection | v1.9 |

## Quick Tasks Completed

| Date | Quick | Result |
|------|-------|--------|
| 2026-11-10 | 261110-ipp | Replaced two stale links into local GSD evidence with a public source link and no private evidence URL. |

## Session Continuity

Last session: 2026-11-10
Stopped at: v2.0 requirements defined; roadmap creation is next.
Resume file: None

Next command: `$gsd-autonomous --ws browser-host` after v2.0 roadmap creation — discuss, plan, execute and verify its phases without waiting on the separate NES gate.
Durability: v1.9 evidence is archived under `milestones/`; v2.0 scope and research are recorded in `REQUIREMENTS.md` and `research/v2.0-browser-saves/`. PR #1 remains draft/unmerged, and no product tag or software release was created. The blocked Nesturbator gate remains separate.

## Operator Next Steps

- Continue v2.0 by creating its roadmap, then run the autonomous GSD phase loop.

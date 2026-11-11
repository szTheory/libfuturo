---
gsd_state_version: "1.0"
milestone: v2.0
milestone_name: Browser Battery Save Persistence
status: planning
last_updated: "2026-11-11T00:08:08Z"
last_activity: 2026-11-10
progress:
  total_phases: 2
  completed_phases: 0
  total_plans: 3
  completed_plans: 0
  percent: 0
---

# Project State

## Project Reference

See: [shared PROJECT.md](../../PROJECT.md) and [product direction](../../PRODUCT-ROADMAP.md) (updated 2026-11-10).

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** v2.0 Browser Battery Save Persistence. The selected scope is the already deferred BROWSER-01, independent of the blocked Nesturbator gate. Phase 4 has three reviewed sequential plans and is ready to execute.

## Current Position

Phase: Phase 4 — Browser Battery Save Lifecycle
Plan: 04-01 through 04-03
Status: Planned; goal-backward review passed
Last activity: 2026-11-10 — Three Phase 4 plans and source-coverage audit created and checked


## Performance Metrics

v2.0 is in requirements/roadmap planning. No product tests or CI have run for it. The archived v1.9 state contains its completed phase and timing details.

## Accumulated Context

### Decisions

- v1.9 uses released Muhtari v0.11.1/API 8, `muhtari-ntsc-v2`, the explicit battery-diagnostic configuration and its generated A78 fixture; exact identities are in [ROADMAP.md](ROADMAP.md#accepted-boundaries).
- Deliver three slices: distinct Muhtari-only installed Emscripten package/consumer; real Chromium host; canonical local check plus required Linux CI and documentation. This dedicated workstream resets numbering to Phase 1 and uses shared standard/sequential configuration.
- Start with the research-pinned Emscripten 7.0.0 image. Phase 1 establishes one exact Chromium build/launch route and prototypes Node built-in WebSocket/CDP first; a new test dependency needs concrete maintenance or flakiness evidence. No toolchain/browser library ships with LibFuturo.
- [v1.9]: Battery media was session-only; browser saves/snapshots, hardware audio, multi-browser, Safari, mobile, broad Wasm, stable ABI and software-release claims were excluded from that milestone.
- [v2.0]: Select host-owned IndexedDB persistence for changed Muhtari API 8 battery media from accepted BROWSER-01. Keep LibFuturo's public API unchanged and keep saves distinct from machine snapshots and host durable revisions.
- [v2.0]: Use the exact v1.9 Muhtari profile/fixture/Chrome row. After successful guest advances, inspect media through a reusable bounded `lf_copy_media` buffer because that is where the public generation is returned; auto-save only changed generations, coalesce work, restore before positive advancement, and report saved only after transaction completion plus exact fresh readback.
- [v2.0]: A content digest is required for identity and may be stored only in local IndexedDB metadata. Never persist ROM bytes, filenames or paths, or expose per-session data in requests, URLs, logs, reports or telemetry.
- [v2.0]: Preserve the last committed record on refusal and pre-commit open/write/quota/abort/stale-writer failure. A post-commit readback mismatch withholds acknowledgment and reports an uncertain result without claiming rollback of the committed replacement. Browser storage is best-effort; no crash/power-loss or eviction-resistance claim is made.
- [v2.0 roadmap]: `lf_copy_media` returns `guest_generation` while copying; it cannot be queried separately first. After successful guest advances, use a reusable bounded buffer to inspect the generation, measure the copy cadence/cost in the actual browser, and enqueue/coalesce IndexedDB writes only when it changes. Never await storage during guest advancement.
- [v2.0 roadmap]: Keep the complete user save/restore lifecycle in Phase 4, then make its pinned-browser route fail closed in the existing Linux CI job and align consumer documentation in Phase 5.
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

Execute the v2.0 browser-save phases, beginning with Phase 4's early per-advance copy-cost evidence and thin public media copy/import wrappers for the web consumer.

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
Stopped at: Phase 4 plan and goal-backward review complete; execution is next.
Resume file: None

Next command: `$gsd-autonomous --ws browser-host` — execute and verify the v2.0 phases without waiting on the separate NES gate.
Durability: v1.9 evidence is archived under `milestones/`; v2.0 scope and research are recorded in `REQUIREMENTS.md` and `research/v2.0-browser-saves/`; Phase 4 context and three reviewed plans are in `phases/04-browser-battery-save-lifecycle/`. PR #1 remains draft/unmerged, and no product tag or software release was created. The blocked Nesturbator gate remains separate.

## Operator Next Steps

- Continue v2.0 with the autonomous GSD phase loop; Phase 4 should first measure the per-advance public media-copy path, then implement persistence using that measured signal.

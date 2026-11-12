---
gsd_state_version: "1.0"
milestone: v2.1
milestone_name: PAL Playback in the Browser Host
current_phase: 6
current_phase_name: Multi-Profile Browser Consumer
status: executing
stopped_at: Halted 06-03-PLAN.md at the pinned-browser identity gate
last_updated: "2026-11-12T04:06:31.877Z"
last_activity: 2026-11-12
last_activity_desc: Halted plan 06-03 at pinned-browser identity gate; preserve requirements as pending
state_head: 90cbbd5e2b24123088b6d3dacec2d76272a65934
progress:
  total_phases: 2
  completed_phases: 0
  total_plans: 3
  completed_plans: 2
  percent: 0
current_plan: 3
---

# Project State

## Project Reference

See: [shared PROJECT.md](../../PROJECT.md), [product direction](../../PRODUCT-ROADMAP.md), [v2.1 requirements](REQUIREMENTS.md), and [v2.1 research](research/v2.1-browser-pal/SUMMARY.md).

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** Phase 6 — Multi-Profile Browser Consumer

## Current Position

Phase: 6 (Multi-Profile Browser Consumer) — EXECUTING
Plan: 3 of 3
Status: HALTED at the pinned-browser identity gate; 06-03 is recorded as halted, not complete.
Last activity: 2026-11-12 — Corrected-source tracer, lifecycle, and save route attempts ended before their browser scenarios.

Progress: [░░░░░░░░░░] 0%


## Performance Metrics

Plan 06-01's relocated package and consumer-only build checks passed. Plan 06-02's current-source host contracts passed 236/236 focused Node VM/qualification tests, including the PAL raster, cadence/audio bounds, no-storage gate, stale profile transitions, and NTSC regressions. This controlled bridge evidence does not prove the relocated Wasm consumer or pinned Chrome path; that is the remaining 06-03 check. Historical v2.0 local evidence passed 274/274 preflight checks and all eight pinned Chrome scenarios on attempt one: 151.783 seconds total, including 151.378 seconds in Docker; scenario execution took 72.669 seconds and overlaps with the Docker timing. See [the archived v2.0 audit](milestones/v2.0-MILESTONE-AUDIT.md). These historical local timings do not establish a current hosted bottleneck or justify another job, cache, shard, retry or timeout change.
Plan 06-03's corrected-source contract group passed 295/295 per route and relocated package/build checks passed. Corrected-source `host-tracer`, `host-lifecycle`, and `host-saves` each reached pinned Chrome but timed out before the two identity results; none reached its browser scenario. Exact snapshot IDs and preserved reports are in [06-03 focused checks](phases/06-multi-profile-browser-consumer/evidence/06-focused-checks.md). This blocks browser-level claims for PAL output and the NTSC lifecycle/save regressions.
**Per-Plan Metrics:**

| Plan | Duration | Tasks | Files |
|------|----------|-------|-------|
| Phase 6 P1 | 29 min | 2 tasks | 11 files |
| Phase 6 P2 | 55 min | 2 tasks | 6 files |

## Accumulated Context

### Decisions

- [v2.1]: Use released Muhtari v0.12.0/API 8 at `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a` in one web artifact that declares/fingerprints the exact NTSC and PAL profile/configuration set. Keep native/public API boundaries and the current pinned toolchain/browser row.
- [v2.1]: Use a visibly labeled native selector with NTSC default, validate before reading content/advancing, and require fresh session/content state after profile changes. Drive geometry, rational cadence, audio bounds and save availability from validated public metadata/capabilities.
- [v2.1]: PAL saves/media and browser snapshots remain unsupported; display that limit, keep save controls unavailable and bypass every media-copy/IndexedDB path. Preserve the NTSC persistence suite.
- [v2.1]: The core-build bump makes same-content v0.11.1 saves incompatible. Preserve the existing row and explicit start-without-saving/delete choices; never silently migrate, overwrite or delete it. Prove a new v0.12.0 save/reload after explicit deletion.
- [v2.1]: Phase 6 delivers the complete profile-aware consumer with focused checks; Phase 7 qualifies the final PAL/NTSC journeys and guidance through the existing canonical route. No new dependencies, browser rows, duplicate jobs or speculative CI infrastructure.
- [v1.9]: Released Muhtari v0.11.1/API 8, `muhtari-ntsc-v2`, the explicit battery-diagnostic configuration and its generated A78 fixture are historical qualified identities; see the [archived roadmap](milestones/v1.9-ROADMAP.md#accepted-boundaries).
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
- [Phase 04]: Keep browser route diagnostics limited to copy counts, bytes, duration, extent, and identity validity; omit media bytes and generation values.
- [Phase 04]: Bind saves to selected-content digest and exact qualified core, build, profile, configuration, and media identity; omit the digest from host reports and logs.
- [Phase 04]: Queue changed-generation media snapshots asynchronously and acknowledge only after transaction completion plus exact fresh readback.
- [Phase 4]: Join IndexedDB request and transaction failures so quota and abort paths settle without unhandled rejections while preserving the prior committed save.
- [Phase 4]: Report post-commit readback mismatch as uncertain and withhold acknowledgment because the replacement has already committed.
- [Phase 04]: Refused-save deletion compares the selected raw revision token cycle-safely inside the delete transaction; it is separate from the acknowledged revision.
- [Phase 05]: Exercise abort, stale-writer, refusal, and deletion through real IndexedDB and same-origin pages without adding a production test interface.
- [Phase 05]: Keep host-saves aggregation one-attempt and fail closed on missing controls, status, identity, privacy, or timing evidence.
- [Phase 05]: A newly selected page resets its acknowledgment; stale-writer proof compares exact persisted R2 separately.
- [Phase 05]: Phase 05-03 browser guidance promises only orderly same-origin/profile reload, exact identity, and best-effort user-clearable storage; no unsupported guarantees.
- [Phase 05]: The existing single Linux browser job remains the canonical route; one local emulated comparison does not justify a recurring CI optimization.
- [Phase 6]: Package identity now fingerprints the ordered NTSC and PAL profile/configuration pairs while scalar identity remains the NTSC default.

### Pending Todos

Plan 06-03 code and local package checks are committed, but its pinned-browser identity gate remains unresolved. Diagnose why the page produces no positive/mismatch identity result; do not repeat the routes until the cause is fixed and a new attempt is authorized. The host-lifecycle and host-saves browser regressions, PAL Chrome observations, and phase verifier assessment remain outstanding. Keep BUILD-04/HOST-06/07/08 pending. Phase 7 follows only after Phase 6 verification and retains the final journeys, old-build refusal/preservation, and guidance.

### Blockers/Concerns

- No current-source v2.1 hosted run or authorized exact source/ref/workflow mapping exists; this checkout has no configured Git remote and branch-protection enforcement remains unverified. Preserve hosted status as pending, do not repeat unchanged discovery, and continue local implementation/qualification.
- Current source has v2.1 host VM contracts for Muhtari v0.12.0, but the relocated installed consumer and PAL path in pinned Chrome remain unrun until 06-03. Historical v1.9/v2.0 runtime evidence remains Muhtari v0.11.1 NTSC on the pinned Chrome Linux/amd64 row. Storage remains best-effort and user-clearable; crash/power-loss recovery, eviction resistance, private-mode retention and other browsers remain unqualified.
- The old-build save edge requires actual automated refusal/preservation coverage; the current single-row-per-content schema does not provide migration or coexistence. No maintainer UAT is planned.
- Machine-state v1.9, core-profiles v1.0 native Linux/hosted gates and the Nesturbator v1.3 release gate remain independent; they do not block the selected browser work.
- Plan 06-03 is halted at the pinned-browser identity gate: corrected-source host-tracer, host-lifecycle, and host-saves each failed to produce the two required identity results within 45 seconds; browser scenarios did not start. Do not retry these routes without a diagnosed relevant fix and explicit no-retry boundary review. Phase 6 requirements remain pending verifier assessment.

## Deferred Items

| Category | Item | Status | Deferred At | Milestone |
|----------|------|--------|-------------|-----------|
| Browser expansion | Machine snapshots, extra browsers/targets and advanced rendering/audio | Deferred from v1.9; see [archived requirements](milestones/v1.9-REQUIREMENTS.md) | Scope selection | v1.9 |

## Quick Tasks Completed

| Date | Quick | Result |
|------|-------|--------|
| 2026-11-10 | 261110-ipp | Replaced two stale links into local GSD evidence with a public source link and no private evidence URL. |

## Session Continuity

Last session: 2026-11-12T04:06:31.861Z
Stopped at: Halted 06-03-PLAN.md at the pinned-browser identity gate
Resume file: .planning/workstreams/browser-host/phases/06-multi-profile-browser-consumer/06-03-SUMMARY.md

Next actor: The orchestrator continues autonomously; no user action is needed for discussion defaults, implementation or automated verification within this milestone.
Next command: `$gsd-execute-phase 6 --ws browser-host` — execute Phase 6 Plan 06-03 against the relocated consumer and pinned local browser, preserving hosted status as pending until exact source/ref/workflow authorization exists.
Durability: v1.9/v2.0 evidence remains archived under `milestones/`. v2.1 requirements, research synthesis, roadmap and current position are on disk; the orchestrator owns the milestone-start commit. No software tag or release has been created.

## Operator Next Steps


- Continue with Phase 6 Plan 06-03; keep hosted CI pending until the exact authorized source/ref/workflow mapping is available.

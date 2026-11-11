---
gsd_state_version: "1.0"
milestone: v2.0
milestone_name: Browser Battery Save Persistence
status: Awaiting next milestone
stopped_at: v2.0 archived; next work is selected in the machine-state workstream
last_updated: "2026-11-11T11:04:53.000Z"
last_activity: 2026-11-11
last_activity_desc: Archived browser-host v2.0 after final local qualification
state_head: a192a02b5a76c7d488e4dce03c536989cce0e6e2
progress:
  total_phases: 2
  completed_phases: 2
  total_plans: 6
  completed_plans: 6
  percent: 100
---

# Project State

## Project Reference

See: [shared PROJECT.md](../../PROJECT.md) and [product direction](../../PRODUCT-ROADMAP.md) (updated 2026-11-10).

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** v2.0 is complete and archived. The next selected project work is machine-state v1.9 Linux/API 8 qualification.

## Current Position

Phase: Milestone v2.0 archived
Plan: —
Status: Awaiting next milestone
Last activity: 2026-11-11 — Final pinned-browser route passed; v2.0 archived

## Performance Metrics

The final local route passed on the current worktree snapshot: 274/274 preflight checks and all eight pinned Chrome scenarios passed on attempt one. Total route time was 151.783 seconds, including 151.378 seconds in Docker; scenario execution took 72.669 seconds and overlaps with the Docker timing. The final route and focused host-content evidence are linked from [the archived v2.0 audit](milestones/v2.0-MILESTONE-AUDIT.md). These local timings do not establish a hosted CI bottleneck.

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

### Pending Todos

None. Both phases passed verification, the security and code reviews are complete, and the cross-phase audit found no implementation or integration gaps.

### Blockers/Concerns

- No current-source hosted v2.0 run was observed, and branch-protection enforcement remains unverified. This checkout has no configured Git remote.
- Browser qualification is limited to Muhtari v0.11.1/API 8, `muhtari-ntsc-v2`, the pinned battery diagnostic fixture, and Chrome for Linux/amd64 in Docker on local Darwin/arm64. Browser storage is best-effort and user-clearable; crash/power-loss recovery, eviction resistance, private-mode retention, and other browsers are not qualified.
- The Nesturbator v1.3 gate remains blocked on upstream evidence and is independent of this completed workstream.

## Deferred Items

| Category | Item | Status | Deferred At | Milestone |
|----------|------|--------|-------------|-----------|
| Browser expansion | Machine snapshots, extra browsers/targets and advanced rendering/audio | Deferred from v1.9; see [archived requirements](milestones/v1.9-REQUIREMENTS.md) | Scope selection | v1.9 |

## Quick Tasks Completed

| Date | Quick | Result |
|------|-------|--------|
| 2026-11-10 | 261110-ipp | Replaced two stale links into local GSD evidence with a public source link and no private evidence URL. |

## Session Continuity

Last session: 2026-11-11T08:03:06.556Z
Stopped at: v2.0 completed and archived after final route qualification
Resume file: [v2.0 milestone audit](milestones/v2.0-MILESTONE-AUDIT.md)

Next command: `$gsd-new-milestone --ws machine-state --auto` — start the selected Linux/API 8 qualification milestone without waiting on the separate Nesturbator gate.
Durability: v1.9 and v2.0 evidence are archived under `milestones/`; v2.0 phase plans, summaries, verification and review records are in `milestones/v2.0-phases/`. No software tag or release was created because this checkout has no configured remote and current-source hosted qualification is unverified. The machine-state selection and research are recorded in the shared product roadmap and [machine-state knowledge note](../../notes/machine-state-knowledge.md).

## Operator Next Steps


- Continue in the machine-state workstream; the browser-host workstream has no open v2.0 tasks.

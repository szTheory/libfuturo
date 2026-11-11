---
gsd_state_version: "1.0"
milestone: v2.0
milestone_name: Browser Battery Save Persistence
current_phase: 5
current_phase_name: Browser Save Qualification and Guidance
current_plan: 3
status: executing
stopped_at: Completed 05-03-PLAN.md; phase-level verification pending
last_updated: "2026-11-11T08:03:06.690Z"
last_activity: 2026-11-11
last_activity_desc: Plan 05-03 passed the documentation contract and full current-source eight-scenario Chrome route; phase-level verification, security audit, and code review remain.
state_head: f9cf12ad8c7423082424c7eec068c14d165e1371
progress:
  total_phases: 2
  completed_phases: 1
  total_plans: 6
  completed_plans: 6
  percent: 50
---

# Project State

## Project Reference

See: [shared PROJECT.md](../../PROJECT.md) and [product direction](../../PRODUCT-ROADMAP.md) (updated 2026-11-10).

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** v2.0 Browser Battery Save Persistence. Phase 4 implementation and verification are complete. All three Phase 5 plans are executed. Plan 05-03's documentation contract passed 10/10, and the final current-source local pinned Chrome route passed all eight scenarios once. DOC-02 is complete. Phase-level verification, security audit, and code review remain. No hosted v2.0 run has been observed, and the current source is hosted-unqualified; the existing workflow's presence does not establish branch-protection enforcement.

## Current Position

Phase: Phase 5 — Browser Save Qualification and Guidance
Plan: Plans 05-01, 05-02, and 05-03 complete; phase-level verification remains
Current Plan: 3
Total Plans in Phase: 3
Status: Phase verification pending
Last activity: 2026-11-11 — Plan 05-03 passed the guide contract and the complete current-source eight-scenario Chrome route.
Progress: [█████░░░░░] 50%


## Performance Metrics

v2.0 implementation has started. Plan 04-01 passed 128 qualification tests, 177 route precompile contract tests, two browser package CTests, relocated-consumer compilation, and the pinned host-lifecycle Chrome scenario. No hosted v2.0 CI has run; persistence and restore remain unverified. The archived v1.9 state contains its completed phase and timing details.
**Per-Plan Metrics:**

| Plan | Duration | Tasks | Files |
|------|----------|-------|-------|
| Phase 04 P01 | 5h 22m | 2 tasks | 6 files |
| Phase 04 P02 | 20m | 2 tasks | 6 files |
| Phase 04 P03 | 1h 18m | 2 tasks | 6 files |
| Phase 05 P02 | at least 18m from first retained route | 2 tasks | 10 files |
| Phase 05 P03 | 40m | 2 tasks | 12 files |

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
- [Phase 04]: Keep BROWSER-01 pending until the remaining Phase 4 plans implement and verify persistence and restore.
- [Phase 04]: Bind saves to selected-content digest and exact qualified core, build, profile, configuration, and media identity; omit the digest from host reports and logs.
- [Phase 04]: Queue changed-generation media snapshots asynchronously and acknowledge only after transaction completion plus exact fresh readback.
- [Phase 04]: Keep BROWSER-01 and BROWSER-05 pending until Phase 5 proves real IndexedDB reload and restore behavior.
- [Phase 4]: Join IndexedDB request and transaction failures so quota and abort paths settle without unhandled rejections while preserving the prior committed save.
- [Phase 4]: Report post-commit readback mismatch as uncertain and withhold acknowledgment because the replacement has already committed.
- [Phase 4]: Keep BROWSER-01/05/06/07 pending until Phase 5 proves the actual browser persistence route.
- [Phase 04]: Refused-save deletion compares the selected raw revision token cycle-safely inside the delete transaction; it is separate from the acknowledged revision.
- [Phase 05]: Exercise abort, stale-writer, refusal, and deletion through real IndexedDB and same-origin pages without adding a production test interface.
- [Phase 05]: Keep host-saves aggregation one-attempt and fail closed on missing controls, status, identity, privacy, or timing evidence.
- [Phase 05]: A newly selected page resets its acknowledgment; stale-writer proof compares exact persisted R2 separately.
- [Phase 05]: Phase 05-03 browser guidance promises only orderly same-origin/profile reload, exact identity, and best-effort user-clearable storage; no unsupported guarantees.
- [Phase 05]: The existing single Linux browser job remains the canonical route; one local emulated comparison does not justify a recurring CI optimization.

### Pending Todos

Complete phase-level verification, security audit, and code review for Phase 5. Preserve the hosted-source and branch-protection limits in the verification record.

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

Last session: 2026-11-11T08:03:06.556Z
Stopped at: Completed 05-03-PLAN.md; phase-level verification pending
Resume file: Phase 05 verification

Next command: `$gsd-verify-work 5 --ws browser-host` — perform phase-level goal verification from the completed plans and current-source acceptance evidence.
Durability: v1.9 evidence is archived under `milestones/`; v2.0 scope and research are recorded in `REQUIREMENTS.md` and `research/v2.0-browser-saves/`; Phase 4 context and three reviewed plans are in `phases/04-browser-battery-save-lifecycle/`. PR #1 remains draft/unmerged, and no product tag or software release was created. The blocked Nesturbator gate remains separate.

## Operator Next Steps

- Run phase-level goal verification, then the planned security audit and code review. No user action is needed.

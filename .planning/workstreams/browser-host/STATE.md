---
gsd_state_version: "1.0"
milestone: v2.1
milestone_name: PAL Playback in the Browser Host
current_phase: 7
current_phase_name: PAL Browser Qualification and Guidance
status: verifying
stopped_at: Completed 07-03-PLAN.md; phase ready for verification
last_updated: "2026-11-12T08:19:28.618Z"
last_activity: 2026-11-12
last_activity_desc: Phase 7 Plan 07-03 complete; final local eight-scenario route passed, independent verification pending
state_head: 66e849cc4421a3a085e802501e1879d82aa8e8b5
progress:
  total_phases: 2
  completed_phases: 1
  total_plans: 6
  completed_plans: 6
  percent: 50
current_plan: 3
---

# Project State

## Project Reference

See: [shared PROJECT.md](../../PROJECT.md), [product direction](../../PRODUCT-ROADMAP.md), [v2.1 requirements](REQUIREMENTS.md), and [v2.1 research](research/v2.1-browser-pal/SUMMARY.md).

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** Phase 7 — PAL Browser Qualification and Guidance

## Current Position

Phase: 7 (PAL Browser Qualification and Guidance) — VERIFYING
Plan: 3 of 3
Status: Phase complete — ready for verification
Last activity: 2026-11-12 — Phase 7 Plan 07-03 complete; final local route passed

Progress: [█████░░░░░] 50%


## Performance Metrics

Phase 6's relocated package, public consumer and pinned-Chrome checks passed. Its final fast contract group passed 303/303 in 13.42 seconds. The focused `host-tracer`, `host-lifecycle`, `host-saves`, and additional `host-content` routes passed. The PAL tracer snapshot predates the final save-only host fix; lifecycle/save/content reports use the final source tree. Goal-backward verification passed all five Phase 6 truths and satisfied BUILD-04/HOST-06/HOST-07/HOST-08. Exact evidence is linked in the [Phase 6 summary](phases/06-multi-profile-browser-consumer/06-03-SUMMARY.md), [focused checks](phases/06-multi-profile-browser-consumer/evidence/06-focused-checks.md), and [verification](phases/06-multi-profile-browser-consumer/06-VERIFICATION.md). Historical v2.0 local evidence passed 274/274 preflight checks and all eight pinned Chrome scenarios on attempt one: 151.783 seconds total, including 151.378 seconds in Docker; scenario execution took 72.669 seconds and overlaps with the Docker timing. See [the archived v2.0 audit](milestones/v2.0-MILESTONE-AUDIT.md). These timings do not establish a current hosted bottleneck or justify another job, cache, shard, retry or timeout change.
Plan 06-03's final fast contract group passed 303/303 in 13.42 seconds. The relocated consumer and pinned Chrome passed the focused `host-tracer`, `host-lifecycle`, `host-saves`, and additional `host-content` routes. The PAL tracer snapshot predates the final save-only host fix; lifecycle/save/content reports use the final source tree. Goal-backward verification passed 5/5 Phase 6 truths and satisfied BUILD-04/HOST-06/HOST-07/HOST-08. Exact source snapshots and preserved reports are in [06-03 focused checks](phases/06-multi-profile-browser-consumer/evidence/06-focused-checks.md) and the [Phase 6 verification](phases/06-multi-profile-browser-consumer/06-VERIFICATION.md).
**Per-Plan Metrics:**

| Plan | Duration | Tasks | Files |
|------|----------|-------|-------|
| Phase 6 P1 | 29 min | 2 tasks | 11 files |
| Phase 6 P2 | 55 min | 2 tasks | 6 files |
| Phase 6 P3 | 141 min | 2 tasks | 8 files |
| Phase 7 P01 | 19min | 2 tasks | 4 files |
| Phase 7 P2 | 42min | 2 tasks | 4 files |
| Phase 07-pal-browser-qualification-and-guidance P03 | 38min | 2 tasks | 6 files |

Phase 7 Plan 07-02 passed the 287-test contract group and the focused relocated-consumer `host-saves` route. The route proves valid v0.11.1 row refusal, real no-save preservation, selected-only deletion, current-build save/readback and reload restore before advance. Exact source/report evidence is linked in the [Plan 07-02 summary](phases/07-pal-browser-qualification-and-guidance/07-02-SUMMARY.md). The final all-scenario route and guidance remain for Plan 07-03.

Phase 7 Plan 07-03 passed the final 307-test contract group and the no-argument eight-scenario browser route on attempt one, after fixing the production report's missing ordered profile set. Exact tested source/tree, final report, timings, and pending hosted/branch-protection boundaries are in [the Plan 07-03 summary](phases/07-pal-browser-qualification-and-guidance/07-03-SUMMARY.md) and [sanitized route evidence](phases/07-pal-browser-qualification-and-guidance/evidence/07-final-route.md). Independent goal-backward phase verification and milestone audit remain next; the hosted gate does not block independent local work.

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
- [Phase 6]: The focused installed-consumer PAL/NTSC and final-source NTSC lifecycle/save routes passed; save acknowledgments are tied to the active store and profile/content identity so Pause cannot discard a committed acknowledgment and stale profile completions remain rejected.
- [Phase 7]: Runtime-selected scenario profiles remain distinct from the package declared profile set.
- [Phase 7]: Require exact NTSC/PAL/NTSC tracer order and one NTSC pair for all other scenarios.
- [Phase 7]: Keep the focused tracer as diagnostic evidence; final all-scenario qualification passed on the exact committed source and is recorded in Plan 07-03 evidence.
- [Phase 7]: Historical row validation uses bare SHA-256 hex for payloadDigest; content identity retains the sha256: prefix.
- [Phase 7]: Selected incompatible-row deletion is proven before current-build persistence; the independent row remains byte-equivalent through save and reload.
- [Phase 07-pal-browser-qualification-and-guidance]: Preserve the installed consumer's exact ordered NTSC/PAL profile/configuration set in every browser report, separately from profiles selected by each scenario.
- [Phase 07-pal-browser-qualification-and-guidance]: Record the exact local browser route as passed while keeping hosted execution pending exact source/ref/workflow binding and branch protection unverified.
- [Phase 07-pal-browser-qualification-and-guidance]: Keep the single browser workflow, dependency surface and pins unchanged because local timing did not establish a recurring hosted CI bottleneck.

### Pending Todos

Phase 6 is verified. Phase 7 Plans 07-01 through 07-03 are executed; final local browser qualification and guidance are recorded on the exact tested source. Run the independent goal-backward phase verifier and milestone audit. Keep hosted CI pending until the exact tested-source/ref/workflow mapping exists; it does not block independent LibFuturo work.

### Blockers/Concerns

- No current-source v2.1 hosted run or authorized exact source/ref/workflow mapping exists; this checkout has no configured Git remote and branch-protection enforcement remains unverified. Preserve hosted status as pending, do not repeat unchanged discovery, and continue local implementation/qualification.
- Phase 6's focused relocated installed-consumer PAL path and final-source NTSC lifecycle/save paths pass locally on pinned Chrome Linux/amd64. Phase 7's exact local all-scenario journey now passes; hosted execution and branch-protection enforcement remain unverified. Storage remains best-effort and user-clearable; crash/power-loss recovery, eviction resistance, private-mode retention and other browsers remain unqualified.
- The accepted single-row-per-content schema does not provide cross-build coexistence or automatic migration; users explicitly delete the incompatible row before a new current-build save can be stored. Plan 07-02 and the final Plan 07-03 route prove that choice sequence locally.
- Machine-state v1.9, core-profiles v1.0 native Linux/hosted gates and the Nesturbator v1.3 release gate remain independent; they do not block the selected browser work.

## Deferred Items

| Category | Item | Status | Deferred At | Milestone |
|----------|------|--------|-------------|-----------|
| Browser expansion | Machine snapshots, extra browsers/targets and advanced rendering/audio | Deferred from v1.9; see [archived requirements](milestones/v1.9-REQUIREMENTS.md) | Scope selection | v1.9 |

## Quick Tasks Completed

| Date | Quick | Result |
|------|-------|--------|
| 2026-11-10 | 261110-ipp | Replaced two stale links into local GSD evidence with a public source link and no private evidence URL. |

## Session Continuity

Last session: 2026-11-12T08:19:28.384Z
Stopped at: Completed 07-03-PLAN.md; phase ready for verification
Resume file: None

Next actor: The orchestrator continues autonomously; no user action is needed for discussion defaults, implementation or automated verification within this milestone.
Next command: `$gsd-autonomous --from 7 --ws browser-host` — run independent goal-backward phase verification and the milestone audit from the recorded local evidence. No plan execution remains; hosted CI stays pending until exact source/ref/workflow authorization exists.
Durability: Phase 6 evidence is preserved. Phase 7 discussion/research, three plans, source audit, guidance, report-wiring fix, final local qualification, and sanitized evidence are recorded. Independent phase verification and milestone audit remain; no user UAT is needed. No software tag or release has been created.

## Operator Next Steps


- Run the independent Phase 7 goal-backward verifier and milestone audit; keep hosted CI pending until the exact authorized source/ref/workflow mapping is available.

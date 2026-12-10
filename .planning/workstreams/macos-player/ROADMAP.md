# Roadmap: libfuturo

## Milestones

- 🚧 **v1.5 Player Repro and Diagnostics** — approved 2026-12-08; Phase 13 complete, Phases 14–15 remain.
- ✅ **v1.4 — Experimental Nesturbator Support in the macOS Player** — completed and archived 2026-12-07. See the [archived roadmap](milestones/v1.4-ROADMAP.md) and [milestone audit](milestones/v1.4-MILESTONE-AUDIT.md).
- ✅ **v1.3 — Linux Profile-Aware Reference Host** — completed and archived 2026-12-06. See the [archived roadmap](milestones/v1.3-ROADMAP.md) and [milestone audit](milestones/v1.3-MILESTONE-AUDIT.md).
- ✅ **v1.2 — Unified macOS Reference Player: GabbaBoy DMG** — completed and archived 2026-11-20. See the [archived roadmap](milestones/v1.2-ROADMAP.md).
- ✅ **v1.1 — A78 Console Select Support** — completed and archived 2026-11-19. See the [archived roadmap](milestones/v1.1-ROADMAP.md).
- ⏸ **v1.0 — Native macOS A78 Dogfood App** — Phase 1 complete. Exact-source and notarization gates remain pending in the [archived roadmap](milestones/v1.0-ROADMAP.md).

## v1.5 — Player Repro and Diagnostics

## Overview

Reproduce a bounded generated NROM session through the installed macOS player using the exact Nesturbator v0.1.20 `nesturbator-ntsc-v1` release profile qualified in Phase 12. Check correctness independently through the relocated public LibFuturo consumer and the installed player. Correlate software timing and selected frames to help investigate reports of lag or jumping, then use the same evidence format for replay, CI failures, and opt-in local player diagnostics. See the [approved requirements](REQUIREMENTS.md) and [due diligence](research/v1.5-player-repro-diagnostics/DUE-DILIGENCE.md).

Use structured events and bounded core-output and app-render frame sequences first. Consider an encoded clip only when a specific reproduced problem calls for it. Use existing platform and host facilities, and consider a third-party codec or logging dependency only when it offers a demonstrated benefit. App-owned capture is the default and works without system screen-recording permission. The milestone's evidence is scoped to the selected macOS profile and generated NROM route. The [out-of-scope list](REQUIREMENTS.md#out-of-scope) records the capture, privacy, platform, and release boundaries.

## Phases

- [x] **Phase 13: Deterministic NES Replay** - Run a repeatable generated input scenario at the relocated public consumer and installed player boundaries. (completed 2026-12-08)
- [x] **Phase 14: Correlated Replay and CI Evidence** - Trace input, advance, audio, and rendering with selected frames and retain useful evidence on CI failure. (completed 2026-12-08)
- [x] **Phase 15: Local Player Diagnostics** - Start and stop an opt-in capture in the installed app, inspect a private local report, and recover partial evidence after an abnormal exit. (completed 2026-12-09)

## Phase Details

### Phase 13: Deterministic NES Replay

**Goal**: A maintainer can reproduce one generated NES input scenario on the installed player and independently verify the result from exact public artifacts.

**Depends on**: Nothing

**Requirements**: RPLY-01, RPLY-02

**Success Criteria** (what must be TRUE):

1. A maintainer can run a bounded input script against the installed macOS player using a project-generated NROM fixture, with fixed input actions tied to known guest advances. The result identifies the installed player build, the exact Nesturbator v0.1.20 release, and `nesturbator-ntsc-v1`. Repeated runs produce the same expected guest outcomes.
2. A fresh consumer using only the relocated public LibFuturo installation and the pinned release runs the same fixture and independently checks expected input effects, video format and stable pixel values, and supported audio format, counts, and signal. Wrong release or output, missing evidence, or reliance on the checkout or build tree fails the check.
3. The installed-player check independently confirms that scripted input reaches the active session, guest progress and software output agree with the fixture's expected checkpoints, and playback ends cleanly. Player evidence identifies the checked app and is independently attributable to that run.
4. A maintainer can supply a profile-specific fixture, script, and expected-result definition and read the resulting evidence through one versioned format. The NES definition supplies its own expected values. An invalid definition or identity mismatch fails explicitly.

**Plans**: 2/2 plans complete

Plans:
**Wave 1**
- [x] 13-01-PLAN.md — Connect the installed player replay to independent package and app evidence.

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 13-02-PLAN.md — Run the same supplied scenario at both boundaries and verify repeatability.

### Phase 14: Correlated Replay and CI Evidence

**Goal**: A maintainer can diagnose a generated replay locally or from CI by correlating sampled input, guest progression, audio submission, and the app's rendering behavior.

**Depends on**: Phase 13

**Requirements**: TIME-01, FRAME-01, CI-01

**Success Criteria** (what must be TRUE):

1. The generated replay report uses bounded monotonic timestamps for input receipt and sampling, advance start and completion, frame and audio output, invalidation, rendering, and audio submission. The maintainer can associate each observed guest frame and advance with relevant host callbacks and distinguish skipped or coalesced rendering callbacks from guest progress.
2. The maintainer can open selected timestamped core-output and app-rendered images or frame sequences from the installed player's replay. Each image identifies its capture boundary and correlates with the report; capture stops at the defined time, frame-count, and size limits. Images help locate discrepancies while the independent fixture checks determine correctness. The report describes software core and app rendering only.
3. The same canonical replay command runs locally and in CI against generated NROM content without requesting screen-recording permission. A deliberate replay failure stays failed and retains compact redacted logs, structured events, and the selected frames recorded before the failure, bound to the checked build and profile. Missing required evidence or an unexpected skip is visible as a failed check.
4. Automated checks reject inconsistent event/frame evidence and confirm the failure artifact contains only the intended diagnostic files. The harness cleans up its own temporary files and app processes after each run while preserving selected evidence.

**Plans**: 2/2 plans complete
- [x] 14-01-PLAN.md
- [x] 14-02-PLAN.md

### Phase 15: Local Player Diagnostics

**Goal**: A user can collect a bounded report from their own playback in the installed macOS player, inspect it locally before deciding to share it, and recover the available evidence if the player exits unexpectedly.

**Depends on**: Phase 14

**Requirements**: DIAG-01, DIAG-02, PRIV-01

**Success Criteria** (what must be TRUE):

1. The installed player provides visible controls to start and stop diagnostics and indicates whether capture is active. Ordinary playback leaves capture off. Stopping or reaching the configured duration, frame-count, or size limit ends capture without another action.
2. The user can create and open a local bundle with a readable summary, versioned machine-readable events, relevant build/core/profile identity, available failure details, and selected core-output and app-rendered frames. It uses the replay timing and frame correlations, with local inspection available before any user-directed sharing.
3. A controlled abnormal exit after recording begins leaves already-written bounded sidecar events that can be read as incomplete session evidence. Recovery is local and best effort, with the available events distinguishable from a completed capture.
4. Automated controls exercise a user-selected test file and inspect successful, failed, and interrupted output. Summaries, logs, sidecars, and artifact metadata omit raw ROM and save bytes, content filenames and paths, content-derived identifiers, credentials, and unrelated machine identifiers. User-selected content is identified generically.
5. The installed-player check confirms explicit opt-in, local output, and cleanup. Diagnostics do not prompt for system screen recording, upload automatically, start a network listener, or continue recording in the background after the session ends.

**Plans**: 4/4 plans complete

Plans:
**Wave 1**
- [x] 15-01-PLAN.md — Production diagnostics writer, observer seam, content digest, and headless end-to-end test.

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 15-03-PLAN.md — Python bundle verifier, bounds, redaction scanner, and contract tests.

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 15-02-PLAN.md — Game-menu toggle, footer state, alerts, reveal, lifecycle finalize, and native test journeys.

**Wave 4** *(blocked on Wave 3 completion)*
- [x] 15-04-PLAN.md — Product-boundary assertions and local diagnostics documentation.

**UI hint**: yes

## Progress

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 13. Deterministic NES Replay | 2/2 | Complete    | 2026-12-08 |
| 14. Correlated Replay and CI Evidence | 2/2 | Complete    | 2026-12-08 |
| 15. Local Player Diagnostics | 4/4 | Complete    | 2026-12-09 |

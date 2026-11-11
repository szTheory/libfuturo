---
gsd_state_version: "1.0"
milestone: v1.9
milestone_name: Muhtari API 8 Linux Qualification
status: planning
last_updated: "2026-11-11T11:12:04.126Z"
last_activity: 2026-11-11
progress:
  total_phases: 0
  completed_phases: 0
  total_plans: 0
  completed_plans: 0
  percent: 0
---

# Project State

## Project Reference

See: [.planning/PROJECT.md](../../PROJECT.md) for shared project context, the [v1.8 roadmap](milestones/v1.8-ROADMAP.md), [requirements](milestones/v1.8-REQUIREMENTS.md), and [audit](milestones/v1.8-MILESTONE-AUDIT.md) for this workstream's latest completed outcome, and the [machine-state knowledge reference](../../notes/machine-state-knowledge.md) for rationale, source maps, alternatives, and future identity boundaries. Earlier milestones remain archived alongside v1.8.

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** v1.9 is selected to qualify the exact Muhtari API 8 battery-backed snapshot route on Linux/x86_64 using released v0.12.0, through source and relocated installed consumers. The Docker feasibility prototype and rationale are recorded in the [machine-state knowledge note](../../notes/machine-state-knowledge.md). This project-owned route proceeds independently of the blocked Nesturbator v1.3 gate and does not wait for a new adopter request.

## Current Position

Phase: Not started (defining requirements)
Plan: —
Status: Defining requirements
Last activity: 2026-11-11 — Milestone v1.9 started


## Performance Metrics

- Completed v1.8: 1 phase, 5 plans, 13 tasks, and 9/9 requirements. The API 8 source and relocated installed routes passed 12/12 and 6/6 tests; the API 7/default-off canonical run passed 40/40 CTests and 51/51 required results. The milestone audit passed with no open artifacts or in-scope debt.
- Independent Quick 261109-ela: focused `host_tracer` passed against retained installed API 7 libraries. A steady timer advance rejected a malformed result before further publication and verified ordered, exactly-once terminal cleanup. It did not rerun canonical qualification or change milestone progress.
- Completed v1.7: 1 phase, 4 plans and 8 tasks; all eight requirements passed with no open audit items. The final canonical local run passed 40/40 CTests and 51/51 required-result validations.
- Historical v1.6: 6 completed plans (Phases 13 and 13.1); 466 min recorded execution time.
- Historical v1.5: 4 completed Phase 12 plans; 116 min recorded execution time.
- Historical v1.4: 4 completed Phase 11 plans in four dependency-ordered waves; 106 min execution time.
- Phase 11 P01: 24 min, 1 task, 6 files.
- Phase 11 P02: 13 min, 2 tasks, 8 files.
- Phase 11 P03: 14 min, 1 task, 3 files.
- Phase 11 P04: 55 min, 1 task, 6 files.

**Per-Plan Metrics:**

| Plan | Duration | Tasks | Files |
|------|----------|-------|-------|
| Phase 12 P01 | 45 min | 2 tasks | 6 files |
| Phase 12 P02 | 26 min | 2 tasks | 4 files |
| Phase 12 P03 | 6 min | 2 tasks | 5 files |
| Phase 12 P04 | 39 min | 3 tasks | 7 files |
| Phase 13 P01 | 35 min | 2 tasks | 7 files |
| Phase 13 P02 | 15min | 2 tasks | 5 files |
| Phase 13 P03 | 20 min | 2 tasks | 4 files |
| Phase 13 P04 | 57 min | 2 tasks | 9 files |
| Phase 13.1 P01 | 327 min | 2 tasks | 19 files |
| Phase 14 P01 | 35 min | 2 tasks | 8 files |
| Phase 14 P02 | 25 min | 2 tasks | 3 files |
| Phase 14 P03 | 60 min | 2 tasks | 6 files |
| Phase 14 P04 | 33 min | 2 tasks | 7 files |
| Phase 15 P01 | 33 min | 3 tasks | 12 files |
| Phase 15 P15-02 | 38min | 2 tasks | 8 files |
| Phase 15 P15-03 | 56min | 3 tasks | 7 files |
| Phase 15 P15-04 | 143min | 3 tasks | 10 files |

## Accumulated Context

### Decisions

#### v1.9 selection — 2026-11-11

- Qualify Muhtari v0.12.0/API 8, exact profile `muhtari-ntsc-v2`, battery-backed configuration, and the existing generated HSC/SaveKey fixture on Linux/x86_64 through both source and relocated installed LibFuturo consumers. Preserve the v1.8 macOS arm64 route as a regression baseline, along with API 7 and default-off behavior.
- The Docker feasibility prototype found that strict C17 hides `clock_gettime` unless the adapter sets the POSIX feature level before system headers; the narrow `_POSIX_C_SOURCE=200809L` patch then passed source 4/4 and relocated-consumer 3/3 checks. Implement and verify the smallest portable source fix, then extend only the route helpers and result validation needed for Linux.
- Add the recurring Linux qualification to a suitable hosted LibFuturo CI job because it enforces the newly accepted platform/profile boundary. The maintainer authorized hosted LibFuturo checks; this checkout currently has no Git remote, so local Docker checks remain the immediate route while hosted execution access is resolved.
- This qualifies one released core/profile/configuration/fixture on Linux. It does not claim broad Linux support, additional profiles or cores, snapshot portability, crash/power-loss recovery, authentication, hardware, release, or publication. Add no production dependency without a concrete need.
- Keep the Nesturbator v1.3 release gate blocked and separate. Do not wait on it before advancing this independently executable machine-state work.

#### v1.8 selection — 2026-11-08

- The maintainer approved PROFILE-01, SNAP-18–22, SAVE-11, QUAL-04, and DOC-04 as one complete Phase 15. Continue from this workstream's completed Phase 14; ignore and do not repair the init resolver's unrelated root v1.2 history. The [v1.8 roadmap archive](milestones/v1.8-ROADMAP.md), [requirements archive](milestones/v1.8-REQUIREMENTS.md), and [audit](milestones/v1.8-MILESTONE-AUDIT.md) own the completed scope; the [research summary](milestones/v1.8-research/SUMMARY.md) preserves prior context.
- Select opt-in `muhtari-ntsc-v2`, Muhtari v0.11.1/source `d58f125297c4d63a7a8108112a5eafff6f53a76a`, API 8/ABI 1/behavior 6/state format 1, one generated battery-backed HSC/SaveKey A78 fixture, and local macOS arm64. Preserve API 7 `muhtari-ntsc-v1` and default-off behavior; keep API 8 packaging separately identified.
- Implement `LIBFUTURO_MUHTARI_API_REVISION` as an explicit 7/8 selector with 7 as the default. Export enabled state, API revision, version and exact source revision in package metadata; retain the logical imported target names and use a separate API 8 build/install prefix.
- API 8 focused runner modes are sampling only. Full qualification requires the registered source and relocated installed A/B result pair with actual artifact identities; this milestone does not add hosted CI.
- Both source and relocated installed consumers must independently prove A's R2 capture, later R3 commit, successful checkpoint close and orderly exit; fresh B's exact identity validation, R3 import before work, R2 restore, independent literal continuation, and refusal preservation. Use B-local generation checks; host-selected R3/acknowledgment change only after an explicit successful commit and exact reopen/readback.
- This is a selected compatibility proof, not independent adopter evidence or state portability. Retain host-owned I/O and orderly-restart-only limits; no hosted CI, hardware, release, publication, sibling-project actions, or NES-gate scope is added. The separate v1.3 gate remains blocked and unchanged.
- Scope and profile ID are settled. Phase planning must select separate exported target/package identifiers and lock the generated fixture/literal replay vector, including the selected pending SaveKey write boundary; these are implementation choices within approved scope, not new milestone decisions.

#### v1.7 selection — 2026-11-07

- The maintainer approved SNAP-14/15/16/17, SAVE-09/10, QUAL-03 and DOC-03. Approved Phase 14 maps all eight exactly once as one complete vertical workflow, including both public consumer routes, refusal controls, save recovery and aligned documentation. At selection, implementation had not begun. Continue numbering after completed Phase 13.1 from the workstream history; do not use or repair the known latest-completed-milestone resolver mismatch.
- Select one exact Nesturbator battery-backed MMC1 route to combine v1.5's same-process battery/save behavior with v1.6's orderly fresh-process restore. This is a maintainer-selected compatibility question, not evidence of an independent adopter or a product-wide priority change.
- Keep Nesturbator `v0.1.12` / source `2338608ab184f040620a30d17756f5e06a42d4e3`, `nesturbator-ntsc-v1`, `nesturbator-default`, generated battery-backed fixture, and local macOS arm64 source plus relocated installed consumers. Process A captures state with older battery bytes, commits a newer host save, closes the checkpoint and exits orderly; Process B imports the selected host save before any positive advance, restores the older snapshot, and preserves the newer host file/ack until an explicit successful host commit.
- Treat `guest_generation` as a per-instance core media-change token. Compare B's own before/after value and exact host-selected payload bytes; do not compare A and B counters or create a guest-derived durable revision ID.
- Keep proof to same-build/profile/configuration/content and orderly restart. Do not claim crash, abrupt-exit, `fsync`, power-loss or post-rename uncertain-readback recovery, other profiles/cores/builds/platforms, ABI/state-format stability, Playstead adoption, or NES v1.3 acceptance.
- User authorization permits hosted LibFuturo tests as needed for this accepted scope; it does not authorize upstream/sibling-project operations, hardware, release, or publication. The v1.3 NES release gate remains separate.

#### v1.6

- Select battery-free fresh-process snapshot restore after orderly shutdown/start. One Phase 13 owns SNAP-09–13, QUAL-02, and DOC-02, including identity, continuation, refusals, both consumer routes, and contract/profile documentation.
- Retain Nesturbator `v0.1.12` / source `2338608ab184f040620a30d17756f5e06a42d4e3`, profile `nesturbator-ntsc-v1`, configuration `nesturbator-default`, generated battery-free content, and local macOS arm64 source plus relocated installed LibFuturo consumers.
- Process A captures caller-owned bytes, successfully writes/closes a host checkpoint, and exits orderly before Process B starts, reopens/verifies the bytes, loads exact matching content/configuration/builds in a fresh instance, and restores. The host owns file I/O; no crash/power-loss durability is claimed.
- Bind envelope version, exact LibFuturo/core builds, native state format, profile, effective configuration/options, and exact content digest. The per-instance successful-load epoch is not stable identity. Both consumer routes require independent literal frame/tick/video/audio continuation and refusal-preservation checks, including different same-length content.
- At v1.6 selection, battery-backed restart, cross-build/core/platform portability, Playstead adoption, and shared ABI/signature/state-format standardization were outside scope; v1.3 and the HOST-05 follow-up were recorded as Immediate, with Muhtari API 8 Mid absent a named adopter need. Later Quick records completed the HOST-05 metadata guard and focused steady-advance refusal/cleanup proof. v1.8 then qualified one exact Muhtari API 8 route. Current ordering and evidence limits are reconciled in [PRODUCT-ROADMAP.md](../../PRODUCT-ROADMAP.md#independent-libfuturo-follow-ups).

#### v1.5

- Select battery-backed snapshot restore and host save-revision recovery before fresh-process restore or Muhtari API 8 requalification. One Phase 12 owns SNAP-06–08, SAVE-07–08, QUAL-01, and DOC-01 as a complete consumer workflow.
- Use immutable Nesturbator release `v0.1.12` / source commit `2338608ab184f040620a30d17756f5e06a42d4e3`, profile `nesturbator-ntsc-v1`, configuration `nesturbator-default`, generated battery-backed MMC1 content, and local macOS arm64 source plus relocated installed LibFuturo consumers.
- Retain the same-process, same-live-instance, same-successful-load-session limit. The existing per-instance epoch guards stale loads; it is not a unique process or content identity and does not qualify restart/cross-instance restore.
- Treat restored battery RAM, guest media generation, and host durable revision separately. Preserve the acknowledged host revision through restore and a failed replacement commit; qualify support only after successful restore, media-copy, failure recovery, and distinct-revision commit evidence pass together.
- Reuse the targeted due diligence already performed. The [living knowledge reference](../../notes/machine-state-knowledge.md) retains facts, rationale, alternatives and update triggers. Future API semantic alignment remains a recommendation; no shared signatures, ABI, or state format are frozen without demonstrated adapter friction.

#### Retained v1.4 history

- Use exact Nesturbator pin `2338608ab184f040620a30d17756f5e06a42d4e3`, profile `nesturbator-ntsc-v1`, configuration `nesturbator-default`, and the generated battery-free NROM fixture.
- Prove capture/restore in one process and the same live instance; bind identity and reject invalid state before mutation.
- Reuse prior research; skip broad milestone research. One Phase 11 owns SNAP-01–05 as a complete public-consumer workflow.
- Bind snapshots to a private per-instance `uint64_t` successful-load epoch; do not advance it after failed loads, and reject a load before native mutation if the epoch is exhausted. Reuse the existing single relocated `--save-restart` stage for snapshot and save evidence.
- Battery-backed restore/media-generation behavior, durable files/restart, portability, hosted CI, upstream work, and candidate qualification were outside v1.4.
- [Phase 11]: Snapshot support is limited to the qualified Nesturbator NULL-configuration route and battery-free loaded content. — This keeps the first public promise aligned with the exact qualified real-core path and avoids persistent-media restore effects.
- [Phase 11]: The envelope binds native state to profile, configuration, build, state format, content extent, and the successful-load epoch of the same live instance. — The identity fields let the adapter reject mismatched bytes before native restore without claiming authentication or portability.
- [Phase 11]: The successful-load epoch is private adapter state and rejects further loads at UINT64_MAX before calling the native core. — The boundary check prevents epoch wrap from making an older checkpoint appear to belong to a new load session.
- [Phase 11]: A private test-build counter distinguishes envelope preflight refusals from calls to Nesturbator's native state loader. — The consumer can prove malformed envelopes stop before native restore while valid-but-corrupt native payloads reach the native validator.
- [Phase 11]: A generated battery-free NROM with CHR RAM is used to test the stale-capacity check after reload. — Its native snapshot extent is larger than the existing CHR-ROM fixture, so the old queried extent becomes observably short.
- [Phase 11]: Snapshot ownership, exact statuses, and same-instance limits are now stated consistently in the public header, shared contract, and Nesturbator profile. — Consumers need the same observable contract at the declaration, normative, and profile-specific boundaries.
- [Phase 11]: Keep the installed snapshot proof inside the existing save/restart relocation route and bind its marker to the moved package artifacts. — This gives the downstream public API a second consumer proof while retaining one relocation staging and reporting pipeline.
- [Phase 12]: The shared media generation is profile-defined; only the exact Nesturbator route specifies its changed-byte and identical-byte restore deltas. — The same public contract serves cores with different media-change semantics, while this pin has tested exact restore effects.
- [Phase 12]: A battery restore changes machine and profile-defined media state, but host durable acknowledgments remain host-owned and advance only after exact reopen and verification. — The consumer must preserve the previously selected save through restore and the tested pre-rename staging failure.
- [Phase 13]: Keep checkpoint hashing in the host supervisor for the installed route. — The installed consumer exercises only the public API and verifies checkpoint length; the shared supervisor independently hashes bytes before and after Process B without adding a private crypto dependency.
- [Phase 13]: Only the source consumer uses the private restore-attempt counter; the installed consumer reports public status and literal continuation without attributing an internal guard.
- [Phase 13]: The same-length content negative control changes one CHR byte in the generated battery-free NROM fixture and confirms the selected profile/configuration still loads it.
- [Phase 13]: Bind the installed fresh-process executable hash to its route-specific report field. — The general relocation consumer is a separate executable and is not the Process B artifact.
- [Phase 13.1]: Require LF_OK and exactly 1U support at each actual A/B process entry before any snapshot operation.
- [Phase 13.1]: Keep the cross-process exception limited to the exact battery-free Nesturbator route; battery-backed restore remains same-instance only.
- [Phase 13.1]: Treat the actual-handler installed variant as diagnostic coverage; only the moved-package consumer run qualifies the installed boundary.
- [Phase 14]: Plan 14-01 retained the exact generated MMC1 fixture and existing adapter eligibility; no adapter or public contract change was needed.
- [Phase 14]: Fresh Process B captures its own refusal baseline after accepting A’s checkpoint, so identity and generation checks stay receiver-local.
- [Phase 14]: The installed A/B and wrong-oracle handlers stay in the separate relocated consumer and use public lf_* calls only.
- [Phase 14]: Outer relocation evidence uses supervisor success events because the supervisor validates exact child markers while capturing child output privately.
- [Phase 14]: Require distinct source and moved-installed battery A/B result rows with current route-specific report and artifact identities.
- [Phase 14]: Keep exact replay literals, receiver-local refusal generation, fixture identity and ordered process lifecycle as validator requirements.
- [Phase 14]: Keep battery supervisor failures fail-closed for close, child exit, timeout, cancellation, import and restore milestones.
- [Phase 14]: Document only the exact pinned Nesturbator battery MMC1 route as an orderly fresh-process exception; retain ordinary same-instance/session behavior elsewhere.
- [Phase 14]: Require separate current source and relocated installed consumer identities and results for qualification.
- [Phase 14]: Agent-run local checks provide sufficient behavior feedback; no maintainer UAT is required for this plan.

### Pending Todos

Define and map the selected v1.9 Linux qualification requirements and roadmap. No v1.9 implementation work has started.

### Blockers/Concerns

- v1.8 is complete and audited: all nine requirements, source/installed routes, and final documentation passed for the selected local macOS arm64 scope. Its explicit crash, power-loss, authentication, portability, and release limits remain exclusions, not open milestone debt.
- The v1.9 Linux route is selected and locally feasible, but hosted execution remains to be established; this checkout has no configured Git remote. This does not block implementation or local Docker qualification.
- No Phase 11 blockers remain. Its final reports bind the local macOS arm64 evidence to source commit `f78aed302aac43c525abd640473129e67aef34e0`; `source_worktree=dirty` reflects preserved pre-existing untracked user files.
- The separate v1.3 release gate in `nes-through-libfuturo` remains blocked on its release-bound package receipt and qualification evidence. v1.5 does not remove that gate or qualify the reported candidate; its v0.1.12 source route is not a substitute for the gameplay package/profile/scenario receipt.
- v1.4 is archived with its passing audit and local macOS arm64 evidence. This does not authorize changes to the separate v1.3 release gate.
- Battery-backed snapshot qualification passed for the exact generated MMC1 fixture route on local macOS arm64. Other battery layouts and targets remain unqualified.
- The v1.5 audit passed 7/7 requirements, 4/4 integration paths, and 4/4 end-to-end flows. Its source identity covers the tracked diff rather than the full tree; the recorded check found no preserved untracked files under `src`, `include`, `tests`, `cmake`, or `scripts`.
- Authorization update (2026-11-07): hosted LibFuturo tests may be run as needed for the accepted v1.7 machine-state scope; the historical one-dispatch approval is not a current run-count cap. No upstream/sibling-project operations, hardware, release, or publication is authorized. The separate v1.3 NES gate remains blocked and unchanged.
- The initial sandboxed `./scripts/check.sh` attempt failed before playback because the workspace sandbox hid registered AudioToolbox components. An unchanged canonical run with the required system component access passed installed host timing/audio and playback, the battery routes, 35/35 CTests, and 42/42 required results. No tests were skipped or weakened.
- The Phase 13 canonical check passed on local macOS arm64 with host audio access against source commit `58f51b0ca04238ceacb870cbd99871ef84cb1988`: 37/37 CTests and 46/46 required results, including the source and relocated installed fresh-process routes. Phase-goal verification passed 17/17 must-haves; hosted CI, other targets, abrupt termination, `fsync`, and power-loss durability remain unqualified.

### Roadmap Evolution

- Phase 15 added for v1.8: one complete Muhtari API 8 battery-backed fresh-process snapshot proof, with all nine requirements mapped once.
- v1.8 completed and archived on 2026-11-09; the audit passed all nine requirements and both source/installed end-to-end flows.
- Machine-state v1.9 selected on 2026-11-11 to qualify the same API 8 profile on Linux/x86_64 using Muhtari v0.12.0; the concrete portability defect and passing Docker prototype are documented in the living knowledge note.
- Phase 13.1 inserted after Phase 13: Close v1.6 audit gaps: fresh-process snapshot contract and capability checks (URGENT)

## Session Continuity

**Last session:** 2026-11-09T16:19:29Z
**Stopped At:** v1.9 selected; defining requirements for the Linux/API 8 qualification.
**Next actor:** OpenGSD continues machine-state v1.9. The separate Nesturbator gate is not a prerequisite.
**Next command:** `$gsd-autonomous --ws machine-state` after the v1.9 roadmap is committed — discuss, plan, execute, and verify the selected phase without a manual acknowledgment loop.
**Resume File:** .planning/notes/machine-state-knowledge.md

The v1.8 evidence and audit remain archived and committed. The v1.9 goal is the exact Linux qualification route above; no upstream operations, hardware run, software release, or publication is in scope.

## Operator Next Steps





- Continue the selected machine-state v1.9 qualification; do not wait for an adopter request or the independent Nesturbator gate.

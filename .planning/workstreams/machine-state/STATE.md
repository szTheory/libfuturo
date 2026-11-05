---
gsd_state_version: "1.0"
milestone: v1.5
milestone_name: Battery-Backed Snapshot and Save Recovery
current_phase: 12
current_phase_name: Battery-Backed Snapshot and Save Recovery
current_plan: 4
status: executing
stopped_at: Phase 12 plan 12-04 final canonical gate failed in installed_macos_host/host_timing
last_updated: "2026-11-05T22:51:04Z"
last_activity: 2026-11-05
last_activity_desc: Phase 12 battery routes and report controls pass; final canonical host gate remains open
state_head: 749c725fc3549b12776861a81b655a41fdf4aef4
progress:
  total_phases: 1
  completed_phases: 0
  total_plans: 4
  completed_plans: 3
  percent: 0
---

# Project State

## Project Reference

See: [.planning/PROJECT.md](../../PROJECT.md) for shared project context, [v1.5 requirements](REQUIREMENTS.md) and [roadmap](ROADMAP.md) for this workstream's selected outcome, and the [machine-state knowledge reference](../../notes/machine-state-knowledge.md) for the rationale, source map, alternatives, and future identity boundaries. The [v1.4 requirements archive](milestones/v1.4-REQUIREMENTS.md) retains the completed baseline.

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** Phase 12 — Battery-Backed Snapshot and Save Recovery

## Current Position

Phase: 12 (Battery-Backed Snapshot and Save Recovery) — EXECUTING
Current Plan: 4
Total Plans in Phase: 4
Plans: 4 (dependency-ordered across four waves)
Status: Ready to execute
Last activity: 2026-11-05 — P04 battery routes and validator controls pass; canonical host timing gate remains open

Progress: [░░░░░░░░░░] 0%

## Performance Metrics

- Current milestone plans completed: 1
- Historical v1.4: 4 completed Phase 11 plans in four dependency-ordered waves; 106 min execution time.
- Phase 11 P01: 24 min, 1 task, 6 files.
- Phase 11 P02: 13 min, 2 tasks, 8 files.
- Phase 11 P03: 14 min, 1 task, 3 files.
- Phase 11 P04: 55 min, 1 task, 6 files.

**Per-Plan Metrics:**

| Plan | Duration | Tasks | Files |
|------|----------|-------|-------|
| Phase 12 P01 | 45 min | 2 tasks | 6 files |
| Phase 12 P2 | 26min | 2 tasks | 4 files |
| Phase 12 P3 | 6min | 2 tasks | 5 files |

## Accumulated Context

### Decisions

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

### Pending Todos

- Phase 12 plans 12-01 through 12-03 are complete. Plan 12-04 implementation is committed and its focused source, installed, and report-validator checks pass; final canonical qualification remains incomplete.
- Resume `$gsd-execute-phase 12 --ws machine-state` after resolving the installed host timing failure described below. Do not rerun the full canonical route until its CoreAudio failure cause has a cause-specific correction.
- No remaining v1.4 tasks. The milestone roadmap, requirements, audit, and Phase 11 records are archived under milestones/.

### Blockers/Concerns

- No Phase 11 blockers remain. Its final reports bind the local macOS arm64 evidence to source commit `f78aed302aac43c525abd640473129e67aef34e0`; `source_worktree=dirty` reflects preserved pre-existing untracked user files.
- v1.3 Phase 9 remains blocked on release-bound receipt and qualification evidence in `nes-through-libfuturo`. v1.5 does not remove that gate or qualify the reported candidate; its v0.1.12 source route is not a substitute for the gameplay package/profile/scenario receipt.
- v1.4 is archived with its passing audit and local macOS arm64 evidence. This does not authorize changes to the separate v1.3 release gate.
- Battery-backed snapshots remain unqualified until the Phase 12 source/installed evidence and public contract pass together. Plan 12-01 implementation and focused checks now pass; plan 12-04 owns final qualification.
- Hosted allowance remains spent. No sibling-repository changes/runs, hosted CI, hardware, release, or publication is authorized; existing external stops remain in force.
- The Phase 12 `./scripts/check.sh` run failed at `installed_macos_host/host_timing`: AVFAudio threw `required condition is false: comp != nullptr` during `AVAudioPlayerNode` construction in `run_audio_close_history`, before playback. The host stage therefore produced no required success report. Battery source and installed consumer rows passed independently. Do not retry the full route until the host failure cause receives a cause-specific correction; QUAL-01 and Phase 12 completion remain pending.

## Session Continuity

**Last session:** 2026-11-05T22:51:04Z
**Stopped At:** Phase 12 plan 12-04 final canonical gate failed in installed_macos_host/host_timing
**Next actor:** Maintainer (resolve the host timing failure cause, then resume Phase 12)
**Next command:** $gsd-execute-phase 12 --ws machine-state — resume plan 12-04's final canonical validation and phase gates after a cause-specific host correction.
**Resume File:** .planning/workstreams/machine-state/phases/12-battery-backed-snapshot-and-save-recovery/12-04-HANDOFF.md

## Operator Next Steps

- Resolve the AVAudioPlayerNode construction failure, then run $gsd-execute-phase 12 --ws machine-state to finish Phase 12 qualification.

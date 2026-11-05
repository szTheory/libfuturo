---
gsd_state_version: "1.0"
milestone: v1.4
milestone_name: In-Process Machine-State Contract Proof
status: Awaiting next milestone
stopped_at: Milestone v1.4 complete — next milestone not selected
last_updated: "2026-11-05T16:59:13.189Z"
last_activity: 2026-11-05
last_activity_desc: Milestone v1.4 completed and archived
state_head: f1fa01e7c1215c8766d314128e5d9107a8b42ac0
progress:
  total_phases: 1
  completed_phases: 1
  total_plans: 4
  completed_plans: 4
  percent: 100
current_phase: 11
---

# Project State

## Project Reference

See: [.planning/PROJECT.md](../../PROJECT.md) for shared project context and the [v1.4 requirements archive](milestones/v1.4-REQUIREMENTS.md) for this workstream's completed scope. A fresh REQUIREMENTS.md will be created when the next milestone is defined.

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** v1.4 archived; choose and define the next milestone for machine-state when authorized.

## Current Position

Phase: Milestone v1.4 complete
Plan: —
Status: Awaiting next milestone
Last activity: 2026-11-05 — Milestone v1.4 completed and archived

## Performance Metrics

- Total plans completed: 4
- Execution time: 106 min
- Phase 11 plans: 4, arranged in four dependency-ordered waves

**Per-Plan Metrics:**

| Plan | Duration | Tasks | Files |
|------|----------|-------|-------|
| Phase 11 P01 | 24 | 1 tasks | 6 files |
| Phase 11 P02 | 13 | 2 tasks | 8 files |
| Phase 11 P03 | 14min | 1 tasks | 3 files |
| Phase 11 P04 | 55 min | 1 task | 6 files |

## Accumulated Context

### Decisions

- Use exact Nesturbator pin `2338608ab184f040620a30d17756f5e06a42d4e3`, profile `nesturbator-ntsc-v1`, configuration `nesturbator-default`, and the generated battery-free NROM fixture.
- Prove capture/restore in one process and the same live instance; bind identity and reject invalid state before mutation.
- Reuse prior research; skip broad milestone research. One Phase 11 owns SNAP-01–05 as a complete public-consumer workflow.
- Bind snapshots to a private per-instance `uint64_t` successful-load epoch; do not advance it after failed loads, and reject a load before native mutation if the epoch is exhausted. Reuse the existing single relocated `--save-restart` stage for snapshot and save evidence.
- Battery-backed restore/media-generation behavior, durable files/restart, portability, hosted CI, upstream work, and candidate qualification remain outside this milestone.
- [Phase 11]: Snapshot support is limited to the qualified Nesturbator NULL-configuration route and battery-free loaded content. — This keeps the first public promise aligned with the exact qualified real-core path and avoids persistent-media restore effects.
- [Phase 11]: The envelope binds native state to profile, configuration, build, state format, content extent, and the successful-load epoch of the same live instance. — The identity fields let the adapter reject mismatched bytes before native restore without claiming authentication or portability.
- [Phase 11]: The successful-load epoch is private adapter state and rejects further loads at UINT64_MAX before calling the native core. — The boundary check prevents epoch wrap from making an older checkpoint appear to belong to a new load session.
- [Phase 11]: A private test-build counter distinguishes envelope preflight refusals from calls to Nesturbator's native state loader. — The consumer can prove malformed envelopes stop before native restore while valid-but-corrupt native payloads reach the native validator.
- [Phase 11]: A generated battery-free NROM with CHR RAM is used to test the stale-capacity check after reload. — Its native snapshot extent is larger than the existing CHR-ROM fixture, so the old queried extent becomes observably short.
- [Phase 11]: Snapshot ownership, exact statuses, and same-instance limits are now stated consistently in the public header, shared contract, and Nesturbator profile. — Consumers need the same observable contract at the declaration, normative, and profile-specific boundaries.
- [Phase 11]: Keep the installed snapshot proof inside the existing save/restart relocation route and bind its marker to the moved package artifacts. — This gives the downstream public API a second consumer proof while retaining one relocation staging and reporting pipeline.

### Pending Todos

- No remaining v1.4 tasks. The milestone roadmap, requirements, audit, and Phase 11 records are archived under milestones/.

### Blockers/Concerns

- No Phase 11 blockers remain. Its final reports bind the local macOS arm64 evidence to source commit `f78aed302aac43c525abd640473129e67aef34e0`; `source_worktree=dirty` reflects preserved pre-existing untracked user files.
- v1.3 Phase 9 remains blocked on release-bound receipt and qualification evidence in `nes-through-libfuturo`. v1.4 does not remove that gate or qualify the reported candidate.
- v1.4 is archived with its passing audit and local macOS arm64 evidence. This does not authorize changes to the separate v1.3 release gate.

## Session Continuity

**Last session:** 2026-11-05T16:40:29.412Z
**Stopped At:** v1.4 complete — no next milestone selected for machine-state
**Next actor:** Maintainer
**Next command:** $gsd-new-milestone --ws machine-state — define the next milestone for this workstream if desired.
**Resume File:** milestones/v1.4-MILESTONE-AUDIT.md

## Operator Next Steps

- Define the next machine-state milestone with $gsd-new-milestone --ws machine-state if desired.

---
gsd_state_version: "1.0"
milestone: v1.9
milestone_name: Muhtari API 8 Linux Qualification
status: planning
last_updated: "2026-11-11T11:18:05Z"
last_activity: 2026-11-11
progress:
  total_phases: 1
  completed_phases: 0
  total_plans: 0
  completed_plans: 0
  percent: 0
---

# Project State

## Project Reference

See: [shared project context](../../PROJECT.md), [active roadmap](ROADMAP.md), [requirements](REQUIREMENTS.md), and [machine-state knowledge](../../notes/machine-state-knowledge.md). Completed milestone decisions and evidence live in [MILESTONES.md](MILESTONES.md) and the [v1.8 archive](milestones/v1.8-ROADMAP.md), [requirements](milestones/v1.8-REQUIREMENTS.md), and [audit](milestones/v1.8-MILESTONE-AUDIT.md).

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** Phase 16 — qualify the exact Muhtari v0.12.0/API 8 battery-backed snapshot route on Linux/x86_64 through source and relocated installed consumers, with recurring CI and retained compatibility regressions.

## Current Position

Phase: 16 of 16 (Muhtari API 8 Linux Qualification; 1 phase in active milestone)
Plan: Not started (TBD during phase planning)
Status: Ready for Phase 16 discussion and planning
Last activity: 2026-11-11 — v1.9 roadmap created; all seven requirements mapped once to Phase 16. No implementation or product qualification has started.

Progress: [░░░░░░░░░░] 0%

## Performance Metrics

- Active v1.9: 0 completed phases; 0 planned/completed executable plans; no execution duration yet.
- Completed v1.8: 1 phase, 5 plans, 13 tasks and 9/9 requirements; source and installed API 8 suites passed at their recorded macOS arm64 identity. The audit found no in-scope gaps.
- Earlier completed milestones: v1.4 (4 plans), v1.5 (4), v1.6 (6 including Phase 13.1), and v1.7 (4). Historical timing and per-plan evidence remain in their archived summaries and milestone records.
- Independent Quick 261109-ela closed the API 7 steady-advance metadata refusal/cleanup gap; it did not requalify a canonical route or change milestone progress.

## Accumulated Context

### Decisions

- v1.9 has one complete vertical Phase 16, continuing after completed Phase 15. Ignore the known init resolver's stale root v1.2 latest-completed value; do not rewrite unrelated workstream history.
- Select Muhtari v0.12.0/source `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a`, API 8/ABI 1/behavior 6/state format 1, `muhtari-ntsc-v2`, `muhtari-ntsc-battery-diagnostic`, and the existing generated HSC/SaveKey fixture and literal replay vector. Linux/x86_64 uses the feasibility-proven Ubuntu 24.04 environment; retain macOS arm64 API 8 at the same new identity plus API 7/default-off regressions.
- Reuse the Docker feasibility result: strict C17 needed POSIX declarations before system headers; a temporary `_POSIX_C_SOURCE=200809L` correction passed the sampled source and relocated-consumer checks. Implement the smallest portable correction and only necessary route/evidence helpers; the prototype is not product qualification.
- Keep `./scripts/check-muhtari-api8.sh` without arguments as the complete local/CI API 8 route and `./scripts/check.sh` as the API 7/default-off macOS regression. Focus modes sample only. No scenario retry, duplicate broad research or new production dependency is required.
- Hosts retain checkpoint/save I/O and durable acknowledgment. A captures R2 then commits R3 and exits orderly; fresh B imports R3 before work, restores R2 and preserves host R3 through refusals/pre-rename failure until explicit successful commit and exact reopen/readback. Generation checks are receiver-local.
- Standing authorization covers in-scope implementation, agent-run verification, review and recurring hosted LibFuturo CI. No sibling operations, hardware, broader support/portability/durability/authentication claim, software tag, release or publication is selected.

### Pending Todos

- Discuss Phase 16 using the accepted scope and existing evidence, then create executable plans and continue authorized implementation and verification.
- Establish the authorized LibFuturo GitHub execution path for recurring Linux CI. Local Docker implementation and qualification can proceed independently; do not ask the maintainer to reproduce automated checks.

### Blockers/Concerns

- No configured Git remote exists in this checkout. CI-01 cannot be accepted without an actual passing authorized hosted run; record hosted execution as pending until access is established. This does not block local implementation or Docker checks.
- The separate Nesturbator v1.3 gameplay route remains blocked on its own release-bound receipt and qualification evidence. It is not a prerequisite for Phase 16 and no stop is lifted here.
- v1.8 is completed and audited only at its recorded Muhtari v0.11.1/local macOS arm64 identity. The v0.12.0 macOS regression and full Linux source/installed route remain unrun product checks until Phase 16 executes.
- Native cores remain trusted in-process. Orderly restart evidence does not establish crash containment, abrupt-exit/power-loss recovery, uncertain post-rename recovery, authentication or portable snapshots.

## Deferred Items

Historical scope exclusions remain exclusions, not open v1.9 debt. Additional profiles/cores/architectures, broader OS support, cross-build snapshot portability, stronger durability, hardware and releases require separate accepted scope and evidence; see the [knowledge reference](../../notes/machine-state-knowledge.md).

## Session Continuity

**Last session:** 2026-11-11T11:18:05Z
**Stopped At:** v1.9 roadmap and requirement traceability created; Phase 16 has not started.
**Next actor:** OpenGSD continues the selected machine-state work; no routine acknowledgment or maintainer-run UAT is needed.
**Next command:** `$gsd-autonomous --ws machine-state` — discuss, plan, execute and verify Phase 16 within the accepted scope; preserve the hosted access gate if unresolved.
**Resume File:** .planning/notes/machine-state-knowledge.md

Roadmap, state and traceability are preserved on disk. The orchestrator owns review and commit; this roadmapping task makes no implementation, product-test or hosted-CI completion claim.

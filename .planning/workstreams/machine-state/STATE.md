---
gsd_state_version: "1.0"
milestone: v1.9
milestone_name: Muhtari API 8 Linux Qualification
current_phase: 16
current_phase_name: Muhtari API 8 Linux Qualification
status: executing
stopped_at: Completed 16-03-PLAN.md; Plan 16-04 next
last_updated: "2026-11-11T14:59:56.293Z"
last_activity: 2026-11-11
last_activity_desc: Plan 16-03 workflow contract and scoped native guidance completed; hosted and full-route qualification remain with Plan 16-04.
state_head: 87811d55cd96fac0d837eb0d28df30bbc7ae4a0f
progress:
  total_phases: 1
  completed_phases: 0
  total_plans: 4
  completed_plans: 3
  percent: 0
---

# Project State

## Project Reference

See: [shared project context](../../PROJECT.md), [active roadmap](ROADMAP.md), [requirements](REQUIREMENTS.md), and [machine-state knowledge](../../notes/machine-state-knowledge.md). Completed milestone decisions and evidence live in [MILESTONES.md](MILESTONES.md) and the [v1.8 archive](milestones/v1.8-ROADMAP.md), [requirements](milestones/v1.8-REQUIREMENTS.md), and [audit](milestones/v1.8-MILESTONE-AUDIT.md).

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** Phase 16 — Muhtari API 8 Linux Qualification

## Current Position

Phase: 16 (Muhtari API 8 Linux Qualification) — EXECUTING
Plan: 4 of 4
Status: Ready to execute
Last activity: 2026-11-11 — Plan 16-03 completed; Plan 16-04 owns full-route and hosted qualification.

Progress: [░░░░░░░░░░] 0%

## Performance Metrics

- Active v1.9: 0 completed phases; 0 planned/completed executable plans; no execution duration yet.
- Completed v1.8: 1 phase, 5 plans, 13 tasks and 9/9 requirements; source and installed API 8 suites passed at their recorded macOS arm64 identity. The audit found no in-scope gaps.
- Earlier completed milestones: v1.4 (4 plans), v1.5 (4), v1.6 (6 including Phase 13.1), and v1.7 (4). Historical timing and per-plan evidence remain in their archived summaries and milestone records.
- Independent Quick 261109-ela closed the API 7 steady-advance metadata refusal/cleanup gap; it did not requalify a canonical route or change milestone progress.

**Per-Plan Metrics:**

| Plan | Duration | Tasks | Files |
|------|----------|-------|-------|
| Phase 16 P02 | 38min | 2 tasks | 6 files |
| Phase 16 P03 | 21min | 2 tasks | 7 files |

## Accumulated Context

### Decisions

- v1.9 has one complete vertical Phase 16, continuing after completed Phase 15. Ignore the known init resolver's stale root v1.2 latest-completed value; do not rewrite unrelated workstream history.
- Select Muhtari v0.12.0/source `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a`, API 8/ABI 1/behavior 6/state format 1, `muhtari-ntsc-v2`, `muhtari-ntsc-battery-diagnostic`, and the existing generated HSC/SaveKey fixture and literal replay vector. Linux/x86_64 uses the feasibility-proven Ubuntu 24.04 environment; retain macOS arm64 API 8 at the same new identity plus API 7/default-off regressions.
- Reuse the Docker feasibility result: strict C17 needed POSIX declarations before system headers; a temporary `_POSIX_C_SOURCE=200809L` correction passed the sampled source and relocated-consumer checks. Implement the smallest portable correction and only necessary route/evidence helpers; the prototype is not product qualification.
- Phase 16 discussion selected a Linux-only file-scope feature macro before all headers, a dedicated single-job API 8 Linux workflow, pinned checkout/read-only permissions, and the existing full literal/refusal oracles. The comparison of alternatives and primary references are preserved in [16-DISCUSSION-LOG.md](phases/16-muhtari-api-8-linux-qualification/16-DISCUSSION-LOG.md) and [16-CONTEXT.md](phases/16-muhtari-api-8-linux-qualification/16-CONTEXT.md).
- Keep `./scripts/check-muhtari-api8.sh` without arguments as the complete local/CI API 8 route and `./scripts/check.sh` as the API 7/default-off macOS regression. Focus modes sample only. No scenario retry, duplicate broad research or new production dependency is required.
- Hosts retain checkpoint/save I/O and durable acknowledgment. A captures R2 then commits R3 and exits orderly; fresh B imports R3 before work, restores R2 and preserves host R3 through refusals/pre-rename failure until explicit successful commit and exact reopen/readback. Generation checks are receiver-local.
- Standing authorization covers in-scope implementation, agent-run verification, review and recurring hosted LibFuturo CI. No sibling operations, hardware, broader support/portability/durability/authentication claim, software tag, release or publication is selected.
- [Phase 16]: Only native Darwin/arm64 and Linux/x86_64 pairs pinned to Muhtari v0.12.0 are admissible.
- [Phase 16]: Validator acceptance requires complete JUnit execution facts and source/installed artifact agreement; smoke fixtures are not product qualification.
- [Phase 16]: Validator pairs require equal core archive digests and fixture/lifecycle claims matching each route's hashed CTest log.
- [Phase 16]: Archive report references must match the exact source-build or moved-prefix artifacts; installed package configs stay under the moved prefix, and symlink-backed evidence paths are rejected.
- [Phase 16]: The recurring API 8 Linux job accepts only the unfiltered canonical command in one least-privilege Ubuntu 24.04 job.
- [Phase 16]: Native support guidance records the selected v0.12.0 route and keeps browser v0.11.1 evidence separate and explicit about pending qualification.

### Pending Todos

- Continue authorized Phase 16 implementation, review and verification through the remaining plans.
- Run the exact-source Linux workflow through the existing authorized GitHub repository/PR path in Plan 16-04; prior browser-host runs are not Linux API 8 evidence.

### Blockers/Concerns

- CI-01 remains pending until a passing exact-source hosted Linux run. Plan 16-04 owns that run through the existing GitHub repository/PR trigger path; no hosted result is claimed here.
- The separate Nesturbator v1.3 gameplay route remains blocked on its own release-bound receipt and qualification evidence. It is not a prerequisite for Phase 16 and no stop is lifted here.
- v1.8 is completed and audited only at its recorded Muhtari v0.11.1/local macOS arm64 identity. The v0.12.0 full source/installed routes and API 7 regression remain unrun product checks for Plan 16-04.
- Native cores remain trusted in-process. Orderly restart evidence does not establish crash containment, abrupt-exit/power-loss recovery, uncertain post-rename recovery, authentication or portable snapshots.

## Deferred Items

Historical scope exclusions remain exclusions, not open v1.9 debt. Additional profiles/cores/architectures, broader OS support, cross-build snapshot portability, stronger durability, hardware and releases require separate accepted scope and evidence; see the [knowledge reference](../../notes/machine-state-knowledge.md).

## Session Continuity

**Last session:** 2026-11-11T14:59:56.245Z
**Stopped At:** Completed 16-03-PLAN.md; Plan 16-04 next
**Next actor:** Root performs the independent Plan 16-03 review, then OpenGSD executes Plan 16-04; no maintainer-run UAT is needed.
**Next command:** `$gsd-execute-phase 16 --ws machine-state --auto` — run Plan 16-04's full source/installed acceptance and exact-source hosted Linux qualification.
**Resume File:** .planning/workstreams/machine-state/phases/16-muhtari-api-8-linux-qualification/16-04-PLAN.md

The Phase 16 context and discussion log preserve the fan-out results, choices, tradeoffs and primary references. Plan 16-03's workflow contract and scoped guidance are committed; full v0.12.0 source/installed acceptance and hosted Linux qualification remain pending in Plan 16-04.

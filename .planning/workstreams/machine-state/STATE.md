---
gsd_state_version: "1.0"
milestone: v1.9
milestone_name: Muhtari API 8 Linux Qualification
current_phase: 16
current_phase_name: Muhtari API 8 Linux Qualification
status: executing
stopped_at: Plan 16-04 is partial; its CMake 3.28 documentation-contract defect is fixed and focused contracts pass; native Linux/hosted source-ref gates remain open
last_updated: "2026-11-12T10:47:17.908Z"
last_activity: 2026-11-12
last_activity_desc: Quick 261112-75w corrected the Nesturbator snapshot guide and added a required documentation contract; Phase 16 native Linux and exact-source hosted gates remain open.
state_head: 675e2eaff6cc3cbd89d2504d24d364f51fb2b721
progress:
  total_phases: 1
  completed_phases: 0
  total_plans: 4
  completed_plans: 3
  percent: 75
---

# Project State

## Project Reference

See: [shared project context](../../PROJECT.md), [active roadmap](ROADMAP.md), [requirements](REQUIREMENTS.md), and [machine-state knowledge](../../notes/machine-state-knowledge.md). Completed milestone decisions and evidence live in [MILESTONES.md](MILESTONES.md) and the [v1.8 archive](milestones/v1.8-ROADMAP.md), [requirements](milestones/v1.8-REQUIREMENTS.md), and [audit](milestones/v1.8-MILESTONE-AUDIT.md).

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** Continue independent LibFuturo work in `core-profiles` v1.0 while preserving Phase 16's route-local Linux/hosted gate.

## Current Position

Phase: 16 (Muhtari API 8 Linux Qualification) — EXECUTING
Plan: 4 of 4
Status: Plan 16-04 is partial; local macOS qualification is complete; native Linux and exact-source hosted gates remain open
Last activity: 2026-11-12 — Quick 261112-75w corrected Nesturbator snapshot guidance and added a required documentation contract; Phase 16 native Linux and hosted gates remain pending.

Progress: [████████░░] 75%

## Performance Metrics

- Active v1.9: Phase 16 in progress; 3/4 plans complete; Plan 16-04 has passing local macOS routes and a pending native Linux/hosted gate.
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

- v1.9 has one vertical Phase 16, continuing after completed Phase 15. Ignore the known init resolver's stale root v1.2 latest-completed value; do not rewrite unrelated workstream history.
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
- [Phase 16 Plan 16-04]: Full macOS arm64 API 8 source/installed routes and API 7/default-off regression passed at `079499f3a506f26fcb3a38e16e08ff252e174b19`; the native Linux/x86_64 full route is not yet qualified.
- [Phase 16 Plan 16-04]: CMake 3.28 rejected zero-length leading-space regexes in the documentation validator; explicit space scanning fixes it. Focused documentation contracts pass on both macOS and Ubuntu 24.04/CMake 3.28.
- [Phase 16 Plan 16-04]: ARM-host Docker x86_64 emulation timed out in the supervisor controls and is diagnostic only; it is not Linux qualification and the timeout was not extended or retried.
- [Hosted CI]: A repository name and unrelated PR do not establish an exact-source route. The local `079499f` commit is absent from `szTheory/libfuturo`; no matching machine-state ref or API 8 Linux workflow exists in the open browser-host PR. See [16-HOSTED-CI.md](phases/16-muhtari-api-8-linux-qualification/16-HOSTED-CI.md).

### Pending Todos

- Resume Phase 16's exact-source hosted and native Linux checks only when a matching remote ref containing the API 8 Linux workflow is established; do not repeat unchanged GitHub discovery.
- Continue core-profiles v1.0 and later independent project-owned roadmap outcomes while this route-local gate is unresolved.

### Blockers/Concerns

- CI-01 remains pending: the checkout has no Git remote, the final local commit is absent from the connected repository, and the only open PR is the unrelated browser-host candidate. The maintainer must establish the intended source/ref mapping before the agent can run the hosted workflow; no user UAT is required.
- The separate Nesturbator v1.3 gameplay route remains blocked on its own release-bound receipt and qualification evidence. It is not a prerequisite for Phase 16 and no stop is lifted here.
- v1.8 remains completed and audited at its recorded Muhtari v0.11.1/local macOS arm64 identity. The selected v0.12.0 macOS source/installed routes and API 7 regression now pass; native Linux remains pending.
- Native cores remain trusted in-process. Orderly restart evidence does not establish crash containment, abrupt-exit/power-loss recovery, uncertain post-rename recovery, authentication or portable snapshots.

### Quick Tasks Completed

| # | Description | Date | Commit | Status | Directory |
|---|-------------|------|--------|--------|-----------|
| 261112-75w | Correct the outdated Nesturbator snapshot claim and guard the supported scope | 2026-11-12 | 675e2ea | Verified | [261112-75w-correct-the-outdated-nesturbator-snapsho](./quick/261112-75w-correct-the-outdated-nesturbator-snapsho/) |

## Deferred Items

Historical scope exclusions remain exclusions, not open v1.9 debt. Additional profiles/cores/architectures, broader OS support, cross-build snapshot portability, stronger durability, hardware and releases require separate accepted scope and evidence; see the [knowledge reference](../../notes/machine-state-knowledge.md).

## Session Continuity

**Last session:** 2026-11-11T17:20:00.000Z
**Stopped At:** Plan 16-04 remains partial after local macOS qualification and focused Linux/CMake contract checks; native Linux and exact-source hosted gates are pending. Quick 261112-75w closed the stale Nesturbator snapshot-guidance gap. Browser-host v2.2 is now the selected independent engine-qualification outcome.
**Next actor:** Agent continues browser-host v2.2 autonomously. The maintainer acts only if an exact source/ref/workflow mapping is needed for a hosted gate; no maintainer-run UAT is required.
**Next command:** `$gsd-autonomous --ws browser-host --auto` — deliver Firefox Linux/amd64 qualification while preserving machine-state's separate pending Linux/hosted gate.
**Resume File:** .planning/workstreams/core-profiles/phases/01-pal-public-consumer-proof/01-CONTEXT.md

The Phase 16 context and discussion log preserve the fan-out results, choices, tradeoffs and primary references. Local source/installed acceptance and the exact hosted-path blocker are preserved in Plan 16-04 artifacts. The phase remains incomplete while native Linux and hosted CI are pending.

# Roadmap: libfuturo

## Milestones

- ✅ **v1.4 In-Process Machine-State Contract Proof** — Phase 11 (completed 2026-11-05; [archive](milestones/v1.4-ROADMAP.md))
- ✅ **v1.5 Battery-Backed Snapshot and Save Recovery** — Phase 12 (completed 2026-11-05; [archive](milestones/v1.5-ROADMAP.md))
- ✅ **v1.6 Battery-Free Fresh-Process Snapshot Restore** — Phases 13 and 13.1 (completed 2026-11-07; [archive](milestones/v1.6-ROADMAP.md))
- ✅ **v1.7 Battery-Backed Fresh-Process Restore and Save Recovery** — Phase 14 (completed 2026-11-07; [archive](milestones/v1.7-ROADMAP.md))
- ✅ **v1.8 Muhtari API 8 Battery-Backed Fresh-Process Snapshot Proof** — Phase 15 (completed 2026-11-09; [archive](milestones/v1.8-ROADMAP.md))
- 🚧 **v1.9 Muhtari API 8 Linux Qualification** — Phase 16 (selected 2026-11-11; local macOS results pass, native Linux/hosted gates pending)

## v1.9 — Muhtari API 8 Linux Qualification

**Goal:** An integrator can reproduce the exact battery-backed Muhtari API 8 orderly-restart proof on Linux/x86_64 through source and relocated installed LibFuturo consumers, with recurring hosted validation and retained compatibility regressions.

**Selected identity:** Released Muhtari v0.12.0 / source `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a`, API 8, ABI 1, behavior revision 6, native state format 1, profile `muhtari-ntsc-v2`, configuration `muhtari-ntsc-battery-diagnostic`, and the existing project-generated HSC/SaveKey A78 fixture and literal replay vector. Use the evidence-backed Ubuntu 24.04/x86_64 Linux environment. Retain the macOS arm64 API 8 route with this exact v0.12.0 identity, plus existing API 7/default-off regressions.

**Basis:** The [seven accepted requirements](REQUIREMENTS.md), [living knowledge reference](../../notes/machine-state-knowledge.md), and [v1.8 audit](milestones/v1.8-MILESTONE-AUDIT.md) own scope and prior evidence. The passing temporary Docker prototype establishes feasibility, not current product qualification. Reuse that evidence; no broad research repeat is needed. Standard granularity is inherited; one complete vertical phase keeps build, consumer, evidence and documentation acceptance together. Phase IDs remain sequential after Phase 15.

**Limits:** Trusted in-process core, host-owned checkpoint/save I/O, successful checkpoint close and orderly process exit/reopen only. No new production dependency, public API/ABI or state-format change, other profile/core/architecture qualification, portable snapshot bytes, crash/power-loss durability, authentication, hardware, sibling-repository operations, software release, tag or publication. The separate blocked Nesturbator v1.3 gate remains unchanged and is not a prerequisite.

## Phases

<details>
<summary>✅ Completed machine-state milestones — Phases 11–15</summary>

- [x] Phase 11: In-Process Snapshot Capture and Restore — v1.4; [archive](milestones/v1.4-ROADMAP.md)
- [x] Phase 12: Battery-Backed Snapshot and Save Recovery — v1.5; [archive](milestones/v1.5-ROADMAP.md)
- [x] Phase 13: Battery-Free Fresh-Process Snapshot Restore — v1.6; [archive](milestones/v1.6-ROADMAP.md)
- [x] Phase 13.1: Fresh-Process Snapshot Contract and Capability Checks — v1.6; [archive](milestones/v1.6-ROADMAP.md)
- [x] Phase 14: Battery-Backed Fresh-Process Restore and Save Recovery — v1.7; [archive](milestones/v1.7-ROADMAP.md)
- [x] Phase 15: Muhtari API 8 Battery-Backed Fresh-Process Snapshot Proof — v1.8; [archive](milestones/v1.8-ROADMAP.md)

</details>

- [ ] **Phase 16: Muhtari API 8 Linux Qualification** — Qualify the exact Linux source and relocated installed A/B route, retain compatibility regressions, and enforce the same command in recurring CI.

## Phase Details

### Phase 16: Muhtari API 8 Linux Qualification

**Goal**: A host integrator can build and independently verify the selected Muhtari v0.12.0/API 8 battery-backed fresh-process snapshot route on Linux/x86_64 using both source and relocated installed public consumers, with fail-closed recurring CI and accurate support guidance.
**Depends on**: Phase 15 (completed and archived); independent of the separate v1.3 Nesturbator gate and browser-host workstream.
**Requirements**: PORT-01, SNAP-23, SNAP-24, QUAL-05, CI-01, COMPAT-01, DOC-05
**Success Criteria** (what must be TRUE):

1. An integrator builds the adapter in strict C17 on Linux/x86_64 with the narrow documented POSIX feature-test setting before system headers, without broadening unrelated compiler modes. The existing API 7/default-off canonical regression and macOS arm64 API 8 route pass after the exact v0.12.0 update; public signatures, API/ABI/state format and default profile retain their accepted behavior.
2. The Linux source consumer completes the public A/B workflow: A captures R2, commits host-selected R3, closes the checkpoint and exits orderly; fresh B validates exact identity, imports R3 before positive guest work, restores R2 and proves independent literal continuation. Every required refusal preserves B's continuation, complete battery span, receiver-local generation, and host-selected R3 bytes and acknowledgment; only explicit successful commit and exact reopen/readback advance host acknowledgment.
3. A separate consumer configured and built outside LibFuturo source/build trees against the moved installation independently completes the same Linux workflow and refusal controls through public `lf_*` calls. Its evidence identifies its actual installed LibFuturo/Muhtari libraries, executable, exact fixture/profile/configuration and checkpoint; source/build-tree fallback cannot qualify it.
4. An integrator runs `./scripts/check-muhtari-api8.sh` without a focus filter locally on the selected Linux environment and in recurring Linux/x86_64 GitHub Actions, obtaining distinct source and relocated installed qualification results. The shared validator requires exact source/API/ABI/behavior/state-format, target, fixture and artifact identity plus required outcomes, rejects missing/mismatched/failed/skipped/cancelled or wrong-oracle evidence, and does not retry scenarios.
5. Package and profile guidance lets an integrator identify the exact v0.12.0 Linux qualification, retained macOS arm64/API 7/default-off regression boundaries and canonical command, while clearly limiting evidence to the selected profile/configuration/fixture and orderly restart. Guidance makes no broader Linux, other-core/profile, state-portability, crash/power-loss, authentication, hardware or software-release claim.

**Plans**: 3/4 plans executed
- [x] 16-01-PLAN.md
- [x] 16-02-PLAN.md
- [x] 16-03-PLAN.md
- [ ] 16-04-PLAN.md

### Planning and verification boundaries

- Implement the smallest portable adapter correction supported by the prototype, then extend only the platform/toolchain, relocation and evidence helpers needed by the two selected targets.
- Preserve `./scripts/check-muhtari-api8.sh` without arguments as the complete API 8 command for local Linux/Docker, macOS arm64 and the Linux CI job; focused modes remain sampling only. Retain `./scripts/check.sh` for the existing API 7/default-off macOS regression. Do not attempt to qualify that whole native-host route on Linux.
- Keep source and installed route reports separate, bind the actual tested bytes, and use existing negative/oracle controls at their consumer seams. Reuse canonical commands and staging; add no duplicate broad test campaign, production dependency or automatic retry.
- Prefer the feasibility-proven Ubuntu 24.04/x86_64 runner for recurring Linux CI. Plan 16-04 owns the exact-source workflow, but read-only discovery found no matching remote ref: the local commit is absent from the connected repository, and the existing browser-host PR has no API 8 Linux workflow. See [16-HOSTED-CI.md](phases/16-muhtari-api-8-linux-qualification/16-HOSTED-CI.md). Existing browser-host runs are not Linux API 8 evidence, and local/emulated success cannot substitute for the exact-source run.
- All behavior checks are agent-owned; no maintainer-run UAT is expected. Update the rolling product roadmap at phase transitions and milestone close; do not claim unrun qualification or publish a software release.

## Progress

**Execution order:** Phase 16; detailed plans are assigned during phase planning.

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 16. Muhtari API 8 Linux Qualification | 3/4 | In Progress | - |

**Coverage:** All 7 v1.9 requirements map exactly once to Phase 16; no orphaned or duplicated requirements. Previous milestones retain their archived evidence and are not requalified by this roadmap.

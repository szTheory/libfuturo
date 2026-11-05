# Roadmap: libfuturo

## Milestone v1.4 — In-Process Machine-State Contract Proof

**Status:** Phase 11 implementation and local verification completed 2026-11-05; milestone audit is pending before archival.
**Goal:** A host captures and restores one machine checkpoint through the public LibFuturo consumer boundary, with deterministic continuation and refusal that preserves the active machine.
**Workstream:** `machine-state`. v1.3 retains Phases 9–10 in `nes-through-libfuturo`; this workstream starts at Phase 11 and does not depend on that release gate.

## Accepted Scope

One exact existing Nesturbator source pin, `2338608ab184f040620a30d17756f5e06a42d4e3`, profile `nesturbator-ntsc-v1`, configuration `nesturbator-default`, and the project-generated battery-free NROM fixture. Capture and restore occur within one process and the same live loaded instance, at serialized public API-call boundaries. Qualification is limited to the existing local macOS arm64 consumer route.

The reported candidate `1c674c1869aa0feb0418e05c90d5214fa5dc6617` is not selected or qualified by this work. v1.3's released-package receipt and CI gate remains preserved in its [roadmap](../nes-through-libfuturo/ROADMAP.md).

## Phases

- [x] **Phase 11: In-Process Snapshot Capture and Restore** - Capture, restore, and independently verify one bounded checkpoint through source and relocated installed consumers. (completed 2026-11-05)

## Phase Details

### Phase 11: In-Process Snapshot Capture and Restore

**Goal:** A host can query the accepted snapshot capability, capture a bounded checkpoint, restore it into the same live instance, and trust that invalid restore requests leave its active machine unchanged.
**Depends on:** Existing exact-pin Nesturbator session and installed-consumer foundations from v1.0; no dependency on v1.3 Phases 9–10.
**Requirements:** SNAP-01, SNAP-02, SNAP-03, SNAP-04, SNAP-05
**Success Criteria** (what must be TRUE):
1. A public consumer discovers snapshot support for the accepted Nesturbator scope before use; synthetic, Muhtari, and other unqualified profile/configuration routes continue to report unsupported.
2. A consumer obtains a bounded required extent and captures into caller-owned storage at a documented API boundary; insufficient capacity is refused without overwriting buffer canaries or advancing guest execution.
3. After capturing, advancing with a fixed input/work sequence, and restoring into the same live instance, a consumer replays that sequence and observes the independent literal frame/tick progress and video/audio expectations. Source and relocated installed consumers establish the same result; a deliberately wrong continuation expectation is detected.
4. Restore accepts only snapshots bound to the selected profile/configuration, exact core build/state format, and loaded content. Malformed, truncated, and identity-mismatched inputs are refused before mutation; subsequent literal progress and A/V continuation establish that the active machine was preserved.
5. Public declarations, the normative contract, and the Nesturbator profile describe ownership, API boundaries, snapshot identity, refusal effects, and the same-process/same-instance experimental limits consistently. They distinguish machine state from battery media and durable host storage, and make no battery-backed restore or portability claim.

**Plans:** 4/4 plans complete

Plans:
**Wave 1**
- [x] 11-01-PLAN.md — Public snapshot API and literal replay

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 11-02-PLAN.md — Restore refusal, epoch exhaustion, and contract alignment

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 11-03-PLAN.md — Relocated installed-consumer snapshot proof

**Wave 4** *(blocked on Wave 3 completion)*
- [x] 11-04-PLAN.md — Required evidence in the canonical local route

### Acceptance Evidence for Phase 11

The completed phase verified each observable result below through required source and relocated installed-consumer evidence.

| Observable result | Consumer seam and check | Failure control / oracle |
|-------------------|-------------------------|--------------------------|
| Truthful capability and bounded, non-advancing capture | Public `lf_*` calls in a focused C consumer; test unloaded/unsupported routes, exact capacity, insufficient capacity, and caller-owned bytes. | Literal progress before/after capture and destination canaries; unsupported profiles cannot silently claim support. |
| Restored continuation reproduces guest behavior | Existing generated battery-free NROM recipe, fixed input/work sequence, exact selected pin; repeat through a separate consumer linked only to relocated installed artifacts. | Literal frame/tick, video, and audio expectations derived independently of the adapter and snapshot payload; pre-restore and post-restore equality alone is insufficient. A wrong expected result must fail. |
| Refusal preserves the active machine | Corrupt/truncated payloads and mismatches for every declared identity field, exercised on a running loaded instance. | Continue with the same fixed input/work sequence and compare against the independent literal oracle/control history; returning an error alone is insufficient. |
| The required route cannot omit the proof | Extend the existing local `./scripts/check.sh` route and installed-consumer relocation harness with required snapshot results. | Missing, skipped, or failed snapshot evidence fails the route; bind reports to current LibFuturo source/artifacts, exact Nesturbator pin, profile/configuration, generated content, and target. |

**Canonical acceptance result:** The final `./scripts/check.sh` run after source commit `f78aed3` passed all 33 CTests, the relocated consumer route, and required-result validation (`required=39 passed=39`). The report is bound to the exact core pin, profile/configuration, generated fixture, source commit, and installed artifact hashes. See [Phase 11 verification](phases/11-in-process-snapshot-capture-and-restore/11-VERIFICATION.md). The report records `source_worktree=dirty` because pre-existing untracked user files were preserved. This roadmap authorizes no hosted run.

## Out of Scope

- Snapshot files, process-restart restore, crash/power-loss durability, or host storage policy.
- Battery-backed snapshot restore, save-generation effects, or expansion of the ordinary media-copy/import contract.
- Cross-build, cross-version, cross-core, cross-platform, or different-instance compatibility promises.
- Additional profiles/cores, browser or hardware qualification, rewind, rollback, replay products, or netplay.
- Stable API/ABI, software publication, or release qualification.
- Nesturbator candidate use or qualification, upstream edits, upstream CI dispatch, or new hosted CI.

## Progress

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 11. In-Process Snapshot Capture and Restore | 4/4 | Complete    | 2026-11-05 |

## Scope and Evidence References

- [Approved requirements](REQUIREMENTS.md)
- [Candidate rationale and package/consumer evidence](../../notes/machine-state-in-process-candidate.md)
- [Existing Nesturbator API research](../../../docs/research/upstream-2026-10-31/09-nesturbator-integration.md)
- [Current profile](../../../docs/nesturbator-profile.md) and [exact-pin acquisition](../../../cmake/NesturbatorProbe.cmake)

---
title: "Machine-state contract candidate: in-process Nesturbator restore"
date: "2026-11-04"
context: "Scoped during v1.3 Phase 9's external release-gate wait; candidate only."
status: "candidate"
---

# In-process machine-state contract candidate

## Why this is a useful separate proof

LibFuturo's current v1.3 work depends on a released Nesturbator package receipt, matching candidate and resulting-main CI evidence, and a relocated installed consumer. The current CMake route still source-pins Nesturbator commit `2338608ab184f040620a30d17756f5e06a42d4e3`; it does not depend on the reported candidate `1c674c1869aa0feb0418e05c90d5214fa5dc6617`. The v1.3 requirements contain no performance threshold, so the provider's reported +1% profiling gate is not a LibFuturo acceptance requirement.

Existing LibFuturo research records save/restore entry points in the current pinned Nesturbator API. LibFuturo deliberately exposes `LF_CAP_SNAPSHOT` as unsupported today. A consumer proof could test whether the existing core capability fits an explicit LibFuturo contract, independently of the blocked candidate package. See [the Nesturbator integration research](../../docs/research/upstream-2026-10-31/09-nesturbator-integration.md) and [the profile seam record](../../docs/nesturbator-seams.md).

The current package gap is release evidence and installed-package qualification, not a missing emulator API: GATE-01/GATE-02/PKG-01 require an immutable release receipt with profile and licensed-scenario terms, matching candidate and resulting-main CI, and a separate consumer built against the released package and installed LibFuturo package after relocation. Phase 10 then runs the receipt's scenario through public `lf_*` calls with an independent gameplay oracle. The current LibFuturo CMake path still source-fetches the old exact pin; it does not consume the reported candidate.

The existing `tests/nesturbator_session.c` consumer exercises the pinned source with a generated NROM fixture, input, frames, A/V, and cleanup; it explicitly expects `LF_CAP_SNAPSHOT` to remain unsupported. It is not evidence for the reported release package or snapshot behavior.

## Proposed acceptance boundary

- One exact core pin: `2338608ab184f040620a30d17756f5e06a42d4e3`, profile `nesturbator-ntsc-v1`, configuration `nesturbator-default`.
- Reuse the project-generated, battery-free NROM fixture in `tests/nesturbator_session.c`.
- In one process and one loaded instance, capture a checkpoint, advance with a fixed input/work sequence, restore, replay that sequence, and compare frame/tick progress plus video/audio against independent literal expectations.
- Define bounded caller-owned state storage and state identity. Bind restore to the exact profile/core build and loaded content; do not rely on Nesturbator's reported 32-bit ROM CRC alone as a strong content identity.
- Reject malformed, truncated, undersized, or mismatched state before mutation; prove rejection leaves the active machine's progress and output behavior unchanged.
- Report snapshot support only for the qualified profile; keep other profiles unsupported until separately proven.

The battery-free fixture intentionally keeps the first proof separate from battery-save semantics. Prior source research reports that Nesturbator snapshots include battery RAM and can affect its save-generation counter on restore; that interaction remains unresolved by this candidate's acceptance boundary and must not be described as covered.

## Explicit exclusions

No snapshot file format or host file I/O, process-restart recovery, crash/power-loss durability, cross-core/build/version portability, rewind, rollback, netplay, stable API/ABI promise, browser or other-platform qualification, hosted CI, upstream code changes, or use of the reported candidate. Ordinary battery-save copy/import remains a separate contract.

## Planning boundary

The active v1.3 roadmap explicitly excludes machine snapshots, and Phase 10 depends on the Phase 9 release gate. This note does not change v1.3 requirements, phases, or the blocked Phase 9 state. Promote the candidate to an active milestone only through a separate maintainer decision.

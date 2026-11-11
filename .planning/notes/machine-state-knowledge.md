---
title: "Machine-state snapshots, media recovery, and adopter evidence"
updated: "2026-11-11"
scope: "libfuturo machine-state workstream"
status: "living reference"
---

# Machine-state knowledge

## Current decision

**Latest completed selection: v1.8 (2026-11-09), Muhtari API 8 Battery-Backed Fresh-Process Snapshot Proof.** It qualified opt-in `muhtari-ntsc-v2`, pinned to Muhtari v0.11.1/source `d58f125297c4d63a7a8108112a5eafff6f53a76a`, API 8/ABI 1/behavior 6/state format 1, with one generated battery-backed HSC/SaveKey A78 fixture through source and relocated installed consumers on local macOS arm64. This is a maintainer-selected compatibility proof, not independent adopter evidence or a portability claim. The [v1.8 audit](../workstreams/machine-state/milestones/v1.8-MILESTONE-AUDIT.md) owns its verified result and limits. v1.7 remains the earlier Nesturbator fresh-process selection. **Next selected work: v1.9 qualifies this exact API 8 profile on Linux/x86_64 using released Muhtari v0.12.0, after a Docker feasibility prototype exposed and then passed a narrow POSIX feature-macro fix.** This proceeds from available release and code evidence; it does not wait for a new adopter request or the separate NES gate.

The decisive host journey keeps two facts separate: the restored machine may contain older battery bytes R2 while the host still has a newer selected durable save R3. Process B imports R3 before guest work, restores the checkpoint to R2, and leaves host file/acknowledgment at R3 until an explicit successful commit is reopened and verified. `guest_generation` remains an instance-local core media-change token, never a host revision ID.

## Search map

- [Current workstream state](../workstreams/machine-state/STATE.md) — active milestone, phase, blockers and next command.
- [Rolling product roadmap](../PRODUCT-ROADMAP.md) — immediate/near/mid/long ordering across workstreams.
- [v1.8 roadmap archive](../workstreams/machine-state/milestones/v1.8-ROADMAP.md), [requirements](../workstreams/machine-state/milestones/v1.8-REQUIREMENTS.md), and [audit](../workstreams/machine-state/milestones/v1.8-MILESTONE-AUDIT.md) — exact API 8 profile, accepted consumer route, and evidence limits.
- [v1.7 technical research](../workstreams/machine-state/milestones/v1.7-RESEARCH.md) — released-core source evidence, local integration seams, restart sequence, and storage/failure limits.
- [v1.7 proposed requirements](../workstreams/machine-state/REQUIREMENTS.md) — exact consumer behavior and explicit exclusions awaiting maintainer approval.
- [v1.4 requirements archive](../workstreams/machine-state/milestones/v1.4-REQUIREMENTS.md) and [audit](../workstreams/machine-state/milestones/v1.4-MILESTONE-AUDIT.md) — accepted baseline and its limits.
- [Original snapshot candidate](machine-state-in-process-candidate.md) — historical proposal that became v1.4; use the archive for delivered evidence.
- [Dated handoff](../../docs/coordination/machine-state-next-milestone-context-2026-11-05.md) — upstream context and the fresh-process alternative; recommendations there were reconsidered here.

When new evidence changes an identity, behavior, adopter need, or ordering, update this reference and the active requirements/roadmap that it affects. Keep facts, inferences, recommendations, and unsupported claims distinct. Do not use this note as a duplicate task tracker.

## Verified LibFuturo baseline

v1.4 / Phase 11 passed for Nesturbator source commit `2338608ab184f040620a30d17756f5e06a42d4e3`, profile `nesturbator-ntsc-v1`, configuration `nesturbator-default`, a generated battery-free NROM fixture, and the local macOS arm64 source plus relocated installed consumer route. The public snapshot API captures bounded caller-owned state and proves literal continuation; malformed or mismatched restores preserve the active machine. See the [v1.4 audit](../workstreams/machine-state/milestones/v1.4-MILESTONE-AUDIT.md) and [archived requirements](../workstreams/machine-state/milestones/v1.4-REQUIREMENTS.md).

The v1.4 limit is explicit: restore requires the same process, live instance, loaded session, profile/configuration, exact core build, and state format. Battery-backed snapshot operations are unsupported there. This is a deliberate boundary, not an audit gap.

In `src/nesturbator_adapter.c`, `successful_load_epoch` increments only after a successful content load and is encoded into the current snapshot envelope. It detects stale state for one live instance; it is **not** a process-unique identifier, persistent content identity, or cross-instance token. The current envelope records content extent but not a full content digest. Nesturbator's native state validator checks its loaded cartridge identity including a 32-bit ROM CRC, which is useful validation but not a cryptographic content identity. These details are visible in the [adapter](../../src/nesturbator_adapter.c) and [profile contract](../../docs/nesturbator-profile.md).

The adapter records `media_generation_base` at successful load and reports a generation delta from `lf_copy_media`; guest generation and host durable revision/acknowledgment are separate concepts. Snapshot restore can change the guest bytes and generation. The host must detect/copy/commit those bytes without confusing that counter with its own durable revision.

## Exact Nesturbator evidence

The existing LibFuturo source pin is a released identity: immutable Nesturbator release `v0.1.12` targets source commit `2338608ab184f040620a30d17756f5e06a42d4e3`. The release publishes a macOS arm64 library asset with SHA-256 `8213d4c648a7ceac29cacc431066669f54e0b99412bbb7c3ba24aaf41711cc10`. The source identity and release are corroborated by the [immutable v0.1.12 release](https://github.com/szTheory/nesturbator/releases/tag/v0.1.12) and LibFuturo's [pinned acquisition rule](../../cmake/NesturbatorProbe.cmake). Qualification still requires LibFuturo consumer evidence against the exact selected profile and artifacts; a release tag, header, or core-side API is not itself LibFuturo qualification.

At that exact Nesturbator source pin, native state includes battery RAM. `src/state.c` compares the pre-restore battery bytes with the snapshot's battery span before applying the state, then increments the guest save-generation counter once if the bytes differ. This is an in-memory emulator effect; it does not perform host file I/O or establish durable-save recovery. See the [release-pinned state implementation](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/state.c#L598-L635).

The released header identifies state format version 3. The save-generation counter is not serialized in the snapshot; a fresh instance has its own counter history. Read-only upstream status checked 2026-11-09: [PR #64](https://github.com/szTheory/nesturbator/pull/64) remains open at head `36aab4c`; required exact-head [CI run 41931113009](https://github.com/szTheory/nesturbator/actions/runs/41931113009) failed, separate [Nightly run 41931113053](https://github.com/szTheory/nesturbator/actions/runs/41931113053) passed, and the latest release remains `v0.1.12`. The PR candidate now contains DABG rights/source/notice binding, but it is not merged or release-bound and the required CI failure remains. The Nightly result does not clear required CI. This update does not alter the selected v1.7 scope or the separate NES gate.

## Adjacent adopter and core evidence

### Playstead

Playstead has a narrow managed state-support row for mGBA 0.10.5 Game Boy/MBC1 with 8 KiB SRAM. That row binds exact identity/build fields and has nonzero acceptance and native-boundary receipt hashes. Its controller-enabled candidate row has zero receipt hashes and is not qualified. Playstead's `StateGameSaveRecovery.swift` preserves the previous battery-save revision while loading an older state, showing a concrete consumer-side data-custody concern worth addressing in v1.5.

This is Playstead-owned evidence, not LibFuturo consumer evidence and not transferable qualification. See [Playstead's state support matrix](../../../playstead/playstead-mac/Playstead/Adapter/StateSupportMatrix.swift) and [save recovery path](../../../playstead/playstead-mac/Playstead/Saves/StateGameSaveRecovery.swift). The shared project authorship does not make either route an independent adopter.

### Muhtari

Official Muhtari release `v0.11.1` is pinned at `d58f125297c4d63a7a8108112a5eafff6f53a76a` and exposes API 8 plus state format 1. Its state source uses a SHA-256 effective identity and checksum validation, includes battery state, and advances battery generation when loaded bytes change. The release and source are available at [v0.11.1](https://github.com/szTheory/muhtari/releases/tag/v0.11.1), [its pinned public header](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/include/muhtari.h), and [state implementation](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/src/state.c).

Muhtari v0.12.0 is the latest official release as of 2026-11-11 ([release](https://github.com/szTheory/muhtari/releases/tag/v0.12.0), tag commit `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a`). The release adds an offline WebAssembly libretro core; a local source comparison found no differences to the native `src`, `include`, or top-level CMake inputs from v0.11.1. That makes it a newer immutable package identity, not evidence of a new native API 8 behavior.

LibFuturo v1.8 later qualified the exact API 8 profile `muhtari-ntsc-v2` through source and relocated installed consumers, preserving API 7 `muhtari-ntsc-v1` and default-off behavior. This does not qualify other API 8 profiles, configurations, fixtures, builds, cores, or platforms. Shared authorship and API availability alone remain insufficient; each new route needs an exact released identity and its own consumer evidence.

## Alternatives and ordering

### Selected and delivered: Muhtari API 8 battery-backed fresh-process route (v1.8)

The v1.8 route uses Muhtari v0.11.1/source `d58f125297c4d63a7a8108112a5eafff6f53a76a`, profile `muhtari-ntsc-v2`, API 8, ABI 1, behavior revision 6, state format 1, and one generated HSC/SaveKey A78 fixture on local macOS arm64. Source and relocated installed consumers prove snapshot identity, refusal preservation, fresh-process continuation, and host save custody. The [v1.8 audit](../workstreams/machine-state/milestones/v1.8-MILESTONE-AUDIT.md) reports 9/9 requirements and no in-scope gaps. This remains orderly-close/reopen evidence; it does not establish crash, abrupt-exit, power-loss, post-rename recovery, authentication, portability, hosted CI, or release behavior.

### Selected next: same API 8 route on Linux/x86_64 (v1.9)

The local Linux prototype configured the LibFuturo API 8 consumer against the exact Muhtari v0.12.0 release and exposed a strict-C17 portability defect: `src/muhtari_adapter.c` uses `clock_gettime` without making the POSIX declarations visible. A temporary copy with `_POSIX_C_SOURCE=200809L` defined before system headers compiled successfully in Ubuntu 24.04. In Docker, source profile/fixture/snapshot checks passed 4/4 and a separately configured, installed, relocated consumer passed 3/3. The initial relocation failure came from the prototype placing its consumer source under the original source tree; isolating the consumer source made the official-style path audit pass. These are feasibility results from a temporary copy, not product qualification.

Recommended v1.9 scope: make the feature-test macro portable, generalize only the API 8 Linux/macOS route helpers and validators needed for exact source and relocated installed checks, retain the v1.8 macOS route as regression coverage, and run the canonical route on Linux CI. Keep the exact profile, configuration, generated fixture, and API 7/default-off behavior. Do not infer broad Linux support, other profiles, crash or power-loss recovery, authentication, or portable state bytes.

### Earlier selected route: battery-backed fresh-process route (v1.7)

Use the exact `v0.1.12` release identity, `nesturbator-ntsc-v1`, `nesturbator-default`, generated battery-backed MMC1 content, local macOS arm64, and source plus relocated installed consumers. Compose the proven v1.5 and v1.6 journeys: A captures S2 with battery state R2, later commits selected host save R3, closes and exits orderly; B validates/imports R3 before positive work, restores S2 to R2, proves the host-selected file and acknowledgment remain R3 until explicit successful commit, then reopens and verifies the selected restored payload.

Use the stable envelope identity already established in v1.6. The per-instance epoch is not cross-process identity. Record B's own generation baseline; do not compare A and B counters. Keep the existing pre-rename failure control, preserve R3 bytes and acknowledgment through that failure, and demonstrate a later verified successful commit. The host may identify a new revision by its distinct payload; no revision-ID/history scheme is necessary. Do not claim post-rename failure preservation.

### Delivered baseline: battery-free fresh-process restore (v1.6)

The same-build orderly A/B process boundary is already qualified for a generated battery-free fixture. Its exact identity, refusal controls, source/relocated consumer proof, and evidence limits are in the [v1.6 archive](../workstreams/machine-state/milestones/v1.6-ROADMAP.md). Do not reopen that completed scope or treat it as battery-backed coverage.

### Near: a contrasting profile or compatibility challenge

Additional profiles remain conditional on a precise compatibility question, support promise, or adopter/tool need. The selected v1.9 same-profile Linux route is already supported by the released v0.12.0 identity and an executable feasibility result; do not apply the additional-profile threshold to that separate platform qualification.

### Near: Nesturbator version requalification or Playstead adoption

Requalify Nesturbator only after a newer immutable release changes behavior relevant to the selected route. Playstead needs a named consumer boundary and its own installed-artifact proof. Neither can be inferred from PR #64, sibling authorship, or LibFuturo's own host.

### Future: additional Muhtari API 8 profiles or contrasts

For additional API 8 profiles, use a concrete compatibility question or named adopter/tool need, and require that profile's exact released identity plus passing LibFuturo source and relocated-installed-consumer evidence. This lane-specific threshold is not a project-wide stop: the accepted browser-save requirement is already selected in browser-host v2.0, while the project roadmap may select other independent outcomes without waiting for a new need to emerge. Do not infer broader qualification from v1.8 or shared authorship.

### Long: broader compatibility

Cross-build/version/core/platform portability, browser or hardware routes, stable ABI/state format, and broader release support remain separate outcomes with their own adopters and evidence. Carry semantic-alignment feedback into future core milestones as a recommendation: measure actual adapter friction first. Do not freeze shared signatures, ABI, or state format without demonstrated friction and an explicit compatibility decision.

## Preserved limits

- The separate v1.3 NES-through-LibFuturo gate still requires its own released candidate receipt, version-bound profile/build, licensed scenario, matching candidate and resulting-main CI evidence, and installed LibFuturo consumer proof. v1.5's v0.1.12 source route is not a substitute.
- The maintainer authorizes hosted LibFuturo tests as needed for the accepted machine-state work; this is not a run-count cap or an expansion of product/platform claims. It does not authorize upstream or sibling-project operations, hardware, release, or publication.
- A native core is linked in-process; error handling does not provide crash containment.
- No stable API/ABI or portable snapshot-format promise follows from v1.4–v1.8.

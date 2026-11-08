# Feature Landscape

**Domain:** One released Muhtari API 8 battery-backed fresh-process snapshot compatibility proof
**Milestone:** v1.8 — Muhtari API 8 Battery-Backed Fresh-Process Snapshot Proof
**Researched:** 2026-11-08
**Overall confidence:** MEDIUM

## Scope and evidence

v1.7 already established the required workflow shape with Nesturbator: Process A captures a battery-backed state at R2, commits a newer host-selected save R3, and exits orderly; Process B imports R3 before guest work, restores machine state to R2, and leaves the host save and acknowledgment at R3 until a separate successful commit. v1.8 should carry that complete behavior across one contrasting core profile, not claim independent adopter demand or general cross-core state portability. ([v1.7 requirements](../v1.7-REQUIREMENTS.md), [v1.7 research](../v1.7-RESEARCH.md))

The released Muhtari `v0.11.1` source at `d58f125297c4d63a7a8108112a5eafff6f53a76a` reports API 8, ABI 1, behavior revision 6, and state format 1. Its API exposes exact state sizing and caller-buffer save/load. The native `MUHTST01` envelope validates format, behavior revision, byte count, CRC, compatibility identity, and payload before applying state. Its payload includes battery bytes; restoring different bytes increments the receiving instance's current battery generation once, while equal bytes leave it unchanged. That generation is not serialized as the host's durable acknowledgment. Muhtari exposes bytes and state; it does not own checkpoint or save-file I/O. ([released header](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/include/muhtari.h), [state implementation](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/src/state.c), [API 8 tests](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/tests/api/v8.c), [state tests](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/tests/core/test_state.c))

## Table Stakes

| Feature | Why Expected | Complexity | v1.8 requirement, evidence, and confidence |
|---|---|---|---|
| Exact released API 8 profile and truthful capability | A snapshot-capable native API does not by itself qualify the LibFuturo adapter or every Muhtari configuration. | Medium | Pin and report the exact release/source, API, ABI, behavior revision, native state format, selected profile/configuration, and loaded diagnostic identity. Discover capability through the public API and advertise it only for the qualified route. The current Muhtari profile documents API 7 and snapshots as unsupported, so this is a requalification. **Evidence:** version fields and state calls are in the released header and API 8 test; the existing profile states its API 7 boundary. **Confidence:** MEDIUM upstream, HIGH project-local. |
| Complete battery-backed orderly A/B journey | The milestone's purpose is to compose machine restore with persistent battery/save custody across restart. | High | Process A captures while battery media is R2, commits a distinct selected host save R3, successfully closes the checkpoint, and exits normally. Fresh Process B loads the exact matching content/configuration, validates and imports R3 before positive guest work, restores the snapshot to R2, and confirms the selected host bytes and acknowledgment remain R3. Keep the battery identity and exact loaded extent checked (the existing Muhtari diagnostic profile defines `muhtari-battery-v1`, 34,816 bytes). **Evidence:** v1.7 requirements and [LC-HOST-01](../../../../../docs/contract.md#lc-host-01), [LC-SNAPSHOT-03](../../../../../docs/contract.md#lc-snapshot-03); released Muhtari state code serializes battery bytes and state tests exercise SaveKey/HSC state. **Confidence:** HIGH for project contract; MEDIUM for core behavior. |
| Exact matching envelope and pre-mutation refusals | State bytes are tied to a particular machine setup; a mismatch must not damage the receiver or its selected save. | High | Bind the LibFuturo checkpoint to its envelope version, exact LibFuturo and Muhtari build identities, native state format, profile/options, and loaded-content digest. Require B's identity to match before native restore; do not use A/B instance-local generations as identity. Corrupt, truncated, wrong-content, wrong-profile/configuration, and wrong-build inputs must fail closed while independent B continuation, the complete battery span, B's own generation, and R3 host bytes/acknowledgment remain unchanged. Muhtari's own state identity covers machine media/configuration but is not a replacement for LibFuturo's exact build binding. **Evidence:** [LC-SNAPSHOT-03](../../../../../docs/contract.md#lc-snapshot-03), [LC-SNAPSHOT-04](../../../../../docs/contract.md#lc-snapshot-04), v1.7 SNAP-15/17, and upstream state validation/tests. **Confidence:** HIGH project-local; MEDIUM upstream. |
| Independent continuation at both public consumer boundaries | Success status alone cannot show that CPU/device/audio/video continuation or package relocation is correct. | High | Prove expected post-restore guest progress and literal video/audio continuation with an independent oracle in both the source consumer and a separately relocated installed consumer, each with route-specific artifact identity. Check battery R2 as well. Muhtari's public counters expose frames, not source ticks, so do not invent or claim a tick measurement. **Evidence:** v1.7 SNAP-16/QUAL-03 requires independent continuation and two route results; the API 8 header exposes frame counters only. **Confidence:** HIGH for the accepted pattern; MEDIUM for released API details. |
| Host-selected save commit and fail-closed evidence | Restoring guest battery state rewinds machine memory; it must not silently rewrite the host's newer durable selection. | High | After restore, keep R3 selected until an explicit host commit of R2 succeeds. A controlled pre-rename staging failure preserves R3; after a successful replacement, reopen and verify exact identity, extent, and payload before advancing acknowledgment. Missing, mismatched, failed, or wrong-oracle route evidence must not qualify. Align the contract and Muhtari profile with the demonstrated boundary. **Evidence:** [LC-HOST-01](../../../../../docs/contract.md#lc-host-01), v1.7 SAVE-09/10 and QUAL-03. **Confidence:** HIGH. |

## Differentiators

| Feature | Value | Complexity | Decision |
|---|---|---|---|
| Same public machine-state contract over a contrasting native implementation | Shows that LibFuturo can describe a second core's own versioned state format and battery restore effects without pretending the native state bytes are portable between cores. | High | This is the technical differentiator of v1.8 and belongs in the complete slice. **Inference:** it provides useful compatibility evidence; no independent adopter demand is established. |
| Explicit machine-state versus durable-save separation | Makes the host's custody rule observable: B can restore R2 in memory while R3 remains the selected save until an explicit verified commit. | High | Include as the defining behavior, not as a new revision/history system. **Evidence:** v1.7 already selected and proved this distinction; v1.8 applies it to Muhtari API 8. |

## Anti-Features

| Anti-Feature | Why Avoid | What to Do Instead |
|---|---|---|
| Generic cross-core, cross-build, cross-version, or cross-platform state portability; a stable ABI/state-format promise or state migration | The released state has explicit format/behavior identity, and the project contract qualifies exact profiles/builds only. | Bind and qualify only the exact released Muhtari API 8 route on local macOS arm64. Treat future versions as new qualification subjects. |
| Broader Atari 7800 support across regions, devices, cartridge layouts, or arbitrary state sizes | API capability does not prove all Muhtari configurations through this adapter. | Limit support claims to the selected battery diagnostic and exact fixture/profile identity. |
| Core-owned checkpoint paths, battery save files, or durable acknowledgments | Muhtari exposes state and battery memory; persistence and readback belong to the host. | Keep serialization, file writes, close/reopen, recovery, and acknowledgment in the consumer. |
| Treating `guest_generation` as a cross-process revision or durable receipt | It is a core media-change token and is receiver-local; Muhtari increments it when restored battery bytes differ. | Compare B's own before/after value according to the selected profile and independently compare host-owned R2/R3 bytes. |
| Crash/power-loss guarantees, abrupt termination, `fsync`, uncertain post-rename recovery, or crash isolation | This proof covers successful close and orderly exit only; the core remains linked in-process. | Preserve the orderly restart and pre-rename failure limits from v1.7. |
| Hardware/browser qualification, release or publication, upstream/sibling actions, or the separate v1.3 NES gate | None is needed to answer this local selected-profile compatibility question; the NES release gate has its own blocked evidence. | Keep v1.8 on local macOS arm64 and leave those workstreams and external actions untouched. |
| Rewind UI, rewind history, rollback/netplay, input movies, compression, or a new revision-ID subsystem | These features do not help answer the selected compatibility question and need separate consumers and evidence. | Reuse the existing snapshot and host save operations; defer only if a concrete consumer establishes need. |

## Feature Dependencies

```text
Pin/requalify API 8 profile and exact fixture
  -> verify selected-profile capability and query exact native state extent
  -> Process A captures R2, commits host-selected R3, closes checkpoint, exits orderly
  -> Process B validates exact identity and imports R3 before guest work
  -> B restores snapshot to R2 and checks continuation, battery, generation, and host custody
  -> prove the same workflow in source and relocated installed consumers
  -> bind reports to artifacts and align contract/profile documentation
```

## MVP Recommendation

Prioritize the exact API 8 profile and one complete R2 → R3 → restore-to-R2 A/B workflow. Keep host checkpoint/save custody, import-before-advance, identity/refusal preservation, independent continuation, the pre-rename failure and verified explicit commit, source plus relocated installed routes, and aligned documentation in that same vertical slice. These are interdependent acceptance behaviors; splitting them would leave the cross-core proof incomplete.

Defer other profiles/cores and targets, migration or stable format promises, abnormal-termination durability, post-rename recovery, user-facing rewind features, and any general save-history mechanism. v1.8 is a maintainer-selected technical compatibility proof, not product-demand evidence.

## Sources

- Project evidence: [v1.7 requirements](../v1.7-REQUIREMENTS.md), [v1.7 research](../v1.7-RESEARCH.md), [shared contract](../../../../../docs/contract.md#lc-snapshot-01), and [current Muhtari profile](../../../../../docs/muhtari-profile.md#persistent-media-and-save-identity). **Confidence: HIGH** for LibFuturo's accepted contract and prior evidence.
- Exact upstream release: [Muhtari v0.11.1](https://github.com/szTheory/muhtari/releases/tag/v0.11.1), published 2026-11-02 at [source commit `d58f125`](https://github.com/szTheory/muhtari/commit/d58f125297c4d63a7a8108112a5eafff6f53a76a). **Confidence: MEDIUM**; release metadata and source identity were checked against the exact header, implementation, API 8 test, and state test at that commit.
- Primary API/behavior sources: [public header](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/include/muhtari.h), [state implementation](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/src/state.c), [API 8 test](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/tests/api/v8.c), [native state tests](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/tests/core/test_state.c). **Confidence: MEDIUM** per the research confidence seam for web-derived, cross-checked findings.
- Product-demand interpretation: the milestone is explicitly maintainer-selected, with no named independent adopter. Any adopter value described above is an inference, not measured demand. **Confidence: HIGH** from v1.7 research context.

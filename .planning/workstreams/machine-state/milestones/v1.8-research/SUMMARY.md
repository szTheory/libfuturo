# Project Research Summary

**Project:** libfuturo v1.8 — Muhtari API 8 Battery-Backed Fresh-Process Snapshot Proof
**Domain:** Native emulator-core integration and host-managed machine-state persistence
**Researched:** 2026-11-08
**Confidence:** MEDIUM

## Executive Summary

v1.8 is a bounded compatibility proof for one Muhtari API 8 profile, not a general emulator-state portability project. Use immutable Muhtari v0.11.1 at source commit `d58f125297c4d63a7a8108112a5eafff6f53a76a`. Keep the existing API 7 profile and default-off behavior unchanged; give API 8 its own opt-in profile/build identity and separate install prefix. The current CMake/C17 stack already fits, and API 8 provides caller-buffer state sizing, save, and load without a new dependency or public LibFuturo ABI.

The proof should carry the established host contract through one battery-backed, orderly A/B restart: A snapshots battery state R2, commits host-selected save R3, closes the checkpoint, and exits; fresh B validates and imports R3 before positive guest work, restores R2, and keeps R3 selected until a separate successful commit and readback. Prove independent continuation and refusal preservation through both the source consumer and a relocated installed consumer, each bound to its own artifacts. The main risks are confusing native state identity with exact host/core build identity, conflating restored guest media with the host save, and overstating orderly restart as crash durability. Bind exact identities, check receiver-local media generation and full-span bytes, and keep the claim limited to the selected route on local macOS arm64.

## Key Findings

### Recommended Stack

Use the existing CMake 3.25+ and C17 toolchain, CMake `FetchContent`, and Muhtari v0.11.1 at the exact source commit above. API 8 reports API 8, ABI 1, behavior revision 6, and native state format 1; verify these at both A and B. It adds the native state operations missing from the API 7 pin. No new library or language is needed. Keep the API 7 and API 8 builds separately identified and install API 8 to its own prefix because upstream versions share target, header, archive, and package paths. See [STACK.md](STACK.md).

### Expected Features

**Must have:**

- A separately identified, opt-in API 8 profile with exact release/build, configuration, content, and native state-format identity; API 7 behavior remains intact.
- One complete battery-backed A/B workflow, including orderly close/exit, fresh-process reopen, R3 import before guest advance, restore to R2, and explicit save commit/readback.
- Fail-closed mismatched or malformed state handling that preserves B's continuation, battery span, local generation, and selected R3 save.
- Independent, artifact-bound source and relocated installed public-consumer results, with literal continuation and wrong-oracle controls.

**Should have:**

- Evidence that the same public LibFuturo machine-state contract works over this contrasting native state implementation. This is compatibility evidence, not measured adopter demand.
- Clear separation of machine state, receiver-local media generation, and host durable save acknowledgment.

**Defer:** Other profiles, cores, targets, and platforms; cross-build/version/core portability; state migration or stability promises; crash, power-loss, or uncertain post-rename recovery; rewind/history/rollback features; hardware/browser qualification; releases, publication, and sibling-repository work. See [FEATURES.md](FEATURES.md).

### Architecture Approach

Add an API 8 dependency/profile route alongside the unchanged API 7 route. Route snapshot size, capture, and restore through the existing public `lf_*` calls and a Muhtari API 8 adapter. Keep a LibFuturo envelope around native bytes; preflight exact build/profile/configuration/content identity and extents before invoking Muhtari's validating-and-applying loader once. The adapter owns core state and continuation; host consumers own checkpoint and save files, process boundaries, acknowledgment, and independent output oracles. Prove source and relocated installed packages independently. See [ARCHITECTURE.md](ARCHITECTURE.md).

**Major components:**

1. **API 8 build/profile route** — pins and verifies the release, reports exact versions and identity, and remains separately packaged and default-off.
2. **Adapter and snapshot envelope** — exposes snapshot capability only for the qualified API 8 profile, checks identity and exact extents, and preserves receiver state on refusal.
3. **A/B consumers and supervisor** — own orderly process lifecycle, host save transactions, independent replay oracles, and separate source/relocated package evidence.
4. **Qualification and documentation** — bind results to actual artifacts and align contract/profile claims to demonstrated behavior.

### Critical Pitfalls

1. **Treating Muhtari's native identity as full build identity** — bind the host envelope to exact LibFuturo and Muhtari builds, API/ABI/behavior/state format, profile/configuration, and content digest before native restore.
2. **Testing only checksum corruption** — cover re-checksummed malformed fields, identity and extent mismatches, and prove every refusal preserves continuation and full battery media. CRC is not authentication.
3. **Mixing restored R2 media with selected R3 save state** — import R3 before guest advance; check the entire battery span after restore; retain host R3 and its acknowledgment through refusal and restore. Interpret generation as B-local and profile-defined.
4. **Missing pending SaveKey behavior or exact native sizing** — make the selected fixture/replay oracle cover the chosen transaction boundary; query state size after load and require exact native size on restore.
5. **Overstating the evidence or qualifying the wrong route** — require distinct processes, successful close and orderly exit, independent B reopen, and separate source/moved-package artifact identities. Do not claim crash durability or reuse Nesturbator/API 7 results as API 8 evidence.

## Implications for Roadmap

Research supports one complete phase; splitting the build, adapter, process proof, and relocated package proof would leave the compatibility claim incomplete.

### Phase 1: Qualify the Muhtari API 8 Battery-Backed A/B Route

**Rationale:** The profile identity, native state semantics, host save transaction, and consumer/package boundaries are interdependent parts of one acceptance proof.

**Delivers:** A distinct API 8 profile/build pinned to v0.11.1 and the exact commit; unchanged API 7/default-off behavior; a LibFuturo identity envelope and pre-mutation refusal handling; the orderly A/B R2-to-R3-to-R2 workflow with receiver-local generation interpretation and explicit successful save commit/readback; independent source and relocated installed consumer evidence; aligned contract and profile documentation.

**Addresses:** All table-stakes features, especially exact profile capability, full battery persistence, refusal preservation, independent continuation, and host-selected save custody.

**Avoids:** Build/profile conflation, native identity mistaken for host build identity, CRC-only validation, pending SaveKey loss, shared-output-only oracles, installed tests resolving source artifacts, and crash/power-loss claims.

### Phase Ordering Rationale

- Freeze the API 8 source, version, profile, and package identities first; only then can adapter state and result evidence be attributed correctly.
- Implement and exercise adapter identity/refusal behavior before building the process workflow, then run the completed workflow through both consumers.
- Keep source and moved installed results separate, and finish with one aligned contract/profile description of the proven route.

### Research Flags

- **Phase 1:** No broad `--research-phase` is recommended. The exact upstream release, API, native validation behavior, and local integration seams have been inspected. Use planning to settle the remaining profile/package identifiers and exact generated battery fixture/replay vector; validate behavior in the phase's implementation and consumer checks.
- **Standard patterns:** CMake source pinning, caller-buffer state APIs, host-owned file transactions, and relocated CMake package validation are established in the existing project and official documentation.

## Confidence Assessment

| Area | Confidence | Notes |
|---|---|---|
| Stack | MEDIUM | Official release/header/build information was cross-checked with the local API 7 integration. The API 8 route has not yet been compiled or qualified. |
| Features | MEDIUM | The host contract and v1.7 workflow are strong project evidence; native behavior is supported by the pinned source and tests. No independent adopter demand is established. |
| Architecture | MEDIUM | Current LibFuturo seams are well documented; upstream behavior was checked at the pinned source. Public profile and exported target/package names remain open. |
| Pitfalls | MEDIUM | Local contract risks are high confidence; exact upstream failure behavior was checked in source/tests but retains the research provider's medium confidence tier. |

**Overall confidence:** MEDIUM

### Gaps to Address

- Select the API 8 public profile ID and exported target/package identity while preserving API 7's current identity and default-off behavior.
- Lock the generated battery fixture and literal R2/R3 replay expectations, including whether the selected proof exercises a pending SaveKey page write. The current diagnostic profile's HSC-plus-SaveKey battery span is 34,816 bytes.
- Compilation, native integration, and the two consumer routes remain unverified until the phase; research does not imply the feature is implemented.

## Sources

### Primary (official upstream and project sources)

- [Muhtari v0.11.1 release](https://github.com/szTheory/muhtari/releases/tag/v0.11.1) and exact [source commit](https://github.com/szTheory/muhtari/tree/d58f125297c4d63a7a8108112a5eafff6f53a76a) — release identity and source provenance.
- [Muhtari API 8 header](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/include/muhtari.h), [embedding/state documentation](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/docs/embedding.md), [state implementation](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/src/state.c), and [native state tests](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/tests/core/test_state.c) — version fields, caller-buffer state API, validation, battery restore, and generation behavior.
- Project [v1.7 requirements](../v1.7-REQUIREMENTS.md), [shared contract](../../../../../docs/contract.md), [Muhtari profile](../../../../../docs/muhtari-profile.md), [Muhtari CMake probe](../../../../../cmake/MuhtariProbe.cmake), and [top-level CMake](../../../../../CMakeLists.txt) — accepted host workflow and current integration boundaries.
- Full source lists and evidence links are in [STACK.md](STACK.md), [FEATURES.md](FEATURES.md), [ARCHITECTURE.md](ARCHITECTURE.md), and [PITFALLS.md](PITFALLS.md).

---
*Research completed: 2026-11-08*
*Ready for roadmap: yes*

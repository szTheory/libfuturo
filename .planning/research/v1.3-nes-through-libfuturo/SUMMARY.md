# Project Research Summary

**Project:** libfuturo
**Domain:** Released emulator-core package integration through an installed SDK and native host
**Researched:** 2026-11-03
**Confidence:** MEDIUM

## Executive Summary

The v1.3 direction fits the existing C17/CMake SDK and native host architecture; no new framework or dependency is supported by the evidence. The important change is the consumer boundary: use an exact released Nesturbator library package and its version-bound profile, then run a licensed gameplay scenario through a relocated LibFuturo consumer and LibFuturo-owned host.

The public GitHub release API currently identifies v0.1.12 as an immutable release with platform library and runner archives and SHA-256 digests. That is a useful artifact-identity baseline, but the inspected release metadata does not establish the specific candidate profile/scenario receipt or required exact-candidate and resulting-main CI evidence. Package contents were not downloaded or executed, and live CI was not queried. Keep the accepted hard gate unresolved and block version-specific integration until a complete receipt and required results are available.

## Key Findings

### Recommended Stack

Keep the existing public C API, C17/CMake/CTest build, and single selected native host stack. Consume the exact released package via the mechanism declared by its receipt. Do not use the current source FetchContent pin or an unreleased sibling build as the released-package proof. See [STACK.md](STACK.md).

### Expected Features

**Must have:**
- A complete receipt for the exact package/source/build, profile and licensed scenario, plus the specified upstream CI results.
- A relocated installed consumer and LibFuturo-owned host that cannot load from the checkout, build tree or staging area.
- An independent oracle for a defined input sequence and expected gameplay progress/output.
- Identity-bound result evidence, calibrated wrong-result and mismatch controls, and orderly cleanup evidence.

**Differentiators:**
- The game-level oracle proves an input causes an expected observable gameplay result through the public host boundary, beyond package load or frame production.
- The same acceptance route rejects substituted or incomplete artifacts instead of relying on a developer's ambient environment.

**Defer:**
- Playstead, browser, other platforms/profiles, snapshots, broad game compatibility, hardware accuracy and software release.

### Architecture Approach

Nesturbator owns release/profile/scenario preparation and upstream CI. LibFuturo validates and consumes that receipt, installs the exact library, and proves it through the public API and a relocated host. The host owns physical input, serialized guest calls, output and cleanup; a separate oracle owns expected gameplay results. The route uses profile-declared format and timing, with manual stepping if cadence is not declared.

### Critical Pitfalls

1. **Gate bypass:** An existing release tag or local candidate pass is not enough; require the complete receipt and exact result identities.
2. **Identity conflation:** A source revision, package digest, profile revision and scenario digest are different facts; verify and report each.
3. **Timing assumptions:** The current adapter has no frame-rate cadence. Do not infer a real-time schedule from “NTSC” or reuse old host values.
4. **Self-oracle:** A core runner is not independent evidence; compare LibFuturo observations against separate expected values and a wrong-result control.
5. **Fixture rights:** Confirm the exact tested scenario's permission and notices before acquisition or redistribution.

## Implications for Roadmap

The accepted goal may need a candidate-independent preparation phase followed by a release-dependent gameplay proof phase. If the receipt and upstream results are not evidenced at the phase boundary, keep the integration phase blocked; do not substitute v0.1.12 or claim NES qualification from preparation work. The roadmap should map the gate, installed package boundary, independent oracle and evidence failure controls explicitly, continuing at Phase 9.

### Phase Ordering Rationale

- The external receipt determines the exact package, profile fields and licensed scenario, so version-specific adapter and host work depends on it.
- Consumer relocation and oracle/evidence harness work can be prepared independently but cannot qualify a route without the accepted release.
- Timing, video/audio handling and input mapping must come from the selected receipt rather than the existing Nesturbator or Muhtari implementation.

### Research Flags

- **Candidate-independent preparation:** Use current project code and this milestone's known gate; avoid further broad ecosystem searches.
- **Released-profile integration:** Review the exact receipt, package contents, profile schema, license terms and selected target before planning. This is a new evidence input, not an invitation to run upstream CI.

## Confidence Assessment

| Area | Confidence | Notes |
|------|------------|-------|
| Stack | HIGH | Current project toolchain and seams are directly visible in the checkout; exact candidate package integration remains unknown. |
| Features | MEDIUM | User-selected acceptance boundary and existing evidence requirements are clear; the licensed gameplay scenario remains unavailable until receipt. |
| Architecture | MEDIUM | Existing consumer/host boundaries are concrete; the released profile and package layout are not yet verified. |
| Pitfalls | MEDIUM | Gate, identity, oracle, relocation and license risks are directly tied to project context and current implementation. |

**Overall confidence:** MEDIUM

### Gaps to Address

- **Candidate receipt and exact upstream results:** Keep the integration dependency blocked until the published package/profile/scenario identity and required CI results are supplied and verified.
- **Released package layout and profile schema:** Inspect only after the gate; do not assume the existing `nesturbator-ntsc-v1` profile or CMake target applies.
- **Scenario-specific oracle and rights:** Derive the fixture digest, use/notice terms, input sequence and expected observations from the released scenario receipt.
- **Frame cadence:** Use the declared value or restrict the claim to manual stepping.

## Sources

### Primary (HIGH confidence)

- [Official latest-release API](https://api.github.com/repos/szTheory/nesturbator/releases/latest) — v0.1.12 release metadata, immutable marker and per-asset digests; accessed 2026-11-03.
- Current checkout: `cmake/NesturbatorProbe.cmake`, `src/nesturbator_adapter.c`, `docs/nesturbator-profile.md`, `tests/installed-consumer/`, `tests/installed-macos-host/`.
- Accepted scope and gate, now recorded in `.planning/PROJECT.md` and `.planning/PRODUCT-ROADMAP.md`.

### Limits

- The official repository pages were not available through web search/open in this session; the public release API was fetched read-only. No package archive was downloaded, no upstream CI run was queried or triggered, and no sibling repository was modified.
- The release API's `target_commitish` is not treated as proof that an attached binary was built from that commit.

---
*Research completed: 2026-11-03*
*Ready for requirements and roadmap: yes, with the receipt gate unresolved and explicit.*

# Research Summary: GabbaBoy v1.5 CGB MBC5 Battery Saves

**Project:** LibFuturo / GabbaBoy workstream  
**Domain:** Native console-emulation core and host integration  
**Researched:** 2026-11-15  
**Overall confidence:** HIGH for the pinned core capability and integration seams; MEDIUM for actual CGB persistence until this milestone qualifies it.

## Executive Summary

LibFuturo can extend its existing host-owned save workflow to one generated CGB MBC5 battery cartridge without changing its public save API, adding a dependency, or moving filesystem responsibility into the core. The pinned GabbaBoy v0.3.0 accepts cartridge type `$1B` with a 32 KiB ROM and 8 KiB battery RAM on its CGB-CPU-E profile, and exposes caller-buffered battery size/copy/import operations. That establishes core capability, not LibFuturo support.

Committed LibFuturo code at `dc23b901e838ba7d878ca050bd79edd29a8ec6ab` admits CGB ROM-only media; DMG MBC5 saves already use the public copy/import seam. The CGB battery adapter path, a CGB-distinct media identity, and the source plus relocated-installed save/restart proof are new work. Related consumer, fixture, build-contract, and support-document edits currently in the shared dirty worktree are experiments, not qualification evidence. Keep the outcome to this exact topology and use a separate identity, independent full-span oracle, and fresh-process restore before guest advancement.

## Key Findings

### Stack and core capability

Keep C17, CMake, the exact GabbaBoy v0.3.0 pin, optional/default-off packaging, and the public caller-buffered `lf_copy_media` / `lf_import_media` API. The pinned core has the needed `$1B` battery mapper and exact 8,192-byte non-timer RAM operations; no new library or public save-file API is indicated. See [stack research](STACK.md).

### User workflow

The host loads the exact native-CGB fixture, copies all 8,192 battery bytes under a CGB-specific media identity, and stores them in its own envelope. A fresh process validates that record and imports it before its first positive advance. Invalid identity, size, content, profile, configuration, digest, or replacement must preserve the guest and previous complete save. See [feature research](FEATURES.md).

### Architecture

Extend the CGB admission and loaded-media metadata paths, retaining existing DMG and CGB ROM-only behavior. Bind profile and cartridge type into a versioned CGB MBC5 media identity; reuse the existing generation and exact-span copy/import rules. Extend the generated fixture/oracle, source consumer, relocation staging, report validator, and support record. A CGB behavior-revision increment is recommended if that field communicates newly available behavior. See [architecture research](ARCHITECTURE.md).

### Critical pitfalls

1. Admit only type `$1B`, 32 KiB ROM, 8 KiB RAM, battery flag set, native CGB mode, and no RTC/rumble; reject neighbors before guest replacement.
2. Do not share the DMG MBC5 identity or treat guest generation as durable host-save acknowledgment.
3. Check every RAM byte against an independent oracle; a core export/round-trip is not an independent oracle.
4. Restore in a fresh process before guest advancement and prove invalid input or failed replacement preserves both live state and the prior save.
5. Bind source and relocated-installed reports to the same exact source, core, fixture, installation, and target. Do not infer CGB save support from DMG or ROM-only CGB results.

See [pitfall research](PITFALLS.md) for refusal boundaries and recovery limits.

## Implications for the Roadmap

### Phase 6: CGB MBC5 battery save and restart through public consumers

One phase is appropriate: admission, media identity, full-span copy/import, consumer-owned persistence, restart, refusal preservation, and installed-package proof form one observable user outcome with no independent release or platform boundary.

- **Delivers:** A host can preserve and restore one generated CGB MBC5 guest’s progress across processes through the public source and relocated-installed consumers.
- **Addresses:** Exact topology admission, CGB-specific media identity, independent 8 KiB oracle, before-advance restore, malformed/mismatched record refusal, and prior-save preservation.
- **Preserves:** DMG ROM-only/MBC1/MBC5 routes, CGB ROM-only and compatibility playback, API/ABI, dependency pin, and default-off build behavior.
- **Avoids:** Generic CGB battery admission, RTC/rumble, additional cartridge geometries or banks, snapshots, a LibFuturo save format, crash/power-loss guarantees, hardware or game-library claims, other platforms, and release/publication scope.

### Ordering and verification

First verify fixture/header literals, candidate-load metadata and battery extent cheaply. Compile the changed consumer object and run focused fixture/media checks before the canonical native route. Then qualify the same save/restart and refusal behavior through source and relocated-installed consumers, with path isolation that never changes live checkout/build permissions. Preserve the established CI route; only adjust CI after timing evidence shows repeatable avoidable cost.

The selected evidence target is local macOS arm64 against the pinned software core. The exact fixture’s erased RAM and guest writes remain runtime questions for Phase 6; existing DMG behavior is a pattern, not proof. No build or test was run for this research.

## Confidence Assessment

| Area | Confidence | Basis and remaining gap |
|---|---|---|
| Stack | HIGH | Exact committed pin and clean fetched core source/header establish the topology and APIs; LibFuturo must still qualify the route. |
| Features | HIGH for boundaries; MEDIUM for behavior | Existing public save contract and prior DMG flows are documented; no CGB battery consumer has passed. |
| Architecture | HIGH for seams; MEDIUM for runtime | Adapter and installed-consumer routes are concrete; new CGB media identity and restart behavior require implementation evidence. |
| Pitfalls | HIGH | Profile, mapper, extent, ordering, oracle and dirty-tree risks are directly evidenced; recovery claims stay limited to controlled replacement failure. |

### Gaps to close in Phase 6

- Confirm the generated fixture’s header, checksum, provenance, and exact native-CGB mode with a short preflight.
- Prove the full initial and changed 8,192-byte RAM span against independent expected data.
- Verify fresh-process restoration before positive advancement through both source and relocated-installed consumers.
- Verify failed imports, invalid save records, and controlled pre-rename failure preserve live guest state and the previous complete save.

## Sources

- [Stack and pinned-core evidence](STACK.md)
- [Feature and user-flow boundaries](FEATURES.md)
- [Adapter and consumer architecture](ARCHITECTURE.md)
- [Failure modes and acceptance pitfalls](PITFALLS.md)
- Archived [v1.4 requirements](../../milestones/v1.4-REQUIREMENTS.md) and [audit](../../milestones/v1.4-MILESTONE-AUDIT.md)
- Prior [v1.2 save qualification](../../milestones/v1.2-phases/03-dmg-battery-save-consumer-proof/03-QUALIFICATION.md) and [v1.3 research](../v1.3-mbc5/SUMMARY.md)
- Pinned GabbaBoy v0.3.0 source, public header, and [cartridge/save contract](https://github.com/szTheory/gabbaboy/blob/a3f3390451f9a893aa47475f15a722ada86daaa6/docs/cartridge-and-saves.md)

---
*Research completed: 2026-11-15.*

# GabbaBoy v1.3 MBC5 Battery Save Research Summary

**Workstream:** GabbaBoy v1.3  
**Research dates:** 2026-11-13 to 2026-11-14  
**Overall confidence:** MEDIUM-HIGH for the bounded scope and existing seams; runtime qualification remains open.

## Executive Recommendation

Deliver one generated DMG cartridge route: MBC5 type `$1B`, 32 KiB ROM, and 8 KiB battery RAM. Keep C17, CMake, the optional/default-off GabbaBoy dependency, the public API/ABI, and the host-owned save boundary. The pinned GabbaBoy v0.3.0 already provides caller-buffered battery-size, copy, and import APIs, so LibFuturo can extend its adapter and existing source and relocated-installed consumer journeys without a dependency bump or new persistence API.

This is not yet LibFuturo MBC5 support: the pinned core APIs establish upstream capability, while the LibFuturo adapter and consumers still need to qualify admission, full-span media behavior, and restart restore. The local MBC5 emulator corpus does not exercise battery RAM and cannot qualify it. No Muhtari capability is needed for this outcome; existing Muhtari checks remain compatibility regressions only.

## Recommended Scope and Acceptance

Accept only the exact `$1B`/32 KiB/8 KiB topology. Generate and document a separate fixture with its header checksum, byte provenance, license, and SHA-256. Use an independent literal oracle for all 8,192 RAM bytes; do not generate expected data through GabbaBoy export. A source consumer and a relocated installed-package consumer should each prove erased contents, guest-written progress, distinct MBC5 media identity, exact extent, refusal of wrong identity or size, and successful import before the first positive advance in a fresh process.

Retain MBC1 `$03` and ROM-only behavior, API/ABI stability, default-off packaging, and the existing API 7 and Muhtari API 8 regression routes. Keep save envelope, file operations, commit, and durable acknowledgment consumer-owned. Treat guest generation as a core change token, not proof that a host save is durable.

## Key Implementation Seams

- **Adapter admission and identity:** Extend `info_is_selected_rom` and load-time battery checks in [`src/gabbaboy_adapter.c`](../../../../../src/gabbaboy_adapter.c) for only `$1B`, 32 KiB ROM, 8 KiB RAM, and the battery flag. Capture the native battery extent and load generation baseline; reject any extent other than 8,192 bytes. Give MBC5 a mapper-specific media identity instead of reusing MBC1's.
- **Public media boundary:** Reuse existing `lf_copy_media` / `lf_import_media` dispatch and GabbaBoy caller-buffer APIs. Keep the core's RAM pointers private and preserve exact identity/extent validation and import-before-positive-advance semantics. No public header or API revision change is indicated.
- **Fixture and consumers:** Add an MBC5 fixture and independent oracle alongside, not in place of, the MBC1 data. Extend source and relocated-installed consumers and their report/identity validation so the installed route uses only the moved package and staged consumer artifacts.
- **Build and documentation:** Keep the pin in [`cmake/GabbaBoyProbe.cmake`](../../../../../cmake/GabbaBoyProbe.cmake), default-off behavior, and current CI topology. Register the new focused evidence in the existing GabbaBoy route and document the bounded support claim.

## Pitfalls and Scope Boundaries

1. **Accidentally admit broader cartridge shapes.** An 8 KiB RAM size alone is insufficient. Reject other MBC5 types, ROM/RAM geometries, RTC, and rumble; probe before replacing an active guest.
2. **Overclaim MBC5 banking.** A 32 KiB image exercises only two fixed ROM banks. Limit claims to the literal fixture and tested battery route; it proves no larger-ROM or RAM-bank behavior.
3. **Confuse mapper identity or generation with persistence.** MBC1 and MBC5 spans are both 8 KiB but are not interchangeable. Bind the MBC5 identity in copy/import and in the consumer envelope; keep guest generation distinct from host file revision and durable acknowledgment.
4. **Restore invalid or late data.** Validate content, profile, configuration, media identity, extent, and payload digest before import, then import before guest work. Preserve the existing injected pre-rename failure check; do not claim crash or power-loss durability.
5. **Treat emulator passes as RAM evidence or dirty code as baseline.** The MBC5 emulator corpus does not test RAM. Use generated writes plus the independent full-span oracle. Base claims on committed LibFuturo code, not unrelated uncommitted CGB work.

## Alternatives and Deferments

No dependency update, public API/ABI revision, LibFuturo save-file format, Muhtari feature, new CI job, or speculative build optimization is justified. Defer other MBC5 types and sizes, `$1E` rumble, MBC2/MBC3 and RTC, CGB battery saves, snapshots, retail-game or hardware claims, other platforms, hosted qualification, and crash/power-loss durability. Keep existing Muhtari routes only as API compatibility regressions.

## Evidence, Confidence, and Gaps

| Area | Confidence | Basis and remaining gap |
|---|---|---|
| Stack | HIGH for the committed pin/build; MEDIUM for upstream behavior | Committed CMake pins GabbaBoy v0.3.0 at `a3f3390451f9a893aa47475f15a722ada86daaa6`; local pinned header/docs agree on `$1B` and caller-buffered battery APIs. LibFuturo has not qualified them. |
| Features | HIGH on boundaries and deferments | Committed v1.2 scope defers MBC5; selected topology and acceptance derive from the exact pinned API. Runtime proof remains outstanding. |
| Architecture | HIGH on existing seams; MEDIUM on proposed route | Committed adapter and consumer boundaries are concrete. Exact `$1B` load/restart behavior and report/envelope compatibility require implementation evidence. |
| Pitfalls | HIGH for header, identity, and evidence risks | Risks are grounded in the selected header geometry and known save boundary; the emulator corpus is not RAM coverage. |

**Committed versus dirty evidence:** Repository HEAD at research time was `4fb377ddf6b097d9d493ba820f1402ed85f9e405`. That committed LibFuturo baseline accepts ROM-only `$00` and MBC1 battery `$03`, not MBC5. The shared worktree has unrelated dirty changes, including CGB profile and consumer work; those changes do not establish committed CGB state or MBC5 support. The local GabbaBoy dependency checkout is clean at the pinned v0.3.0 SHA, which is upstream capability evidence only. No tests were run for this research synthesis.

**Planning gaps:** Verify the fixture/oracle literals, exact core battery extent and generation delta, fresh-process source and relocated-installed restore, wrong-identity/size refusal without disturbing the active guest, and envelope/report compatibility during implementation. Run short fixture/load/media preflights before the several-minute canonical compatibility route.

## Sources

- Detailed findings: [STACK.md](STACK.md), [FEATURES.md](FEATURES.md), [ARCHITECTURE.md](ARCHITECTURE.md), and [PITFALLS.md](PITFALLS.md).
- Committed LibFuturo baseline: [`src/gabbaboy_adapter.c`](../../../../../src/gabbaboy_adapter.c), [`include/libfuturo/libfuturo.h`](../../../../../include/libfuturo/libfuturo.h), and [`cmake/GabbaBoyProbe.cmake`](../../../../../cmake/GabbaBoyProbe.cmake).
- Pinned GabbaBoy v0.3.0 sources: [public header](https://github.com/szTheory/gabbaboy/blob/a3f3390451f9a893aa47475f15a722ada86daaa6/include/gabbaboy/gabbaboy.h), [cartridge and battery-save contract](https://github.com/szTheory/gabbaboy/blob/a3f3390451f9a893aa47475f15a722ada86daaa6/docs/cartridge-and-saves.md), and [native integration guide](https://github.com/szTheory/gabbaboy/blob/a3f3390451f9a893aa47475f15a722ada86daaa6/docs/native-integration.md).
- Prior scope and qualified save pattern: [v1.2 requirements](../../milestones/v1.2-REQUIREMENTS.md) and [v1.2 MBC1 qualification](../../milestones/v1.2-phases/03-dmg-battery-save-consumer-proof/03-QUALIFICATION.md).

---
*Synthesis completed: 2026-11-14.*

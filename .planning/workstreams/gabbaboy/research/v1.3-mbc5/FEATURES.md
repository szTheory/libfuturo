# Feature Research: GabbaBoy v1.3 MBC5 Battery Save

**Researched:** 2026-11-14  
**Confidence:** High on scope/deferments; medium on runtime behavior until the LibFuturo route is implemented and verified.

## User outcome

A LibFuturo host can preserve progress from one generated DMG MBC5 battery-backed cartridge using the existing public media API, then restore it before guest execution in a fresh process. The first route is deliberately one exact topology: 32 KiB ROM, MBC5 type `$1B`, and 8 KiB battery RAM (RAM-size code `$02`).

## Table stakes

1. Accept the selected `$1B` fixture only after validating its exact ROM/RAM header, profile, and source identity; reject unsupported MBC5 shapes without disturbing the active guest.
2. Copy and import the complete 8,192-byte battery image through `lf_copy_media` and `lf_import_media`, with a distinct MBC5 media identity and the existing caller-owned buffer contract.
3. Demonstrate guest-written progress with independent literal fixture/oracle data, a host-owned save envelope, orderly close, fresh-process restore before the first positive advance, and continued progress.
4. Repeat the consumer journey from the relocated installed package, without reaching into the checkout or build tree.
5. Retain ROM-only and MBC1 `$03` behavior, default-off packaging, the public API/ABI, and existing API 7 and Muhtari API 8 regressions.

## Deferred

- Other MBC5 types, ROM sizes, RAM sizes, bank combinations, and `$1E` rumble behavior.
- MBC2/MBC3, RTC catch-up, CGB battery saves, snapshots, broader retail-game compatibility, hardware claims, other platforms, hosted qualification, and public API/ABI changes.
- Any LibFuturo-defined save-file format or power-loss/crash durability claim; the persistence envelope remains consumer-owned.

## Evidence and limits

The committed [v1.2 requirements](../../milestones/v1.2-REQUIREMENTS.md) explicitly defer MBC5. Committed HEAD supports the existing MBC1 `$03` save journey but does not admit MBC5. The exact pinned GabbaBoy v0.3.0 header and support notes list MBC5 `$1B` with 8 KiB RAM and caller-buffered battery operations. The local Mooneye MBC5 corpus does not test RAM, so its pass count cannot establish this feature. The support notes currently in `docs/support/` and fetched source under `build/` are local, uncommitted evidence about the dependency pin; they are not completed LibFuturo qualification.

Sources: [committed adapter](../../../../../src/gabbaboy_adapter.c), [public API](../../../../../include/libfuturo/libfuturo.h), the [locally fetched pinned-source support record](../../../../../build/gabbaboy/_deps/gabbaboy-src/docs/support/v0.3.0.md), and the exact local GabbaBoy v0.3.0 header/docs under `build/gabbaboy/_deps/gabbaboy-src`. The fetched dependency path is build output, not committed LibFuturo implementation evidence.

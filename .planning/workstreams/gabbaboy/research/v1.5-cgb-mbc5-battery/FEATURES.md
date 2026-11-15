# Feature Research: GabbaBoy CGB MBC5 Battery Saves

**Workstream:** GabbaBoy v1.5  
**Researched:** 2026-11-15  
**Confidence:** High for the existing public save boundary and selected scope; medium for CGB runtime behavior until LibFuturo qualifies it.

## User outcome

A LibFuturo host can keep game progress from one generated CGB MBC5 battery-backed cartridge, close the process, and restore that progress before the next process advances the guest. The bounded candidate is cartridge type `$1B`, a 32,768-byte ROM, and exactly 8,192 bytes of battery RAM. It uses the already public `lf_copy_media` / `lf_import_media` contract, so the host owns storage and LibFuturo does not introduce a save-file API.

This is a separate outcome from v1.4, whose qualified CGB content is ROM-only and whose requirements explicitly defer CGB battery media and saves. v1.4 passed its audit; this work does not reopen that qualification or change its evidence.

## Table stakes

| Feature | Why expected | Complexity | Evidence boundary |
|---|---|---:|---|
| Admit only the selected CGB MBC5 fixture after validating profile, cartridge type, ROM/RAM sizes, and battery flag | Hosts need a predictable supported-content boundary; accepting the wrong shape can attach a save to unrelated media | Medium | One generated `$1B` / 32 KiB ROM / 8 KiB RAM fixture; reject unsupported variants without replacing the current guest |
| Copy the complete 8,192-byte save span with a CGB-specific media identity | DMG MBC5 and CGB MBC5 have equal extents but represent different profile/content media | Medium | Public source and relocated-installed consumer; independent full-span byte oracle |
| Restore a host-owned record before guest work in a fresh process | A save that cannot survive restart does not preserve progress | Medium | Save after guest writes, close, reload the same content, validate the record, import before the first positive advance, then prove continued progress |
| Reject malformed or mismatched records without mutation | Wrong content/profile/identity/extent must not corrupt the selected guest or replace a prior save | Medium | Negative controls for invalid identity, exact extent, envelope metadata/digest, and a controlled pre-rename replacement failure |
| Retain existing behavior and packaging | The feature must not regress DMG save users or make GabbaBoy an implicit build dependency | Medium | Existing DMG ROM-only, MBC1, and MBC5 routes; CGB optional/default-off; no public API/ABI or dependency-pin change |
| Prove the user flow through both source and installed-package boundaries | Source-only tests cannot catch missing installed headers, symbols, or consumer access to build artifacts | High | Pair exact-source and relocated installed reports; deny the installed process access to checkout/build paths without changing their permissions |

## Recommended user flow

1. The host selects `gabbaboy-cgb-v1` / `gabbaboy-cgb-default` and attempts to load a ROM. LibFuturo validates the exact supported header topology before replacing a running guest.
2. The host asks `lf_copy_media` for the complete battery image. LibFuturo returns the exact extent, a CGB MBC5 identity distinct from DMG MBC5, and a guest media-generation token. The token indicates guest media changes; it is not the host's file revision or a durability acknowledgment.
3. The host stores the bytes using the existing consumer-owned save envelope and orderly replacement flow. Bind the record to the selected core/profile/configuration/content and media identity. Do not add host filesystem ownership to the core adapter.
4. A new process loads the same cartridge, checks all record identity, length, and digest fields, then imports the 8,192 bytes before its first positive advance. The consumer verifies that expected progress continues.
5. A mismatched or malformed record is refused before import. A failed save replacement preserves the previous complete record and acknowledgment. The guest remains unchanged on failed content replacement where the API promises that preservation.

Initial erased bytes and post-write values should be established from the pinned core with a short fixture/load/media preflight and an independent literal oracle; do not assume the expected contents from the prior DMG route.

## Differentiators

- **One consistent host contract across profiles:** CGB battery persistence extends the same caller-buffered media boundary already used for DMG saves, allowing a host to own one storage strategy while media identities keep records separate.
- **Refusal-safe restart:** The feature demonstrates that invalid stored data cannot silently become game state and cannot destroy the prior saved record.

These are project-value improvements in ownership and failure behavior, not claims about compatibility with commercial games or physical devices.

## Anti-features and explicit deferments

| Do not add now | Why | Better bounded choice |
|---|---|---|
| A LibFuturo save-file or filesystem API | Storage and durable acknowledgment belong to the host; a new format would widen API and compatibility scope | Reuse the existing public media copy/import operations and consumer-owned envelope |
| Shared DMG/CGB MBC5 identity | Equal byte length does not make the media interchangeable | Give CGB MBC5 a distinct profile/media identity and validate it end to end |
| Generic CGB battery support | Header flags, sizes, mapper variants, and peripheral semantics are broader than this evidence | Admit only `$1B`, 32 KiB ROM, 8 KiB RAM for this milestone |
| RTC, rumble, MBC2/MBC3, other MBC5 RAM/ROM geometries, or bank behavior | These add independent hardware/model and persistence rules | Defer each until its own exact consumer scenario is selected |
| Snapshot integration or crash/power-loss durability | These are different state and failure guarantees | Keep the existing orderly process restart and controlled pre-rename recovery boundary |
| Hardware, retail-game, broad compatibility, browser, other-platform, hosted, or release claims | Current acceptance is generated-fixture, local macOS arm64 consumer evidence | Keep claims tied to the exact fixture, pin, source/install pair, and platform actually tested |

## Feature dependencies

```text
Exact generated CGB MBC5 header and oracle
  -> adapter admission and CGB-specific media identity
     -> public copy/import and refusal controls
        -> host-owned envelope and fresh-process restore
           -> relocated installed-consumer proof and support record
```

The fixture/header and public boundary should be checked cheaply before running the long canonical suite. The installed consumer and canonical command should reuse the established route rather than introduce a separate CI topology without timing evidence.

## Baseline and evidence status

- Committed LibFuturo HEAD at research time is `dc23b901e838ba7d878ca050bd79edd29a8ec6ab`. The committed adapter accepts CGB ROM-only content; the v1.4 requirements and audit explicitly say CGB battery saves remain excluded. No committed LibFuturo CGB MBC5 save workflow is established.
- The tracked adapter and public header were clean. The shared worktree has dirty edits to `tests/installed-consumer/gabbaboy_session.c` and `docs/support/gabbaboy-cgb-v1.md`; those experiments are not acceptance evidence for CGB MBC5 persistence.
- The v1.2/v1.3 DMG save qualification supplies a useful existing pattern: independent full-span oracle, copy/import, host-owned record, fresh-process import before positive guest work, refusal preservation, and source plus relocated installed consumers. It proves DMG routes only.
- The selected GabbaBoy v0.3.0 dependency pin and its local fetched source are capability evidence, not LibFuturo qualification. Do not count dependency source or dirty consumer changes as proof that this workflow works.

## Sources

- [Committed LibFuturo public media declarations](../../../../../include/libfuturo/libfuturo.h) — caller-owned buffers, exact media extent, guest generation semantics, and import-before-positive-advance contract.
- [v1.4 archived requirements](../../milestones/v1.4-REQUIREMENTS.md) and [audit](../../milestones/v1.4-MILESTONE-AUDIT.md) — CGB battery work was explicitly deferred; ROM-only CGB qualification passed.
- [v1.2 battery qualification](../../milestones/v1.2-phases/03-dmg-battery-save-consumer-proof/03-QUALIFICATION.md) and [v1.3 feature research](../v1.3-mbc5/FEATURES.md) — existing DMG acceptance and save recovery pattern.
- [CGB support record](../../../../../docs/support/gabbaboy-cgb-v1.md) — currently describes ROM-only generated CGB fixtures and limits; its present worktree edits are dirty and not evidence for this feature.

---
*Feature research for GabbaBoy v1.5 CGB MBC5 battery saves.*

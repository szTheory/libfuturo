# Research Summary: GabbaBoy v1.6 CGB MBC1 Battery Saves

**Project:** LibFuturo / GabbaBoy workstream  
**Domain:** Native console-emulation core and host integration  
**Researched:** 2026-11-18  
**Confidence:** High that the exact pinned core exposes the needed MBC1 and battery APIs; behavior through LibFuturo remains unqualified until the new fixture route passes.

## Recommendation

Select one additional CGB battery topology as GabbaBoy v1.6: a generated native-CGB MBC1 type `$03` cartridge with 32 KiB ROM and 8 KiB battery RAM, with no RTC or rumble. Exercise it through the existing caller-buffered media API and host-owned save/restart consumer path. Keep its media identity distinct from DMG MBC1 and CGB MBC5.

This promotes the archived v1.5 future requirement CONTENT-05. It is an independent LibFuturo profile capability, not a Playstead requirement or an integration dependency.

## Evidence

- The v1.5 archived requirements explicitly allow a future milestone to select another CGB battery cartridge topology with its own fixture and consumer evidence.
- In the locally fetched, exact pinned GabbaBoy v0.3.0 source (`a3f3390451f9a893aa47475f15a722ada86daaa6`), the public header documents standard MBC1 types `$01`–`$03`, including the 8 KiB RAM header configuration, and the public API exposes caller-buffered battery size/copy/import.
- LibFuturo's current adapter admits DMG MBC1 `$03` with 32 KiB ROM and 8 KiB RAM, but the CGB profile admits battery media only for native-CGB MBC5 `$1B`; CGB MBC1 is currently rejected. If admitted without a new identity branch, the current metadata selection would risk assigning the DMG MBC1 identity.
- The CGB support record currently qualifies only one CGB battery topology: MBC5 `$1B`. The existing DMG MBC1 fixture is DMG-scoped and cannot be reused unchanged as CGB behavior evidence.
- The pinned core's MBC1 evidence is scoped to its DMG software profile. Its header parser accepts the CGB execution mode, but this does not constitute upstream CGB/MBC1 qualification. The LibFuturo claim must remain limited to the exact generated fixture and software consumer route.

Relevant local primary-source files:

- Pinned core public header: `build/gabbaboy/_deps/gabbaboy-src/include/gabbaboy/gabbaboy.h`
- Pinned core implementation and cartridge table: `build/gabbaboy/_deps/gabbaboy-src/src/core/gabbaboy.c`
- Pinned core MBC1 evidence limits: `build/gabbaboy/_deps/gabbaboy-src/docs/mbc1-evidence.md`
- LibFuturo admission and media identity: `src/gabbaboy_adapter.c`
- Current support boundary: `docs/support/gabbaboy-cgb-v1.md`
- Prior selected scope: `milestones/v1.5-REQUIREMENTS.md`, especially future requirement CONTENT-05

## Design and verification implications

1. Select only a native-CGB `$80` header, cartridge type `$03`, ROM code `$00`, RAM code `$02`, the battery flag, and no RTC/rumble. Reject unsupported neighboring tuples and compatibility-mode battery media before replacing a live guest.
2. Give the route the independent identity `gabbaboy-cgb-mbc1-battery-v1`; never alias it to DMG MBC1 or CGB MBC5 because identity controls save ownership and import compatibility.
3. Generate a separate CGB fixture and independent full-span oracle. Do not change the existing DMG fixture's mode header in place or derive expected save bytes from the core's export.
4. Verify caller-owned copy/import behavior and fresh-process restore before positive guest advancement. Reuse the existing host-owned save envelope and controlled pre-rename failure boundary; do not add a public save format.
5. Verify both source and relocated installed consumers, bind the reports to exact source/core/fixture/install/consumer identities, preserve checkout/build/staging denial, and retain existing DMG, CGB MBC5, CGB playback, API 7, and Muhtari API 8 regressions.
6. Run exact-header/fixture checks and compile the changed consumer before the longer canonical route. Consider CI efficiency only from observed timings; do not add cache, shard, retry, job, or dependency without evidence.

## Limits and unresolved evidence

The outcome would qualify one generated fixture on the local macOS arm64 software model. It would not establish retail-game behavior, all CGB MBC1 variants, MBC1M, compatibility-mode saves, other geometries, RTC, rumble, snapshots, hardware accuracy, other platforms, hosted CI, or Playstead interoperability. If the exact pinned core rejects or fails this bounded native-CGB route, stop and record that result before broadening scope or changing the upstream dependency.

An attempted web fetch of the pinned upstream GitHub pages was blocked by the browsing service. This research therefore relies on the exact pinned source and documentation already fetched by the declared LibFuturo build, plus the repository's archived requirements; it does not infer facts from unrelated emulator implementations.

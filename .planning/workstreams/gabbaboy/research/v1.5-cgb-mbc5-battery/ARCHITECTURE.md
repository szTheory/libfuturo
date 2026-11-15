# GabbaBoy v1.5 Architecture Research

**Workstream:** `gabbaboy`  
**Milestone:** v1.5 CGB MBC5 battery-backed save persistence  
**Researched:** 2026-11-15  
**Confidence:** HIGH for the LibFuturo seams and pinned core contract; medium for the proposed consumer route until implemented and run.

## Recommended Architecture

Keep the existing in-process core and thin C adapter. Extend the current CGB content-admission and loaded-media metadata paths for one generated native-CGB MBC5 battery cartridge. Reuse the public caller-buffered media API and the existing consumer-owned save/restart harness. No new public operation, dependency, filesystem API, or save format is indicated.

```text
Generated CGB MBC5 ROM + independent RAM oracle
                 |
                 v
  public profile/load -> CGB adapter -> pinned GabbaBoy core
                 |                         |
                 +-- lf_copy_media <-------+-- caller-owned 8 KiB buffer
                 +-- lf_import_media ----->+-- exact media identity/extent
                 |
                 v
  consumer-owned save envelope and file replacement
  (writer process -> fresh restorer process, import before advance)
                 |
                 v
  source consumer + relocated installed consumer
```

## Existing Boundaries and Minimal Changes

| Boundary | Current behavior at committed HEAD `dc23b90` | v1.5 change |
|---|---|---|
| Profile and content selection | `gabbaboy-cgb-v1` / `gabbaboy-cgb-default` supports the header-selected native CGB and DMG-compatibility paths, but the CGB branch of `info_is_selected_rom` admits only ROM-only type `$00`, 32 KiB/no-RAM content. | Admit only the selected battery topology in addition to current CGB ROM-only cases: MBC5 type `$1B`, ROM code `$00` (32 KiB), RAM code `$02` (8 KiB), battery flag set, no RTC/rumble, and native `GBB_MODE_CGB` execution. Keep current DMG-compatibility battery-free and other MBC5 geometries/types rejected before replacing the active guest. |
| Loaded media state | The adapter already stores content-dependent battery extent, load-relative generation baseline, and an immutable identity. It queries `gbb_battery_size` and `gbb_battery_generation` on accepted battery loads. | Reuse these fields for CGB MBC5 after requiring the exact 8,192-byte extent. Select identity by both profile and cartridge type, for example `gabbaboy-cgb-mbc5-battery-v1`; the current `$1B` identity is DMG-specific and must not be reused across profiles. |
| Public media API | `lf_copy_media` and `lf_import_media` expose caller-owned byte spans. Copy stages native bytes before publishing them; import checks loaded state, identity, exact extent, and the pre-positive-advance boundary before calling the core. | Reuse these functions unchanged. Test a CGB-specific identity, 8,192-byte exact span, generation checkpoints, capacity/identity/extent refusals, and refusal after positive guest advance. Preserve destination sentinels and selected guest/media on refusal. |
| Profile metadata | CGB currently reports behavior revision 1, API revision 1, and content-dependent media extent 0. | Report the newly supported media capability and increment CGB behavior revision to 2, following the v1.3 precedent that advanced DMG behavior revision 2→3 for MBC5 battery behavior. Keep API revision, public layouts, profile/configuration IDs, and zero profile-level media extent unchanged. |
| Consumer persistence | Existing v1.2/v1.3 routes keep the envelope, digest, file operations, replacement, and durable acknowledgment in the test consumer. Fresh writer/restorer processes prove guest progress and import before first positive advance. | Extend that test-only envelope/route selection to bind the CGB profile, configuration, CGB media identity, content digest, exact extent, and payload digest. Keep guest generation separate from host save revision/acknowledgment; do not add a public save-file promise. |
| Installed package | The canonical route qualifies source and a relocated installed package. `relocate-gabbaboy.sh` stages the consumer sources and validates required report markers plus checkout/build path denial. | Stage and check every new CGB MBC5 fixture/oracle header in the relocated source tree. Add required CGB MBC5 rows to the existing paired report and strict result validator; bind both reports to the same tested source, pinned core, fixture, install and consumer identities. |

The API documentation already defines the ownership and timing needed here: import is permitted after load and before the first positive advance; successful copy returns an independent caller-owned span; generation is guest media change information, not host durability acknowledgment. Keep the CGB profile's existing header-selected mode semantics. A narrow fixture should use the existing native-CGB diagnostic program with an MBC5 `$1B` header, 32 KiB ROM, and 8 KiB RAM; retain current CGB ROM-only and DMG-compatibility cases as regressions.

## Core Capability Evidence

The tracked CMake probe pins GabbaBoy v0.3.0 at `a3f3390451f9a893aa47475f15a722ada86daaa6`. The local dependency source at that exact revision is clean. Its cartridge type table marks `$1B` as MBC5, battery-backed, and RAM-capable. `validate_header` accepts RAM size code `$02` as 8 KiB for that type and applies the normal exact 32 KiB declared-ROM-length and checksum checks. The public header documents caller-buffered `gbb_battery_size`, `gbb_copy_battery`, `gbb_import_battery`, and `gbb_battery_generation`; its docs say MBC5 battery exports are the cartridge RAM bytes. The CGB profile selects native/compatibility mode from header `$143` and rejects PGB execution mode. This establishes core API feasibility, not LibFuturo qualification or hardware/game compatibility.

## Consumer Evidence Plan

Use one independently generated ROM fixture and a separate literal oracle for all 8,192 RAM bytes; do not derive expected RAM by copying from the core. The source consumer should cover:

1. Exact admission of `$1B/$00/$02` and refusal of wrong mapper, ROM/RAM size, battery flag, RTC/rumble, malformed checksum, and unsupported execution mode, including failed replacement while another guest is loaded.
2. Erased `$FF` media, a guest-written progress byte, full-span copy against independent literals, CGB-specific media identity, and load-relative generation behavior.
3. Fresh-process restore of that exact save before any positive advance, continued guest progress, and idempotent byte-identical export.
4. Malformed or mismatched save-envelope fields, foreign DMG media identity, wrong extent/digest/content/profile/configuration, and controlled pre-rename replacement failure; prove zero import on invalid data and preservation of the prior complete save and acknowledgment.
5. The same cases through the relocated installed consumer, which must work without checkout/build access.

Run compile/fixture/header consistency checks and focused source-consumer cases before the several-minute canonical route. Keep the canonical local check as the same route used in CI; add no CI job or topology change unless timings identify a repeated bottleneck.

## Evidence and Dirty-Tree Boundary

At research time LibFuturo HEAD was `dc23b90`; `src/gabbaboy_adapter.c` and the public header are clean at that commit. The adapter's committed CGB admission still excludes battery cartridges. The shared worktree has dirty changes to `CMakeLists.txt`, `tests/installed-consumer/gabbaboy_session.c`, `tests/installed-consumer/gabbaboy_fixture.h`, `tests/fixtures/gabbaboy/README.md`, relocation/check scripts, and unrelated workstreams. Treat all those working-tree edits as user-owned experiments until committed and reviewed; they are not baseline implementation or passing evidence. Do not overwrite or reset them. Existing v1.2/v1.3 qualification records and the archived v1.4 source/installed route are committed historical evidence for their named scopes only.

## Sources

- Committed LibFuturo: [`src/gabbaboy_adapter.c`](../../../../../src/gabbaboy_adapter.c), [`include/libfuturo/libfuturo.h`](../../../../../include/libfuturo/libfuturo.h), and [`cmake/GabbaBoyProbe.cmake`](../../../../../cmake/GabbaBoyProbe.cmake).
- Pinned GabbaBoy source/docs: `build/gabbaboy/_deps/gabbaboy-src/src/core/gabbaboy.c` (`cart_type_table`, `validate_header`), `include/gabbaboy/gabbaboy.h` (profile and battery APIs), and `docs/cartridge-and-saves.md` (battery API contract).
- Existing consumer patterns: [v1.2 qualification](../../milestones/v1.2-phases/03-dmg-battery-save-consumer-proof/03-QUALIFICATION.md), [v1.3 qualification](../../milestones/v1.3-phases/04-dmg-mbc5-battery-save-consumer-proof/04-QUALIFICATION.md), and [v1.4 qualification](../../milestones/v1.4-phases/05-cgb-profile-current-baseline-requalification/05-06-QUALIFICATION.md).

---
*Architecture research for GabbaBoy v1.5.*

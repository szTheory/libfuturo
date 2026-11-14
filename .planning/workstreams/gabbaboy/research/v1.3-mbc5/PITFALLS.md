# Pitfall Research: GabbaBoy v1.3 MBC5 Battery Save

**Researched:** 2026-11-14  
**Confidence:** High for the scoped header/API risks; runtime acceptance still needs implementation evidence.

## Concrete failure modes

| Pitfall | Why it matters | Prevention |
|---|---|---|
| Admit any 8 KiB battery cartridge as MBC5 | MBC5 `$1E` also has battery RAM but enables rumble; other header combinations alter RAM topology. | Qualify only MBC5 type `$1B`, 32 KiB ROM code `$00`, and 8 KiB RAM code `$02`; probe before replacing a live session. |
| Overstate mapper coverage from a 32 KiB fixture | A 32 KiB image contains only the two fixed ROM banks, so it cannot prove general MBC5 ROM-bank switching or larger cartridge behavior. | Keep any bank-selection statement tied to an exercised literal. Do not infer larger ROM/RAM or RAM-bank coverage from this route. |
| Reuse MBC1 media identity because both spans are 8 KiB | A host could restore bytes against the wrong cartridge mapping. | Give MBC5 a distinct media identity; validate identity and exact 8,192-byte extent on copy/import. |
| Confuse guest generation with durable host revision | Core mutation counters do not acknowledge a save-file commit. | Keep load-baseline-relative guest generation separate from the host's staged file revision and durable acknowledgment. |
| Import before validating the host envelope or after guest work | Invalid bytes can reach live guest RAM, or the guest can run before restored progress is applied. | Validate envelope/content/profile/configuration/media identity/extent/payload digest first; import before the first positive guest advance. |
| Treat an MBC5 emulator-test pass as RAM qualification | The pinned MBC5 Mooneye corpus does not exercise battery RAM or rumble behavior. | Use a generated battery-write fixture and independent full-span oracle in source and relocated installed consumers. |
| Let dirty CGB changes define the committed baseline | Current CGB changes are uncommitted; committed HEAD only has the DMG profile. | Base requirements and evidence on HEAD. Keep the MBC5 route scoped to the committed DMG profile unless the CGB work is separately committed and qualified. |
| Let the long canonical run be the first signal | The prior full route takes several minutes, so a simple fixture/header mistake wastes a long native run. | Run short fixture/load/media/save preflights first, then the canonical route in the background. Preserve the per-process/scratch isolation strategy; never change live checkout/build permissions. |

## Evidence references

- [Committed adapter](../../../../../src/gabbaboy_adapter.c) currently admits ROM-only and MBC1 `$03`, not MBC5.
- [Archived v1.2 scope](../../milestones/v1.2-REQUIREMENTS.md) defers MBC5.
- The local pinned GabbaBoy v0.3.0 header/support notes document `$1B`/8 KiB and explicitly distinguish the MBC5 emulator corpus from RAM evidence. Those fetched/local support files are not committed LibFuturo implementation evidence.
- [Archived v1.2 qualification](../../milestones/v1.2-phases/03-dmg-battery-save-consumer-proof/03-QUALIFICATION.md) supplies the measured full-route duration and save/restart pattern; it is MBC1 evidence only.

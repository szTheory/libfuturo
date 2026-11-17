# Playstead Integration Decision: User Workflow and Feature Scope

**Milestone:** v1.4 Playstead Runtime Integration Architecture Decision
**Researched:** 2026-11-17
**Confidence:** Medium. LibFuturo's accepted product direction and v1.3 evidence are clear; current Playstead implementation details were not inspected, so adopter-specific behavior must remain an explicit unknown.

## Documented Facts

- Playstead's accepted GB workflow calls for deliberate manual snapshots, exact runtime/content binding, and protection of newer game-save revisions when restoring a snapshot. The product roadmap identifies battery-backed game saves and whole-machine snapshots as separate capabilities.
- LibFuturo v1.3 qualifies one generated GabbaBoy DMG MBC1 route: 32 KiB ROM, 8 KiB battery RAM, no RTC, Darwin/arm64, orderly close/exit. It does not claim Playstead cutover, mGBA interoperability, or migration.
- The v1.3 requirements explicitly exclude replacement of the managed mGBA runtime and migration of existing mGBA snapshots. The linked core remains trusted in-process native code; the installed-consumer path denial is not core sandboxing.
- The official Libretro mGBA core documentation distinguishes cartridge battery saves (`*.srm`) from machine states (`*.state#`) as different artifacts. This supports preserving separate identities and policies for saves and snapshots, but it does not establish interoperability with LibFuturo.
- mGBA's current GB serializer records machine state, ROM CRC, and game title alongside CPU and device state. This is implementation evidence that an mGBA state is tied to emulator-specific machine representation; it is not a cross-emulator compatibility contract.

Sources: [Libretro mGBA core documentation](https://github.com/libretro/docs/blob/master/docs/library/mgba.md), [mGBA GB serializer](https://github.com/mgba-emu/mgba/blob/master/src/gb/serialize.c), [Libretro core serialization guidance](https://docs.libretro.com/development/cores/developing-cores/), and the internal [v1.3 requirements](../milestones/v1.3-REQUIREMENTS.md) and [audit](../milestones/v1.3-MILESTONE-AUDIT.md).

## User Workflow Requirements to Preserve

These are recommendations inferred from accepted product direction, not newly approved Playstead product requirements:

1. A user can continue an existing Playstead Game Boy session with its existing mGBA runtime and state files unless they deliberately choose a different runtime.
2. A LibFuturo-backed session has an explicit runtime identity, core build/version, profile/configuration, and exact content identity. The selected runtime must be recoverable when the user reopens that session.
3. Battery-backed game saves remain host-managed durable revisions. Whole-machine snapshots remain separate artifacts and can rewind guest RAM without silently replacing a newer host-selected save.
4. A runtime change never silently interprets an mGBA state as a GabbaBoy state, or treats equal-sized battery-save bytes as proof of compatibility.
5. A missing or incompatible state produces a clear refusal while leaving the prior save and runtime association intact. If migration is ever offered, it must identify the source and target formats, prove a conversion path, and retain a recoverable original.

## Architecture Options and Product Consequences

| Option | User-visible behavior | Compatibility and cost | Assessment |
|---|---|---|---|
| Keep mGBA as the only Playstead GB runtime | Existing behavior continues; the LibFuturo work remains an SDK qualification | Lowest migration risk; no Playstead adoption outcome | Safe fallback, but does not advance the accepted Playstead-adoption direction |
| Add LibFuturo as a second runtime for explicitly selected new sessions | Existing mGBA sessions/states remain associated with mGBA; new sessions use the exact qualified LibFuturo profile and separate state namespace | Additive UI/runtime selection and duplicated runtime ownership; no cross-runtime state conversion required | Recommended default for the decision milestone to evaluate. It preserves old user data while enabling a reversible adoption path |
| Replace mGBA for existing sessions and migrate their states/saves | Existing sessions appear to continue under a new runtime | Highest compatibility and data-loss risk; v1.3 does not qualify conversion or interoperability | Do not recommend unless a separate consumer requirement and verified migration design justify it |

**In-process versus process-separated host:** LibFuturo's selected contract links trusted core libraries into the host process. Choosing it in-process does not give Playstead crash isolation. A separate process boundary would require an explicit IPC, lifecycle, data-transfer, and failure model; v1.3 has not selected or qualified one. This decision must be explicit if the Playstead host requires stronger failure containment.

## Recommended Decision-Milestone Deliverable

Produce one architecture decision record that:

- chooses whether Playstead keeps mGBA only, adds LibFuturo as a parallel runtime for new sessions, or pursues an existing-session cutover;
- sets the runtime/state identity key and explains how existing mGBA saves and snapshots remain addressable;
- states the in-process trust/failure boundary and whether a process wrapper is required;
- defines a no-migration policy by default, or names the exact migration evidence needed before any conversion is allowed;
- gives the next implementation milestone a bounded user workflow, acceptance evidence, and an explicit non-goal list.

The decision milestone should not implement a cutover or claim mGBA/LibFuturo state interoperability. Its result can be “preserve mGBA and defer integration” if evidence does not support a safe additive path.

## Maintainer Input Still Needed

- Whether Playstead must preserve access to already-created mGBA states across the new runtime path, beyond retaining them unchanged.
- Whether a second runtime for new sessions is an acceptable product outcome, or whether the desired value depends on replacing the current runtime.
- Whether the expected Playstead host boundary is in-process with the current trusted-core model, or whether the product requires process isolation.

Do not infer these answers from the v1.3 SDK qualification. Current Playstead source behavior and those user-visible requirements were not available for this research task; confirm them in the architecture decision workflow before planning an implementation milestone.

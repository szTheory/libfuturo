# v1.5 Milestone Context: Additive LibFuturo Runtime and Record Isolation

## Goal

Let a Playstead user explicitly start a new supported Game Boy session with the qualified LibFuturo runtime while keeping existing mGBA sessions and every mGBA-owned save and snapshot record intact.

## Why now

The v1.4 architecture decision selected an additive runtime as the recommended direction, conditional on a current Playstead source and data-model review. The authorized review confirmed concrete entry points and found no existing LibFuturo adapter. It also found that Playstead's current battery-save line key and state-head/manual-slot selections omit runtime identity. Runtime ownership therefore must be represented in the durable record keys and selections before two runtimes can safely coexist for the same game.

Source evidence: [Playstead source review](research/v1.5-playstead-source-review/SOURCE-REVIEW.md).

## Selected scope

- One exact already-qualified LibFuturo route: generated or licensed DMG MBC1 type `$03`, 32 KiB ROM, 8 KiB battery RAM, no RTC or rumble; profile `gabbaboy-dmg-v1` / `gabbaboy-dmg-default`; local macOS arm64; exact relocated installed package.
- Make LibFuturo an explicit choice when creating a new session. Existing sessions continue to select the mGBA route they already own.
- Give battery-save lines and manual snapshot/head selections an immutable runtime owner. Bind records to exact runtime/core/build, profile/effective configuration, content, and relevant save/state format identities. Keep battery saves separate from whole-machine snapshots.
- Preserve legacy records as mGBA-owned without rewriting their bytes, revision IDs, acknowledgments, or history. Refuse wrong-runtime and wrong-content restores before mutation.
- Exercise the complete consumer journey through the installed package: create/select the new session, advance the game, persist battery save and snapshot independently, close, reopen, restore each through its owner, and prove that rewinding machine state does not discard a newer battery-save revision.

## Constraints and boundaries

- No mGBA-to-LibFuturo conversion, aliasing, or migration. Do not infer compatibility from matching SRAM length or a GB label.
- Keep the accepted trusted in-process LibFuturo model. Do not add a worker or claim crash isolation without a separate demonstrated need and decision.
- Do not broaden beyond the exact DMG MBC1 route or claim cross-build snapshot portability, power-loss durability, hardware behavior, or Playstead adoption outside the executed path.
- Playstead source was reviewed read-only. **No Playstead files, builds, tests, apps, database, or runtime were changed or operated.** The v1.5 roadmap can be prepared in LibFuturo, but execution of tasks that write to the sibling Playstead repository must wait for explicit write authorization.

## Recommendation

Proceed with the additive runtime, but make runtime-owned persistence identity a prerequisite rather than relying on the current shared save-line and state-selection keys. Do not use `slot` or `save_kind` as an undocumented runtime namespace. Keep the existing mGBA route and records available throughout the first LibFuturo journey.

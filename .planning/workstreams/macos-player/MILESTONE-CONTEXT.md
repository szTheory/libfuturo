# A78 Console Select Support — v1.1 Milestone Context

**Selected:** 2026-11-19. The maintainer selected end-to-end Atari 7800 Select support through the existing Muhtari API 7 profile and native macOS player. The milestone continues useful LibFuturo work while the independent A78 v1.0 signed-release/source-ref gates remain pending.

## Goal

Expose the console Select switch to a user of the native A78 player and prove it reaches the pinned Muhtari API 7 core for the intended guest advance, then is released. Preserve the existing profile and controls, with no broader compatibility claim.

## Accepted scope

- Add a profile-specific Select input capability to the existing API 7 A78 route without changing public structure layout or unrelated profiles.
- Map Select through the real Muhtari adapter and expose a discoverable, accessible `Game > Select` menu action in the native macOS app.
- Prefer a one-advance pulse for the menu command. Do not invent a keyboard shortcut until focused UI research confirms it will not conflict with existing controls.
- Use a lawful generated fixture with an independent oracle to show Select reaches the core on the intended advance and is released afterward, through source and relocated installed consumers.
- Preserve Button 1/2, directions, Reset, API 8, and default-off behavior. Add no dependency, hardware requirement, sibling-repository write, or sibling operational run.
- Verify the exact pinned Muhtari API 7 source and fixture path during research. If the source or an independent fixture oracle cannot prove the behavior, stop before adding the public capability and record the evidence.

## Evidence leads and uncertainty

The current A78 profile mask and `make_core_input()` path reportedly forward Reset but not Select. A Muhtari header from ignored player build output reportedly declares `MUHTARI_SWITCH_SELECT`, and a bundled implementation reportedly maps it to the console switch register. These are leads only, not durable acceptance evidence. Confirm the exact pinned release, API 7 A78 route, supported switch mask, and fixture oracle from primary upstream source and this checkout before finalizing requirements or implementation details.

## Boundaries and continuity

- The earlier **macos-player v1.0 — Native macOS A78 Dogfood App** remains incomplete. Phase 2 is still gated on exact source/ref/workflow mapping and notarization access; this milestone does not satisfy or weaken those gates.
- Keep this work independent of Playstead unless the maintainer later says Playstead is ready to drive or unblock a LibFuturo outcome.
- Upstream repositories are read-only. Do not claim named-game compatibility, hardware behavior, a software release, or a public release from this milestone alone.
- The active LibFuturo product direction and future successor candidates are in `.planning/PRODUCT-ROADMAP.md`. Research is scoped to this workstream under `research/v1.1-a78-console-select/`.

## Verification direction

Automate the source, adapter, generated-fixture, installed-consumer, negative-control, and UI action checks as far as they provide useful evidence. Run cheap contract/compile checks before long routes. Add a recurring CI check only when it catches a recurring failure at a distinct consumer boundary; otherwise retain concise local evidence. No maintainer-run UAT is expected for automated behavior.


# A78 Console Select Support — v1.1 Milestone Context

**Selected:** 2026-11-19. The maintainer selected end-to-end Atari 7800 Select support through the existing Muhtari API 7 profile and native macOS player. The milestone continues useful LibFuturo work while the independent A78 v1.0 signed-release/source-ref gates remain pending.

## Goal

Expose the console Select switch to a user of the native A78 player and prove it reaches the pinned Muhtari API 7 core for the intended guest advance, then is released. Preserve the existing profile and controls, with no broader compatibility claim.

## Accepted scope

- Add A78 Select as logical input bit `0x00020000` to the existing API 7 A78 route without changing public structure layout; expose and accept it only for normal `muhtari-ntsc-v1`.
- Map Select through the real Muhtari adapter and expose a discoverable, accessible, shortcut-free `Game > Select` menu action in the native macOS app. Enable it only for a ready, advancing supported session; disable it while paused or unavailable.
- One accepted action produces a pulse for one successful guest advance and releases on the next successful advance. Non-advancing or failed work does not silently consume a pending pulse; terminal failure or session replacement clears it; repeated activation while a pulse is pending coalesces and cannot extend it.
- Use a lawful generated fixture with an independent oracle to show Select reaches the core on the intended advance and is released afterward, through source and relocated installed consumers.
- Preserve Button 1/2, directions, Reset, API 8, and default-off behavior. Add no dependency, hardware requirement, sibling-repository write, or sibling operational run.
- Verify the exact pinned Muhtari API 7 source and fixture path during research. If the source or an independent fixture oracle cannot prove the behavior, stop before adding the public capability and record the evidence.

## Evidence and remaining uncertainty

The exact API 7 pin is Muhtari `v0.10.0`, commit `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`, recorded in tracked `cmake/MuhtariProbe.cmake`. Its tagged header defines `MUHTARI_SWITCH_SELECT`; the pinned implementation applies it to the guest-visible active-low SWCHB Select pin. The current LibFuturo API 7 adapter forwards Reset but omits Select. Logical input bit `0x00020000` is the approved next unused bit in the existing input value; no struct change is needed. See the [research summary](research/v1.1-a78-console-select/SUMMARY.md), [stack evidence](research/v1.1-a78-console-select/STACK.md), and [architecture map](research/v1.1-a78-console-select/ARCHITECTURE.md).

The key containment detail is that the current API 7 input mask is shared by NTSC and PAL profiles. Adding Select at the API-version level would advertise it on PAL too; the accepted route is `muhtari-ntsc-v1` only. The remaining acceptance uncertainty is to prove an independent generated fixture observes Select on exactly one steady-state advance and release on the next, through source and relocated installed consumers. The fixture must avoid Muhtari's first partial frame after fast boot. If this oracle cannot prove the signal, stop before publishing the new capability.

## Boundaries and continuity

- The earlier **macos-player v1.0 — Native macOS A78 Dogfood App** remains incomplete. Phase 2 is still gated on exact source/ref/workflow mapping and notarization access; this milestone does not satisfy or weaken those gates.
- Keep this work independent of Playstead unless the maintainer later says Playstead is ready to drive or unblock a LibFuturo outcome.
- Upstream repositories are read-only. Do not claim named-game compatibility, hardware behavior, a software release, or a public release from this milestone alone.
- The active LibFuturo product direction and future successor candidates are in `.planning/PRODUCT-ROADMAP.md`. Research is scoped to this workstream under `research/v1.1-a78-console-select/`.

## Verification direction

Automate the source, adapter, generated-fixture, installed-consumer, negative-control, and UI action checks as far as they provide useful evidence. Run cheap contract/compile checks before long routes. Add a recurring CI check only when it catches a recurring failure at a distinct consumer boundary; otherwise retain concise local evidence. No maintainer-run UAT is expected for automated behavior.


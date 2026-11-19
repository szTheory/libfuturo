# Feature Landscape: A78 Console Select

**Domain:** Native macOS player controls for the Atari 7800 API 7 profile  
**Researched:** 2026-11-19  
**Overall confidence:** MEDIUM for Apple guidance; HIGH for current checkout behavior; MEDIUM for the successor recommendation

## Control gap and recommendation

**Confirmed in this checkout:** The API 7 `muhtari-ntsc-v1` public input mask has per-port buttons/directions and global Reset, but no console Select bit. The adapter converts those port controls and forwards `MUHTARI_SWITCH_RESET`; it does not map `MUHTARI_SWITCH_SELECT` (`include/libfuturo/libfuturo.h:78-90`, `src/muhtari_adapter.c:343-357,648-719`). The macOS input view maps Z/X, arrows, W/A/S/D, F/G, and held R, with no Select binding (`src/macos-host/LFInputState.m:14-75`). The `Game` menu currently contains Reset and Pause/Resume. Reset has ⌘R and queues a one-normal-frame console pulse; Pause/Resume is a host scheduler/audio toggle with no shortcut (`src/macos-host/LFHostApplication.m:1431-1452,1977-2009`; `src/macos-host/LFHostSession.m:364-429`; [native host guide](../../../../../docs/native-macos-host.md#controls-and-display)).

**Recommendation:** Add the scoped, accessible **Game > Select** menu action with no keyboard equivalent. Treat activation as a Select pulse on one guest advance, following the existing Reset command’s interaction model. Keep it enabled only for a ready A78 session. The native menu item title is the concise accessible action name; update the existing control help to explain that it operates the console Select switch for one advance. Preserve Reset and the separate host Pause/Resume action.

This interaction fits the current player better than a held-key mapping. A menu action is easy to find under the existing **Game** menu, can be operated through the standard AppKit menu, and does not consume a gameplay key. Apple’s HIG says macOS menu-bar menus contain app commands, labels should succinctly describe an action, and games rarely show keyboard equivalents because they commonly use device-specific key mappings. `NSMenuItem` provides a native title, target/action, enabled state, optional key equivalent, and accessibility element behavior; `NSMenuItemValidation` supplies the enabled-state decision. The existing keyboard layout already assigns the game keys and R to Reset. A new held mapping would need a deliberate key choice plus key-up, repeat, and focus-loss release behavior; a Command shortcut would still need a conflict review and adds little discoverability beyond the menu.

**Unconfirmed behavior:** This research establishes the player/API omission, not that the exact pinned Muhtari API 7 A78 route accepts Select or that a one-advance pulse is sufficient. Keep the milestone’s exact-source and independent generated-fixture oracle gate before exposing the public capability. If the core requires a longer level or another sequence, revisit the pulse recommendation with that evidence.

## Feature landscape

### Table stakes

| Feature | Why expected | Complexity | Notes |
|---|---|---:|---|
| A78-only console Select capability | Select is a separate console switch and the selected player currently has no route for it. | Medium | Add only to `muhtari-ntsc-v1`; preserve public structure layout, API 8 and unrelated profiles. Exact pinned-core proof is a prerequisite. |
| Discoverable **Game > Select** command | Players should be able to find the control without guessing an undocumented key. | Low | A native `NSMenuItem` fits the existing Game menu and supports a clear action title. Enable it only when content is ready, like Reset. |
| One-advance pulse with release | The command should act once without leaving a switch held after the menu closes. | Medium | Follow Reset’s queued pulse semantics, but confirm this duration against the pinned core and independent oracle before freezing requirements. While paused, mirror Reset’s existing rule or document any difference explicitly. |
| Existing controls and host actions remain distinct | Select must not change Button 1/2, directions, Reset, or host Pause behavior. | Low | The host Pause action is not the guest-visible Atari switch. Preserve that distinction in copy and tests. |

### Differentiators

| Feature | Value | Complexity | Notes |
|---|---|---:|---|
| Native accessible command instead of an undocumented key | Menu title and standard menu role expose the action through the platform UI and avoid another keyboard mapping. | Low | Verify the live enabled state and VoiceOver label after implementation; current source inspection does not prove runtime accessibility behavior. |

### Anti-features

| Anti-feature | Why avoid | Do instead |
|---|---|---|
| Inventing a Select keyboard shortcut now | The current gameplay keys are already assigned; a new chord has not been checked against macOS conventions or user workflows. Apple also says game menu items rarely need keyboard equivalents. | Keep the menu action shortcut-free; add one only after a focused conflict and accessibility review shows a real need. |
| Mapping Select as a held letter key | It adds a game-specific mapping, key-up/repeat/focus-loss state, and a shortcut users may not discover. | Use the one-advance menu pulse if core evidence accepts it. |
| Toggle-style Select state, new settings UI, or changing host Pause | Select is proposed as a momentary guest command; these expand scope and blur guest input with host controls. | Keep one command, one pulse, and the existing Pause/Resume toggle. |
| Title compatibility or hardware claims | Neither a menu implementation nor a generated fixture establishes a named-game or physical-console result. | Limit evidence to the generated independent oracle and exact pinned profile. |

## Feature dependencies

```text
Exact pinned API 7 source accepts console Select
  → independent generated A78 fixture detects Select on the intended advance
  → profile-scoped public input bit and adapter mapping
  → Game > Select action queues one pulse
  → source and relocated installed consumers plus menu/accessibility checks
```

If the source or oracle cannot establish the first two links, stop before publishing the new input capability. A menu entry by itself does not close the guest-input gap.

## MVP recommendation

Prioritize:

1. Prove the exact API 7 A78 Select behavior with the generated fixture and independent oracle.
2. Add only the profile-specific input capability and real adapter translation.
3. Add **Game > Select** as a ready-session, one-advance pulse with no shortcut; retain all existing input and host Pause semantics.

Defer: keyboard mapping/shortcut customization, controller support, general input remapping, settings UI, other profiles, and any named-game or hardware qualification.

## Successor milestone candidate after v1.1

**Recommendation, not selected scope:** Build a product-owned macOS DMG companion using the existing `gabbaboy-dmg-v1` profile. The A78 app exists, and GabbaBoy DMG already has a pinned optional profile plus generated source and relocated-installed consumer evidence on local macOS arm64; the profile remains default-off and is currently an SDK package rather than a user-facing app ([profile guide](../../../../../docs/gabbaboy-profile.md); [current native player guide](../../../../../docs/native-macos-host.md)). This is a concrete next native-play outcome that does not depend on Playstead.

This is a larger host slice than Select. The current profile has a 160×144 indexed raster, four shade values, interleaved stereo PCM, and A/B/Select/Start/directional input. A companion therefore needs profile-specific rendering/palette, stereo output, controls, app identity/package behavior, and explicit content/session routing; the A78 player’s 320×242 output and mono audio assumptions cannot simply be reused unchanged. The SDK’s exact battery-media or snapshot capability does not itself provide app-level durable save ownership. Keep save persistence out of the initial player unless the new milestone selects a bounded save/recovery requirement.

**Prerequisites:** Close v1.1’s pinned-source/fixture gate; recheck the exact GabbaBoy pin and independent fixture path; define the smallest playable DMG journey and save policy; then design a thin host around the installed public profile. Keep the incomplete macos-player v1.0 signing/source-ref release gate independent.

**Promotion trigger:** After v1.1 is verified, promote this candidate if the exact DMG source/fixture and public installed route remain available and native support for a second system remains a product priority. If that evidence fails or host scope grows around durable saves, re-rank before planning.

**Alternatives:** Physical controller support needs a hardware qualification path and remains separately gated; a general Settings surface lacks a concrete user need; GabbaBoy MBC3 RTC is a possible SDK milestone but first needs an explicit host-supplied time contract; finishing the old A78 signed release is still gated on exact source/ref/workflow mapping and notarization access. These do not invalidate the DMG recommendation, but they are separate decision points.

## Sources and confidence

- **Apple HIG — Menus:** menu-bar command discoverability, concise action labels, and the guidance that games rarely display keyboard equivalents because keys are often device-mapped. Current page change log includes later 2026 updates; the relevant game/menu guidance is documented on the current page. https://developer.apple.com/design/human-interface-guidelines/menus
- **Apple AppKit — `NSMenuItem`:** native command title, target/action, enabled state, key equivalent, and accessibility protocol conformance. https://developer.apple.com/documentation/appkit/nsmenuitem
- **Apple AppKit — `NSMenuItemValidation`:** target-side enable/disable validation. https://developer.apple.com/documentation/appkit/nsmenuitemvalidation
- **Apple AppKit — menu-item accessibility role:** https://developer.apple.com/documentation/appkit/nsaccessibility-swift.struct/role/menuitem
- **Apple HIG — VoiceOver:** concise, accurate labels and operation of controls with VoiceOver. https://developer.apple.com/design/human-interface-guidelines/voiceover
- **Repository behavior:** `include/libfuturo/libfuturo.h:78-90`; `src/muhtari_adapter.c:343-357,648-719`; `src/macos-host/LFInputState.m:14-75`; `src/macos-host/LFHostApplication.m:1431-1452,1720-1741,1977-2009`; `src/macos-host/LFHostSession.m:364-429`; `docs/native-macos-host.md:89-99`.
- **Successor evidence:** `.planning/PRODUCT-ROADMAP.md` (macOS player direction and GabbaBoy profile outcomes); `docs/gabbaboy-profile.md`; `.planning/workstreams/macos-player/milestones/v1.1-MILESTONE-CONTEXT.md` (v1.1 scope and v1.0 gate).

Apple-source confidence is **MEDIUM** per the research confidence seam (`websearch`, cross-checked): the cited primary pages agree, but this is design/API guidance rather than runtime verification of this app. Current checkout behavior is **HIGH** confidence from matching source and user-guide evidence. Successor selection is **MEDIUM** confidence because it is an evidence-backed candidate, not a selected requirement or a fresh feasibility prototype.

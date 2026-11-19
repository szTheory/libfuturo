# A78 Console Select Research Summary

**Project:** libfuturo — `macos-player` v1.1  
**Domain:** API 7 A78 input capability and native macOS host control  
**Researched:** 2026-11-19  
**Confidence:** MEDIUM

## Executive Summary

This milestone adds one guest-facing Atari 7800 console control to the existing native macOS player. The selected stack already has the needed core capability: Muhtari `v0.10.0`, API 7, at commit `d5fd241e3f4d701d73867cc2e465c56a6fe6793d` accepts Select and maps it to guest-visible active-low SWCHB D1. The missing path is in LibFuturo’s API 7 adapter and player. Extend the existing `uint32_t` input and profile-mask fields, keep the current structure layout and dependencies, and expose the capability only through `muhtari-ntsc-v1`.

Use an accessible, shortcut-free **Game > Select** action that queues a one-advance pulse through the serialized host session. Prove the actual guest-visible signal with a generated diagnostic and independent oracle: released/high before, low on the intended steady-state advance, and released/high on the next advance. Run that proof through source and relocated installed consumers, and test the menu-to-session path separately. The current API 7 mask is shared with PAL, so profile-specific capability gating is essential. Pulse handling while paused and the first partial frame after fast boot need explicit phase resolution; neither a menu test nor core source inspection settles those runtime details. This milestone does not close the separate v1.0 source/ref/notarization release gate and does not include Playstead.

## Key Findings

### Recommended Stack

Retain the existing C17/CMake SDK, optional default-off Muhtari integration, and Objective-C/AppKit host. Pin API 7 to Muhtari `v0.10.0` at the exact commit above. Add the Select mapping to the current adapter path and assign the next unused logical switch bit (`0x00020000`) within the existing `buttons` field; settle that public bit in the phase contract. No new dependency, public structure field, ABI layout change, core upgrade, or API 8 change is indicated.

### Expected Features

**Must have:**

- A Select capability advertised and accepted only for the normal `muhtari-ntsc-v1` profile.
- A discoverable, accessible **Game > Select** action, enabled for a ready supported session and without a new shortcut.
- A one-advance guest pulse with an explicit release on the next successful advance; preserve buttons, directions, Reset, and host Pause/Resume behavior.
- Independent guest-visible fixture evidence through source and relocated installed consumers.

**Should have:**

- Native menu validation and a concise control-help description, with tests invoking the actual menu action as well as checking the session pulse.

**Defer:**

- Keyboard/controller mappings, configurable input, settings UI, other profiles, and named-game or hardware claims.

### Architecture Approach

Keep values and ownership at the existing boundaries: AppKit queues a command; `LFHostSession` combines it with held input for one serialized guest advance; `lf_set_input` passes the existing value struct; the adapter translates the profile bit to `MUHTARI_SWITCH_SELECT`; Muhtari latches the switch and exposes it to guest code. The core holds submitted switch state until the next input submission, so successful pulse consumption and the following release matter.

**Major components:**

1. **Public profile/API:** declare the logical Select bit without changing `lf_input` layout; advertise and validate it only for the exact NTSC API 7 profile/configuration.
2. **Muhtari adapter:** map the bit to `MUHTARI_SWITCH_SELECT`; retain the existing set-input-before-frame order.
3. **Native host:** add the menu item and queue its pulse through the session’s serialized advance path.
4. **Generated consumer evidence:** have a generated A78 diagnostic read SWCHB and present an oracle-checkable marker; carry the same check through the moved installed package and separately cover the real menu action.

### Critical Pitfalls

1. **Accidentally enabling Select on PAL:** the current API 7 mask is shared by NTSC and PAL. Gate both profile metadata and input validation by `muhtari-ntsc-v1` and normal configuration.
2. **Proving only API acceptance:** the independent guest oracle must observe active-low SWCHB Select and its release, not merely a reported mask or accepted input bit.
3. **Dropping or extending a pulse:** retain it across non-advancing or failed work and consume it only after one successful guest advance; resolve paused behavior before freezing semantics.
4. **Testing the session but not the command:** verify the actual Game menu target/action, availability, and absent shortcut as well as the downstream pulse.
5. **Overstating the result:** the evidence qualifies the pinned profile and generated fixture only; it does not establish retail-game usage or physical hardware behavior.

Keep API 8, PAL, diagnostic configuration, Muhtari-disabled/default-off behavior, Reset, and existing port controls as regression controls. Extend the existing source and relocated consumer routes rather than adding a duplicate build job without a distinct fault boundary.

## Implications for Roadmap

Continue `macos-player` phase numbering at Phase 3, as recorded in the workstream milestones.

### Phase 3: Profile-Scoped Select and Guest Proof

**Rationale:** The public capability and adapter mapping depend on exact profile containment, and the milestone requires the guest signal to be proved before exposing the public bit.  
**Delivers:** First validate the generated diagnostic’s instruction/port sample timing against the pinned core; then add the profile-scoped bit and mapping and verify released/pressed/released behavior through source and relocated installed consumers.  
**Addresses:** The A78-only capability and independent consumer proof.  
**Avoids:** Enabling PAL, diagnostic, API 8, or default-off routes and mistaking API acceptance for guest behavior.

### Phase 4: Native Select Action and Integrated Regression

**Rationale:** The UI depends on the profile capability and verified guest path; the existing Reset menu/session pattern supplies a well-documented implementation seam.  
**Delivers:** The accessible Game > Select action, queued one-advance session pulse and release, actual menu-action coverage, and the combined native/source/relocated regression route.  
**Addresses:** Discoverability and the user-visible input gap.  
**Avoids:** Shortcut conflicts, persistent held Select, changed Pause/Reset semantics, and a menu-only false positive.

### Phase Ordering and Research Flags

- Resolve the generated fixture’s steady-state sample point before making the public capability available. Muhtari has a special first partial frame after fast boot; do not use that startup frame as the normal press/release oracle.
- In Phase 4 discussion, decide whether Select is disabled while paused or retained for the next resumed advance. Test that chosen behavior, plus failed advances and repeated activation.
- Phase 3 needs focused implementation-time research/probing of fixture timing. Phase 4 can reuse the established AppKit menu and serialized Reset-pulse patterns; no broad stack research is indicated once paused behavior is decided.

### Successor Recommendation — Not Selected Scope

After v1.1, consider a product-owned native macOS GabbaBoy DMG companion using `gabbaboy-dmg-v1`. Promote it only after v1.1 verification, if the exact DMG source/fixture and installed-consumer route still hold and native support for a second system remains a priority. Reassess before planning if that evidence changes or durable-save requirements enlarge the host. This is a recommendation, not an accepted requirement or a Playstead dependency. It would need profile-specific indexed rendering/palette, stereo audio, controls, app identity/package behavior, and an explicit content/session route; keep save persistence out until separately selected. Alternatives are hardware-controller support (requires hardware evidence), a general Settings surface (no concrete need identified), GabbaBoy MBC3 RTC (requires a host-time contract), and the separately gated A78 v1.0 signed release.

## Confidence Assessment

| Area | Confidence | Notes |
|---|---|---|
| Stack | MEDIUM | Exact version, API and pin agree across tracked CMake, release metadata and pinned source; source-search confidence is medium. |
| Features | MEDIUM | Current checkout behavior is directly inspected; Apple guidance supports the native menu choice, but runtime accessibility is untested. |
| Architecture | MEDIUM | Local call paths are high-confidence source observations; the exact guest fixture timing remains unimplemented. |
| Pitfalls | HIGH for inspected paths; MEDIUM for fixture oracle | The shared-mask and pulse hazards are source-backed; only execution can confirm the proposed guest-visible fixture check. |

**Overall confidence:** MEDIUM.

### Gaps to Address

- Confirm the generated diagnostic observes SWCHB D1 on the intended steady-state advance and observes release on the next; if it cannot, stop before exposing the capability.
- Settle pulse behavior while paused and test that choice through the menu/session boundary.
- Confirm runtime accessibility and enabled state for the native menu item; source/API documentation alone does not prove the running app’s behavior.
- Preserve the independent v1.0 source/ref/workflow mapping and notarization gate; this milestone provides no release qualification.

## Sources

### Primary sources

- [Muhtari `v0.10.0` release](https://github.com/szTheory/muhtari/releases/tag/v0.10.0) and [pinned API 7 input/switch declarations](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/include/muhtari.h#L235-L290).
- Pinned Muhtari [input copy and VBLANK latch](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/src/ports.c#L603-L813), [active-low SWCHB mapping](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/src/ports.c#L931-L944), and [embedding input/timing guide](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/docs/embedding.md#L442-L462).
- Apple [Menus HIG](https://developer.apple.com/design/human-interface-guidelines/menus), [`NSMenuItem`](https://developer.apple.com/documentation/appkit/nsmenuitem), [`NSMenuItemValidation`](https://developer.apple.com/documentation/appkit/nsmenuitemvalidation), and [VoiceOver HIG](https://developer.apple.com/design/human-interface-guidelines/voiceover). These support menu discoverability/accessibility patterns, not runtime verification of this app.

### Local research artifacts

- [STACK.md](STACK.md) — exact version, pin, build path and dependency decision.
- [FEATURES.md](FEATURES.md) — user-facing control recommendation and successor candidate.
- [ARCHITECTURE.md](ARCHITECTURE.md) — input/data boundaries and consumer proof seams.
- [PITFALLS.md](PITFALLS.md) — regression and pulse risks.

---
*Research completed: 2026-11-19*  
*Ready for workstream phase planning: yes*

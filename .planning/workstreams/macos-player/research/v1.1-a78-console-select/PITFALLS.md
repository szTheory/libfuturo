# Pitfalls Research: A78 Console Select

**Workstream:** `macos-player` v1.1 — A78 Console Select Support  
**Researched:** 2026-11-19  
**Confidence:** HIGH for the pinned core and inspected LibFuturo paths; MEDIUM for the as-yet-unbuilt fixture oracle.

## Critical pitfalls

### 1. Enabling Select on every API 7 profile

**Failure:** Adding Select to the shared API 7 mask advertises and accepts it on `muhtari-pal-v1`, even though the selected feature is only for the NTSC A78 app. `fill_profile()` currently derives the input mask from API configuration, and both API 7 profiles share that configuration.

**Prevention:** Gate the new bit by the exact `muhtari-ntsc-v1` profile identity (and normal A78 configuration) in both advertised mask and input validation. Keep PAL, diagnostic configuration, API 8 and Muhtari-disabled behavior unchanged.

**Early check:** Assert the full input mask for API 7 NTSC, API 7 PAL, diagnostic configuration, API 8 and default-off builds before running the slower consumer suite.

**Evidence:** `src/muhtari_adapter.c:33-38,343-380,648-661`; [architecture map](ARCHITECTURE.md). The pinned API 7 core is Muhtari `v0.10.0`, commit `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`.

### 2. Proving only the public input value, not the guest-visible switch

**Failure:** A test can pass because `lf_set_input()` accepts the bit or the adapter reports it in a profile, while the bit is dropped before Muhtari or sent to the wrong switch.

**Prevention:** Use a lawful generated A78 diagnostic that independently samples the guest-visible SWCHB Select pin. Check released/high before, active-low on the selected advance, and released/high on the next advance. Keep the oracle separate from the code that generates or interprets the expected result.

**Early check:** Validate fixture instruction/port timing on a steady-state frame, not the special first partial frame after fast boot.

**Evidence:** The pinned Muhtari source maps Select to SWCHB D1 in [ports.c](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/src/ports.c#L931-L944); its [frame entry](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/src/frame.c#L61-L70) applies pending input. Existing public fixture seam: `tests/installed-consumer/muhtari_session.c:365-442`.

### 3. Losing a queued pulse or leaving Select held

**Failure:** A menu callback writes input directly from the UI thread, a pulse is cleared before a guest advance actually succeeds, a paused session consumes it without advancing, or a missing release leaves Select active on later frames.

**Prevention:** Keep menu actions on the existing serialized `LFHostSession` path. Track the pulse generation and consume it only after one successful guest advance. Define whether the menu command is disabled while paused or queues for the next resumed advance; do not silently lose it. The next advance must submit Select released.

**Early check:** Test a normal advance, pause/resume boundary, an advance refusal/failure, and repeated menu activations; verify the number and ordering of guest-visible pulses.

**Evidence:** Existing Reset pulse path in `src/macos-host/LFHostSession.m:356-429`; pinned core holds submitted switches until the next input is latched, per [embedding guide](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/docs/embedding.md#L442-L462).

### 4. Testing the session method but not the actual menu command

**Failure:** Session tests pass while `Game > Select` is missing, disabled for a supported session, or connected to the wrong action. A menu structure test alone has the inverse gap.

**Prevention:** Cover both seams: assert the menu item title/enabled state/absence of a shortcut and invoke its real target/action; separately prove the queued pulse reaches the public input path and fixture oracle. Enable the command only for a ready session advertising Select.

**Evidence:** Existing menu structure and Reset tests are in `src/macos-host/LFHostApplication.m:1431-1450,1713-1741,2111-2150`; existing input tests are in `tests/installed-macos-host/LFHostInputTests.m:657-682,828-850`.

### 5. Treating core capability as a named-game or hardware result

**Failure:** Muhtari's switch mapping is mistaken for proof that a retail title reacts to Select, or for physical-console behavior.

**Prevention:** Scope the acceptance claim to Muhtari `v0.10.0` / API 7, `muhtari-ntsc-v1`, one generated fixture, and the source plus relocated installed LibFuturo consumers. Make no named-game, hardware, general API 7, or broad A78 compatibility claim.

### 6. Repeating all work in a new CI job

**Failure:** A separate job rebuilds the same SDK/host and creates a slower check that does not add a new failure boundary.

**Prevention:** Extend the existing API 7 source and relocated consumer route, and the existing native macOS host tests. Start with mask/compile checks, then run focused fixture/menu checks, then the canonical route once after the final change. Add recurring CI only if the new check catches a distinct, recurring regression.

## Looks-done-but-isn't checklist

- [ ] The public Select bit is accepted only for exact API 7 NTSC; API 7 PAL, diagnostic, API 8 and default-off masks remain unchanged.
- [ ] The generated guest oracle sees active-low Select on exactly the intended steady-state advance and sees release on the next.
- [ ] The pulse is retained through non-advancing/failing callbacks and consumed only by one successful guest step; paused behavior is explicit.
- [ ] The native `Game > Select` item reaches the same serialized session path, is correctly enabled, is accessible by its visible label, and has no invented shortcut.
- [ ] The exact pinned source and selected generated fixture are bound to source and relocated installed-consumer evidence.
- [ ] User guidance describes the one-profile console action without a named-game or physical-hardware claim.

## Successor candidate after v1.1

The research recommendation is a product-owned **native macOS GabbaBoy DMG companion**, using the existing `gabbaboy-dmg-v1` public profile. This is independent LibFuturo work and does not depend on Playstead. It is a larger host slice: the DMG profile has a 160×144 indexed display, four shades, stereo PCM and different controls, so the A78 AppKit view/audio assumptions cannot be reused unchanged. Keep save persistence out until a specific bounded host requirement is selected.

**Alternatives:** physical controller support has a hardware evidence gate; a general Settings surface lacks a concrete need; MBC3 RTC needs an explicit host-supplied time contract; finishing A78 v1.0's signed release still depends on its unchanged source/ref and notarization gates.

**Promotion trigger:** after v1.1 is verified, recheck the exact released GabbaBoy source, generated fixture and installed-consumer route; promote DMG if that evidence holds and second-system native playback remains the highest-value independent LibFuturo outcome. This is a proposal, not accepted scope.

## Sources

- [Muhtari v0.10.0 pinned API 7 source](https://github.com/szTheory/muhtari/tree/d5fd241e3f4d701d73867cc2e465c56a6fe6793d) — supported Select switch, input latch, VBLANK timing and guest-visible pin.
- `cmake/MuhtariProbe.cmake:3-6,53-69` — exact immutable source pin and version/API checks.
- `include/libfuturo/libfuturo.h:78-92`; `src/muhtari_adapter.c:33-38,343-380,648-720,778-795` — public bit/mask, profile choice, adapter mapping and advance boundary.
- `src/macos-host/LFHostApplication.m:1431-1450,1713-1741,1977-2009`; `src/macos-host/LFHostSession.m:356-429` — native menu and Reset pulse pattern.
- `tests/installed-consumer/muhtari_session.c:365-442`; `tests/installed-consumer/relocate-consumer.sh:1088-1105,2015-2016`; `tests/installed-macos-host/LFHostInputTests.m:657-682,828-850` — existing public, relocated and native-host test seams.
- [Apple HIG: Menus](https://developer.apple.com/design/human-interface-guidelines/menus) and [AppKit `NSMenuItem`](https://developer.apple.com/documentation/appkit/nsmenuitem) — native command and shortcut guidance, as summarized in `FEATURES.md`.


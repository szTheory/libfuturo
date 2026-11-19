# Milestone planning handoff — 2026-11-19

## Current position

- `macos-player-pal` v1.0 (Native macOS PAL Companion) is closed and archived. The audit passed its requirements and integration paths; exact-source API 8 qualification and hosted CI remain recorded as technical debt, not as a public release claim.
- The separate `macos-player` v1.0 (Native macOS A78 Dogfood App) is still incomplete at Phase 2. Its exact-source/ref/workflow mapping and notarization profile remain pending. Do not mark its release complete or lose the gate when starting the next work.
- The maintainer directed that LibFuturo continue independently and efficiently; Playstead stays parked until they say it is ready to drive or unblock work. Do not insert a Playstead dependency while it is parked.
- A78 Select is selected as `macos-player` v1.1; research, requirements, and the one-phase roadmap are approved. The active workstream state and handoff preserve the next step: autonomous Phase 3 execution.

## Selected milestone: macos-player v1.1 — A78 Console Select Support

Expose guest-visible A78 Select through the existing Muhtari API 7 profile and native macOS player. The scope includes a profile-scoped public input capability, adapter mapping, an accessible `Game > Select` action, and generated-fixture proof through source and relocated installed consumers. Keep existing controls, PAL, API 8, default-off behavior, and the separate v1.0 release gate intact. No new dependency, hardware run, sibling-repository operation, or title compatibility claim is authorized.

## Research findings

The exact pin in tracked `cmake/MuhtariProbe.cmake` is Muhtari v0.10.0/API 7, commit `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`. Its tagged API defines `MUHTARI_SWITCH_SELECT`; the pinned implementation maps it to the active-low guest-visible SWCHB Select pin. The current LibFuturo API 7 mask and adapter omit it. Because the mask is shared by NTSC and PAL, the new capability must be limited to `muhtari-ntsc-v1`. The independent generated-fixture oracle should check a settled advance, then release on the next advance; avoid the core's first partial fast-boot frame. Full evidence and primary-source references are in the [research synthesis](../workstreams/macos-player/research/v1.1-a78-console-select/SUMMARY.md), [source findings](../workstreams/macos-player/research/v1.1-a78-console-select/STACK.md), and [pitfall review](../workstreams/macos-player/research/v1.1-a78-console-select/PITFALLS.md).

Approved implementation details to keep in view during autonomous execution:

- Reuse the existing input struct layout and logical bit `0x00020000`.
- The current API 7 input mask is shared with PAL; profile-scoped advertisement matters more than API number.
- Disable the accessible shortcut-free `Game > Select` menu action while paused or without a ready supported session. One action produces one successful-advance pulse and release; non-advancing work does not consume it; terminal failure or session replacement clears it; repeated pending activation coalesces.
- Test the actual menu action and its availability as well as the session pulse; a session-only test does not prove menu wiring.
- Preserve a proof stop: if the pinned source or independent fixture cannot show the signal, stop before advertising the capability.
- Keep the full generated oracle, source consumer, relocated installed consumer, and regression checks agent-run; automate useful repeatable checks and add recurring CI only where it has distinct continuing value.

## Recommended successor after v1.1 (proposal only)

- **Native macOS GabbaBoy DMG companion using `gabbaboy-dmg-v1`:** a concrete LibFuturo-owned player expansion after the selected A78 input gap closes, while Playstead is parked. Recheck the exact pinned source, generated fixture, and installed consumer path at that time. Its display, palette, stereo, controls, and package identity need a separate scope decision; keep saves/snapshots out unless selected.
- **GabbaBoy MBC3 RTC qualification:** an explicit deferred library gap with a released source/fixture path. Offline RTC catch-up requires a new, deliberate host-supplied time contract; avoid implicit OS-clock reads. Defer until that time policy is the selected outcome.
- **Physical controller support:** hardware acceptance is outside the current authorization; defer.
- **Firefox qualification:** optional browser-host expansion, not a player or core dependency; preserve its one-attempt stop.
- **Main macOS app release:** keep pending at the existing exact-source/ref and notarization gate; no repeated unchanged discovery.

## Firefox clarification

Firefox belongs to the separate browser-host v2.2 workstream. The Chrome for Testing Linux/amd64 row from v2.1 is already qualified; Firefox was selected only as an additional engine. The one Firefox 160.0/geckodriver 0.37.1 attempt used downloaded browser/driver artifacts in the pinned headless Linux test environment, not the maintainer's locally installed Firefox or its extensions. The attempt failed at trusted input because the harness sent pointer and keyboard actions together, so the key could precede focus. The harness ordering regression was fixed and tested; the browser was not retried, preserving the explicit one-attempt stop. NoScript/adblock are not implicated by the evidence, and this does not block native player or Chrome work. See [Firefox attempt record](../workstreams/browser-host/phases/08-firefox-consumer-and-scenario-parity/08-01-SUMMARY.md) and [browser-host state](../workstreams/browser-host/STATE.md).

## Next command after context reset

Run **`$gsd-autonomous --ws macos-player`**. It will carry the approved v1.1 scope through discuss, plan, and execution phase by phase, with agent-owned verification and preserved release/safety gates. The `.planning/WORKFLOW.md`, current workstream context, selected requirements/roadmap, research, and rolling successor proposal preserve the gameplan; the maintainer does not need to restate the fan-out, verification, dependency, or Playstead preferences.

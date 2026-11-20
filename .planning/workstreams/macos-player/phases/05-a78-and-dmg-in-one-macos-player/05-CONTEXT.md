# Phase 5: A78 and DMG in One macOS Player - Context

**Gathered:** 2026-11-20
**Status:** Ready for planning

<domain>
## Phase Boundary

Extend the existing native macOS player so its normal file-open flow runs either the supported Muhtari A78 profile or the freshly qualified GabbaBoy DMG profile through LibFuturo's public SDK. Present each profile's video, controls, and audio correctly; preserve the existing A78 player journeys; and allow standard macOS full-screen entry and exit without replacing or resetting the active session. CGB-only content remains unsupported. Local DMG battery saves belong to Phase 6, and machine snapshots remain out of scope.

</domain>

<decisions>
## Implementation Decisions

### Profile selection and limits
- **D-01:** Keep one profile-aware reference app and use the existing file-open entry point to route A78 and the selected DMG profile through their supported public SDK profiles. Keep Playstead a separate direct SDK consumer.
- **D-02:** Offer only the selected Muhtari A78 and GabbaBoy DMG routes in this app. Report CGB-only content as unsupported; do not expose a CGB route or claim broader game compatibility.
- **D-03:** Preserve local single-file content selection and the current native AppKit interaction style. Keep PAL companion work as a separate product path; do not add it to this A78/DMG profile selector.

### Display and controls
- **D-04:** Present the DMG's profile-reported 160×144 output with the selected profile's expected pixel colors and aspect-preserving scaling. Preserve the existing A78 dimensions, palette, scaling, and production-view behavior.
- **D-05:** Use this fixed DMG keyboard map: Arrow keys for directions, Z for A, X for B, Return for Start, and Shift for Select. Document the map and make it available with the in-app control help. Do not add rebinding UI or physical-controller support.
- **D-06:** Release held input when focus is lost or the session closes. Preserve the established A78 controls, console Select/Reset, pause/resume, mute, open/close, and ordered shutdown behavior.

### Audio and window lifecycle
- **D-07:** Submit GabbaBoy's signed 16-bit, 48 kHz stereo output with left/right channels preserved. Keep the established A78 audio and mute behavior.
- **D-08:** Use ordinary native macOS full-screen entry and exit for both profiles. Keep the same active session and guest progress across the transition.

### the agent's Discretion
- Choose the smallest AppKit-native presentation changes needed to show profile-appropriate control help and errors while preserving the existing window hierarchy and accessibility behavior.
- Choose the internal adapter boundaries needed to handle the two supported profiles' reported video and audio formats without changing the public SDK contract.
- Use generated fixture and test-only seams to verify real profile routing, literal production-view output, channel preservation, input release, and full-screen lifecycle.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Scope and acceptance
- `.planning/workstreams/macos-player/milestones/v1.2-MILESTONE-CONTEXT.md` — accepted unified-player direction, scope, exclusions, and evidence boundaries.
- `.planning/workstreams/macos-player/REQUIREMENTS.md` — HOST-05 through HOST-09 and REG-02 acceptance requirements.
- `.planning/workstreams/macos-player/ROADMAP.md` — Phase 5 success criteria and verification notes.
- `.planning/workstreams/macos-player/phases/04-gabbaboy-dmg-consumer-qualification/04-QUALIFICATION.md` — fresh pinned source, fixture, and relocated-consumer evidence required before integration.
- `.planning/workstreams/macos-player/phases/04-gabbaboy-dmg-consumer-qualification/04-VERIFICATION.md` — Phase 4 gate result.

### Existing macOS player contract
- `.planning/workstreams/macos-player/milestones/v1.0-phases/01-product-a78-playback-app/01-UI-SPEC.md` — native AppKit hierarchy, existing A78 controls, display, errors, accessibility, and lifecycle behavior to preserve.
- `.planning/workstreams/macos-player/milestones/v1.1-phases/03-a78-console-select/03-UI-SPEC.md` — existing Game menu and Select interaction contract.
- `docs/native-macos-host.md` — user-facing player controls, display, audio, and current platform limits.

### DMG API and generated evidence
- `docs/gabbaboy-profile.md` — selected public GabbaBoy profile contract and supported media limits.
- `include/libfuturo/libfuturo.h` — public profile, video, input, and audio metadata consumed by the host.
- `tests/fixtures/gabbaboy/README.md` — generated DMG MBC1 battery fixture recipe and provenance.
- `tests/installed-consumer/gabbaboy_session.c` — public consumer behavior and independent output observations for the selected DMG route.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `src/macos-host/LFHostApplication.m`: Existing AppKit picker, window, game view, menus, pause/reset/mute actions, and session lifecycle are the shared app shell.
- `src/macos-host/LFHostSession.m`: Owns serialized public SDK session calls, profile validation, guest input, and orderly stop/drain; currently selects the A78 profile at build time.
- `src/macos-host/LFInputState.m`: Tracks pressed keys against a supported-button mask and clears held input on focus loss and observer shutdown.
- `src/macos-host/LFDisplayAdapter.m`: Converts profile output to RGBA and computes aspect-preserving destination geometry; current color conversion assumes the A78 indexed palette.
- `src/macos-host/LFAudioOutput.m` and `LFAudioBufferPool.*`: Provide the existing bounded macOS audio queue and mute path; the current PCM setup is mono.
- `tests/installed-macos-host/`: Contains input, session, display, audio, timing, and native-app harnesses that can be extended to cover the production host boundary.

### Established Patterns
- Keep all core calls on the serialized session queue and keep audio callbacks bounded and independent of core execution.
- Validate the full profile metadata tuple before interpreting content or output buffers; profile output counts must account for interleaved channels.
- Capture literal pixels and geometry from the production display view, and exercise the public SDK profile route rather than private core APIs.
- Preserve AppKit system controls, focus behavior, generic content errors, and the existing A78 product contract.

### Integration Points
- Profile discovery and selected profile/configuration IDs enter through `LFHostSession` when the file-open flow starts.
- The display adapter, audio output, and keyboard-state mask need profile-aware input while keeping the existing A78 route intact.
- The app's file-picker and unsupported-content error path must distinguish the selected A78 and DMG routes without presenting the unsupported CGB profile.
- Native full-screen lifecycle and production-view checks connect through `LFHostApplication` and the installed macOS host test harness.
- User-facing controls and supported-profile behavior are documented in `docs/native-macos-host.md`.

</code_context>

<specifics>
## Specific Ideas

The exact DMG map is Arrow keys for directions, Z=A, X=B, Return=Start, and Shift=Select. The A78 Z/X two-button behavior is the reason for keeping Z/X in the same roles.

</specifics>

<deferred>
## Deferred Ideas

Local DMG battery persistence, identity refusal, and write-failure recovery are Phase 6 work. Machine snapshots, CGB support, rebind UI, physical controllers, library management, and cross-platform support are outside this milestone.

</deferred>

---

*Phase: 5-a78-and-dmg-in-one-macos-player*
*Context gathered: 2026-11-20*

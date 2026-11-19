# Phase 3: A78 Console Select - Context

**Gathered:** 2026-11-19  
**Status:** Ready for planning

<domain>
## Phase Boundary

Deliver end-to-end Atari 7800 Console Select for the existing native macOS arm64 player and the public `muhtari-ntsc-v1` API 7 profile. Start by proving a generated A78 fixture's guest-visible active-low Select signal against the exact pinned Muhtari v0.10.0 source. Warm past its first partial frame and establish released/asserted/released across successive successful steady-state advances, with controls proving the oracle rejects a wrong assertion and a missing release. If this oracle or exact pin cannot prove the sequence, record the evidence and stop before exposing Select publicly or in the menu. After that gate passes, expose logical input bit `0x00020000` only for normal `muhtari-ntsc-v1`, map it to Muhtari Select, and prove the sequence through source and relocated installed consumers. Add an accessible, shortcut-free **Game > Select** menu action, enabled only for a ready advancing supported session and disabled while paused or unavailable. Queue one pulse through the serialized session: preserve it across non-advancing work and recoverable failures, coalesce repeated activations, release after one successful advance, and clear it after terminal failure or session replacement. Preserve existing controls and prove Select remains unavailable on API 8, PAL, diagnostic, and Muhtari-disabled/default-off paths. Update the native player guide with the action, availability, profile scope, and generated-fixture evidence limits.

</domain>

<decisions>
## Implementation Decisions

### Fixture and proof gate
- Use the exact released Muhtari v0.10.0/API 7 pin `d5fd241e3f4d701d73867cc2e465c56a6fe6793d` and the project's own lawful generated fixture; do not use a commercial title or hardware behavior as the oracle.
- Observe guest-visible active-low SWCHB D1 independently: high before the pulse, low for the intended steady-state advance, and high on the next successful advance. Warm past the fast-boot partial frame.
- Include wrong-assertion and missing-release negative controls. If the oracle fails to demonstrate the sequence, record the result and stop before adding the public bit or menu item.

### Public input and adapter scope
- Add logical Select as bit `0x00020000` in the existing `lf_input.buttons` value without changing public structure layout.
- Advertise and accept Select only for the normal `muhtari-ntsc-v1` profile/configuration. Keep the existing API 7 PAL path, diagnostic configuration, API 8 path, and default-off build unavailable for Select.
- Translate the bit to `MUHTARI_SWITCH_SELECT` at the existing Muhtari input sampling boundary; retain the established set-input-before-advance order and all current controls.

### Native action and pulse lifecycle
- Add an accessible **Game > Select** menu item with no keyboard shortcut. Enable it only for a ready, advancing supported session; disable it while paused and whenever the session is unavailable.
- Queue the action through the existing serialized host session. A pulse is consumed only by one successful guest advance, survives non-advancing work and recoverable failures, coalesces repeated pending activations, and is cleared by terminal failure or session replacement.
- Keep existing pause, reset, held-input, focus-loss, and close/drain behavior intact.

### Verification and product guidance
- Extend existing generated-consumer and relocated installed-consumer evidence, plus the native host action/session tests. Continue to run the existing focused regressions for buttons, directions, and Reset and the profile/build negative controls.
- Use the current production dependencies and canonical macOS player route. Add recurring coverage only for a distinct repeatable boundary; keep any unique fixture-timing probe focused.
- Document how to invoke Select, when it is enabled, the NTSC profile restriction, and that automated proof uses a generated fixture rather than named-title or hardware qualification.

### the agent's Discretion
- Choose the smallest generated diagnostic extension and independent oracle format that fit the existing fixture/consumer conventions, while preserving the required guest-signal and negative-control evidence.
- Arrange implementation and verification plans so fixture timing is the first executable gate and no public or menu capability is exposed before it passes.
- Reuse established AppKit menu validation, session pulse, generated-fixture, relocated-consumer, and focused-check patterns where they fit.

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- `include/libfuturo/libfuturo.h` defines the current API 7 logical input bits and `lf_input` layout; `src/muhtari_adapter.c` owns API 7 masks, input validation, and conversion to `muhtari_input_ex`.
- `tests/installed-consumer/muhtari_session.c` already creates a project-owned A78 fixture and runs the public consumer; related oracle headers and CMake routes provide source and relocated package patterns.
- `src/macos-host/LFHostSession.m` serializes guest calls and samples the latest logical input before `lf_set_input`/`lf_advance`. Its Reset pulse generation logic is an established one-advance pattern.
- `src/macos-host/LFHostApplication.m` builds and validates the native Game menu and routes Reset to the session. `tests/installed-macos-host` contains focused host input, session, timing, and application checks.
- `scripts/check-macos-player.sh` builds the API 7 package, emits the fixture in build output, verifies a product-only app build, and configures the installed macOS consumer. `docs/native-macos-host.md` is the player guide to update.

### Established Patterns
- Profile metadata and `lf_set_input` validation are configuration-scoped; API 7's mask is shared by NTSC and PAL, so Select needs an explicit normal-NTSC configuration check.
- The session reads input at the serialized guest boundary. The existing Reset pulse tracks queued and consumed generations and consumes a pulse only after a successful `lf_advance`.
- Generated fixtures are authored in the project, emitted to build output, checked by an independent consumer oracle, and exercised through relocated installed artifacts. Required CTest result rows distinguish pass/fail and unsupported routes.
- Native menu items use AppKit target/action and `NSMenuItemValidation`; focused tests inspect the actual menu item and separately exercise session behavior.

### Integration Points
- Public capability declaration and profile masks connect `include/libfuturo/libfuturo.h` to `src/muhtari_adapter.c` and the API 7 consumer tests.
- The native UI path connects `src/macos-host/LFHostApplication.m` to `LFHostSession` through `src/macos-host/LFHost.h`; menu and serialized guest pulse behavior need distinct automated assertions.
- The fixture oracle belongs in the existing Muhtari consumer/build route, including the relocated installed-consumer check. Native AppKit behavior and docs remain in the macOS host targets and `docs/native-macos-host.md`.

</code_context>

<specifics>
## Specific Ideas

Use **Game > Select** as the accessible action name, with no shortcut. Keep the public bit and guest switch mapping confined to normal `muhtari-ntsc-v1`. Prove the one-advance pulse at the guest boundary, including release after the next successful advance; do not treat API acceptance alone as proof.

</specifics>

<deferred>
## Deferred Ideas

No new platform, profile, control mapping, dependency, Playstead integration, hardware test, named-title qualification, release action, or change to the separate v1.0 signing/notarization and source/ref gates is included.

</deferred>

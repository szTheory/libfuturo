# Phase 3: A78 Console Select - Research

**Researched:** 2026-11-19  
**Domain:** Muhtari API 7 input timing, generated Atari 7800 guest oracle, native macOS menu/session  
**Confidence:** MEDIUM

## User Constraints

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

### Deferred Ideas

No new platform, profile, control mapping, dependency, Playstead integration, hardware test, named-title qualification, release action, or change to the separate v1.0 signing/notarization and source/ref gates is included.

## Summary

**Primary recommendation:** Build a test-only probe against the locally verified Muhtari v0.10.0 source first. Have a project-generated A78 guest read `$0282` SWCHB D1 and expose the read state through an independently checked output marker. Discard the fast-boot partial interval, establish a steady released baseline, then prove released/asserted/released on three whole-frame advances and prove the two required negative controls. Do not add the logical public bit until this probe passes.

The exact source pin is already enforced by `cmake/MuhtariProbe.cmake`, and the existing macOS player build tree contains a clean checkout at that exact revision. `[VERIFIED: cmake/MuhtariProbe.cmake:5-8]` quotes the API 7 selection: `set(_muhtari_commit "d5fd241e3f4d701d73867cc2e465c56a6fe6793d")` and `set(_muhtari_expected_version "0.10.0")`. `[VERIFIED: build/macos-player-sdk/_deps/muhtari-src, git rev-parse HEAD and git status --porcelain]` returned the same commit and no worktree changes. The upstream documentation says a no-BIOS load starts at the fast-boot handoff 8,190 ticks before VBLANK, so the first `muhtari_run_frame` is only a partial interval with 54 samples; later calls are whole 119,402-tick frames. `[CITED: pinned Muhtari docs/embedding.md, “The first frame after load”]`

The pinned core's input path accepts `MUHTARI_SWITCH_SELECT` in `muhtari_input_ex.switches`, latches input at VBLANK, and drives Select onto active-low SWCHB D1. `[CITED: pinned Muhtari include/muhtari.h:239-290; src/ports.c:726 and 931-944; docs/embedding.md, “Input”; docs/hardware/riot.md:27, 107]` That supports a focused direct-core timing probe without changing LibFuturo's public surface. Once it passes, extend the existing public consumer and relocated installed-consumer paths, then add the native AppKit action and its serialized pulse tests. Keep the focused probe because it answers startup timing; reuse the canonical consumer routes for recurring integration coverage.

## Project Constraints (from AGENTS.md)

- Keep one canonical core implementation and use a thin LibFuturo adapter. This work must not change `lf_input` structure layout or add a dependency.
- Use the exact pinned Muhtari source and generated/licensed fixtures. Do not include commercial content, protected firmware, or raw private data.
- Keep the selected profile/configuration boundary explicit. An in-process native API is not isolation; do not broaden claims to hardware, other profiles, or named games.
- Upstream and sibling repositories are read-only. This phase authorizes no sibling-repository edits, CI/workflow operations, or hardware runs.
- Read `.planning/WORKFLOW.md` for GSD work. Run the fastest falsification check first, keep the fixture gate before capability exposure, then verify at source, installed-consumer, and actual native menu/session boundaries. Use the canonical local check commands after the final relevant change.
- Leave unrelated shared-worktree edits untouched. Keep planning records, source, docs, tests, and interface declarations aligned.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Generated Select guest oracle | Test-only direct Muhtari probe | Shared generated fixture and independent result comparator | Establish guest timing against the exact core before LibFuturo exposes the bit. |
| Public Select profile/input mapping | `src/muhtari_adapter.c` and existing public `lf_input` value | Source and relocated installed consumers | Keep the public contract in the existing profile and adapter boundary. |
| Menu action and one-advance host pulse | AppKit delegate and `LFHostSession` | Installed macOS host tests | UI dispatch must feed the serialized session and be exercised independently from the adapter. |
| Profile/configuration refusal | Profile metadata and `lf_set_input` validation | API 8, PAL, diagnostic, and default-off tests | Prevent the shared API 7 mask or alternate configurations from claiming Select support. |

## Standard Stack

### Core

| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| LibFuturo C SDK | Current checkout | Public consumer and adapter contract | Existing project API and canonical check path. |
| Muhtari | `0.10.0`, API 7, `d5fd241e3f4d701d73867cc2e465c56a6fe6793d` | Selected A78 core | Existing approved production dependency; source revision is enforced by CMake. |
| AppKit | macOS SDK | Native Game menu and enabled state | Existing product UI and test target; no UI framework change is in scope. |

### Supporting

| Component | Purpose | When to Use |
|-----------|---------|-------------|
| CMake and CTest | Build the direct timing probe, consumer checks, and host test targets | Existing project build/test flow only. |
| Project-generated 16 KiB linear A78 fixture | Guest program polls SWCHB and reports Select state through output | First gate and subsequent public consumer oracle; emit in memory or build output, never in the product bundle. |

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| Test-only direct-core timing probe before public exposure | Immediately extend `lf_input` and test through the adapter | Rejected by the accepted safety gate: API acceptance cannot prove guest-visible pin timing. |
| Independent visible fixture output plus exact host comparison | Trust the submitted logical input or core source alone | Those checks cannot prove the guest observed Select or released it. |
| Existing source and relocated installed consumer routes | Add a new hosted job for this one profile | Adds CI cost without a distinct fault boundary; local consumer boundaries already exist. |

## Architecture Patterns

### Timing probe before public capability

Recommended sequence:

1. Add a test-only target linked to the pinned `muhtari::muhtari` target, not `libfuturo`. Generate an A78-v1 image in test code, initialize the normal linear cartridge path with no external BIOS, and use the core input API to submit release or `MUHTARI_SWITCH_SELECT`.
2. Have the generated guest read `$0282` SWCHB and use D1 to choose two literal output values. The independent host oracle compares the full expected output. The source fixture must not read the public bit or share the oracle's expected value generation.
3. Submit released input, run and discard the first partial frame, then submit released input for one full-frame baseline. Submit Select for one full frame and release it for the next. Assert the full guest-output sequence and confirm each accepted interval actually advances one frame.
4. Add two negative-control modes: keep Select released while asking the oracle to expect assertion; then hold Select across the nominal release advance while asking the oracle to expect release. Each must fail with the ordinary mismatch result and a specific diagnostic.
5. Do not make changes to the public bit, profile mask, adapter, app menu, or user guide until all positive and negative controls pass.

The fast-boot partial frame is observable in current tests (`muhtari_session.c` expects 54 samples before 801-sample steady intervals) and must never be interpreted as the normal Select assertion/release sample. `[VERIFIED: tests/installed-consumer/muhtari_oracle.h:5-28]` includes the current literal frame sample sequence; `[VERIFIED: tests/installed-consumer/muhtari_two_button_fixture.h:61-76]` shows the project's generated 6502 loop reading guest input and writing a visible result.

### Public consumer and host paths after the gate

- Extend the public API declaration and adapter mask only after the first probe passes. The current API 7 mask is `UINT32_C(0x0001F3F3)` while the diagnostic mask is `UINT32_C(0x000000F1)`. `[VERIFIED: src/muhtari_adapter.c:32-38]` The current profile fill selects the diagnostic mask by configuration and otherwise uses the shared mask (`src/muhtari_adapter.c:350-359`); because API 7's normal mask can serve NTSC and PAL, use a profile-aware mask/validation helper so the new bit is limited to normal NTSC.
- Preserve `lf_input` layout and `set_input` before `advance`. Map the accepted Select bit to `MUHTARI_SWITCH_SELECT` in `make_core_input`, alongside the existing API 7 Reset mapping (`src/muhtari_adapter.c:677-720`).
- Extend the source consumer and its relocation script/CMake metadata so the same guest oracle is compiled against the installed package and exact pinned Muhtari identity. Existing entry points include `muhtari_session`, `muhtari_oracle_negative_control`, and `tests/installed-consumer/relocate-consumer.sh` (`CMakeLists.txt:1560-1597`; `relocate-consumer.sh:398, 643, 1191`).
- In the native host, use the existing Game menu target/action and `NSMenuItemValidation` seam (`LFHostApplication.m:1431-1450, 1713-1740`). Keep menu availability tied to the ready supported session, active steady updates, and unpaused state. Keep queueing and pulse consumption in `LFHostSession`, beside the existing Reset pulse logic (`LFHostSession.m:356-365, 400-425`).
- Treat input-mask support, guest observation, host menu invocation, and pulse lifecycle as separate claims with separate assertions. The installed host route already has `host_input_session`, reset menu checks, and session timing tests (`tests/installed-macos-host/CMakeLists.txt:612-617`; `LFHostTests.m`; `LFHostTimingTests.m`).

### Focused command path

- `./scripts/check-macos-player.sh --build` is the local arm64 package/app build path and also prepares the player host test build (`scripts/check-macos-player.sh:120-211`).
- `./scripts/check-macos-player.sh --tests '<CTest regex>'` runs named tests in that player build (`scripts/check-macos-player.sh:228-233`). Add a focused regex for the new menu/session cases after the build.
- `./scripts/check.sh` remains the project's canonical broader check command and is the correct final regression route after source, tests, docs, and packaging changes are complete.
- Keep app and test commands in background sessions by default. The project build's local development installation behavior is already documented in `.planning/WORKFLOW.md`; it is not a public release.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Native app command availability | Custom menu state machine or keyboard shortcut | Existing AppKit menu target/action plus validation | Preserves the established system menu and enabled-state contract. |
| One-advance command delivery | Persistent held Select state or a second scheduler | A session-owned queued pulse sampled by the existing serialized advance | Keeps UI dispatch separate from guest execution and matches existing Reset boundaries. |
| Guest input oracle | Input-mask-only or source-code-only assertion | Guest-read SWCHB signal rendered as a literal output and compared independently | Proves the selected core and guest observed the exact pin state. |
| Consumer package proof | New ad hoc package assembly | Existing source consumer and relocated installed package route | These cover the actual public artifact boundary. |

**Key insight:** The initial fixture gate and the later adapter/host tests answer different questions. The first proves that the pinned core and generated guest can produce a reliable Select oracle; later checks prove that LibFuturo and AppKit deliver that signal through their public paths.

## Common Pitfalls

### Using the first partial frame as evidence
**What goes wrong:** The oracle sees only the fast-boot handoff interval and may report a false press/release.  
**Why it happens:** The first no-BIOS frame ends at the first VBLANK start and is only 8,190 ticks / 54 audio samples.  
**How to avoid:** Ignore that partial output and assert the guest sequence only on whole steady frames after the latch boundary.  
**Warning signs:** Expected sample count is 54, video includes cleared rows, or controls disagree between the first and later interval.

### Adding Select to the shared API 7 mask
**What goes wrong:** The public consumer advertises Select on PAL or an unsupported configuration.  
**Why it happens:** Current API 7 code selects a normal mask by configuration, not by NTSC profile.  
**How to avoid:** Make profile and configuration both part of the new bit's advertisement and validation; verify API 8, PAL, diagnostic, and default-off refusals.  
**Warning signs:** A mask contains the bit whenever configuration is merely “not diagnostic.”

### Testing only input acceptance or only the UI callback
**What goes wrong:** A logical bit is accepted or a menu action runs while the guest never reads active-low D1, or a session works while the actual menu action is disconnected.  
**Why it happens:** Capability metadata, adapter mapping, guest read, menu target/action, and serialized advancement are separate boundaries.  
**How to avoid:** Keep the direct guest probe, source/installed public consumer, and actual native menu/session checks distinct and all required.

### Extending rather than coalescing a pending pulse
**What goes wrong:** Repeated menu activations keep Select asserted beyond one successful guest advance.  
**Why it happens:** Queueing every repeated event as a new generation can leave another pulse pending while the current advance is still running.  
**How to avoid:** Define pending state so an activation during a pending pulse coalesces; test repeated activation during queued/core work and the next successful release. Preserve the pulse when no successful advance consumed it; clear it on terminal session failure or replacement.

## Project Pattern References

| Pattern | Reference | Use |
|---------|-----------|-----|
| Generated A78 image and pin read | `tests/installed-consumer/muhtari_two_button_fixture.h` | Use as the small 6502 fixture style; add a dedicated Select oracle rather than changing unrelated output expectations. |
| Public Muhtari consumer | `tests/installed-consumer/muhtari_session.c` | Preserve bounds, progress, output guards, and independent comparison conventions. |
| Negative oracle controls | `cmake/ExpectMuhtariOracleFailure.cmake` | Require the normal invocation to pass and deliberate incorrect expectations to fail with exact mismatch markers. |
| Relocated installed consumer | `tests/installed-consumer/relocate-consumer.sh` | Carry the new fixture/oracle sources and required results through the copied consumer build. |
| Reset session pulse | `src/macos-host/LFHostSession.m` | Reuse ownership/sampling location, but ensure Select's repeated pending activation coalesces and cannot extend the pulse. |
| Actual Game menu validation | `src/macos-host/LFHostApplication.m` | Verify the real item target/action, label, shortcut absence, and enablement through AppKit validation. |

## Validation Architecture

### First gate: exact-core guest timing

- Build a test-only direct-core probe against the project-pinned Muhtari v0.10.0/API 7 source. Keep the generated 16 KiB A78 guest and its expected output independent: the guest reads SWCHB D1 and emits literal output markers; the host compares the complete observed sequence.
- Confirm the 54-sample fast-boot partial frame and discard its image. Require successful core status and a complete 320x242 indexed-image match on each of the next three intervals: released, asserted, and released. Check the steady-frame audio count separately. Either 800 or 801 samples is valid. The pinned `docs/embedding.md:378–382,642–643` gives a 119,402-tick NTSC full frame and both valid counts. Pinned `src/frame.c:43–55,129–131` computes the count by dividing `audio_rem + elapsed * sample_num` by `sample_den` and carries the remainder forward. The guest image establishes the pin state.
- Run the normal oracle plus wrong-assertion and missing-release controls. Each control must exit non-zero with the ordinary mismatch diagnostic. This probe is a hard gate: if the pin, guest signal, or either control does not establish the sequence, preserve the evidence and stop before changing public input declarations, adapter acceptance, or the native menu.

The initial trial returned successful core statuses and complete images with the independent high/low/high markers `0x35/0x62/0x35`. Both negative controls produced their intended ordinary mismatches. The reported counts were `801/801/800`, so the original harness exited with a sample-count error. This measured sequence is consistent with the pinned cadence. The corrected gate still requires a focused rerun and a new result before later work can start. See [the initial probe record](03-SELECT-GATE.md).

### After the guest oracle passes

- Verify the public logical bit at both source and relocated installed-consumer boundaries using the generated guest oracle. Cover capability advertisement and input acceptance separately, including API 8, PAL, diagnostic, and Muhtari-disabled/default-off refusal controls, while retaining existing buttons, directions, and Reset checks.
- Verify the actual AppKit Game menu item's label, absence of a shortcut, target/action, and enabled state. Exercise the session pulse at the serialized guest-advance boundary: one successful assertion, next-success release, persistence through non-advancing/recoverable work, repeated-activation coalescing, terminal-failure clearing, and session-replacement clearing.
- Run quick contract/source compile checks before dependency-heavy builds, use `./scripts/check-macos-player.sh --build` for the local native player route and its focused CTest selection for changed behavior, then run `./scripts/check.sh` as the canonical broader regression route after final changes. Keep app/test processes in the background. The one-off direct-core timing probe remains focused evidence; recurring CI should use the existing source, relocated-consumer, and native-host routes rather than duplicate the same timing check.

### Evidence boundaries

- The generated guest result is the oracle for the guest-visible pin. Public consumer checks prove the API and installed package route. AppKit/session tests prove the host action and pulse lifecycle. None of these establish named-game compatibility, physical-hardware behavior, another profile, or release qualification.

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| — | None. The phase inputs and timing facts above are tied to accepted workstream documents or the exact pinned source available in the current build tree. | — | — |

## Open Questions

1. **Does the generated guest read SWCHB D1 in the same full-frame interval that starts after each submitted input?**
   - What we know: the pinned core latches held input at VBLANK and reports one input per whole frame; its source maps Select to active-low D1.
   - What's unclear: the exact generated 6502 read/output sequence has not been executed as a dedicated probe.
   - Recommendation: make this the first implementation task. Do not expose public Select if the positive sequence or either negative control fails.

## Sources

- Project pin and version: `cmake/MuhtariProbe.cmake:5-8`; local dependency HEAD and clean status under `build/macos-player-sdk/_deps/muhtari-src`.
- Muhtari v0.10.0 pinned [`include/muhtari.h`](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/include/muhtari.h#L239-L290), [`src/ports.c` input latch and SWCHB mapping](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/src/ports.c#L603-L813), and [`docs/embedding.md` frame/input timing](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/docs/embedding.md#L372-L462).
- Existing project fixture, oracle, package route, and macOS host patterns are cited in `Project Pattern References` above.


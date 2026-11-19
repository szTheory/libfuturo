# Stack Research: A78 Console Select

**Project:** macOS player v1.1 — A78 Console Select Support  
**Researched:** 2026-11-19  
**Overall confidence:** MEDIUM

## Recommendation

Keep the existing Muhtari API 7 A78 stack and pin: Muhtari `v0.10.0` at commit `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`. Add the console-switch mapping through the current LibFuturo input and adapter path. Muhtari already exposes Select in its API 7 switch input, so neither a core upgrade nor a new dependency is needed.

The checkout’s player route is C17/CMake for the static SDK, an Objective-C AppKit host, and existing macOS frameworks. Preserve that route and its installed-package boundary. Do not use ignored build output as evidence: the pin and build options below come from tracked CMake and script files; the upstream version/API/switch behavior was checked at the official tag/source.

## Exact source and build path

| Item | Verified value | Evidence |
|---|---|---|
| Core repository | `https://github.com/szTheory/muhtari.git` | [`MuhtariProbe.cmake`](../../../../../cmake/MuhtariProbe.cmake#L3-L6) |
| API 7 version/tag | `v0.10.0`, released 2026-10-29 | Official [GitHub release](https://github.com/szTheory/muhtari/releases/tag/v0.10.0); release metadata names tag `v0.10.0`. |
| Exact commit | `d5fd241e3f4d701d73867cc2e465c56a6fe6793d` | The official `refs/tags/v0.10.0` resolves to this commit; release metadata’s target is the same commit. [`MuhtariProbe.cmake`](../../../../../cmake/MuhtariProbe.cmake#L4-L6) pins it by commit. |
| Upstream version/API | `version.txt` is `0.10.0`; `include/muhtari.h` declares `MUHTARI_API_VERSION 7` | [Pinned version file](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/version.txt), [pinned public header](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/include/muhtari.h#L12-L13). The checkout verifies these values and the API revision before adding Muhtari to the build: [`MuhtariProbe.cmake`](../../../../../cmake/MuhtariProbe.cmake#L53-L69). |
| SDK build language | C17, CMake minimum 3.25 | [`CMakeLists.txt`](../../../../../CMakeLists.txt#L1-L7) |
| Optional profile selection | Muhtari is default-off; API 7 is the configured default. The player explicitly enables Muhtari API 7 and disables GabbaBoy. | [`CMakeLists.txt`](../../../../../CMakeLists.txt#L12-L15) and [`check-macos-player.sh`](../../../../../scripts/check-macos-player.sh#L133-L151) |
| Core linkage | The static `libfuturo` target compiles `src/muhtari_adapter.c` and privately links `muhtari::muhtari` when enabled. | [`CMakeLists.txt`](../../../../../CMakeLists.txt#L598-L617) |
| Player host | Objective-C AppKit application linking the installed LibFuturo package plus Foundation, QuartzCore, CoreGraphics, UniformTypeIdentifiers, and AVFAudio. | [`src/macos-host/CMakeLists.txt`](../../../../../src/macos-host/CMakeLists.txt#L69-L78), [`frameworks and target`](../../../../../src/macos-host/CMakeLists.txt#L113-L158) |
| Canonical player configure flow | Builds API 7 SDK and fixture producer, installs the SDK to the player prefix, then configures the product host against that installed prefix and a separate test host against the same package. | [`check-macos-player.sh`](../../../../../scripts/check-macos-player.sh#L133-L151), [`product and test host configuration`](../../../../../scripts/check-macos-player.sh#L167-L188) |

The probe fetches the official repository at the immutable commit, checks the version file and header API, checks origin and `HEAD`, and refuses a dirty or substituted Muhtari source tree. It disallows a local `FETCHCONTENT_SOURCE_DIR_MUHTARI` override. See [`MuhtariProbe.cmake`](../../../../../cmake/MuhtariProbe.cmake#L20-L34) and [identity checks](../../../../../cmake/MuhtariProbe.cmake#L71-L113). This is the checkout’s reproducible source contract; no ignored build directory was inspected for acceptance.

## Select capability in the pinned core

The official tagged header declares `MUHTARI_SWITCH_SELECT = 2u`. Its `muhtari_input_ex` contains a `uint32_t switches` field and the public `muhtari_set_input_ex` entry point ([pinned header lines 243-290](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/include/muhtari.h#L243-L290)). In the same tag, `src/ports.c` validates the switch mask, stores extended input as pending input, then derives SWCHB with Select on D1 pulled low while held ([pinned `ports.c` lines 603-682 and 931-944](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/src/ports.c#L603-L682)). The RIOT read path returns that SWCHB value to the machine ([pinned `riot.c` line 132](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/src/riot.c#L132)). Thus the pinned core accepts and applies Select as a console switch.

The project adapter is the missing link: its API 7 `make_core_input()` translates joystick buttons and maps `LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_RESET` to `MUHTARI_SWITCH_RESET`, but has no Select mapping yet ([`muhtari_adapter.c`](../../../../../src/muhtari_adapter.c#L677-L720)). The current profile mask includes Reset at bit 16 (`0x00010000`) ([mask](../../../../../src/muhtari_adapter.c#L33-L38)); its diagnostic profile remains separately constrained to its existing mask.

## Public API and dependency impact

**Observed:** Public `lf_input` is already a `size_t struct_size` followed by a `uint32_t buttons`; the public `lf_profile` already reports a `uint32_t input_mask` ([`libfuturo.h`](../../../../../include/libfuturo/libfuturo.h#L78-L92), [`profile fields`](../../../../../include/libfuturo/libfuturo.h#L167-L185)). Muhtari’s `muhtari_input_ex` likewise already carries a `uint32_t switches` field. No new record field or size/version change is required.

**Inference/recommendation:** Keep the public structure layout and assign Select another currently unused logical bit in the existing 32-bit `buttons` field, expose that named capability and extend the API 7 A78 profile’s `input_mask`, then translate it to `MUHTARI_SWITCH_SELECT`. Bit 17 (`0x00020000`) is the adjacent available choice after Reset bit 16, but the public bit name/value should be fixed in the phase contract before implementation. The native Game menu can follow the existing Reset/Pause command pattern; a menu pulse can reuse the current input API with press/release around one guest advance. The exact sample point and release postcondition still require the planned independent fixture oracle.

No additional runtime, UI, or test dependency is indicated. This is an adapter/API-semantic extension inside existing `uint32_t` fields; the core switch constant and setter are already present. AppKit and AVFAudio are existing system-framework dependencies. Adding a public struct field, upgrading to API 8, or introducing an input helper package would add compatibility or maintenance cost without filling a demonstrated gap.

## Alternatives

| Alternative | Assessment |
|---|---|
| Keep API 7 `v0.10.0` and extend the existing bit-to-switch adapter mapping | **Recommended.** It is the selected `muhtari-ntsc-v1` route, and the pinned core already supports Select. Smallest change and preserves the profile/core identity. |
| Upgrade the player to Muhtari API 8 `v0.12.0` | Reject for this milestone. The checkout treats API 8 as a distinct profile/source (`muhtari-ntsc-v2`) and separately qualifies it; Select already exists in API 7. The upgrade would expand requalification without solving a source limitation. |
| Add a field or replace the public input struct | Reject. Existing 32-bit input and mask fields can express a new profile-specific capability; changing record layout would create avoidable ABI work. |
| Add a new dependency for menu/input handling | Reject. The host already uses AppKit and the core already exposes the required switch. |

## Uncertainty and evidence boundary

The pin and core-level Select switch are directly verified against the official release/tag and source. The outstanding technical uncertainty is narrower: which public logical bit the phase contract adopts, and whether the project’s one-advance menu pulse reaches the pinned core on exactly the intended advance and is released on the next one. That is a LibFuturo adapter/host/fixture acceptance question; it does not block exposing the capability in the design. No build or tests were run for this research task.

The GitHub search provider’s cross-checked confidence tier is MEDIUM; local checkout facts are direct tracked-source observations. The pin/tag/source observations agree across the CMake pin, release metadata, remote tag, and tag contents.

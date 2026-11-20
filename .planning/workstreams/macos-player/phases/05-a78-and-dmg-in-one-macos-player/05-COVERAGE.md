# Public LibFuturo SDK Coverage — Phase 5

> Full coverage by default. Opt-outs are explicit, reasoned decisions for this phase.

| capability | decision | reason |
|---|---|---|
| Selected A78 and DMG profile discovery/validation | INTEGRATE | The shared app must select and validate exactly these two public profile/configuration tuples with `lf_get_profile`. |
| Selected-profile capability queries | INTEGRATE | Query logical input, bounded execution, software video, and audio with `lf_get_capability`; do not expose unselected profiles or assume optional host-device support. |
| Instance lifecycle, content load, input, and advancement | INTEGRATE | Use `lf_create`, `lf_destroy`, `lf_load`, `lf_set_input`, and `lf_advance` for the normal session and orderly replacement/close lifecycle. |
| Consume profile-owned software video output and audio output | INTEGRATE | Convert indexed video to the app's presentation palette and preserve A78 mono / DMG stereo through native output. |
| In-memory persistent-media copy/import | OPT-OUT | Local battery save persistence is explicitly Phase 6; Phase 5 must not imply save support. |
| Snapshot size/capture/restore | OPT-OUT | Machine snapshots are explicitly deferred because restore can rewind guest media and are not needed to play either route. |
| Hardware video capability | OPT-OUT | This local software-rendered macOS reference host has no hardware-video device integration in scope. |
| Concurrent-use capability | OPT-OUT | The host serializes calls for one active instance; concurrent core use is neither required nor qualified. |
| CGB profile or CGB compatibility-mode route | OPT-OUT | The player exposes only selected A78 and DMG routes; CGB-only content must remain unsupported. |

## Phase 5 source coverage

| Source | Item | Planned evidence | Status |
|---|---|---|---|
| Goal | Play both profiles in one native app with native full-screen continuity | 05-04 Tasks 1–2, `native_profile_player`, `native_full_screen_a78`, `native_full_screen_dmg` | Covered |
| Requirement | HOST-05, one installed app with both selected routes and normal open/retry | 05-01 Task 1 and 05-04 Task 1, `host_dmg_session` and `native_profile_player` | Covered |
| Requirement | HOST-06, literal DMG colors and geometry in the production view with A78 presentation preserved | 05-02 Task 1 and 05-04 Task 1, `host_dmg_display`, `native_profile_player` and existing A78 view tests | Covered |
| Requirement | HOST-07, fixed eight-button DMG keyboard map and release | 05-02 Task 2 and 05-04 Task 1, `host_dmg_input` and native profile help/focus | Covered |
| Requirement | HOST-08, signed S16 stereo 48 kHz with separate channels and A78 mono/mute regression | 05-03 Tasks 1–2, `host_dmg_session`, `host_dmg_audio`, `host_audio` and `host_timing` | Covered |
| Requirement | HOST-09, native enter/exit preserves guest work and instance for both profiles | 05-04 Task 2, both full-screen cases | Covered |
| Requirement | REG-02, existing A78 controls and lifecycle plus refusal of CGB-only content | 05-01 Task 1 and 05-04 Tasks 1–3, full installed CTest set and native retry/replacement/drain | Covered |
| Research | Complete selected tuple, public capability checks, bounded immutable file read, rational scheduling and zero-work STOP | 05-01 Task 1, existing content/timing gates and `host_dmg_session` | Covered |
| Research | Host-owned RGBA/shade mapping, actual dimensions and nearest-neighbor aspect fit | 05-02 Task 1 and 05-04 Task 1, literal independent color and geometry controls | Covered |
| Research | Native key codes, held-state ownership and focus clearing | 05-02 Task 2 and 05-04 Task 1, AppKit key events and independent guest JOYP observations | Covered |
| Research | Exact scalar/frame conversion, AVFAudio channel preservation and bounded callback lifetime | 05-03 Tasks 1–2, asymmetric signed PCM and channel/count controls | Covered |
| Research | Existing arm64 installed-package build, exact GabbaBoy pin and generated fixture, native product test boundary and linked-core notices | 05-01 Tasks 1–2 and 05-04 Task 3, canonical build/install and build identity evidence | Covered |
| Research | Standard AppKit window transition and local documentation | 05-04 Tasks 2–3, native session continuation and canonical docs check | Covered |
| Context | D-01, one profile-aware public SDK app; Playstead remains independent | 05-01 Task 1 and 05-04 Task 1 | Covered |
| Context | D-02, selected A78/DMG only and explicit CGB-only refusal | 05-01 Task 1 and 05-04 Tasks 1 and 3 | Covered |
| Context | D-03, one local native picker; PAL remains a separate product route | 05-01 Tasks 1–2 and 05-04 Tasks 1 and 3 | Covered |
| Context | D-04, approved DMG display with A78 presentation retained | 05-02 Task 1 and 05-04 Task 1 | Covered |
| Context | D-05, Arrow/Z/X/Return/Shift DMG map in the UI and guide | 05-02 Task 2 and 05-04 Tasks 1 and 3 | Covered |
| Context | D-06, input release and A78 controls, pause, mute and lifecycle preserved | 05-02 Task 2, 05-03 Task 2 and 05-04 Task 1 | Covered |
| Context | D-07, exact stereo semantics and A78 audio retained | 05-03 Tasks 1–2 and 05-04 Task 1 | Covered |
| Context | D-08, native full-screen continuity for both live profiles | 05-04 Task 2 | Covered |

Rows map the accepted sources to planned proof. Execution will record the actual results in the plan summaries and the phase integration report. The profile and generated fixture prerequisite comes from Phase 4's relocated SDK proof. Phase 5 builds and runs the native host from a separate arm64 install prefix via the existing macOS player command.

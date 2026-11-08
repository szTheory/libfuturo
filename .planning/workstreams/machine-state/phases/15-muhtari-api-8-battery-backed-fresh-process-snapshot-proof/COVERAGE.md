# API Coverage — Muhtari v0.11.1 API 8

> Full coverage by default. Opt-outs are explicit and scoped to this phase's selected LibFuturo profile, not claims about Muhtari's general usefulness.
>
> Surface inventory: every public function declared in the pinned `include/muhtari.h` at source `d58f125297c4d63a7a8108112a5eafff6f53a76a`.

| capability | decision | reason |
|---|---|---|
| `muhtari_get_versions` | INTEGRATE | Verify API 8, ABI 1, behavior revision 6, and native state format 1 for the opt-in profile. |
| `muhtari_create` | INTEGRATE | Create the selected trusted in-process core instance. |
| `muhtari_destroy` | INTEGRATE | Release the instance during orderly process cleanup. |
| `muhtari_get_info` | INTEGRATE | Validate the selected profile's runtime video, audio, and frame-rate metadata. |
| `muhtari_run_frame` | INTEGRATE | Advance the selected profile and produce the public frame/video/audio continuation oracle. |
| `muhtari_state_size` | INTEGRATE | Query the exact bounded native state extent after loading content. |
| `muhtari_save_state` | INTEGRATE | Capture caller-owned native state without advancing guest execution. |
| `muhtari_load_state` | INTEGRATE | Restore API 8 native state after LibFuturo envelope preflight. |
| `muhtari_probe` | OPT-OUT | The selected path validates content through `muhtari_load`; a separate cartridge-inspection API is not needed by the public LibFuturo contract. |
| `muhtari_get_battery` | INTEGRATE | Copy/import and compare the exact selected HSC plus SaveKey media span. |
| `muhtari_get_hsc_rom` | OPT-OUT | The selected generated fixture uses the profile's diagnostic HSC configuration and does not expose or replace HSC firmware. |
| `muhtari_load` | INTEGRATE | Load the exact generated A78 content and effective configuration before snapshot capture or restore. |
| `muhtari_power_cycle` | OPT-OUT | Power-cycle semantics are separate from the approved orderly process restart and snapshot restore route. |
| `muhtari_set_input_ex` | INTEGRATE | Submit the selected digital joystick input through the adapter's existing extended-input mapping. |
| `muhtari_set_input` | OPT-OUT | The selected adapter maps the required digital inputs through `muhtari_set_input_ex`; the parallel basic-input entry point adds no needed behavior. |
| `muhtari_get_memory` | OPT-OUT | Raw volatile memory inspection is outside the public LibFuturo machine-state and persistent-media contract. |
| `muhtari_get_counters` | OPT-OUT | Native diagnostic counters are not needed for the frame-based public oracle; no Muhtari source tick count will be claimed. |

## Boundary

This matrix covers one API 8 profile and one generated HSC/SaveKey fixture. It does not add a general Muhtari API wrapper, support for other controllers/devices, debug memory access, power-cycle behavior, or stable state-format promise. API 7 `muhtari-ntsc-v1` and the default-off base installation remain governed by the existing checks.

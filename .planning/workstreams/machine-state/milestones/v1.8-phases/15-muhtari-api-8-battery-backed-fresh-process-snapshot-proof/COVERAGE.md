# API Coverage — Muhtari v0.11.1 API 8

> Full coverage by default. Opt-outs are explicit and scoped to this phase's selected LibFuturo profile, not claims about Muhtari's general usefulness.
>
> Surface inventory: every public function declared in the pinned `include/muhtari.h` at source `d58f125297c4d63a7a8108112a5eafff6f53a76a`.

| capability | decision | implementation and executable evidence | reason |
|---|---|---|---|
| `muhtari_get_versions` | INTEGRATE | Direct call in `src/muhtari_adapter.c::lf_muhtari_create`; `muhtari_api8_profile`, `muhtari_api8_package_modes` | Verify API 8, ABI 1, behavior revision 6, and native state format 1 for the opt-in profile. |
| `muhtari_create` | INTEGRATE | Direct call in `src/muhtari_adapter.c::lf_muhtari_create`; `muhtari_api8_profile`, source and installed fresh-process CTests | Create the selected trusted in-process core instance. |
| `muhtari_destroy` | INTEGRATE | Direct call in `src/muhtari_adapter.c::lf_muhtari_destroy`; profile and both fresh-process CTests exercise orderly cleanup | Release the instance during orderly process cleanup. |
| `muhtari_get_info` | INTEGRATE | Direct calls in `src/muhtari_adapter.c::lf_muhtari_query_profile` and `lf_muhtari_create`; `muhtari_api8_profile`, `muhtari_api8_package_modes` | Validate the selected profile's runtime video, audio, and frame-rate metadata. |
| `muhtari_run_frame` | INTEGRATE | Direct call in `src/muhtari_adapter.c::lf_muhtari_advance`; `muhtari_api8_fixture_boundary`, `muhtari_api8_snapshot_contract`, source and installed fresh-process CTests | Advance the selected profile and produce the public frame/video/audio continuation oracle. |
| `muhtari_state_size` | INTEGRATE | Direct call in `src/muhtari_adapter.c::lf_muhtari_get_snapshot_size`; `muhtari_api8_snapshot_contract`, source and installed fresh-process CTests | Query the exact bounded native state extent after loading content. |
| `muhtari_save_state` | INTEGRATE | Direct call in `src/muhtari_adapter.c::lf_muhtari_capture_snapshot`; `muhtari_api8_snapshot_contract`, source and installed fresh-process CTests | Capture caller-owned native state without advancing guest execution. |
| `muhtari_load_state` | INTEGRATE | Direct call in `src/muhtari_adapter.c::lf_muhtari_restore_snapshot`; `muhtari_api8_snapshot_contract`, source and installed fresh-process CTests | Restore API 8 native state after LibFuturo envelope preflight. |
| `muhtari_probe` | OPT-OUT | No adapter call; enforced as absent by `cmake/CheckContract.cmake` | The selected path validates content through `muhtari_load`; a separate cartridge-inspection API is not needed by the public LibFuturo contract. |
| `muhtari_get_battery` | INTEGRATE | Direct call in `src/muhtari_adapter.c::lf_muhtari_copy_media`; `muhtari_api8_fixture_boundary`, source and installed fresh-process CTests | Copy/import and compare the exact selected HSC plus SaveKey media span. |
| `muhtari_get_hsc_rom` | OPT-OUT | No adapter call; enforced as absent by `cmake/CheckContract.cmake` | The selected generated fixture uses the profile's diagnostic HSC configuration and does not expose or replace HSC firmware. |
| `muhtari_load` | INTEGRATE | Direct call in `src/muhtari_adapter.c::lf_muhtari_load`; `muhtari_api8_profile`, `muhtari_api8_fixture_boundary`, source and installed fresh-process CTests | Load the exact generated A78 content and effective configuration before snapshot capture or restore. |
| `muhtari_power_cycle` | OPT-OUT | No adapter call; enforced as absent by `cmake/CheckContract.cmake` | Power-cycle semantics are separate from the approved orderly process restart and snapshot restore route. |
| `muhtari_set_input_ex` | INTEGRATE | Direct call in `src/muhtari_adapter.c::lf_muhtari_set_input`; `muhtari_api8_fixture_boundary`, source and installed fresh-process CTests | Submit the selected digital joystick input through the adapter's existing extended-input mapping. |
| `muhtari_set_input` | OPT-OUT | No direct core call; `cmake/CheckContract.cmake` requires the adapter to use the extended entry point | The selected adapter maps the required digital inputs through `muhtari_set_input_ex`; the parallel basic-input entry point adds no needed behavior. |
| `muhtari_get_memory` | OPT-OUT | No adapter call; enforced as absent by `cmake/CheckContract.cmake` | Raw volatile memory inspection is outside the public LibFuturo machine-state and persistent-media contract. |
| `muhtari_get_counters` | OPT-OUT | No adapter call; enforced as absent by `cmake/CheckContract.cmake` | Native diagnostic counters are not needed for the frame-based public oracle; no Muhtari source tick count will be claimed. |

All 17 declared functions retain an explicit disposition. Integrated calls are in the public adapter; the API 8 consumer exercises them through the source and relocated installed package. Opt-outs remain visible and are not added to meet a function-count target. Final route reports and artifact identities are recorded in [local macOS arm64 evidence](evidence/local-macos-arm64.md).

## Boundary

This matrix covers one API 8 profile and one generated HSC/SaveKey fixture. It does not add a general Muhtari API wrapper, support for other controllers/devices, debug memory access, power-cycle behavior, or stable state-format promise. API 7 `muhtari-ntsc-v1` and the default-off base installation remain governed by the existing checks.

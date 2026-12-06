# API Coverage — LibFuturo public C API for selected A78 and DMG profiles

> Evidence is from fresh, focused source and relocated installed-consumer routes on a local emulated Ubuntu 24.04 x86_64 target. Exact run identities and individual results are recorded in [07-QUALIFICATION.md](07-QUALIFICATION.md) and its [machine report](07-QUALIFICATION.json).

| capability | decision | A78 source → relocated tests | DMG source → relocated tests | outcome |
|---|---|---|---|---|
| `lf_get_profile`: profile tuple and limits | INTEGRATE | `muhtari_session` → `muhtari_installed_consumer` | `gabbaboy_source_session` → `gabbaboy_installed_session` | passed |
| `lf_get_capability`: all eight declared results | INTEGRATE | `muhtari_session` → `muhtari_installed_consumer` | `gabbaboy_source_session` → `gabbaboy_installed_session` | passed |
| `lf_create` / `lf_destroy`: instance ownership | INTEGRATE | `muhtari_session` → `muhtari_installed_consumer` | `gabbaboy_source_session` → `gabbaboy_installed_session` | passed |
| `lf_set_input`: masks and sampling | INTEGRATE | `muhtari_session` → `muhtari_installed_consumer` | `gabbaboy_source_session`, `gabbaboy_source_input_stop` → `gabbaboy_installed_session`, `gabbaboy_installed_input_stop` | passed |
| `lf_load`: content, configuration, and bounds | INTEGRATE | `muhtari_session`, `muhtari_load_refusals`, `muhtari_frame_boundaries` → `muhtari_installed_consumer`, `muhtari_installed_load_refusals`, `muhtari_installed_frame_boundaries` | `gabbaboy_source_session`, `gabbaboy_source_refusals`, `gabbaboy_source_boundaries` → `gabbaboy_installed_session`, `gabbaboy_installed_refusals`, `gabbaboy_installed_boundaries` | passed |
| `lf_advance`: progress, video, and audio | INTEGRATE | `muhtari_session`, `muhtari_frame_boundaries` → `muhtari_installed_consumer`, `muhtari_installed_frame_boundaries` | `gabbaboy_source_session`, `gabbaboy_source_input_stop`, `gabbaboy_source_boundaries` → `gabbaboy_installed_session`, `gabbaboy_installed_input_stop`, `gabbaboy_installed_boundaries` | passed |
| `lf_copy_media` / `lf_import_media`: profile media | INTEGRATE | `muhtari_session` → `muhtari_installed_consumer` | `gabbaboy_source_session`, `gabbaboy_source_battery_media`, `gabbaboy_source_battery_refusals` → `gabbaboy_installed_session`, `gabbaboy_installed_battery_media`, `gabbaboy_installed_battery_refusals` | passed |
| `lf_get_snapshot_size` / `lf_capture_snapshot` / `lf_restore_snapshot` | OPT-OUT | Lifecycle not run; capability reports unsupported | Lifecycle not run; capability reports supported | not-run |
| `lf_create_options`: custom allocators | OPT-OUT | Default allocator only | Default allocator only | not-run |
| `LF_CAP_HARDWARE_VIDEO`: hardware output | OPT-OUT | Capability reports unsupported | Capability reports unsupported | unsupported |
| `LF_CAP_CONCURRENT_USE`: parallel calls | OPT-OUT | Capability reports unsupported | Capability reports unsupported | unsupported |

## Measured media boundary

- The A78 default profile reports media-copy capability unsupported. The consumer calls both `lf_copy_media` and `lf_import_media`, verifies both return `LF_UNSUPPORTED`, and confirms copy output bytes and `lf_media_info` remain untouched. The marker is present in both source and relocated consumer logs.
- DMG copy/import passes only for the generated 32,768-byte cartridge fixture with identity `gabbaboy-dmg-mbc1-battery-v1` and an 8,192-byte battery extent. Source and relocated battery-media tests verify the declared checkpoints and refusal cases. This does not qualify a host save-file lifecycle.
- All eight capability results are queried in both session routes. DMG reports snapshot capability supported, but Phase 7 does not exercise snapshot size, capture, or restore; A78 reports snapshot unsupported.

## Explicit limits

Local emulated x86_64 evidence does not establish a native Linux desktop/window/picker/audio route, hosted CI, hardware behavior, or DMG save lifecycle. The browser v2.3 native Chrome safety stop and the Firefox v2.2 one-attempt stop remain unchanged. Generated fixtures and reports stay in run/evidence output, outside installed player assets.

# API Coverage — LibFuturo public C API for selected A78 and DMG profiles

> Full coverage by default. Opt-outs are explicit, reasoned decisions. This matrix covers the selected Muhtari API 7 `muhtari-ntsc-v1` / `muhtari-ntsc-joystick-default` and GabbaBoy `gabbaboy-dmg-v1` / `gabbaboy-dmg-default` package routes. Update each INTEGRATE row with source and relocated installed evidence as Phase 7 executes.

| capability | decision | reason |
|---|---|---|
| `lf_get_profile`: profile tuple and limits | INTEGRATE | Both tuples must match the pinned sources and package metadata in both consumer routes. |
| `lf_get_capability`: eight declared results | INTEGRATE | Query every declared capability; assert supported routes and expected unsupported results for both profiles. |
| `lf_create` / `lf_destroy`: instance ownership | INTEGRATE | Both consumers create, use, and destroy instances through the public contract. |
| `lf_set_input`: masks and sampling | INTEGRATE | Compare accepted controls, rejected bits, and sampled values to independent profile oracles. |
| `lf_load`: content, configuration, and bounds | INTEGRATE | Check valid content plus wrong profile/configuration, malformed, oversized, and unsupported refusals in both routes. |
| `lf_advance`: progress, video, and audio | INTEGRATE | Match profile progress/output tuples and buffer bounds to independent oracles in both routes. |
| `lf_copy_media` / `lf_import_media`: profile media | INTEGRATE | Prove A78 default refusal and exact DMG battery-cartridge identity, extent, and import behavior; no host save-file claim. |
| `lf_get_snapshot_size` / `lf_capture_snapshot` / `lf_restore_snapshot` | OPT-OUT | Snapshot lifecycle is outside Phase 7; Muhtari API 7 is unsupported and DMG snapshots are disabled by default. |
| `lf_create_options`: custom allocators | OPT-OUT | This phase uses the documented default allocator; custom host allocation and injected allocation failure are separate contract coverage. |
| `LF_CAP_HARDWARE_VIDEO`: hardware output | OPT-OUT | Both selected profiles expose software output only; the capability query verifies hardware video is unsupported. |
| `LF_CAP_CONCURRENT_USE`: parallel calls | OPT-OUT | Both hosts serialize each instance; the capability query verifies no concurrent-use promise. |

## Evidence update rule

For each INTEGRATE row, link the focused source-consumer test and matching relocated installed-consumer test. Record any unsupported, failed, or unrun route explicitly. Keep DMG host save-file lifecycle, native Ubuntu window/picker/audio, hosted CI, hardware, and other profiles outside this matrix's Phase 7 proof.

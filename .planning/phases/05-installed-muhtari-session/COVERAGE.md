# API Coverage — Muhtari selected NTSC joystick profile

The complete function surface below comes from the public header at candidate commit [d5fd241e3f4d701d73867cc2e465c56a6fe6793d](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/include/muhtari.h). Decisions apply to Phase 5's accepted bounded profile; they are planning choices, not executed qualification. Opt-outs are grounded in the phase context and phase/authority boundary.

| capability | decision | reason |
|---|---|---|
| muhtari_get_versions | INTEGRATE | Query source API/behavior metadata for the selected profile. |
| muhtari_create | INTEGRATE | Own one native instance using the host allocator callbacks. |
| muhtari_destroy | INTEGRATE | Release the native instance and all adapter-owned storage. |
| muhtari_get_info | INTEGRATE | Validate exact NTSC geometry, rational cadence, audio format and bounds after load. |
| muhtari_run_frame | INTEGRATE | Advance one bounded interval and obtain raw INDEX8 and S16 outputs. |
| muhtari_load | INTEGRATE | Load owned content into the selected NTSC no-BIOS digital-joystick configuration and preserve refusal semantics. |
| muhtari_set_input_ex | INTEGRATE | Submit the two selected joystick ports through the required extended packet. |
| muhtari_probe | OPT-OUT | Generic cartridge-description queries are outside the public Phase 5 contract; the native loader remains the content validator. |
| muhtari_get_battery | OPT-OUT | Battery copy/import and durable progress are Phase 6 requirements. |
| muhtari_get_hsc_rom | OPT-OUT | HSC firmware identity/access is outside this no-firmware session proof and remains a separate persistence/configuration concern. |
| muhtari_power_cycle | OPT-OUT | Phase 5 exposes successful content-load reset, with no separate public reset/power-cycle operation. |
| muhtari_set_input | OPT-OUT | D-02 selects the extended packet rather than the legacy input route. |
| muhtari_get_memory | OPT-OUT | Arbitrary guest-memory access and snapshots are outside the accepted opaque core/host boundary. |
| muhtari_get_counters | OPT-OUT | Native lag/frame statistics are not exposed; the adapter reports completed public guest-work intervals and does not fabricate native ticks. |
| load: NTSC fast boot, selected linear diagnostic, two joystick ports | INTEGRATE | This is the selected reproducible Phase 5 configuration. |
| load: PAL and other regional profiles | OPT-OUT | The accepted profile is NTSC only. |
| load: external BIOS and HSC firmware | OPT-OUT | Protected/external firmware and its configuration are outside this lawful generated-content proof. |
| load: other controller families and expansion configurations | OPT-OUT | D-01 bounds input to the same one-button joystick on both ports; broader devices/configurations need their own profile evidence. |
| input_ex: directions and Button 1 on both ports | INTEGRATE | D-01 defines mask 0xF1F1 and D-02 defines its sampling. |
| input_ex: controls outside the selected joystick mask | OPT-OUT | Console switches, Button 2, paddles, keypads, relative motion, gun and adapter-specific fields are outside the selected mask and accepted controller profile. |

Muhtari has no public whole-machine snapshot method at this pin. `LF_CAP_SNAPSHOT` therefore reports unsupported; copying a RAM span is not a substitute. The separate host palette helper is outside the installed core API and is deferred by D-10. No opt-out silently changes either fact.

# API Coverage — Muhtari embedded API (Phase 6 adapter surface)

> Full coverage by default for the selected installed adapter surface. Opt-outs are explicit and follow the accepted Phase 6 boundary.

| capability | decision | reason |
|---|---|---|
| Core version and profile information used to report the selected Muhtari build | INTEGRATE | Preserve exact source and runtime identity for the installed consumer. |
| Load the selected NTSC profile with `muhtari-ntsc-joystick-default` | INTEGRATE | Preserve the Phase 5 behavior and null-selector default. |
| Load the selected NTSC profile with `muhtari-ntsc-battery-diagnostic` | INTEGRATE | Required to attach HSC and SaveKey for the approved battery diagnostic. |
| Port-0 joystick input in the battery configuration | INTEGRATE | The first joystick remains available; port 2 is SaveKey and is not advertised as a joystick. |
| Bounded frame advancement and diagnostic progress | INTEGRATE | Required to establish 1/1 and 2/2 battery progress against independent expectations. |
| Existing indexed video and audio session outputs | INTEGRATE | Preserve the separate required Muhtari session proof in the canonical route. |
| Layout-v1 aggregate query, copy, import, and generation | INTEGRATE | Required for SAVE-05/06; expose only the exact 34,816-byte span through caller-owned memory. |
| Additional controller families, port topologies, and regions | OPT-OUT | Explicitly out of scope; Phase 6 adds only the approved NTSC diagnostic configuration. |
| Machine snapshots and whole-machine continuation state | OPT-OUT | Muhtari exposes battery media for this proof; snapshots are explicitly outside the approved Phase 6 scope. |
| Browser, other-platform, hosted, or hardware-specific Muhtari routes | OPT-OUT | Qualification is limited to the selected local macOS arm64 profile. |


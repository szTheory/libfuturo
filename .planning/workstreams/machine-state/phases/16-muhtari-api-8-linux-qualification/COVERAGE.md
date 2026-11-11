# API Coverage — Muhtari v0.12.0 / API 8

> Full coverage by default. This phase requalifies the existing LibFuturo adapter surface for one exact released profile/configuration on two target tuples. `INTEGRATE` means the existing adapter operation stays in the selected qualification contract; it does not claim every Muhtari API 8 capability is generally supported. Every other public function is explicitly opted out of this bounded phase.

Pinned capability source: [`include/muhtari.h` at source `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a`](https://github.com/szTheory/muhtari/blob/363b2e338f69ad7a71c4c7df93f76eea6e6fed0a/include/muhtari.h). The local sibling checkout was read-only and clean at HEAD `4e54db49beb2318315c44b81179b4abdaa0f5026`; the capability list below is taken from the pinned release file, not that newer checkout.

| capability | decision | reason |
|---|---|---|
| `muhtari_get_versions` | INTEGRATE | Required to bind the exact API/ABI/behavior/state-format identity. |
| `muhtari_create` / `muhtari_destroy` | INTEGRATE | Existing adapter lifetime runs in both fresh processes and must remain valid on both targets. |
| `muhtari_get_info` | INTEGRATE | Existing adapter validates the selected profile's media and timing metadata. |
| `muhtari_run_frame` | INTEGRATE | Required to prove the literal post-restore continuation. |
| `muhtari_state_size` / `muhtari_save_state` / `muhtari_load_state` | INTEGRATE | These are the existing native snapshot capture/restore operations under qualification. |
| `muhtari_load` | INTEGRATE | Required to select the exact generated cartridge/configuration in each fresh process. |
| `muhtari_set_input_ex` | INTEGRATE | This is the existing adapter's input path; preserve it without adding a new input contract. |
| `muhtari_get_battery` | INTEGRATE | Required for the selected battery-backed profile and receiver-local generation checks. |
| `muhtari_probe` | OPT-OUT | Generic cartridge probing is not needed to qualify the one selected profile and fixture; no probing API change is planned. |
| `muhtari_get_hsc_rom` | OPT-OUT | Direct HSC ROM retrieval is not part of the host-owned battery/checkpoint transaction or selected A/B proof. |
| `muhtari_power_cycle` | OPT-OUT | This phase proves successful close and orderly fresh-process reopen; in-process power-cycle semantics are a separate behavior. |
| `muhtari_set_input` | OPT-OUT | The adapter uses the extended input method; a legacy-input path qualification is not needed for this route. |
| `muhtari_get_memory` | OPT-OUT | The selected battery contract is exposed through `muhtari_get_battery`; generic mutable memory spans are outside the snapshot proof. |
| `muhtari_get_counters` | OPT-OUT | Internal diagnostic counters are not part of LibFuturo's public result or this route's literal oracle. |

The scope remains one API 8 version, profile, configuration, generated fixture, Linux/x86_64 Ubuntu 24.04 result and separate macOS arm64 result. The seven requirements and accepted limits in the active roadmap remain authoritative; this matrix does not authorize additional API methods, profiles, cores, platforms, releases or durability/authentication claims.

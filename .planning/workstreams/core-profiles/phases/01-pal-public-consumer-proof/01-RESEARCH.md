---
phase: 01-pal-public-consumer-proof
milestone: v1.0
researched: 2026-11-11
---

# Phase 1 Research: PAL Public Consumer Proof

## Summary

Muhtari PAL support is a cross-cutting profile variant, not a metadata-only addition. LibFuturo currently selects a single API 8 Muhtari profile, and the adapter hardcodes NTSC identity, geometry, rates, capacities and media region. The implementation must carry the selected profile identity into the adapter and preserve it through create, configuration resolution, load, capabilities, metadata and advance. Existing public structures express the required geometry, timing, audio bounds and refusal behavior; a public API/ABI change is not required.

The precise Muhtari v0.12.0 PAL data and release limits are in the milestone-level [RESEARCH.md](../RESEARCH.md). Use only that released source for this phase and keep the phase fixture/oracle project-owned.

## Existing Implementation Map

| Concern | Existing path | Planning implication |
|---|---|---|
| Profile selection and create | `src/synthetic.c`: `is_muhtari_profile()` gates lookup, capabilities and creation; `lf_muhtari_create()` does not receive a selected profile ID. | Add a distinct API 8 PAL identity and pass it into the internal adapter. Keep API 7's NTSC-only identity. Do not let the PAL descriptor create an NTSC session. |
| Configuration | `src/muhtari_adapter.c`: `lf_muhtari_resolve_configuration()` accepts the NTSC default and the battery diagnostic configuration without profile context. | Resolve the PAL joystick default explicitly; reject NTSC or battery diagnostic IDs when selected with PAL. Preserve the NTSC battery route. |
| Metadata and native contract | `src/muhtari_adapter.c`: profile geometry, frame/sample rates and validation are NTSC constants. The public profile/load/run structures already represent these values. | Use PAL values consistently in profile reporting and native-runtime validation; no shared public structure change is needed. |
| Storage and media load | Adapter creation allocates fixed NTSC video/audio buffers; load selects `MUHTARI_REGION_NTSC`. | Parameterize capacity and region together with the profile. A failure to load PAL must not replace an already live NTSC session. |
| Advance and output | `lf_muhtari_advance()` validates the requested video/audio extents before core calls, copies native rows and returns only produced PCM. | Validate the complete 320x292 PAL extent and 962-sample maximum before progress or writes; copy all rows and only produced samples. Reject undersized spans without partial output. |
| Snapshot behavior | The adapter's snapshot gate is tied to the NTSC battery configuration and qualified fixture. | Keep PAL discovery and all read/restore operations unsupported; retain the existing NTSC snapshot test untouched. |

## Consumer and Fixture Patterns

- `tests/installed-consumer/muhtari_snapshot.c` is the API 8 public consumer for metadata, load, input, advance and NTSC snapshots; its assertions are coupled to the NTSC battery fixture and must remain as the NTSC regression.
- `tests/installed-consumer/muhtari_session.c` demonstrates exact metadata, guarded destination buffers, refusal results and continuation comparison. `tests/installed-consumer/muhtari_oracle.h` contains NTSC expectations and is not an oracle for PAL.
- `tests/installed-consumer/muhtari_fixture.h` generates the project-owned fixture. PAL needs its own independent literal pixel, PCM and cadence expectations. Do not use upstream PAL diagnostics/hashes for different content.
- API 8 source tests are registered in root `CMakeLists.txt`; installed-consumer tests and relocation checks are in `tests/installed-consumer/CMakeLists.txt` and `tests/installed-consumer/relocate-muhtari-api8-consumer-stage.sh`. The exact-run manifest/required inventory is maintained by `scripts/check-muhtari-api8.sh` and `tests/installed-consumer/relocate-muhtari-api8.sh`.
- Keep one PAL consumer/oracle reused by the source and relocated installed routes. The installed route must continue checking that execution resolves libraries/configuration from the relocated prefix, and evidence must bind the dependency/profile/configuration/fixture plus tested source/build, binaries and results.
- Existing API 7 tests include an unavailable-PAL-like configuration control in `muhtari_session.c`; preserve it to prevent API 8 PAL selection from leaking into API 7.

## Failure Cases and Oracle Requirements

1. Metadata reports the selected PAL profile, its exact Muhtari v0.12.0 build identity and released PAL geometry/rates/capacity without changing NTSC/default selectors.
2. Explicit PAL load produces all 292 rows and valid bounded PCM for the generated fixture. Literal pixels and samples come from an independent oracle. Check the initial partial interval and enough following intervals to observe both 961- and 962-sample results and fractional carry.
3. Unknown/cross-profile configurations, too-small video/audio spans and PAL snapshot requests fail before guest progress and leave caller output unchanged.
4. A failed PAL load preserves an already live NTSC session, its continuation and the next output.
5. Source and relocated installed consumers run the same assertions; existing API 8 NTSC snapshot and API 7/default-off controls still pass.

These are executable checks through the public LibFuturo consumer boundary. Unit checks of adapter constants alone cannot close the consumer or installed-artifact requirements.

## Validation Architecture

- Focused development: `./scripts/check-muhtari-api8.sh --focus profile`, if the current script's supported focus filter includes the new profile tests. This is iteration feedback only.
- Phase acceptance: the unfiltered `./scripts/check-muhtari-api8.sh` for API 8 source and relocated installed evidence, then `./scripts/check.sh` for API 7/default-off regression.
- Required negative controls: wrong/unknown configuration, undersized destinations, load failure preservation, PAL snapshot refusal, API 7 unavailable PAL, and NTSC battery/snapshot unchanged.
- Exact artifact identity is owned by the existing manifest/validator and relocation scripts; do not introduce a parallel report format or duplicate harness.
- This phase's executable local target is macOS arm64. Native Linux and hosted qualification are Phase 2 and stay pending until the exact tested source/ref/workflow mapping exists. ARM-host emulation does not qualify Linux.
- No tests were run as part of this research record. The phase commands must run after implementation and after the final relevant change.

## Research Boundaries

Facts about the released PAL mode come from the milestone's pinned Muhtari v0.12.0 source/docs and are already recorded in the milestone `RESEARCH.md`. Current LibFuturo file paths above were cross-checked against the source tree and phase assumptions/pattern reviews. Exact PAL pixel/PCM/sample sequences remain to be derived and verified in implementation. No retail-game, hardware-calibration, browser, PAL snapshot, battery-save, durability or cross-build claim follows from this phase.

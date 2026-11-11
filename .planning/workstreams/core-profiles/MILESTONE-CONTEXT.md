# Recommended milestone: Muhtari PAL Profile Qualification

## Selected outcome

Add one explicitly selected Muhtari API 8 PAL profile through LibFuturo's
public installed-consumer boundary. Keep the existing NTSC profiles and
machine-snapshot qualification unchanged. Track this as the first milestone
in a separate `core-profiles` workstream so machine-state v1.9 remains active
and honestly pending its Linux and hosted gates.

## Why this is next

- Released Muhtari v0.12.0, commit
  `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a`, exposes
  `MUHTARI_REGION_PAL` and a load-time region override. Its public embedding
  guide documents PAL output as 320x292, 3,546,894/71,051 frames per second,
  48 kHz mono audio and at most 962 samples per frame. Its PAL diagnostic
  records exact 601-call timing/sample behavior, but expressly does not claim
  hardware calibration or retail-game playability.
- LibFuturo currently identifies Muhtari profiles as NTSC, sets the Muhtari
  media region to NTSC, and hardcodes NTSC width, height, cadence and audio
  capacity. This is a concrete supported-source gap, not a request to wait for
  adopter interest.
- The v1.9 machine-state Linux/hosted gate is independent and has no matching
  source ref. PAL implementation, source/installed tests and docs can advance
  without weakening or repeating that gate.

## Alternatives considered

| Candidate | Value | Cost / dependency | Decision |
|---|---|---|---|
| Muhtari PAL profile | Closes a source-backed region gap in the existing core adapter and makes exact region metadata available to a public consumer. | Medium: profile selection, taller buffers, fractional frame/audio cadence, output oracles, identity/capability boundaries. Reuses the existing released core and CTest stack. | **Select now.** |
| Expose machine snapshots through another host | Makes an existing snapshot API more visible in a host journey. | Medium; user value is inferred, and a browser route adds browser-state and host-owned checkpoint policy. Does not close the PAL gap. | Defer; keep as a later consumer capability candidate. |
| Browser PAL session | Adds visible PAL playback through the browser host. | Depends on a supported LibFuturo PAL profile, and the browser package currently uses an older Muhtari release. Adds Wasm/browser pacing and rendering qualification. | Defer until the core profile exists. |
| Expansion-device profile | Adds another real hardware configuration. | More input, media, and state behavior with narrower coverage and no more direct evidence than PAL. | Defer. |

## Proposed boundary

- Give PAL its own profile identity and default joystick configuration. Select
  PAL explicitly in the adapter; never infer a qualified profile from an
  unrelated NTSC profile identifier.
- Keep `muhtari-ntsc-v1` (API 7/default behavior) and
  `muhtari-ntsc-v2` (API 8 snapshot route) unchanged.
- Qualify one generated, project-owned PAL A78 fixture through source and a
  relocated installed LibFuturo consumer. Check exact profile metadata,
  geometry, frame timing, output extents, audio capacity and a literal output
  oracle. Include buffer/refusal and wrong-profile controls.
- Keep snapshots unsupported for PAL until a separate PAL continuation route
  qualifies them. Do not expose the NTSC battery-diagnostic configuration as a
  PAL save/snapshot promise.
- Run existing NTSC and API 7/default-off compatibility regressions. Add PAL
  checks to the canonical API 8 route rather than a new recurring job.
- Use no production dependency. Generate test content in this repository;
  do not copy an upstream diagnostic ROM into LibFuturo.
- Make no browser, physical-hardware calibration, broad Atari 7800
  compatibility, crash-recovery, or cross-build snapshot claim.

## Verification and release posture

Make the profile contract and negative controls executable, and verify both
source and relocated installed consumers. Reuse the current CMake/CTest and
artifact-validation patterns. Hosted CI should run the same unfiltered
canonical command once an exact source/ref/workflow mapping exists. Until
then, record local evidence and leave the hosted result pending; do not bind it
to the unrelated browser-host PR. No software release or tag is selected by
this planning record.

## Primary source and local evidence

- [Muhtari v0.12.0 public header](https://github.com/szTheory/muhtari/blob/v0.12.0/include/muhtari.h)
- [Muhtari v0.12.0 embedding guide](https://github.com/szTheory/muhtari/blob/v0.12.0/docs/embedding.md)
- [Muhtari v0.12.0 PAL diagnostic evidence and limits](https://github.com/szTheory/muhtari/blob/v0.12.0/docs/pal-tests.md)
- LibFuturo gap: `src/muhtari_adapter.c` (`info_matches_profile`, `fill_profile`, and `media.region` selection).
- Upstream local tag check: `$HOME/projects/muhtari` has `v0.12.0` at the exact commit above; its newer local HEAD is not used as the candidate dependency.
- Machine-state blocker and exact-source boundary: [Phase 16 hosted gate](../machine-state/phases/16-muhtari-api-8-linux-qualification/16-HOSTED-CI.md).

This is the accepted rolling-work priority under the maintainer's instruction
to continue independent LibFuturo work while route-local external gates are
pending. It is not a new adopter claim or an instruction to change Muhtari.

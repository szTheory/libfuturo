# Muhtari PAL profile research

**Research date:** 2026-11-11  
**Candidate dependency:** Muhtari v0.12.0, commit
`363b2e338f69ad7a71c4c7df93f76eea6e6fed0a` (released tag; newer local HEAD
is not a selected dependency)

## Verified source facts

- The released public header declares `MUHTARI_REGION_NTSC` and
  `MUHTARI_REGION_PAL`, and `muhtari_media.region` selects a region explicitly.
  The header describes `muhtari_info` as reporting selected native geometry,
  exact frame rate, aspect ratio, sample rate and maximum audio samples.
- The release embedding guide records PAL as 320x292 pixels,
  3,546,894/71,051 frames per second, 48 kHz mono, and at most 962 samples
  per frame. A packed native frame is 93,440 bytes. The public LibFuturo
  profile structure currently has no pixel-aspect-ratio field, so this
  milestone should not claim it exposes that value.
- PAL fast boot starts partway through a frame: first output has 960 samples.
  Full frames run for 142,102 ticks and carry the fractional sample phase,
  producing 961 or 962 samples. The guide documents the exact 601-call result
  for the released PAL diagnostic; its video/audio values are emulator-policy
  evidence, not hardware calibration.
- Muhtari's load path commits a region only after successful validation. A
  failed load retains the prior active region and cartridge. Region remains
  fixed through power cycle. The LibFuturo adapter must preserve the same
  observable failed-load behavior at its public boundary.
- The official PAL diagnostic does not establish retail-game compatibility
  or physical PAL hardware accuracy. No hardware or user-interface evidence
  is needed for this profile milestone.

## LibFuturo gap and integration shape

`src/muhtari_adapter.c` currently exposes only `muhtari-ntsc-v1` under API 7
and `muhtari-ntsc-v2` under API 8. Its profile constants and metadata assume
320x242 video, 801 maximum audio samples and the NTSC rational cadence; load
sets `media.region = MUHTARI_REGION_NTSC`. The common dispatcher in
`src/synthetic.c` recognizes only those Muhtari profile names. This is a
bounded missing profile in an existing adapter, not a reason to add a generic
region framework or public ABI fields.

The smallest honest route is a separately named PAL profile and default
joystick configuration, selecting `MUHTARI_REGION_PAL` explicitly. The
per-instance selection must govern `lf_get_profile`, instance creation/load,
buffer extents, audio limits, capability answers and error behavior. Keep the
existing API 8 battery snapshot route bound to NTSC and have PAL report
snapshot unsupported before mutation. No battery-save or HSC/SaveKey promise is
needed for the generated PAL fixture.

## Test and evidence design

- Generate a project-owned A78 test image; do not copy the upstream PAL ROM or
  add a source dependency. Select the new profile through the public `lf_*`
  APIs.
- Check exact metadata against the released header/docs, including 320x292,
  3,546,894/71,051, 48,000/1, one audio channel and 962 maximum samples.
- Use separately bounded video/audio storage sized from the PAL metadata. Test
  the complete public frame extent, 292-row copying, audio capacity boundary,
  invalid/cross-profile configuration and failed-load preservation.
- Use an independent literal oracle for the generated fixture's native pixels
  and PCM. Check the first partial-frame sample count and enough full frames to
  exercise the 961/962 fractional carry. Do not copy diagnostic-specific
  frame hashes to a different fixture.
- Run the route once from the source tree and independently from relocated
  installed artifacts. Retain API 7/default-off and API 8 NTSC/snapshot
  regressions.
- Add these checks to the existing canonical API 8 command and its artifact
  validator; do not add another hosted job just for PAL. The current checkout
  still lacks a matching remote source/ref, so hosted evidence must remain
  pending until that binding exists. ARM-host emulation is diagnostic, not
  native Linux qualification.

## Stakeholder and adversarial review

| Lens | Consequence | Guardrail |
|---|---|---|
| Core adapter | Explicit region selection changes machine timing and output height. | Give PAL its own profile identity/configuration and exact released source pin. |
| Host renderer | Video needs a taller destination; the pixel aspect ratio is not represented in `lf_profile`. | Allocate from profile extents and state that presentation aspect remains host policy. |
| Audio | Existing 801-sample NTSC capacity is too small for PAL; startup is a partial frame. | Expose 962 as PAL capacity; test 960 first output and steady fractional carry. |
| Save/state owner | Existing snapshot qualification is profile/fixture-specific. | Keep PAL snapshot and battery-save capabilities unsupported. |
| Security/robustness | Wrong configuration, undersized buffers or failed loads can invalidate host state. | Test refusal before guest work or buffer writes and compare the previous live profile/output after failed loads. |
| Build and CI | Additional profile checks can lengthen an already substantial route. | Reuse existing dependencies, one canonical command and existing job; measure added critical-path time before optimizing. |
| Product/UI | A PAL profile is not a graphical player, browser route or hardware promise. | Claim only the exact public installed-consumer result. |

## Sources

- [Muhtari v0.12.0 header](https://github.com/szTheory/muhtari/blob/v0.12.0/include/muhtari.h)
- [Muhtari v0.12.0 embedding guide](https://github.com/szTheory/muhtari/blob/v0.12.0/docs/embedding.md)
- [Muhtari v0.12.0 PAL diagnostic](https://github.com/szTheory/muhtari/blob/v0.12.0/docs/pal-tests.md)
- Local exact-tag inspection in `$HOME/projects/muhtari`; no sibling files were changed.
- Current adapter and public profile contract: `src/muhtari_adapter.c`,
  `src/synthetic.c`, and `include/libfuturo/libfuturo.h`.

## Confidence and limits

High confidence that released Muhtari provides the PAL metadata/output path and
that LibFuturo currently rejects it by hardcoding NTSC. Medium confidence in
the relative adopter demand because independent third-party use is not
documented. The milestone should qualify the released core behavior through
LibFuturo; it must not turn upstream's emulator-policy test into a hardware or
general-playability claim.

# Phase 2 Patterns: CGB Public Consumer Qualification

The phase extends the existing optional GabbaBoy integration. Reuse its public consumer and evidence route; keep profile-specific bounds and output conversion explicit.

| Planned file | Closest tracked analog and pattern | Guidance for this phase |
|---|---|---|
| `src/synthetic.c` | `is_gabbaboy_profile()` and the Muhtari ID-to-profile selector | Use a distinct CGB profile ID/configuration path. Do not map the new profile to DMG by default or leak CGB selection into API 7/default-off behavior. |
| `src/gabbaboy_adapter.c` | Existing profile metadata, load preflight, frame-boundary advance and `copy_completed_outputs()` | Keep DMG constants and `LF_VIDEO_INDEX8` behavior intact. Add CGB-specific RGB555 scratch and checked RGB24 row conversion. The current audio copy converts native frames to two scalar channels; preserve stereo pairs. Validate all caller extents before core advancement or output writes. |
| `src/nesturbator_adapter.c` | Existing `LF_VIDEO_RGB24` metadata, caller-owned RGB row handling and overflow-safe extents | Reuse the public RGB24 conventions, not Nesturbator timing or core-tick semantics. |
| `tests/installed-consumer/gabbaboy_fixture.h` | `lf_build_gabbaboy_fixture()` creates a lawful 32 KiB ROM-only image, fills header fields, computes checksum and emits a deterministic guest program | Add separate native-CGB and compatibility fixtures with deterministic visible color, input and audio behavior. Keep fixture provenance, rights and digest in `tests/fixtures/gabbaboy/README.md`; do not use commercial ROMs or a core output digest as the sole oracle. |
| `tests/installed-consumer/gabbaboy_oracle.h` | Existing literal shade, audio and progress expectations | Add independent RGB24 values and channel-order/conversion expectations. Include row padding and caller-buffer preservation. A core-versus-adapter comparison is diagnostic only. |
| `tests/installed-consumer/gabbaboy_session.c` | Public-boundary metadata, frame/input, refusals, continuation and boundary cases | Reuse the consumer for both profiles, with distinct profile/configuration result markers. Preserve current DMG CGB-header refusal and add CGB PGB/matrix/load-preservation controls. |
| `cmake/ValidateGabbaBoyResults.cmake` and `CMakeLists.txt` | Existing exact source/installed report pairing and required CTest result inventory | Add distinct CGB source and installed evidence rows; retain source, build, fixture, package and binary identity checks. Missing, duplicate, stale or substituted identity fields must continue to fail closed. |
| `cmake/ExpectGabbaBoyOracleFailure.cmake` | Existing deliberate shade/channel/count/progress mutations | Add deliberate RGB conversion/channel-order and mode/oracle mutations and require each to produce the expected failure marker. |
| `tests/installed-consumer/relocate-gabbaboy.sh` and `scripts/check.sh` | Existing relocated installed consumer and canonical check route | Extend the existing route and keep the relocated executable independent of checkout/build paths. Add no new job, dependency, cache or sharding without measured need. |
| `docs/gabbaboy-profile.md` and the support ledger | Existing DMG profile contract and pinned-core support statement | Clearly separate generated-fixture CGB-CPU-E software evidence from DMG support, game compatibility, physical hardware, perceptual output, persistence and portability claims. |

Representative existing patterns:

```c
static int is_gabbaboy_profile(const char *profile_id) {
#if defined(LF_HAS_GABBABOY)
  return profile_id != NULL &&
         strcmp(profile_id, k_gabbaboy_profile_id) == 0;
```

```c
for (size_t frame = 0U; frame < audio_frames; ++frame) {
  request->audio_data[frame * 2U] = state->native_audio[frame].left;
  request->audio_data[frame * 2U + 1U] = state->native_audio[frame].right;
}
```

```c
destination[0x0143U] = 0x00U; /* DMG only */
destination[0x0147U] = 0x00U; /* ROM only */
destination[0x0148U] = 0x00U; /* 32 KiB */
destination[0x0149U] = 0x00U; /* no external RAM */
```

These are extension points, not a mandate to share every helper: keep separate CGB and DMG output formats, timing maxima and result identities wherever sharing would make the bounds ambiguous.

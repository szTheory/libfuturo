# Phase 5: Installed Muhtari Session — Pattern Map

**Mapped:** 2026-11-02  
**Files analyzed:** 15 candidate paths from the saved phase context and research  
**Analogs found:** 13 / 15; indexed-byte semantics and the combined input/audio diagnostic have no direct implementation analog

> Candidate paths below are derived from the accepted phase scope. Exact Muhtari option, target, profile, and test names remain planner discretion. Every existing analog was checked as tracked source.

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|---|---|---|---|---|
| `include/libfuturo/libfuturo.h` | public API declaration | request/response | same file; current profile/run records | exact for extension; no INDEX8 value yet |
| `src/libfuturo_internal.h` | internal API boundary | request/response | same file; Nesturbator declarations | exact |
| `src/muhtari_adapter.c` | core adapter | input transform, frame/output response | `src/nesturbator_adapter.c` | role match |
| `src/synthetic.c` | profile/session dispatcher | request/response | current synthetic/Nesturbator dispatcher | exact |
| `cmake/MuhtariProbe.cmake` | dependency acquisition and identity gate | build/provenance | `cmake/NesturbatorProbe.cmake` | exact |
| `CMakeLists.txt` | target, package, and test wiring | build/batch | current targets and required-route manifests | exact |
| `cmake/libfuturoConfig.cmake.in` | installed dependency resolution | package resolution | current colocated Nesturbator config | role match; Muhtari must stay conditional |
| `docs/contract.md` | shared public contract | reference | existing LC obligations and traceability table | exact |
| `docs/muhtari-profile.md` | profile reference | reference | `docs/nesturbator-profile.md` | exact |
| `examples/muhtari/main.c` | consumer example | request/response | `examples/synthetic/main.c` | role match |
| `tests/installed-consumer/muhtari_fixture.h` | deterministic fixture builder | transform | `tests/installed-consumer/nesturbator_save_fixture.h` | role match |
| `tests/installed-consumer/muhtari_oracle.h` | independent expected values | comparison | `tests/installed-consumer/nesturbator_save_oracle.h` | role match |
| `tests/installed-consumer/muhtari_session.c` | installed public consumer | request/response | `tests/installed-consumer/nesturbator_session.c` | role match |
| `tests/installed-consumer/CMakeLists.txt` and `relocate-consumer.sh` | downstream package proof | package/build/run | current installed consumer and relocation route | exact |
| `cmake/ExpectMuhtariLoadFailure.cmake`, `cmake/ExpectMuhtariOracleFailure.cmake`, and `scripts/check.sh` | refusal/oracle controls and canonical inventory | batch/test | `cmake/ExpectNesturbatorLoadFailure.cmake`, `cmake/ExpectNesturbatorOracleFailure.cmake`; current required-result manifest | exact |

## Pattern Assignments

### `src/muhtari_adapter.c` and `src/libfuturo_internal.h`

**Analogs:** `src/nesturbator_adapter.c`, `src/libfuturo_internal.h`

The internal boundary declares one opaque core state and profile/create/destroy/load/input/advance operations; keep Muhtari operations behind the same pattern. The adapter owns the core instance and scratch buffers, fills profile metadata from constants, maps statuses, validates caller extents before entering the core, and updates session state only after successful loads.

**Profile record pattern** (`src/nesturbator_adapter.c:60-91`):

```c
static void fill_profile(lf_profile *out) {
  *out = (lf_profile){
      .struct_size = sizeof(*out),
      .profile_id = k_profile_id,
      .core_id = k_core_id,
      .build_id = k_build_id,
      .input_mask = LF_NESTURBATOR_INPUT_MASK,
      .time_unit = LF_TIME_FRAME,
      .input_sampling = LF_INPUT_AT_ADVANCE_START,
      .video_format = LF_VIDEO_RGB24,
      .audio_encoding = LF_AUDIO_S16_NATIVE,
```

**Preflight and input ordering** (`src/nesturbator_adapter.c:351-369`):

```c
if (request->video_data == NULL || request->audio_data == NULL ||
    request->video_stride_bytes < video_width_bytes) {
  return LF_INVALID_ARGUMENT;
}
if (!checked_video_extent(request->video_stride_bytes, video_width_bytes,
                          LF_NESTURBATOR_VIDEO_HEIGHT, &video_extent)) {
  return LF_LIMIT_EXCEEDED;
}
if (request->video_capacity_bytes < video_extent ||
    request->audio_capacity_samples < LF_NESTURBATOR_MAX_AUDIO_SAMPLES) {
  return LF_BUFFER_TOO_SMALL;
}

memset(&core_input, 0, sizeof(core_input));
core_input.size = (uint32_t)sizeof(core_input);
core_input.buttons[0] = (uint8_t)(state->pending_buttons & UINT32_C(0xFF));
```

**Load state pattern** (`src/nesturbator_adapter.c:270-284`): the adapter returns immediately on a core load error and changes loaded/progress/input state only after the core succeeds. Reuse this ordering for the required refused-load continuation guarantee.

**Important difference:** Do not copy Nesturbator's palette conversion (`src/nesturbator_adapter.c:398-419`). That adapter maps native palette indexes to RGB24. Muhtari Phase 5 must advertise INDEX8 and copy raw color-number bytes without conversion, as D-09 requires. This output path has no existing analog.

### `src/synthetic.c`

**Analog:** `src/synthetic.c:221-428`

Add Muhtari as another profile owner in the existing dispatcher. Follow the current `is_nesturbator_profile`, owner-kind, `lf_get_profile`, capability, `lf_create`, `lf_set_input`, `lf_load`, and `lf_advance` branches. Keep each core's implementation in its own adapter; do not add a new public entry point or a second machine implementation.

**Dispatch pattern** (`src/synthetic.c:221-233`):

```c
lf_status lf_get_profile(const char *profile_id, lf_profile *out) {
  if (out == NULL || out->struct_size != sizeof(*out)) {
    return LF_INVALID_ARGUMENT;
  }
  *out = (lf_profile){.struct_size = sizeof(*out)};
  if (is_synthetic_profile(profile_id)) {
    fill_synthetic_profile(out);
    return LF_OK;
  }
  if (is_nesturbator_profile(profile_id)) {
    return lf_nesturbator_query_profile(out);
  }
```

Capabilities are profile-specific (`src/synthetic.c:236-260`); enumerate unsupported snapshot, hardware-video, and concurrent-use outcomes explicitly for Muhtari. Extend `src/libfuturo_internal.h` with matching opaque-state prototypes, following lines 6-21.

### `cmake/MuhtariProbe.cmake`, `CMakeLists.txt`, and `cmake/libfuturoConfig.cmake.in`

**Analogs:** `cmake/NesturbatorProbe.cmake`, `CMakeLists.txt:12-14,56-107`, `cmake/libfuturoConfig.cmake.in`

Mirror the exact public-origin/full-commit/clean-tree checks and reject source overrides before adding the dependency. The current probe checks the expected repository and revision, requires the source in the build tree, rejects a dirty fetched source, and only then calls `add_subdirectory` (`cmake/NesturbatorProbe.cmake:3-20,35-40,42-90`). Record the verified revision into the profile build identity and report exact installed artifact paths in the consumer.

The current installed library is a static target linked privately to the pinned core, then exported with its public header and package config (`CMakeLists.txt:56-107`). `cmake/libfuturoConfig.cmake.in:3-22` directly includes the colocated Nesturbator package to prevent package redirects from substituting it. Muhtari is default-off, so the Muhtari dependency and export resolution must be conditional; do not make the base SDK require Muhtari. The research identifies that the pinned upstream CMake project skips its install/export block as a subproject, so use a libfuturo-owned install/export route or a separately installed dependency while preserving one relocated consumer proof.

### `tests/installed-consumer/*` and `tests/installed-consumer/relocate-consumer.sh`

**Analogs:** `tests/installed-consumer/CMakeLists.txt`, `tests/installed-consumer/relocate-consumer.sh`, `tests/installed-consumer/nesturbator_session.c`

The downstream project uses required C17, finds `libfuturo` only under the expected prefix, asserts that imported archives/configs/headers resolve under it, then links through the installed target (`tests/installed-consumer/CMakeLists.txt:5-27,29-76,96-110`). Extend that seam for the Muhtari-enabled package and assert both the libfuturo and Muhtari installed artifacts resolve from the moved prefix.

The relocation script copies only consumer sources into a separate temporary directory, moves the install prefix, blocks checkout/build/staging paths while it configures, builds, and runs, and checks a precise result marker (`tests/installed-consumer/relocate-consumer.sh:45-70,237-260,344-362,369-394,435-448`). Reuse the isolation and cleanup controls; add the Muhtari consumer's source/header list and report identity. Do not weaken the existing ordinary-completion/SIGTERM restoration controls.

`tests/installed-consumer/nesturbator_session.c:1096-1206` is a public-call path for profile creation, generated fixture load, logical input, output bounds, A/V checks, and exact success markers. It is a useful integration analog, but its combined fixture/oracle arrangement should not be copied for the new diagnostic.

### `tests/installed-consumer/muhtari_fixture.h` and `tests/installed-consumer/muhtari_oracle.h`

**Analogs:** `tests/installed-consumer/nesturbator_save_fixture.h` and `tests/installed-consumer/nesturbator_save_oracle.h`

Keep generator inputs and expected observations in different tracked files. The existing fixture builder constructs its image from declared C bytes, checks destination capacity, initializes deterministic content, and writes reset vectors. The separate oracle header contains literal expected bytes/digest and compares observed output against those independent values. For Muhtari, the new owned diagnostic must make both joystick ports observable and produce indexed pixels plus non-silent PCM; no existing fixture demonstrates that combination. Record the fixture source, generator/tool identity if used, digest, license, and exact dependency pin separately from the expected values.

**Refusal and negative-control analogs:** `cmake/ExpectNesturbatorLoadFailure.cmake:1-59` first requires the normal tracer to pass, then checks that incorrect status and state-divergence expectations fail. `cmake/ExpectNesturbatorOracleFailure.cmake:11-55` repeats that structure for a deliberately wrong expected pixel. Apply the same comparator and failure path to at least one perturbed indexed pixel; a negative control that bypasses the normal comparator is not equivalent.

### Contract docs, profile docs, and example

**Analogs:** `docs/contract.md:24-104`, `docs/nesturbator-profile.md:1-15,33-63,113-151,185-205`, `examples/synthetic/main.c:55-125`

`docs/contract.md` owns shared lifecycle, buffer ownership, failed-load, logical-input, guest-progress, limits, and status obligations. Put new shared INDEX8 semantics and any changed frame-unit wording there only when they apply across profiles. Put Muhtari-specific mask, 39,375,000/656,711 steady cadence, partial first advance, 320x242 indexed output, mono S16/48 kHz audio, 801-sample bound, and exact error postconditions in `docs/muhtari-profile.md`, following the Nesturbator profile's identity/loading/input-output/capability/error sections. Keep palette/presentation policy out of this phase.

The synthetic example demonstrates the consumer flow: query and validate the profile, query supported and unsupported capabilities, create, set logical input, request bounded work, check result metadata, and clean up (`examples/synthetic/main.c:55-125`). For Muhtari, the installed consumer is the authoritative acceptance boundary; an example does not replace it.

## Shared Patterns

### Thin core adapter and explicit profile dispatch

**Source:** `src/nesturbator_adapter.c`, `src/synthetic.c`  
**Apply to:** Muhtari adapter, internal prototypes, dispatcher

- Use one opaque per-core state and one adapter file.
- Keep allocation ownership, source metadata, status mapping, input packet conversion, and scratch buffers in the adapter.
- Validate capacity, stride, masks, and checked extents before calling the core; preflight rejection must leave guest progress and caller outputs unchanged.
- Set persistent state and reset counters only after a successful core load.
- Fill profile and run-result metadata from the same per-profile constants.
- Report snapshots and other unavailable capabilities explicitly as unsupported.

### Exact source and installed artifact identity

**Source:** `cmake/NesturbatorProbe.cmake`, `tests/installed-consumer/CMakeLists.txt`, `tests/installed-consumer/relocate-consumer.sh`  
**Apply to:** Muhtari source acquisition, export/install path, relocated consumer

Check exact public origin, full commit, clean source, and no local source override before exposing the core target. At the downstream boundary, assert imported config/header/archive paths are under the relocated prefix and require the consumer to run after original checkout/build/staging paths are unavailable.

### Independent fixture and output oracle

**Source:** `tests/installed-consumer/nesturbator_save_fixture.h`, `tests/installed-consumer/nesturbator_save_oracle.h`, `cmake/ExpectNesturbatorOracleFailure.cmake`  
**Apply to:** Muhtari diagnostic and indexed/audio comparison

Fixture construction and expected A/V observations belong in separate files. Keep literal oracle values independent of fixture generation. Run the same normal comparator with one deliberate wrong expected output and require a nonzero ordinary mismatch plus an exact mismatch report.

### Canonical verification inventory

**Source:** `CMakeLists.txt:16-27,111-123`, `scripts/check.sh:208-289,419-435`  
**Apply to:** Muhtari consumer/negative-control tests

Register each required Muhtari consumer route and target in the same generated required-test/target lists, the expected inventories in `scripts/check.sh`, and required result markers. A missing route, unexpected skip, or missing marker must fail the canonical `./scripts/check.sh` path; do not create a parallel acceptance command that CI can omit.

## No Analog Found

| File/behavior | Role | Reason |
|---|---|---|
| Raw Muhtari `INDEX8` pass-through | video representation | The existing real adapter converts Nesturbator's native palette values to RGB24. No indexed-byte profile is implemented. Follow D-09 and pass raw color-number bytes unchanged. |
| Two-port input-observable, audio-producing Muhtari diagnostic | test fixture | Existing owned diagnostics cover Nesturbator save behavior, but none proves both Muhtari joystick ports through output changes while also producing non-silent audio. The first tracer must establish this with the pinned core. |

## Metadata

**Analog search scope:** `src/`, `cmake/`, `tests/`, `docs/`, `examples/`, `scripts/`  
**Tracked-source check:** all named analogs are returned by `git ls-files`; the untracked `docs/coordination/` file was not used.  
**Pattern extraction date:** 2026-11-02

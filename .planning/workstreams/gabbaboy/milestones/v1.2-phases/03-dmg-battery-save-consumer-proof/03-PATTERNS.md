# Phase 3: DMG Battery Save Consumer Proof — Pattern Map

**Mapped:** 2026-11-13  
**Files classified:** 14 likely touched files  
**Analogs found:** 13 / 14 (the new GabbaBoy restart orchestrator uses the Nesturbator CMake route as its analog)

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|---|---|---|---|---|
| `src/gabbaboy_adapter.c` | adapter / utility | request-response, core-to-host media transform | `src/nesturbator_adapter.c` | strong behavior match |
| `src/libfuturo_internal.h` | internal interface | request-response | existing Nesturbator/Muhtari media declarations | exact pattern |
| `src/synthetic.c` | public dispatcher | request-response | existing Nesturbator/Muhtari owner branches | exact pattern |
| `tests/installed-consumer/gabbaboy_fixture.h` | test fixture generator | transform | existing `lf_build_gabbaboy_fixture` | exact pattern |
| `tests/installed-consumer/gabbaboy_oracle.h` | independent test oracle | transform / assertions | current literal frame oracle | strong pattern; battery values are new |
| `tests/installed-consumer/gabbaboy_session.c` | public consumer test | request-response and file I/O | `tests/installed-consumer/nesturbator_session.c` | strong behavior match |
| `cmake/ExpectGabbaBoySaveRestart.cmake` (likely new, or equivalent CMake orchestration) | test orchestration | batch process and file I/O | `cmake/ExpectNesturbatorSaveRestart.cmake` | exact behavior match |
| `tests/installed-consumer/CMakeLists.txt` | installed test registration | test configuration | existing `gabbaboy_installed_*` entries | exact pattern |
| `tests/installed-consumer/relocate-gabbaboy.sh` | package/consumer test harness | staged file I/O and subprocesses | its existing relocation stages | exact pattern |
| `CMakeLists.txt` | top-level build/test configuration | test registration | existing `gabbaboy_source_*` and `gabbaboy_installed_consumer` entries | exact pattern |
| `scripts/check.sh` | canonical test manifest/report | batch validation | `EXPECTED_REQUIRED_TESTS` and route result rows | exact pattern |
| `cmake/ValidateRequiredResults.cmake` | evidence validator | report transformation / assertions | existing source and installed consumer evidence validators | strong pattern |
| `tests/fixtures/gabbaboy/README.md` | fixture provenance documentation | documentation | current generated ROM provenance table | exact pattern |
| `docs/gabbaboy-profile.md` | public profile guide | documentation | current DMG profile guide | exact pattern |

The primary DMG guide is `docs/gabbaboy-profile.md`; there is no separate DMG support record in the current tree. `docs/support/gabbaboy-cgb-v1.md` is the CGB boundary reference and should remain CGB-only; do not add DMG persistence claims there.

## Pattern Assignments

### `src/gabbaboy_adapter.c` (adapter, request-response / media transform)

**Analog:** `src/nesturbator_adapter.c`

**Per-load baseline and state** (`src/nesturbator_adapter.c:131-136, 438-449`): keep content-selected media bookkeeping in the adapter state and reset it only after the core accepts a successful load. The existing adapter captures `media_generation_base` after load. Mirror the idea for GabbaBoy's generation semantics; do not assume Nesturbator's exact counter behavior applies to the pinned GabbaBoy core.

**Copy pattern** (`src/nesturbator_adapter.c:1042-1077`): validate state, destination, and output record; require loaded content; obtain the loaded span; check capacity before writing; calculate the core generation; copy into caller storage; publish `lf_media_info` only after successful validation. The GabbaBoy span should come from its battery-size/copy APIs and remain a caller-owned copy.

```c
if (!state->loaded) return LF_INVALID_ARGUMENT;
status = get_save_span(state, &source, &extent_bytes);
if (status != LF_OK) return status;
if (capacity_bytes < extent_bytes) return LF_BUFFER_TOO_SMALL;
memcpy(destination, source, extent_bytes);
*out = (lf_media_info){ /* identity, extent, core generation */ };
```

**Import pattern** (`src/nesturbator_adapter.c:1080-1108`): validate non-null arguments, loaded state, and that no positive advance has started; reject wrong identity; query the loaded extent; reject a non-exact span; then mutate. For GabbaBoy, use `gbb_import_battery` after all wrapper checks and preserve its documented generation-on-change behavior rather than replacing it with a memcpy into private mapper state.

**Load ordering** (`src/gabbaboy_adapter.c:143-159, 327-370`): `info_is_selected_rom` is the single admission gate and `lf_gabbaboy_load` probes the candidate before `gbb_load_rom`. Extend the DMG predicate only for type `$03`, 32 KiB ROM, 8 KiB RAM, battery flag, and the existing DMG mode; keep CGB admission and the rejected-replacement invariant intact.

### `src/libfuturo_internal.h` and `src/synthetic.c` (internal interface and public dispatch)

**Analogs:** `src/libfuturo_internal.h:42-49, 95-101` and `src/synthetic.c:696-718, 732-754`

The internal header declares one adapter function per public media operation, with the core-specific state pointer and public buffer/identity arguments. The public dispatcher validates common arguments once, routes by `owner_kind`, and leaves synthetic behavior below the owner branches. Add matching GabbaBoy declarations and dispatch calls under the existing `LF_HAS_GABBABOY` guard. Do not change public structs, enums, or the public API revision.

```c
if (instance->owner_kind == LF_OWNER_NESTURBATOR) {
  return lf_nesturbator_copy_media(instance->nesturbator, destination,
                                   capacity_bytes, out);
}
/* GabbaBoy currently returns LF_UNSUPPORTED here. */
```

### Generated fixture and independent oracle

**Analogs:** `tests/installed-consumer/gabbaboy_fixture.h:68-92` and `tests/installed-consumer/gabbaboy_oracle.h:7-13`

The fixture builder checks the output span and program bounds, zero-initializes exactly 32 KiB, fills the header, computes the header checksum, and copies a hand-authored guest program. The new fixture should use the same header/checksum convention, selecting type `$03`, ROM code `$00`, RAM code `$02`, and a DMG header. Keep it separate from the current ROM-only builder so both profiles are still exercised.

The oracle lives in a separate header from the builder. Preserve that separation: define literal expected MBC1 progress/media values independently from fixture code and GabbaBoy's export call. Extend `tests/fixtures/gabbaboy/README.md` with the generated fixture's exact size/digest, source/license statement, and derivation. Generated `.gb` bytes remain untracked test output.

```c
destination[0x0147U] = 0x00U; /* current ROM-only type */
destination[0x0148U] = 0x00U; /* 32 KiB */
destination[0x0149U] = 0x00U; /* current no-RAM declaration */
/* update the new fixture's type/RAM fields, then recompute 0x014D */
```

### `tests/installed-consumer/gabbaboy_session.c` (public consumer, request-response and file I/O)

**Analog:** `tests/installed-consumer/nesturbator_session.c`

Use the Nesturbator test consumer's separation between public core calls and host-owned envelope helpers. The envelope header binds content, configuration, media identity, extent, and core generation; save/ack handling remains test-only. Its staging function writes to a unique same-directory temporary file and renames only after a full write. The injected failure writes a prefix to that temporary file and exits before rename; `run_save_failed_writer` then compares the previous acknowledgment, header, and complete payload.

Relevant excerpts: `nesturbator_session.c:23-45` (envelope/header types), `281-355` (explicit encoding/decoding), `429-500` (staging and pre-rename injection), `725-790` (writer media capture), `914-1010` (failure preservation), and `1013-1108` (fresh restorer/import-before-advance).

```c
failed_stage_result = commit_save_envelope(
    path, &attempted_header, advanced, 1, &host_acknowledgment);
if (failed_stage_result != SAVE_STAGE_INJECTED_PREFIX_FAILURE ||
    !save_acknowledgments_match(&host_acknowledgment,
                                &previous_acknowledgment) ||
    !read_save_envelope(path, &recovered_header, &recovered_payload) ||
    memcmp(recovered_payload, previous_payload, previous_extent) != 0) {
  goto cleanup;
}
```

Keep scratch storage and permissions confined to the test's temporary stage file. The live checkout/build must never be chmod'd. The MBC1 fixture needs its own small deterministic progress oracle; do not inherit Nesturbator's NES fixture, byte values, or generation contract.

### CMake process orchestration and installed consumer

**Analogs:** `cmake/ExpectNesturbatorSaveRestart.cmake:24-35, 71-103, 105-135`; `tests/installed-consumer/CMakeLists.txt:404-458`; `tests/installed-consumer/relocate-gabbaboy.sh:206-241, 283-314`

`ExpectNesturbatorSaveRestart.cmake` creates a unique scratch directory, emits and hashes the generated fixture, invokes writer and restorer processes separately, checks exit status plus exact success markers, injects the failed update, and starts a final fresh restorer. This is the closest orchestration pattern for the GabbaBoy host save journey. Preserve scratch cleanup on success and retained diagnostics on failure where relevant.

The installed consumer's CMake project registers each public consumer mode as its own `gabbaboy_installed_*` CTest. `relocate-gabbaboy.sh` builds against a moved package in an isolated downstream stage, records the resulting logs/JUnit/inventory, and checks required markers. Add the save/restart/refusal cases through this route as well as the source route. Update expected installed test counts/markers together when adding cases; do not loosen the route's artifact identity or isolation checks.

### Canonical test and evidence registration

**Analogs:** `CMakeLists.txt:806-820, 890-900`; `scripts/check.sh:244-290, 345-364`; `cmake/ValidateRequiredResults.cmake`

Top-level CMake registers each recurring source test with `add_required_consumer_test`, appends the relocated consumer to the required manifest, and sets an exact pass marker and timeout. `scripts/check.sh` independently lists the expected CTests and result-route rows, so add new required rows to both sources of truth. `cmake/ValidateRequiredResults.cmake` is the existing home for validating required consumer reports, source/install identity pairs, and negative controls; extend the smallest relevant validator path rather than creating a parallel result format.

`tests/installed-consumer/CMakeLists.txt` has an existing independent installed target and per-mode CTests. Use it to exercise the same generated MBC1 fixture at the installed public boundary. Keep CGB tests and CGB expected markers intact.

### Documentation

**Analogs:** `docs/gabbaboy-profile.md:1-30, 132-165`; `tests/fixtures/gabbaboy/README.md`

The public guide has a DMG-only profile table, explicit content-admission section, ownership and error behavior, then a limitations/evidence section. Update those sections to describe the one selected battery topology, exact 8,192-byte caller-owned span, identity/import ordering, orderly restart evidence, and exclusions. Keep the existing CGB boundary reference intact. The fixture README is the exact analog for authorship, digest, and independent oracle provenance.

## Shared Patterns

- **No mutation before validation:** validate load candidates and exact media identity/extent before modifying the live core. Keep rejection-safe outputs and active continuation in tests.
- **Caller-owned spans:** copy/import through public buffers; never retain a host media pointer or expose GabbaBoy's internal mapper memory.
- **Separate guest generation from host acknowledgment:** generation describes core media changes; the test host tracks commit acknowledgment independently.
- **Evidence is artifact-bound:** include fixture digest, pinned source identity, package/build identity, CTest log/JUnit/inventory, and exact expected markers in the existing route.
- **Stage isolation:** use scratch paths and the established relocated-consumer sandbox; no permission changes on the checkout or build directory.

## No Analog Found

There is no existing GabbaBoy battery fixture, battery-media oracle, or GabbaBoy save/restart consumer. Reuse Nesturbator's host/test orchestration only; the MBC1 game bytes, 8 KiB expected media, media identity, and progress literals must be newly authored and independently checked for this phase.

## Metadata

**Analog search scope:** `src/`, `tests/installed-consumer/`, `cmake/`, `CMakeLists.txt`, `scripts/`, and `docs/`.  
**Tracked-source gate:** All existing analog paths named above are tracked source files (`git ls-files` confirmed them); the dependency source under `build/gabbaboy/_deps` is reference-only and must not be a PLAN `files_modified` path.  
**Pattern extraction date:** 2026-11-13.

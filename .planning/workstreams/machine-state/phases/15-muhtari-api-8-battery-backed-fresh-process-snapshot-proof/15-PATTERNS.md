# Phase 15: Muhtari API 8 Battery-Backed Fresh-Process Snapshot Proof — Pattern Map

**Mapped:** 2026-11-08
**Classified entries:** 16 existing files or anticipated file groups
**Analog families:** 5; all named source paths were verified as git-tracked with `git ls-files`.

The phase notes define the proof behavior but leave the internal split of the API 8 consumer/supervisor open. Rows marked “new” are therefore roles to plan, not asserted filenames. Keep API 7 and the default-off install behavior intact. The new API selector and API 8 route have no existing version-selector analog; use the small, explicit 7/8 allowlist described below rather than copying an unrestricted cache string.

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|---|---|---|---|---|
| `CMakeLists.txt` | config | transform / build graph | `CMakeLists.txt` optional Muhtari target and install sections | exact |
| `cmake/MuhtariProbe.cmake` | config | request-response / dependency acquisition | `cmake/MuhtariProbe.cmake` pinned-source gate | exact, but only API 7 today |
| `cmake/libfuturoConfig.cmake.in`, `cmake/muhtariConfig.cmake.in` | config | request-response / package resolution | `cmake/libfuturoConfig.cmake.in` colocated archive validation | role-match |
| `include/libfuturo/libfuturo.h` | public interface | request-response | existing snapshot declarations and `src/nesturbator_adapter.c` implementation | role-match |
| `src/muhtari_adapter.c` | adapter | request-response / state transform | `src/nesturbator_adapter.c` snapshot implementation | role-match; different core semantics |
| `tests/installed-consumer/CMakeLists.txt` | test/config | request-response / package resolution | its existing installed-target and prefix checks | exact |
| `tests/installed-consumer/muhtari_fixture.h` or focused generated fixture variant | test/fixture | transform | existing generated A78 fixture | exact |
| `tests/installed-consumer/muhtari_save_oracle.h` | test/oracle | transform / comparison | full-span literal save oracle | exact |
| `tests/installed-consumer/muhtari_save.c`, `muhtari_session.c` | test/consumer | request-response / file I/O | existing public consumer and save transaction flows | exact |
| New API 8 A/B public consumer (exact path not fixed) | test/consumer | request-response / file I/O | `tests/installed-consumer/muhtari_session.c` | role-match |
| `tests/nesturbator_fresh_process_supervisor.sh` or a focused API 8 supervisor | test/supervisor | process lifecycle / file I/O | `tests/nesturbator_fresh_process_supervisor.sh` | exact |
| `tests/installed-consumer/relocate-consumer.sh` | test/supervisor | process lifecycle / package relocation | its moved-prefix and report flow | exact |
| `cmake/ValidateRequiredResults.cmake` | test/config | batch evidence validation | `fresh_process_report_proof()` and `evaluate_result()` | exact |
| New local API 8 check wrapper (research proposes `scripts/check-muhtari-api8.sh`) | script/config | batch | `scripts/check.sh` and the existing source/relocated routes | role-match |
| `docs/contract.md`, `docs/muhtari-profile.md`, fixture docs | documentation | transform | existing Muhtari profile and fixture docs | exact |
| `.github/workflows/native.yml` | config | batch | existing API 7 CI entry point | no phase change intended |

## Pattern Assignments

### Optional pinned dependency, API selection, and package identity

**Analogs:** `CMakeLists.txt`, `cmake/MuhtariProbe.cmake`, `cmake/libfuturoConfig.cmake.in`, `tests/installed-consumer/CMakeLists.txt`

`cmake/MuhtariProbe.cmake` currently has one immutable pin and rejects developer source overrides (lines 3–20):

```cmake
set(_muhtari_commit "d5fd241e3f4d701d73867cc2e465c56a6fe6793d")
set(_muhtari_repository "https://github.com/szTheory/muhtari.git")

if(DEFINED FETCHCONTENT_SOURCE_DIR_MUHTARI
   AND NOT FETCHCONTENT_SOURCE_DIR_MUHTARI STREQUAL "")
  message(FATAL_ERROR
    "FETCHCONTENT_SOURCE_DIR_MUHTARI is not allowed; use the pinned public source")
endif()

FetchContent_Declare(muhtari
  GIT_REPOSITORY "${_muhtari_repository}"
  GIT_TAG "${_muhtari_commit}"
  GIT_SHALLOW FALSE
```

The existing default-off feature gate and conditional source/link choice are in `CMakeLists.txt:12-20, 231-240`:

```cmake
option(LIBFUTURO_ENABLE_MUHTARI
  "Build and install the optional Muhtari profile" OFF)
...
if(LIBFUTURO_ENABLE_MUHTARI)
  target_sources(libfuturo PRIVATE src/muhtari_adapter.c)
  target_link_libraries(libfuturo PRIVATE muhtari::muhtari)
  target_compile_definitions(libfuturo PRIVATE
    LF_HAS_MUHTARI=1
    "LF_MUHTARI_SOURCE_REVISION=\"${_muhtari_verified_revision}\"")
```

For API 8, preserve this option as the outer opt-in and add a cache selector restricted to the two supported API revisions. Resolve each allowed value to its exact repository commit/version and API-specific adapter compile definition; keep API 7 as the existing/default selection. Reject all other values during configure. Use separate build trees and install prefixes for API 7 and API 8 while retaining the current logical target names. Extend installed package metadata so it reports API revision, Muhtari version, and exact source revision; target names alone do not identify a package.

The current package install pattern reads and validates the upstream version, writes an exact-version package file, and exports the same target name (`CMakeLists.txt:303-328`). The consumer’s colocated archive checks are in `cmake/libfuturoConfig.cmake.in:15-29, 67-99`; its prefix assertions are in `tests/installed-consumer/CMakeLists.txt:94-104, 123-149`. Keep package configs and imported archives resolved under the expected prefix, including after relocation, and assert the selected API metadata in the consumer.

### Adapter snapshot identity and refusal-before-native-restore

**Analogs:** `src/nesturbator_adapter.c`, `src/sha256.c`

`src/nesturbator_adapter.c:735-797` serializes an explicit envelope: fixed magic/version/header length, bounded extents, native format/ABI/behavior, build/profile/config/options identity, content digest, and continuation fields. It zero-fills the header before writing fixed-width values and identity strings. `src/nesturbator_adapter.c:809-834` queries the core’s native state size from the loaded instance, checks battery-route eligibility, and bounds the total snapshot size.

Restore does size and header checks before touching the native loader (`src/nesturbator_adapter.c:923-942, 957-1008`):

```c
status = get_snapshot_native_size(state, &expected_native_bytes,
                                  &expected_total_bytes);
if (status != LF_OK) {
  return status;
}
if (memcmp(source + LF_SNAPSHOT_MAGIC_OFFSET, k_snapshot_magic,
           sizeof(k_snapshot_magic)) != 0 ||
    snapshot_get_u32(source + LF_SNAPSHOT_VERSION_OFFSET) != 2U ||
    snapshot_get_u32(source + LF_SNAPSHOT_HEADER_SIZE_OFFSET) !=
        (uint32_t)LF_NESTURBATOR_SNAPSHOT_HEADER_BYTES) {
  return LF_INVALID_ARGUMENT;
}
...
if (/* extents, versions, identities, content and continuation mismatch */) {
  return LF_INVALID_ARGUMENT;
}
core_status = nesturbator_load_state(
    state->core, source + LF_NESTURBATOR_SNAPSHOT_HEADER_BYTES,
    encoded_native_bytes);
```

Implement the Muhtari envelope in its adapter seam and validate all route identity and exact extents before calling Muhtari’s native load. Reuse the *shape* of these checks, not Nesturbator’s fields or compatibility assumptions. In particular, the receiver’s generation/load epoch is local state, not cross-process identity. A checksum establishes corruption detection, not authentication. `src/sha256.c:105-135` is the project-owned bounded byte-hash helper; use it instead of adding a dependency.

### Generated fixture and independent full-span oracle

**Analogs:** `tests/installed-consumer/muhtari_fixture.h`, `muhtari_save_oracle.h`, `muhtari_save.c`

`muhtari_fixture.h:46-80` composes an A78 image from project-authored bytes, validates caller capacity, initializes the declared ROM, installs the program, and writes reset vectors. Extend that generator or add a focused HSC/SaveKey variant. Keep the experiment on public frame/input calls; verify the candidate SaveKey address/value/frame boundary before locking the expected result. Do not pull in upstream ROM bytes or qualify by inspecting private core state.

`muhtari_save_oracle.h:8-36` records fixture provenance and literal active-media offsets, fills the whole expected span, then compares every byte:

```c
#define LF_MUHTARI_SAVE_MEDIA_BYTES 34816U
#define LF_MUHTARI_SAVE_HSC_LOW_OFFSET 0x0100U
#define LF_MUHTARI_SAVE_EEPROM_LOW_OFFSET 0x6800U

static inline void lf_muhtari_save_oracle_fill(uint8_t *expected,
                                                uint8_t counter) {
  memset(expected, UINT8_C(0xFF), LF_MUHTARI_SAVE_MEDIA_BYTES);
  expected[LF_MUHTARI_SAVE_HSC_LOW_OFFSET] = counter;
  expected[LF_MUHTARI_SAVE_EEPROM_LOW_OFFSET] = counter;
}
```

Treat the existing constants as an implementation pattern, not as API 8 fixture truth: establish the new fixture’s exact 34,816-byte layout and literal outputs independently. Preserve fixture provenance/license/hash metadata for any vendored fixture input. Compare full-span media after success and refusal, alongside independent frame/video/audio expectations; do not reduce the oracle to a checksum or status code.

### Fresh-process supervisor and ordered A/B evidence

**Analogs:** `tests/nesturbator_fresh_process_supervisor.sh`, `scripts/process-tree-cleanup.sh`

The supervisor validates its mode and positive timeout, sources the process-tree cleanup helper, creates an isolated scratch tree, and traps exit/signals (`tests/nesturbator_fresh_process_supervisor.sh:1-75`). Its A/B flow checks A’s close/destroy/pass ordering and independently checks checkpoint size/hash before B starts (`:199-239, 290-303`). It requires exact refusal events and verifies battery, generation, selected save, and acknowledgment are preserved (`:348-388`).

Use this lifecycle for each independently identified source and installed route: Process A captures R2, performs the defined guest/host save sequence, closes and exits; fresh Process B reopens R3 before positive guest work, restores R2, and continues against literal outputs. Require bounded children, explicit exit status, checkpoint length/hash, unique ordered events, and the planned refusal preservation tuple. Separate outer-envelope failures from checksum-valid native semantic-invalid state. Save-key pending-write behavior is only claimable if the generated public fixture proves a stable frame boundary; otherwise use the stable completed-write checkpoint and label pending behavior unproven.

### Relocated package resolution and fail-closed proof results

**Analogs:** `cmake/libfuturoConfig.cmake.in`, `tests/installed-consumer/CMakeLists.txt`, `tests/installed-consumer/relocate-consumer.sh`, `cmake/ValidateRequiredResults.cmake`

The installed consumer confirms configs and imported archives resolve beneath its expected prefix (`tests/installed-consumer/CMakeLists.txt:94-104, 123-149`). The relocation script stages and moves the prefix, verifies the original staged path is gone, and records separate source/dependency identities (`tests/installed-consumer/relocate-consumer.sh:47-80, 372-378`). Follow the same pattern for API 8: use an API 8-specific prefix, move it, configure the downstream consumer with explicit package paths and no ambient fallback, and verify both package config and archive real paths plus API/version/commit metadata.

`cmake/ValidateRequiredResults.cmake:4-25` distinguishes advisory/unsupported evidence from a required pass and only accepts required proof when it was registered, enabled, executed, backed by proof, and has a report. Its fresh-process validator extracts source/dependency/build/artifact identity and rejects duplicate required keys (`:263-302`). Extend the existing route-specific validation for API 8 rather than treating a successful process exit or a report file’s existence as qualification. Reports should bind the actual source commit, core pin, selected API, package/build identity, fixture/checkpoint, consumer/supervisor artifacts, route, ordered events, and outcome; reject missing, duplicated, mismatched, or failed fields.

## Shared Patterns

- **Keep validation at the public boundary.** The API 8 consumer should use public `lf_*` operations, and separately validate the installed library through the relocated consumer route.
- **Use exact identities, not names.** Bind package resolution and reports to API revision, exact Muhtari source/version, LibFuturo build, core state format, selected profile/configuration, and loaded-content digest.
- **Keep failures non-mutating.** For every refusal, compare continuation, complete media span, B-local generation, selected host save bytes, and its acknowledgment to their pre-attempt values.
- **Keep the dependency tree flat.** Existing CMake/CTest, C17, public core APIs, generated fixtures, and in-tree SHA-256 cover this phase; no new dependency is indicated.
- **Verification stays local for this phase.** Add a separately invoked API 8 check wrapper if needed, but do not modify hosted CI; the existing API 7 canonical check remains its own route.

## No Analog Found

| File/decision | Role | Reason |
|---|---|---|
| `LIBFUTURO_MUHTARI_API_REVISION` selector | config | No existing cache selector chooses between two supported revisions of one optional dependency. Add an explicit 7/8 allowlist, mapping each value to its fixed pin and build identity. |
| API 8 Muhtari snapshot semantics | adapter | Nesturbator provides an envelope/preflight pattern, but native state format, SaveKey transaction boundary, restore generation semantics, and API support differ. Derive these from the pinned API 8 source and the phase’s public proof; do not transplant core-specific assumptions. |
| SaveKey pending-write frame boundary | test/fixture | Current local fixture/oracle covers a different cartridge profile. This boundary must be demonstrated using the new generated fixture and public calls; research marks it as a candidate, not an established pattern. |

## Metadata

**Analog search scope:** `CMakeLists.txt`, `cmake/`, `src/`, `include/libfuturo/`, `tests/installed-consumer/`, `tests/`, `scripts/`, `docs/`, `.github/workflows/`.
**Analog-source tracking:** every analog path named above was confirmed tracked by `git ls-files`.
**Pattern extraction date:** 2026-11-08.

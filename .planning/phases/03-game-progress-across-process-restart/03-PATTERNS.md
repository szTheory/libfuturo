# Phase 3: Game Progress Across Process Restart - Pattern Map

**Mapped:** 2026-11-01
**Files analyzed:** 14 planned/modified paths
**Analogs found:** 13 / 14 (the save-file transaction has no project analog)

All named code analogs below are tracked project files, confirmed with `git ls-files`. No build-tree dependency mirror is used as an analog.

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|---|---|---|---|---|
| `include/libfuturo/libfuturo.h` | model (public C contract) | request-response | same file's `lf_media_info` / `lf_copy_media` declarations | exact |
| `src/libfuturo_internal.h` | utility (internal interface) | request-response | current Nesturbator operation declarations | exact |
| `src/synthetic.c` | service / profile dispatcher | request-response | current `lf_load` and `lf_copy_media` dispatch | exact, but no successful synthetic load exists |
| `src/nesturbator_adapter.c` | adapter | request-response | `lf_nesturbator_load` and unsupported media stub | role-match; media mapping is new |
| `tests/synthetic_boundaries.c` | test | request-response | load-rejection and media-copy boundary cases | exact for rejection/canaries |
| `tests/nesturbator_save_fixture.h` (new) | utility / fixture generator | transform | `build_fixture` in `tests/nesturbator_session.c` | role-match; MMC1 generator must be newly authored |
| `tests/nesturbator_save_oracle.h` (new) | test oracle / model | transform | `tests/synthetic_oracle.h` | exact for independent literal expectations |
| `tests/nesturbator_save_session.c` (new) | test / reference consumer | file-I/O, request-response | `tests/nesturbator_session.c` | role-match for public API use; no save transaction analog |
| `cmake/ExpectNesturbatorSaveRestart.cmake` (new) | test driver | batch, file-I/O | `cmake/ExpectNesturbatorOracleFailure.cmake` | role-match; adds multi-process persistence flow |
| `CMakeLists.txt` | config / test registration | batch | `add_required_consumer_test` and real-session registration | exact |
| `scripts/check.sh` | config / required-check aggregator | batch | required test and result-marker checks | exact |
| `docs/synthetic-profile.md` | config / profile contract | transform | existing media and load contract sections | exact |
| `docs/nesturbator-profile.md` | config / profile contract | transform | existing media capability and fixture sections | exact |
| `docs/nesturbator-seams.md` | config / source-to-adapter record | transform | battery-memory seam and fixture provenance sections | exact |

The new fixture, literal oracle, real consumer and CMake driver names are suggested paths: CONTEXT/RESEARCH specify the responsibilities but do not lock new filenames. Keep host envelope parsing and staging in the consumer/test layer; add a helper only if the implementation gives it a clear independent boundary.

## Pattern Assignments

### Public API and internal dispatch

**Analog:** `include/libfuturo/libfuturo.h` lines 136-141, 180-187; `src/libfuturo_internal.h` lines 14-25.

The existing media record carries a caller-visible identity, exact extent and guest generation; the copy operation takes a caller buffer and capacity. Preserve `struct_size`, explicit status returns, bounded buffers and opaque core ownership when adding import. There is no import declaration to copy. Add the adapter dispatch declaration alongside the current internal load/advance/media declarations.

```c
typedef struct lf_media_info {
  size_t struct_size;
  const char *identity;
  size_t extent_bytes;
  uint64_t guest_generation;
} lf_media_info;

lf_status lf_copy_media(lf_instance *instance, uint8_t *destination,
                        size_t capacity_bytes, lf_media_info *out);
```

### Synthetic dispatch and profile state

**Analog:** `src/synthetic.c` lines 354-373, 398-419; state and allocation setup at 33-44 and 258-317.

The current synthetic `lf_load` validates the request, then returns `LF_UNSUPPORTED`; it has no loaded-state path. `lf_copy_media` demonstrates bounded copy and metadata assignment after capacity validation. If adding the scoped successful synthetic load path, follow existing instance-owned state/allocation and dispatch patterns, and keep it narrowly limited to the test content required for import timing.

```c
if (request == NULL || request->struct_size != sizeof(*request) ||
    request->content_data == NULL || request->content_size_bytes == 0U) {
  return LF_INVALID_ARGUMENT;
}
(void)request;
return LF_UNSUPPORTED;
```

The excerpt is the current behavior, not a pattern for the new success path. Research explicitly leaves open whether the profile should gain a minimal loaded test content. The current `tests/nesturbator_session.c` also asserts that a valid synthetic load is unsupported (lines 1915-1920, 1983-1995); update that assertion if the new scoped behavior changes it.

### Nesturbator adapter boundary

**Analog:** `src/nesturbator_adapter.c` lines 243-280 and 434-445; source imports at lines 1-5.

Use the adapter's load ordering: validate output record and request shape, check configuration and bounds, call the core, then update loaded-session metadata only after core success. The existing media function deliberately returns unsupported and contains no span mapping. Replace that behavior only after deriving the pinned core's current span, checking its pointer and exact size, and keeping the pointer local to the operation. On import, finish identity/extent/timing checks before the first write so every rejection leaves live bytes unchanged.

```c
if (request == NULL || request->struct_size != sizeof(*request) ||
    request->content_data == NULL || request->content_size_bytes == 0U) {
  return LF_INVALID_ARGUMENT;
}
if (request->content_size_bytes > LF_NESTURBATOR_MAX_CONTENT_BYTES) {
  return LF_LIMIT_EXCEEDED;
}
core_status = nesturbator_load_cartridge(state->core, request->content_data,
                                         request->content_size_bytes);
if (core_status != NESTURBATOR_OK) {
  return map_core_status(core_status);
}
state->loaded = 1;
```

The loaded-state and guest-advance timing guard belongs at this adapter boundary as well as in the synthetic implementation. Keep source generation session-local; host import must not report as a guest write.

### Synthetic boundary tests

**Analog:** `tests/synthetic_boundaries.c` lines 336-417 and 926-970.

Reuse the test's caller-owned subject/reference instances, sentinel-filled output, explicit status check, unchanged state check, and same-history follow-up. Current load tests prove only invalid/unsupported cases. Media-copy tests cover short, exact and over-capacity calls and assert that rejected destinations and extra bytes retain canaries.

```c
CHECK(lf_copy_media(instance, destination, 3U, &info) ==
          LF_BUFFER_TOO_SMALL,
      "three-byte media destination is rejected");
CHECK(destination[0] == 0xA5U && destination[6] == 0xA5U,
      "short media destination remains untouched");
```

For import cases, snapshot media and generation before rejection and verify both afterward. Cover a valid post-load/pre-positive-advance import separately from too-early, wrong identity, wrong extent and malformed requests. Do not infer that a rejected-load test is sufficient evidence of import timing.

### Generated fixture and independent oracle

**Generator analog:** `tests/nesturbator_session.c` lines 53-110 and 194-219.
**Literal oracle analog:** `tests/synthetic_oracle.h` lines 7-25.

The existing builder shows project conventions for bounded output, initializing a complete iNES image and inserting a small authored program. It is an NROM fixture, so use it only as a construction-style reference; author the MMC1 battery fixture and program independently. Keep expected persisted bytes and restart continuation as literals in the separate oracle file, not values calculated by the generator.

```c
static size_t build_fixture(uint8_t *destination, size_t capacity) {
  const size_t total_bytes = (size_t)FIXTURE_TOTAL_BYTES;
  if (destination == NULL || capacity < total_bytes) {
    return 0U;
  }
  memset(destination, 0, total_bytes);
  /* Populate the authored header/program and reset vectors. */
  return total_bytes;
}
```

The comment above is abbreviated guidance, not source to copy verbatim. Record generator inputs, fixture identity/digest, rights and notices in the focused fixture documentation. Never track generated ROM or save bytes.

### Public real consumer and process restart

**Consumer analog:** `tests/nesturbator_session.c` lines 1973-2024, 2083-2089 and 2194-2200.
**Process-driver analog:** `cmake/ExpectNesturbatorOracleFailure.cmake` lines 11-56.

The real consumer uses the public API, checks exact source/profile identity and explicit unsupported capability results, then generates content in memory and verifies successful load metadata before execution. Keep save checks at this same public boundary: exact media identity/extent, first and last bytes, copied-buffer stability, generation movement, import timing, and rejected-import unchanged state. The current successful `lf_load` is for generated NROM only; it does not prove battery media.

The CMake driver uses `execute_process`, captures exit status/stdout/stderr, bounds each invocation with a timeout, and checks exact success/mismatch markers. Adapt that serial process pattern for writer, injected pre-rename failure and fresh restorer processes, using a unique build-tree scratch directory and byte-for-byte checks of the prior envelope.

There is no project analog for safe save replacement. `emit_fixture` in `tests/nesturbator_session.c` lines 416-449 is a simple `fopen`/`fwrite`/`fclose` example only; it overwrites its destination and is not suitable as a commit implementation. The planned host path must stage a complete bounded envelope in a unique exclusive file beside the destination, clean it on pre-rename failure, and acknowledge only after successful same-directory rename. Keep post-rename and power-loss outcomes outside this phase's claim.

### Required test registration and result reporting

**CMake analog:** `CMakeLists.txt` lines 16-21, 90-113.
**Canonical check analog:** `scripts/check.sh` lines 171-187 and 228-269.

Register every save consumer/driver as a required test and ensure its executable is in the required-target manifest. Give each required CTest an explicit timeout. Update `EXPECTED_REQUIRED_TESTS` and add precise result-marker checks; the existing script verifies discovery, passing status, sanitizers and the markers after CTest.

```cmake
function(add_required_consumer_test test_name target_name)
  add_test(NAME "${test_name}" COMMAND "$<TARGET_FILE:${target_name}>" ${ARGN})
  set_tests_properties("${test_name}" PROPERTIES TIMEOUT 30)
  file(APPEND "${_required_tests}" "${test_name}\n")
  file(APPEND "${_required_targets}" "${target_name}\n")
endfunction()
```

## Shared Patterns

### Ownership and validation

**Sources:** `include/libfuturo/libfuturo.h:136-141,180-187`; `src/nesturbator_adapter.c:243-280`; `tests/synthetic_boundaries.c:926-968`.

Core media pointers stay private to one adapter call. The host owns stable copies and import input only needs to remain readable for the call. Check exact identity, exact per-load extent, input bound and session timing before copying any imported byte. Malformed or rejected calls must preserve both the live span and caller outputs where the current API's error contract requires it.

### Serialized per-instance calls — concurrency contract unresolved

**Sources:** `docs/synthetic-profile.md:22-28`; `docs/nesturbator-profile.md:110-112`; `src/synthetic.c:250-255`.

Existing libfuturo profiles report concurrent use unsupported and their docs direct callers to serialize calls on one instance. The save consumer should serialize `advance`, copy and import while capturing bytes plus generation. Research does not establish whether the pinned core's concurrency guarantee, if any, makes separate span and generation reads coherent; do not claim paired-read atomicity from the current code. Preserve this as an implementation/API decision for planning.

### Content identity and durable acknowledgment

**Sources:** `03-CONTEXT.md` D-02/D-03/D-06; `03-RESEARCH.md` Pattern 2; no existing host-storage code analog.

The host envelope binds media bytes to host-owned content/config identity. Capture a host-owned immutable byte snapshot and generation together at a serialized point; acknowledge that exact snapshot only after the rename commit point. Never equate source generation with a host revision, durable status or cross-process generation comparison.

## No Analog Found

| File or responsibility | Role | Data Flow | Reason |
|---|---|---|---|
| Save envelope validation and transactional staging inside `tests/nesturbator_save_session.c` (or a small test helper) | utility | file-I/O | No tracked project code stages a replacement, injects a partial write, renames a committed file, or verifies an old acknowledgment after failure. Treat the accepted Phase 3 contract as the source of truth; do not copy the non-atomic fixture emitter. |
| Dynamic meaning of `lf_profile.media_extent_bytes` | model / API contract | request-response | Current Nesturbator profile value is zero (`src/nesturbator_adapter.c:84-86`) and no current profile models a cartridge-dependent span. Research leaves open whether zero means unknown/dynamic, or the field is a maximum/fixed bound. Keep exact loaded extent in `lf_media_info`; settle profile-field semantics before implementation/docs. |
| Successful synthetic load/import path | service and test | request-response | `src/synthetic.c:354-373` returns unsupported for every valid synthetic load. This is an explicit open point; any new success path should remain minimal and test-only in scope. |

## Metadata

**Analog search scope:** public header, dispatch/adapter, synthetic and Nesturbator consumers, boundary/oracle tests, CMake/CTest driver, canonical script and focused profile/seam documentation.
**Files scanned:** 14 planned/modified paths plus supporting analogs.
**Pattern extraction date:** 2026-11-01.

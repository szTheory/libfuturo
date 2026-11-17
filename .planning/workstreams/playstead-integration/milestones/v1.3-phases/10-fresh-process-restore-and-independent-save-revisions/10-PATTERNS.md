# Phase 10: Fresh-Process Restore and Independent Save Revisions - Pattern Map

**Mapped:** 2026-11-16  
**Files analyzed:** 3 likely modified files  
**Analogs found:** 3 / 3

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|---|---|---|---|---|
| `tests/installed-consumer/gabbaboy_session.c` | test | file-I/O, request-response | Same file: `verify_snapshot_replay`, save writer/restorer helpers | exact |
| `cmake/ExpectGabbaBoySaveRestart.cmake` | utility | batch, subprocess request-response | Same file: source save restart supervisor | exact |
| `CMakeLists.txt` | config | batch | Same file: source consumer registration and required-test inventory | exact |

## Pattern Assignments

### `tests/installed-consumer/gabbaboy_session.c` (test, file-I/O and request-response)

**Analog:** Same public consumer. It includes the installed public header and generated fixture/oracle helpers (lines 9-17), with the Phase 9 DMG MBC1 route and media matcher at lines 49-51 and 112-121.

**Snapshot replay pattern** (lines 2565-2585): capture at frame 2, advance to the newer media state, restore through the public API, verify the full media oracle, then prove deterministic frame-3 continuation.

```c
if (snapshot == NULL || !battery_advance_frame(instance, 1U) ||
    !battery_advance_frame(instance, 2U) ||
    !snapshot_media_matches(instance, 0x01U, &generation_after_two) ||
    lf_capture_snapshot(instance, snapshot, snapshot_capacity) != LF_OK ||
    !battery_advance_frame(instance, 3U) ||
    !snapshot_media_matches(instance, 0x02U, &generation_after_three) ||
    lf_restore_snapshot(instance, snapshot, snapshot_capacity) != LF_OK ||
    !snapshot_media_matches(instance, 0x01U, &generation_after_restore) ||
    !battery_advance_frame(instance, 3U) ||
    !snapshot_media_matches(instance, 0x02U, NULL)) {
  /* fail the independent literal continuation check */
}
```

**Save envelope and acknowledgment pattern** (lines 57-75, 6723-6761, 6814-6836): envelope identity binds content, profile, configuration, media, guest generation, extent, and payload digest. The envelope does not serialize `host_revision`; that counter is local acknowledgment state.

**Commit ordering** (lines 6885-6906): stage and write, close, rename, reopen the selected path, compare exact bytes, decode/validate the envelope and payload, and publish acknowledgment last.

```c
if (!save_write_all(fd, expected, sizeof(expected))) goto cleanup;
close_status = close(fd);
fd = -1;
if (close_status != 0 || rename(stage_path, path) != 0) goto cleanup;
stage_exists = 0;
if (!save_read_file(path, actual, sizeof(actual), &actual_bytes) ||
    actual_bytes != sizeof(expected) ||
    memcmp(actual, expected, sizeof(expected)) != 0 ||
    !save_decode_envelope_for(route, actual, actual_bytes,
                              header->content_digest, &decoded_header,
                              &decoded_payload) ||
    !save_publish_acknowledgment(actual, actual_bytes, &decoded_header,
                                 acknowledgment)) {
  return SAVE_STAGE_FAILED;
}
return SAVE_STAGE_COMMITTED;
```

**Import ordering** (lines 6959-6986): validate the envelope before `lf_import_media`; acknowledgment publication is optional and only occurs when the caller supplies an acknowledgment pointer. For Phase 10, establish the validated selected R3 record before publishing/reconstructing its in-process acknowledgment, then compare that acknowledgment and exact selected-file bytes around snapshot restore.

**Role dispatch** (lines 7550-7575, 7633-7643): add narrowly named CLI roles through the existing `main` dispatch. Existing snapshot and save roles call the public `lf_*` API and return ordinary success/failure statuses.

### `cmake/ExpectGabbaBoySaveRestart.cmake` (utility, batch subprocess orchestration)

**Analog:** This script already invokes the public consumer as separate writer and restorer subprocesses, checks exit status and exact success markers, and runs ordinary-failure controls. Lines 138-152 show the restorer check; lines 154-176 show class-specific mismatch diagnostics and rejection of a wrong result.

```cmake
execute_process(
  COMMAND "${GABBABOY_SESSION_EXE}" "${save_restorer_command}" "${save_path}"
  RESULT_VARIABLE positive_restorer_result
  OUTPUT_VARIABLE positive_restorer_stdout
  ERROR_VARIABLE positive_restorer_stderr
  TIMEOUT 20
)
set(positive_restorer_output
  "${positive_restorer_stdout}\n${positive_restorer_stderr}")
string(FIND "${positive_restorer_output}" "${save_restorer_marker}"
  positive_restorer_marker)
if(NOT "${positive_restorer_result}" STREQUAL "0" OR
   positive_restorer_marker EQUAL -1)
  fail_save_test("fresh-process restorer failed: ${positive_restorer_output}")
endif()
```

Extend this supervisor for the combined producer/restorer journey, or keep the same structure in a dedicated script if that keeps the existing save modes simpler. The current MBC1 save markers do not report PIDs; the Phase 10 roles/supervisor need explicit producer and restorer PID evidence and a distinct-PID assertion. Keep unique scratch storage, per-process timeouts, exact markers, and ordinary exits. Wrong-oracle controls should require the expected mismatch diagnostic and ensure the normal success marker is absent, following `cmake/ExpectGabbaBoyOracleFailure.cmake` lines 41-62 and 119-138.

### `CMakeLists.txt` (config, batch test registration)

**Analog:** The source consumer target and Phase 9 snapshot/save tests are registered in the GABBA BOY source block (lines 817-829, 836-866, 909-919). The helper at lines 315-320 registers required tests, assigns a default timeout, and records both test and target in the required inventory.

```cmake
add_test(NAME gabbaboy_source_save_restart
  COMMAND "${CMAKE_COMMAND}"
    "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_source_consumer>"
    -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectGabbaBoySaveRestart.cmake")
file(APPEND "${_required_tests}" "gabbaboy_source_save_restart\n")
file(APPEND "${_required_targets}" "gabbaboy_source_consumer\n")
set_tests_properties(gabbaboy_source_save_restart PROPERTIES
  LABELS "gabbaboy-profile"
  PASS_REGULAR_EXPRESSION "gabbaboy_source_save_restart: ... result=pass"
  TIMEOUT 90)
```

Register the Phase 10 journey as a required source-consumer CTest with an explicit timeout, exact result marker, and the consumer target in the required-target list. Keep the existing Phase 9 snapshot and save regression cases intact.

## Shared Patterns

### Public API and snapshot identity

**Sources:** `tests/installed-consumer/gabbaboy_session.c` lines 2506-2595; `src/gabbaboy_adapter.c` lines 1323-1355, 1423-1449, 1474-1491. The consumer calls `lf_get_snapshot_size`, `lf_capture_snapshot`, and `lf_restore_snapshot`; the adapter validates build, core release/source, profile, configuration, options, content digest, sizes, and checksum before loading native state. Keep the snapshot opaque and on the exact Phase 9 identity. Its checksum detects corruption but does not authenticate provenance.

### Host save ownership and revision evidence

**Source:** `tests/installed-consumer/gabbaboy_session.c`. The supervisor owns filesystem staging; the consumer helper owns envelope validation and acknowledgment publication. R2/R3 should be distinguished with full-span literal media oracles plus exact envelope bytes/digests, not `guest_generation` alone. Reconstruct the fresh process's acknowledgment from validated R3; do not claim its process-local `host_revision` persists across restart. Snapshot restore must not commit or acknowledge a save. Keep R3 selected after restore and after an injected pre-rename failure; acknowledge R2 only after an explicit successful commit is reopened and verified.

## No Analog Found

No new source API, snapshot format, relocation/install consumer, or durable monotonic host revision ledger is in scope. The closest process and save behavior already exists in the source consumer and supervisor above; Phase 11 owns relocated installed-consumer qualification.

## Metadata

**Analog search scope:** `tests/installed-consumer/`, `cmake/`, `src/gabbaboy_adapter.c`, and root `CMakeLists.txt`.  
**Tracked-source check:** Every cited existing analog was verified with `git ls-files`; no ignored mirror paths are used.  
**Pattern extraction date:** 2026-11-16

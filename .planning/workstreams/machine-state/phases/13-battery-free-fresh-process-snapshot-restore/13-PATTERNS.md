# Phase 13: Battery-Free Fresh-Process Snapshot Restore - Pattern Map

**Mapped:** 2026-11-05  
**Files analyzed:** 13 likely file paths (helper filenames and supervisor location remain for the plan to choose)  
**Analog coverage:** closest analogs mapped for all 13; the helper and supervisor have partial matches only

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| `src/nesturbator_adapter.c` | adapter | request-response | `src/nesturbator_adapter.c` load/restore paths | exact existing seam; its identity fields must expand |
| `src/libfuturo_internal.h` | utility/interface | request-response | same header's adapter and test-only declarations | role-match |
| New private SHA-256 helper (`src/sha256.c` + private header are candidate names) | utility | transform | `tests/installed-consumer/nesturbator_save_fixture.h` | partial; test-fixture-only helper, provenance needs confirmation |
| `CMakeLists.txt` | config | batch | existing `LF_BUILD_ID`, target, required CTest setup in this file | exact local convention; build identity must change |
| `tests/nesturbator_session.c` | test | request-response, transform | current snapshot replay/refusal cases and SHA fixture checks in this file | exact for consumer assertions; partial for independent SHA vectors |
| `tests/installed-consumer/nesturbator_session.c` | test | request-response | installed snapshot consumer in this file | exact |
| New shared Process A/B supervisor (path TBD; likely under `tests/` or `scripts/`) | utility | event-driven, file-I/O | `tests/installed-consumer/relocate-bounded-stage.sh`; `cmake/ExpectNesturbatorSaveRestart.cmake` | partial; neither currently implements the shared snapshot A/B contract |
| `tests/installed-consumer/relocate-consumer.sh` | test/harness | batch, file-I/O | existing relocated snapshot route in this file | role-match |
| `cmake/ValidateRequiredResults.cmake` | utility | transform | existing snapshot and battery-consumer proof branches | exact |
| `scripts/check.sh` | test/harness | batch | required-test inventory and expected markers | exact |
| `docs/contract.md` | documentation | request-response (contract) | LC-SNAPSHOT-03–05 | exact style; same-process wording must be revised for the accepted restart route |
| `docs/nesturbator-profile.md` | documentation | request-response (profile) | Machine snapshot capture and restore section | exact style; align exact identity and qualification boundary |

The two path-TBD entries reflect decisions explicitly left to planning: helper boundaries and supervisor naming/location. The phase should remain on the exact Nesturbator v0.1.12 / source commit `2338608ab184f040620a30d17756f5e06a42d4e3`, `nesturbator-ntsc-v1`, `nesturbator-default`, generated battery-free content, and local macOS arm64, through both source and relocated installed public consumers.

## Pattern Assignments

### `src/nesturbator_adapter.c` and `src/libfuturo_internal.h` (adapter/private interface, request-response)

**Analog:** `src/nesturbator_adapter.c` and `src/libfuturo_internal.h`

The adapter owns its state in a private struct; the internal header exposes adapter entry points and hides test-only seams behind `LF_NESTURBATOR_TESTING` (`src/nesturbator_adapter.c:80-101`, `src/libfuturo_internal.h:14-53`). Add retained content digest state to the adapter. Keep digest implementation details private unless another translation unit genuinely needs the interface.

**Load commit pattern** (`src/nesturbator_adapter.c:378-396`):

```c
core_status = nesturbator_load_cartridge(state->core, request->content_data,
                                          request->content_size_bytes);
if (core_status != NESTURBATOR_OK) {
  return map_core_status(core_status);
}
state->successful_load_epoch += 1U;
state->qualified_battery_snapshot_route =
    qualified_battery_snapshot_route;
state->loaded = 1;
state->positive_advance_started = 0;
state->halted = 0;
state->content_size_bytes = request->content_size_bytes;
```

Compute a candidate SHA-256 over the exact bounded request span before or alongside native load, but publish that digest only after `nesturbator_load_cartridge` succeeds. Do not retain the caller's content pointer. Preserve the old digest and loaded identity if replacement load fails.

**Checked extent pattern** (`src/nesturbator_adapter.c:606-629`):

```c
static int snapshot_size_to_u64(size_t value, uint64_t *out) {
  if (out == NULL) {
    return 0;
  }
#if SIZE_MAX > UINT64_MAX
  if (value > (size_t)UINT64_MAX) {
    return 0;
  }
#endif
  *out = (uint64_t)value;
  return 1;
}
```

Use checked conversions and bounded subtraction-based extent checks for the enlarged envelope. The current outer extent checks reject short, oversized, overflowing, or mismatched payload lengths before native entry (`src/nesturbator_adapter.c:857-921`).

**Restore preflight and commit pattern** (`src/nesturbator_adapter.c:893-939`):

```c
if (encoded_total_bytes != extent_bytes ||
    encoded_total_bytes != expected_total_bytes ||
    encoded_native_bytes != expected_native_bytes ||
    encoded_native_bytes != extent_bytes -
                                (size_t)LF_NESTURBATOR_SNAPSHOT_HEADER_BYTES ||
    snapshot_get_u32(source + LF_SNAPSHOT_STATE_FORMAT_OFFSET) !=
        NESTURBATOR_STATE_FORMAT_VERSION ||
    !snapshot_identity_matches(source + LF_SNAPSHOT_BUILD_ID_OFFSET,
                               LF_NESTURBATOR_SNAPSHOT_BUILD_ID_BYTES,
                               k_build_id) ||
    snapshot_get_u64(source + LF_SNAPSHOT_LOAD_EPOCH_OFFSET) !=
        state->successful_load_epoch) {
  return LF_INVALID_ARGUMENT;
}
core_status = nesturbator_load_state(
    state->core, source + LF_NESTURBATOR_SNAPSHOT_HEADER_BYTES,
    encoded_native_bytes);
if (core_status != NESTURBATOR_OK) {
  return map_core_status(core_status);
}
state->cumulative_frames = cumulative_frames;
state->cumulative_ticks = cumulative_ticks;
state->pending_buttons = pending_buttons;
```

Reuse the ordering: validate the whole outer envelope, identity, and bounds first; call the pinned native loader; commit adapter continuation only after native success. Add envelope version, deterministic LibFuturo build fingerprint, exact loaded-content digest, core/state-format, profile, and effective configuration/options to preflight. Keep the per-instance successful-load epoch only as a same-instance stale-snapshot guard; it is not cross-process identity and must not replace the stable identity fields. The existing test-only native-attempt counter is useful for proving that outer mismatches stop before the core, but keep it private to source tests.

### New private SHA-256 helper and known-answer coverage (utility/test, transform)

**Closest analog:** `tests/installed-consumer/nesturbator_save_fixture.h`

The only SHA-256 C implementation found is fixture-scoped and inline. Its API checks the output pointer, nullable input/zero extent case, and bit-count overflow before processing (`tests/installed-consumer/nesturbator_save_fixture.h:186-217`):

```c
static inline int lf_nesturbator_save_fixture_sha256(const uint8_t *data,
                                                     size_t extent_bytes,
                                                     uint8_t digest[32]) {
  lf_nesturbator_fixture_sha256_context context = {
      .state = {UINT32_C(0x6A09E667), UINT32_C(0xBB67AE85),
                UINT32_C(0x3C6EF372), UINT32_C(0xA54FF53A),
                UINT32_C(0x510E527F), UINT32_C(0x9B05688C),
                UINT32_C(0x1F83D9AB), UINT32_C(0x5BE0CD19)},
      .bit_count = 0U,
      .block = {0U},
      .block_bytes = 0U,
  };
  if (digest == NULL || (extent_bytes != 0U && data == NULL) ||
      (uint64_t)extent_bytes > UINT64_MAX / UINT64_C(8)) {
    return 0;
  }
  context.bit_count = (uint64_t)extent_bytes * UINT64_C(8);
```

This is useful as an implementation-shape reference only. It is a test fixture helper, not a shared production crypto API; its header has no source/license attribution, so establish provenance and license before extracting or copying it. The generated-fixture digest checks are not an independent SHA known-answer test. Add standard known-answer vectors (the discussion names NIST CAVP vectors) to source-side test coverage, or a focused CTest target if isolation is useful, and record the chosen implementation's provenance/license. Keep SHA-256 framed as an unkeyed identity/integrity check, never authentication.

No external C SHA-256 implementation was found in tracked `src/` or `tests/` production code. `cmake -E sha256sum` and `/usr/bin/shasum` are suitable patterns for qualification artifact evidence only; they cannot supply the runtime envelope digest.

### `tests/nesturbator_session.c` and `tests/installed-consumer/nesturbator_session.c` (public consumer tests, request-response)

**Analogs:** `tests/nesturbator_session.c`; `tests/installed-consumer/nesturbator_session.c`

Source refusal coverage restores identical baselines to subject/control, invokes the candidate on the subject, verifies status and whether native restore was reached, then advances both against literal expectations (`tests/nesturbator_session.c:3712-3748`):

```c
if (lf_restore_snapshot(subject, baseline, snapshot_bytes) != LF_OK ||
    lf_restore_snapshot(control, baseline, snapshot_bytes) != LF_OK ||
    lf_test_get_nesturbator_restore_attempts(subject, &attempts_before) !=
        LF_OK) {
  goto cleanup;
}
status = lf_restore_snapshot(subject, candidate, extent_bytes);
if (status != expected_status ||
    lf_test_get_nesturbator_restore_attempts(subject, &attempts_after) !=
        LF_OK ||
    attempts_after != attempts_before + (reaches_native ? 1U : 0U)) {
  goto cleanup;
}
if (!snapshot_advance_one(subject, UINT32_C(0x00000100), k_port1_rgb,
                          &subject_result) ||
    !snapshot_advance_one(control, UINT32_C(0x00000100), k_port1_rgb,
                          &control_result) ||
    !snapshot_run_results_match(&subject_result, &control_result) ||
    subject_result.cumulative_units != UINT64_C(3) ||
    subject_result.cumulative_core_ticks != UINT64_C(2144304)) {
  goto cleanup;
}
```

Extend this structure to separately test wrong build/profile/configuration/options and a different same-length generated content value, asserting each mismatch is rejected before native entry and preserves the receiver's literal continuation. Also keep truncation distinct from a full-length envelope with a corrupted native payload. For native corruption, rely on the documented validate-before-apply behavior of the exact pinned core and prove the receiver unchanged after refusal. Preserve the literal frame/tick/video/audio oracle; do not replace it with capture/restore round-trip equality alone.

The installed consumer exercises the public API and performs its own cleanup/report marker. Its existing refusal path independently reports the five rejection cases after cleanup (`tests/installed-consumer/nesturbator_session.c:2247-2312`):

```c
if (!snapshot_refusal_preserves(subject, control, snapshot, snapshot_bytes,
                                snapshot, snapshot_bytes - 1U,
                                LF_INVALID_ARGUMENT)) {
  goto cleanup;
}
/* ...full-size corrupt native payload and foreign-content refusals... */
if (lf_destroy(&foreign) != LF_OK || lf_destroy(&control) != LF_OK ||
    lf_destroy(&subject) != LF_OK) {
  result = 0;
}
if (result != 0) {
  (void)printf("nesturbator_snapshot_installed_consumer: source=%s "
               "profile=nesturbator-ntsc-v1 configuration=nesturbator-default "
               "fixture=generated-battery-free-nrom-v1 replay=frame3,ticks2144304,av-literal "
               "refusals=5,continuation-preserved result=pass\n",
               NESTURBATOR_REVISION);
}
```

The current installed consumer is a same-process proof. Add Process A/B modes there rather than treating this same-process path as the restart acceptance. Both A and B must use the installed public `lf_*` API; the installed route must work after the package has moved and original checkout/build/staging paths are unavailable.

### CTest and build wiring (`CMakeLists.txt`, `scripts/check.sh`)

**Analog:** `CMakeLists.txt` existing target definitions, required CTest declarations, and timeout/inventory checks; `scripts/check.sh` existing `EXPECTED_REQUIRED_TESTS` and exact marker list.

The current build identity is a 12-character commit plus a generic `-dirty` suffix (`CMakeLists.txt:35-58`):

```cmake
execute_process(
  COMMAND "${GIT_EXECUTABLE}" rev-parse --short=12 HEAD
  WORKING_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}"
  RESULT_VARIABLE _git_result
  OUTPUT_VARIABLE _git_revision
  OUTPUT_STRIP_TRAILING_WHITESPACE
)
execute_process(
  COMMAND "${GIT_EXECUTABLE}" status --porcelain
  WORKING_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}"
  RESULT_VARIABLE _git_status_result
  OUTPUT_VARIABLE _git_status
  OUTPUT_STRIP_TRAILING_WHITESPACE
  ERROR_QUIET
)
if(_git_status_result EQUAL 0 AND NOT _git_status STREQUAL "")
  string(APPEND LIBFUTURO_BUILD_ID "-dirty")
endif()
```

Do not keep that as the runtime exact-build identity: distinct dirty trees can share it. Replace/strengthen its inputs with a deterministic build fingerprint, embed it in both library targets through the existing private compile definitions (`CMakeLists.txt:79-93`), and separately hash the actual archive and consumer artifacts in qualification evidence.

Follow the existing required test registration: a test uses the canonical helper, emits an exact marker, and carries an explicit timeout (`CMakeLists.txt:364-400`). Add the shared supervisor once and invoke it for source and relocated installed routes; register source coverage in CTest and extend `scripts/check.sh:227-270,458-489` so the required inventory and markers cannot silently omit it.

### Shared Process A/B supervisor and relocated consumer harness (shell/file-I/O)

**Analogs:** `tests/installed-consumer/relocate-bounded-stage.sh`; `cmake/ExpectNesturbatorSaveRestart.cmake`; `tests/installed-consumer/relocate-consumer.sh`

The relocation runner supplies process-group start, timeout/cancel handling, wait/status capture, and failure propagation (`tests/installed-consumer/relocate-bounded-stage.sh:73-97,114-155`):

```sh
lf_process_tree_start "$@" > "$SCRATCH/$label.log" 2>&1
command_pid=$LF_PROCESS_TREE_ROOT
started_at=$(date +%s)
while kill -0 "$command_pid" 2>/dev/null; do
  [ "$LF_PROCESS_TREE_CANCEL_SIGNAL" = none ] || break
  now=$(date +%s)
  if [ $((now - started_at)) -ge "$timeout_seconds" ]; then
    timed_out=1
    lf_process_tree_terminate "$command_pid" || cleanup_failed=1
    break
  fi
  /bin/sleep 1 || true
done
if wait "$command_pid"; then
  command_status=0
else
  command_status=$?
fi
```

The existing restart CMake driver creates run-scoped scratch storage and requires the writer result/marker before launching its fresh restorer, with per-child timeouts (`cmake/ExpectNesturbatorSaveRestart.cmake:11-35,71-103`). Use that sequencing and cleanup discipline, but implement the accepted snapshot A/B lifecycle once in a shared shell supervisor. A must write and successfully close the checkpoint, destroy its instance, and exit; do not launch B until A's successful status and close evidence are established. B must reopen exact bytes and restore to a newly created instance. Treat nonzero, timeout, cancellation, absent close evidence, or reordered events as failure and do not continue to B after failed A.

The relocated package harness already checks an exact installed test inventory and records hashes of the moved library, core, and consumer executable (`tests/installed-consumer/relocate-consumer.sh:1127-1149,1193-1235`). Reuse its isolation discipline and relative report paths, while ensuring the shared supervisor and inputs are available after relocation and never rely on checkout/build/staging paths.

### `cmake/ValidateRequiredResults.cmake` and required report evidence (utility, transform)

**Analog:** `cmake/ValidateRequiredResults.cmake:116-217`

The existing snapshot branch reads individual report fields, exact markers, route and artifact hashes, validates hash shape/length, and accepts only when the identities agree (`cmake/ValidateRequiredResults.cmake:127-199`):

```cmake
consumer_report_value("${report}" "snapshot-source-commit" _snapshot_source_commit)
consumer_report_value("${report}" "snapshot-profile" _profile)
consumer_report_value("${report}" "snapshot-effective-configuration" _configuration)
consumer_report_value("${report}" "snapshot-child-exit" _child_exit)
consumer_report_value("${report}" "snapshot-relocated-libfuturo-archive-sha256" _libfuturo_hash)
consumer_report_value("${report}" "snapshot-relocated-core-archive-sha256" _core_hash)
consumer_report_value("${report}" "snapshot-consumer-executable-sha256" _executable_hash)
...
AND _snapshot_source_commit STREQUAL _source_commit
AND _consumer_marker STREQUAL _snapshot_marker_expected
AND _snapshot_stage
AND _libfuturo_hash STREQUAL "sha256:${_installed_libfuturo_hash}"
AND _core_hash STREQUAL "sha256:${_installed_core_hash}"
AND _executable_hash STREQUAL _reported_executable_hash)
```

Extend this fail-closed proof instead of creating a parallel success-marker shortcut. Require the process event order/statuses, successful close marker, exact checkpoint byte count/digest, stable identity fields, target, and source/installed artifact hashes. Add missing, reordered, wrong-identity, bad-hash, wrong-oracle, nonzero, timeout, and cancelled evidence controls as scoped by the phase; keep parser fields consistent with the supervisor report and canonical check inventory.

### Documentation (`docs/contract.md`, `docs/nesturbator-profile.md`)

Use the current concise profile/contract structure around `docs/contract.md:177-220` and `docs/nesturbator-profile.md:154-213`: name identity fields, bounds, preflight order, restore/refusal postconditions, caller-owned bytes, and host-owned storage. Revise the existing same-process/same-live-instance limitation only for the accepted exact-build battery-free route. State that the epoch remains same-instance stale-state protection; state the selected pin/configuration/target and orderly close/stop/start limits; keep unkeyed SHA-256, native CRC, trusted in-process core, and no crash/power-loss durability claim explicit. Do not imply a portable shared snapshot format.

## Shared Patterns

### Identity preflight and commit-after-success

**Sources:** `src/nesturbator_adapter.c:378-396,893-939`; exact pinned native-loader behavior as recorded in `13-CONTEXT.md` D-05.

Candidate identity is local until a successful native load; restore rejects outer mismatches before native entry, then publishes continuation only after native acceptance. For cross-process acceptance, require the deterministic LibFuturo fingerprint plus exact content digest, core/state format, profile, and effective options. Retain the epoch only for same-instance stale-state rejection. SHA-256 and the core CRC detect identity/integrity mismatch; neither authenticates the checkpoint.

### Refusal preservation and independent continuation

**Sources:** `tests/nesturbator_session.c:3696-3760`; `docs/contract.md:195-207`.

After every refusal, advance the receiver once and compare independent literal frame/tick/video/audio expectations. Source tests may use the private restore-attempt counter to prove preflight ordering; installed tests must prove behavior through the public API. Test truncation and corrupted native payload separately.

### Process and artifact evidence

**Sources:** `tests/installed-consumer/relocate-bounded-stage.sh:50-155`; `tests/installed-consumer/relocate-consumer.sh:1127-1235`; `cmake/ValidateRequiredResults.cmake:127-199`.

Record ordered A/B events, PIDs/statuses, A close success, exact checkpoint byte identity, route/target and all required artifact hashes. Require complete evidence at the validator; missing or reordered evidence is a failure. The relocated route must continue to pass with original checkout, build, and staging paths unavailable.

## No Exact Analog Found

| File/Capability | Role | Data Flow | Closest Existing Pieces | Gap |
|-----------------|------|-----------|-------------------------|-----|
| New shared Process A/B snapshot supervisor (path TBD) | utility | event-driven, file-I/O | `cmake/ExpectNesturbatorSaveRestart.cmake` ordered writer/restorer plus `tests/installed-consumer/relocate-bounded-stage.sh` bounded process groups | No existing shared snapshot script enforces successful close/exit before B, exact reopen bytes, and one lifecycle used by source and relocated consumers. |
| Runtime SHA-256 helper | utility | transform | `tests/installed-consumer/nesturbator_save_fixture.h:92-241` | Existing helper is fixture-test-only and provenance/license is unresolved; establish provenance or implement a small owned helper with independent standard vectors. |

## Metadata

**Analog search scope:** tracked `src/`, `tests/`, `cmake/`, `scripts/`, `CMakeLists.txt`, and contract/profile documentation.  
**Files scanned:** 13 tracked analog files plus the phase CONTEXT/RESEARCH and project instructions.  
**Pattern extraction date:** 2026-11-05  
**Scope note:** all named source analogs were checked with `git ls-files`; no build or test command was run.

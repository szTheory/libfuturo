# Phase 14: Battery-Backed Fresh-Process Restore and Save Recovery - Pattern Map

**Mapped:** 2026-11-07
**Files analyzed:** 15 existing files expected to change
**Analogs found:** 15 / 15 (five primary executable analogs; remaining matches are same-file contract or harness patterns)

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| `src/nesturbator_adapter.c` | adapter | request-response, transform | `src/nesturbator_adapter.c` | exact |
| `include/libfuturo/libfuturo.h` | public contract | request-response | existing snapshot/media contract sections in this header | exact |
| `tests/nesturbator_session.c` | test consumer | file-I/O, request-response | `tests/nesturbator_session.c` | exact |
| `tests/installed-consumer/nesturbator_session.c` | installed test consumer | file-I/O, request-response | `tests/installed-consumer/nesturbator_session.c` | exact |
| `tests/nesturbator_fresh_process_supervisor.sh` | test supervisor | event-driven, file-I/O | `tests/nesturbator_fresh_process_supervisor.sh` | exact |
| `cmake/ExpectNesturbatorFreshProcessSnapshot.cmake` | test/report harness | batch, transform | same CMake route wrapper | exact |
| `cmake/ExpectNesturbatorSaveRestart.cmake` | test/report harness | batch, file-I/O | same save-restart CMake wrapper | exact |
| `cmake/ValidateRequiredResults.cmake` | validation utility | batch, transform | `cmake/ValidateRequiredResults.cmake` | exact |
| `CMakeLists.txt` | test registry/config | batch | current required CTest inventory | exact |
| `scripts/check.sh` | test runner | batch, event-driven | `scripts/check.sh` | exact |
| `tests/installed-consumer/relocate-consumer.sh` | package-boundary test | file-I/O, event-driven | same relocation script | exact |
| `tests/installed-consumer/CMakeLists.txt` | installed test config | batch | same installed-consumer CMake project | exact |
| `docs/contract.md` | API contract | request-response | existing media ownership, save, and snapshot sections | exact |
| `docs/nesturbator-profile.md` | profile contract | request-response | existing profile behavior and qualification-limit sections | exact |
| `docs/nesturbator-save-fixture.md` | fixture contract | transform | existing generated fixture and literal oracle sections | exact |

The adapter is an evidence-driven seam: the current implementation already permits the complete generated MMC1 fixture at the approved core pin. Start by composing the public consumer and harness patterns; change eligibility or restore logic only if the Phase 14 proof exposes a concrete gap.

## Pattern Assignments

### `src/nesturbator_adapter.c` (adapter, request-response / transform)

**Analog:** `src/nesturbator_adapter.c` (tracked source)

The existing battery exception is deliberately exact: it checks the approved build, total content size, every header byte, program bytes, vectors, and CHR bytes. Do not broaden it to mapper or save-RAM extent alone.

**Exact fixture gate** (lines 254-291):

```c
  if (content == NULL ||
      strcmp(k_build_id, k_qualified_battery_snapshot_build_id) != 0 ||
      content_bytes != (size_t)LF_QUALIFIED_BATTERY_FIXTURE_TOTAL_BYTES ||
      memcmp(content, k_qualified_battery_fixture_header,
             sizeof(k_qualified_battery_fixture_header)) != 0) {
    return 0;
  }
  for (offset = prg_offset;
       offset < prg_offset + (size_t)LF_QUALIFIED_BATTERY_FIXTURE_PRG_BYTES;
       ++offset) {
    /* Build the expected PRG byte from the literal program, fill, and vectors. */
    if (content[offset] != expected) {
      return 0;
    }
  }
```

**Battery snapshot eligibility** (lines 799-835):

```c
  status = get_save_span(state, &save_data, &save_bytes);
  if (status == LF_OK) {
    if (save_data == NULL || save_bytes == 0U) {
      return LF_INVALID_ARGUMENT;
    }
    if (!state->qualified_battery_snapshot_route) {
      return LF_UNSUPPORTED;
    }
  } else if (status != LF_UNSUPPORTED) {
    return status;
  }
```

The restore path preflights envelope sizes, state format, core and LibFuturo build IDs, profile, configuration, options, and content digest before calling the native loader. It compares the load epoch only when the snapshot instance ID matches the receiving instance; a fresh process uses the stable identity fields instead (lines 905-1019).

### `tests/nesturbator_session.c` (source consumer, file-I/O / request-response)

**Analog:** `tests/nesturbator_session.c` (tracked source)

The file already contains both halves needed for the source route: an orderly A/B snapshot consumer (currently battery-free) and the same-instance battery-save recovery workflow. Compose them without comparing A's and B's generation values.

**A capture and orderly close** (lines 3027-3058):

```c
      !load_snapshot_process_content(instance, k_fixture, fixture_bytes) ||
      /* Process A deliberately captures after a second successful load. The
         receiving process loads once, proving the epoch is instance-local. */
      !load_snapshot_process_content(instance, k_fixture, fixture_bytes) ||
      !run_color_case(instance, UINT32_C(0x00000100), k_port1_rgb, &frames,
                      &ticks, &audio_samples) ||
      lf_get_snapshot_size(instance, &snapshot_bytes) != LF_OK ||
      snapshot_bytes <= 388U) {
    goto cleanup;
  }
  snapshot = (uint8_t *)malloc(snapshot_bytes);
  if (snapshot == NULL ||
      lf_capture_snapshot(instance, snapshot, snapshot_bytes) != LF_OK ||
      !snapshot_digest_hex(snapshot, snapshot_bytes, digest)) {
    goto cleanup;
  }
  file = fopen(path, "wb");
  /* write the full snapshot, then fclose before reporting checkpoint-close */
```

The matching B path reopens a bounded checkpoint, loads matching content, restores through `lf_restore_snapshot`, and verifies a literal continuation. Keep battery import before positive B work and run refusal preservation with R3 selected (lines 3129-3204 for the existing receiver path).

**Save acknowledgment follows verified reopen** (lines 2348-2367):

```c
  stage_result = stage_save_envelope(path, header, payload,
                                     inject_partial_write_failure);
  if (stage_result != SAVE_STAGE_COMMITTED) {
    return stage_result;
  }
  if (!acknowledge_committed_save(path, header, payload,
                                  &committed_acknowledgment)) {
    return SAVE_STAGE_FAILED;
  }
  *host_acknowledgment = committed_acknowledgment;
  return SAVE_STAGE_COMMITTED;
```

**Pre-rename failure and recovery oracle** (lines 4918-4970, 5003-5070): the battery consumer saves a byte-for-byte R3 file and acknowledgment, restores guest battery bytes to R2, runs the refusal vector, injects a partial temporary-file write, and proves the selected file and acknowledgment still equal R3. A later explicit R2 commit advances acknowledgment only after reopening the file and comparing identity/header, extent, and every payload byte. Reuse that ordering; the current recovery test is same-process and does not supply Phase 14's A/B proof by itself.

**Refusal candidate and state oracle** (lines 3617-3638, 3680-3719):

```c
  expected_generation = endpoint_info->guest_generation;
  for (case_index = 0U; case_index < sizeof(cases) / sizeof(cases[0]);
       ++case_index) {
    const battery_snapshot_refusal_case *test_case = &cases[case_index];
    /* Copy the baseline, mutate only the selected identity/extent/corruption. */
    if (!battery_snapshot_refusal_preserves(
            instance, baseline, snapshot_bytes, candidate, candidate_bytes,
            test_case->expected_status, test_case->reaches_native,
            test_case->name, expected_generation, save_path, selected_file,
            selected_file_bytes, host_acknowledgment,
            expected_acknowledgment, expected_acknowledgment_pointer)) {
      goto cleanup;
    }
    expected_generation += 2U;
  }
```

The helper is parameterized with the checkpoint baseline, B-local generation, selected file bytes, and host acknowledgment. Preserve those dimensions and independent continuation checks after each refused restore; do not treat status alone as the oracle.

### `tests/installed-consumer/nesturbator_session.c` (installed consumer, file-I/O / request-response)

**Analog:** `tests/installed-consumer/nesturbator_session.c` (tracked source, used by the relocation route)

Copy the same public `lf_*` flow into this consumer, then retain its installed-artifact identity guards and route-specific result markers. It already has a two-process snapshot consumer and a battery recovery consumer; neither alone proves their Phase 14 composition.

**A closes the checkpoint and destroys its instance before B** (lines 2435-2468):

```c
      strcmp(LIBFUTURO_NESTURBATOR_SOURCE_REVISION,
             NESTURBATOR_REVISION) != 0 || path == NULL || path[0] == '\0' ||
      fixture_bytes != sizeof(fixture) ||
      lf_create("nesturbator-ntsc-v1", NULL, &instance) != LF_OK ||
      !snapshot_process_load(instance, fixture, fixture_bytes) ||
      !snapshot_process_load(instance, fixture, fixture_bytes) ||
      !snapshot_run_until_rgb(instance, UINT32_C(0x00000100), warmup_rgb,
                              0U, 0U, &warmup) ||
      lf_get_snapshot_size(instance, &snapshot_bytes) != LF_OK) {
    goto cleanup;
  }
  /* Capture, write, fclose, emit checkpoint-close, destroy, emit destroyed. */
```

**B reopens and verifies through the public API** (lines 2557-2594):

```c
  if (strcmp(LIBFUTURO_NESTURBATOR_SOURCE_REVISION,
             NESTURBATOR_REVISION) != 0 ||
      !read_snapshot_process_file(path, &snapshot, &snapshot_bytes)) {
    goto cleanup;
  }
  fixture_bytes = build_fixture(fixture, sizeof(fixture));
  if (fixture_bytes != sizeof(fixture) ||
      lf_create("nesturbator-ntsc-v1", NULL, &instance) != LF_OK ||
      !snapshot_process_load(instance, fixture, fixture_bytes) ||
      lf_restore_snapshot(instance, snapshot, snapshot_bytes) != LF_OK) {
    goto cleanup;
  }
```

The installed battery recovery path at lines 3057-3124 is the installed save-custody analog: it checks R3 and the acknowledgment across the injected prefix failure, then reopens and validates committed R2. The installed process route must still run from the relocated package and report hashes for installed artifacts, not silently resolve a source/build library.

### `tests/nesturbator_fresh_process_supervisor.sh` (test supervisor, event-driven / file-I/O)

**Analog:** `tests/nesturbator_fresh_process_supervisor.sh` (tracked source)

Preserve the existing ordered lifecycle: start A; wait for it; require its checkpoint-close marker and zero exit; only then start B; collect B's exit and refusal/wrong-oracle evidence; reject timeout, missing marker, or nonzero child outcomes. The existing lifecycle/report event checks are at lines 150-205 and 257-291. Keep Process A's successful close and orderly exit separate from any crash or durability claim.

### `cmake/ValidateRequiredResults.cmake` (validation utility, batch / transform)

**Analog:** `cmake/ValidateRequiredResults.cmake` (tracked source)

Add distinct required rows/markers for both new routes. The validator already classifies missing, skipped, failed, cancelled and passed outcomes; a report or CTest pass marker is part of the proof.

**A reported pass needs a CTest pass marker** (lines 1788-1798):

```cmake
    if(_outcome STREQUAL "passed")
      if(NOT _ctest_log MATCHES "[0-9]+/[0-9]+ Test[ ]+#[0-9]+: ${_name}.*Passed")
        set(_proof FALSE)
        set(_outcome "failed")
        set(_detail "ctest-pass-marker-missing")
      else()
        set(_proof TRUE)
      endif()
    endif()
```

**Required rows fail closed** (lines 1888-1898):

```cmake
if(NOT _ctest_exit_status STREQUAL "0")
  set(_route_ok FALSE)
endif()
if(_required_rows EQUAL 0 OR _failed_required_rows GREATER 0)
  set(_route_ok FALSE)
endif()

if(NOT _route_ok)
  message(FATAL_ERROR
    "required result validation failed: required=${_required_rows}, failed=${_failed_required_rows}, ctest_exit=${_ctest_exit_status}, signal=${_ctest_signal}; see ${RESULT_OUTPUT}")
endif()
```

The source and relocated installed rows must be distinct from the older battery-only and battery-free checks. Bind each result to the accepted core pin/profile/configuration/fixture, target architecture, consumer route, and the actual source or installed artifact identities. A missing or wrong oracle is not a pass.

## Harness and Contract File Assignments

- `cmake/ExpectNesturbatorFreshProcessSnapshot.cmake`: extend the existing fresh-process route wrapper and identity-bound report pattern (tracked analog, lines 1-146); give Phase 14 its own event/result names rather than reusing the battery-free result.
- `cmake/ExpectNesturbatorSaveRestart.cmake`: preserve the existing generated-fixture and controlled pre-rename failure wrapper (tracked analog, lines 1-143); it can guide the save assertions but does not prove the cross-process route.
- `CMakeLists.txt`: add two separately required CTest results using the current required inventory and reporting conventions (lines 595-627 and existing fresh-process/battery snapshot registrations at 629-745).
- `scripts/check.sh`: preserve the canonical configure/build/CTest/relocation and required-result flow (lines 186-255, 452-500); do not create a second command that can omit the new required rows.
- `tests/installed-consumer/relocate-consumer.sh` and `tests/installed-consumer/CMakeLists.txt`: follow the current relocation stage's artifact hashes and source/build/staging isolation (relocation identity checks at `relocate-consumer.sh:201-205`; installed project registration in its CMakeLists). Extend only if the new route needs another explicit mode/artifact identity.
- `include/libfuturo/libfuturo.h`, `docs/contract.md`, `docs/nesturbator-profile.md`, and `docs/nesturbator-save-fixture.md`: update existing snapshot/media ownership sections consistently. The header and contract must distinguish guest battery state, host-selected R3, checkpoint bytes, and host acknowledgment. Describe only the exact orderly same-build route after both consumer proofs pass; retain current exclusions for crash, abrupt exit, power loss, `fsync`, uncertain post-rename readback, other cores/profiles/builds/platforms, and stable ABI/format.

## Shared Patterns

### Snapshot identity and refusal

**Sources:** `src/nesturbator_adapter.c:905-1019`, `tests/nesturbator_session.c:3610-3719`, and the existing fresh-process consumers.

Validate stable identity before native restore. Cross-process identity includes the exact build, native state format, profile, effective configuration/options, and loaded-content digest; the successful-load epoch remains an instance-local check only. Prove refusal by continuing B independently and comparing its full battery span, generation, selected R3 bytes, and acknowledgment.

### Host save custody

**Sources:** `tests/nesturbator_session.c:2201-2367,4918-5070` and `tests/installed-consumer/nesturbator_session.c:3057-3124`.

The consumer owns checkpoint/save file I/O and acknowledgment. Restore changes guest machine/media state; it does not rewrite R3 or acknowledge R2. Acknowledgment moves only after explicit commit, close, reopen, and exact header/identity/extent/payload verification. The accepted failure injection is before rename; do not infer crash durability or post-rename recovery.

### Route identity and required evidence

**Sources:** `cmake/ExpectNesturbatorFreshProcessSnapshot.cmake:65-146`, `cmake/ValidateRequiredResults.cmake:4-35,1724-1898`, `tests/installed-consumer/relocate-consumer.sh:201-205`.

Keep source and relocated installed results separately required. Bind reports to the route and artifact identities, preserve ordered supervisor events, and reject missing registration/report, skips, child failures, wrong fixture/profile/pin, or incorrect literal oracle. Relocation must prove use of installed files outside source/build/staging paths.

### Public API and documentation

**Sources:** `include/libfuturo/libfuturo.h:199-243`, `docs/contract.md:121-152,177-244`, `docs/nesturbator-profile.md:150-247`, and `docs/nesturbator-save-fixture.md:40-75`.

Keep the existing public calls and dependency surface. Align wording across all four files after the proof, and keep the exact route qualification separate from general snapshot support.

## No Analog Found

None. The expected implementation and evidence seams already exist. Phase 14 composes them into the battery-backed fresh-process route and adds only route-specific acceptance evidence where the current infrastructure does not distinguish it.

## Metadata

**Analog search scope:** `src/`, `include/`, `tests/`, `tests/installed-consumer/`, `cmake/`, `CMakeLists.txt`, `scripts/`, `docs/`.
**Tracked-source check:** All named analog paths are git-tracked source; no ignored runtime mirror paths are used.
**Pattern extraction date:** 2026-11-07


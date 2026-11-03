# Phase 6: Durable Muhtari Progress and Verification - Pattern Map

**Mapped:** 2026-11-02  
**Files analyzed:** 26 planned new or modified files after folding fixture provenance constants into the consumer/oracle
**Analogs found:** 26 / 26

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|---|---|---|---|---|
| `include/libfuturo/libfuturo.h` | config | request-response | same file, current declarations | exact |
| `src/libfuturo_internal.h` | config | request-response | same file, adapter declarations | exact |
| `src/muhtari_adapter.c` | service | request-response | `src/nesturbator_adapter.c` | role-match |
| `src/synthetic.c` | route | request-response | same file, public dispatch | exact |
| `docs/contract.md` | config | request-response | same file, LC-HOST-01 | exact |
| `docs/muhtari-profile.md` | config | request-response | same file, profile values | exact |
| `examples/synthetic/main.c` | utility | request-response | same file, query callers | exact |
| `examples/muhtari/main.c` | utility | request-response | same file, Muhtari query callers | exact |
| `tests/synthetic_session.c` | test | request-response | same file, query assertions | exact |
| `tests/conformance.c` | test | request-response | same file, API conformance | exact |
| `tests/nesturbator_load_corpus.c` | test | request-response | same file, profile query | exact |
| `tests/synthetic_boundaries.c` | test | request-response | same file, query boundary checks | exact |
| `tests/nesturbator_session.c` | test | request-response | same file, profile/capability assertions | exact |
| `tests/installed-consumer/muhtari_disabled.c` | test | request-response | same file, disabled optional-profile queries | exact |
| `tests/installed-consumer/nesturbator_load.c` | test | request-response | same file, installed profile query | exact |
| `tests/installed-consumer/muhtari_session.c` | test | request-response | same file, default Muhtari assertions | exact |
| `tests/installed-consumer/muhtari_save.c` (new) | test | file-I/O | `tests/installed-consumer/nesturbator_session.c` | role-match |
| `tests/installed-consumer/muhtari_save_oracle.h` (new) | test | transform | `tests/installed-consumer/nesturbator_save_oracle.h` | role-match |
| `docs/muhtari-save-fixture.md` (new) | documentation | reference | `docs/nesturbator-save-fixture.md` | role-match |
| `tests/installed-consumer/CMakeLists.txt` | config | batch | same file, installed consumer targets | exact |
| `tests/installed-consumer/relocate-consumer.sh` | test | batch | same file, isolated child stages and report | exact |
| `CMakeLists.txt` | config | batch | same file, required tests and result manifest | exact |
| `cmake/ValidateRequiredResults.cmake` | utility | transform | same file, consumer proof/classification | exact |
| `cmake/ValidateMuhtariDocs.cmake` (new) | utility | semantic check | `cmake/ValidateRequiredResults.cmake` | role-match |
| `cmake/ExpectMuhtariOracleFailure.cmake` | test | batch | same file, normal and wrong-oracle child | exact |
| `scripts/check.sh` | utility | batch | same file, canonical verification route | exact |

The public query signature change reaches every current caller listed above. Keep old behavior explicit with a null/default selector for synthetic, Nesturbator, and the Phase 5 Muhtari session.

## Pattern Assignments

### Public configuration discovery and dispatch

**Files:** `include/libfuturo/libfuturo.h`, `src/libfuturo_internal.h`, `src/synthetic.c`, and the existing query callers in the classification table.

**Analog:** current declarations and routing in those files; the Muhtari loader in `src/muhtari_adapter.c`.

The load request already carries an optional selector. Make profile and capability discovery use the same selector so a query describes the configuration that will actually load:

**Public contract** (`include/libfuturo/libfuturo.h:87-93, 145-152, 191-226):

~~~c
typedef struct lf_load_request {
  size_t struct_size;
  const void *content_data;
  size_t content_size_bytes;
  const char *configuration_id;
} lf_load_request;

typedef struct lf_media_info {
  size_t struct_size;
  const char *identity;
  size_t extent_bytes;
  uint64_t guest_generation;
} lf_media_info;

lf_status lf_get_profile(const char *profile_id, lf_profile *out);
lf_status lf_get_capability(const char *profile_id, lf_capability capability,
                            uint32_t *supported);
lf_status lf_copy_media(lf_instance *instance, uint8_t *destination,
                        size_t capacity_bytes, lf_media_info *out);
lf_status lf_import_media(lf_instance *instance, const char *identity,
                          const uint8_t *source, size_t extent_bytes);
~~~

Extend the two query declarations with the optional configuration selector, preserving null as the existing profile default. Update the internal Muhtari query prototype in `src/libfuturo_internal.h:32-45` and all callers; do not add a second profile ID or a parallel configuration registry.

**Existing Muhtari profile fill/load pattern** (`src/muhtari_adapter.c:19-22, 109-160, 281-317):

~~~c
static const char k_profile_id[] = "muhtari-ntsc-v1";
static const char k_configuration_id[] = "muhtari-ntsc-joystick-default";

static void fill_profile(lf_profile *out,
                         const muhtari_versions *versions) {
  *out = (lf_profile){
      .struct_size = sizeof(*out),
      .profile_id = k_profile_id,
      .input_mask = LF_MUHTARI_INPUT_MASK,
      .media_extent_bytes = 0U,
      .effective_configuration_id = k_configuration_id,
  };
}

if (request->configuration_id != NULL &&
    strcmp(request->configuration_id, k_configuration_id) != 0) {
  return LF_UNSUPPORTED;
}
media.hsc_mode = MUHTARI_HSC_OFF;
media.port[0] = MUHTARI_PORT_JOYSTICK;
media.port[1] = MUHTARI_PORT_JOYSTICK;
media.expansion = MUHTARI_EXPANSION_OFF;
~~~

Keep that default branch and its two-port behavior unchanged. Add the diagnostic selector as the narrow alternate branch, and report its effective input mask and media capability through the same query path. Keep exact media extent load-dependent.

**Shared routing pattern** (`src/synthetic.c:243-290, 508-562):

~~~c
if (is_muhtari_profile(profile_id)) {
  return lf_muhtari_query_profile(out);
}
...
if (instance->owner_kind == LF_OWNER_NESTURBATOR) {
  return lf_nesturbator_copy_media(instance->nesturbator, destination,
                                   capacity_bytes, out);
}
if (instance->owner_kind == LF_OWNER_MUHTARI) {
  return LF_UNSUPPORTED;
}
~~~

Route selected-configuration metadata and Muhtari media operations through this common dispatch. Retain the existing unsupported result for the default Muhtari configuration.

**Caller update pattern:** existing Muhtari assertions at `tests/installed-consumer/muhtari_session.c:33-95, 1215-1265` check profile values, capabilities, and the effective configuration before running the fixture. Add an explicit default selector to those calls, then assert the battery configuration separately. The current generic call sites are at `examples/synthetic/main.c:42,71`, `examples/muhtari/main.c:23,208`, `tests/synthetic_session.c:21,54`, `tests/conformance.c:27`, `tests/nesturbator_load_corpus.c:315`, `tests/synthetic_boundaries.c:351-358,1087-1092`, `tests/nesturbator_session.c:616,2928-2964`, `tests/installed-consumer/muhtari_disabled.c:20-45`, and `tests/installed-consumer/nesturbator_load.c:263`. Pass null for their current behavior.

### Muhtari aggregate media bridge

**Files:** `src/muhtari_adapter.c`, `src/libfuturo_internal.h`, and `src/synthetic.c`.

**Analog:** `src/nesturbator_adapter.c:442-532` and shared media routing at `src/synthetic.c:508-562`.

The Nesturbator adapter keeps the native span pointer local, checks the exact loaded size and destination bound, copies bytes into caller-owned storage, and returns a source generation:

~~~c
status = get_save_span(state, &source, &extent_bytes);
if (status != LF_OK) {
  return status;
}
if (capacity_bytes < extent_bytes) {
  return LF_BUFFER_TOO_SMALL;
}
guest_generation = nesturbator_save_generation(state->core);
if (guest_generation < state->media_generation_base) {
  return LF_INVALID_ARGUMENT;
}
guest_generation -= state->media_generation_base;
memcpy(destination, source, extent_bytes);
*out = (lf_media_info){
    .struct_size = sizeof(*out),
    .identity = k_media_identity,
    .extent_bytes = extent_bytes,
    .guest_generation = guest_generation,
};
~~~

Import validates loaded/pre-advance state, media identity, and exact loaded extent before the single copy (`src/nesturbator_adapter.c:503-532`). Follow that order for Muhtari. Use one contiguous 34,816-byte span and one generation; never retain or return Muhtari's pointer. The Muhtari-specific battery query and layout checks have no current implementation in this repository; take those names and layout rules from the exact pinned Muhtari public API and embedding contract in `06-RESEARCH.md`, not from the Nesturbator core.

### Host-owned save envelope, commit, and fresh-process recovery

**File:** new `tests/installed-consumer/muhtari_save.c`.

**Analog:** `tests/installed-consumer/nesturbator_session.c`.

Keep persistence in the installed host consumer. The existing envelope stores version, exact payload extent, guest generation, content identity, configuration identity, and media identity (`lines 23-42`). It encodes fields explicitly rather than persisting a C struct layout and rejects non-regular, oversized, truncated, or trailing data on read (`lines 228-357`).

**Same-directory stage and ordinary commit point** (`tests/installed-consumer/nesturbator_session.c:415-476):

~~~c
fd = mkstemp(temporary_path);
if (fd < 0) {
  return SAVE_STAGE_FAILED;
}
temporary_created = 1;
...
if (!write_all_fd(fd, encoded_header, sizeof(encoded_header)) ||
    !write_all_fd(fd, payload, (size_t)header->extent_bytes)) {
  goto cleanup;
}
close_result = close(fd);
fd = -1;
if (close_result == 0 && rename(temporary_path, destination) == 0) {
  result = SAVE_STAGE_COMMITTED;
}
...
if (temporary_created != 0 && result != SAVE_STAGE_COMMITTED) {
  (void)unlink(temporary_path);
}
~~~

The acknowledgment follows rename and exact final-file readback, including the header, complete payload, and generation (`tests/installed-consumer/nesturbator_session.c:479-581`). Reuse that boundary and the four distinct process roles: writer, committed restorer, injected pre-rename failure, fresh recovery. The failure writer seeds the old acknowledgment, injects a partial staging write, then proves the old envelope and acknowledgment remain exact (`lines 954-971`). The restorer rejects wrong identity and extent without changing live bytes, imports before positive guest advance, and checks continuation (`lines 1026-1052`).

### Fixture provenance and independent save oracle

**Files:** `tests/installed-consumer/muhtari_save.c` and `tests/installed-consumer/muhtari_save_oracle.h`; fixture provenance constants are folded into these files.

**Analogs:** `tests/installed-consumer/relocate-consumer.sh:672-693`, `tests/installed-consumer/nesturbator_save_oracle.h:8-39`, and `docs/nesturbator-save-fixture.md:23-36`.

Keep the pinned MIT diagnostic's source commit, manifest digest, and license separate from the independently authored expected bytes and progress. The existing Nesturbator fixture document states explicitly that its oracle literals are not calculated from the generator. The relocation script separately records fixture identity and the save oracle:

~~~sh
printf 'fixture-digest=sha256:%s\n' "$FIXTURE_HASH" >> "$REPORT_TMP"
printf 'fixture-source=project-authored-generated-test-data\n' >> "$REPORT_TMP"
printf 'fixture-notice=Apache-2.0\n' >> "$REPORT_TMP"
printf 'save-oracle=separate-literal-byte-and-continuation-expectations\n' \
  >> "$REPORT_TMP"
~~~

The existing literal oracle checks the entire extent, including fill bytes (`tests/installed-consumer/nesturbator_save_oracle.h:23-39`). Adapt its shape to the HSC and EEPROM offsets, full 34,816-byte span, and 1/1 then 2/2 progress expectations from the pinned diagnostic. Keep the upstream fixture itself out of tracked source; stage it only under ignored build output as required by CONTEXT.md.

### Documentation updates

**Files:** `docs/contract.md` and `docs/muhtari-profile.md`.

**Analog:** current rules at `docs/contract.md:121-130` and profile table at `docs/muhtari-profile.md:16-37, 122-135`.

The contract already assigns content/configuration association, serialization, file writes, recovery, and durable acknowledgment to the host; it explicitly says guest generation is not a commit receipt. Extend that contract only if the Muhtari aggregate span adds a clarification. Update the Muhtari profile document with both effective configurations, device topology, masks, and configuration-specific media capability while retaining the Phase 5 default.

### Relocated installed consumer and fail-closed route

**Files:** `tests/installed-consumer/CMakeLists.txt`, `tests/installed-consumer/relocate-consumer.sh`, `CMakeLists.txt`, `cmake/ValidateRequiredResults.cmake`, `cmake/ExpectMuhtariOracleFailure.cmake`, and `scripts/check.sh`.

**Analogs:** same files' current Muhtari session, Nesturbator save/restart, and route validation entries.

The downstream CMake project links consumers through the installed `libfuturo::libfuturo` target. Add the Muhtari save consumer there, preserving C17, warning, and sanitizer conventions; keep a plain downstream link check where required (`tests/installed-consumer/CMakeLists.txt:273-307, 313-322`).

The relocation script already runs separate writer/restorer/failure/recovery child processes and records exact per-stage markers (`tests/installed-consumer/relocate-consumer.sh:665-744`). Extend this route for Muhtari and include the source pin, installed archive identities, executable digest, and a distinct save/restart marker in its report. Preserve separate required rows for the Muhtari session and Muhtari save/restart.

The root CMake manifest currently separates consumer results:

~~~text
consumer|installed_consumer_save_restart|required
consumer|installed_consumer_load_refusal|required
consumer|installed_muhtari_session|required
~~~

Add a distinct Muhtari save/restart consumer row and teach `consumer_report_proof` to require its own evidence field and marker, source pin, child status, and artifact identities (`cmake/ValidateRequiredResults.cmake:72-83, 592-618`). Do not fold the new proof into the session row.

The existing Muhtari oracle wrapper first requires a normal success, then requires an ordinary assertion failure and exact mismatch marker for the deliberately wrong expectation (`cmake/ExpectMuhtariOracleFailure.cmake:10-50`). Add a save/progress mismatch through the same comparator used by normal acceptance; keep the indexed-output control as its own check.

### Fixture provenance and documentation contract checks

**Files:** `docs/contract.md`, `docs/muhtari-profile.md`, `docs/muhtari-save-fixture.md`, and `cmake/ValidateMuhtariDocs.cmake`.

**Analogs:** `docs/contract.md:121-130` and `docs/muhtari-profile.md:16-37,122-135` for contract/profile additions; `docs/nesturbator-save-fixture.md` for separating fixture source from authored expectations; and `cmake/ValidateRequiredResults.cmake:72-83,592-640` for executable semantic checks over structured claims and fail-closed evidence.

Keep the fixture document's upstream commit/license/manifest digest separate from the independently authored byte/progress oracle. Record D-05's partial pre-rename failure boundary and exact evidence limits in the fixture note. The CMake documentation validator should inspect the public contract, Muhtari profile, and fixture note for the selected/default configuration IDs, topology, media identity/extent, ownership/import boundary, exact fixture provenance, and local evidence qualification. This validator checks claims against explicit Phase 6 contract constants; it does not treat upstream expectations as executed evidence. The new validator is an executable documentation test: its closest code analog is semantic evidence validation in `cmake/ValidateRequiredResults.cmake`, and its closest content analog is `docs/nesturbator-save-fixture.md`.

Finally, keep `scripts/check.sh` as the canonical route. Its required-test inventory and route rows are explicit (`scripts/check.sh:227-255, 295-304`); update those lists together with CMake registration. Preserve the current classifications for missing, disabled, failed, skipped, cancelled, unsupported, incomplete, and advisory results in `cmake/ValidateRequiredResults.cmake:498-640`.

## Shared Patterns

### Configuration and capability truth

**Apply to:** public declarations, adapter routing, profile docs, existing query callers, and installed assertions.  
**Source:** `include/libfuturo/libfuturo.h:87-93, 191-193`; `src/synthetic.c:243-290`; `tests/installed-consumer/muhtari_session.c:33-95`.

Use one optional selector for discovery and loading. Null preserves the Phase 5 default; the battery configuration must not advertise port 2 as a joystick.

### Ownership and durability

**Apply to:** Muhtari media copy/import and the host save consumer.  
**Source:** `docs/contract.md:121-130`; `include/libfuturo/libfuturo.h:209-226`; `tests/installed-consumer/nesturbator_session.c:415-581`.

Copy the native span into host-owned memory. Keep media identity, loaded content/configuration identity, guest generation, and durable acknowledgment as separate fields. Acknowledge only after rename and exact committed-file readback.

### Independent evidence and fail-closed reporting

**Apply to:** fixture/oracle files, relocation reports, CMake result rows, and the canonical script.  
**Source:** `tests/installed-consumer/nesturbator_save_oracle.h:23-39`; `cmake/ValidateRequiredResults.cmake:72-83, 592-640`; `scripts/check.sh:295-304`.

Compare the full battery span with literal expectations. Keep session and persistence as separate required results. A wrong oracle must fail through the same comparator used by the normal save check.

## No Analog Found

There is no existing Muhtari battery-span implementation or Muhtari save/restart consumer. `src/nesturbator_adapter.c` and `tests/installed-consumer/nesturbator_session.c` are strong role/data-flow analogs for ownership, bounds, envelope, commit, and recovery. The exact Muhtari battery structs, aggregate layout, topology, and generation semantics must follow the pinned upstream API documented in `06-RESEARCH.md`.

## Metadata

**Analog search scope:** tracked public API, adapters, examples, conformance and installed-consumer tests, package CMake, result validation, verification scripts, and contract/profile/fixture docs.  
**Files scanned:** 27 tracked candidate paths; 22 relevant analog files read.  
**Tracked-source gate:** every analog named above was checked with `git ls-files -- <path>`; no ignored runtime mirror is cited.  
**Pattern extraction date:** 2026-11-02

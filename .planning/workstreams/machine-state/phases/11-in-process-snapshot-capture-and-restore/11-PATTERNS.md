# Phase 11: In-Process Snapshot Capture and Restore - Pattern Map

**Mapped:** 2026-11-05  
**Files analyzed:** 14 likely new/modified files  
**Closest analogs found:** 14 / 14; no snapshot implementation exists yet

## File Classification

| New/Modified File | Role | Data Flow | Closest Tracked Analog | Match Quality |
|---|---|---|---|---|
| include/libfuturo/libfuturo.h | public API/model | request-response | same header: capability and media APIs | exact for API style |
| src/libfuturo_internal.h | internal API | request-response | same header: Nesturbator declarations | exact |
| src/synthetic.c | dispatcher | request-response | same file: capability and operation routing | exact |
| src/nesturbator_adapter.c | service/adapter | request-response | same file: load, frame, media operations | role + flow |
| tests/nesturbator_snapshot.c (proposed) | test/consumer | request-response | tests/nesturbator_session.c | role + flow |
| tests/installed-consumer/nesturbator_session.c | installed consumer test | request-response | current installed public API consumer | exact for boundary |
| tests/installed-consumer/CMakeLists.txt | test/build config | request-response | existing Nesturbator installed targets | exact |
| tests/installed-consumer/relocate-consumer.sh | test/evidence utility | batch | existing save/restart relocation route | role + flow |
| CMakeLists.txt | build/test config | batch | required consumer test registration | exact |
| scripts/check.sh | test/evidence orchestrator | batch | required inventory and relocation invocation | exact |
| cmake/CheckContract.cmake | contract validation utility | transform | require_text obligation mappings | exact |
| cmake/ValidateRequiredResults.cmake | evidence validation utility | transform | required CTest/consumer proof parser | exact |
| docs/contract.md | normative contract | request-response | shared ownership and error clauses | role match |
| docs/nesturbator-profile.md | profile contract | request-response | capability and postcondition tables | role match |

The dedicated source-test name comes from RESEARCH.md and is a proposal. For relocated coverage, existing machinery can extend the installed Nesturbator consumer and its save/restart route; CONTEXT.md does not lock a new installed-consumer filename.

## Pattern Assignments

### Public API and internal dispatch

**Files:** include/libfuturo/libfuturo.h, src/libfuturo_internal.h, src/synthetic.c  
**Analogs:** the tracked public header and public dispatcher.

The public header defines the status values and capability identifiers, including the already-reserved snapshot capability (include/libfuturo/libfuturo.h:14-32):

    typedef enum lf_status {
      LF_OK = 0,
      LF_INVALID_ARGUMENT = 1,
      LF_UNSUPPORTED = 2,
      LF_LIMIT_EXCEEDED = 3,
      LF_BUFFER_TOO_SMALL = 4,
      LF_RESOURCE_EXHAUSTED = 5
    } lf_status;

    typedef enum lf_capability {
      LF_CAP_IN_MEMORY_MEDIA_COPY = 5,
      LF_CAP_SNAPSHOT = 6,
      LF_CAP_HARDWARE_VIDEO = 7,
      LF_CAP_CONCURRENT_USE = 8
    } lf_capability;

    lf_status lf_get_capability(const char *profile_id,
                                const char *configuration_id,
                                lf_capability capability, uint32_t *supported);
    lf_status lf_copy_media(lf_instance *instance, uint8_t *destination,
                            size_t capacity_bytes, lf_media_info *out);

Snapshot size/capture/restore declarations do not exist yet. Add them beside the instance operations, document caller ownership/serialization/capacity/postconditions, and retain the existing status vocabulary. Function names and signatures remain a planning choice.

Private declarations use a profile-specific function family and only public LibFuturo types (src/libfuturo_internal.h:14-35):

    lf_status lf_nesturbator_load(lf_nesturbator_state *state,
                                  const lf_load_request *request,
                                  lf_load_result *out);
    lf_status lf_nesturbator_advance(lf_nesturbator_state *state,
                                     const lf_run_request *request,
                                     lf_run_result *out);
    lf_status lf_nesturbator_copy_media(lf_nesturbator_state *state,
                                        uint8_t *destination,
                                        size_t capacity_bytes,
                                        lf_media_info *out);

Capability routing initializes supported to false and returns explicit unsupported for unqualified routes (src/synthetic.c:270-332):

    if (supported == NULL) {
      return LF_INVALID_ARGUMENT;
    }
    *supported = 0U;
    ...
    case LF_CAP_SNAPSHOT:
    case LF_CAP_HARDWARE_VIDEO:
    case LF_CAP_CONCURRENT_USE:
      return LF_UNSUPPORTED;

The Nesturbator/default route is also currently unsupported at src/synthetic.c:314-330; change only that route. Keep synthetic, Muhtari, and unsupported configurations unsupported. Public operations dispatch by owner kind, as lf_load does at src/synthetic.c:453-470.

### Nesturbator adapter

**Files:** src/nesturbator_adapter.c, src/libfuturo_internal.h  
**Analog:** tracked src/nesturbator_adapter.c.

The adapter includes the internal contract before the pinned native API and keeps dependencies small (src/nesturbator_adapter.c:1-5):

    #include "libfuturo_internal.h"
    #include <nesturbator.h>
    #include <string.h>

Adapter continuation fields live beside the core handle (src/nesturbator_adapter.c:26-43):

    struct lf_nesturbator_state {
      lf_allocate_fn allocate;
      lf_deallocate_fn deallocate;
      nesturbator *core;
      ...
      uint64_t cumulative_frames;
      uint64_t cumulative_ticks;
      uint32_t pending_buttons;
      size_t content_size_bytes;
      int loaded;
      int positive_advance_started;
      int halted;
      int ticks_valid;
    };

Successful content load updates session bookkeeping only after the native loader succeeds (src/nesturbator_adapter.c:272-287):

    core_status = nesturbator_load_cartridge(state->core, request->content_data,
                                              request->content_size_bytes);
    if (core_status != NESTURBATOR_OK) {
      return map_core_status(core_status);
    }
    state->loaded = 1;
    state->halted = 0;
    state->cumulative_frames = 0U;
    state->cumulative_ticks = 0U;
    state->ticks_valid = 0;
    state->pending_buttons = 0U;

Native status mapping is centralized rather than repeated by each operation (src/nesturbator_adapter.c:127-148):

    case NESTURBATOR_ERR_NO_MEMORY:
      return LF_RESOURCE_EXHAUSTED;
    case NESTURBATOR_ERR_BUFFER_TOO_SMALL:
      return LF_BUFFER_TOO_SMALL;
    case NESTURBATOR_ERR_STATE_FORMAT:
    case NESTURBATOR_ERR_STATE_CARTRIDGE:
    case NESTURBATOR_ERR_STATE_SIZE:
    case NESTURBATOR_ERR_STATE_CHECKSUM:
    case NESTURBATOR_ERR_STATE_INVALID:
      return LF_INVALID_ARGUMENT;

For snapshots, inventory all continuation fields that affect future public results. Validate before restore; stage adapter fields and commit only after native success (D-01/D-02). Existing media copy shows loaded-state checks, capacity preflight, copy-on-success, and output assignment (src/nesturbator_adapter.c:465-500):

    if (!state->loaded) {
      return LF_INVALID_ARGUMENT;
    }
    status = get_save_span(state, &source, &extent_bytes);
    if (status != LF_OK) {
      return status;
    }
    if (capacity_bytes < extent_bytes) {
      return LF_BUFFER_TOO_SMALL;
    }
    memcpy(destination, source, extent_bytes);
    *out = (lf_media_info){
        .struct_size = sizeof(*out),
        .identity = k_media_identity,
        .extent_bytes = extent_bytes,
        .guest_generation = guest_generation,
    };

No tracked snapshot envelope or native save/load adapter code exists. The native state calls and exact source pin described in RESEARCH.md are proposed integration points, not current LibFuturo behavior.

### Source consumer and negative controls

**File:** proposed tests/nesturbator_snapshot.c  
**Analog:** tracked tests/nesturbator_session.c (3,196 lines; targeted excerpts).

The generated fixture checks pointer and capacity before writing, then builds the project-owned cartridge (tests/nesturbator_session.c:246-271):

    if (destination == NULL || capacity < total_bytes) {
      return 0U;
    }
    memset(destination, 0, total_bytes);
    destination[0] = (uint8_t)'N';
    destination[1] = (uint8_t)'E';
    destination[2] = (uint8_t)'S';
    destination[3] = 0x1AU;
    memcpy(destination + FIXTURE_PRG_OFFSET, k_fixture_program,
           sizeof(k_fixture_program));

Reuse the independent literal RGB oracle at tests/nesturbator_session.c:84-95; the file explicitly says the values were fixed before running the fixture and are not derived from adapter output. check_capability at tests/nesturbator_session.c:612-626 checks exact status and supported value. create_loaded_test_instance at tests/nesturbator_session.c:647-673 uses the public API and generated fixture.

For refusal tests, reject an operation and then compare same-history continuation against a control. reject_load_and_compare implements that shape and checks the result record, allocator calls, and later progress (tests/nesturbator_session.c:1542-1590). reject_frame_and_compare at tests/nesturbator_session.c:766-823 snapshots caller buffers before a rejected call and verifies they remain unchanged. Snapshot coverage should compare replay frames/ticks and A/V literals after malformed, truncated, and identity-mismatch restores, and preserve snapshot destination canaries on short capacity. The existing wrong-oracle mode at tests/nesturbator_session.c:2863-2891 deliberately substitutes an incorrect expected RGB value; add an analogous snapshot replay negative control.

### Relocated installed consumer

**Files:** tests/installed-consumer/nesturbator_session.c, tests/installed-consumer/CMakeLists.txt, tests/installed-consumer/relocate-consumer.sh  
**Analogs:** the tracked installed consumer source, targets, and relocation stage.

The installed consumer includes only the public header (tests/installed-consumer/nesturbator_session.c:1-15). CMake links nesturbator_installed_consumer to libfuturo::libfuturo and requires C17; nesturbator_installed_link_check repeats the downstream link without sanitizer flags (tests/installed-consumer/CMakeLists.txt:238-270). Keep snapshot calls behind this installed public boundary.

The relocation script validates a mode, copies consumer sources into scratch, and builds from the moved install (relocate-consumer.sh:1-15,315-329). Existing --save-restart coverage checks generated fixture markers before reporting success (relocate-consumer.sh:1049-1069,1125-1129). Extend this route or add a focused mode that reuses its moved-prefix stage and package identity checks.

### Build inventory and evidence

**Files:** CMakeLists.txt, scripts/check.sh, cmake/CheckContract.cmake, cmake/ValidateRequiredResults.cmake  
**Analogs:** each file's existing required-test, traceability, and evidence paths.

The CMake helper registers the CTest name, timeout, and required test/target manifests (CMakeLists.txt:28-33). The real-core test registration shows the target/library/pin/marker pattern (CMakeLists.txt:363-372); required relocated-consumer evidence rows are written at CMakeLists.txt:572-583.

scripts/check.sh checks required test and target inventories against explicit expected arrays (:214-290) and invokes the installed --save-restart route once (:430-449). Update CMake registration, shell allowlists, and route-result rows consistently. Keep one canonical relocation stage in ./scripts/check.sh.

Contract traceability uses require_text(path, marker, description) to connect normative text to an executable assertion (cmake/CheckContract.cmake:12-20); real-profile assertions are mapped at cmake/CheckContract.cmake:76-80. Add the snapshot declarations, contract markers, profile rules, and test marker to this map.

Required-result validation counts a required result only when it passed, was registered/enabled/executed, and has proof/report (cmake/ValidateRequiredResults.cmake:4-26). Consumer proof checks exact named report markers and rejects unknown names (cmake/ValidateRequiredResults.cmake:73-83,789-810). Extend positive and negative controls so a missing snapshot marker, failed child, or absent installed-artifact identity cannot count as passing evidence.

### Normative documentation

**Files:** docs/contract.md, docs/nesturbator-profile.md  
**Analogs:** current shared ownership/error clauses and selected-profile postcondition tables.

docs/contract.md:108-118 defines status meanings and requires a postcondition for each result; docs/contract.md:48-53 defines caller-buffer aliasing; docs/contract.md:121-130 separates persistent media from host durability. Add snapshot ownership, opacity, serialization, no-progress, identity scope, failure atomicity, and separation from persistent media.

docs/nesturbator-profile.md:185-205 currently lists snapshots as unsupported and defines profile postconditions. Replace only the selected snapshot capability result and add snapshot-specific capture/restore outcomes; keep other unsupported capability results intact.

## Shared Patterns

### Status and postconditions

Use existing statuses and specify whether snapshot bytes, native machine state, and adapter state are unchanged for each refusal. See docs/contract.md:111-118 and its bounds rule at docs/contract.md:99-106.

### Preserve continuation on rejection

Set pending input, reject the operation, then advance the subject and control identically and compare public progress/output. Source analog: tests/nesturbator_session.c:1542-1590. Successful restore needs independent literal A/V and frame/tick expectations.

### Caller-owned spans

Check loaded eligibility and exact extent, use overflow-checked envelope bounds, verify capacity before writes/native mutation, and retain no caller pointer. Current capacity-first copy pattern: src/nesturbator_adapter.c:473-500.

### Source and installed proof are distinct

The source CTest target and moved-prefix consumer establish different boundaries. Preserve both; installed evidence must link libfuturo::libfuturo from relocated artifacts (tests/installed-consumer/CMakeLists.txt:238-270; tests/installed-consumer/relocate-consumer.sh:315-329).

## No Exact Analog Found

There is no current LibFuturo snapshot implementation, envelope, or failure-atomicity test. Use existing adapter buffer/session code and the C consumer refusal/oracle patterns as analogs. Use RESEARCH.md and the exact-pin integration audit for the native state API.

## Metadata

**Analog search scope:** tracked public header, src/, tests/, tests/installed-consumer/, cmake/, scripts/, and contract/profile docs.  
**Tracked-source gate:** every source analog named above was confirmed by git ls-files -- path.  
**Pattern extraction date:** 2026-11-05

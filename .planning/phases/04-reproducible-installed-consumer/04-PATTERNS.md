# Phase 4: Reproducible Installed Consumer - Pattern Map

**Mapped:** 2026-11-01  
**Files analyzed:** 15 likely authored or modified files  
**Tracked analogs inspected:** 10

The paths under `tests/installed-consumer/` and the conformance harness names below are planning candidates inferred from `04-RESEARCH.md`; the research leaves their exact split to planning. The only tracked analogs named here were checked with `git ls-files` and are repository sources, not install/runtime mirrors.

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|---|---|---|---|---|
| `CMakeLists.txt` | config | batch | `CMakeLists.txt` | role-match |
| `cmake/libfuturoConfig.cmake.in` | config | request-response | none | none |
| `include/libfuturo/libfuturo.h` | model / public API | request-response | `include/libfuturo/libfuturo.h` | exact |
| `docs/contract.md` | documentation | transform | `docs/nesturbator-profile.md` | role-match |
| `docs/synthetic-profile.md` | documentation | transform | `docs/synthetic-profile.md` | exact |
| `docs/nesturbator-profile.md` | documentation | transform | `docs/nesturbator-profile.md` | exact |
| `tests/conformance.c` | test | request-response | `tests/nesturbator_session.c` | role-match |
| `cmake/ExpectConformanceFailure.cmake` | test utility | request-response | `cmake/ExpectNesturbatorOracleFailure.cmake` | role-match |
| `src/synthetic.c` | implementation / test-only variant seam | request-response | `src/synthetic.c` | exact |
| `cmake/CheckContract.cmake` | validation utility | transform | none | none |
| `tests/installed-consumer/CMakeLists.txt` | config | request-response | `CMakeLists.txt` | role-match |
| `tests/installed-consumer/nesturbator_session.c` | test / consumer | request-response | `tests/nesturbator_session.c` | role-match |
| `tests/installed-consumer/nesturbator_save_fixture.h` | test utility | transform | `tests/nesturbator_save_fixture.h` | exact |
| `tests/installed-consumer/nesturbator_save_oracle.h` | test oracle | transform | `tests/nesturbator_save_oracle.h` | exact |
| `tests/installed-consumer/relocate-consumer.sh` | test driver | file-I/O / batch | `cmake/ExpectNesturbatorSaveRestart.cmake` | role-match |
| `scripts/check.sh` | utility / canonical route | batch | `scripts/check.sh` | exact |
| `docs/development.md` | documentation | transform | `docs/development.md` | exact |

Candidate names for the new conformance and relocation files are descriptive, not locked. Keep the real-core journey and its generated fixture/oracle independent of the build tree, using the existing C consumer patterns below.

## Pattern Assignments

### Package export, config, and staging

**Files:** `CMakeLists.txt`, `cmake/libfuturoConfig.cmake.in`, `tests/installed-consumer/CMakeLists.txt`  
**Analogs:** `CMakeLists.txt` (tracked)

The current target exposes headers only in the build tree and links the pinned core privately. Preserve that target boundary, add an install interface/export, and let the installed Config discover the separately installed core package before loading libfuturo's targets.

**Current target pattern** (`CMakeLists.txt:50-57`):

```cmake
add_library(libfuturo STATIC src/synthetic.c src/nesturbator_adapter.c)
target_link_libraries(libfuturo PRIVATE nesturbator::nesturbator)
target_include_directories(libfuturo PUBLIC
  "$<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>"
)
target_compile_definitions(libfuturo PRIVATE
  "LF_BUILD_ID=\"${LIBFUTURO_BUILD_ID}\""
  "LF_NESTURBATOR_SOURCE_REVISION=\"${_nesturbator_verified_revision}\"")
```

Add the installed include path alongside `BUILD_INTERFACE`, install/export the library target, and generate a relocatable Config with CMake package helpers. `cmake/libfuturoConfig.cmake.in` has **no in-repository package-Config analog**; use the research skeleton: `include(CMakeFindDependencyMacro)`, `find_dependency(nesturbator CONFIG REQUIRED)`, include the colocated exported targets, then `check_required_components(libfuturo)`. The exact dependency package spelling is source-verified at the pinned revision; plan 04-01 Task 1 still verifies its staged installed resolution.

The separate consumer should have its own `project(... LANGUAGES C)`, use `find_package(libfuturo CONFIG REQUIRED)`, include only `<libfuturo/libfuturo.h>`, and link only `libfuturo::libfuturo`. Do not carry source/build paths into the export. `CMakeLists.txt:11-20` is also the existing pattern for the generated required-test and target manifests; the canonical script consumes those manifests below.

For the pinned Nesturbator revision, source inspection confirms `nesturbatorConfig.cmake`, target `nesturbator::nesturbator`, and a static archive with no linked libraries. The staged/relocated imported path and link behavior still require the executable control in plan 04-01 Task 1. This dependency detail is grounded in `build/check/_deps/nesturbator-src/CMakeLists.txt` and `cmake/nesturbatorConfig.cmake.in` at the exact pin.

### Contract traceability validator (no analog)

**Files:** `cmake/CheckContract.cmake`  
**Analogs:** none tracked; use this explicit no-analog route.

This is a phase-specific CMake script that checks references across normative documentation, public declarations and conformance assertions. There is no existing source-contract validator to extend. Keep it narrowly scoped to the stable obligation map and grounded in the repository's CMake script conventions; do not build a generic documentation validation framework. Task 1 of plan 04-03 authors this validator after the installed consumer expansion, so its assertions map the settled public header and existing profile/examples.

### Public contract and profile documentation

**Files:** `docs/contract.md`, `docs/synthetic-profile.md`, `docs/nesturbator-profile.md`, `include/libfuturo/libfuturo.h`  
**Analogs:** `docs/nesturbator-profile.md`, `docs/synthetic-profile.md`, `include/libfuturo/libfuturo.h` (all tracked)

Put shared lifecycle, ownership, guest-time/input, limits, errors, and owning-layer postconditions in the new baseline. Define RFC keyword meanings there, give each rule a stable obligation ID, and link each ID to API declarations, examples, the appropriate profile rule, and its executable assertion. Leave profile-specific numbers and behavior in the existing profile docs and link to them from the baseline.

**Existing profile postcondition table** (`docs/nesturbator-profile.md:41-47`):

```markdown
| Result | Active session and result postcondition |
|---|---|
| `LF_OK` | The core has copied the accepted content. `loaded=1`, content extent and effective configuration describe the new cartridge. |
| `LF_INVALID_ARGUMENT` | Invalid records, required pointers, empty content, or core-refused content are reported. A valid result record still describes the prior active session. |
| `LF_UNSUPPORTED` | A well-formed request names an unavailable configuration. The prior loaded state and metadata remain active. |
```

The lifetime table immediately following it (`docs/nesturbator-profile.md:57-71`) is a good format for owner/lifetime rows. The synthetic profile likewise keeps its own fixture and numeric facts (`docs/synthetic-profile.md:101-103`). Avoid copying those values into the new baseline.

**Public declaration style** (`include/libfuturo/libfuturo.h:74-88`):

```c
typedef struct lf_input {
  size_t struct_size;
  /* synthetic-v1 uses bits 0-1. nesturbator-ntsc-v1 uses bits 0-7 for
     port 0 (A, B, Select, Start, Up, Down, Left, Right) and bits 8-15 for
     port 1 in the same order. */
  uint32_t buttons;
} lf_input;

typedef struct lf_load_request {
  size_t struct_size;
  const void *content_data;
  size_t content_size_bytes;
  /* NULL selects the profile's default configuration. */
  const char *configuration_id;
} lf_load_request;
```

Keep declaration comments concise and linkable; the baseline should own the full normative text. Add obligation references at the declaration or in a stable API-to-obligation map so comments do not become duplicate contract prose.

### Obligation-linked conformance checks

**Files:** `tests/conformance.c`, `cmake/ExpectConformanceFailure.cmake`  
**Analogs:** `tests/nesturbator_session.c`, `cmake/ExpectNesturbatorOracleFailure.cmake` (tracked)

Use public API requests, independent expectations, and one named condition per assertion. The selected controls cover two materially different high-consequence rules: failed-load state preservation and guest-unit accounting. Keep the assertions in `tests/conformance.c` identical for the production-linked executable and the controlled implementation-variant executables.

Build two private, non-installed static targets from the same `src/synthetic.c` and `src/nesturbator_adapter.c` implementation sources with narrowly scoped compile definitions. `LF_CONFORMANCE_VARIANT_CLEAR_ON_UNSUPPORTED_LOAD` makes the unsupported-load path clear the active synthetic-content flag before returning; `LF_CONFORMANCE_VARIANT_DOUBLE_GUEST_UNITS` makes the per-work-unit guest counter advance by two. These are implementation defects compiled only into those control targets; the shipped `libfuturo` target has neither definition. Link the same conformance source against each target so a failure demonstrates that the public assertion detects an implementation defect rather than a changed expected result. Do not introduce a reusable mutation runner or generalized fault-injection layer.

**Test diagnostic pattern** (`tests/nesturbator_session.c:191-198`):

```c
#define REQUIRE(condition, label)                                            \
  do {                                                                        \
    if (!(condition)) {                                                       \
      (void)fprintf(stderr, "nesturbator_session: %s failed\n", (label));   \
      exit_code = 1;                                                          \
      goto cleanup;                                                           \
    }                                                                         \
  } while (0)
```

The existing positive session verifies exact source/profile identity and public input/time/video declarations (`tests/nesturbator_session.c:2925-2947`). Reuse this public-boundary style and put the stable obligation ID into each failure label.

**Positive plus calibrated negative control** (`cmake/ExpectNesturbatorOracleFailure.cmake:11-31,33-53`):

```cmake
execute_process(
  COMMAND "${NESTURBATOR_SESSION_EXE}"
  RESULT_VARIABLE normal_result
  OUTPUT_VARIABLE normal_stdout
  ERROR_VARIABLE normal_stderr
  TIMEOUT 10
)
if(NOT "${normal_result}" STREQUAL "0")
  message(FATAL_ERROR "... normal positive invocation failed ...")
endif()
```

The harness then calls the deliberate wrong-expectation mode, requires ordinary exit `1`, and searches for the exact RGB mismatch (`:33-53`). For the contract controls, first require the production-linked executable to pass, then run each implementation variant and require ordinary assertion exit `1` plus the exact obligation ID and observed-versus-expected mismatch. Keep each executable bound to one variant so a failure cannot be attributed to the other defect. There is no current generic conformance or mutation framework to extend.

### External installed consumer and save/restart driver

**Files:** `tests/installed-consumer/CMakeLists.txt`, `tests/installed-consumer/nesturbator_session.c`, `tests/installed-consumer/nesturbator_save_fixture.h`, `tests/installed-consumer/nesturbator_save_oracle.h`, `tests/installed-consumer/relocate-consumer.sh`  
**Analogs:** `tests/nesturbator_session.c`, `cmake/ExpectNesturbatorSaveRestart.cmake` (tracked)

Start from the existing real-core consumer but compile it as an independent out-of-tree consumer after moving the complete libfuturo/Nesturbator package prefix. Resolve both packages under the moved prefix, assert the imported archive/config locations, and link only the installed target. Keep generated lawful content and literal continuation expectations in the consumer's own sources.

**Public-only consumer imports** (`tests/nesturbator_session.c:14-17`):

```c
#include <libfuturo/libfuturo.h>

#include "nesturbator_save_fixture.h"
#include "nesturbator_save_oracle.h"
```

This is the key boundary to preserve: the SDK header is public; fixture and oracle are consumer-owned test sources. The existing session dispatches separate fixture, writer, failed-writer, and restorer modes (`tests/nesturbator_session.c:2863-2884`). Carry the actual real-profile input/A/V assertions and fresh-process save sequence over that installed boundary.

**Bounded fresh-process and scratch cleanup pattern** (`cmake/ExpectNesturbatorSaveRestart.cmake:11-35,71-85,87-103`):

```cmake
string(RANDOM LENGTH 16 ALPHABET 0123456789abcdef save_suffix)
set(save_scratch_dir "${CMAKE_CURRENT_BINARY_DIR}/nesturbator-save-${save_suffix}")
file(MAKE_DIRECTORY "${save_scratch_dir}")
macro(fail_save_test failure_message)
  file(REMOVE_RECURSE "${save_scratch_dir}")
  message(FATAL_ERROR "${failure_message}")
endmacro()
```

The current driver separately invokes writer and restorer processes with timeouts and checks their exact result markers. Retain bounded child processes and cleanup diagnostics. Add the relocation step in a driver that stages outside the checkout, moves the whole prefix, and makes original checkout/build/staging paths unavailable during consumer configure, build, and run; the current save driver is not itself proof of relocation.

`relocate-consumer.sh` is a proposed role-match, not an established project script. Use cleanup-safe restoration for any temporarily unavailable path, including handled failures. If there is no robust macOS mechanism for interrupt-safe unavailability, record that as a concrete acceptance blocker rather than weakening the relocation condition.

### Required-result validation, identity reporting, and canonical route

**Files:** `CMakeLists.txt`, `scripts/check.sh`  
**Analogs:** `CMakeLists.txt`, `scripts/check.sh`, `cmake/CheckWorkflow.cmake` (tracked)

Keep CMake's required manifest and CTest/JUnit route as the sole local/CI execution path. Extend the root manifest with the installed consumer and conformance checks, then update the script's expected manifest and marker checks together. Keep report applicability (`required`, `advisory`, `unsupported`) separate from outcome (`passed`, `failed`, `skipped`, `cancelled`, `missing`); required rows need fresh evidence of registration, enablement, execution, and expected proof. A required skip, cancellation, disabled/missing test, absent report, or absent marker must fail the canonical route. Advisory/unsupported rows stay visible without being called passes.

**Manifest and test registration pattern** (`CMakeLists.txt:11-20,90-110`):

```cmake
set(_required_tests "${CMAKE_BINARY_DIR}/required-tests.txt")
set(_required_targets "${CMAKE_BINARY_DIR}/required-targets.txt")
file(WRITE "${_required_tests}" "")
file(WRITE "${_required_targets}" "libfuturo\n")

function(add_required_consumer_test test_name target_name)
  add_test(NAME "${test_name}" COMMAND "$<TARGET_FILE:${target_name}>" ${ARGN})
  set_tests_properties("${test_name}" PROPERTIES TIMEOUT 30)
  file(APPEND "${_required_tests}" "${test_name}\n")
  file(APPEND "${_required_targets}" "${target_name}\n")
endfunction()
```

The external consumer has a separate CMake configure/build, so make its tests and artifacts explicit in the root required manifest rather than silently treating successful target installation as proof.

**Manifest reconciliation and result evidence** (`scripts/check.sh:158-203,205-234`):

```bash
EXPECTED_REQUIRED_TESTS=(
  synthetic_tracer
  synthetic_session
  nesturbator_session
  nesturbator_save_restart
)
for test_name in "${EXPECTED_REQUIRED_TESTS[@]}"; do
  if ! printf '%s\n' "${REQUIRED_TESTS[@]}" | grep -Fqx "$test_name"; then
    printf 'error: canonical required test is not registered: %s\n' "$test_name" >&2
    exit 3
  fi
done
```

The existing route also checks CTest discoverability, nonempty JUnit/log outputs, sanitizer diagnostics, every required pass line, and exact real-core evidence markers (`scripts/check.sh:197-280`). Extend rather than duplicate this validation. A thin helper is optional; there is no existing separate result-aggregator module. CTest JSON-v1 is the research-recommended structured inventory input; preserve process timeout/signal/exit facts for cancellation mapping rather than inferring cancellation from JUnit alone.

Record full source commit plus worktree state, upstream origin/commit, selected toolchain/profile, fixture identity, sorted relative public artifact SHA-256 values, consumer digest, and result references. `CMakeLists.txt:23-47` already captures a shortened commit and dirty suffix; extend the evidence report to the full identity without putting local absolute paths, credentials, or raw save bytes in the record. The report is evidence for tested bytes, not authenticity.

The tracked `cmake/CheckWorkflow.cmake:79-84,147-152` checks that the existing workflow's sole run command remains `./scripts/check.sh`. Preserve that canonical invocation. This phase does not dispatch or retry hosted CI; no workflow edit is needed for the local manifest changes.

### Developer documentation

**File:** `docs/development.md`  
**Analog:** `docs/development.md` (tracked)

Keep the same compact format for prerequisites, one canonical command, what it builds/runs, and exact evidence boundaries. Update the required-check list when adding entries: the current prose says nine modes (`docs/development.md:44-56`) while `scripts/check.sh:171-182` has ten names, including `nesturbator_save_restart`. Document the relocated external consumer, report location/schema, tested macOS arm64 profile, and limits of the evidence; do not imply other platforms, authenticity, or hosted execution.

**Current command and evidence summary** (`docs/development.md:22-42`):

````markdown
Run this command from the checkout root:

```sh
./scripts/check.sh
```

It configures a Debug build for arm64 using the Clang and SDK selected by
`xcrun`, builds the project's required targets, and runs every required CTest.
````

Keep that command as the developer-facing entry point and describe exactly which installed-consumer artifacts and identity report it emits.

## Shared Patterns

### Public consumer seam

**Sources:** `include/libfuturo/libfuturo.h:74-88`, `tests/nesturbator_session.c:14-17`  
Use the public header and declared target from consumer code; keep fixture/oracle sources consumer-owned. No private header, source-tree include path, or original checkout path should leak into the installed consumer.

### Stable, actionable failures

**Sources:** `tests/nesturbator_session.c:191-198`, `cmake/ExpectNesturbatorOracleFailure.cmake:33-53`  
Name the failed obligation and mismatch in the assertion diagnostic, then have the negative harness require that exact failure. Keep positive behavior and calibration as separate evidence.

### Bounded process/file work

**Sources:** `cmake/ExpectNesturbatorSaveRestart.cmake:11-35,71-103`  
Use unique scratch directories, explicit per-process timeouts, and cleanup on every handled failure path. The relocation proof also needs a cleanup-safe restoration mechanism for temporarily hidden original paths.

### One required-result route

**Sources:** `CMakeLists.txt:11-20`, `scripts/check.sh:171-234`  
Register required tests/targets in CMake, reconcile with the script's expected manifest, then validate both execution output and expected markers. Keep the current project CI entry point on `./scripts/check.sh`; do not trigger hosted CI under this phase.

### Profile values stay in profile docs

**Sources:** `docs/nesturbator-profile.md:41-55,73-101`, `docs/synthetic-profile.md:101-103`  
The new shared baseline links to profile-specific tables instead of re-stating their numeric and core-specific rules.

## No Analog Found

| File/Concern | Role | Data Flow | Reason |
|---|---|---|---|
| `cmake/libfuturoConfig.cmake.in` | config | request-response | No installed/exported libfuturo package Config exists yet. |
| `docs/contract.md` | documentation | transform | Existing docs are profile-specific; none is the shared normative baseline with stable obligation IDs. |
| `tests/installed-consumer/relocate-consumer.sh` | test driver | file-I/O / batch | Existing tests stage scratch/save files but no in-repository test hides original checkout/build/staging paths while proving a moved package. |
| Required-result applicability/outcome aggregation | utility | batch | `scripts/check.sh` rejects missing/non-passing required checks, but there is no structured `required/advisory/unsupported` versus `passed/failed/skipped/cancelled/missing` report model. |

Use the closest analogs above for conventions; treat installed package relocation and result taxonomy as new behaviors that need explicit acceptance assertions.

## Metadata

**Analog search scope:** `CMakeLists.txt`, `cmake/`, `scripts/`, `tests/`, `include/libfuturo/`, `docs/`, and `.github/workflows/` references.  
**Tracked analogs named:** 10.  
**Pattern extraction date:** 2026-11-01.

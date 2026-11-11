# Phase 2: Canonical Native Qualification - Pattern Map

**Mapped:** 2026-11-11  
**Files analyzed:** 5 existing files to extend  
**Analogs found:** 5 / 5

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|---|---|---|---|---|
| `cmake/ValidateMuhtariDocs.cmake` | utility | transform | `cmake/ValidateMuhtariDocs.cmake` | exact |
| `tests/muhtari-api8-docs-contract.cmake` | test | transform | `tests/muhtari-api8-docs-contract.cmake` | exact |
| `tests/muhtari_api8_result_controls.cmake` | test | transform | `tests/muhtari_api8_result_controls.cmake` | exact |
| `docs/muhtari-profile.md` | documentation | transform | `docs/muhtari-profile.md` | exact |
| `README.md` | documentation | transform | `README.md` | exact |

The accepted change is an extension of these tracked files. No new product source, route, CI job, test registration, dependency, or PAL guide is implied.

## Pattern Assignments

### `cmake/ValidateMuhtariDocs.cmake` (utility, transform)

**Analog:** `cmake/ValidateMuhtariDocs.cmake` (tracked; `git ls-files` confirmed).

The checker reads source documents, removes hidden Markdown content, finds a unique visible section heading, truncates claims at the next visible H2, and checks required/forbidden phrases. Extend this existing approach with an independently scoped PAL section while retaining the API 8 NTSC snapshot checks.

**Visible section scope** (lines 308-323):

```cmake
set(_api8_profile_heading "## API 8 `muhtari-ntsc-v2` snapshot qualification")
require_unique_heading("${_profile_rendered}" "${_api8_profile_heading}"
  "API 8 profile section heading" _api8_profile_start)
if(_api8_profile_start EQUAL -1)
  message(FATAL_ERROR
    "Muhtari API 8 documentation contract is missing the scoped profile section")
endif()
string(LENGTH "${_api8_profile_heading}" _api8_profile_heading_length)
math(EXPR _api8_profile_body_start
  "${_api8_profile_start} + ${_api8_profile_heading_length}")
string(SUBSTRING "${_profile_rendered}" ${_api8_profile_body_start} -1
  _api8_profile_body)
markdown_truncate_at_next_h2("${_api8_profile_body}" _api8_profile_section)
string(REPLACE "\r" "" _api8_profile_section "${_api8_profile_section}")
string(REPLACE "\n" " " _api8_profile_section "${_api8_profile_section}")
```

**Required and forbidden claim loop** (lines 500-506):

```cmake
foreach(_claim IN LISTS _api8_profile_claims)
  require_phrase("Muhtari API 8 profile section" "${_api8_profile_section}"
    "${_claim}")
endforeach()
reject_phrase("Muhtari API 8 profile section" "${_api8_profile_section}"
  "Muhtari v0.11.1")
```

Mirror this list-and-loop structure for PAL-specific identity, configuration, output/audio bounds, exact local verification scope, pending Linux/hosted evidence, and unsupported claims. Keep each section's claims confined to its own heading; the existing validator's API 8 claims currently describe NTSC snapshot scope.

### `tests/muhtari-api8-docs-contract.cmake` (test, transform)

**Analog:** `tests/muhtari-api8-docs-contract.cmake` (tracked; `git ls-files` confirmed).

The contract test copies the real docs into a temporary directory, invokes the production validator in CMake script mode, verifies a valid baseline, then makes one targeted mutation per case and checks the failure reason. Extend this mutation style for the PAL heading/claims and overclaim boundaries.

**Baseline invocation** (lines 22-40):

```cmake
copy_document_baseline("${_scratch}/baseline")
execute_process(
  COMMAND "${CMAKE_COMMAND}" "-DROOT=${_scratch}/baseline" -P "${_validator}"
  RESULT_VARIABLE _baseline_result
  OUTPUT_VARIABLE _baseline_stdout
  ERROR_VARIABLE _baseline_stderr
)
if(NOT _baseline_result EQUAL 0 OR
   NOT "${_baseline_stdout}${_baseline_stderr}" MATCHES
      "muhtari_api8_documentation_contract: exact profile, fixture, pending-page route, host custody, and limits verified")
  file(REMOVE_RECURSE "${_scratch}")
  message(FATAL_ERROR
    "muhtari_api8_docs_contract: valid baseline rejected: ${_baseline_stdout}${_baseline_stderr}")
endif()
```

**Mutation call pattern** (lines 258-289):

```cmake
assert_duplicate_heading_rejected(api8
  "## API 8 `muhtari-ntsc-v2` snapshot qualification"
  "This duplicate section falsely claims Muhtari v0.11.1."
  "API 8 profile section heading")
assert_hidden_heading_rejected(api8-code-fence
  "## API 8 `muhtari-ntsc-v2` snapshot qualification"
  "## API 8 `muhtari-ntsc-v2` snapshot qualification"
  "```text" "```"
  "A hidden code sample falsely claims the complete API 8 route passed."
  "API 8 profile section heading")
```

Add PAL cases by reusing these helpers and the validator's actual expected diagnostic. Keep the existing duplicate, hidden Markdown, fence-boundary, indented-heading, and indented-claim checks intact; avoid introducing another checker or runtime dependency.

### `tests/muhtari_api8_result_controls.cmake` (test, transform)

**Analog:** `tests/muhtari_api8_result_controls.cmake` (tracked; `git ls-files` confirmed).

The controls start from positive source/installed smoke evidence, mutate one selected evidence artifact, refresh its digest and report identity, then require the production result validator to reject for a specific reason.

**Artifact mutation pattern** (lines 244-279):

```cmake
function(mutate_artifact name route artifact_name old new hash_key)
  restore_pair()
  assert_baseline("${name}")
  api8_smoke_artifact_path("${_root}" "${route}" "${artifact_name}" _artifact)
  file(READ "${_artifact}" _contents)
  string(REPLACE "${old}" "${new}" _changed "${_contents}")
  if(_changed STREQUAL _contents)
    message(FATAL_ERROR "control ${name} could not find its artifact mutation target")
  endif()
  file(WRITE "${_artifact}" "${_changed}")
  file(SHA256 "${_artifact}" _artifact_hash)
  set(_report_path "${_root}/${route}-route.report")
  file(READ "${_report_path}" _report)
  string(REGEX REPLACE "${hash_key}=sha256:[0-9a-f]+"
    "${hash_key}=sha256:${_artifact_hash}" _report "${_report}")
  if(ARGC GREATER 7)
    set(_normalized_hash_key "${ARGV7}")
    string(SHA256 _normalized_hash "${_changed}")
    string(REGEX REPLACE "${_normalized_hash_key}=sha256:[0-9a-f]+"
      "${_normalized_hash_key}=sha256:${_normalized_hash}" _report "${_report}")
  endif()
  file(WRITE "${_report_path}" "${_report}")
  refresh_report_identity("${route}")
  if(ARGC GREATER 6)
    set(_expected_reason "${ARGV6}")
    api8_validate_pair("${_root}" "${_source_report}" "${_installed_report}"
      api8-smoke _valid _reason)
    if(_valid OR NOT _reason STREQUAL _expected_reason)
      message(FATAL_ERROR
        "control ${name} expected rejection '${_expected_reason}', got valid=${_valid} reason='${_reason}'")
    endif()
    message(STATUS "api8 evidence mutation rejected for intended reason: ${name} (${_reason})")
  else()
    expect_rejected("${name}")
  endif()
endfunction()
```

**Existing generic inventory/JUnit controls** (lines 520-531):

```cmake
mutate_artifact(missing-current-test-registration source ctest_inventory
  "{\"name\":\"muhtari_api8_source_fresh_process\",\"properties\":[{\"name\":\"LABELS\",\"value\":[\"muhtari-api8-smoke\"]}]},"
  "" ctest_inventory_sha256)
```

The suite-level JUnit skip control is separate:

```cmake
mutate_artifact(junit-skipped-current-test installed ctest_junit
  "skipped=\"0\"" "skipped=\"1\"" ctest_junit_sha256)
```

Add direct cases for both PAL CTest IDs in source and installed inventories and for a PAL testcase element whose own `status="run"` becomes skipped/non-run. Preserve the digest refresh and assert the validator's reason for that exact ID. The existing suite-level `skipped` count mutation is generic coverage and does not replace the requested PAL testcase status mutation. Existing PAL report-row/configuration/oracle mutations around lines 480-490 are useful nearby examples, but do not add another route.

### `docs/muhtari-profile.md` (documentation, transform)

**Analog:** `docs/muhtari-profile.md` (tracked; `git ls-files` confirmed).

This is already the authoritative profile guide. Its opening names the profiles and identifies the shared native contract, while the API 8 NTSC section separates exact released-source facts, fixture identity, consumer routes, and pending platform claims. Extend its title and add a distinct API 8 PAL section; retain API 7, NTSC snapshot, browser, and default-off package statements.

**Existing identity and boundary style** (lines 3-8):

```markdown
The API 7 section describes libfuturo's experimental adapter around Muhtari
source commit `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`; the API 8 section
documents its separate exact-pin exception. Both static cores are linked into
the host process. A native core failure can affect its host; neither profile
makes a crash-containment claim.
```

**Existing API 8 evidence structure** (lines 174-195):

```markdown
## API 8 `muhtari-ntsc-v2` snapshot qualification

The selected API 8 qualification uses released Muhtari v0.12.0 at source
commit `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a`. It reports API revision 8,
ABI revision 1, behavior revision 6, and native state format 1. The sole
selected effective configuration is `muhtari-ntsc-battery-diagnostic`, with
effective options `none`. Content is limited to the existing project-generated
HSC/SaveKey fixture in the [snapshot fixture record](muhtari-snapshot-fixture.md):
16,512 A78 bytes with SHA-256
`136cbead3da4bde24ea23acf36eb8daacced88074bbe021888aa4e17d987195e`, and a
load-reported `muhtari-battery-v1` extent of 34,816 bytes (2,048 HSC bytes
followed by 32,768 SaveKey bytes). Snapshot capability, size, capture, and
restore are unsupported for the API 7 profile, the API 8 default selector,
and other content/configurations outside this exact selection.

The selected native environments are Ubuntu 24.04 Linux/x86_64 and a separate
macOS arm64 API 8 route. The source-build consumer and relocated installed
consumer are separate results; each must identify the exact core libraries,
consumer executable, fixture, profile, configuration, checkpoint, and target
it exercised. The API 7/default-off macOS regression remains separate and is
run with `./scripts/check.sh`.
```

The PAL section must carry its own exact claims: `muhtari-pal-v1`, `muhtari-pal-joystick-default`, 320x292 INDEX8, 3,546,894/71,051 fps, 48,000/1 Hz mono S16, 962-sample capacity and observed startup/steady sequence; generated fixture and source/installed consumer evidence; macOS arm64-only local verification; Linux/x86_64 and hosted pending; snapshots and media copy/import unsupported. Do not imply hardware calibration, pixel aspect ratio, retail-game compatibility, or broad platform support.

### `README.md` (documentation, transform)

**Analog:** `README.md` (tracked; `git ls-files` confirmed).

The README keeps a short user-facing summary, points readers to the authoritative detailed guide, and describes the default-off optional package. Update the real-core profile summary to mention the new PAL profile without copying the guide's detailed evidence table or changing the package statement.

**Summary style** (lines 3-8):

```markdown
libfuturo is an experimental C interface for integrating console emulator cores
with hosts. Its public C examples cover the deterministic `synthetic-v1`
profile and two pinned real-core profiles: Nesturbator for NES and the optional
`muhtari-ntsc-v1` Atari 7800 joystick session. The synthetic profile is a
conformance fixture; it does not emulate console hardware or qualify hardware
accuracy. Muhtari remains disabled in the base SDK unless a consumer opts in.
```

## Shared Patterns

### Scope documentation claims to a rendered section

**Source:** `cmake/ValidateMuhtariDocs.cmake` lines 308-323 and 455-506; `tests/muhtari-api8-docs-contract.cmake` lines 258-289.  
**Apply to:** PAL guide validator and its contract mutations.

Find exactly one visible heading, bound checks to that heading's body up to the next H2, then assert required and forbidden claims. Mutation tests should hide, duplicate, or move claims and assert a specific rejection.

### Make evidence mutations fail for the intended validator branch

**Source:** `tests/muhtari_api8_result_controls.cmake` lines 244-279 and 520-531.  
**Apply to:** PAL source/installed registration and JUnit mutation cases.

Start from a valid pair, alter only the target evidence, refresh its digest/identity, and assert the exact expected refusal. A passing PAL result row alone does not prove the PAL test is registered and executed.

### Keep the guide authoritative and the README concise

**Source:** `docs/muhtari-profile.md` lines 1-8, 174-195; `README.md` lines 3-8.  
**Apply to:** Both public documentation edits.

Put precise profile values and limits in the existing guide; let README summarize the available real-core profiles and link to that guide. Keep claims scoped to the evidence actually available.

## No Analog Found

None. The required files already exist and are tracked source files. No new product code, route, workflow, test registration, or standalone guide is in the accepted scope.

## Metadata

**Analog search scope:** `cmake/`, `tests/`, `docs/`, `README.md`; phase `02-CONTEXT.md` and `02-RESEARCH.md`.  
**Files scanned:** 5 relevant existing source/documentation files, plus phase context and research.  
**Tracked-source gate:** All five named analogs returned non-empty results from `git ls-files -- <path>`.  
**Pattern extraction date:** 2026-11-11

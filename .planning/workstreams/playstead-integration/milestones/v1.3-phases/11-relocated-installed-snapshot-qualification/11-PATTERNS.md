# Phase 11: Relocated Installed Snapshot Qualification - Pattern Map

**Mapped:** 2026-11-17  
**Files analyzed:** 9 likely changed/new files  
**Analogs found:** 9 / 9

All existing analogs below were confirmed with `git ls-files`; none are ignored runtime mirrors. No files under `.codex/skills/` or `.agents/skills/` were present. The exact support-record filename remains a planner choice; the candidate below follows the approved route-specific scope.

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|---|---|---|---|---|
| `tests/installed-consumer/CMakeLists.txt` | test/config | batch | same file: installed CTest registrations, especially `gabbaboy_installed_save_restart`; `muhtari_api8_installed_fresh_process` | exact role; near-exact flow |
| `tests/installed-consumer/relocate-gabbaboy.sh` | test harness / utility | file-I/O, subprocess batch | same file: relocation, path-deny and report assembly | exact |
| `cmake/ValidateGabbaBoyResults.cmake` | test / evidence validator | batch, file-I/O | same file: per-route expected tests, markers, identity and artifact checks | exact |
| `CMakeLists.txt` | config / test registration | batch | same file: `gabbaboy_installed_consumer` outer relocation test and `contract_traceability` | exact |
| `scripts/check.sh` | utility / test-result gate | batch | same file: canonical output-marker inventory | exact |
| `cmake/CheckContract.cmake` | test / documentation validator | batch, file-I/O | same file: support-record allowlist, required text and installed-count consistency | exact |
| `docs/contract.md` | documentation | static reference | same file: snapshot ownership, compatibility, fresh-process and durability limits | exact |
| `docs/gabbaboy-profile.md` | documentation | static reference | same file: “Optional DMG MBC1 snapshots” profile section | exact |
| `docs/support/gabbaboy-dmg-mbc1-snapshot.md` (candidate new path) | documentation | static reference | `docs/support/gabbaboy-dmg-mbc5-battery.md` | role-match; same family, different route |

The support supervisor and `tests/installed-consumer/gabbaboy_session.c` are reused unchanged; the supervisor is copied into the relocated test source, while the consumer dispatcher already exposes `--snapshot-save-producer`, `--snapshot-save-restorer`, and `--snapshot-save-oracle-negative` (lines 8213-8221).

## Pattern Assignments

### `tests/installed-consumer/CMakeLists.txt` (test/config, batch)

**Analog:** `tests/installed-consumer/CMakeLists.txt`, with the installed package resolution at lines 149-155 and the route registrations at lines 403-451. The relocated consumer is deliberately linked to the imported package target. Keep C17, the route-specific compile definition, explicit CTest marker, and timeout conventions.

The installed consumer target is created from `gabbaboy_session.c` and linked to `libfuturo::libfuturo` at lines 403-416. Follow that target with this existing installed supervisor registration (lines 435-451):

```cmake
add_test(NAME gabbaboy_installed_save_restart
  COMMAND "${CMAKE_COMMAND}"
    "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_installed_consumer>"
    -P "${CMAKE_CURRENT_SOURCE_DIR}/ExpectGabbaBoySaveRestart.cmake")
set_tests_properties(gabbaboy_installed_save_restart PROPERTIES
  PASS_REGULAR_EXPRESSION
    "gabbaboy_source_save_restart: fixture-digest=sha256:6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass"
  TIMEOUT 90)
```

The existing installed battery-save supervisor registration is the closest route-specific shape (lines 435-451): invoke CMake with `-DGABBABOY_SESSION_EXE=$<TARGET_FILE:...>`, use `-P` for the staged supervisor, assert its semantic marker, and set a bounded timeout. The additional installed snapshot/save tests should follow that shape while passing the snapshot/save supervisor and retaining separate positive and oracle-control evidence. For an installed journey with a distinct producer/restorer, the sibling registration at lines 834-855 also shows the established two-test positive/control split and explicit environment/time limits.

**Package lookup pattern** (lines 149-155):

```cmake
find_package(libfuturo CONFIG REQUIRED
  PATHS "${_expected_prefix}/lib/cmake/libfuturo"
  NO_DEFAULT_PATH
)
if(NOT TARGET libfuturo::libfuturo OR NOT TARGET nesturbator::nesturbator)
  message(FATAL_ERROR "installed package did not provide both declared targets")
endif()
```

Preserve the moved-prefix-only lookup and imported `libfuturo::libfuturo` link; never build the installed consumer against a checkout/build-tree target.

---

### `tests/installed-consumer/relocate-gabbaboy.sh` (test harness, file-I/O and subprocess batch)

**Analog:** same file, lines 123-179 (scratch path and child sandbox setup), 229-279 (stage and move the package/source inputs), 394-448 (downstream configure/test invocation), and 638-735 (report validation and completion marker). The Phase 11 extension belongs in this existing path. Preserve its temporary-worktree cleanup, child-process isolation and failure diagnostics; add the original stage-prefix denial and its evidence there. The project workflow requires per-process denial and prohibits permission changes to the shared checkout/build tree.

**Report identity pattern** (lines 459-475):

```sh
core_archive_sha=$(shasum -a 256 "$moved_prefix/lib/libgabbaboy_core.a" | awk '{print $1}')
libfuturo_archive_sha=$(shasum -a 256 "$moved_prefix/lib/liblibfuturo.a" | awk '{print $1}')
printf 'format=libfuturo-gabbaboy-installed-route-v1\nrun_id=%s\n' \
  "$run_id" > "$report_tmp"
printf 'source_commit=%s\nsource_worktree_fingerprint=sha256:%s\n' \
  "$source_commit" "$source_worktree" >> "$report_tmp"
printf 'core_origin=%s\ncore_version=0.3.0\ncore_revision=%s\n' \
  "$core_origin" "$core_revision" >> "$report_tmp"
printf 'profile=gabbaboy-dmg-v1\nconfiguration=gabbaboy-dmg-default\n' \
  >> "$report_tmp"
```

Reuse the report’s key/value identity style. Extend it with exact staged package/archive/config, generated fixture and installed executable/test-result identities, plus an explicit three-path isolation result. Hashes establish byte identity, not authenticity. The current report lists checkout/build only; the Phase 11 result must include the original staging path as well.

---

### `cmake/ExpectGabbaBoySnapshotSaveRestart.cmake` (test supervisor, request-response and file-I/O)

**Analog:** same tracked file; use as-is and copy it into the staged consumer source as needed. `tests/installed-consumer/gabbaboy_session.c` already dispatches the three needed modes (lines 8213-8221), so preserve the existing public consumer behavior and independent literals rather than duplicating it.

**Bounded fresh-process invocation** (lines 219-225, 320-327):

```cmake
execute_process(
  COMMAND "${GABBABOY_SESSION_EXE}" --snapshot-save-producer
    "${snapshot_save_checkpoint}" "${snapshot_save_storage}"
  RESULT_VARIABLE producer_result
  OUTPUT_VARIABLE producer_stdout
  ERROR_VARIABLE producer_stderr
  TIMEOUT 20
)

execute_process(
  COMMAND "${GABBABOY_SESSION_EXE}" --snapshot-save-restorer
    "${snapshot_save_checkpoint}" "${snapshot_save_path}"
  RESULT_VARIABLE restorer_result
  OUTPUT_VARIABLE restorer_stdout
  ERROR_VARIABLE restorer_stderr
  TIMEOUT 20
)
```

The supervisor uses separate child launches and validates distinct PIDs, fixture digest, one exact result marker, R3 preservation, explicit successful replacement, and literal continuation (lines 338-379). Its wrong-oracle controls require ordinary mismatch exit, exactly one class-specific marker, and no positive producer/restorer marker (lines 283-317; 51-126). Keep that fail-closed behavior when the supervisor is called from installed CTest.

---

### `cmake/ValidateGabbaBoyResults.cmake` (test/evidence validator, batch and file-I/O)

**Analog:** same file. Source-route expected test names and semantic markers already include the snapshot/save journey and its oracle controls (lines 571-617). The installed-route list and markers at lines 650-708 show the matching insertion point; add installed entries there rather than creating a parallel validator. The validator also compares expected test count, each result marker, the report, JUnit, CTest inventory, executable/package identities and result hashes.

**Fail-closed test-count pattern** (lines 812-819):

```cmake
gabbaboy_expected_tests("${route}" _tests _markers _result_key)
gabbaboy_unique_value("${_report}" test_count _test_count _count_unique)
list(LENGTH _tests _expected_count)
if(NOT _count_unique OR NOT "${_test_count}" STREQUAL "${_expected_count}")
  set(_ok FALSE)
  set(_reason "${route}-test-count-mismatch")
endif()
```

**Current installed isolation contract** (lines 795-809):

```cmake
if(_ok AND route STREQUAL "installed")
  foreach(_spec IN ITEMS
      "consumer_stage_exit|0" "consumer_stage_signal|none"
      "consumer_stage_timed_out|no"
      "isolation_stage|gabbaboy-downstream checked_paths=checkout,build availability=unavailable,unavailable result=passed")
    ...
  endforeach()
endif()
```

Extend this same required-field contract to the original stage path and exact installed snapshot/save markers. Missing, duplicated, skipped, failed or mismatched entries must remain invalid.

---

### `CMakeLists.txt` (config/test registration, batch)

**Analog:** same file. The outer installed relocation CTest and its required result inventory are registered together (lines 1170-1180); the contract checker is registered as a required bounded test at lines 2004-2010.

```cmake
add_test(NAME gabbaboy_installed_consumer
  COMMAND /bin/sh
    "${CMAKE_CURRENT_SOURCE_DIR}/tests/installed-consumer/relocate-gabbaboy.sh"
    "${CMAKE_BINARY_DIR}")
file(APPEND "${_required_tests}" "gabbaboy_installed_consumer\n")
set_tests_properties(gabbaboy_installed_consumer PROPERTIES
  LABELS "gabbaboy-installed"
  PASS_REGULAR_EXPRESSION
    "gabbaboy_installed_consumer: route=installed tests=27 result=pass"
  TIMEOUT 1200
  RUN_SERIAL TRUE)
```

Synchronize any installed test-count/marker changes with the relocation report, `scripts/check.sh`, and `cmake/CheckContract.cmake`. Preserve explicit timeouts and serial execution for the long relocation route.

---

### `scripts/check.sh` (utility/test-result gate, batch)

**Analog:** same file, lines 835-867. It preserves the canonical source result markers and the outer installed-consumer marker used to summarize the required check run. Keep literal marker checks and count synchronized with the actual installed CTest inventory; a source pass alone cannot stand in for installed evidence.

```text
gabbaboy_source_snapshot_save_restart|gabbaboy_source_snapshot_save_restart: ... continuation=literal result=pass
gabbaboy_source_snapshot_save_oracle_controls|gabbaboy_source_snapshot_save_oracle_controls: ... ordinary-mismatch=1 positive-markers=absent result=pass
...
gabbaboy_installed_consumer|gabbaboy_installed_consumer: route=installed tests=27 result=pass
```

The installed test details belong in the relocation route report and `ValidateGabbaBoyResults.cmake`; keep the canonical checker’s scope understandable rather than treating the source marker as installed acceptance.

---

### `cmake/CheckContract.cmake` (test/documentation validator, batch and file-I/O)

**Analog:** same file, lines 85-105 (required GabbaBoy reference paths), 215-225 (support-record text obligations), 255-278 (cross-file CTest inventory consistency), and 373-404 (snapshot-contract obligations). Add the new MBC1 support path and required exact-route/exclusion text using these established `require_file` / `require_text` patterns; update the synchronized count assertion when the installed CTest count changes.

```cmake
foreach(_obligation IN ITEMS
    "gabbaboy-dmg-mbc5-battery-v1"
    "32 KiB"
    "Apache-2.0"
    "before any positive guest advancement"
    "macOS arm64"
    "pre-rename recovery only"
    "other MBC5 geometries")
  require_text("docs/support/gabbaboy-dmg-mbc5-battery.md" "${_obligation}"
    "GabbaBoy MBC5 support record ${_obligation}")
endforeach()
```

Use separate requirements for the new MBC1 snapshot record rather than widening or reusing the existing MBC5 support record obligations.

---

### `docs/contract.md` (documentation, static reference)

**Analog:** same file, LC-SNAPSHOT sections at lines 182-256 and 293-304. The contract states caller ownership and non-retention, exact compatibility identity, scope of qualified fresh-process exceptions, host ownership of checkpoint/save bytes and acknowledgment, and orderly-exit limits. Add the route-specific exception alongside those rules; keep the persistence and portability boundaries explicit.

```text
Snapshot capability is discovered through `lf_get_capability` with the
selected profile ID and the profile's configuration selector. A consumer MUST
check this capability before relying on the experimental operations.
Snapshot bytes are opaque, caller-owned spans. The library MUST
NOT retain either span after its call.
...
Both fresh-process exceptions cover orderly close and exit only; they do not establish abrupt-termination, crash, `fsync`, power-loss, or uncertain post-rename recovery. Other builds, cores, profiles, layouts, targets, and architectures do not inherit either exception.
```

---

### `docs/gabbaboy-profile.md` (documentation, static reference)

**Analog:** same file, “Optional DMG MBC1 snapshots” section at lines 130-146. It already bounds the accepted cartridge topology, optional/default-off status, caller-owned snapshot storage, and build/profile/content identity. Replace the lines saying the fresh-process journey and relocated consumer remain future work only after the corresponding installed evidence passes; retain the exact route and target limitations.

```text
The selected snapshot route has local source-consumer qualification on macOS
arm64 using the generated fixture. This source-only result does not qualify a
fresh-process snapshot/save journey or a relocated installed snapshot
consumer; those acceptance boundaries remain for later phase work.
```

---

### `docs/support/gabbaboy-dmg-mbc1-snapshot.md` (documentation, static reference)

**Analog:** `docs/support/gabbaboy-dmg-mbc5-battery.md`, lines 1-63. Reuse its concise sections for selected fixture/provenance, host-owned persistence, evidence, and explicit limits. Substitute only the Phase 11 MBC1 snapshot route: exact generated DMG MBC1 type `$03`, 32 KiB/8 KiB, API and behavior revisions, pinned GabbaBoy source/build, installed package and local Darwin/arm64 evidence. State the orderly fresh-process boundary, caller ownership, and exclusions. This is an SDK route record; do not imply Playstead cutover, mGBA interchange, broad GB compatibility, stable portable snapshots, or crash/power-loss durability.

**Fixture and source/license pattern** (lines 8-26): document that the fixture is project-authored/generated, report its literal size and digest, and identify upstream source revision separately. **Host ownership pattern** (lines 28-44): state that the host owns checkpoint/save paths and durable revision acknowledgment. **Evidence/limits pattern** (lines 46-59): bind the statement to exact executed routes and list non-claims.

```text
The host validates its record's schema and integrity, content digest, profile
and configuration, media identity, extent, and payload before import. In a
fresh process it loads the same selected content, calls `lf_import_media`
before any positive guest advancement, then checks restored progress and a
second independent checkpoint. The host owns replacement and acknowledgment.
```

## Shared Patterns

### Exact installed dependency and path isolation

**Sources:** `tests/installed-consumer/CMakeLists.txt:149-155`; `tests/installed-consumer/relocate-gabbaboy.sh:143-179,229-279,394-423`; `cmake/ValidateGabbaBoyResults.cmake:795-809`.

Configure downstream using the moved `EXPECTED_INSTALL_PREFIX`, disable ambient package resolution, and link only the imported installed target. The wrapper uses a per-process macOS deny policy; extend its checked path list to checkout, build, and the original staging prefix, and provide a scratch sentinel so staging denial means policy-denied rather than simply absent. Do not change shared checkout/build permissions. Keep that OS process boundary distinct from any claim about core sandboxing or crash isolation.

### Fail-closed evidence

**Sources:** `cmake/ExpectGabbaBoySnapshotSaveRestart.cmake:51-126,219-225,283-384`; `cmake/ValidateGabbaBoyResults.cmake:571-617,650-819,861-919`.

The supervisor requires the exact fixture digest, different producer/restorer PIDs, a single semantic marker, ordinary class-specific mismatch exits, and no positive marker during wrong-oracle runs. The report validator binds expected test names and markers to reports, CTest inventory/JUnit, files and artifact hashes. Carry the same contract to installed results; missing/skipped/failed/substituted evidence is not a pass.

### Public ownership and compatibility boundary

**Sources:** `docs/contract.md:182-256,293-304`; `docs/support/gabbaboy-dmg-mbc5-battery.md:28-59`.

Keep machine snapshot bytes opaque and caller-owned. Describe host-managed durable saves and revision acknowledgments separately. Fresh-process wording applies only to the exact selected route after orderly close/exit; digest identity is not authenticity, portability, crash durability, core isolation or Playstead adoption.

## No Analog Found

None. The new MBC1 route record has a same-family MBC5 support-record analog, but it must be a separate record so the existing MBC5 claims remain unchanged.

## Metadata

**Analog search scope:** `tests/installed-consumer/`, `cmake/`, root `CMakeLists.txt`, `scripts/`, and `docs/`.  
**Files scanned:** 11 tracked analog/source files plus phase CONTEXT.md, RESEARCH.md and workflow guidance.  
**Tracked-source check:** all named existing analogs returned non-empty results from `git ls-files -- <path>`.  
**Pattern extraction date:** 2026-11-17

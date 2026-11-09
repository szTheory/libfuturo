# Phase 15: Muhtari API 8 Battery-Backed Fresh-Process Snapshot Proof - Research

**Researched:** 2026-11-08
**Domain:** CMake native-core integration, opaque machine snapshots, host-managed battery saves
**Confidence:** MEDIUM

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

### API 8 profile and package identity
- **D-01:** Keep `muhtari-ntsc-v1` bound to API 7 and add opt-in `muhtari-ntsc-v2` for Muhtari v0.11.1 at source `d58f125297c4d63a7a8108112a5eafff6f53a76a` (API 8, ABI 1, behavior revision 6, native state format 1). Keep `muhtari-ntsc-battery-diagnostic` as the selected effective configuration. Do not silently replace or requalify API 7.
- **D-02:** Add an explicit API selector, recommended as `LIBFUTURO_MUHTARI_API_REVISION` with API 7 remaining the existing/default selection. Build API 8 in its own build tree and install prefix. Keep the logical imported targets `libfuturo::libfuturo` and `muhtari::muhtari`; do not add side-by-side namespaced variants for this one-profile proof. The installed LibFuturo package must report the selected Muhtari API revision and pinned source/version, and consumers must verify the resolved config and archives live under the expected prefix. Do not treat target names alone as package identity.
- **D-03:** Preserve the default-off base install and API 7 test path. API 8 is explicitly opted in and independently identified by profile, API revision, exact source pin, package/build identity, and result evidence. API/ABI and snapshot-format stability remain unpromised.

### Generated fixture and replay
- **D-04:** Use a project-generated A78 fixture with the selected NTSC HSC plus SaveKey topology and a literal oracle for the entire 34,816-byte active battery span. Do not add upstream ROM bytes or a runtime dependency.
- **D-05:** Prefer to capture a pending SaveKey page write at a deterministic public frame boundary, so the snapshot covers the pending transaction as well as battery bytes. The upstream API 8 test suggests SaveKey address 3, value `0x5A`, aggregate offset 2051 as a candidate; verify those literals against the project-generated fixture before fixing the oracle. Process A captures R2 while the page is pending, advances until it publishes and commits the host-selected R3 save. Fresh B imports R3 before positive guest work, restores the pending snapshot to R2, preserves the host R3 file/acknowledgment through restore and a controlled pre-rename commit failure, then publishes the pending page and checks independent literal continuation. Use only B-local generation comparisons. First establish the frame boundary through public calls; if it is unstable, use stable completed-write checkpoints and explicitly leave pending-page behavior unclaimed. Do not inspect private Muhtari state to qualify the public route.

### Snapshot, save custody, and proof boundaries
- **D-06:** Reuse the public `lf_*` snapshot contract and project-owned identity/hash helpers. Validate exact LibFuturo and Muhtari builds, API/ABI/behavior/state-format versions, profile, effective options/configuration, content digest, and exact extents before native restore. SHA-256/CRC checks establish identity/corruption detection, not authentication. Keep the native envelope internal and exact-build scoped; do not add portability or stable-format promises.
- **D-07:** Cover envelope/preflight refusals and at least one checksum-valid native semantic-invalid state as distinct fault classes. Each refusal must leave B's independent continuation, full battery span, B-local generation, and exact host-selected save/acknowledgment unchanged. The host owns checkpoint/save files, staging, commit decisions, reopen/readback, and durable acknowledgments. Only a verified explicit host commit may change the selected acknowledgment.
- **D-08:** Run one shared public-consumer behavior suite as distinct source and relocated installed artifact-bound routes. Each route gets its own A/B processes and records its actual core/package, executable, fixture, checkpoint, and report identities. Do not substitute a source run for installed proof or duplicate the full oracle matrix when a shared suite can exercise both routes.

### Automated verification and CI
- **D-09:** Register API 8 behavior checks in a dedicated API 8 local configure/build/test route, separate from the existing API 7 canonical build. The agent runs the complete useful local checks and closes automated coverage without asking the maintainer to repeat test results as UAT. No hosted CI run or CI workflow change is part of this milestone's approved scope. Do not infer an efficiency bottleneck without timing evidence; when a future CI run is in scope, inspect critical-path timings and retain distinct coverage while removing only evidenced duplicate toil.
- **D-10:** Prefer existing CMake/CTest, C17, generated fixtures, installed-consumer, process-supervisor, and SHA-256 facilities. Add no dependency unless implementation evidence establishes a material need; copied helpers require provenance and maintenance ownership.

### the agent's Discretion
- Choose internal file layout and implementation factoring that fit current adapter and supervisor seams while preserving the decisions above.
- Select the smallest deterministic guest program and literal frame/video/audio oracle after exercising the fixture through public calls.
- If a pending-page public boundary cannot be made stable, use the explicitly documented completed-write fallback and keep the evidence claim narrow.

### Deferred Ideas (OUT OF SCOPE)
- No additional ideas were raised. Crash/power-loss recovery, cross-build portability, other cores/profiles/targets, hardware/browser qualification, release/publication, sibling-project operations, and the separate v1.3 NES gate remain outside this phase.
</user_constraints>

<phase_requirements>
## Phase Requirements

Source: `.planning/workstreams/machine-state/REQUIREMENTS.md` §v1 Requirements.

| ID | Description | Research Support |
|----|-------------|------------------|
| PROFILE-01 | A host can explicitly opt into the separately identified `muhtari-ntsc-v2` profile pinned to Muhtari v0.11.1/source `d58f125297c4d63a7a8108112a5eafff6f53a76a`; it reports API 8, ABI 1, behavior revision 6, and state format 1, while the existing API 7 `muhtari-ntsc-v1` profile and default-off base installation retain their prior behavior and identity. | Separate CMake selector, build/prefix and package metadata; exact runtime version checks. |
| SNAP-18 | A host can query truthful snapshot capability and exact bounded state size for the qualified API 8 profile/configuration, then capture caller-owned snapshot bytes through the public `lf_*` API without advancing guest execution; other profiles remain unsupported unless separately qualified. | API 8 size/save semantics and current public `lf_*` dispatch seams. |
| SNAP-19 | A cross-process checkpoint is accepted only when its envelope matches the exact LibFuturo and Muhtari builds, API/ABI/behavior/state-format versions, profile, effective configuration/options, loaded-content digest, and declared extents. The LibFuturo envelope is checked before native restore; a per-instance generation or load epoch is not cross-process identity. | Existing envelope pattern plus API 8 effective-state identity; instance epoch is receiver-local. |
| SNAP-20 | Through both public consumer routes, Process A can capture machine state at battery payload R2, later commit a distinct host-selected payload R3, successfully close the host-managed checkpoint, and exit orderly; a fresh Process B reopens the checkpoint, loads the exact matching profile/configuration/content/build, validates and imports R3 before positive guest work, and restores the captured machine state. | One shared consumer suite with independent artifact-bound A/B routes. |
| SNAP-21 | Successful Process B restore reproduces independent literal frame, video, audio, and full battery-span expectations for the selected fixture. Any media-generation check is relative only to Process B's own pre-restore value and follows the qualified profile rule; no source tick count is claimed when Muhtari does not expose one. | Fixture experiment and independent literal oracle; do not synthesize a Muhtari tick count. |
| SNAP-22 | Process B refuses malformed, truncated, corrupt, wrong-build/profile/configuration, wrong-content, and invalid native-state checkpoints before receiver mutation. Each refusal preserves independent continuation, the complete active battery span, Process B's generation value, and the exact host-selected R3 bytes and acknowledgment. | Separate outer preflight and checksum-valid native semantic-invalid cases, each followed by continuation and full-span checks. |
| SAVE-11 | The host-selected R3 file and acknowledgment remain unchanged through snapshot restore and a controlled pre-rename commit failure. A later explicit commit of restored media advances acknowledgment only after exact identity, extent, and payload are reopened and verified. | Host-owned transaction model and existing save staging/readback patterns. |
| QUAL-04 | Source and relocated installed public consumers independently prove the complete API 8 A/B route on local macOS arm64, each bound to its actual core/package, executable, fixture, checkpoint, and report identities. Missing, mismatched, failed, or wrong-oracle evidence cannot qualify the route. | Relocated-prefix adversarial checks plus route-specific A/B reports. |
| DOC-04 | The public contract and Muhtari profile describe the API 8 profile identity, snapshot and battery behavior, host-owned checkpoint/save boundary, restore refusal behavior, and orderly-restart-only evidence limits consistently. | Update both public contract and Muhtari profile from the proven exact route. |
</phase_requirements>

## Summary

Use a validated API selector whose existing/default choice remains API 7, and build API 8 in its own configure tree and install prefix. Keep the existing logical target names, but make the installed package report its Muhtari API revision, version and exact source pin; the moved consumer must confirm both imported archives and package configs resolve inside the intended moved prefix. The current default-off option and API 7 profile are explicit compatibility gates, not incidental outcomes. Local source evidence shows the optional Muhtari option defaults off, the current fetched pin is API 7, and the current profile/snapshot dispatch recognizes only `muhtari-ntsc-v1` while refusing Muhtari snapshots. [VERIFIED: `CMakeLists.txt:12-13`; `cmake/MuhtariProbe.cmake:3-4`; `src/synthetic.c:27-30,303-306,598-631`]

API 8 state bytes are topology-sized and opaque. Query the native size after the exact content/configuration is loaded, envelope those exact bytes with LibFuturo identity and bounds, and require the full exact native extent on restore. Native state includes pending SaveKey protocol state and battery bytes, but excludes host files and durability acknowledgments. The pinned upstream validator checks the complete native envelope and payload before applying state, which makes a checksum-valid semantic-invalid payload an appropriate distinct test fault. [CITED: `https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/docs/embedding.md#portable-state-snapshots`; `https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/src/state.c`]

The pending-write target is plausible but not yet established at a public frame boundary. The pinned native test creates a SaveKey write with private CPU stepping, then tests pending-state restore and later frame-driven publication. Phase execution must check whether a generated ROM can place the write at a deterministic `lf_advance` boundary; if not, use the accepted completed-write fallback and state that pending-page coverage was not achieved. [CITED: `https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/tests/core/test_state.c`]

**Primary recommendation:** Implement the adapter/envelope and shared public A/B consumer around API 8, isolate its build and package route, then run the same source suite and moved installed suite with route-specific artifact/report identities. Keep the separate API 7 canonical check. Do not add a package or hosted CI workflow for this phase.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| API 7/API 8 selection and pinned source | Build / package | — | CMake configure chooses one upstream target set; separate build trees avoid target collisions. |
| Native state size/save/load | API / adapter | Core library | The public `lf_*` calls own LibFuturo identity, bounds and continuation; Muhtari owns exact native serialization and semantic validation. |
| A/B process lifecycle and checkpoint bytes | Test host / supervisor | Public consumer | The host owns files, orderly close/reopen, process identity and route reports. |
| Battery import, selected save and acknowledgment | Test host / supervisor | Adapter media copy/import | The host controls R3 file selection and acknowledgment; restore changes guest machine/media state only. |
| Installed artifact identity | CMake package / consumer | Relocation script | The moved consumer proves package config and linked archives resolve from the moved prefix. |

## Standard Stack

### Core

| Library / tool | Version | Purpose | Why Standard |
|----------------|---------|---------|--------------|
| C | C17 | Existing adapter and consumer implementation | Current project language/standard. `[VERIFIED: CMakeLists.txt:4-6] Quote: “set(CMAKE_C_STANDARD 17) / set(CMAKE_C_STANDARD_REQUIRED ON) / set(CMAKE_C_EXTENSIONS OFF)”` |
| CMake / CTest | 3.25 minimum; current local 4.4.3 | Select, build, export, install and run separate route checks | Existing project stack. `[VERIFIED: CMakeLists.txt:1,8] Quote: “cmake_minimum_required(VERSION 3.25)” and “include(CTest)”` |
| Muhtari | v0.11.1, commit `d58f125297c4d63a7a8108112a5eafff6f53a76a` | API 8 core selected by this proof | Exact accepted upstream pin; adds state APIs. `[CITED: `https://github.com/szTheory/muhtari/tree/d58f125297c4d63a7a8108112a5eafff6f53a76a`]` |
| Existing LibFuturo SHA-256 helper and CMake package/export code | In-repository | Content/build identity and relocatable consumer checks | Avoids a new dependency and preserves established package practices. `[VERIFIED: src/sha256.c; cmake/libfuturoConfig.cmake.in:15-21,153-160] Quote: “Both core package configs are installed beside their archive” and “_libfuturo_validate_colocated_archive(muhtari::muhtari”` |

### Supporting

| Tool / component | Purpose | When to use |
|------------------|---------|-------------|
| Existing CTest route manifests and installed-consumer relocation script | Register source and moved-package checks in the API 8 local route | Keep one committed command for future local requalification; not a hosted CI job in this milestone. `[VERIFIED: CMakeLists.txt:438-444; tests/installed-consumer/CMakeLists.txt:276-288]` |
| Small test-only CRC-32 helper | Recompute the exact pinned native state checksum after a test-only semantic-invalid mutation | Only if required to construct a checksum-valid invalid native payload; keep it out of production/public API and record its algorithm/source/license/owner. `[CITED: pinned tests/core/test_state.c and src/state.c]` |

**Installation:** No new registry package or runtime dependency. Configure with the API 8 selector and dedicated binary/install directories; keep API 7’s existing route. The CMake selector name and API 7 default are locked in CONTEXT. `[VERIFIED: phase 15-CONTEXT.md:17-18] Quote: “Add an explicit API selector, recommended as `LIBFUTURO_MUHTARI_API_REVISION` with API 7 remaining the existing/default selection. Build API 8 in its own build tree and install prefix.”`

### Package Legitimacy Audit

No npm, PyPI or crates package is proposed; the project still fetches the selected Muhtari source as a linked CMake dependency. The API 8 probe should preserve the current checks for exact official origin, exact commit and clean fetched source, and verify the upstream version/API at configure/runtime. `[VERIFIED: cmake/MuhtariProbe.cmake:3-4,39-80] Quote: “set(_muhtari_commit \"d5fd241e3f4d701d73867cc2e465c56a6fe6793d\")”; “set(_muhtari_repository \"https://github.com/szTheory/muhtari.git\")”; “Expected muhtari public origin”; “Expected muhtari ${_muhtari_commit}”; “Pinned muhtari source must be clean, including untracked files”`]

## Architecture Patterns

### Configure and install identity

1. Add and validate `LIBFUTURO_MUHTARI_API_REVISION` with API 7 as the existing/default choice; keep `LIBFUTURO_ENABLE_MUHTARI` default off. Reject unsupported selector values at configure time, and reject selecting API 8 while Muhtari is disabled only if that combination is explicitly documented as invalid. `[VERIFIED: phase 15-CONTEXT.md:17-18] Quote: “LIBFUTURO_MUHTARI_API_REVISION” and “API 7 remaining the existing/default selection.” The current exact option is `[VERIFIED: CMakeLists.txt:12-13] Quote: “option(LIBFUTURO_ENABLE_MUHTARI” and “Build and install the optional Muhtari profile” OFF`].`
2. Select the exact source revision from the selector. At configure time verify origin, full commit, clean tree, declared version and API header; at runtime verify API, ABI, behavior revision and state format before publishing the API 8 profile.
3. Keep the same target names in each independent configure. Use a fresh API 8 build tree and prefix; export package variables for `muhtari` enabled/API revision/source version/full source revision. A consumer must verify `libfuturo::libfuturo` and `muhtari::muhtari` archives and package configs resolve under its expected moved prefix. CMake’s official guidance says installed exports should remain relocatable and avoid absolute build-machine paths. [CITED: `https://cmake.org/cmake/help/latest/guide/importing-exporting/`; `https://cmake.org/cmake/help/latest/command/install.html`]

Current local seams quote the option and logical target names exactly: `[VERIFIED: CMakeLists.txt:12-13,224-240] Quote: “option(LIBFUTURO_ENABLE_MUHTARI”; “Build and install the optional Muhtari profile” OFF”; “add_library(libfuturo STATIC”; “add_library(libfuturo::libfuturo ALIAS libfuturo)”; “target_link_libraries(libfuturo PRIVATE muhtari::muhtari)”`. The upstream API 8 CMake still declares the same library and namespaced alias, so these names cannot distinguish the API by themselves. `[CITED: `https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/CMakeLists.txt#L98-L104`]`

### Snapshot size, capture and restore

- Query `muhtari_state_size` after the successful content load. The extent is topology-dependent and remains fixed until another successful load/destruction. Size/save/load do not advance emulated time, allocate, invoke observers or access files. Save accepts capacity `>=` exact size and writes only that prefix; load requires exact size. `[CITED: pinned `docs/embedding.md` §Portable state snapshots; `include/muhtari.h:79-86`]`
- LibFuturo’s snapshot size is a checked envelope-header extent plus the queried native extent. Store native extent and total extent in fixed-width fields with checked conversions/additions. Re-query on restore and require equality with the expected exact loaded profile extent before passing the native slice to Muhtari. Do not hard-code a native state byte count.
- Bind the outer envelope to LibFuturo build ID, Muhtari source build, API/ABI/behavior/state-format, profile, effective configuration/options, content digest, content extent and exact native/total extents. A receiver-local load epoch can reject stale same-instance restores, but must not become Process A/B identity. Keep continuation fields only when they are LibFuturo-owned; do not add fabricated core ticks.
- Build/validate all outer fields and bounds before the core call. Let the core validate native structure and semantics before it applies state. Publish adapter continuation only after core success. On any refusal verify B’s own continuation, complete media span and generation plus host-selected save and acknowledgment remain exact. This matches the existing contract’s native-first/continuation-second rule. `[CITED: `docs/contract.md#lc-snapshot-03` and `#lc-snapshot-04`]`
- `MUHTST01` native state has its own checksum and effective-machine identity. CRC-32 and SHA-256 detect corruption/identify bytes; neither authenticates an attacker. Never represent this selected exact-build proof as a stable or portable file format. `[CITED: pinned `docs/embedding.md` §Portable state snapshots]`

### One shared A/B consumer across two artifact routes

Build a single public consumer source that accepts capture/restore modes and operates only through installed public `lf_*` declarations. Run it from the source build with the source-linked API 8 archive and from the moved installed consumer with the moved-prefix package. Each run owns separate Process A and B launches and emits a separate route manifest binding the actual executable, LibFuturo archive, Muhtari archive/package, fixture, checkpoint and report. Reuse the process-tree cleanup helper, save-commit implementation and oracle code where they already fit. The existing Nesturbator supervisor hard-codes Nesturbator identity, API/state-format and header offsets; do not make its output or result markers qualify Muhtari. Prefer a small Muhtari supervisor or a narrowly parameterized shared lifecycle helper over copying the full oracle matrix.

For wrong-prefix defense, plant API 7 or stale package paths in the consumer’s competing prefix/redirect search inputs, but force package discovery through the relocated API 8 package path and assert both actual imported archive paths are descendants of that moved prefix. Existing installed-consumer CMake already uses `find_package(... PATHS expected-prefix ... NO_DEFAULT_PATH)` and verifies colocated archives; extend that identity check to Muhtari API/version/source metadata rather than trusting the target names alone. `[VERIFIED: tests/installed-consumer/CMakeLists.txt:80-83,94-98; cmake/libfuturoConfig.cmake.in:134-160] Quote: “find_package(libfuturo CONFIG REQUIRED”; “NO_DEFAULT_PATH”; “function(assert_under_prefix candidate description)”; “set(libfuturo_MUHTARI_ENABLED”; “_libfuturo_validate_colocated_archive(muhtari::muhtari”`.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|------------|-------------|-----|
| Host file persistence, staging, commit/readback and acknowledgment | Core-owned save/checkpoint file API | Existing host consumer transaction seam and supervisor | Host persistence is a separate boundary from machine state and stays host-owned. |
| Native state layout and semantic validation | LibFuturo parser for Muhtari payload fields | `muhtari_state_size/save_state/load_state` with exact envelope preflight | Native bytes are core-owned and versioned; duplicate parsers drift and enlarge attack surface. |
| New build/version namespace | API-specific imported target names | Separate configure trees/prefixes and explicit package metadata | CMake target names are build-global and upstream target/package names are shared. |
| New crypto/checksum package | Extra crypto dependency or authentication claim | Existing project SHA-256 for content/build identity; test-only small CRC32 helper only for checksum-valid semantic-invalid fault injection | Keeps dependencies flat and does not confuse integrity with authenticity. |

**Key insight:** The API 8 API intentionally hides native state fields from ordinary consumers. Production code should envelope and delegate validation, while one exact-pin test-only byte mutation can exercise a native semantic refusal without exposing Muhtari internals or adding a new public API.

## Common Pitfalls

1. **API 8 selected through an API 7 cache/source tree.** API 7 and API 8 define the same logical target/header/archive names. Use a fresh API 8 binary tree and install prefix, and record full API/version/source identity in the package. Confirm API 7 still builds/runs independently.
2. **Wrong-prefix package resolution.** A consumer may find a stale API 7 `muhtariConfig.cmake` or archive with the same target name. Resolve package config from the moved expected prefix, reject package redirects/foreign preloaded targets and assert the real path of both archives under that prefix.
3. **Native size assumed constant.** Query after load and use exact current size. `save_state` accepts larger capacity but writes only its exact prefix; `load_state` requires exact queried length. Keep outer total/native sizes separate and check overflow before pointer arithmetic.
4. **Refusal only tested on a corrupt checksum.** Add two explicit controls: an outer-envelope preflight rejection that cannot reach native load, and an outer-valid/native-CRC-valid but semantically invalid payload that reaches the native validator. The pinned core’s API 8 tests demonstrate this latter fault by modifying a field, re-checksumming, and expecting invalid-state refusal with unchanged media. `[CITED: pinned `tests/core/test_state.c`, especially the semantic invalid/rechecksum assertions]`
5. **Assuming a pending write at a public frame boundary.** Upstream private test setup steps CPU instructions to the stop PC and then asserts pending; public `lf_advance` runs a complete frame. Determine the public boundary with the generated guest. If not repeatable, use completed-write fallback and narrow the claim.
6. **Treating restored R2 as the host’s selected durable save.** The host-selected file/acknowledgment stay R3 while B restores machine/media R2. Import R3 before B’s first positive guest work; only explicit commit plus reopened identity/extent/full-payload check advances the acknowledgment.
7. **Using A output as B’s only oracle.** Commit independent literal battery bytes and independent frame/video/audio values; A’s current output does not define expected values. A full-frame digest may compactly cover video bytes if generated and frozen from an independent checked run; retain a negative wrong-oracle control.
8. **Overclaiming.** Results establish orderly close, process exit, fresh process reopen, exact pin, generated fixture, local macOS arm64 and both selected artifact routes. They do not establish crash/power durability, arbitrary target portability, other core configurations or stable snapshot format.

## Code Examples

The exact upstream native surface is additive API 8; this is the core-facing shape, not a LibFuturo consumer recipe. Query after loading, allocate caller-owned storage, capture without guest advance, and restore using the exact queried extent. `[CITED: `https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/include/muhtari.h#L79-L86`; pinned `docs/embedding.md#portable-state-snapshots`]`

```c
size_t native_bytes = muhtari_state_size(core);
if (native_bytes == 0U) {
  return failure;
}
uint8_t *native = allocate(native_bytes);
if (native == NULL ||
    muhtari_save_state(core, native, native_bytes) != MUHTARI_STATUS_OK) {
  return failure;
}
/* envelope native_bytes with exact LibFuturo/profile/content identity */
/* after outer validation, require exact native_bytes on restore */
muhtari_status status = muhtari_load_state(core, native, native_bytes);
```

The exact upstream declaration/version values are: `[CITED: pinned `include/muhtari.h:12,51-58,79-86`] Quote: “#define MUHTARI_API_VERSION 8”; “uint32_t abi;                /* 1 */”; “uint32_t behaviour_revision”; “uint32_t state_format;       /* 1 */”; “size_t muhtari_state_size(const muhtari *m);”; “muhtari_status muhtari_save_state(const muhtari *m, void *buffer, size_t capacity);”; “muhtari_status muhtari_load_state(muhtari *m, const void *buffer, size_t bytes);”. The pinned v8 API test verifies API 8, ABI 1, behavior revision 6 and state format 1. `[CITED: pinned `tests/api/v8.c:20-37`]`

## State of the Art

| Old approach | Current approach | Impact |
|--------------|------------------|--------|
| API 7 Muhtari profile has no supported snapshot route | API 8 adds topology-sized caller-buffer state APIs plus a native state-format field | Expose snapshot capability only for the exact API 8 qualified profile/configuration; keep API 7 unsupported and unchanged. |
| Core state bytes considered sufficient identity | Host envelope additionally binds exact LibFuturo/core builds, API/ABI/behavior/state format, profile/config/options and content digest/extent | Prevent cross-build, wrong-profile or wrong-content restore from reaching native loader. |
| Guest battery bytes conflated with durable host saves | Machine restore may rewind media, while host selected-save revision and acknowledgment remain host-managed | Keep R2/R3 and receiver-local generation separate; commit only after explicit verified host transaction. |

**Deprecated/outdated:** Treating API 7 as capable of save/load state is unsupported. Do not reuse the existing battery-free or Nesturbator snapshot qualification as evidence for API 8.

## Environment Availability

| Dependency | Required by | Available | Version | Fallback |
|------------|-------------|-----------|---------|----------|
| macOS arm64 | Accepted qualification target | Yes | Darwin arm64 | None for accepted evidence route. |
| CMake / CTest | Configure, build, test and install route | Yes | 4.4.3 | Project requires at least 3.25. |
| Apple Clang | Native build | Yes | 21.0.1 | None needed on this selected host. |
| Git / network | Fetch and verify exact Muhtari source | Yes | Git 2.41.0; exact pinned checkout fetched for research | A cached exact source can support configure only if it passes origin/revision/clean-tree checks. |
| New external test runtime | None | Not required | — | Do not add one. |

The target environment and tool versions were probed during research; no build or test command was run.

## Validation Architecture

### Test Framework

| Property | Value |
|----------|-------|
| Framework | CTest and shell process supervisor already used by the project |
| Config file | Root `CMakeLists.txt`; installed consumer project at `tests/installed-consumer/CMakeLists.txt` |
| API 7 regression command | `./scripts/check.sh` (existing canonical API 7 route) |
| API 8 route command | Add one local `scripts/check-muhtari-api8.sh` wrapper that configures a fresh API 8 build and prefix, builds, then runs its required CTest/relocation matrix. Suggested configure: `cmake -S . -B build/muhtari-api8 -DCMAKE_BUILD_TYPE=Debug -DCMAKE_OSX_ARCHITECTURES=arm64 -DLIBFUTURO_ENABLE_MUHTARI=ON -DLIBFUTURO_MUHTARI_API_REVISION=8 -DCMAKE_INSTALL_PREFIX="$PWD/build/muhtari-api8-prefix"`; then `cmake --build build/muhtari-api8 --parallel` and `ctest --test-dir build/muhtari-api8 --output-on-failure --no-tests=error`. |
| Hosted CI | None in this phase | No hosted run/workflow change is authorized for this phase. |

### Phase Requirements to Test Map

| Requirement | Behavior | Check type | Command / route | Recurring value |
|-------------|----------|------------|-----------------|-----------------|
| PROFILE-01 | Default-off and API 7 identity retained; API 8 selected only by explicit selector and validates exact versions/source. | Configure/package and runtime consumer | Existing API 7 `./scripts/check.sh`; API 8 local script | High: protects exact selector/pin/package identity on future changes. |
| SNAP-18 | Only API 8 profile advertises snapshot; exact size after load; capture does not advance; capacity/buffer refusal preserved. | Public API boundary CTest | API 8 source and installed public consumer | High: direct regression at public consumer boundary. |
| SNAP-19 | Outer exact build/profile/content/extents preflight before native loader; local load epoch not A/B identity. | Fault-injection integration CTest | Shared A/B consumer and supervisor | High: prevents incompatible state reaches native restore. |
| SNAP-20 / SAVE-11 | A captures R2, commits R3 and orderly exits; fresh B imports R3 then restores R2; host ack stays R3 through pre-rename failure and changes only after verified explicit commit. | Fresh-process integration / save transaction | Run source and relocated installed routes separately | High: repeatable cross-process storage boundary. |
| SNAP-21 | Independent frame count, video/audio literal and full 34,816-byte battery oracle after restore/replay; B-local generation only. | Golden-output and media integration | Same shared consumer suite in both routes | High: protects continuation and persistence behavior for this exact profile. |
| SNAP-22 | Outer-envelope refusals and checksum-valid native semantic-invalid refusal preserve B continuation/media/generation and selected host save. | Negative-control integration | Shared A/B consumer; each refusal is followed by state and continuation checks | High: exercises both LibFuturo preflight and Muhtari’s semantic validator. |
| QUAL-04 | Source artifacts and relocated installed artifacts independently run A/B and bind reports to their actual identities. | Relocation/package integration | API 8 local script invokes source route and moved-prefix route | High: installed consumers can otherwise silently link to source or stale API 7. |
| DOC-04 | Contract and profile match actual qualified evidence limits. | Documentation consistency check / review | Existing doc checker plus final code-to-doc review | Medium: recurring assertion checks can prevent identity drift; manual review is one-time for this phase. |

### Wave 0 Gaps / Sequencing

- No new package, test framework or service is needed.
- Add selector-aware CMake pin/package metadata and a dedicated API 8 route without rewriting the existing API 7 canonical run.
- Add API 8 public snapshot adapter methods and a single shared consumer harness with source and relocated installed compile routes.
- Add a project-generated HSC+SaveKey fixture, full-span `memcmp` oracle, and frozen independent output oracle after exercising it through public calls.
- If a checksum-valid semantic-invalid payload requires re-checksumming, add one small test-only CRC-32 utility with an algorithm known-vector self-check, exact upstream-format provenance and maintenance owner. Do not add a production parser or dependency.
- The pending-page probe is an execution-time experiment, not an assumed plan success criterion. The CONTEXT-approved completed-write fallback is a viable endpoint if full-frame boundaries cannot deterministically capture a pending page.

### Recurring CI Decision

The API 8 route is worth retaining as a local script/CTest entry because API version selection, public snapshot semantics, and relocatable artifact identity can regress repeatedly. This phase does not add or run it in hosted CI. The API 7 canonical route remains separately useful to guard the existing profile and default configuration. There is no timing evidence authorizing CI optimization; review timings only if a future in-scope hosted run supplies them.

## Security Domain

`security_enforcement` is enabled for this project. OWASP ASVS 5.0.0 defines web-application verification categories, so these categories are lenses here rather than a claim of web-app compliance. Authentication, web sessions and account authorization are absent; untrusted checkpoint validation and integrity limits remain relevant. `[VERIFIED: .planning/config.json:49-55] Quote: `"security_enforcement": true`; [CITED: `https://asvs.owasp.org/`]`

| ASVS category | Applies | Control |
|----------------|---------|---------|
| V2 Authentication | No | No user identity/authentication in this phase. |
| V3 Session Management | No | Process/instance identity is not an authenticated session. |
| V4 Access Control | No | No account/authorization subsystem. |
| V5 Validation, Sanitization and Encoding | Yes, as an input-validation lens | Treat checkpoint bytes/lengths as untrusted; validate bounded arithmetic, exact lengths, identity fields, IDs and content digest before native call. |
| V6 Stored Cryptography | Limited | Use existing SHA-256 identity helper and native CRC for corruption detection only; no key management/authentication and no custom cryptographic primitive. |
| V7 Error Handling and Logging | Yes | Fail closed on missing/mismatched results and never log snapshot or battery payload bytes. |
| V12 Files and Resources | Limited | Keep test host paths bounded in per-run scratch; the product library does not own checkpoint/save paths. |

| Threat pattern | STRIDE | Control |
|----------------|--------|---------|
| Oversized/overflowing snapshot span | Denial of service / memory safety | Check outer total/native lengths and additions before slicing/allocating; enforce profile max. |
| Stale/wrong package or archive | Tampering | Exact source/version/API metadata plus moved-prefix real-path checks for imported targets. |
| Semantic malformed native state | Tampering | Delegate to API 8 native validator only after outer preflight; ensure refusal is no-mutation and continuation can still advance. |
| Host save confused with machine snapshot | Tampering / repudiation | Host owns R3 bytes and acknowledgment; restore is not a file write or durable commit. |
| In-process core fault assumed isolated | Elevation / denial | Muhtari is trusted linked code; API-level checks are not a sandbox or crash boundary. |

## Project Constraints (from AGENTS.md)

- Preserve the selected LibFuturo/API 8 scope and exact Phase 15 boundary; do not inspect, edit or run sibling projects or the separate v1.3 gate.
- Treat linked cores as trusted in-process code, not a sandbox; keep device/UI/account/config concerns outside core semantics.
- Keep persistent game saves, machine snapshots and host durable revisions separate; host owns storage and acknowledgment.
- Use C17/CMake and a small dependency surface. A copied helper requires provenance, license and a maintenance owner.
- Use project-generated/lawful fixtures; do not add upstream ROM bytes. Verify rights/notices for any copied implementation material.
- Keep one canonical machine implementation per core and use thin adapters; preserve default-off Muhtari and API 7 identity.
- Verify behavior through the public consumer boundary, including happy, error, boundary and negative controls; verify installed artifacts separately from source.
- Run current checks after final implementation changes and report exact scope; do not mark unrun verification complete.
- Keep release, publication, hardware/browser qualification, abrupt-exit, crash, `fsync` and power-loss claims out of this phase.

## Assumptions Log

| # | Claim | Section | Risk if wrong |
|---|-------|---------|---------------|
| A1 | A generated guest can place the SaveKey pending state at a stable public full-frame boundary. | Pending write / validation | If false, use completed-write fallback; pending-page coverage remains unclaimed. |
| A2 | The smallest project-generated A78 program can provide a stable independent video/audio continuation vector across both exact artifact routes. | Fixture/oracle | If not, reduce the guest program and make a fresh one-time golden vector; no upstream ROM bytes. |
| A3 | The existing installed relocation test can be extended to compile/run the same API 8 consumer after the package move without a new runtime dependency. | Test route | If its current orchestration does not expose the needed stages, add a narrow test-only route seam. |

## Research Resolution and Execution Experiments

No unresolved planning decision remains. D-05 and the phase plan bound the only behavior-dependent branch:

- **Pending SaveKey boundary:** still unmeasured. The fixture task probes public `lf_advance` calls; if no stable pending boundary exists, use the already approved completed-write checkpoint and leave pending-page coverage unclaimed. This needs no maintainer decision.
- **Literal output vector:** necessarily produced by the fixture experiment, then frozen as independent frame/video/audio and full-span battery expectations with a wrong-oracle control. If the first generated guest is not deterministic, the plan allows simplifying it; no upstream ROM or new dependency is needed.
- **Package metadata:** the plan chooses the smallest locked package-local fields—enabled state, API revision, version, and full source revision—alongside the existing target names. This is an implementation detail, not a public ABI promise.

These are explicitly execution-time measurements and do not block planning. No empirical outcome is claimed until the corresponding checks run.

## Sources

### Primary (MEDIUM confidence; exact official pinned source inspected)

- Muhtari v0.11.1 exact commit `d58f125297c4d63a7a8108112a5eafff6f53a76a`: [`include/muhtari.h`](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/include/muhtari.h), [`docs/embedding.md`](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/docs/embedding.md), [`src/state.c`](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/src/state.c), [`tests/api/v8.c`](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/tests/api/v8.c), [`tests/core/test_state.c`](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/tests/core/test_state.c).
- CMake official [`Importing and Exporting Guide`](https://cmake.org/cmake/help/latest/guide/importing-exporting/) and [`install()` documentation](https://cmake.org/cmake/help/latest/command/install.html) for relocatable package paths.
- OWASP official [ASVS 5.0.0](https://asvs.owasp.org/) scope and current section names.

### In-repository source of truth

- Phase decisions and requirements: `.planning/workstreams/machine-state/phases/15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof/15-CONTEXT.md`, scoped `ROADMAP.md`, and `REQUIREMENTS.md`.
- Current public API and contract: `include/libfuturo/libfuturo.h`, `docs/contract.md`, `docs/muhtari-profile.md`.
- Current integration and test patterns: `CMakeLists.txt`, `cmake/MuhtariProbe.cmake`, `cmake/libfuturoConfig.cmake.in`, `src/muhtari_adapter.c`, `src/synthetic.c`, `src/nesturbator_adapter.c`, `tests/installed-consumer/CMakeLists.txt`, `tests/installed-consumer/relocate-consumer.sh`, and `tests/nesturbator_fresh_process_supervisor.sh`.
- Standing workflow instructions: `.planning/WORKFLOW.md` and `AGENTS.md`.

## Metadata

**Confidence breakdown:**
- Standard stack: MEDIUM — exact upstream pin and CMake source/docs inspected; no package alternatives needed.
- Architecture: MEDIUM — local integration seams are clear; exact API 8 adapter behavior remains unimplemented.
- Pitfalls: MEDIUM — native validation and pending-state behavior confirmed at the pinned source; public frame-boundary reachability remains empirical.

**Research date:** 2026-11-08
**Valid until:** 2026-12-08 for the exact pinned source and current project seams; recheck if the pin, CMake route or snapshot contract changes.

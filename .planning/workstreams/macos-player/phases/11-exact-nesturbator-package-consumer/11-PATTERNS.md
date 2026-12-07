# Phase 11: Exact Nesturbator Package Consumer - Pattern Map

**Mapped:** 2026-12-06  
**Files analyzed:** 8 likely implementation surfaces from `11-CONTEXT.md`  
**Analogs found:** 5 strong tracked analogs; no exact local CMake released-core acquisition analog

## File Classification

The context names the integration seam and canonical files but does not lock the implementation file list. These are the likely touch points; the planner should narrow them to the chosen archive-consumer route.

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| `CMakeLists.txt` | config | transform | `tests/installed-consumer/CMakeLists.txt` | role-match |
| `cmake/NesturbatorProbe.cmake` or a replacement package-acquisition helper | config | file-I/O | `scripts/check-browser-package.sh` | partial: digest-pinned archive acquisition only |
| `cmake/libfuturoConfig.cmake.in` | config | request-response | same file | exact |
| `src/nesturbator_adapter.c` | service/adapter | request-response | `tests/installed-consumer/nesturbator_session.c` | partial: consumer assertions, not adapter implementation |
| `tests/installed-consumer/CMakeLists.txt` | config/test | request-response | same file | exact |
| `tests/installed-consumer/relocate-consumer.sh` | test | file-I/O, batch | same file | exact |
| `tests/installed-consumer/nesturbator_session.c` | test | request-response | same file | exact |
| `docs/nesturbator-profile.md` (if updated) | utility/documentation | transform | none | no close implementation analog |

All five analog paths below were verified with `git ls-files --error-unmatch`; they are tracked project sources.

## Pattern Assignments

### CMake/package identity and archive acquisition

**Likely targets:** `CMakeLists.txt`, `cmake/NesturbatorProbe.cmake` (or a new helper), `cmake/libfuturoConfig.cmake.in`

**Archive integrity analog:** `scripts/check-browser-package.sh`

**Pinned identity pattern** (lines 143-147; digest check and atomic cache promotion at 818-840):

```bash
readonly CFT_VERSION='157.0.8103.50'
readonly CFT_REVISION='1717349'
readonly CFT_ARCHIVE='chrome-headless-shell-linux64.zip'
readonly CFT_URL="https://storage.googleapis.com/chrome-for-testing-public/${CFT_VERSION}/linux64/${CFT_ARCHIVE}"
readonly CFT_SHA256='7bf0d41e424efd1d6281c4162993ab9dc5de92fac213c211614905a71c057d0f'
```

```bash
if ! curl --fail --location --retry 0 --max-time 300 \
    "$LIBFUTURO_CFT_URL" --output "$CHROME_DOWNLOAD"; then
  printf "%s\\n" "error: could not fetch the pinned official browser artifact" >&2
  exit 7
fi
DOWNLOADED_CFT_SHA256=$(sha256sum "$CHROME_DOWNLOAD" | cut -d " " -f 1)
if [[ "$DOWNLOADED_CFT_SHA256" != "$LIBFUTURO_CFT_SHA256" ]]; then
  exit 7
fi
CHROME_ARCHIVE_TMP=$(mktemp "$CHROME_ARCHIVE.tmp.XXXXXX")
cp "$CHROME_DOWNLOAD" "$CHROME_ARCHIVE_TMP"
mv -f "$CHROME_ARCHIVE_TMP" "$CHROME_ARCHIVE"
```

Use this only for the sequence: pinned URL/name/digest, download to a temporary path, verify before promotion or extraction, and recheck the selected archive. For Phase 11, the values must come from D-01 (`v0.1.15`, exact asset, source commit, and SHA-256); do not borrow this browser's values or its cache. The browser helper is shell-based; the codebase has no exact existing CMake route that consumes a released Nesturbator archive.

**Installed package identity analog:** `cmake/libfuturoConfig.cmake.in`

**Colocated package selection and rejection** (lines 102-130):

```cmake
set(_libfuturo_nesturbator_cmake_dir
  "@PACKAGE_LIBFUTURO_NESTURBATOR_CMAKE_DIR@")
if(NOT EXISTS "${_libfuturo_nesturbator_cmake_dir}/nesturbatorConfig.cmake")
  set(libfuturo_FOUND FALSE)
  set(libfuturo_NOT_FOUND_MESSAGE
    "The colocated Nesturbator package is missing from ${_libfuturo_nesturbator_cmake_dir}")
  return()
endif()
set(nesturbator_DIR "${_libfuturo_nesturbator_cmake_dir}")
set(nesturbator_FOUND TRUE)
include("${_libfuturo_nesturbator_cmake_dir}/nesturbatorConfig.cmake")
if(NOT TARGET nesturbator::nesturbator OR NOT nesturbator_FOUND)
  set(libfuturo_FOUND FALSE)
  set(libfuturo_NOT_FOUND_MESSAGE
    "The colocated Nesturbator package did not provide nesturbator::nesturbator")
  return()
endif()
_libfuturo_validate_colocated_archive(nesturbator::nesturbator
  "${_libfuturo_nesturbator_cmake_dir}" nesturbator
  _libfuturo_nesturbator_identity_valid _libfuturo_nesturbator_identity_message)
```

Keep package resolution tied to the installed LibFuturo prefix and fail closed when the expected imported target/archive is missing or foreign. The archive pin establishes which input was acquired; this installed-target check establishes which core the consumer actually resolves. Do not claim the latter proves artifact provenance.

### CMake consumer target and public API harness

**Analog:** `tests/installed-consumer/CMakeLists.txt`

**Consumer target pattern** (lines 753-768):

```cmake
add_executable(nesturbator_installed_consumer
  nesturbator_session.c
  nesturbator_save_fixture.h
  nesturbator_save_oracle.h
)
target_link_libraries(nesturbator_installed_consumer PRIVATE
  libfuturo::libfuturo
)
target_compile_definitions(nesturbator_installed_consumer PRIVATE
  "LIBFUTURO_NESTURBATOR_SOURCE_REVISION=\"2338608ab184f040620a30d17756f5e06a42d4e3\"")
```

The second link-check target at lines 806-821 deliberately omits sanitizer compile/link flags to prove a normal installed consumer link. Preserve the public target link boundary and exact result marker, but replace the source-revision-only assumption with explicit version/asset/digest identity where appropriate. Current CMake test markers and expected revision literals at lines 761-762 and 774-780 describe the older `v0.1.12` route and must not be silently reused as `v0.1.15` evidence.

**Public API lifecycle analog:** `tests/installed-consumer/nesturbator_session.c`

**Identity, generated fixture, and public load path** (lines 4226-4246):

```c
if (strcmp(LIBFUTURO_NESTURBATOR_SOURCE_REVISION,
           NESTURBATOR_REVISION) != 0) {
  return fail("exact pinned Nesturbator revision");
}
fixture_bytes = build_fixture(fixture, sizeof(fixture));
if (fixture_bytes != sizeof(fixture) ||
    lf_create("nesturbator-ntsc-v1", NULL, &instance) != LF_OK ||
    instance == NULL) {
  return fail("generated fixture and real-core creation");
}
if (lf_load(instance,
            &(lf_load_request){.struct_size = sizeof(lf_load_request),
                               .content_data = fixture,
                               .content_size_bytes = fixture_bytes},
            &load_result) != LF_OK ||
    load_result.loaded != 1U ||
    load_result.content_size_bytes != fixture_bytes ||
    lf_set_input(instance, &input) != LF_OK) {
  goto cleanup;
}
```

The current file uses a generated in-memory NROM fixture and exercises `lf_create`, `lf_load`, input, frame output, and destruction (lines 4230-4325). Keep the generated/licensed fixture and public `lf_*` boundary. Inspect the actual `v0.1.15` profile/API/output fields before changing adapter or harness constants; the current revision macro is source-derived and does not identify the released package asset.

### Relocation driver

**Analog:** `tests/installed-consumer/relocate-consumer.sh`

This is the closest end-to-end consumer flow, but its Nesturbator identity preflight at lines 47-51 reads a Git origin, source commit, and `nesturbator_SOURCE_DIR` from the build cache. Those are the source-route assumptions Phase 11 must replace. Its package configure step (lines 598-624) already uses a moved prefix, a clean environment, Darwin/arm64 selection, and adversarial ambient `nesturbator_DIR`; its marker/report step (lines 1225-1241) checks the installed consumer result and records package resolution. Preserve these controls while binding them to the exact archive and moved imported artifacts.

```sh
EXPECTED_CORE_ORIGIN=$(sed -nE 's/^set\(_nesturbator_repository "([^"]+)"\)$/\1/p' \
  "$ROOT_DIR/cmake/NesturbatorProbe.cmake")
EXPECTED_CORE_COMMIT=$(sed -nE 's/^set\(_nesturbator_commit "([^"]+)"\)$/\1/p' \
  "$ROOT_DIR/cmake/NesturbatorProbe.cmake")
CORE_SOURCE=$(sed -n 's/^nesturbator_SOURCE_DIR:STATIC=//p' "$BUILD_DIR/CMakeCache.txt")
```

The route currently asserts the old source marker at lines 1229-1241. Replace it with a marker carrying the locked release identity, profile fields observed from that package, and relocated LibFuturo/Nesturbator artifact hashes or resolved paths. Retain negative controls for wrong package identity and stale/original-prefix resolution from D-04.

## Shared Patterns

### Fail early on artifact identity

**Source:** `scripts/check-browser-package.sh` lines 818-840. Check the downloaded bytes against the expected SHA-256 before extraction/use, promote only a verified temporary archive, then recheck the selected file. Phase 11 adds D-01's exact version/profile and arm64 checks before consumer build or execution. Attestation is a separate recorded result per D-02; digest success alone is not provenance evidence.

### Resolve the installed core from the colocated prefix

**Source:** `cmake/libfuturoConfig.cmake.in` lines 111-130. Include the colocated config explicitly, require `nesturbator::nesturbator`, then validate that its imported archive resolves to the colocated file. Preserve the existing behavior that rejects an ambient override or redirected package.

### Keep consumer evidence separate from acquisition evidence

**Sources:** `tests/installed-consumer/relocate-consumer.sh` and `tests/installed-consumer/nesturbator_session.c`. Acquisition records the exact archive hash and validation outcome; consumer output records public API behavior against the generated fixture; relocation records both imported artifacts under the moved prefix. Do not use the source-tree build/test route as a substitute for this installed consumer proof.

## No Analog Found

| File/behavior | Role | Data Flow | Reason |
|---------------|------|-----------|--------|
| Exact Nesturbator v0.1.15 archive acquisition through CMake | config | file-I/O | Existing Nesturbator acquisition is a pinned Git `FetchContent` source route (`cmake/NesturbatorProbe.cmake`), intentionally superseded for this phase. The browser archive downloader is only a checksum/temporary-file pattern, not a CMake core-package implementation. |
| `docs/nesturbator-profile.md` release-specific v0.1.15 claims | utility/documentation | transform | The existing guide describes v0.1.12; it is context only. The exact package must be inspected before changing or extending version-specific claims. |

## Metadata

**Analog search scope:** `CMakeLists.txt`, `cmake/`, `scripts/`, `src/`, `tests/installed-consumer/`, and the referenced profile guide.  
**Tracked analogs read:** `scripts/check-browser-package.sh`, `cmake/libfuturoConfig.cmake.in`, `tests/installed-consumer/CMakeLists.txt`, `tests/installed-consumer/relocate-consumer.sh`, `tests/installed-consumer/nesturbator_session.c`.  
**Pattern extraction date:** 2026-12-06

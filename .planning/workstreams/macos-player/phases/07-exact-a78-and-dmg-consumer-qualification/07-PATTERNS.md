# Phase 7: Exact A78 and DMG Consumer Qualification — Pattern Map

**Mapped:** 2026-11-21  
**Files analyzed:** 8 likely existing/new files or seams  
**Analogs found:** 7 / 8

The exact filenames for a new Linux qualification driver and relocation adapter are left to the plan. The mapping below identifies the closest tracked source patterns; it does not imply that the existing macOS isolation code works on Linux.

## File Classification

| New/Modified File or seam | Role | Data Flow | Closest Analog | Match Quality |
|---|---|---|---|---|
| `scripts/check-linux-api7-profile-consumers.sh` (candidate) | qualification driver / utility | batch orchestration, source/package/result flow | `scripts/check-muhtari-api8.sh` | role-match; its API 8 contract must not be reused |
| Linux relocation adapter in `tests/installed-consumer/` (candidate) | test harness / utility | file I/O, downstream process invocation | `tests/installed-consumer/relocate-gabbaboy.sh`, `relocate-bounded-stage.sh` | role-match; both currently use macOS-only isolation |
| `CMakeLists.txt` | build/test configuration | transform: profile source to CTest targets | existing `muhtari_session` and `gabbaboy_source_consumer` registrations | exact |
| `tests/installed-consumer/CMakeLists.txt` | installed consumer configuration | transform: moved package metadata to downstream test targets | existing API 7/A78 and DMG target registration | exact |
| `tests/installed-consumer/muhtari_session.c` and `muhtari_fixture.h` | consumer test / generated fixture | transform: generated ROM to measured API output | existing A78 source consumer and builder | exact; report currently identifies the fixture by label |
| `tests/installed-consumer/gabbaboy_session.c` and existing fixture/oracle headers | consumer test / generated fixture | transform: generated cartridge to measured API output | existing DMG source consumer, media and profile checks | exact |
| Local qualification report in the new driver/helper | evidence harness | batch aggregation of hashes, tools, and test results | `relocate-gabbaboy.sh` report construction | role-match; extend with missing A78 fixture and both consumer binary identities |
| Linux process denial mechanism | OS isolation boundary | child-process file access | **No Linux analog proven** | no match; preflight availability and all deny probes before build/test |

## Pattern Assignments

### Linux qualification driver (`scripts/check-linux-api7-profile-consumers.sh`, candidate)

**Analog:** `scripts/check-muhtari-api8.sh`

The driver establishes its root, sources the shared source fingerprint function, parses only known focused-run options, and checks required tools before configuration. Its host switch illustrates an explicit target preflight:

```bash
case "$OS_NAME/$ARCH_NAME" in
  Linux/x86_64)
    C_COMPILER_REQUESTED="${CC:-cc}"
    require_command "$C_COMPILER_REQUESTED"
    require_command readelf
    HASH_MODE=sha256sum
    ;;
  *)
    printf 'error: unsupported target %s/%s\n' "$OS_NAME" "$ARCH_NAME" >&2
    exit 2
    ;;
esac
```

Source: `scripts/check-muhtari-api8.sh:31-84`.

**Use:** Preserve explicit target/compiler/tool checks and staged checks. Record CMake/CTest/compiler versions, package and result identities. Start with the small Linux-denial preflight; do not fetch or build pinned cores before that critical boundary is known to work.

**Do not copy:** This script tests Muhtari API 8 and has API 8-specific source revision, config, target inventory, and reporting. It is not an A78/DMG acceptance route. The new path must use API 7 `d5fd241e3f4d701d73867cc2e465c56a6fe6793d` and DMG `a3f3390451f9a893aa47475f15a722ada86daaa6`.

### Linux relocation adapter

**Analogs:** `tests/installed-consumer/relocate-bounded-stage.sh`, `tests/installed-consumer/relocate-gabbaboy.sh`

The reusable contract is “deny, prove denial, then invoke,” with bounded children and truthful failures. The current helper illustrates it:

```sh
run_isolated_stage() {
  stage_name=$1
  timeout_limit=$2
  shift 2
  sandbox_exec=$(command -v sandbox-exec || true)
  if [ -z "$sandbox_exec" ]; then
    echo "relocation consumer: $stage_name requires macOS sandbox-exec for safe path isolation" >&2
    return 1
  fi
  # create a profile, check host paths remain available, then probe child denial
  if ! probe_original_paths "$sandbox_exec" "$isolation_profile" ...; then
    return 1
  fi
  run_bounded "$stage_name" "$timeout_limit" \
    "$sandbox_exec" -f "$isolation_profile" "$@"
}
```

Source: `tests/installed-consumer/relocate-bounded-stage.sh:157-189`.

The GabbaBoy route passes exact expected profile/source metadata into downstream CMake, builds the consumer against the moved prefix, runs only the selected installed CTest regex, and checks the binary digest before and after the test process (`tests/installed-consumer/relocate-gabbaboy.sh:566-623`). Its platform gate explicitly rejects non-Darwin at lines 134-137. The staging pattern is useful; neither `sandbox-exec` nor that Darwin gate is a Linux solution.

**Linux gap:** No Linux process-denial implementation is present in the inspected tracked sources. Probe an already available target-runner mechanism and positively check checkout, build, and old staging paths. If any remain accessible, fail closed before downstream configure/build/CTest. Do not change shared tree permissions or claim relocation from a plain moved install.

### Source and installed consumer registration

**Analogs:** `CMakeLists.txt:838-858,1576-1616`; `tests/installed-consumer/CMakeLists.txt:823-864`.

The source consumer links the public target, compiles with strict warnings, and records the checked core revision in its test marker. The installed consumer links `libfuturo::libfuturo` and carries the expected revision into the downstream binary:

```cmake
add_executable(muhtari_session
  tests/installed-consumer/muhtari_session.c
  tests/installed-consumer/muhtari_two_button_fixture.h)
target_link_libraries(muhtari_session PRIVATE libfuturo)
target_compile_definitions(muhtari_session PRIVATE
  "LIBFUTURO_MUHTARI_SOURCE_REVISION=\"${_muhtari_verified_revision}\"")
add_required_consumer_test(muhtari_session muhtari_session)
```

Source: `CMakeLists.txt:1576-1592`. The moved-package counterpart is at `tests/installed-consumer/CMakeLists.txt:823-844`.

**Use:** Extend the API 7 consumer and CTest registration only for missing byte-hash/result binding or relevant focused checks. Keep source-tree and installed-consumer results separately visible. Use an anchored test regex and short timeout for the focused route; avoid the broad GabbaBoy relocation default, which includes unrelated profiles and lifecycle checks.

### Generated A78 fixture and consumer

**Analogs:** `tests/installed-consumer/muhtari_fixture.h:8-81`, `muhtari_session.c`, and `muhtari_oracle.h:219-270`.

The A78 fixture is original 6502 code in a generated 128-byte header plus linear 16 KiB ROM; the inline builder validates capacity, fills the image, and writes the reset vectors. The separate oracle checks literal PCM hashes and indexed video pixels. In the consumer, `muhtari_session.c:927-1039` shows bounded invalid/configuration/content refusals and verifies the session can continue after a refusal.

**Required addition:** Generate the A78 bytes once in run-owned scratch, record exact size and SHA-256, and bind that digest to source and relocated consumer executables/results. The current registered success marker says `fixture=owned-a78-linear-16k`; that descriptive string is not byte identity. Do not use fixture names as source/profile evidence.

### DMG profile and supported media capability

**Analogs:** `tests/installed-consumer/gabbaboy_session.c:170-257`; `tests/installed-consumer/CMakeLists.txt:403-435`; root registration `CMakeLists.txt:838-903`.

`profile_matches` compares exact `gabbaboy-dmg-v1`, `gabbaboy-dmg-default`, raster and audio tuple. `capabilities_match` separately checks supported and unsupported capability results, including unknown configuration refusal. The source and installed CTest routes separately register a basic profile session and exact battery-media/refusal checks.

**Use:** The selected DMG battery-media route is only for its exact generated supported cartridge. Report media capability, not save persistence or fresh-process lifecycle in this phase. The selected Muhtari A78 default has no media-copy route; do not imply it has battery saves.

### Local report and source fingerprint

**Analogs:** `scripts/source-worktree-fingerprint.sh:3-5,40-66,122-144` and `tests/installed-consumer/relocate-gabbaboy.sh:626-646,720-730,1026-1055`.

The fingerprint is a shared sourced shell function. It enumerates tracked and untracked build inputs, rejects missing or incomplete data, hashes file metadata/content, then hashes the full record set. The existing relocation report binds a run id, LibFuturo commit/fingerprint, core origin/version/revision, profile/configuration, and generated fixture size/hash in a single record.

**Extend narrowly:** Add A78 fixture byte/hash plus fixture-builder/oracle hashes, both source/installed consumer executable hashes, package archive/config metadata hashes, exact core pins, toolchain/platform, focused CTest inventory/results, and before/after LibFuturo fingerprint. A digest establishes identity/integrity only; it is not a signature. Preserve the report as local Linux evidence; it does not establish native desktop or hosted behavior.

## Shared Patterns

### Pin and validate once through the existing probes

**Sources:** `cmake/MuhtariProbe.cmake:3-35,46-113`; `cmake/GabbaBoyProbe.cmake:3-21,33-89`.

Both probes forbid source overrides, fetch by exact revision into the build tree, validate version/origin/revision, and reject dirty upstream sources. Use their verified revisions in the consumer build/report; avoid adding a parallel hand-maintained revision check.

### Keep oracle, consumer, and isolation responsibilities separate

**Sources:** fixture/oracle headers; `tests/installed-consumer/CMakeLists.txt`; relocation helpers.

Fixtures generate the workload; independent oracles validate expected guest behavior; the production C consumers call only the public LibFuturo target; the Linux relocation harness proves that a downstream process can use the moved package without reading original paths. Do not make an oracle from the same result it is meant to check.

### Bound expensive work and report every result honestly

Run shell/CMake syntax and exact-pin/denial preflights before dependency downloads, fresh build, focused source tests, install/move, isolation preflight, focused installed tests, then report consistency checks. Mark the route unsupported/blocked if Linux isolation is unavailable; never turn skipped denial, desktop, or hosted work into a pass.

## No Analog Found

| File/capability | Role | Data Flow | Reason |
|---|---|---|---|
| Linux per-process deny adapter | test isolation utility | process file access | Existing helper builds an OS-specific macOS profile; the Linux target mechanism was not available in the inspected environment and must be probed before selecting or implementing it. |

## Metadata

**Analog search scope:** `cmake/`, root `CMakeLists.txt`, `scripts/`, `tests/installed-consumer/`  
**Files inspected:** 12 tracked analogs  
**Pattern extraction date:** 2026-11-21

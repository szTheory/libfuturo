# Phase 7: CGB MBC1 Battery Save and Restart - Pattern Map

**Mapped:** 2026-11-18  
**Files analyzed:** 14 explicit or directly implied files  
**Analogs found:** 14 / 14 (new fixture files have role-matched analogs)

## File Classification

| New/Modified File | Role | Data Flow | Closest Tracked Analog | Match Quality |
|---|---|---|---|---|
| `src/gabbaboy_adapter.c` | adapter | request-response, transform | `src/gabbaboy_adapter.c` | exact, same admission and identity seams |
| `tests/installed-consumer/gabbaboy_cgb_mbc1_fixture.h` (new) | test fixture | transform | `tests/installed-consumer/gabbaboy_fixture.h` + `tests/installed-consumer/gabbaboy_cgb_mbc5_fixture.h` | role-match |
| `tests/installed-consumer/gabbaboy_cgb_mbc1_oracle.h` (new) | test oracle | transform | `tests/installed-consumer/gabbaboy_oracle.h` | exact role/data flow |
| `tests/installed-consumer/gabbaboy_cgb_mbc1_fixture_check.c` (implied by fixture preflight) | test executable | transform, file I/O | `tests/installed-consumer/gabbaboy_cgb_mbc5_fixture_check.c` | exact role/data flow |
| `tests/installed-consumer/gabbaboy_session.c` | public-consumer test | request-response, file I/O, subprocess | same file, CGB MBC5 route | exact |
| `tests/installed-consumer/CMakeLists.txt` | test/config | request-response, subprocess | same file, CGB MBC5 tests | exact |
| `cmake/ExpectGabbaBoySaveRestart.cmake` | test harness | file I/O, subprocess | same file, `cgb-mbc5` route | exact |
| `cmake/ExpectGabbaBoyPackage.cmake` | package test | file I/O, request-response | same file, consumer-input staging | exact |
| `tests/installed-consumer/relocate-gabbaboy.sh` | test harness | file I/O, subprocess | same file, isolated installed route | exact |
| `cmake/ValidateGabbaBoyResults.cmake` | test/report validator | batch, transform | same file, CGB MBC5 fields and markers | exact |
| `scripts/check.sh` | canonical check/config | batch, file I/O | same file, CGB MBC5 route and report fields | exact |
| `scripts/check-gabbaboy-cgb-mbc1-preflight.sh` (implied; name may follow existing convention) | test/preflight utility | batch, file I/O, subprocess | `scripts/check-gabbaboy-cgb-mbc5-preflight.sh` | role-match |
| `tests/fixtures/gabbaboy/README.md` | fixture provenance documentation | static documentation | same file, CGB MBC5 section | exact |
| `docs/support/gabbaboy-cgb-v1.md` | support contract documentation | static documentation | same file, CGB MBC5 contract | exact |

The CGB MBC1 fixture names and standalone preflight name are inferred from the locked requirement for an independently named fixture/oracle and the research requirement for a cheap fixture check. The CGB MBC5 report collector present in the dirty worktree was not a tracked source file (`git ls-files` returned no path), so it is not used as an analog. Keep any collector changes within tracked harnesses or give a new collector a tracked project path before using it as a pattern.

## Pattern Assignments

### `src/gabbaboy_adapter.c` (adapter, request-response)

**Analog:** `src/gabbaboy_adapter.c` (tracked)

The adapter keeps profile selection, cartridge admission, and media identity together. Imports are the project internal header, pinned core header, standard C headers, and local SHA helper (lines 1-8). Add the CGB MBC1 identity beside the three existing battery identities (lines 89-98).

**Exact ROM admission** (lines 211-251):

```c
static int info_is_selected_rom(const gbb_info *info, int cgb_profile) {
  if (info == NULL ||
      info->profile != (uint32_t)(cgb_profile != 0 ? GBB_PROFILE_CGB_CPU_E
                                                   : GBB_PROFILE_DMG_CPU_B) ||
      (info->flags & GBB_INFO_HAS_ROM) == 0U ||
      (info->flags & (GBB_INFO_HAS_RTC | GBB_INFO_HAS_RUMBLE)) != 0U) {
    return 0;
  }
  ...
  const int cgb_mbc5_battery =
      info->mode == (uint32_t)GBB_MODE_CGB &&
      info->cgb_flag == 0x80U &&
      info->cgb_support == (uint8_t)GBB_CGB_SUPPORT_ENHANCED &&
      info->cartridge_type == 0x1BU && info->rom_size_bytes == 32768U &&
      info->ram_size_bytes == LF_GABBABOY_BATTERY_BYTES &&
      (info->flags & GBB_INFO_HAS_BATTERY) != 0U;
  return cgb_rom_only || cgb_mbc5_battery;
}
```

Add an independently named CGB MBC1 predicate for `$143=$80`, type `$03`, ROM `$00`, RAM `$02`, enhanced/native CGB, battery set, and no RTC/rumble. Keep the compatibility-mode battery excluded. The outer guard already refuses RTC and rumble. The selected tuple in CONTEXT is stricter than the DMG MBC1 branch at lines 219-235; do not broaden that branch.

**Profile revision and media identity** (lines 281-319, 453-482, 494-529):

```c
.api_revision = 1U,
.behavior_revision = cgb_profile != 0 ? 2U : 4U,
...
if (!info_is_selected_rom(&candidate_info, state->cgb_profile)) {
  return LF_UNSUPPORTED;
}
...
core_error = gbb_load_rom(state->core,
                          (const uint8_t *)request->content_data,
                          request->content_size_bytes);
if (core_error != GBB_OK) {
  ...
  return map_core_error(core_error);
}
...
state->battery_identity =
    candidate_info.cartridge_type == 0x03U
        ? k_dmg_battery_identity
        : (candidate_info.cartridge_type == 0x1BU
               ? (state->cgb_profile != 0
                      ? k_cgb_mbc5_battery_identity
                      : k_dmg_mbc5_battery_identity)
               : NULL);
```

Raise only the CGB behavior revision to 3, and select CGB MBC1 identity based on the selected CGB profile before mapping `$03` to the DMG identity. The existing flow probes and rejects before loading, then commits wrapper metadata only after `gbb_load_rom` succeeds; preserve this replacement behavior and error mapping.

### CGB MBC1 fixture, oracle, and fixture checker (new test files)

**Fixture analogs:** `tests/installed-consumer/gabbaboy_fixture.h` (lines 293-352) provides the deterministic MBC1 RAM guest and its `$03/$00/$02` header/checksum; `tests/installed-consumer/gabbaboy_cgb_mbc5_fixture.h` (lines 12-29) shows how the CGB wrapper changes `$143` and recomputes the checksum. Use a separately named CGB MBC1 builder and image identity; the DMG image itself is not CGB evidence. Reusing guest instructions is acceptable only when the emitted CGB image, checksum, provenance, digest, and MBC1 declaration are independently checked.

```c
if (destination == NULL || capacity < rom_bytes ||
    lf_build_gabbaboy_mbc5_fixture(destination, capacity) != rom_bytes) {
  return 0U;
}

destination[0x0143U] = 0x80U; /* Native CGB execution, not DMG compatibility. */
uint8_t checksum = 0U;
for (size_t index = 0x0134U; index <= 0x014CU; ++index) {
  checksum = (uint8_t)(checksum - destination[index] - 1U);
}
destination[0x014DU] = checksum;
return rom_bytes;
```

**Independent oracle analogs:** `tests/installed-consumer/gabbaboy_oracle.h` (lines 14-57) contains the DMG MBC1 full-span literal and matcher; `tests/installed-consumer/gabbaboy_cgb_mbc5_oracle.h` (lines 7-29) shows the separately named CGB-route form. Give CGB MBC1 its own identity constant and matcher. Expected values must not be captured from `lf_copy_media` or delegated to the core.

```c
static inline uint8_t lf_gabbaboy_cgb_mbc5_expected_media_byte(
    size_t offset, uint8_t progress) {
  return offset == 0U ? progress : UINT8_C(0xFF);
}
...
for (size_t offset = 0U; offset < extent_bytes; ++offset) {
  if (bytes[offset] !=
      lf_gabbaboy_cgb_mbc5_expected_media_byte(offset, progress)) {
    return 0;
  }
}
```

**Standalone fixture-check analog:** `tests/installed-consumer/gabbaboy_cgb_mbc5_fixture_check.c` (lines 6-39) checks generated extent, exact header bytes, and checksum before writing binary output; it reports failures to stderr and verifies full write plus successful close. Set the MBC1 checker to validate `$143=$80`, `$147=$03`, `$148=$00`, `$149=$02`, 32 KiB extent, and header checksum. The preflight script should independently hash the emitted image against a recorded literal digest.

### `tests/installed-consumer/gabbaboy_session.c` (public consumer, request-response and file I/O)

**Analog:** same tracked consumer, CGB MBC5 route at lines 85-145, 5144-5238, and shared save helpers at lines 6818-7011 and 7147-7287.

The route table at lines 85-145 carries profile, configuration, media identity and extent, ROM extent, builder, oracle, and mapper/profile flags in one descriptor. Add a distinct CGB MBC1 route; keep `is_cgb` and MBC1/MBC5 distinctions explicit where output markers or scenario selection depend on them.

**Identity, full-span copy, and import behavior** (lines 5144-5160, 5163-5236):

```c
if (lf_copy_media(instance, destination,
                  LF_GABBABOY_CGB_MBC5_MEDIA_EXTENT, &info) != LF_OK ||
    info.identity == NULL ||
    strcmp(info.identity, LF_GABBABOY_CGB_MBC5_MEDIA_ID) != 0 ||
    info.extent_bytes != LF_GABBABOY_CGB_MBC5_MEDIA_EXTENT ||
    info.guest_generation != expected_generation) {
  return 0;
}
return lf_gabbaboy_cgb_mbc5_media_matches(
    destination, LF_GABBABOY_CGB_MBC5_MEDIA_EXTENT, expected_progress);
```

The existing CGB MBC5 media scenario checks initial erased state, two literal progress checkpoints, retained caller-copy stability, fresh-instance import, idempotent identical import, generation, and continuation. Mirror that scenario for CGB MBC1 and add the locked unsupported-neighbor / compatibility refusal cases while checking the currently loaded guest remains usable.

**Host-owned record and fresh restore** (lines 6818-6857, 6934-7011, 7147-7219, 7226-7287):

```c
if (route == NULL || route->media_extent != GABBABOY_BATTERY_EXTENT ||
    ... || header->extent_bytes != (uint64_t)route->media_extent ||
    ... || !save_fixed_identity_matches(header->profile_id,
                                         sizeof(header->profile_id),
                                         route->profile_id) ||
    !save_fixed_identity_matches(header->media_id,
                                 sizeof(header->media_id), route->media_id)) {
  return 0;
}
```

Keep the host envelope validator route-scoped, and validate its digest, extent, content, profile, configuration, and media identity before calling `lf_import_media`. The commit helper writes a unique `mkstemp` stage, closes it, atomically renames it, reads back and decodes the exact selected record, then publishes acknowledgment; its failure cleanup removes only its stage path. The fresh restorer opens an empty instance, imports the validated record before positive advance, compares the restored full span with the saved payload, then proves one literal continuation step. Do not add snapshot semantics or claim crash/power-loss durability.

### CMake consumer and save/restart harnesses

**`tests/installed-consumer/CMakeLists.txt` analog:** same file, lines 403-410 and 592-655. Consumer fixture/oracle headers are listed on both the OBJECT and executable targets. Each CGB scenario is a named CTest with a route-specific command and a precise pass marker; save restart, envelope refusals, recovery, and oracle controls use the shared `ExpectGabbaBoySaveRestart.cmake` wrapper.

```cmake
add_test(NAME gabbaboy_installed_cgb_mbc5_save_restart
  COMMAND "${CMAKE_COMMAND}"
    "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_installed_consumer>"
    -DGABBABOY_SAVE_TEST_PROFILE=cgb-mbc5
    -DGABBABOY_SAVE_TEST_MODE=restart
    -P "${CMAKE_CURRENT_SOURCE_DIR}/ExpectGabbaBoySaveRestart.cmake")
```

Add CGB MBC1 fixture inputs to the same target source lists, then register source/installed preflight, media, refusal, restart, and envelope/recovery cases with distinct expected markers. Keep existing MBC5 tests and compatibility inventory intact.

**`cmake/ExpectGabbaBoySaveRestart.cmake` analog:** same file, lines 17-31, 96-117, 242-270, and 323-419. The profile branch chooses an independent fixture emitter, fixture name and digest plus route-specific writer/restorer commands and markers. It checks fixture digest before process tests, captures process IDs, rejects reused identities for fresh-process cases, and emits final success markers only after cleanup and assertions. Add a `cgb-mbc1` route branch, not a reuse of the DMG MBC1 branch.

**`cmake/ExpectGabbaBoyPackage.cmake` analog:** same file, lines 60-73. `copy_consumer_inputs` enumerates every installed consumer source/header copied into a scratch downstream project. Add the new fixture and oracle headers there; keep package staging in scratch and test the installed package via the relocated consumer.

### Installed route, report, and preflight

**Relocation/isolation analog:** `tests/installed-consumer/relocate-gabbaboy.sh` (lines 153-193, 448-462, 623-668). It checks checkout/build/staging readability from the parent, invokes the downstream consumer under a per-process `sandbox-exec` deny profile, records scoped isolation evidence, and requires route markers and distinct writer/restorer process IDs. Do not alter live path permissions. Add the CGB MBC1 marker, report identity, installed inventory, and process-identity expectations alongside CGB MBC5.

**Canonical route analogs:** `scripts/check.sh` (lines 285-301, 722-738) maintains the required source test inventory and emits revision/profile/configuration, fixture digest and provenance, media identity/extent, and per-scenario marker fields. `cmake/ValidateGabbaBoyResults.cmake` (lines 545-567, 606-622) declares expected CGB MBC5 fields and required route markers. Extend both consistently for the new identity and behavior revision; validators should reject absent, mismatched, stale, failed, or skipped evidence rather than trusting a success string alone.

```cmake
"cgb_mbc5_api_revision|1"
"cgb_mbc5_behavior_revision|2"
"cgb_mbc5_profile|gabbaboy-cgb-v1"
"cgb_mbc5_configuration|gabbaboy-cgb-default"
"cgb_mbc5_fixture_bytes|32768"
"cgb_mbc5_media_identity|gabbaboy-cgb-mbc5-battery-v1"
"cgb_mbc5_media_extent|8192"
```

Bind the new source and installed evidence to the generated fixture digest and builder/checker/oracle identities, exact source/worktree, pinned core revision, installed archive/consumer, and local macOS arm64 target. Preserve report values for CGB MBC5 rather than rewriting those records to imply MBC1 coverage.

**Cheap preflight analog:** `scripts/check-gabbaboy-cgb-mbc5-preflight.sh` (lines 37-58, 61-107). It compiles a standalone fixture checker without building/downloading GabbaBoy, validates extent and independent digest, then—when requested—checks the existing build/core identity and compiles exact adapter and consumer object rules before linking/running the consumer. Retain that ordering: fixture-only first, then source object/link preflight, then the longer route. Use the same existing build where possible and fail at the first diagnosed stage.

### Fixture provenance and support contract

**`tests/fixtures/gabbaboy/README.md` analog:** lines 52-58 document the CGB MBC5 image header, exact digest, independent oracle, lawful fixture provenance, and profile-scoped identity. Add a separate CGB MBC1 table row and section with its own header, digest, guest checkpoints, oracle rules, and source/license statement. State that generated final bytes are independently named; don't reuse the DMG fixture as evidence.

**`docs/support/gabbaboy-cgb-v1.md` analog:** lines 13-32 describe CGB profile revisions and selected tuples; lines 37-61 record the selected battery route and qualification limits. Update the profile behavior revision to 3 and describe both exact native CGB battery tuples and distinct identities. Preserve the MBC5 tuple and evidence. State the phase's generated-fixture/pinned-software/local macOS arm64 limits, and keep retail-game, general CGB MBC1, hardware, other-platform, hosted, compatibility battery, snapshot, and stronger durability claims excluded.

## Shared Patterns

### Exact route selection and safe replacement

**Source:** `src/gabbaboy_adapter.c` lines 211-251 and 453-529. Probe the candidate against the exact selected profile; return `LF_UNSUPPORTED` before loading if it fails; commit adapter metadata only after core load succeeds. Keep CGB MBC1 media identity separate from DMG MBC1 and CGB MBC5.

### Host-owned save envelope

**Source:** `tests/installed-consumer/gabbaboy_session.c` lines 6818-6857, 6934-7011, and 7226-7287. Validate the whole record and route identity before media import; write to a unique stage and rename only a complete record; publish acknowledgment after read-back verification; restore in a fresh process before positive guest advance.

### Independent fixture oracle

**Source:** `tests/installed-consumer/gabbaboy_cgb_mbc5_fixture_check.c` lines 6-39 and `gabbaboy_cgb_mbc5_oracle.h` lines 7-29. Check exact image header/checksum and full media span with literal expected values. Keep the fixture digest independent from media-export results.

### Installed consumer isolation and evidence identity

**Source:** `tests/installed-consumer/relocate-gabbaboy.sh` lines 153-193; `scripts/check.sh` lines 722-738; `cmake/ValidateGabbaBoyResults.cmake` lines 545-567. Use process-scoped checkout/build/staging denial; record and validate actual fixture, source, core, package, consumer, target, test inventory, and fresh-process identities. Never prove isolation by chmodding the live checkout or build tree.

## No Analog Found

| File/pattern | Role | Data Flow | Reason |
|---|---|---|---|
| Separate CGB MBC1 installed-report collector, only if implemented as a standalone helper | test utility | batch, file I/O | No tracked CGB MBC5 collector was available as an analog. Use the tracked relocation script and report validator patterns; do not copy the dirty worktree's untracked helper. |

## Metadata

**Analog search scope:** `src/`, `tests/installed-consumer/`, `tests/fixtures/gabbaboy/`, `cmake/`, `scripts/`, `docs/support/`.  
**Tracked-source check:** all named analog paths were confirmed by `git ls-files`; the untracked collector was excluded.  
**Pattern extraction date:** 2026-11-18

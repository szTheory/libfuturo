# Phase 04 — Codebase Patterns

**Phase:** DMG MBC5 Battery Save Consumer Proof  
**Compared baseline:** committed `HEAD` at `67456f1` (MBC1 route; no MBC5 support)  
**Scope:** exact generated DMG MBC5 `$1B`, 32 KiB ROM, 8 KiB battery RAM; source and relocated installed consumers.

## Important Worktree Boundary

The shared working tree contains an uncommitted CGB implementation across `src/gabbaboy_adapter.c`, `src/synthetic.c`, `src/libfuturo_internal.h`, `CMakeLists.txt`, `tests/installed-consumer/gabbaboy_session.c`, fixture/oracle headers, CMake evidence validators, and docs. These overlap several files needed for Phase 4. They are not committed baseline and must not be included in Phase 4 patches, evidence identity, or commits. Do not clean, reset, stash, or change live checkout/build permissions. Build and attribute the MBC5 change against committed source; use patch-level staging and a clean scratch copy if overlapping hunks make attribution ambiguous.

## File Patterns

| File / role | Closest committed pattern | Data flow and guidance |
|---|---|---|
| `src/gabbaboy_adapter.c` — core/profile adapter | Existing `info_is_selected_rom`, `lf_gabbaboy_load`, `lf_gabbaboy_copy_media`, and `lf_gabbaboy_import_media` | Probe the full cartridge candidate before replacing active content. The committed selector admits ROM-only `$00` or MBC1 `$03` with 8,192 bytes and battery flag. Load captures exact battery extent and generation baseline. Copy stages native bytes into temporary caller-owned memory before publishing; import checks loaded state, exact MBC1 identity/extent and pre-positive-advance boundary. Add the exact `$1B` shape and a distinct identity while keeping other checks strict. |
| `src/synthetic.c` — public dispatch | `lf_copy_media` and `lf_import_media` branch on `LF_OWNER_GABBABOY` and delegate to adapter handlers | Keep the public path and existing API; no public dispatch or header revision is expected. Confirm changes do not pull dirty CGB profile routing into a Phase 4 commit. |
| `tests/installed-consumer/gabbaboy_fixture.h` — generated ROM | `lf_build_gabbaboy_battery_fixture` and checksum helper | Keep generated guest program deterministic and independent of save export. Add a separate builder or dedicated header for the MBC5 type/size codes; do not mutate the MBC1 fixture generator. |
| `tests/installed-consumer/gabbaboy_oracle.h` — output oracle | `lf_gabbaboy_battery_matches` validates progress plus the complete erased tail | Use an independent 8,192-byte literal oracle and mapper-specific identity assertion. Do not call the core's copy routine to compute expected data. |
| `tests/installed-consumer/gabbaboy_session.c` — public consumer | `--battery-media`, `--battery-media-refusals`, `--save-writer`, `--save-restorer`, and `--save-envelope-refusals` routes | The test host owns envelope validation, scratch paths, staged replacement, acknowledgments, and fresh-process orchestration. Add MBC5 cases without changing MBC1 expected values. This file is also dirty with CGB additions, so stage only MBC5 changes. |
| `cmake/ExpectGabbaBoySaveRestart.cmake` — process-level route | Generates fixture, checks its literal digest, launches writer and restorer as separate processes, exercises refusal and pre-rename recovery, requires exact output markers | Add the MBC5 route with a separate fixture digest, identity, and markers. Preserve process boundaries and scratch cleanup; never call a partial write a crash/power-loss test. |
| `CMakeLists.txt`, `tests/installed-consumer/CMakeLists.txt` — test registration | `add_required_consumer_test`, required result lists, `PASS_REGULAR_EXPRESSION`, explicit timeouts | Register new source/installed cases as required, with distinct output markers and no-test protection. Keep them in the existing canonical route; do not add a job. |
| `tests/installed-consumer/relocate-gabbaboy.sh` and `relocate-consumer.sh` — installed boundary | Existing package install/relocation and staged consumer flow | Reuse the installed boundary and path-denial profile; prove the MBC5 route through moved artifacts, not checkout fallbacks. Do not alter live path permissions. |
| `cmake/ValidateGabbaBoyResults.cmake` and `scripts/check.sh` — evidence | Current source/install report, CTest inventory/JUnit/log/process identity, required-row aggregation | Extend evidence binding to the MBC5 fixture, media identity, oracle result, consumer artifact and exact source; missing, failed, skipped, or mismatched rows must fail aggregate validation. |
| `docs/gabbaboy-profile.md`; new `docs/support/gabbaboy-dmg-mbc5-battery.md` — public guidance | Existing profile support contract and separate support-record pattern | Document only the selected `$1B` topology, 8 KiB span, generated fixture, caller ownership, import ordering, local macOS arm64 evidence, and limitations. Avoid modifying dirty CGB-only support docs. |

## Representative Committed Excerpts

### Strict topology selector

The committed adapter ends its selected-content predicate with:

```c
const int mbc1_battery = info->cartridge_type == 0x03U &&
                         info->rom_size_bytes == 32768U &&
                         info->ram_size_bytes == LF_GABBABOY_BATTERY_BYTES &&
                         (info->flags & GBB_INFO_HAS_BATTERY) != 0U;
return rom_only || mbc1_battery;
```

The MBC5 case belongs beside this exact case, with all ROM/RAM/type/battery checks explicit. Keep RTC/rumble and unsupported header checks in the outer predicate.

### Probe before replacement

The committed `lf_gabbaboy_load` calls `gbb_probe_rom`, verifies `info_is_selected_rom`, and only then calls `gbb_load_rom`. Preserve this ordering so an unsupported MBC5 sibling type or geometry cannot replace a working guest.

### Public media path

`src/synthetic.c` already delegates GabbaBoy media calls:

```c
if (instance->owner_kind == LF_OWNER_GABBABOY) {
  return lf_gabbaboy_copy_media(instance->gabbaboy, destination,
                                 capacity_bytes, out);
}
```

`lf_import_media` has the matching delegation. The mapper-specific behavior belongs in the adapter, not in a new public API.

### Source CTest contract

The committed route uses `add_required_consumer_test(...)` and an exact `PASS_REGULAR_EXPRESSION` marker for each behavior. Preserve this pattern for MBC5. `cmake/ExpectGabbaBoySaveRestart.cmake` separately verifies fixture SHA-256 and writer/restorer markers and emits a route-level pass only after process checks complete.

## Verification Guidance

- Short preflights: build the GabbaBoy source consumer, generate and hash the selected MBC5 fixture, then run focused profile/admission, copy/import/refusal and save/restart checks.
- Source persistence: check literal progress and full erased tail, exact identity/extent, import-before-positive-advance, bad-envelope refusal, and prior-envelope recovery after the controlled pre-rename failure.
- Installed: run the equivalent relocated consumer and verify checkout/build denial through the per-process sandbox. No chmod or path-wide permission manipulation.
- Final local routes: `bash scripts/check.sh`, then `bash scripts/check-muhtari-api8.sh` sequentially. The last v1.2 record measured their CTest portions at 410.65s and 100.70s; remeasure Phase 4, and make no CI change unless timings show a real benefit.

## Source Attribution Rule

Before committing, compare the staged patch to committed `HEAD` and prove it contains only Phase 4 MBC5 behavior. If a dirty CGB hunk shares a source line or function with an MBC5 edit, isolate the MBC5 patch against clean committed source and stage only that patch; then verify the resulting committed source independently. The dirty CGB experiment remains untouched and cannot supply a required result or source fingerprint.

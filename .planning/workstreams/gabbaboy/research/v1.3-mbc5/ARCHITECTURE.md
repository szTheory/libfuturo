# GabbaBoy v1.3 MBC5 Route Architecture

**Scope:** Extend the existing DMG public-consumer save route to one generated 32 KiB MBC5 type `$1B` cartridge with 8 KiB battery RAM. Preserve the existing ROM-only and MBC1 `$03` routes, public media API/ABI, and host-owned persistence boundary.

**Research date:** 2026-11-13  
**Confidence:** High for committed LibFuturo seams and the exact pinned GabbaBoy public API; medium for the proposed new route until implemented and run.

## Committed baseline and CGB boundary

Code claims below are from committed `HEAD` (`4fb377d`), not the dirty worktree. At HEAD, GabbaBoy exposes only `gabbaboy-dmg-v1` / `gabbaboy-dmg-default`; its DMG adapter accepts ROM-only type `$00` and MBC1 battery type `$03`. The public `lf_copy_media` / `lf_import_media` declarations and GabbaBoy dispatch already exist. The adapter’s media implementation accepts an 8,192-byte span only for MBC1 `$03`.

The checked-in dependency pin in `cmake/GabbaBoyProbe.cmake` is GabbaBoy v0.3.0 at `a3f3390451f9a893aa47475f15a722ada86daaa6`. Its public header documents MBC5 types `$19`–`$1E`, including 8 KiB RAM code `$02`, and exposes `gbb_battery_size`, `gbb_copy_battery`, `gbb_import_battery`, and `gbb_battery_generation`. This supports an adapter-only MBC5 route without a dependency bump; the precise `$1B` load and restart still need implementation evidence.

The current dirty diff adds `gabbaboy-cgb-v1` support across adapter, profile dispatch, and consumer tests. It is not in HEAD. HEAD’s profile document calls CGB ROM-only, but HEAD’s adapter and dispatcher do not expose a CGB profile. Preserve that distinction: either land/qualify the CGB profile as its own accepted baseline before calling it preserved, or scope this MBC5 route to the committed DMG baseline. Do not use dirty CGB behavior as v1.3 acceptance evidence.

## Recommended component flow

```text
generated DMG MBC5 ROM ($1B, 32 KiB, RAM code $02)
  -> lf_load / DMG adapter probe and exact topology admission
  -> GabbaBoy battery API (8 KiB caller-buffer copy/import)
  -> existing public lf_copy_media / lf_import_media dispatch
  -> independent source consumer and relocated installed consumer
  -> test-host envelope, staged write, reopen verification, fresh-process restore
```

The adapter remains the only core-specific boundary. Keep core RAM pointers private; LibFuturo copies through GabbaBoy’s public caller-buffer APIs. `lf_profile.media_extent_bytes` stays zero because media size depends on loaded content. ROM-only media operations continue returning `LF_UNSUPPORTED`. The host owns save identity, files, commit, acknowledgment, and restart.

## Integration seams

| Seam | HEAD behavior | v1.3 change |
|---|---|---|
| `src/gabbaboy_adapter.c::info_is_selected_rom` | admits `$00` ROM-only and `$03` 8 KiB battery RAM; excludes RTC, rumble, and CGB headers | add exactly `$1B`, 32 KiB ROM, 8 KiB RAM, battery flag; keep all other checks strict |
| `lf_gabbaboy_load` | probes before replacement; captures native battery extent and generation baseline only for `$03` | capture the same values for `$1B`; reject a native extent other than 8,192 before reporting the load successful |
| `lf_gabbaboy_copy_media` / `lf_gabbaboy_import_media` | copy through temporary caller-owned storage; enforce loaded state, exact identity/extent, and import-before-positive-advance | retain these postconditions and route MBC5 to its own identity |
| `src/synthetic.c` | public dispatch already calls GabbaBoy media handlers | no public signature or dispatch change expected |
| `include/libfuturo/libfuturo.h` | API revision/ABI already defines caller-owned media and guest generation | leave structs, enums, and declarations unchanged |
| generated fixtures and independent oracle | `gabbaboy_fixture.h`, `gabbaboy_oracle.h`, and fixture README cover the MBC1 route | add a separate MBC5 fixture/oracle record; retain existing MBC1 bytes and expectations |
| source/installed consumers | `gabbaboy_session.c`, `ExpectGabbaBoySaveRestart.cmake`, and `relocate-gabbaboy.sh` qualify source and moved-install routes | add MBC5-specific cases and bind their source, fixture, media ID, reports, and consumer artifact identities |
| build/evidence | `CMakeLists.txt` registers required GabbaBoy tests and fingerprints fixture/consumer sources; `ValidateGabbaBoyResults.cmake` validates route evidence | register required MBC5 source and installed results; extend identity/report validation and docs contracts |

## Identity, generation, and persistence

Give the new span a mapper-specific identity such as `gabbaboy-dmg-mbc5-battery-v1`; do not reuse `gabbaboy-dmg-mbc1-battery-v1` just because both extents are 8 KiB. This prevents a host from treating saves from different cartridge mappings as interchangeable. Keep the profile ID and configuration unchanged for this bounded addition, keep API revision 1, and advance the DMG behavior revision from the committed value 2 to 3 because loaded-media admission and identity semantics expand.

At each successful `$1B` load, query the core’s exact battery size and generation baseline. `lf_copy_media` returns the complete 8,192-byte copy and `guest_generation = native_generation - load_baseline`; it remains a core change token, not host durability. `lf_import_media` requires the matching MBC5 identity, exact extent, a loaded instance, and no positive advance. Imports and copy calls perform no file I/O.

The test consumer should use the existing host envelope pattern: bind content digest, profile, configuration, MBC5 media identity, exact extent, payload digest, and guest-generation field; validate before import; import before guest work; stage the replacement; reopen and verify it before acknowledging. Keep the envelope test-only. Verify fresh-process continuation and the existing injected pre-rename failure; do not claim power-loss or crash safety. Whether to version or migrate the test envelope is unverified; prefer the existing format if it already represents the media identity generically, otherwise make a narrow test-format version change without implying a public save format.

## Fixture and evidence shape

Reuse the authored battery diagnostic program as source material, but emit a distinct 32,768-byte image whose header has `$0147=$1B`, `$0148=$00`, and `$0149=$02`; recalculate the header checksum. Record generated bytes, SHA-256, provenance, and license in `tests/fixtures/gabbaboy/README.md`. The independent media oracle should check the full 8,192-byte span (progress byte plus literal `$FF` tail) and must not call GabbaBoy’s export routine to generate expected bytes. Keep MBC1 fixture and hash stable.

The source consumer should prove erased media, guest progress, copied-span stability, exact MBC5 media identity/extent, identity and size refusals, import before positive work, and fresh-instance continuation. The relocated installed consumer must repeat the MBC5 persistence journey using only the moved package and copied consumer sources. Include ROM-only and MBC1 regression rows so the extension does not widen or erase existing behavior. Keep existing API 7 and API 8 Muhtari jobs in the canonical compatibility run; GabbaBoy remains optional/default-off and native-only.

## Minimal build and verification sequence

1. Configure the existing opt-in GabbaBoy build with the committed pin; build `gabbaboy_source_consumer` and the focused fixture/probe target. No dependency update is expected from HEAD evidence.
2. Run the focused MBC5 source media/refusal/save-restart tests, then existing MBC1 and ROM-only refusal regressions. Check literals, identity, full span, and pre-rename preservation.
3. Run `gabbaboy_installed_consumer` to qualify the same journey from relocated installed artifacts.
4. Run `bash scripts/check.sh` for the canonical source/install, API 7, and current-profile regression route, followed sequentially by `bash scripts/check-muhtari-api8.sh` for the API 8 route. The v1.2 record measured these full checks at several minutes; retain the existing route and do not add CI jobs or caching without new timing evidence.

These are recommended checks, not run during this research. Exact test names, report markers, envelope compatibility, and any CGB qualification dependency remain to be resolved in the v1.3 plan.

## Sources

- Committed `src/gabbaboy_adapter.c`, `src/synthetic.c`, `src/libfuturo_internal.h`, and `include/libfuturo/libfuturo.h` at HEAD `4fb377d`.
- Committed `cmake/GabbaBoyProbe.cmake` and `docs/gabbaboy-profile.md`.
- Pinned public `gabbaboy.h` for GabbaBoy v0.3.0 at the revision named above.
- Archived v1.2 phase `03-RESEARCH.md`, `03-PATTERNS.md`, `03-QUALIFICATION.md`, and fixture README for generated-data, host-envelope, and source/installed consumer patterns.
- Current `.planning/workstreams/gabbaboy/STATE.md` for the selected v1.3 MBC5 route and explicit preservation decisions.

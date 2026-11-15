# Phase 6 Pattern Map

**Phase:** 6 — CGB MBC5 Battery Save and Restart  
**Created:** 2026-11-15  
**Input:** `06-CONTEXT.md`, `06-RESEARCH.md`

## Files and closest analogs

| File / role | Data flow | Closest analog | Pattern to reuse | Baseline note |
|-------------|-----------|----------------|------------------|---------------|
| `src/gabbaboy_adapter.c` — profile/content/media adapter | Probe candidate → validate exact metadata → load → copy/import caller-owned media | Same file's DMG MBC1/MBC5 branch, `info_is_selected_rom`, `lf_gabbaboy_load`, `lf_gabbaboy_copy_media`, and `lf_gabbaboy_import_media` | Keep candidate admission exact; require a CGB identity selected by both profile and cartridge type; capture load-relative generation; stage a complete copy before publishing; reject import on identity/extent/timing before core mutation. Preserve existing DMG identity strings. | This adapter is committed and currently admits only CGB ROM-only media. Do not count dirty consumer code as CGB battery support. |
| `tests/installed-consumer/gabbaboy_fixture.h` or a new CGB battery fixture header — generated test ROM | Builder emits ROM/header/program → short probe validates topology → core runs program | Committed `gabbaboy_fixture.h` MBC1 battery builder and DMG MBC5 builder in `gabbaboy_mbc5_fixture.h` | Keep fixture bytes project-authored; compute header checksum; set exact `$143/$147/$148/$149` fields; make the guest enable cartridge RAM and write a deterministic progress byte. Keep generated content separate from oracle literals. | The current headers and session edits are dirty experiments. Reuse their structure only after checking against committed MBC1/MBC5 builders. |
| `tests/installed-consumer/gabbaboy_mbc5_oracle.h` or a new CGB MBC5 oracle — independent media oracle | Copy media span → compare all bytes and expected progress | DMG MBC5 oracle plus `battery_media_matches` / `mbc5_copy_matches` helpers in `gabbaboy_session.c` | Assert exact identity and 8,192-byte extent; use independent expected values for the progress byte and `$FF` tail; never derive expectations by exporting from the same core. Add deliberately wrong progress/tail/identity controls if report infrastructure supports them. | The existing MBC5 oracle is DMG-scoped; do not reuse its identity expectation for CGB. |
| `tests/installed-consumer/gabbaboy_session.c` — public consumer and save journey | Fixture → public API → consumer-owned record → writer exits → fresh restorer validates/imports → guest advances | `save_route` helpers and `verify_mbc5_media`, refusal, admission, restart, and envelope tests in the committed DMG route | Reuse the host envelope, digest, file replacement, process-role split, import-before-first-positive-advance, prior-record preservation, and independent oracle patterns. Keep the CGB route explicit so it proves CGB-specific identity and behavior revision. | The file contains dirty CGB playback additions. The CGB playback routines are not an approved persistence implementation or evidence. |
| `tests/installed-consumer/CMakeLists.txt` and root `CMakeLists.txt` — source/installed test registration | C consumer mode → named CTest → required evidence row | `gabbaboy_source_mbc5_*`, `gabbaboy_installed_mbc5_*`, and current CGB playback test registrations | Add separate focused names/markers for CGB MBC5 fixture/media/save/refusal cases; retain canonical test ordering and required-result inventory. Make each CTest assert the exact marker and bounded timeout. | Root and installed CMake files are currently dirty for other work. Do not overwrite or normalize their unrelated changes. |
| `tests/installed-consumer/relocate-gabbaboy.sh` — installed consumer boundary | Stage source/header → configure/build against moved prefix → isolated process → collect report/artifacts | Existing DMG MBC5 relocation route | Stage every required source/header explicitly and verify the staged header is non-empty before configuration. Use per-process checkout/build denial; bind source/core/fixture/package/consumer identities. The prior retained preflight failed because the staged MBC5 fixture header was missing; current code copies and checks both MBC5 fixture/oracle headers before build. | Current staging-script changes are dirty. Preserve them and adapt in place. Never change checkout/build permissions. |
| `cmake/ValidateGabbaBoyResults.cmake`, result controls, and `scripts/check.sh` — evidence enforcement | Source/installed logs → identity/marker checks → canonical required result rows | Existing DMG MBC1/MBC5 required-result validation | Require both current-source and installed CGB MBC5 rows; reject missing, stale, skipped, unexpected status, wrong identity, wrong fixture, and wrong package. Include an oracle negative control that proves wrong expectations fail ordinarily. | Do not broaden the CGB claim from these reports or add a CI job absent measured benefit. |
| `docs/gabbaboy-profile.md`, `docs/support/gabbaboy-cgb-v1.md`, `tests/fixtures/gabbaboy/README.md` — public claims/provenance | Exact tested report identities → support wording | Existing DMG MBC5 support and fixture records | State only the exact topology, software pin, generated fixture, local target, caller ownership, restore ordering, and orderly-replacement limit. Keep the prior CGB ROM-only claim separate and link to Phase 6 evidence after it passes. | Support and fixture documentation currently includes dirty v1.4 edits; edit only the relevant section and retain those changes. |

## Cross-cutting patterns

1. **Probe before replacement.** Candidate header/metadata refusal must happen before a live guest is replaced; test a later valid advance against an unaffected control session.
2. **Keep identity distinct from length.** DMG and CGB MBC5 both use 8,192 bytes; the CGB media identity must include the profile distinction while existing DMG identities stay byte-for-byte stable.
3. **Keep the oracle independent.** Core export is the value under test. Expected full-span bytes come from literal fixture expectations, not a second export or the consumer envelope.
4. **Keep restore order visible.** Use separate writer/restorer processes and record the first positive guest advance only after complete record validation and import.
5. **Make staging complete before compiling.** The retained previous failure was a compile failure from a missing staged fixture header. The current relocation script's explicit stage-and-check loop is the pattern to preserve and extend.
6. **Validate cheaply before expensive native work.** Verify header/checksum/topology/extent and compile the exact changed objects before focused source/installed cases, then the canonical native aggregate.

## Coverage

- Exact analogs: adapter media functions, DMG save/restart lifecycle, relocation evidence process, and CTest/report infrastructure.
- Role-matched analogs: a CGB MBC5 fixture/oracle and CGB-specific support record.
- No new dependency, public API, filesystem layer, or independent build/CI path is indicated.

## Planner notes

- Start with a tracer that connects candidate admission to a full-span media copy and fresh-process save/restore in the source consumer.
- Keep profile/mapper identity selection explicit and keyed by both coordinates; preserve the established DMG record IDs.
- After source behavior is stable, extend the installed staged-header/report route and verify it independently.
- The final canonical route is Phase 6 evidence. It does not renew or rerun the completed v1.4 qualification authorization.

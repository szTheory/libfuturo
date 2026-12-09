# Phase 7 Research: CGB MBC1 Battery Save and Restart

**Researched:** 2026-11-18  
**Source:** Exact LibFuturo pin of GabbaBoy v0.3.0 (`a3f3390451f9a893aa47475f15a722ada86daaa6`), its fetched public header and implementation under `build/gabbaboy/_deps/gabbaboy-src`, current LibFuturo adapter/consumer patterns, and v1.6 requirements/context.

## Summary

The existing host-owned media API and MBC1 save/restart consumer provide the implementation pattern. The missing work is CGB-scoped admission, identity/revision, a separate fixture/oracle and end-to-end source/installed evidence. The pinned core accepts standard MBC1 `$01`–`$03` and the 8 KiB RAM header configuration; its battery copy/import API is already present. Its MBC1 evidence remains scoped to the DMG software profile, so this phase must only claim behavior for its generated native-CGB fixture through the pinned software core.

## Current seams and patterns

- `src/gabbaboy_adapter.c::info_is_selected_rom` admits DMG MBC1 `$03` with 32 KiB ROM and 8 KiB battery RAM. The CGB branch currently admits ROM-only modes and native-CGB MBC5 `$1B`, but not MBC1. Add the exact CGB `$03` tuple; keep compatibility-mode battery disallowed.
- The CGB profile descriptor currently reports behavior revision 2. Increment it to 3 when adding this behavior. The API and ABI do not need to change.
- The loaded media-identity selector currently maps MBC1 `$03` to the DMG MBC1 identity; add a CGB MBC1 identity before enabling admission. Keep all three save identities distinct: DMG MBC1, CGB MBC1, and CGB MBC5.
- `tests/installed-consumer/gabbaboy_cgb_mbc5_fixture.h` shows the native-CGB fixture pattern and is staged by `tests/installed-consumer/relocate-gabbaboy.sh`. Build a separate MBC1 fixture/header/oracle so its type, mode, checksum and identity are independently reviewed; retain its source and digest in `tests/fixtures/gabbaboy/README.md`.
- `tests/installed-consumer/gabbaboy_session.c` has public media, save-envelope, fresh-process restore, refusal-preservation and controlled pre-rename recovery helpers. Extend the path for the CGB MBC1 identity without weakening existing MBC1/MBC5 routes or deriving expected bytes from the export call.
- `tests/installed-consumer/CMakeLists.txt`, `tests/installed-consumer/relocate-gabbaboy.sh`, `cmake/ValidateGabbaBoyResults.cmake`, `cmake/ExpectGabbaBoyPackage.cmake`, `cmake/ExpectGabbaBoySaveRestart.cmake`, and `scripts/check.sh` carry fixture staging, report contracts, required scenarios, and canonical route behavior. Update markers, hashes and exact-current-source bindings consistently.
- `docs/support/gabbaboy-cgb-v1.md` owns the public CGB tuple and evidence limit; align it with the consumer and fixture provenance. Keep the CGB MBC5 tuple intact.

## Test design and ordering

1. Add a cheap exact-fixture preflight: check file extent, literal header bytes `$143=$80`, `$147=$03`, `$148=$00`, `$149=$02`, header checksum, and independent fixture digest. Verify the pinned probe reports native CGB, type `$03`, 32 KiB ROM, 8 KiB RAM, battery set, and RTC/rumble clear.
2. Compile the changed source/installed consumer objects before the dependency-heavy or full route. Run focused media identity, whole-span oracle, fresh-process restore and refusal cases first.
3. Run the canonical `./scripts/check.sh` route once on current source after the scoped evidence is ready. It retains existing default-off, DMG, CGB, and Muhtari compatibility routes. Then inspect actual timing/logs for clear avoidable CI or iteration cost; the existing evidence does not justify a new dependency, job, cache, shard, retry, or topology change.
4. Run native checks in the background. The relocated process must keep checkout/build/staging access denied without changing live permissions. Bind all evidence to the actual dirty-worktree source identity and produced artifacts.

## Validation Architecture

- **Fast feedback:** A standalone generated-fixture check must verify exact 32 KiB extent, native-CGB/MBC1/battery header bytes (`$143=$80`, `$147=$03`, `$148=$00`, `$149=$02`), header checksum, and a separately recorded SHA-256 digest. It must compile without building or downloading the core.
- **Compile preflight:** Reuse the existing CMake build tree and generated object rules to compile the adapter and source-consumer translation units, then link the source consumer before any core-dependent route. Verify the existing pinned GabbaBoy revision and build identity first.
- **Focused behavioral evidence:** Exercise selected profile behavior revision 3, exact tuple admission, unsupported-neighbor and compatibility-mode refusal, separate CGB MBC1 media identity, exact 8,192-byte import/export, caller-output/state preservation on refusal, and full-span fresh-process restore before advancement followed by a second independent literal checkpoint.
- **Installed boundary:** Install/package and relocate the consumer; run it with per-process denial of checkout, build, and staging paths. Exercise prior-save preservation on wrong or malformed records and controlled pre-rename replacement failure, then prove a fresh process can still restore the old complete record.
- **Compatibility and canonical route:** Run the existing `./scripts/check.sh` route once after focused evidence is ready. Keep all existing GabbaBoy DMG/CGB, default-off/API 7, and Muhtari API 8 compatibility routes. Do not add hosted CI, hardware, a new dependency, or CI topology changes for this milestone.
- **Evidence oracle:** Validators must reject missing, failed, skipped, stale, or mismatched source/core/fixture/install/consumer/target reports. Preserve actual timing for the canonical route and only change CI topology if measured data identifies a distinct avoidable bottleneck.
- **Environment:** Run automated builds and native consumers in background sessions. Do not alter permissions on the live checkout or build tree; keep denial tests process-scoped or inside scratch.
- **Limits:** All checks qualify this generated fixture against the pinned software core on local macOS arm64. They do not establish retail-game, general CGB MBC1, hardware, other-platform, hosted, Playstead, or crash/power-loss durability support.

## Risks and limits

- **Mode/identity confusion:** MBC1's `$03` type and 8 KiB extent are equal-sized across DMG/CGB. Identity must encode the selected profile; an import using another route's identity must refuse before mutation.
- **Fixture reuse:** The existing DMG fixture is not CGB evidence. A CGB header changes execution mode and needs its own checksum, digest, staged file and oracle record. Reusing guest assembly is acceptable only if the final emitted bytes and provenance are independently named and checked.
- **Evidence overclaim:** The selected 32 KiB ROM has only the base two banks, so this route does not add MBC1 bank-switching evidence. Do not call it general CGB MBC1 support or retail-game qualification.
- **Upstream support boundary:** The pinned core's own MBC1 evidence is DMG-scoped. If the exact native-CGB fixture is rejected or fails the selected oracle, preserve the failure and stop without changing the dependency or broadening the requirement.
- **Dirty worktree:** Existing uncommitted v1.5 and other work overlaps the adapter, fixture, consumer, CMake, validator, script and guide. Inspect target diffs before editing and make additive changes; do not stage, commit, reset, clean or alter unrelated files.

## Sources

- Pinned [GabbaBoy v0.3.0 source](https://github.com/szTheory/gabbaboy/tree/a3f3390451f9a893aa47475f15a722ada86daaa6); the exact fetched local header/implementation and `docs/mbc1-evidence.md` were inspected.
- [v1.6 milestone research](../../research/v1.6-cgb-mbc1-battery/SUMMARY.md)
- [v1.5 archived requirement CONTENT-05](../../milestones/v1.5-REQUIREMENTS.md#future-requirements)
- [Phase 7 context](07-CONTEXT.md)

---
No builds or tests were run as part of this research.

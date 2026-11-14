# Phase 3: DMG Battery Save Consumer Proof — Research

**Researched:** 2026-11-13  
**Domain:** C adapter integration, cartridge battery media, native consumer verification  
**Confidence:** High for source/API behavior; medium for full-suite duration

<user_constraints>
## User Constraints

### Locked decisions
- Add one generated 32 KiB DMG MBC1 battery-backed type `$03` cartridge with ROM-size code `$00` and RAM-size code `$02` (8 KiB).
- Expose battery RAM through LibFuturo's existing public media copy/import calls. Persistence envelopes stay consumer-owned and test-only.
- Prove save and restore in separate processes. Import the exact selected save after load and before the first positive advance; observe deterministic progress `0 → 1`, fresh-process restore at `1`, then continuation to `2`.
- Inject a partial staged save failure before rename and prove the prior selected bytes and host acknowledgment remain exact.
- Prove both source and relocated installed consumers on local macOS arm64.
- Keep public ABI, configuration/profile IDs, dependency pin, and CI topology unchanged. The adapter behavior revision may change for the new behavior.
- Preserve existing ROM-only DMG and CGB routes.

### Deferred / out of scope
- CGB battery media, RTC or wall-clock catch-up, other mappers, snapshots, ABI or profile/configuration changes, other targets, hardware qualification, hosted CI, release/tag/publication, and sibling-repository work.
</user_constraints>

<research_summary>
## Summary

The pinned GabbaBoy v0.3.0 core already accepts standard MBC1 type `$03` with a 32 KiB ROM and 8 KiB cartridge RAM, and exposes caller-buffer battery size/copy/import/generation operations. It does not perform filesystem I/O. LibFuturo currently rejects all MBC1 in `info_is_selected_rom`, reports zero media extent for both GabbaBoy profiles, and returns `LF_UNSUPPORTED` for GabbaBoy media copy/import in `src/synthetic.c`.

The narrow route is to admit only the requested DMG header matrix, retain its exact media extent and generation baseline in adapter state, call GabbaBoy's battery APIs through temporary caller-owned buffers, and dispatch the existing public media operations to those handlers. The source and relocated consumer harnesses already provide generated guest fixtures, independent output oracles, host-owned save envelopes, fresh-process orchestration, and pre-rename failure injection for Nesturbator; reuse those contracts while keeping GabbaBoy-specific fixture bytes and oracle expectations independent.

**Primary recommendation:** Extend the GabbaBoy adapter and generated fixture, then add short source consumer preflights before the longer relocated-installed and canonical macOS arm64 verification routes. Do not alter CI without measured timing evidence.
</research_summary>

<standard_stack>
## Standard Stack

No new dependencies are needed.

| Component | Existing source | Use |
|---|---|---|
| GabbaBoy v0.3.0 | `build/gabbaboy/_deps/gabbaboy-src/include/gabbaboy/gabbaboy.h` | `gbb_battery_size`, `gbb_copy_battery`, `gbb_import_battery`, `gbb_battery_generation` |
| Public consumer API | `include/libfuturo/libfuturo.h` | `lf_copy_media`, `lf_import_media`, `lf_get_capability` |
| GabbaBoy adapter | `src/gabbaboy_adapter.c` | Profile admission, per-instance media identity/extent/generation, core API calls |
| Public routing | `src/synthetic.c` | Dispatch by `LF_OWNER_GABBABOY` to adapter media handlers |
| Consumer harness | `tests/installed-consumer/gabbaboy_session.c`, `tests/installed-consumer/relocate-gabbaboy.sh` | Source and relocated installed public-boundary proofs |
| Existing host envelope pattern | `tests/installed-consumer/nesturbator_session.c` | Identity validation, atomic staging/rename, acknowledgment, prior-save recovery |
</standard_stack>

<architecture_patterns>
## Architecture Patterns

### Current adapter boundary

- `src/gabbaboy_adapter.c::info_is_selected_rom` currently requires `cartridge_type == 0`, `rom_size_bytes == 32768`, `ram_size_bytes == 0`, and no battery/RTC/rumble flags. DMG and CGB mode checks are separate.
- `lf_gabbaboy_load` probes the candidate first and only calls `gbb_load_rom` after profile checks. It verifies loaded `gbb_info` afterward and resets adapter counters on success. Preserve this probe-before-replacement structure so unsupported media topology cannot replace a working load.
- `lf_gabbaboy_query_profile` currently reports `.media_extent_bytes = 0U` and `behavior_revision = 1U` for both profiles. Profile/configuration identifiers and API revision are locked; decide the proper behavior revision update in the implementation plan.
- `src/synthetic.c::lf_copy_media` and `lf_import_media` route Nesturbator and Muhtari, but return `LF_UNSUPPORTED` for `LF_OWNER_GABBABOY`. GabbaBoy has no adapter media handlers yet.
- `src/nesturbator_adapter.c::lf_nesturbator_copy_media` returns a copied caller-owned span and subtracts a load baseline from native media generation. Its import validates loaded state, pre-positive-advance timing, identity, exact loaded extent, then copies bytes.

### Core contract

The pinned public header says `gbb_load_rom` supports standard MBC1 types `$01`–`$03`, and the documented header matrix includes 32 KiB ROM and 8 KiB RAM. New cartridge RAM is initialized to `$FF` by documented software policy. Battery APIs query the exact size, copy/export through a caller buffer, import an exact-size span, and expose a media generation. They do not access the filesystem. Import validates its full exact size before changing RAM and increments generation once only if bytes changed; changed guest writes increment once per changed byte. For MBC1 type `$03`/8 KiB RAM, no RTC block is part of the media span.

Use the existing `LC-HOST-01` contract in `docs/contract.md`: the host validates content/configuration identity, media identity and exact extent before import; imports before first positive advance; stages a new save in a same-directory temporary file; and advances acknowledgment only after commit/reopen verification. A failed pre-rename write preserves the previous selected bytes and acknowledgment. Core media access does not promise file I/O or crash safety.

### Test data and oracle

`tests/installed-consumer/gabbaboy_fixture.h` currently generates ROM-only images; `tests/fixtures/gabbaboy/README.md` records generation, source provenance and independent literal output expectations. Add a separate generated MBC1 `$03` battery fixture and independent deterministic guest-memory/media expectation; retain fixture provenance and SHA-256 in the fixture record. Do not derive expected save bytes by calling GabbaBoy's export function.

The existing Nesturbator consumer demonstrates source/installed process separation and pre-rename injection. Its envelope implementation is in the test consumer and should remain a test-only host behavior; do not introduce a LibFuturo save format.
</architecture_patterns>

<dont_hand_roll>
## Don't Hand-Roll

| Problem | Avoid | Use |
|---|---|---|
| Cartridge battery storage access | Private pointers into GabbaBoy mapper state | `gbb_battery_size` / `gbb_copy_battery` / `gbb_import_battery` caller buffers |
| Host persistence | New public library save-file format or core filesystem calls | Test consumer's host-owned identity envelope and existing contract |
| Expected save contents | Self-comparison against the same core export | Independent fixture/oracle values and exact envelope payload checks |
| Isolated permission tests | chmod on checkout/build paths | Scratch paths and existing process sandbox patterns |
</dont_hand_roll>

<common_pitfalls>
## Common Pitfalls

- **Admitting more mapper/header combinations than approved.** Require exactly standard MBC1 type `$03`, 32 KiB ROM, and 8 KiB RAM on DMG; continue rejecting MBC1 `$01`/`$02`, variants, CGB media and other mapper types for this route.
- **Importing at the wrong time or accepting a partial identity.** Import only into a successfully loaded instance before the first positive advance. The host envelope must bind the content digest, selected profile/configuration, media identity, exact extent, and payload integrity before calling `lf_import_media`.
- **Reporting core generation as host durability.** `guest_generation` is a core change token. It is not a file revision, commit acknowledgment, or save-history identifier.
- **Breaking replacement atomicity.** Keep probe/refusal before replacement and preserve the existing loaded guest on an unsupported candidate. Host failure injection must happen before rename and leave prior save bytes plus acknowledgment unchanged.
- **Allowing a long native run to be the first feedback.** Run focused generated-fixture, adapter, and source-consumer checks before the relocated installed consumer or full canonical suite.
- **Claiming broader qualification.** The evidence remains generated-fixture, pinned-source, local macOS arm64 evidence; it does not establish CGB battery/RTC, hardware behavior, retail-game compatibility, or other targets.
</common_pitfalls>

<validation_architecture>
## Validation Architecture

1. **Short static/build preflight:** configure or reuse the established `build/check` tree with the existing pinned source and enabled GabbaBoy profile; build the source consumer and focused new targets. A first run should establish any fixture/adapter compile or link problem without starting the long native host route.
2. **Focused source CTests:** run the GabbaBoy feasibility/profile, source-session, refusal/boundary, and new media-copy/import tests by name. Check exact output marker and failure exits; test refusal cases for wrong type/size/identity/extent, unloaded instance, post-positive-advance import, and insufficient copy capacity.
3. **Source persistence preflight:** exercise the test consumer's save/import/restore and pre-rename failure case on scratch paths. Prove process A's literal media at progress 1, process B imports before advance and continues to 2, failed replacement leaves the previous selected envelope and acknowledgment byte-identical, and recovery reopens the exact prior save.
4. **Relocated installed package:** run the existing `gabbaboy_installed_consumer` route after focused source checks. CMake gives it a 1200-second timeout and serial scheduling; that timeout is a limit, not a measured duration. The route uses a relocated package and distinct installed consumer.
5. **Canonical verification:** use `scripts/check.sh` after short preflights for final local macOS arm64 source, installed, evidence-manifest, and host checks. This script also covers the pinned dependency and broader platform gates; the previous local run identified host-route and Nesturbator corpus checks as slower. No CI topology change is justified without a measured improvement.

No Phase 3 command was run during this research.
</validation_architecture>

<open_questions>
## Open Questions (RESOLVED)

1. **[RESOLVED] Profile versus loaded extent.** Keep `lf_profile.media_extent_bytes` at zero: `include/libfuturo/libfuturo.h` defines it as content-dependent and says successful `lf_copy_media` reports the loaded extent. The selected loaded MBC1 cartridge reports 8,192 bytes through `lf_copy_media`; no public struct changes are needed.
2. **[RESOLVED FOR PLANNING] Deterministic fixture progress.** Use the four-stage literal path in Plan 03-01: fresh cartridge RAM is all `$FF`; the first guest checkpoint writes progress `0`; the next writes `1`; a fresh process imports `1` before positive work and its next checkpoint writes `2`. The fixture builder and full-span oracle remain independent. Runtime byte/timing behavior still requires the planned source checks.
3. **[RESOLVED FOR PLANNING] Installed route duration.** Keep the existing 1,200-second CTest timeout as a safety bound and measure actual Phase 3 duration during qualification. The timeout is not a performance measurement; no CI change is justified before timing data exists.
</open_questions>

<sources>
## Sources

### Primary local sources (HIGH confidence)
- `build/gabbaboy/_deps/gabbaboy-src/include/gabbaboy/gabbaboy.h` — MBC1 admission and battery API contracts for the pinned v0.3.0 dependency.
- `src/gabbaboy_adapter.c` — current profile metadata, ROM selection, and probe-before-load flow.
- `src/synthetic.c` — public media dispatch currently returns `LF_UNSUPPORTED` for GabbaBoy.
- `src/nesturbator_adapter.c` — existing loaded-state, exact-span, copy and import patterns.
- `tests/installed-consumer/gabbaboy_session.c`, `tests/installed-consumer/gabbaboy_fixture.h`, and `tests/fixtures/gabbaboy/README.md` — source public consumer, generated fixture and provenance.
- `tests/installed-consumer/nesturbator_session.c` and `cmake/ExpectNesturbatorSaveRestart.cmake` — host envelope and fresh-process recovery patterns.
- `docs/contract.md` (LC-HOST-01), `docs/gabbaboy-profile.md`, `CMakeLists.txt`, and `scripts/check.sh` — public contract, current exclusions, test registration and canonical verification.
</sources>

<metadata>
## Metadata

**Research scope:** Existing GabbaBoy v0.3.0 battery API, LibFuturo adapter/media seam, generated consumer fixtures, host save contract and native test routes.  
**Confidence:** High for pinned-source/API facts and current checkout behavior; medium for route cost because Phase 3 has not been run.  
**Research date:** 2026-11-13  
**Valid until:** The pinned source/API and current CMake registration change.
</metadata>

---

*Phase: 03-dmg-battery-save-consumer-proof*  
*Research completed: 2026-11-13*  
*Ready for planning: yes*

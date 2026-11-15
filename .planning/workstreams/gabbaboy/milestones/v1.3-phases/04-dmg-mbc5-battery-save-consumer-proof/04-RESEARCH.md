# Phase 4: DMG MBC5 Battery Save Consumer Proof — Research

**Researched:** 2026-11-14  
**Domain:** C adapter integration, cartridge battery media, native source and installed consumers  
**Confidence:** High for the committed LibFuturo seam and selected fixture; medium for runtime behavior until the local route passes.

<user_constraints>
## User Constraints

- Support only generated DMG MBC5 type `$1B`, 32 KiB ROM (header code `$00`), and 8 KiB RAM (header code `$02`).
- Reuse the existing public `lf_copy_media` / `lf_import_media` API and keep the save envelope, files, replacement, and acknowledgment host-owned.
- Prove source and relocated installed consumers on local macOS arm64. Keep existing ROM-only, MBC1 `$03`, API 7/default-off, and Muhtari API 8 NTSC/PAL routes intact.
- Keep the GabbaBoy v0.3.0 pin, default-off packaging, public API/ABI, and CI topology. Do not claim broad MBC5, retail-game, hardware, power-loss, hosted, or other-platform support.
- Preserve all pre-existing dirty worktree changes. In particular, do not treat or stage the uncommitted CGB implementation as Phase 4 baseline. Never change live checkout/build permissions for isolation.
- Run short fixture/load/media checks before the several-minute canonical route. Do not change CI absent measured benefit.
</user_constraints>

<research_summary>
## Summary

The committed adapter accepts ROM-only DMG type `$00` and MBC1 battery type `$03`; its existing media handlers retain an 8,192-byte extent, generation baseline, and mapper-specific MBC1 identity. The pinned GabbaBoy v0.3.0 source exposes caller-buffered battery size/copy/import/generation functions and documents MBC5 `$1B` with the selected 32 KiB/8 KiB topology. This supports an adapter and consumer extension without a dependency update or public API change, but does not establish LibFuturo MBC5 support until the source and relocated installed routes pass.

Repository HEAD is `1901c0a` at research time. The previously committed v1.2 source has the MBC1 route; the shared working tree also has uncommitted CGB adapter, dispatcher, fixture, consumer, and CMake changes. Those changes overlap files Phase 4 will extend and cannot be treated as baseline. The resolved GSD configuration runs executors sequentially in this shared checkout. Preserve every dirty change, stage only MBC5 hunks from shared files, inspect the staged diff, and bind qualification to a clean temporary clone at the resulting commit. Never clean, reset, stash, or stage the dirty CGB work.

No tests were run for this research record. The existing v1.2 source and API 8 route measurements are historical baselines, not Phase 4 verification.
</research_summary>

<implementation_seams>
## Implementation Seams

| Seam | Committed baseline | Phase 4 direction |
|---|---|---|
| `src/gabbaboy_adapter.c::info_is_selected_rom` | Accepts ROM-only `$00` and MBC1 `$03` with exactly 8 KiB RAM; rejects other types, RTC, and rumble. Candidate probing precedes replacement. | Add only MBC5 `$1B`, 32 KiB ROM, 8 KiB RAM, and required battery flag. Preserve strict mode/flag checks and probe-before-replacement. |
| `lf_gabbaboy_load` | Captures exact battery extent and generation baseline for MBC1 `$03`. | Apply the same checks for `$1B`; require exact 8,192-byte native extent before reporting successful load. |
| `lf_gabbaboy_copy_media` / `lf_gabbaboy_import_media` | Caller-buffer copy, exact extent and identity, loaded-state and pre-positive-advance checks already exist. | Use a distinct MBC5 media identity such as `gabbaboy-dmg-mbc5-battery-v1`; keep the existing MBC1 identity and behavior. |
| `src/synthetic.c` | Public dispatch already routes media calls by owner to GabbaBoy handlers. | Preserve public signatures and existing dispatch; no public header or API revision change is indicated. |
| Fixture and source consumer | `tests/installed-consumer/gabbaboy_fixture.h`, `gabbaboy_oracle.h`, and `gabbaboy_session.c` cover the MBC1 save journey. | Add an independently documented 32 KiB MBC5 image and full-span 8,192-byte literal oracle; retain all MBC1 fixture bytes and expectations. |
| Installed consumer/evidence | `ExpectGabbaBoySaveRestart.cmake`, `relocate-gabbaboy.sh`, and result validators bind the installed package and process evidence. | Repeat the MBC5 journey using relocated artifacts only; bind fixture, source, media identity, package, consumer and oracle; reject missing, failed, skipped, or mismatched rows. |
| Build and docs | `CMakeLists.txt`, `scripts/check.sh`, `cmake/ValidateGabbaBoyResults.cmake`, and `docs/gabbaboy-profile.md` define existing routes/contracts. | Register required MBC5 rows in the current route and add a separate support record. Keep the current CI job topology and API/ABI. |

</implementation_seams>

<identity_and_persistence>
## Identity, Generation, and Persistence

- MBC1 and MBC5 both expose 8 KiB but represent different cartridge mappings. Keep the committed MBC1 identity for compatibility and add an explicit MBC5 identity. This is an accepted additive identity choice; reconsider generalization only if another mapper or a consumer requirement demands one normalized identity.
- The DMG profile currently reports API revision 1 / behavior revision 2. Adding a supported cartridge behavior increments only `behavior_revision` to 3; public API/ABI and the existing profile/configuration IDs remain unchanged.
- Keep `lf_profile.media_extent_bytes` content-dependent at zero. For loaded `$1B`, report exactly 8,192 bytes through `lf_copy_media`.
- Subtract the native generation at load from current GabbaBoy generation. `guest_generation` is a guest media change token, not host durability or save revision.
- Validate the host record's content/profile/configuration/media identity/extent/payload before import; import before any positive guest advance. Preserve the existing pre-rename injection as orderly replacement recovery only.
- Inspect the existing host envelope before changing its test-only format. Prefer its current generic identity field; if it is MBC1-specific, make only a narrow consumer-format change and explicitly preserve the existing MBC1 route.

</identity_and_persistence>

<fixture_and_evidence>
## Fixture and Evidence

Use a separate generated 32,768-byte image with `$0147=$1B`, `$0148=$00`, `$0149=$02`, valid header checksum, recorded generation provenance/license, and SHA-256. The fixture builder and ROM content are project-authored under repository Apache-2.0 `LICENSE` (`cfc7749b96f63bd31c3c42b5c471bf756814053e847c10f3eb003417bc523d30`); the image contains no third-party/game/boot-ROM bytes. Bind the fixture-source digest, generated image digest, provenance record hash, license identifier, and license-file digest in both route reports and validators. Expected battery bytes must come from an independent literal oracle, including the complete erased tail and guest-written progress; do not derive expected bytes through GabbaBoy's copy/export API. Keep the existing MBC1 fixture and digest stable.

Source and installed consumers should each establish erased state, guest-written bytes, a stable independent full-span copy, exact identity/extent/generation, wrong identity/extent refusal without mutation, import before positive advance in a fresh process, a second literal checkpoint, malformed-envelope refusal before import, and pre-rename recovery of the previous complete record. The relocated process must use the moved install and staged consumer artifacts while checkout/build paths are denied using the established per-process mechanism, never permission changes on live paths.
</fixture_and_evidence>

<validation_architecture>
## Validation Architecture

1. **Short source preflight:** build the opt-in source consumer against the pinned dependency, generate/hash the exact MBC5 fixture, and run focused profile/load, full-span copy/import, refusal, and source save/restart cases. Confirm wrong topology does not replace a usable guest and every refusal preserves state/output.
2. **Source persistence route:** exercise writer, validator, restorer, malformed-envelope controls, and pre-rename failure in separate processes and scratch paths. Require import-before-positive-advance, exact old-save recovery, and independent literal checkpoints.
3. **Relocated installed route:** run the MBC5 journey from the installed consumer with checkout/build denial, package/source/fixture/consumer fingerprints, and required-result validation. This is the public package boundary, not a source-only shortcut.
4. **Canonical local route:** after short checks pass, run `bash scripts/check.sh`, then sequentially run `bash scripts/check-muhtari-api8.sh`. The last recorded v1.2 run took 410.65 seconds in CTest for the first route and 100.70 seconds for API 8; treat these as historical estimates and use preflights before starting the long route. Do not optimize or alter CI based on a single local measurement.
5. **Evidence controls:** deliberately wrong oracle/identity/report mutations must fail; missing, failed, unexpected-skip, or mismatched required rows must not produce a passing aggregate. Keep all automated verification agent-run; no user-only UAT is expected.

### Proposed route commands

- Focused source: configure `build/gabbaboy-v13-phase4` with the local macOS arm64 Clang/SDK and both pinned cores enabled, then run exact `gabbaboy_source_mbc5_*` selectors with `--no-tests=error`.
- Relocated installed consumer: `gabbaboy_installed_mbc5_media`, `gabbaboy_installed_mbc5_refusals`, `gabbaboy_installed_mbc5_save_restart`, `gabbaboy_installed_mbc5_save_envelope_refusals`, and `gabbaboy_installed_mbc5_oracle_controls`; require per-row `installed_test_result=<test>|passed` markers.
- Canonical local route: `bash scripts/check.sh`, followed only after it exits successfully by `bash scripts/check-muhtari-api8.sh`.

These are proposed checks, not run for this research record. The planner must verify test names against the current committed CMake route and give every runnable plan command an observable failure condition.
</validation_architecture>

<open_questions>
## Planning Resolutions

1. **Host envelope identity:** The envelope has a fixed 48-byte media-identity field, but `gabbaboy_session.c` currently validates the MBC1 string through a constant. Parameterize the consumer-side expected identity and use `gabbaboy-dmg-mbc5-battery-v1` for MBC5. Keep envelope version 1, field widths, checksum layout, and MBC1 behavior unchanged; this is no public save format.
2. **Dirty source attribution:** `workflow.use_worktrees=false` is the resolved GSD setting, so phase tasks run sequentially in the shared checkout. Use a new focused build path, preserve all dirty edits, stage only MBC5 hunks from mixed files, inspect the staged diff before each commit, and stop if a mixed CGB hunk cannot be separated safely. After the MBC5 commit, verify the exact source identity in a temporary clean clone. Do not clean/reset/stash the shared checkout, and do not change checkout/build permissions.
3. **Test names and result markers:** Required source tests are `gabbaboy_source_mbc5_profile`, `gabbaboy_source_mbc5_admission`, `gabbaboy_source_mbc5_media`, `gabbaboy_source_mbc5_refusals`, `gabbaboy_source_mbc5_save_restart`, `gabbaboy_source_mbc5_save_envelope_refusals`, and `gabbaboy_source_mbc5_save_oracle_controls`. Required installed rows add the `gabbaboy_installed_mbc5_` prefix for media, refusals, save restart, save-envelope refusals, and oracle controls. Core markers include exact media identity/extent/load-relative generation (`generation=0,1,2 import=changed+1`), refusal preservation, separate writer/restorer process identity, and oversized-envelope rejection. Each installed row records `installed_test_result=<exact-CTest-name>|passed` and is attributed to its own CTest section.
</open_questions>

<sources>
## Sources

- `.planning/workstreams/gabbaboy/research/v1.3-mbc5/SUMMARY.md`, `STACK.md`, `ARCHITECTURE.md`, and `PITFALLS.md` — pinned dependency, MBC5 topology, and proposed route.
- `.planning/workstreams/gabbaboy/milestones/v1.2-phases/03-dmg-battery-save-consumer-proof/03-RESEARCH.md` and `03-QUALIFICATION.md` — committed MBC1 route and historical local timings.
- Committed `src/gabbaboy_adapter.c`, `src/synthetic.c`, `include/libfuturo/libfuturo.h`, and `cmake/GabbaBoyProbe.cmake` — actual public and adapter seams.
- `tests/installed-consumer/gabbaboy_session.c`, `gabbaboy_fixture.h`, `gabbaboy_oracle.h`, `ExpectGabbaBoySaveRestart.cmake`, and `relocate-gabbaboy.sh` — source/installed consumer patterns.
- `.planning/workstreams/gabbaboy/STATE.md` and `04-CONTEXT.md` — accepted scope and dirty-worktree rule.

</sources>

**Research date:** 2026-11-14  
**Validation status:** Research only; no Phase 4 checks run.

*Phase: 04-dmg-mbc5-battery-save-consumer-proof*  
*Research completed: 2026-11-14; locally synthesized after bounded agent handoff*  
*Ready for planning: yes*

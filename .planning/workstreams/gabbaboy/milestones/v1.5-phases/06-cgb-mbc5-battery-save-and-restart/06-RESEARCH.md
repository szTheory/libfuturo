# Phase 6 Research: CGB MBC5 Battery Save and Restart

**Workstream:** `gabbaboy`
**Phase:** 6
**Researched:** 2026-11-15
**Confidence:** High for API/source seams; medium for the new CGB runtime path until it is implemented and qualified.

## Summary

The pinned GabbaBoy v0.3.0 already exposes caller-buffered battery size/copy/import and generation functions. Its cartridge table recognizes MBC5 type `$1B` as battery-backed; its header probe reports cartridge type, ROM/RAM sizes, flags, and CGB execution mode before load. The selected 32 KiB / 8 KiB topology is within that pin's accepted envelope. These establish dependency capability only.

At committed LibFuturo `dc23b901e838ba7d878ca050bd79edd29a8ec6ab`, the CGB adapter branch admits only ROM-only media. The existing DMG MBC5 route is the nearest implementation and consumer pattern, but its identity is explicitly DMG-scoped. Extend admission and identity by both profile and mapper, preserve import-before-positive-advance behavior, and reuse the consumer-owned save envelope and existing source/installed evidence path. No public API or dependency change is indicated.

The shared worktree is dirty. CGB playback consumer, fixture, support, staging, CMake, and unrelated browser-host changes are experiments or prior work; none is proof of CGB battery persistence. Preserve all of them and inspect their exact diffs before editing. v1.4's source/installed route passed once after its staged-header issue was fixed; do not repeat that v1.4 route. Phase 6 needs its own evidence for its new behavior.

## Exact technical seams

| Seam | Current committed behavior | Phase 6 work |
|------|---------------------------|----------------|
| `src/gabbaboy_adapter.c::info_is_selected_rom` | DMG admits ROM-only, MBC1 `$03`, and MBC5 `$1B`; CGB admits only ROM-only mode(s). | Admit only native `GBB_MODE_CGB` type `$1B`, ROM-size code `$00` / 32,768 bytes, RAM-size code `$02` / 8,192 bytes, battery flag set, no RTC/rumble. Reject compatibility-mode battery and adjacent types/sizes before replacement. |
| Adapter profile/load state | CGB behavior revision is 1; accepted battery loads capture exact native extent and load-relative battery generation; `$03` and `$1B` identities are DMG-only. | Report CGB behavior revision 2, keep API revision and public layouts unchanged, query and require an exact 8,192-byte extent, and return a stable CGB-specific MBC5 identity. Keep profile-level media extent content-selected. |
| `lf_gabbaboy_copy_media` / `lf_gabbaboy_import_media` | Reuses caller-owned buffers, stages copy before publishing, checks identity/extent, and refuses import after positive advancement. | Reuse unchanged public operations; verify full span, destination sentinels, identity separation, generation semantics, exact extent, capacity and post-advance refusal. A changed import increments core generation once; identical import does not. |
| Generated fixtures/oracles | `gabbaboy_fixture.h` contains DMG save and CGB playback fixtures; the DMG MBC5 oracle is separate. | Add a separate native-CGB battery fixture and literal full-span oracle: `$143` native-CGB flag, `$147=$1B`, `$148=$00`, `$149=$02`, valid header checksum, no copied commercial bytes. Guest code must enable MBC5 RAM and write deterministic progress while untouched bytes remain `$FF`. |
| Consumer lifecycle | Existing DMG MBC1/MBC5 routes keep record encoding, file operations, digest, replacement, and fresh-process restore in the consumer. CGB media copy/import is not currently qualified. | Extend/reuse consumer helpers so writer, fresh restorer, envelope validation, import-before-advance, second progress checkpoint, malformed-record preservation, and controlled pre-rename recovery cover the CGB-specific identity. Keep filesystem and durable acknowledgment host-owned. |
| Installed evidence | `relocate-gabbaboy.sh` stages an independent consumer, links the installed package, runs through per-process checkout/build denial, and binds report identities. | Stage the new fixture/oracle headers and test sources explicitly, check them before configure/build, add CGB battery results and identity to installed/result validators, and bind source and installed results to the same fixture/core/source/install. |

## Core and public contract details

- GabbaBoy's pinned cartridge table includes `$1B` as MBC5 with battery and RAM; RAM code `$02` means 8 KiB. `gbb_probe_rom` can inspect the candidate header before mutating the live instance.
- The CGB profile reads header `$143` to select native CGB or compatibility behavior. Require native `GBB_MODE_CGB` for this battery topology; do not infer it from `cgb_flag` alone.
- `gbb_battery_size`, `gbb_copy_battery`, `gbb_import_battery`, and `gbb_battery_generation` use caller-owned spans. The core says failed imports leave RAM unchanged, changed imports increment generation once, and successful ROM replacement resets generation. New cartridge RAM starts at `$FF` as emulator policy, not a hardware power-on claim.
- `lf_copy_media` reports a generation relative to the successful load baseline. It is a guest-media change token, not the host record revision or durable acknowledgment. An identity must keep CGB MBC5 bytes distinct from the equal-sized DMG MBC5 record.
- Keep rejected content and invalid save records from replacing/mutating the live guest and previous complete save wherever the public contract promises preservation. Do not claim crash/power-loss recovery or cross-process locking.

## Dirty-work and prior-failure evidence

- The tracked adapter and public header were clean at research baseline; committed CGB admission remains ROM-only. Current dirty CGB playback fixture/session/report edits are not CGB battery implementation.
- The retained prior relocated MBC5 preflight at `/private/tmp/libfuturo-gabbaboy-relocate.trJkp4em` has a downstream build log showing the first failure: the staged consumer included `gabbaboy_mbc5_fixture.h`, but that header was absent from its staged source. The current `relocate-gabbaboy.sh` copies and checks both MBC5 fixture/oracle headers before compilation. The later v1.4 qualification passed; this historical failure is closed and should not trigger a repeated v1.4 run.
- Earlier consumer compilation also caught an undeclared battery extent identifier before the full route. Keep a changed-consumer compile/header check early. The latest v1.4 qualification record, not these earlier logs, is the passing evidence for that milestone.

## Recommended execution order

1. Add exact fixture/header checks and a cheap native-mode/header/checksum/load/media-size preflight. Compile the changed adapter and consumer objects with the generated CMake object rules before rebuilding downstream dependencies.
2. Build a vertical source-consumer path that admits the candidate, copies all bytes against independent literals, writes and saves progress, and imports it in a fresh process before positive advancement.
3. Add focused negative/refusal and controlled replacement-recovery checks; verify the active guest and prior complete record remain usable.
4. Stage and verify required fixture/oracle headers before configuring the relocated installed consumer. Run focused CGB battery installed cases before the canonical aggregate.
5. Run the canonical current-source `./scripts/check.sh` route once for Phase 6, then the established API 8 regression sequentially if the canonical path does not already cover it. Bind all reports to the actual tested source. Do not repeat without new evidence.

Use existing per-process path isolation or scratch fixtures; never chmod the live checkout/build tree. Keep CI topology unchanged unless actual route timings show repeatable avoidable work.

## Validation Architecture

| Layer | Observable check | Proposed command or evidence |
|-------|------------------|-----------------------------|
| Fixture/header preflight | Exact 32 KiB size, `$143/$147/$148/$149` bytes, header checksum, content digest, native mode, 8 KiB battery extent | Add a cheap deterministic fixture preflight to the existing GabbaBoy consumer/tool path; it must not require the full relocation suite. |
| Compile preflight | Changed adapter and consumer translation units compile before dependency-heavy or relocated work | Use generated `CMakeFiles/libfuturo.dir/build.make` and `CMakeFiles/gabbaboy_source_consumer.dir/build.make` object targets, followed by the source-consumer target only if needed. |
| Focused source consumer | Exact media identity/extent, every byte from the independent oracle, generation, import timing, fresh-process restore, and refusal preservation | Add separate CTest modes with result markers to the existing source consumer. |
| Installed consumer | Same workflow works from relocated installed package; staged inputs are complete; checkout/build denied; identities match source evidence | Existing `relocate-gabbaboy.sh` path and required report rows, extended for CGB MBC5. |
| Canonical compatibility | Current source suite, installed consumer route, result validation, and existing API regressions pass | `./scripts/check.sh`; preserve existing job topology. |

All Phase 6 behaviors should be automated. The long native route is gated by cheap exact-source fixture/header and compile checks; record the first failing stage and fix it before one scoped resume.

## Unresolved runtime questions

- Does the generated CGB guest expose the planned deterministic battery-RAM checkpoints under the pinned profile and exact fixture header?
- Does the adapter's CGB-specific identity and generation baseline remain correct across changed/identical import and a new process?
- Do the source and relocated installed consumer produce identical full-span save/restart behavior and refusal preservation?

Resolve these through the Phase 6 tests, not assumption or dependency-source evidence. Research ran no builds or tests.

## Sources

- `src/gabbaboy_adapter.c`, `include/libfuturo/libfuturo.h`, `tests/installed-consumer/gabbaboy_session.c`, `tests/installed-consumer/gabbaboy_fixture.h`, `tests/installed-consumer/relocate-gabbaboy.sh`, `tests/installed-consumer/CMakeLists.txt`, `cmake/ValidateGabbaBoyResults.cmake`, and `scripts/check.sh`.
- `build/gabbaboy/_deps/gabbaboy-src/include/gabbaboy/gabbaboy.h` and `build/gabbaboy/_deps/gabbaboy-src/docs/cartridge-and-saves.md` at the pinned GabbaBoy v0.3.0 source revision.
- `.planning/workstreams/gabbaboy/research/v1.5-cgb-mbc5-battery/SUMMARY.md` and `.planning/workstreams/gabbaboy/milestones/v1.2-phases/03-dmg-battery-save-consumer-proof/03-QUALIFICATION.md`, `.planning/workstreams/gabbaboy/milestones/v1.3-phases/04-dmg-mbc5-battery-save-consumer-proof/04-QUALIFICATION.md`.

---
*Phase research completed: 2026-11-15.*

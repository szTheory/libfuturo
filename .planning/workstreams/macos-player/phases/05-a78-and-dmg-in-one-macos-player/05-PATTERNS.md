# Phase 5: Existing Pattern Map

**Mapped:** 2026-11-19
**Scope:** Shared macOS A78 and GabbaBoy DMG player.

The current shared checkout contains substantial uncommitted work from unrelated workstreams, including PAL companion changes in several of the same host and test files. Treat the file paths below as analogs only. Preserve all pre-existing diffs and keep Phase 5 changes limited to its exact task hunks; do not stage whole shared files without confirming their complete diff.

| Phase 5 need | Existing analog | Pattern to follow |
|---|---|---|
| Select and validate profile | `src/macos-host/LFHostSession.m` (`profileIsSupported:`, open/load path) | Validate the complete `lf_profile` tuple and allocation bounds before reading/interpreting guest output. Keep public SDK calls serialized and shutdown ordered. Replace compile-time NTSC-only choice only in the A78/DMG product path; preserve compile-time PAL guards untouched. |
| Keep profile identity with a session | `LFHostSession`, `LFHostFrame`, host testing seams | Carry immutable selected profile metadata into each adapter; preserve existing frame generation and stale callback filtering. |
| Produce display output | `LFDisplayAdapter.m`, `LFGameView.m`, `LFDisplayTests.m` | Reuse indexed-to-RGBA surface snapshots and aspect-fit geometry. Add a separate DMG four-shade table; do not alter A78 warm palette or assume API-provided RGB metadata. |
| Feed native audio | `LFAudioOutput.m`, `LFAudioBufferPool.c/.h`, `LFHostAudioTests.m` | Keep bounded pool leases and callback-only pool retirement. Derive complete frame count from scalar values and channel count; retain A78 mono and preserve DMG stereo. |
| Track keyboard state | `LFInputState.m`, `LFHostInputTests.m` | Keep key-code identity, supported-button filtering, independent held-key state, and clear-on-focus/session-stop. Select mapping from profile and add DMG Return/Shift key codes. |
| Native app behavior | `LFHostApplication.m`, `run-native-smoke.sh`, `run-native-lifecycle.sh` | Extend the existing window and production app harness. Use standard `fullScreenPrimary`; verify transition does not recreate or reset session. Keep generated fixtures in build output. |
| Canonical product evidence | `scripts/check-macos-player.sh`, `tests/installed-macos-host/CMakeLists.txt` | Preserve installed-package/product-only separation. Add GabbaBoy to the arm64 canonical build and run host tests against the installed package, not private core entry points. |
| User-facing contract | `docs/native-macos-host.md`, Phase 1 and Phase 3 UI specs | Explain only selected A78/DMG routes, exact fixed DMG keys, unsupported CGB, host-owned DMG shade palette, and full-screen behavior. Preserve existing A78 claims and limits. |

## Shared-tree contamination boundary

- The full working tree is dirty across GitHub workflow, browser host, GabbaBoy/CGB, Playstead, PAL companion, and core profile work. No unrelated changes are part of this mapping.
- `.planning/workstreams/macos-player/config.json` has a separate existing edit; preserve it.
- `src/macos-host/*`, `tests/installed-macos-host/*`, `include/libfuturo/libfuturo.h`, and several scripts/docs have overlapping uncommitted edits. Before commit, review staged hunks and include only Phase 5 work. Do not revert or commit a whole file merely because a Phase 5 task touches it.
- The untracked `.planning/workstreams/macos-player-pal/` directory is a separate product path and remains out of Phase 5.

## Related contracts

- Phase scope and exact key map: [`05-CONTEXT.md`](05-CONTEXT.md).
- Native UI hierarchy and behaviors: [`05-UI-SPEC.md`](05-UI-SPEC.md).
- Phase 4 public DMG qualification: [`../04-gabbaboy-dmg-consumer-qualification/04-QUALIFICATION.md`](../04-gabbaboy-dmg-consumer-qualification/04-QUALIFICATION.md).

---
phase: 06-local-dmg-battery-saves
date: 2026-11-20
status: complete
---

# Phase 6 Code Patterns

| New or changed area | Closest existing pattern | Reuse guidance |
|---|---|---|
| Internal macOS save envelope and file store | `docs/muhtari-save-fixture.md`; `tests/installed-consumer/muhtari_save.c` | Reuse strict header/payload validation, same-directory temporary file, close + rename commit, exact reopen verification, and pre-rename failure injection. Keep the file format app-private, not a public SDK contract. |
| Session capture and restore | `src/macos-host/LFHostSession.m`; `include/libfuturo/libfuturo.h` | Keep `lf_load`, `lf_import_media`, `lf_advance`, `lf_copy_media`, and `lf_destroy` serialized on the existing owner queue. Import before the first positive advance; copy before destroying the instance. |
| Profile/content identity | `src/macos-host/LFHostSession.m`; `docs/gabbaboy-profile.md` | Capture a digest from the exact selected ROM bytes before the open method releases them. Validate profile/configuration and the mapper-specific SDK media identity plus exact extent. Do not key by path or trust `guest_generation` as a disk revision. |
| App close, quit, and cartridge replacement | `src/macos-host/LFHostApplication.m`; `tests/installed-macos-host/run-native-lifecycle.sh` | Join save capture to the already serialized drain and retain ownership through completion. Preserve the existing close/quit ordering and replacement retirement behavior. |
| Headless guest and save controls | `tests/installed-consumer/gabbaboy_session.c`; `tests/fixtures/gabbaboy/README.md` | Keep guest progress expectations literal and independent. Use temporary/build storage for mismatched-envelope and write-failure cases; verify old bytes and fresh recovery. |
| Hidden native process-restart proof | `tests/installed-macos-host/native-smoke-supervisor.m`; `tests/installed-macos-host/CMakeLists.txt` | Reuse bounded supervision and result records. Exercise the normal AppKit load/close path in exactly the process pair needed for restore; never expose the app or use the user's save directory in tests. |
| Player guide | `docs/native-macos-host.md`; `scripts/check-macos-player.sh --docs` | Extend the existing guide and its cheap required-copy checks. State orderly local save behavior and exact DMG/macOS limits; do not claim named-game, crash, or cross-platform compatibility. |

## Integration notes

- `LFHostSession` owns the critical core ordering. Pass the ROM digest into the session before the local ROM `NSData` is cleared.
- `LFHostApplication` owns active/retiring sessions and already waits for ordered stop during close/quit/replacement; avoid a second independent shutdown path.
- The current installed host has focused targets such as `host_dmg_session` and `native_lifecycle`. Add a headless store test and one supervised restart CTest rather than repeating display/audio/full-screen journeys.
- Keep test-only save-root overrides and injected failures out of the fixture-free product build, following the existing `LF_MACOS_HOST_TESTING` and product-boundary pattern.

## Pitfalls

- Import after an initial guest advance is too late: the session currently advances immediately after a successful load.
- Calling `lf_copy_media` from AppKit while the owner queue is advancing would violate the instance serialization contract.
- A valid file's bytes and identity must remain unchanged when parsing or the temporary write fails; do not truncate the target before replacement.
- Rename is the tested ordinary commit point, not a promise of power-loss durability. Do not overstate the guarantee in code or docs.
- Keep generated ROM and save artifacts under ignored build output and do not alter unrelated dirty worktree files or commit shared changes.

_Pattern map was completed inline from the inspected implementation and installed-consumer evidence after the delegated mapper did not save its artifact within the bounded follow-up._

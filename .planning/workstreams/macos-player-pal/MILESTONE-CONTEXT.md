# v1.0 Milestone Context: Native macOS PAL Companion

**Status:** Maintainer-authorized direction, 2026-11-19. Preserve the existing API 7 NTSC app and its current two-button controls; pursue PAL as a separate API 8 companion.

## Goal

Deliver a separate, PAL-focused macOS LibFuturo app that runs the released Muhtari API 8 `muhtari-pal-v1` profile through the product host, while keeping the existing API 7 `LibFuturo.app` behavior intact.

## Selected approach

Build a distinct PAL companion app against an API 8 LibFuturo package. Reuse the production macOS host implementation and its existing test seams, but package the companion under a distinct app name and bundle identifier. It is PAL-only for this milestone, so the app itself identifies the selected video standard and does not need a region selector. Keep the current API 7 app and its NTSC `muhtari-ntsc-v1` default unchanged.

The API 8 PAL input mask does not expose Button 2 or Reset. The companion must present and accept only controls supported by that profile; do not silently drop those controls from the existing NTSC app. The PAL profile does not offer media, persistent saves, or snapshots. Its documented profile has no PAL palette contract, so the existing indexed-color presentation may be reused only with the approximation and lack of hardware calibration clearly stated.

## Evidence and recommendation

The current player is pinned to Muhtari API 7, accepts `muhtari-ntsc-v1`, assumes a 320×242 frame, caps audio packets at 801 samples, and schedules frames using the NTSC rate. Muhtari API 8 provides `muhtari-pal-v1` at 320×292, cadence 3,546,894/71,051 frames per second, 48 kHz mono signed 16-bit audio, and a 962-sample maximum. The API 8 NTSC profile is `muhtari-ntsc-v2`, so replacing the existing app's package would also change its default profile identity.

The API 7 mask supports the two fire buttons and Reset used by the current app. The API 8 PAL mask (`0xF1F1`) omits Button 2 and Reset. The package currently builds one Muhtari API revision and one adapter; both revisions export overlapping C symbols. Linking both revisions into the current process is unsupported and risks symbol collisions.

The fan-out review compared three options:

| Option | Consequence | Decision |
|---|---|---|
| Replace the existing player with API 8 | Enables PAL in one package but changes the default profile identity and loses current Button 2 and Reset behavior. | Rejected to preserve current dogfood behavior. |
| Ship a separate API 8 PAL companion | Adds a second app and qualification lane; leaves the current API 7 app intact. PAL UI must disclose its reduced input and unsupported state/media features. | **Selected as the least disruptive path.** |
| Link API 7 and API 8 into one app | Requires symbol isolation or a larger process-boundary architecture that the current package does not support. | Deferred; do not introduce dual-runtime linking. |

The existing canonical API 8 source and relocated installed-consumer route already verifies the PAL core profile. The companion milestone should add product-host coverage over that route without cloning or weakening the core qualification. Existing code areas include `src/macos-host/LFHostSession.m`, `LFDisplayAdapter.{h,m}`, `LFAudioBufferPool.h`, `LFInputState.m`, `src/macos-host/CMakeLists.txt`, and `scripts/check-macos-player.sh`.

## Scope

- Add a separate PAL companion app and API 8 product build while preserving the API 7 app's identity, behavior, and two-button controls.
- Drive frame validation, display geometry, scheduling, and audio capacity from the selected PAL profile metadata and its exact cadence.
- Restrict PAL companion input to API 8 PAL-supported controls, including no Button 2 and no Reset injection.
- Verify lifecycle, error cleanup, rendering through all 292 rows, timing, audio bounds, package identity, notices, and absence of bundled game content.
- Reuse existing dependencies and the canonical API 8 qualification path; add no dependency and make no public C API/ABI change.

## Out of scope and claims

- Replacing or changing the current API 7 NTSC app, or linking API 7 and API 8 into one process.
- Button 2, console Reset, media import, persistent game saves, snapshots, and state migration in the PAL companion.
- Hardware timing/color calibration, pixel-aspect claims, named retail-game compatibility, or broad PAL support claims. Repeatable content evidence uses generated diagnostic fixtures only.
- Writes, releases, or operational runs in Muhtari, Playstead, or another sibling repository.
- Hosted CI dispatch without a matching exact source/ref/workflow. The current shared checkout has no source/ref mapping; preserve that external gate while completing local work.
- A public software release unless the exact source/artifact, hosted route, signing, and notarization gates are all satisfied. This milestone can complete its local product and qualification work without claiming a public release.

## Verification posture

Use the existing canonical API 8 source/relocated-consumer checks for core behavior and add targeted macOS product-host checks that exercise the API 8 installed package through the companion. Keep the current API 7 product checks unchanged and run them as a regression control. Use generated diagnostics and literal output oracles. Avoid repeating API 8 setup in CI if its validated installed prefix can feed the PAL host check; inspect actual job timings before proposing further CI optimization.

## Primary references

- `docs/muhtari-profile.md` — LibFuturo's API 8 PAL profile contract and explicit limits.
- `scripts/check-muhtari-api8.sh` — canonical API 8 source and relocated installed-consumer route.
- `src/muhtari_adapter.c` — API 8 profile identity and metadata.
- `src/macos-host/LFHostSession.m` — profile, frame, scheduler, input, and lifecycle integration.
- `src/macos-host/LFDisplayAdapter.{h,m}` and `src/macos-host/LFAudioBufferPool.h` — current display and audio bounds.
- `src/macos-host/LFInputState.m` — current keyboard controls.
- `https://github.com/szTheory/muhtari/blob/v0.12.0/docs/pal-tests.md` — pinned upstream PAL diagnostic scope; diagnostics do not establish hardware calibration or retail-game playability.
- `https://developer.apple.com/human-interface-guidelines/pop-up-buttons` and `https://developer.apple.com/documentation/appkit/nssavepanel/accessoryview` — reviewed during selector UX analysis; no selector is needed for the separate PAL-only companion.


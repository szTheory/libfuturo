# v1.0 Research: Native macOS PAL Companion

**Date:** 2026-11-19  
**Scope:** Read-only product-host, package, input, rendering, audio, UX, and qualification review. No source edits, tests, or Git operations were performed as part of the review.

## Findings

### Product and package boundary

- The existing `scripts/check-macos-player.sh` configures API 7, builds the current `LibFuturo.app`, and validates `muhtari-ntsc-v1`.
- The project config selects one Muhtari API revision and one adapter/package identity at a time. API 7 and API 8 variants export overlapping C symbols, so putting both variants into the current process is unsupported.
- Replacing the current app with API 8 would change its NTSC profile identity to `muhtari-ntsc-v2` and remove Button 2 and Reset support from that app.
- A separate API 8 companion is the smallest route that preserves the existing app and avoids a dual-runtime refactor.

### macOS host seams

- `LFHostSession` currently validates NTSC profile metadata, uses fixed NTSC deadline arithmetic, and injects Reset.
- The display path hardcodes 320×242. PAL is 320×292 and every host frame/presentation layer must accept all rows and the exact byte count.
- The audio pool has an 801-sample hard maximum. PAL reports a 962-sample maximum, so packet allocation and validation must follow profile capacity.
- The current NTSC palette is a local approximation. The PAL profile has no palette or pixel-aspect calibration contract; color output must not be described as calibrated PAL.
- API 8 PAL exposes Button 1 and directional input through mask `0xF1F1`, but not Button 2 or Reset. Tests should prove unsupported bits and reset injection are not sent.
- PAL media and snapshots are unsupported. The companion must not show save, snapshot, or media-import controls.

### UX and accessibility

- A visible, labeled pop-up is appropriate when a single app lets users choose mutually exclusive video standards. In this milestone, PAL is a separate PAL-only app, so a selector would add an irrelevant option and obscure the API/package distinction.
- The app name and window/product copy should identify it as the PAL companion. Supported keyboard controls should be described accurately; no UI or help text should advertise Button 2 or Reset.
- Existing picker behavior can remain the entry point for user-supplied content. Do not bundle game content.

### Qualification and CI

- `scripts/check-muhtari-api8.sh` is the canonical source plus relocated installed-consumer route for the core PAL profile. Keep it authoritative; `--focus` is not a substitute for the full route.
- A native PAL product test must prove the macOS host is actually built and linked against the relocated API 8 package. Core tests do not establish AppKit rendering, the host scheduler, or audio-pool capacity.
- Preserve the existing API 7 player checks as a control. Add only host-specific PAL coverage to the native route; do not rerun the entire API 8 core setup if the already-qualified installed prefix can be reused.
- No timing data was reviewed that justifies cache, sharding, or concurrency changes. Measure job critical-path/setup time before any CI optimization.
- Keep LaunchServices smoke outside the restricted relocation sandbox because AppKit ignores launch arguments in sandboxed `NSWorkspaceOpenConfiguration`; use installed host tests for path-isolated checks.

## Recommendation

Build a separate PAL-only API 8 companion with a distinct product identity, reuse the production host code, and keep the existing API 7 app unchanged. Make host metadata, frame geometry, scheduling, and audio capacity profile-driven. Constrain the PAL control surface to the profile's supported input. Keep core PAL qualification canonical and add a macOS product consumer lane that proves the host behavior through the installed API 8 package.

## Sources

- Local: `docs/muhtari-profile.md`, `src/muhtari_adapter.c`, `cmake/MuhtariProbe.cmake`, `CMakeLists.txt`.
- Local: `scripts/check-macos-player.sh`, `src/macos-host/LFHostSession.m`, `LFDisplayAdapter.{h,m}`, `LFAudioBufferPool.h`, `LFInputState.m`, `.github/workflows/native.yml`.
- Pinned primary source: [Muhtari v0.12.0 PAL diagnostics](https://github.com/szTheory/muhtari/blob/v0.12.0/docs/pal-tests.md).
- Apple UX source: [Pop-up buttons](https://developer.apple.com/human-interface-guidelines/pop-up-buttons), [NSSavePanel accessory view](https://developer.apple.com/documentation/appkit/nssavepanel/accessoryview).


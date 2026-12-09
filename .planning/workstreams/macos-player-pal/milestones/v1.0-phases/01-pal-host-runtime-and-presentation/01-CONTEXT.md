# Phase 1: PAL Host Runtime and Presentation - Context

**Gathered:** 2026-11-19  
**Status:** Ready for planning

<domain>
## Phase Boundary

Make the production macOS host able to run Muhtari API 8's exact `muhtari-pal-v1` profile through a separate PAL-focused app build. This phase covers profile validation, scheduling, full-frame display, bounded audio, supported input, and session lifecycle. Product bundle packaging and relocated installed-consumer qualification are Phase 2.

</domain>

<decisions>
## Implementation Decisions

### API and product boundary
- Preserve the current API 7 NTSC app, its `muhtari-ntsc-v1` default, Button 2 controls, and Reset behavior.
- Build a separate API 8 PAL companion; do not link both Muhtari revisions into one process.
- Reuse production host code and select the profile at build/configuration boundaries. The companion is PAL-only for v1.0, so no profile selector is needed.

### Host behavior
- Validate video/audio/profile metadata against `muhtari-pal-v1`, including 320×292 indexed video, 3,546,894/71,051 cadence, and 48 kHz mono signed 16-bit audio with a 962-sample maximum.
- Derive scheduler deadlines and output-buffer limits from selected profile metadata; do not retain NTSC-only arithmetic or 801-sample assumptions on the PAL path.
- Preserve the complete 292-row frame through display conversion and app presentation.
- Forward only controls supported by the PAL profile. Do not map or inject Button 2 or Reset in the PAL companion.
- Preserve serial open/replacement/stop/error cleanup and exactly-once resource release.

### Display and claims
- Reuse the existing indexed-color display implementation only with product copy that says its palette is approximate and not hardware-calibrated; the PAL profile does not define a calibrated palette or pixel-aspect ratio.
- Use generated diagnostic content and literal output oracles. Do not add game content or claim named-game/retail compatibility.
- Do not add media, save, or snapshot UI because the PAL profile does not advertise those capabilities.

### Verification
- Keep the current API 7 player route as a regression control.
- Add focused PAL host tests for profile identity and metadata, full-frame geometry, exact-rate scheduling, 962-sample audio, unsupported input/reset, and failure/stop lifecycle.
- Phase 2 must test the PAL host against the relocated API 8 package and retain the canonical API 8 core route.

### the agent's Discretion
- Choose the smallest profile-aware internal representation that avoids duplicating host logic and keeps API 7 behavior stable.
- Add no dependencies or public C API/ABI changes.
- If a host assertion conflicts with the pinned API 8 contract, stop and resolve the contract mismatch instead of weakening checks.

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Product scope and accepted profile
- `.planning/workstreams/macos-player-pal/MILESTONE-CONTEXT.md` — accepted separate-companion architecture and compatibility limits.
- `.planning/workstreams/macos-player-pal/REQUIREMENTS.md` — locked PAL-02 through PAL-08 acceptance requirements.
- `.planning/workstreams/core-profiles/MILESTONE-CONTEXT.md` — released API 8 PAL profile decision, consumer contract, and unsupported capabilities.
- `docs/muhtari-profile.md` — exact public profile metadata and boundaries.

### macOS host implementation
- `src/macos-host/LFHostSession.m` — profile selection, frame/session lifecycle, scheduling, and input forwarding.
- `src/macos-host/LFDisplayAdapter.h` and `src/macos-host/LFDisplayAdapter.m` — display dimensions and indexed-pixel conversion.
- `src/macos-host/LFAudioBufferPool.h` — audio packet capacity.
- `src/macos-host/LFInputState.m` — keyboard input mapping.
- `tests/installed-macos-host/LFHostTimingTests.m`, `LFHostAudioTests.m`, `LFHostInputTests.m`, `LFHostTests.m`, and `LFDisplayTests.m` — existing native host test patterns.
- `scripts/check-macos-player.sh` — current API 7 product build and regression route.
- `scripts/check-muhtari-api8.sh` — canonical API 8 source and relocated installed-consumer route.

### Upstream diagnostic limits
- `https://github.com/szTheory/muhtari/blob/v0.12.0/docs/pal-tests.md` — pinned PAL diagnostic describes software profile checks, not hardware calibration or retail-game playability.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `LFHostSession` already owns per-session profile, metadata buffers, timer, input, error, and stop lifecycle; adapt its fixed profile assumptions rather than duplicating the session implementation.
- `LFDisplayAdapter` and the AppKit host view already convert/display indexed frames and preserve nearest-neighbor presentation.
- Existing test-only clock, output allocator, session observer, and result mutation seams can exercise profile-driven timing, capacity, and cleanup deterministically.

### Established Patterns
- The API revision is a build/package choice; each product uses one `libfuturo` package.
- The app host consumes the public `lf_*` API; tests must not rely on private Muhtari symbols or in-tree core internals.
- Audio and frame output are bounded from profile metadata, and failed/terminal paths must stop publishing output.

### Integration Points
- `src/macos-host/CMakeLists.txt` and root package metadata select which API revision the product links.
- `LFHostApplication.m` verifies display output size and presents host frames.
- `LFHostSession.m`, `LFDisplayAdapter`, `LFAudioBufferPool`, and `LFInputState` contain the NTSC assumptions that need profile-aware behavior.
- The current API 7 script remains an independent regression route; Phase 2 will add the companion's API 8 installed-consumer route.

</code_context>

<specifics>
## Specific Ideas

Keep the companion PAL-only in this milestone. Its name and copy should make the PAL path clear, while retaining the existing picker and user-supplied-content boundary. Do not add a selector that suggests API 7/API 8 can be switched within one process.

</specifics>

<deferred>
## Deferred Ideas

- API 7/API 8 dual-runtime support or process isolation.
- Additional profiles, PAL-specific calibrated palette/aspect behavior, hardware validation, retail-title compatibility, Button 2/Reset, media, saves, and snapshots.
- Public distribution until exact-source CI, signing, notarization, and artifact-identity gates are available.

</deferred>

---
*Phase: 1-pal-host-runtime-and-presentation*  
*Context gathered: 2026-11-19*


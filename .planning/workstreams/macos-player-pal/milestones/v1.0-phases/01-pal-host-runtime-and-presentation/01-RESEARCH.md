# Phase 1 Research: PAL Host Runtime and Presentation

**Date:** 2026-11-19  
**Scope:** Code-backed implementation and verification research for `PAL-02` through `PAL-08`.

## Recommended implementation shape

Keep the host implementation shared and make its session/display/input assumptions profile-aware. Build the PAL companion against a separate API 8 install prefix and compile/link one Muhtari revision into each app. Do not create a second host implementation or attempt to link API 7 and API 8 together.

The current NTSC product route is a useful compatibility oracle. Preserve its explicit profile identity, dimensions, key map, Reset behavior, and product bundle path while adding the PAL variant. Existing native tests have many literals for 320×242 and 801 samples; parameterize only where the production code becomes profile-aware, and retain explicit API 7 assertions so generalized code cannot silently change the old app.

## Code seams

### Session and exact cadence

- `LFHostSession.profileIsSupported:` in `src/macos-host/LFHostSession.m` accepts only `muhtari-ntsc-v1`, input mask `0x1F3F3`, 320×242, 801 samples, and NTSC cadence.
- `openContentAtPath:` queries and creates that same fixed profile. After load it already allocates frame/audio storage from `lf_profile`, which is a good basis for PAL.
- `advanceOne` hardcodes stride 320 and validates 320×242 results even though it tracks `_videoBytes`; use the selected profile's width, height, stride, and checked extent consistently.
- `lf_deadline`, `scheduleNextDeadline`, and overdue-frame recovery hardcode the inverse NTSC cadence. Preserve integer rational arithmetic and overflow guards while supplying the profile's rate numerator/denominator. Test exact deadline boundaries and overdue recovery against an independent rational oracle.
- Existing test clock/observer seams can assert selected rate, missed deadlines, sampled input, per-call capacity, and exactly-once cleanup without wall-clock flakiness.

### Display and AppKit presentation

- `LFDisplayAdapter.h` fixes `LFDisplayHeight` at 242; `LFDisplayAdapter.m` uses compile-time dimensions for input extent, RGBA allocation, and aspect fitting.
- `LFHostApplication.m` has additional fixed 320×242 checks and geometry/oracle loops in production-view instrumentation. The actual presentation surfaces need selected dimensions, and test-only geometry checks must be explicit for both products.
- Verify a literal row at y=291 through raw session output, display conversion, `CGImage`, and app-view capture. Checking only the final buffer length can miss a dropped last row.
- The palette is a fixed warm NTSC approximation copied with bundled notices. The PAL profile supplies indexed bytes but no calibrated palette or aspect contract. Reusing it is an approximation; keep that limitation in app/docs and avoid a PAL-color-accuracy claim.

### Audio capacity

- `LFHostSession` derives `_audioCapacity` from `max_audio_samples_per_call`, but `LFAudioBufferPool.h` rejects packet sizes above the global 801-frame constant.
- Make the pool maximum/configuration profile-capacity aware while retaining the fixed five-slot queue and current race/lifetime controls. Accept exactly 962 and reject 963; retain 801 coverage on the API 7 route.
- The profile format is already supported as 48 kHz, mono, native-endian signed 16-bit; no audio-format or new dependency change is required.

### Input and lifecycle

- `LFInputState.m` maps X/G to Button 2 and R to the API 7 Reset bit. `LFHostSession` also injects a queued Reset pulse on advance.
- API 8 PAL mask `0xF1F1` contains direction and Button 1 bits only. Configure/filter the PAL companion to expose those bits; unsupported Button 2 and Reset must not reach `lf_set_input`, and a Reset request must not be queued/injected for PAL. API 7 retains its existing mappings.
- Keep current serial replacement and error cleanup. Add a PAL-specific open/advance failure check showing the prior resources are stopped once, no frame/audio is published after terminal failure, and a new open can recover where existing behavior promises retry.

## Verification strategy

Use a cheap compile/configuration preflight for the API 8 host target before any dependency-heavy full route. Then run focused deterministic installed-host tests for:

1. API 8 PAL profile identity, full supported metadata, and refusal when any required field is wrong.
2. One startup frame plus steady advances whose exact deadlines follow 3,546,894/71,051 Hz; boundary and overdue cases must not use NTSC values.
3. 320×292 byte extent/stride and independent literal checks at top, middle, and final row, including the final app-view geometry.
4. Audio requests at 961, 962, and 963 samples and queue/callback cleanup at the maximum.
5. Direction/Button 1 delivery, Button 2 refusal/absence, and no Reset pulse.
6. PAL load, advance failure, replacement, close, and post-close no-output behavior.
7. Existing API 7 profile, output, keyboard, reset, pause, picker, and bundle checks unchanged.

Phase 2 should add the host suite to a relocated API 8 package route and prove compile/link paths use that prefix. Reuse the canonical API 8 source/installed profile qualification rather than duplicating its setup. Keep LaunchServices launch-argument checks outside the restricted relocation sandbox; run product UI smoke only through the established unsandboxed bounded route.

## Known risks and constraints

- A broad refactor can accidentally change API 7's scale/aspect, keyboard map, or timing; retain explicit dual-profile tests, not just shared helper tests.
- Dynamic dimensions must be bound to validated profile metadata before allocation and checked at the core result boundary to prevent overflow or mismatched presentation surfaces.
- Per-profile input behavior should be represented by the queried profile's input mask, not by assuming that named API 7 constants are valid for API 8.
- The API 8 core's own PAL test already validates core timing, frame/audio literals, input, refusals, and unsupported state/media features. Host tests should focus on the AppKit consumer seam and not duplicate those core cases.
- Hosted execution remains unavailable until the exact tested source is mapped to a remote ref containing the selected workflow. Do not treat local tests or a different PR as that binding.

## Primary sources

- `docs/muhtari-profile.md` — API 7 and API 8 PAL profile metadata, input mask, output bounds, and unsupported capabilities.
- `tests/installed-consumer/muhtari_pal.c` and CTest registration in `CMakeLists.txt` — independent core PAL literal oracle and canonical core consumer.
- `src/macos-host/LFHostSession.m`, `LFDisplayAdapter.{h,m}`, `LFHostApplication.m`, `LFAudioBufferPool.h`, and `LFInputState.m` — exact host assumptions above.
- `tests/installed-macos-host/LFHostTimingTests.m`, `LFDisplayTests.m`, `LFHostAudioTests.m`, `LFHostInputTests.m`, `LFInputTests.m`, and `LFHostTests.m` — current test harness and regression patterns.
- `scripts/check-macos-player.sh`, `scripts/check-muhtari-api8.sh`, and `.github/workflows/native.yml` — product/core build and CI routes.
- [Muhtari v0.12.0 PAL diagnostic](https://github.com/szTheory/muhtari/blob/v0.12.0/docs/pal-tests.md) — upstream says its PAL checks are software diagnostics and do not establish hardware calibration or retail-game playability.


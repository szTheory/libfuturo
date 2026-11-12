# Feature Landscape — PAL Playback in the Browser Host

**Domain:** Browser-hosted console emulation through LibFuturo's installed Emscripten consumer  
**Researched:** 2026-11-12  
**Confidence:** High for the repository's current NTSC-only boundary and the released PAL profile contract; medium for the exact user-facing presentation because this consumer is a qualification/reference host rather than a general-purpose player.

## Table Stakes

| Feature | Why expected | Complexity | Notes |
|---|---|---:|---|
| Explicit, labeled NTSC/PAL selection | Regional profiles change machine timing and visible output. Users need to know which behavior they selected; selecting by filename or guessed content is unsafe. | Medium | Keep NTSC selected by default. Use a native `<select>` with an explicit visible `<label>`, and lock it once content is selected or a session is active. The public API chooses profile and configuration explicitly. |
| Profile-specific identity and configuration | A profile label alone does not prove the adapter created the matching core/configuration. | Medium | NTSC remains `muhtari-ntsc-v2` / `muhtari-ntsc-battery-diagnostic`; PAL is `muhtari-pal-v1` / `muhtari-pal-joystick-default`. Query and validate the full profile metadata before reading selected content or advancing. |
| Correct visible raster and buffer bounds | PAL is taller than NTSC. Reusing a 320×242 pixel or audio buffer for PAL can truncate output or reject a valid call. | Medium | Use 320×242 for NTSC and 320×292 for PAL. Allocate/index by the active profile's validated dimensions and audio capacity. Resizing a canvas resets its rendering context and bitmap, so resize only during a controlled profile transition and recreate the `ImageData` buffer. |
| Profile-specific frame pacing | A shared NTSC cadence would make PAL run at the wrong speed or accumulate timing drift. | Medium | Keep the existing rational phase-carry scheduler and derive the interval from validated profile metadata. PAL's released profile reports 3,546,894/71,051 fps; exercise deterministic due and delayed callbacks. Do not round the ratio into a floating-point interval as the sole timebase. |
| Profile-specific 48 kHz mono audio bounds | The host must size each PCM copy correctly and distinguish fractional sample cadence from a constant per-frame count. | Medium | Both selected profiles expose 48 kHz mono S16. PAL permits up to 962 samples/call and has an initial partial interval followed by fractional 961/962 behavior; retain an independent oracle rather than assuming the NTSC 800/801 sequence. Keep trusted Start/Resume activation and bounded queue cleanup. |
| PAL battery-save boundary is visible and enforced | The browser's existing battery UI could falsely imply PAL persistence or access media on an unsupported configuration. | Medium | For PAL, state plainly that battery saves are unsupported, disable or hide save/delete actions, and prove that neither `lf_copy_media` nor IndexedDB is touched. Do not translate unsupported PAL capability into an empty save. |
| Existing NTSC save journey remains intact | v2.0's user-visible persistence is already qualified and must survive the core package upgrade. | Medium | Re-run existing NTSC storage scenarios against v0.12.0, including restore-before-first-advance, identity/refusal, abort/stale-writer behavior, privacy, and selected-save deletion. Preserve identity scoping and best-effort wording. |
| Selection/load/session transitions clear stale state | Switching profile with old pixels, audio callbacks, loaded content, pending storage, or held input can mix two contracts. | Medium | Permit selection before load. If a profile change is allowed after content selection, clear the selection and all profile-derived state before accepting new content; if a session is active, stop and settle it before a profile can change. Prove no callback advances the old profile after transition. |
| Exact profile-set package and route evidence | A build fingerprint or pass report bound only to NTSC would not establish that the artifact includes PAL. | Medium | Declare the supported NTSC+PAL profile/configuration set in the web package identity and route evidence. Bind the selected profile, Muhtari v0.12.0 source, LibFuturo build, generated fixture, consumer and pinned browser results. Keep ROM bytes and private filenames/paths out of evidence. |
| Pinned-browser oracle through the relocated consumer | Source-level profile checks cannot catch Wasm buffer, JavaScript scheduling, Canvas or Web Audio integration failures. | High | Run generated project-owned PAL content through the installed consumer and pinned Chrome. Verify the 320×292 output extent and literal oracle, timing, PCM bounds and zero PAL save activity. Keep the existing one-job Linux browser route and aggregate strictness. |

## Differentiators

| Feature | Value | Complexity | Notes |
|---|---|---:|---|
| One artifact with explicit runtime profile selection | One install, build identity and browser harness can prove NTSC and PAL; avoids duplicate profile-specific builds and route drift. | Medium | Public LibFuturo already selects a profile at runtime. This choice requires one profile-aware host state machine; the separate-build option remains a fallback if combined state proves unmaintainable. |
| Clear capability message beside the profile choice | Users understand the practical consequence of selecting PAL before loading content. | Low | A short visible description can say PAL playback is supported here while battery saves are unavailable. Avoid unexplained internal profile/configuration IDs in the user flow. |
| Deterministic profile-transition controls | Makes UI race and stale-resource failures reproducible without manual timing. | Medium | Add controls for rejected switch while active, settling an interrupted callback/audio graph, and clean transition before load. Reuse the existing deterministic host clocks and CDP harness. |

## Anti-Features

| Anti-feature | Why avoid | What to do instead |
|---|---|---|
| Guess profile from filename, extension or ROM header | No validated auto-detection contract exists; a wrong guess silently changes speed, output and persistence policy. | Make the profile an explicit user choice and validate it against the public LibFuturo profile API. |
| Treat PAL as an NTSC-sized canvas or fixed NTSC frame/audio loop | This drops rows or advances the core at the wrong rate, even if the UI still looks responsive. | Derive dimensions, rational cadence, audio bounds and expected samples from the selected profile's validated metadata and independent oracle. |
| Reuse NTSC battery persistence for PAL | PAL's selected configuration does not qualify battery media; silently copying or importing it creates a false save promise and risks identity collision. | Keep PAL save controls unavailable and assert zero media/IndexedDB calls. Preserve separate NTSC identity and regression coverage. |
| Add snapshots, save-state recovery or a generic persistence abstraction | These are separate capability contracts; machine snapshots are not browser battery saves. | Keep snapshots unsupported and scope this work to browser playback plus the existing NTSC battery-save path. |
| Duplicate full NTSC and PAL build/install pipelines by default | Repeated builds and browser setup slow iteration and create two contracts that can drift. | Prefer one profile-set artifact with runtime selection; split only if measured complexity or correctness evidence warrants it. |
| Add a browser/UI/region-detection dependency | The current host uses browser-native Canvas, Web Audio, IndexedDB, Node built-ins and CDP. A profile selector needs no new runtime package. | Reuse the existing host and native form control. |
| Infer widescreen/pixel-aspect claims from raster dimensions | The profile's 320×292 raster is not itself a public pixel-aspect-ratio contract. | Report and render the exact raster only; keep display scaling a host choice. |
| Claim general PAL, retail-game, Safari, mobile or Wasm support | One released profile through one pinned Chromium route establishes only that route. | Name the exact Muhtari build/profile/configuration, generated fixture, Chrome version and Linux/amd64 row. |

## Feature Dependencies

```text
Muhtari v0.12.0 pin
  → package identity declares NTSC + PAL
    → profile selector and validated profile metadata
      → profile-specific canvas/video/audio buffers
      → rational guest cadence and per-profile PCM oracle
      → profile-scoped save availability
        → PAL no-media/no-IndexedDB proof
        → existing NTSC save/restore regressions
          → strict relocated-consumer Chrome reports and guidance
```

## MVP Recommendation

1. Upgrade the exact browser dependency to released Muhtari v0.12.0 and make the single web artifact's supported profile/configuration set explicit in its package fingerprint and report.
2. Add a native, visibly labeled profile selector that defaults to NTSC; validate the chosen profile before content reads, and handle profile-specific geometry, rational timing, audio bounds, and session cleanup.
3. Add PAL playback through the relocated public consumer with a project-generated fixture. Clearly mark battery saving unsupported and prove no PAL media-copy or IndexedDB operation occurs.
4. Re-run the existing NTSC browser and battery-save route against the upgraded dependency. Keep the one pinned-Chrome workflow and strict aggregation; no new dependency, job, browser row, scenario retries or human UAT.
5. Update browser guidance and identity-bound evidence to state exact tested source/profile/target and keep hosted qualification pending unless the exact source/ref/workflow mapping is available.

Defer separate profile artifacts, file-based region detection, PAL persistence/snapshots, extra browsers/platforms, hardware calibration and broad gameplay claims.

## Sources

- LibFuturo browser package and current NTSC-only build identity: `CMakeLists.txt` (`LIBFUTURO_BUILD_WEB` path), `cmake/MuhtariProbe.cmake`.
- Current consumer assumptions: `tests/web-consumer/consumer.c`, `tests/web-consumer/consumer-host.js`, `tests/web-consumer/consumer.html`, `tests/web-consumer/battery-saves.js`, `tests/browser/cdp.mjs`.
- Current browser route and user guidance: `scripts/check-browser-package.sh`, `scripts/check-browser-host-worktree.sh`, `.github/workflows/browser.yml`, `docs/browser-host.md`.
- Released profile evidence and exact limits: `docs/muhtari-profile.md`, `.planning/workstreams/core-profiles/STATE.md`, and the v2.1 context's source-bound profile details.
- W3C WAI, [Labeling Controls](https://www.w3.org/WAI/tutorials/forms/labels/): explicitly associate visible labels with form controls, including drop-downs.
- WHATWG, [HTML Standard — The canvas element](https://html.spec.whatwg.org/multipage/canvas.html): setting canvas bitmap dimensions resets its rendering context and resizes/clears the bitmap.

---
*Feature landscape focused on the new PAL browser-host capability; not a broader browser support recommendation.*

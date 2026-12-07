# Phase 12: Experimental NES Playback — Pattern Map

**Mapped:** 2026-12-06  
**Files analyzed:** 16 candidate source, test, build, and guide areas  
**Analog coverage:** Strong patterns exist for host sessions, bounded reads, AppKit states, input, audio, packaging, and native checks. No direct RGB24-to-AppKit conversion or NES profile host path exists yet.

## File Classification

These are likely touch points, not a pre-decided file list. Planner should confirm against the exact accepted requirements and current working tree.

| Candidate path | Role / data flow | Closest analog | Match |
|---|---|---|---|
| `src/macos-host/LFHost.h` | Host profile model / request-response | Existing A78, DMG, PAL enums and frame metadata | Exact extension point |
| `src/macos-host/LFHostSession.m` | Session service / serialized frame stream and file load | Existing profile admission, one-frame advance, scheduler | Strong; NES format and host timing differ |
| `src/macos-host/LFContentReader.m` | File-I/O utility / bounded local read | Existing size/type/stability checks | Exact; caller must supply the correct 64 MiB limit |
| `src/macos-host/LFDisplayAdapter.m` | Data transform / guest pixels to immutable display surface | Existing indexed A78/DMG conversion and CoreGraphics image creation | Partial; no raw RGB24 input path |
| `src/macos-host/LFInputState.m` | Input state / AppKit events to sampled mask | Existing DMG map and focus-loss clearing | Strong; needs NES bit meanings and Shift Select |
| `src/macos-host/LFAudioOutput.m`, `LFAudioBufferPool.c` | Audio service / bounded callback stream | Existing channel/capacity-aware construction and queue ownership | Strong; use NES’s 799-sample capacity |
| `src/macos-host/LFHostApplication.m` | AppKit controller/view / picker, state, display, help and alerts | Existing DMG profile presentation and replacement lifecycle | Strong; profile selection and error categories must expand |
| `src/macos-host/CMakeLists.txt`, `CMakeLists.txt` | Build/package config / exact selected dependency into app | Existing profile target and notice resource helper | Strong structure; add only the approved profile and notices |
| `tests/installed-macos-host/LFContentTests.m`, `LFHostTests.m` | Boundary and session tests / file load to result | Existing reader edge tests and profile refusal assertions | Strong |
| `tests/installed-macos-host/LFDisplayTests.m` | Presentation tests / pixels to captured layer | Literal pixel, geometry, and nearest-filter assertions | Strong harness; RGB24 expectation is new |
| `tests/installed-macos-host/LFInputTests.m` | Input tests / key events to button masks | DMG key-map and held-key tests | Strong |
| `tests/installed-macos-host/LFHostTimingTests.m`, `LFHostAudioTests.m` | Timing/audio tests / scheduled frames and PCM | Rational-deadline and source/render format tests | Strong harness; cadence policy and 799 capacity differ |
| `tests/installed-macos-host/CMakeLists.txt`, `run-native-open-retry.sh` | Native acceptance / installed app and bounded fixture paths | Existing native app result-file/watchdog/cleanup route | Strong; adapt cases to `.nes` and preserve owned-process cleanup |
| `scripts/check-macos-player.sh` | Canonical build/test/install orchestrator | Existing arm64 package build, fixture generation, bundle checks | Strong; currently configures A78/DMG only |
| `docs/native-macos-host.md`, `docs/nesturbator-profile.md` | User guide / profile and limits | Existing profile-specific support, controls, and limitations sections | Strong; preserve old-source scope in profile doc |
| Phase 12 `evidence/` record | Evidence / exact package, app, fixture and check identity | Phase 11 `evidence/exact-package-consumer.json` | Strong evidence shape; record no ROM bytes |

## Pattern Assignments

### Session admission, content bounds, and host timing

**Analogs:** `src/macos-host/LFHostSession.m`, `src/macos-host/LFContentReader.m`, `tests/installed-macos-host/LFContentTests.m`, `tests/installed-macos-host/LFHostTimingTests.m`.

`LFHostSession` validates every selected profile field before accepting the session. The current validator requires `LF_VIDEO_INDEX8` and nonzero profile frame-rate values (`LFHostSession.m:512-535`). Its scheduler derives deadlines from `_profile.frame_rate_numerator/denominator` (`LFHostSession.m:991-996`). Preserve strict profile admission, but keep the accepted 60/1 host presentation policy separate from Nesturbator’s observed profile cadence `0/0`; do not rewrite the core-reported metadata to make the existing scheduler pass.

`LFContentReader` owns bounded regular-file reads, size checks before allocation, short-read detection, and before/after file identity checks (`LFContentReader.m:108-149`, `159-209`). Its tests exercise zero, max-minus-one, exact-max, and max-plus-one sizes (`LFContentTests.m:123-150`). The existing auto-profile path first reads with a fixed 1,048,704-byte limit (`LFHostSession.m:1327-1343`); the NES route must pass the verified 67,108,864-byte limit before it attempts to classify/route content. Keep cartridge-format validation in the core; the host should route by the minimum signature needed to select the profile.

### Video and audio output

**Analogs:** `src/macos-host/LFDisplayAdapter.m`, `tests/installed-macos-host/LFDisplayTests.m`, `src/macos-host/LFAudioOutput.m`, `tests/installed-macos-host/LFHostAudioTests.m`.

The display adapter validates row extents and dimensions, converts existing indexed pixels to RGBA, then creates an sRGB `CGImage` (`LFDisplayAdapter.m:114-170`, `173-202`). The layer test pattern sets nearest-neighbor minification/magnification and checks captured pixels and letterboxing (`LFDisplayTests.m:99-115`, `64-70`). This code currently has A78/DMG palette selection only; add a direct RGB24 path that preserves Nesturbator’s R,G,B bytes. Do not route RGB24 bytes through the indexed palette or add a dependency.

The audio output already accepts channel count and maximum scalar capacity (`LFAudioOutput.m:92-105`) and allocates its bounded buffers from those values. Its test asserts signed 16-bit mono 48 kHz input and output format, accepted capacities, and rejection at capacity+1 (`LFHostAudioTests.m:258-293`). For Nesturbator, assert the exact profile contract and 799-sample buffer bound, including 798/799 produced samples; do not assume the existing A78 801-sample compile-time capacity is the NES capacity.

### Input and AppKit interaction

**Analogs:** `src/macos-host/LFInputState.m`, `tests/installed-macos-host/LFInputTests.m`, `src/macos-host/LFHostApplication.m`.

The DMG map already matches arrows, Z=A, X=B, and Return=Start (`LFInputState.m:79-97`); shift-key transitions and multiple held-key behavior are handled in the profile-specific flags path (`LFInputState.m:184-218`). Focus loss and stop-observing clear the complete held mask (`LFInputState.m:265-307`). Tests exercise mapped key down/up, simultaneous keys, Shift, and application deactivation (`LFInputTests.m:140-243`). Extend this explicit profile map with Nesturbator’s input bits and Select; keep release behavior on focus loss, replacement, error, and close.

The AppKit presentation method changes accessible display/help and profile controls only after the selected session is known (`LFHostApplication.m:1518-1554`). The native picker allows one file and dispatches its completion to a single replacement path (`LFHostApplication.m:3464-3518`). Replacement increments the attempt generation, clears held input and the old frame, then announces Opening (`LFHostApplication.m:3788-3827`). Error sheets use fixed path-free copy and a single Dismiss Error action (`LFHostApplication.m:4737-4782`). Preserve these seams for Experimental NES, including picker-cancel preservation and retryable idle/error after a selected invalid replacement.

The existing visible `Open…` label, accessible name `Open content`, and footer sizing are established in `LFHostApplication.m:1809-1838`. Keep that shell, the system palette, raster-first hierarchy, and compact footer help from `12-UI-SPEC.md`.

### Generated fixture and native proof

**Analog:** `tests/installed-consumer/nesturbator-package/session.c` and Phase 11’s `evidence/exact-package-consumer.json`.

The relocated consumer already builds a project-authored NROM in memory (`session.c:31-78`), checks the exact profile metadata including RGB24 256×240, 48 kHz mono, capacity 799, 64 MiB content limit, and `frame_rate=0/0` (`session.c:81-103`), then checks input-dependent RGB output and untouched audio tail (`session.c:134-172`, `249-329`). Reuse this generator/oracle for app acceptance; do not introduce a ROM file in source, app resources, logs, or evidence. The Phase 11 record reports neutral pixel `ba3100`, pressed pixel `690a00`, and 798 produced samples for its observed frame (`exact-package-consumer.json:20-30`).

The native retry runner creates task-owned fixtures and result files in a unique scratch directory, identifies the app by its result path, and cleans up only that test app (`run-native-open-retry.sh:11-20`, `26-68`). Follow this bounded lifecycle for the new installed-player case. The canonical `scripts/check-macos-player.sh --build` performs the arm64 build, native tests, bundle checks, and local development install; place cheap identity/notice/content checks before the longer native app run.

### Exact package and notices

**Analogs:** `cmake/NesturbatorReleasePackage.cmake`, `src/macos-host/CMakeLists.txt`, `scripts/check-macos-player.sh`.

The release-package module uses an exact archive name/digest, copies then re-hashes before extraction, and requires the provider license and notice files (`NesturbatorReleasePackage.cmake:88-129`). The host app already uses `lf_macos_host_add_notice_resources` to fail on missing notices and place them under `Contents/Resources/Notices` (`src/macos-host/CMakeLists.txt:41-85`); the canonical check verifies bundle contents (`check-macos-player.sh:297-311`). Extend this resource list/check from the installed exact package. The host helper currently includes LibFuturo, Muhtari, GabbaBoy, and the palette notice, but no Nesturbator notice. The exact archive also contains `docs/licenses/DABG-ZLIB-LICENSE.txt`; verify its inclusion obligation alongside `LICENSE` and `THIRD-PARTY-NOTICES.md` instead of assuming the summary notice replaces it.

### Guide

**Analogs:** `docs/native-macos-host.md` and `docs/nesturbator-profile.md`.

Use the native host guide’s profile sections for build/run behavior and user-facing limitations. Keep the profile document’s existing v0.1.12 source route distinct from its v0.1.15 package experiment section; update only claims needed to describe this local app route. The exact archive has no release-bound receipt, so the app and guide must keep “Experimental NES” explicit and avoid a formal/broad NES compatibility claim.

## Shared Patterns

- **Core/session ownership:** one serialized `LFHostSession` owns the linked core instance and frame calls. Keep AppKit, guest work, and audio callbacks on their established queues.
- **State transitions:** generation/attempt checks prevent stale frames or callbacks from replacing a newer session. Reuse the current clear-old-state-before-selected-replacement ordering.
- **Errors:** use stable category-specific AppKit copy, not raw path, ROM bytes, or core-internal strings. Keep underlying errors for internal control flow only.
- **Tests:** use literal profile metadata, generated licensed NROM output, boundary fixtures, and exact pixels/audio. Run native UI checks through the existing supervisor/cleanup route.
- **Dependencies:** the existing AppKit/CoreGraphics/AVFAudio stack covers the route; the design contract explicitly rejects new frameworks and dependencies.

## Mismatches and Planner Notes

- `LFHostProfileKind` and `LFInputProfileKind` currently expose A78/DMG/PAL only (`LFHost.h:33-38`; `LFInputState.m:221-245`).
- The host admission and frame-copy path currently requires index8 video. Nesturbator’s public profile and consumer evidence require RGB24, 3 bytes per pixel, 768-byte minimum stride, and exact extent checks.
- The host timer reads `frame_rate=0/0`; the accepted 60/1 host pacing must be a separately modeled policy.
- Current open-panel file types and the host’s first content sniff cover A78 and Game Boy formats, not `.nes` (`LFHostApplication.m:3484-3495`; `LFHostSession.m:96-139`). A `.nes` filter is convenience only; core validation decides support.
- The product build script currently enables the A78/DMG route only (`scripts/check-macos-player.sh:188-206`, `249-258`). Keep the exact v0.1.15 archive route opt-in and pinned.
- The current app notice helper has no Nesturbator resources. Bundle and verify the exact provider-required notices.

## Metadata

**Analog search scope:** tracked `src/macos-host/`, `cmake/`, `tests/installed-macos-host/`, `tests/installed-consumer/nesturbator-package/`, `scripts/`, and `docs/`.  
**Tracked-source check:** all analog paths named above are tracked.  
**Worktree note:** several listed source/test/build files are already modified in the shared worktree. Treat the excerpts as current analogs, inspect each existing diff before editing, and preserve all pre-existing changes.

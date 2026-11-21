# Feature Landscape: Linux Profile-Aware A78 + DMG Host

**Project:** `macos-player` v1.3 candidate  
**Domain:** Local native reference player for selected console profiles  
**Researched:** 2026-11-21  
**Confidence:** High for the inherited v1.2 player contract; medium for the recommended Linux boundary. No Linux qualification for these two profiles exists yet.

## Product Boundary

Keep one small profile-aware LibFuturo reference player per supported desktop platform. Linux work should add the same two narrowly selected routes to one Linux host, not create one app per core. The core/profile choice, input map, video interpretation, audio format, and DMG battery behavior remain explicit per-profile contracts. The player remains an optional local consumer of the public SDK; Playstead and other launchers continue to integrate with that SDK directly.

Two distinct acceptance outcomes are needed:

1. **Minimum Linux consumer proof:** a native Linux command-line or test consumer builds against the public SDK, then runs against a relocated installed package with checkout/build/staging access denied. It exercises both exact profile tuples with project-generated fixtures and independent expected results for profile metadata, accepted input, video, audio, progress and orderly close. For DMG, public media copy/import checks can verify core-owned battery bytes; they do not prove the player's local on-disk save/restart flow. This qualifies the public consumer seam for that exact Linux row. It does not prove a player UI, a native dialog, usable desktop input, window presentation, or host audio-device behavior.
2. **Full native UI/player proof:** the single Linux player consumes the installed SDK and completes local open, visible play, profile-correct controls/video/audio, full-screen, replacement/error recovery, and orderly shutdown on the named native Linux desktop. A picker mock, headless consumer, container build or virtual display alone cannot establish that user journey. A virtual audio sink can verify submission and lifecycle; it does not establish speaker output or audibility.

Recommend one first Linux support row, Ubuntu 24.04 x86_64. Treat it as the selected qualification environment, not a promise for every distribution, architecture, desktop, compositor, controller or physical device.

## Table Stakes

| Priority | User task / feature | Why expected | Acceptance boundary | Complexity |
|---|---|---|---|---|
| P0 — consumer gate | Run both pinned profiles through the installed public SDK on Linux | Without this, the app may only demonstrate an in-tree build or platform-specific core linkage | Relocate the package; prevent consumer reads from checkout, build and original staging locations; bind Linux run evidence to exact source, package, fixture, consumer and result identities. Use an independent oracle for load, metadata, input, output, progress and cleanup. | High |
| P0 — one app, two profiles | Open supported A78 and DMG content from the same Linux app and route each to its exact profile/configuration | v1.2 established one profile-aware player rather than separate core-specific shells | A78: Muhtari v0.10.0 / API 7 at `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`, `muhtari-ntsc-v1` / `muhtari-ntsc-joystick-default`. DMG: GabbaBoy v0.3.0 at `a3f3390451f9a893aa47475f15a722ada86daaa6`, `gabbaboy-dmg-v1` / `gabbaboy-dmg-default`. Reject CGB-only content with a useful, retryable message. | Medium |
| P0 — open, cancel, recover | Choose a caller-owned local image, cancel safely, and retry after a rejected or unreadable file | Local content selection and recoverability are the normal entry point; errors must not strand the app or corrupt a running session | Use the real native open flow in full-player acceptance. Initial cancel leaves an idle app; replacement cancel preserves the active session. Unsupported, empty, truncated, unreadable and over-limit media returns bounded feedback without echoing file paths/bytes and leaves a usable retry path. Filters are convenience only; the selected profile validates content. | Medium |
| P0 — profile-correct presentation | See each core's raster with correct colors and aspect-preserving fit | A78's established output and DMG's distinct raster/palette cannot share fixed display assumptions | DMG presents the profile-reported 160×144 image and expected DMG colors. Preserve A78 profile dimensions, palette and scaling. Verify literal generated-fixture pixels and geometry at the production Linux view boundary. | Medium |
| P0 — documented keyboard play | Control both routes with a fixed keyboard map and release stuck keys | Keyboard input is the selected local-play contract and avoids requiring device qualification | DMG: arrows move, Z=A, X=B, Return=Start, Shift=Select. Preserve the A78 two-port map and console Select/Reset behavior; document both maps and expose help/legend. Clear held input on focus loss and session close. No remapping UI is required. | Medium |
| P0 — profile-correct audio | Submit each profile's output through the Linux host audio path without channel loss or sample reinterpretation | Host audio is part of the playable route and the profiles differ | Consume audio metadata and obey each profile's exact sample format/rate/channel tuple. DMG is signed 16-bit stereo at 48 kHz with left/right preserved; retain A78 audio behavior. Pause/mute/stop must not call the core from the audio callback or block it. This does not itself establish physical audibility. | High |
| P0 — safe session lifecycle | Pause/resume, reset where supported, enter/leave full-screen, replace content, and quit without dropping or reusing a live core session | Native event loops and synchronous core calls make close/replacement ordering observable | Full-screen retains the same active session and guest progress. Preserve established A78 pause/resume, mute, reset, open/close and orderly shutdown. Stop new guest work, release input, drain reserved work/audio as required, then export eligible DMG media and destroy the core. A core call that hangs remains outside host containment claims. | High |
| P0 if claiming v1.2 parity | Keep generated DMG battery progress across ordinary close and fresh-process reopen | Battery RAM is already part of the selected macOS route; silently omitting it makes the Linux app behavior narrower | Use local host-managed storage bound to profile and cartridge content. Restore before first guest advance; copy after guest work stops and before destroy. Wrong identity, malformed data or write failure must preserve the last valid save. Acceptance fixture: generated 32 KiB DMG MBC1 type `$03`, 8 KiB battery RAM, no RTC; independently check checkpoint continuation after process restart. | High |
| P1 — honest guidance | Tell users what opens, which controls apply, where DMG saves live, and which route is supported | Prevents a two-fixture proof from reading as broad game/platform compatibility | Guide names exact profiles, fixed controls, local-save behavior if included, selected Linux qualification row, and fixture limits. State that no CGB, named-title, physical-controller/speaker or all-distributions claim follows from this work. | Low |

## Cross-Profile Player Flows

| Flow | Shared behavior | A78-specific acceptance | DMG-specific acceptance |
|---|---|---|---|
| Select and load content | One local open action; keep content local; validate through the chosen public profile; cancel/error remains recoverable | Muhtari v0.10.0 API 7 with `muhtari-ntsc-v1` and `muhtari-ntsc-joystick-default` | GabbaBoy v0.3.0 with `gabbaboy-dmg-v1` and `gabbaboy-dmg-default`; CGB-only input remains unsupported |
| Play and see output | Display follows profile metadata and keeps aspect ratio; report ready only once a usable frame has been presented | Preserve the existing A78 generated-oracle presentation and two-port keyboard behavior | Show the 160×144 DMG raster, expected profile colors and asymmetric generated-fixture behavior |
| Control and change host state | Input is sampled at the declared guest boundary; focus loss and stop release held buttons; pause/full-screen/close preserve safe lifecycle ordering | Keep arrows, Z/Space, X, WASD, F/G for the existing two-player A78 map; preserve guest Select/Reset and host pause/resume/mute | Arrows, Z=A, X=B, Return=Start, Shift=Select; no A78 console switches exposed for DMG |
| Submit audio | Use selected profile's metadata; preserve channel order; stop/pause do not race core destruction | Preserve verified Muhtari route and its existing mute behavior | Submit signed 16-bit stereo PCM at 48 kHz with left and right distinct |
| Close and reopen | Ordered stop and fresh content selection; replacement cannot leave overlapping core work | No new A78 persistence promise is implied | For exact parity, restore the same cartridge's battery RAM before work and export it before destruction; confirm next checkpoint in a new process |

The maps and behavior above come from the v1.2 accepted app contract, not from new Linux observations. Linux must earn its own evidence for each row.

## Keep These Boundaries Separate

- **Consumer qualification vs player qualification:** the relocated Linux consumer is the first gate, not a substitute for a visible Linux app journey.
- **Profile contracts:** keep A78 and DMG selection, raster, key masks and audio tuples separate. Do not infer them from filenames or carry one core's assumptions into the other adapter.
- **DMG game saves vs machine snapshots:** battery-backed cartridge RAM is persistent game media. A machine snapshot can rewind that RAM and needs a separately accepted identity/revision policy; do not bundle snapshots, rewind or save history into this milestone.
- **Generated fixtures vs game compatibility:** generated originals and independent oracles establish these software paths only. Do not add commercial ROMs/BIOS, claim compatibility with named retail titles, or treat a user-selected image as qualification.
- **Linux row vs platform matrix:** Ubuntu x86_64 evidence does not establish other distributions, CPU architectures, Wayland/X11 variants, handhelds or physical controllers. Do not transfer macOS qualification to Linux.
- **Reference player vs frontend services:** keep library/catalogue management, content custody, accounts, cloud sync, cross-device saves and Playstead integration outside this host.

## Alternatives and Recommendation

| Decision | Recommendation | Alternative and consequence |
|---|---|---|
| App boundary | One profile-aware Linux app with explicit profile/session routing | Separate A78 and DMG apps simplify a first shell but duplicate open/error/lifecycle UI, packaging and maintenance. No product evidence supports that split. |
| First proof | Relocated public-SDK consumer first, then the native player | Starting with UI alone mixes package/core qualification with desktop-service failures and can mask a missing installed-consumer path. A consumer-only finish is cheaper but does not satisfy the Linux-player outcome. |
| Content scope | Single local file-open flow; filters aid discovery but profile validation decides support | A library/catalogue, import workflow or content manager adds ownership and storage questions the reference player does not need. |
| Input scope | Fixed per-profile keyboard controls | Rebinding, controller discovery and physical-device claims require additional accessibility/device decisions and qualification. |
| DMG persistence | Include the audited local battery-save semantics when calling this v1.2 parity; otherwise label the Linux player as narrower | Deferring saves reduces host work but breaks the exact cross-platform behavior comparison. Never substitute machine snapshots for battery RAM. |
| Desktop shell | Prototype a minimal keyboard-led shell and real Linux open-dialog/audio path; keep feature acceptance independent of toolkit | SDL3 is the current leading candidate. GTK is a reasonable alternative if discoverable controls/accessibility or portal behavior demands a full widget layer; settle this through the separate native feasibility check, not by changing profile behavior. |

## Feature Dependencies

```text
Exact core/profile pins + generated fixtures
  → Linux source and relocated installed-consumer proof
  → real window/input/audio/dialog feasibility
  → one Linux app with dual-profile open/play/lifecycle
  → DMG battery-save parity and user guide
```

The DMG battery path depends on validated media identity and correct load/stop ordering. Full-screen depends on an active visible session but must not recreate it. User documentation depends on the actual qualified Linux row and whichever save/UI behavior is shipped.

## MVP Recommendation

1. First gate: native Ubuntu 24.04 x86_64 relocated SDK consumers for both exact profiles, with generated fixtures and independent checks for input, raster, audio, progress, refusal and clean close.
2. Then deliver one native Linux player with real local open/cancel/retry, automatic routing to the two named profiles, their distinct controls/video/audio, pause/resume/mute/reset/full-screen, and ordered replacement/quit.
3. Include the DMG battery-save journey to claim parity with v1.2; if it is deferred, explicitly call out that the Linux profile-aware player is not behaviorally at parity.

Defer all-distro packaging, extra profiles/cores, CGB, physical controllers, snapshots, remapping, library/account/sync features, Playstead, release/publishing and named-title claims.

## Sources and Confidence

- [macos-player v1.2 audit](../../milestones/v1.2-MILESTONE-AUDIT.md) — passed 11/11 requirements and confirms exact evidence limits.
- [v1.2 milestone context](../../milestones/v1.2-MILESTONE-CONTEXT.md) and [archived requirements](../../milestones/v1.2-REQUIREMENTS.md) — accepted profile-aware product boundary, save/snapshot distinction and exclusions.
- [v1.2 current recommendation](../v1.2-profile-aware-player/SUMMARY.md) — selected one player per platform and fixed maps.
- [Linux next-milestone recommendation](../next-milestone-recommendation-2026-11-20.md) — exact pins, Ubuntu target, consumer/UI distinction and Linux evidence gaps.
- [Linux vs browser recommendation](../linux-vs-browser-recommendation-2026-11-20.md) — explains why a browser route is not equivalent to same-profile A78+DMG parity.
- [macOS player guide](../../../../../docs/native-macos-host.md) — current observed open, controls, full-screen and save user flows; cited as the parity baseline, not Linux evidence.
- [Muhtari API 7 profile](../../../../../docs/muhtari-profile.md) and [generated A78 fixture/oracle](../../../../../docs/muhtari-session-fixture.md) — selected A78 route and independent generated-consumer evidence.
- [Generated DMG fixture record](../../../../../tests/fixtures/gabbaboy/README.md) — fixture identity and independent battery checkpoints.

**Confidence note:** The inherited behavior is high-confidence because the audited v1.2 requirements and verification are complete. The Linux feature recommendation is medium-confidence: the exact scope is grounded in the maintained roadmap and existing package evidence, but the two selected profiles and full player have not yet run on Linux. The initial Ubuntu row is a recommended qualification target, not an existing support result.

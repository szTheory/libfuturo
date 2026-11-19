# Recommended milestone: Native macOS A78 Dogfood App

**Status:** Maintainer-selected direction, 2026-11-12. The maintainer asked for gated macOS app releases to be installed in `~/Applications` for local dogfooding and selected Atari 7800 A78 as the first profile.

**Maintainer update (2026-11-16):** Every successful local `./scripts/check-macos-player.sh --build` now updates the product-only development app at `~/Applications/LibFuturo.app`. CI skips this convenience install; an update is deferred while the installed app is running. The installer resolves the home directory at runtime and does not write account-specific paths or names into tracked files. This local ad-hoc install is separate from exact signed/notarized release installation and does not satisfy public release gates.

## Selected outcome

Turn LibFuturo's already exercised one-profile Atari 7800 AppKit host into a product-owned, installable macOS application release. The app opens a caller-supplied A78 file, presents the selected Muhtari NTSC profile, accepts the documented keyboard controls, and sends audio through the native output path. Package no game content. Keep the release and compatibility claim narrow to the exact selected profile and verified artifact. Install the exact gated release in `~/Applications` and run a bounded launch smoke when its release gates pass.

## Why this is next

- The existing host already has an AppKit window, A78 picker and command-line content path, bounded reader, two-port keyboard input, production video view, PCM output and orderly shutdown. Its local generated-fixture route exercises those behaviors.
- The app target lives under `tests/installed-macos-host`; it is ad-hoc signed, built only from the relocation-test flow, and is not published or installed as a product. Its only required content evidence is a generated diagnostic, not a real game title.
- The maintainer's dogfooding request makes a released user-facing app the highest-value independent deliverable while browser Firefox, native Linux and Nesturbator receipt gates remain local to their own routes.
- Current product direction supports a focused reference host. This milestone is one local, single-profile application; it does not create a general-purpose frontend or universal player.

## Fan-out recommendation and alternatives

| Option | Evidence and tradeoffs | Decision |
|---|---|---|
| Productize the existing Muhtari NTSC host | Reuses the most proven path: picker, content bounds/errors, keyboard/focus behavior, production view, cadence, audio and shutdown. Requires separating test-only CLI/fault-injection paths from the shipped app and creating exact product packaging/release evidence. | **Selected.** Shortest honest route to an app that can open the maintainer's own A78 files. |
| Add GabbaBoy DMG to the native app first | The newly qualified SDK profile is a useful future app target, but this host hardcodes Muhtari's 320x242 display/cadence/input/audio shape. DMG needs a 160x144 grayscale presentation, Game Boy controls and interleaved stereo; the selected profile also has no persistent media and is limited to 32 KiB ROM-only cartridges. This adds host generalization before there is a released app. | Defer as a separate follow-up after the first app. |
| Wait for Nesturbator NES qualification | NES gameplay has a separate upstream release-bound receipt gate, which remains absent at Nesturbator v0.1.13. | Keep the gate parked; do not let it block this independent A78 app. |

Two independent read-only code audits agreed that the existing Muhtari host is the smaller first slice. They found no actual-title play evidence for either Muhtari or GabbaBoy. The release must not claim any particular game works merely because the app accepts a caller path.

## Proposed boundary

- Preserve the selected `muhtari-ntsc-v1` behavior and current key map: Arrow keys plus Space for port 0; W/A/S/D plus F for port 1. Keep focus-loss input release and the existing keyboard layout behavior.
- Promote the host implementation into a product-owned source/target so tests exercise the same production host code. Remove test-only result flags, fault injection and test progress logging from the shipped app. Do not ship the relocated-consumer harness as the product.
- Bundle only the app and required project/upstream notices. The user supplies their own A78 files. Keep bounded content reads, recoverable error/retry and orderly close; never log or copy private game content.
- Persistent game saves, HSC/SaveKey, snapshots, additional profiles/cores, browser, hardware, other OS/architectures, broad retail-game compatibility and full-player/library features are out of scope. The selected default profile has no save-media support.
- Use the first software release target `0.1.0` only if the exact release artifacts pass the existing release gates. GSD milestone identifiers remain separate from software SemVer.
- For direct macOS distribution, assess Developer ID signing, hardened runtime and notarization against the actual available release identity. Apple's distribution guidance recommends signing and notarization for software distributed outside the Mac App Store; do not weaken this into a release claim if the required signing identity or exact source/ref binding is unavailable. Preserve local implementation progress while a release gate is pending.
- For public dogfooding, install only the exact gated app artifact in `~/Applications`, then record version, digest and a bounded launch result. The later maintainer-requested local build auto-update is a separate ad-hoc convenience and is not release evidence.

## Verification and release posture

Build and test from this checkout. Keep the existing canonical SDK/profile checks and relocated installed-consumer tests. Add product-app checks for test-hook absence, package identity/notices, required linked artifacts, bounded caller-content behavior, launch, keyboard-to-input behavior, production-view output, audio and close. Use the generated diagnostic fixture and independent literal oracles; treat those as app-path evidence only, not a retail-title compatibility claim. Reuse canonical validation in CI when an authorized remote ref contains the exact tested source and selected workflow. The current checkout has no Git remote, so do not dispatch hosted CI or publish an unbound candidate. An absent remote/source mapping or Developer ID identity leaves the gated release and released-artifact installation pending without stopping local code and verification work.

No human test task is required to duplicate automated checks. The maintainer may try their own content after installation as optional personal dogfooding; this is not a project acceptance test and does not change claims.

## Primary references and local evidence

- [Apple: Distributing software on macOS](https://developer.apple.com/macos/distribution)
- [Apple: Notarizing macOS software before distribution](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution)
- [Apple Support: Safely open apps on your Mac](https://support.apple.com/en-us/102445)
- Local host guide: `docs/native-macos-host.md`
- Current test-only app target: `tests/installed-macos-host/CMakeLists.txt`
- Host implementation, content and input boundaries: `tests/installed-macos-host/main.m`, `LFHostSession.m`, `LFContentReader.m`, and `LFInputState.m`
- Current dogfood policy and hosted source/ref gate: `.planning/WORKFLOW.md`

## Maintainer player feedback and follow-up

**Status:** The initial A78 usability candidate was partly delivered through the verified Quick tasks below. These updates do not change v1.0 release scope or its external publication gates.

Early local dogfooding reports basic Joust and Dig Dug play with arrow keys and
Space, working mute, and generally good Atari 7800 graphics/audio. The Clean
Sweep top-screen power-up visual anomaly is unverified and has no retained ROM
or path. In Commando, arrow keys change difficulty and player-count selections,
but neither Space nor F starts gameplay in the observed build. The manual says
fire starts, so the expected start input and the actual public input path need
to be traced before calling this a game or core defect. The host exposes no
console Select, Reset, or Pause input. Double Dragon's manual assigns punch and
kick to the left and right fire buttons; the current public profile and app
expose only Button 1 per port, so the second action is unavailable. The manuals are
[Commando](https://atariage.com/manual_html_page.php?SoftwareID=2166) and
[Double Dragon](https://atariage.com/manual_html_page.php?SoftwareID=2167).

The current app also had no visible Quit command; the maintainer had to use the
Dock context menu to exit. That gap is now closed with the standard macOS
application-menu Quit command and ⌘Q shortcut. Quick tasks also added Commando
start/action controls, independent Button 1/2 controls, Z/X keyboard mapping
with Space retained as a Button 1 alias, console Reset, and a visible Game >
Reset command. The maintainer confirmed that Z shoots in Commando, X attacks in
Double Dragon, and Space performs the other Double Dragon attack. Arrow-key
gameplay, mute, and ordinary A78 graphics/audio are sufficient for current
personal dogfooding. The reported Clean Sweep visual anomaly remains unverified.

Latest maintainer direction is to prioritize Playstead readiness over more
standalone-player polish. Pause/Resume and Select, physical controller support,
and a real Settings surface remain reasonable player improvements, but they
are not the next project outcome. Distinguish battery-backed game saves from
whole-machine snapshots: Playstead owns durable save revisions and cross-device
continuity, while a core may expose only profile-qualified machine snapshots.
Existing LibFuturo snapshot support belongs to a different core/profile;
GabbaBoy snapshots remain unsupported.

Recommended order for the next project outcomes:

1. Open a dedicated LibFuturo Playstead-readiness workstream. Confirm one exact
   Playstead GB/GBC consumer path, profile, host/runtime boundary, persistent
   battery-save behavior, and exact-Continue expectations. The existing GB
   MBC1 with 8 KiB SRAM path is the closest already-qualified GabbaBoy match;
   prove it through the installed consumer boundary before claiming adoption
   or changing Playstead's backend.
2. Implement only the missing LibFuturo capability selected by that route.
   Add machine snapshots only if the exact Playstead Continue requirement
   needs them; never imply GabbaBoy and mGBA snapshot bytes are interchangeable.
3. Keep further standalone-player work, including Pause/Select, DualSense or
   other controller support, and non-empty Settings, as lower-priority
   follow-ups. LibFuturo Player remains a lean local/reference host; Playstead
   keeps its personal library, imports, offline catalogue/cache, save history,
   and synchronization.

Keep the product boundary narrow: LibFuturo's player opens and runs a
user-supplied game with clear local controls and system behavior. Playstead owns
the personal game library, managed import/custody, offline catalogue/cache,
and cross-device save continuity; this candidate does not add those services.

Use generated or licensed fixtures for repeatable checks. Personal title
observations can guide follow-up but do not establish broad game compatibility.
No game bytes, private file path or account identity belongs in this record.
- Nesturbator's still-blocked upstream route: `.planning/workstreams/nes-through-libfuturo/phases/09-released-package-gate-and-installed-consumer/09-EXTERNAL-GATE-AUDIT.md`

**Open implementation question for phase research:** determine the least disruptive split between the existing test host and a product app without duplicating app logic or retaining test-only launch controls in the release. Keep the exact Muhtari profile and user-supplied-content boundary fixed while resolving it.

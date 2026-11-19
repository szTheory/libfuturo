# Phase 1: Product A78 Playback App - Context

**Gathered:** 2026-11-12  
**Status:** Ready for planning

<domain>
## Phase Boundary

Deliver a locally buildable product-owned macOS arm64 app for caller-supplied Atari 7800 A78 files using the existing `muhtari-ntsc-v1` host behavior. Tests must exercise the same production implementation. The app preserves the current picker, controls, video, audio, validation, recovery and lifecycle semantics while excluding test-only launch controls and evidence/progress writes. Phase 1 proves the local product bundle; publishing, `~/Applications` installation and the release claims remain Phase 2 gates.

</domain>

<decisions>
## Implementation Decisions

### Product boundary and entry flow
- **D-01:** Extract one product-owned macOS host implementation and link it from both the product app and the test harness. Keep fault injection, test observers/allocators, forced shutdown modes, result files and progress logging behind test-only targets or drivers. Do not duplicate the host implementation or ship the relocated-consumer test harness.
- **D-02:** Make the product UI picker-only: launch into the existing idle/open flow and use the native file picker to select A78 content. Do not retain `--content` in the shipped app. This is the recommended default because a GUI app needs no command-line path, while omitting the path from argv avoids exposing a user's private file location through process arguments. Tests can drive the picker externally and exercise the same production session/content path through focused host tests.
- **D-03:** Preserve established picker semantics: canceling the first picker leaves the app idle; canceling a replacement picker leaves the active session running. Invalid or rejected files produce bounded, accessible feedback, clean up the candidate once, and allow retry through the picker.

### Playback behavior and limits
- **D-04:** Keep the selected `muhtari-ntsc-v1` profile and current input map: Arrow keys plus Space for port 0; W/A/S/D plus F for port 1. Clear held input on view/window/app focus loss and sample it immediately before serialized guest advancement.
- **D-05:** Preserve the current 320x242 nearest-neighbor, aspect-preserving letterboxed view and native AVFAudio output/mute path. Describe the palette as an emulator approximation. Automated audio evidence establishes the macOS output path and shutdown behavior, not physical audibility.
- **D-06:** Preserve ordered stop/drain/resource release on replacement, window close, quit and load failure. Do not claim bounded shutdown or containment for a hung trusted in-process core.
- **D-07:** User content stays caller-owned. Do not bundle, copy, log or include content paths/bytes in diagnostics. No named-game or broad compatibility claim; the generated diagnostic remains the automated oracle. The selected profile has no save-media or snapshot support.

### Product UI and verification
- **D-08:** Keep the existing native AppKit interaction model and system controls; this phase is behavior-preserving productization, not a visual redesign or new UI framework. User guidance should explain opening A78 files, both keyboard ports, mute, the approximate palette, and unsupported saves/snapshots.
- **D-09:** Use agent-run local checks and the canonical `./scripts/check.sh` route. Add only recurring checks needed for the product source/bundle boundary, and preserve independent view, input, failure/retry, audio and lifecycle oracles. No maintainer-run UAT is needed for behavior the agent can automate. Keep automated app launches in the background except for a bounded UI interaction that specifically requires the foreground.
- **D-10:** Phase 1 may create and smoke-test a local development bundle in an isolated build/staging location. Do not publish, tag, or install an intermediate build in `~/Applications`; exact source/ref, hosted workflow, signing and notarization gates belong to Phase 2.

### the agent's Discretion
- Choose the smallest source/target layout that keeps the production host code shared while preventing test seams and controls from reaching the product executable.
- Use external AppKit automation for picker interactions where it is stable; otherwise keep focused deterministic checks at the shared session/content boundary and retain a bounded product-bundle launch smoke.
- Reconcile the existing canonical test route with the new app target without adding runtime dependencies or speculative CI infrastructure.

</decisions>

<canonical_refs>
## Canonical References

### Accepted scope and workflow
- `.planning/workstreams/macos-player/milestones/v1.0-MILESTONE-CONTEXT.md` — selected outcome, alternatives, product and release boundaries.
- `.planning/workstreams/macos-player/REQUIREMENTS.md` — the twelve acceptance requirements and exclusions.
- `.planning/workstreams/macos-player/ROADMAP.md` — phase goals, evidence and Phase 2 gates.
- `.planning/WORKFLOW.md` — autonomous progress, agent-owned verification, source-bound hosted checks, and CI/release defaults.
- `.planning/PROJECT.md` — project architecture, compatibility and security constraints.

### Existing host and verification
- `.planning/workstreams/macos-player/phases/01-product-a78-playback-app/01-RESEARCH.md` — architecture alternatives, reusable host behavior, packaging and verification findings.
- `docs/native-macos-host.md` — existing user-facing behavior, controls, audio and evidence limits.
- `tests/installed-macos-host/CMakeLists.txt` — current macOS bundle target and host test targets.
- `tests/installed-macos-host/main.m` — current AppKit window/view and test-only CLI/evidence orchestration to separate.
- `tests/installed-macos-host/LFHostSession.m` and `LFHost.h` — serialized core ownership, content-open lifecycle and current test injection seams.
- `tests/installed-macos-host/LFContentReader.m`, `LFInputState.m`, `LFDisplayAdapter.m`, `LFAudioOutput.m` — reusable bounded reader, keyboard, presentation and audio behavior.
- `tests/installed-macos-host/native-smoke-supervisor.m` — current external process/presentation supervisor patterns.
- `scripts/check.sh` and `tests/installed-consumer/relocate-consumer.sh` — canonical local checks and installed-consumer evidence route.
- `tests/installed-macos-host/MUHTARI-PALETTE-NOTICES.md` — required palette attribution to preserve with product packaging.

### Platform references
- Apple, [Placing content in a bundle](https://developer.apple.com/documentation/bundleresources/placing-content-in-a-bundle) — standard macOS bundle layout.
- Apple, [Notarizing macOS software before distribution](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution) — separate signing/notarization requirements for Phase 2.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `LFHostSession`, `LFContentReader`, `LFInputState`, `LFDisplayAdapter`, `LFAudioOutput` and the production `LFHostView` already implement the selected behavior; promote these sources rather than reimplementing them.
- Existing focused content, input, timing, display, audio, open/retry, lifecycle and production-view checks provide behavioral coverage to adapt.
- CMake already creates a native `MACOSX_BUNDLE`; no second build system or packaging dependency is necessary.

### Established Patterns
- The host owns a single core instance on a serialized queue; UI input is sampled at the guest boundary, and stop closes admission before cleanup drains.
- Content reads reject non-regular/special files and over-limit or changing input, and release temporary ownership along each failure path.
- Display and audio evidence must distinguish the produced raster/device path from actual calibrated hardware or audible output.

### Integration Points
- The current app target compiles `tests/installed-macos-host/main.m` directly; move the production application/view/controller boundary into product-owned sources and give the test harness a separate driver.
- Test-only constructor/observer/allocator seams are present in the session contract. Keep them out of the product API and binary while continuing to exercise the same session implementation.
- The test consumer is configured against a relocated LibFuturo/Muhtari/Nesturbator package; product packaging must retain that installed-consumer boundary and its notices.

</code_context>

<specifics>
## Specific Ideas

- This should open like a small Mac app: launch, select a local `.a78` in the native picker, play with the documented keyboard layout, and use the native mute control.
- Keep development and release identities clearly separate; the existing test bundle is not the product app.
</specifics>

<deferred>
## Deferred Ideas

- Game Boy, NES, PAL, other platforms, named-title testing, saves/HSC/SaveKey, snapshots, rewind, crash recovery, controller remapping, content library and updater remain separate work.
- Public release and dogfood installation wait for the exact-source and Apple signing/notarization gates in Phase 2.
</deferred>

---

*Phase: 01-product-a78-playback-app*  
*Context gathered: 2026-11-12*

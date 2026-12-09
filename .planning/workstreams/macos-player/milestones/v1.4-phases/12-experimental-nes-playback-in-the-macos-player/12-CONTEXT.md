# Phase 12: Experimental NES Playback in the macOS Player - Context

**Gathered:** 2026-12-06
**Status:** Ready for UI design and planning

<domain>
## Phase Boundary

Deliver local experimental NES playback in the existing macOS arm64 LibFuturo player, using only the pinned Nesturbator v0.1.15 arm64 release package and `nesturbator-ntsc-v1` profile. Phase 11's relocated public consumer is the prerequisite and passed. The player must open bounded local `.nes` content, present verified video and audio, accept the fixed keyboard map, pace playback at the accepted host policy, and recover truthfully from canceled or failed opens. Label the route **Experimental NES** and preserve the absent provider receipt as a formal-support gate. This phase does not add NES save persistence, snapshots, ROM distribution, another platform, or public release.

</domain>

<decisions>
## Implementation Decisions

### Provider and support boundary
- **D-01:** Use only the exact Nesturbator v0.1.15 macOS arm64 archive and `nesturbator-ntsc-v1` profile already proven through the relocated public consumer. Do not float versions, substitute a source checkout, or claim the package/source relationship is receipt-bound.
- **D-02:** Identify the user-facing route as **Experimental NES** and name the exact profile/package in app and guide copy. Formal support remains gated on a later immutable receipt-bearing upstream release and LibFuturo's independent qualification.

### Player interaction and presentation
- **D-03:** Extend the existing shared AppKit player in place. Preserve its one-window layout, native single-file picker, menu/Command-O entry points, game-view hierarchy, system typography/colors, native error sheet, and profile-specific footer/help pattern. Do not add a UI framework, custom theme, or dependency.
- **D-04:** Show the NES keyboard map as part of the NES profile's visible and accessible help: Arrow keys move, Z is A, X is B, Return is Start, and Shift is Select. Do not add rebinding or controller configuration in this phase.
- **D-05:** Keep playback at the accepted nominal 60/1-Hz host pacing policy and describe it as host presentation timing, not a core-reported cadence. Use only the exact package's verified output metadata and the generated fixture for presentation assertions.
- **D-06:** Keep the current replacement lifecycle contract: canceling the native picker preserves the active game; after a selection, invalid or unsupported replacement must leave a retryable idle/error state with no stale frame, sound, or held input. Release held input on focus loss, replacement, error, and close. Errors must not expose content paths, ROM bytes, or core-internal details.

### Content and persistence limits
- **D-07:** Open only user-selected local `.nes` content after the bounded reader validates the exact profile and package limit. Use generated/licensed content for automated proof; never include ROM bytes in the repository, app bundle, logs, or evidence.
- **D-08:** Do not persist NES battery RAM or snapshots in this phase. The guide must state that game-written progress may be lost when the session closes.
- **D-09:** Bundle the exact package's required license and notices in the app. Keep all package, profile, and support-boundary text factual and avoid broad compatibility claims.

### the agent's Discretion
- Follow the existing AppKit and Phase 5 UI contract for all visual choices and state copy not otherwise fixed above; keep the game raster primary and status/help subordinate.
- Choose the smallest implementation that composes the existing content reader, serialized host session, display adapter, input state, and audio output. Keep dependencies flat and keep the installed macOS player check as the canonical end-to-end route.
- Add no new product capability beyond the accepted Phase 12 requirements.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Phase scope and package evidence
- `.planning/workstreams/macos-player/ROADMAP.md` — Phase 12 goal, exact success criteria, dependency on Phase 11, and local-only scope.
- `.planning/workstreams/macos-player/REQUIREMENTS.md` — Locked PLAYER-01 through PLAYER-05 acceptance contract and formal-support boundary.
- `.planning/workstreams/macos-player/research/v1.4-nesturbator-experimental-package/DECISIONS.md` — Due-diligence synthesis, immutable package facts, selected trust boundary, and Phase 12 recommendations.
- `.planning/workstreams/macos-player/phases/11-exact-nesturbator-package-consumer/evidence/exact-package-consumer.json` — Actual v0.1.15 archive/package identity, profile metadata, RGB24/A/V observations, generated fixture result, and missing-receipt limitation.
- `.planning/workstreams/macos-player/phases/11-exact-nesturbator-package-consumer/11-CONTEXT.md` — The Phase 11 decisions and public consumer boundary inherited here.
- `docs/nesturbator-profile.md` — Current LibFuturo profile description and local check route; reconcile package-specific claims against Phase 11 evidence.

### Existing native player and verification patterns
- `.planning/workstreams/macos-player/milestones/v1.2-phases/05-a78-and-dmg-in-one-macos-player/05-UI-SPEC.md` — Approved AppKit layout, copy, accessibility, error, keyboard-help, and resize conventions to preserve.
- `src/macos-host/LFHostApplication.m` and `src/macos-host/LFHostApplication.h` — Existing window, picker, menus, player states, accessibility, error, and footer implementation.
- `src/macos-host/LFHostSession.m` — Serialized session lifecycle, frame progression, and host pacing integration point.
- `src/macos-host/LFContentReader.m` — Existing bounded content reader and profile routing integration point.
- `src/macos-host/LFDisplayAdapter.m` — Production pixel-format conversion and raster fitting integration point.
- `src/macos-host/LFInputState.m` — Existing key mapping, held-input tracking, and focus-loss cleanup pattern.
- `src/macos-host/LFAudioOutput.m` and `src/macos-host/LFAudioBufferPool.c` — Existing native audio path and bounded-buffer ownership.
- `scripts/check-macos-player.sh` and `tests/installed-macos-host/` — Canonical local build/install and native app acceptance routes.
- `src/macos-host/CMakeLists.txt` and `cmake/NesturbatorReleasePackage.cmake` — App bundle notice and exact released-package integration points.
- `.planning/WORKFLOW.md` — Standing implementation, validation, UI review, and dogfood-install defaults.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- The player already has one shared AppKit window, one native content picker, profile-aware footer/help, an accessible game view, and retryable native error handling.
- The bounded reader, serialized session owner, production display adapter, input-state tracker, and preallocated native audio route provide existing seams for this profile.
- Phase 11's generated NROM consumer and exact package evidence give the actual v0.1.15 format, geometry, sample rate/capacity, and profile identity. The automated native route can reuse its generated fixture/oracle without carrying ROM bytes into product assets.

### Established Patterns
- Use AppKit system controls, semantic typography/colors, native picker/menus/alerts, and the existing profile-specific footer; do not invent a second player design language.
- Keep guest work serialized and separate from AppKit and audio callbacks. Clear the old display/audio/input state at selected replacement before attempting a new content session.
- Build and install through `scripts/check-macos-player.sh --build`; the approved local development build updates `~/Applications/LibFuturo.app` without constituting a public release.

### Integration Points
- The exact package route and profile metadata connect through the public LibFuturo API to the host session, RGB24 display path, NES input mask, NTSC audio path, and existing AppKit shell.
- App-bundle packaging must copy the package's own license and notice files. The player acceptance harness must assert the installed app's first-frame pixels/raster geometry and audio behavior using generated content.

</code_context>

<specifics>
## Specific Ideas

- Use the existing player's compact profile-specific footer style for the NES key map, while preserving complete accessible help.
- Keep the app usable as a local experiment before the receipt arrives, with no UI language that implies formal NES support.
- The user approved proceeding experimentally and asked to follow the synthesized recommendations; no further visual preference or custom branding was specified.

</specifics>

<deferred>
## Deferred Ideas

- Formal NES support until the next immutable receipt-bearing Nesturbator release and LibFuturo qualification.
- NES saves, snapshots, other profiles/boards/titles, additional platforms, public release, and integrating other emulator cores.
- General player diagnostics and crash-reporting work stays in its separately captured project backlog; it is not part of this playback slice.

</deferred>

---

*Phase: 12-experimental-nes-playback-in-the-macos-player*  
*Context gathered: 2026-12-06*

## Addendum: receipt-bearing package refresh (2026-12-07)

This addendum supersedes D-01's v0.1.15 package pin and the assumption in D-02 that no release-bound receipt is available for Phase 12. Plans 12-01 through 12-03 and their summaries/evidence remain historical records of their v0.1.15 work; do not rewrite them as if they used v0.1.20.

### Exact upstream input

- Use only the immutable Nesturbator v0.1.20 macOS arm64 library asset at `https://github.com/szTheory/nesturbator/releases/download/v0.1.20/nesturbator-0.1.20-library-macos-arm64.zip`, SHA-256 `a9d148778738d3946b03d9bfbfa3942ec456df709e4ce5c0607d87216994194f`, 126686 bytes.
- Pair it with `https://github.com/szTheory/nesturbator/releases/download/v0.1.20/provider-ntsc-release.json`, SHA-256 `1cc746f36378156af9a089072b8bf90c4846c04b8f77ac19dea926f0bedd8a66`.
- The official release metadata reports tag `v0.1.20`, `immutable: true`, and source commit `939bfbed1c72586fa101959794b60039f31754e8`. The downloaded package and receipt hashes were independently recomputed and match the published release digests.
- The schema-v3 `provider-release-asset` receipt binds that source, the exact package digest, provider/profile contract, compatibility revisions, rights and notices, DABG scenario, and the upstream candidate/main/release PR plus release-source CI identities. The linked release-source run `47748491756` completed successfully; its exact macOS arm64 build job and publish job succeeded, including upstream artifact and receipt attestation verification. Cross-check that public run and asset metadata when producing Phase 12 evidence.
- Verify the release asset's published attestation and receipt binding using the available supported verifier. The GitHub release-source workflow's own successful verification of both the package and receipt is authoritative upstream evidence; retain an inability to initialize a local verifier as a distinct limitation if it persists, rather than substituting another package or claiming a locally verified signature.

### Phase 12 execution boundary

**Assumption-delta decision — promote:** The active package identity is the exact Nesturbator release plus its paired receipt, source commit and package digest. Promote v0.1.20 to the sole current Phase 12 candidate; v0.1.15 remains historical evidence only. Do not add version fallback or simultaneous package selection.

- Refresh the live CMake package gate, public relocated consumer, macOS player build, app metadata, guide, and evidence to v0.1.20. Recheck package-specific header/profile/output metadata, archive architecture, licenses/notices, and no-ROM distribution. Preserve the exact single-profile and generated/licensed-fixture scope.
- Keep the player and user guide labelled **Experimental NES**, as already approved. The published receipt removes the earlier receipt-unavailable condition, but formal support remains gated on both this release's exact LibFuturo consumer proof and the full host qualification; do not infer broad game compatibility or additional persistence from the upstream receipt.
- Before installing, close the T-12-09 race in the local installer with a final active-process check immediately before replacement and test rollback after the existing app has moved aside. Installation into `~/Applications/LibFuturo.app` is authorized after the complete checks pass. Recheck running processes at that gate, preserve any active user instance, and never terminate the user's app.
- Keep ROMs and personal paths out of tracked files, app resources, diagnostics and evidence. Keep upstream Nesturbator read-only; no sibling-repository edits or upstream operational actions are authorized.

# v1.2 Scope Research — One Profile-Aware macOS Reference Player

**Selected:** 2026-11-19, after independent product, architecture, implementation, and candidate-readiness fan-out plus maintainer direction.

## Recommendation

Extend the existing macOS reference app to support the existing Atari 7800 route and the GabbaBoy DMG route. Keep one app per supported host platform and put core differences at the profile/session, display, input, audio, and save boundaries. Do not create one app per console. Treat the player as a small LibFuturo reference and dogfood host; Playstead and other frontends consume the public LibFuturo SDK directly.

Before app integration, require a fresh current-tree run of exact GabbaBoy source, generated DMG fixture, and relocated installed-consumer evidence. Historical results do not satisfy this gate. Once it passes, add DMG presentation, fixed keyboard controls, stereo output, normal macOS full-screen, and local battery-backed game-save persistence.

## Fan-out evidence

The user-authorized read-only comparison covered GlueyNeo, GabbaBoy, Nesturbator, Cogmaster, Schwaystation, and Tendies64. No sibling repository was built or modified.

- GlueyNeo and Cogmaster expose reusable cores/libraries and headless consumers; neither puts a separate product UI in each core.
- Nesturbator and Schwaystation keep core/consumer responsibilities apart from host UI. Schwaystation's profile structure also demonstrates multiple machine profiles inside one core-facing product boundary.
- Tendies64's project direction assigns UI, file access, and physical-device concerns to the host.
- GabbaBoy has an optional SDL player, but its C core is separately embeddable. That optional upstream player is not a reason for LibFuturo to create a second DMG-only macOS app.
- The first architecture recommendation called a separate DMG companion because the current macOS implementation is A78-shaped and a companion looked like a low-risk slice. That reasoning overfit the current code layout and milestone size. The comparison does not establish that per-console player shells reduce long-term maintenance; it supports keeping cores/profile behavior behind a host boundary.

## Candidate and evidence facts

- The selected route is GabbaBoy `v0.3.0`, exact commit `a3f3390451f9a893aa47475f15a722ada86daaa6`, profile `gabbaboy-dmg-v1` / `gabbaboy-dmg-default`.
- The profile reports a 160×144 DMG raster and signed 16-bit stereo audio at 48 kHz. The app must use the profile contract rather than A78 display/audio assumptions.
- The battery qualification fixture is project-generated: 32 KiB DMG MBC1 ROM, cartridge type `$03`, 8 KiB battery-backed RAM, no RTC; builder identity recorded by the candidate-readiness review as SHA-256 `6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a`.
- Historical source and relocated-consumer records exist, but they were not produced from the current LibFuturo tree. The shared worktree is dirty and contains newer uncommitted source changes. Phase 4 must bind a fresh run to the then-current tree, generated fixture, installed package, and exact pinned core before app work proceeds.
- Source facts and fixture-generation rules are also documented in [the GabbaBoy profile](../../../../../docs/gabbaboy-profile.md), [the pinned-source declaration](../../../../../cmake/GabbaBoyProbe.cmake), and [the fixture record](../../../../../tests/fixtures/gabbaboy/README.md). Those files do not replace the fresh milestone gate.

## Tradeoffs and boundaries

| Choice | Reason | Cost or limit |
|---|---|---|
| One profile-aware macOS app | Prevent per-console UI, packaging, and release paths from multiplying; exercise the same host boundary for two distinct consoles | Host code must stop assuming one raster, one input map, or mono audio; profile seams must stay explicit |
| Reference player remains spartan | Useful for local play, integration proof, and dogfooding without competing with a frontend | No personal library, imports/catalogue, account, sync, save history, advanced effect catalog, or plugin framework |
| Direct SDK integration for frontends | Keeps LibFuturo useful to Playstead and independent launcher authors without making a particular app a dependency | Each frontend owns its own UX and integration lifecycle |
| Battery-backed saves only | Preserves the game's persistent cartridge RAM across process restarts | Machine snapshots are separate. Restoring one can rewind cartridge RAM, so snapshots need their own selection and newer-save protection policy |
| Fixed keyboard map; no remapping surface | Covers local play with a small host scope and avoids a new Settings product | Physical controllers and configurable bindings are later decisions |
| Standard AppKit full-screen | Adds expected macOS window behavior without per-console UI or custom visual effects | This is macOS behavior only, not a portable full-screen claim |

## Adversarial check

The scope avoids both extremes: it neither creates one application per core nor attempts a universal cross-platform host framework before the second profile is proven in the existing app. Its immediate risk is shared-host coupling: an A78-specific assumption in display, controls, timing, or audio could regress while the DMG route is added. The roadmap therefore starts with current-source consumer qualification, preserves an A78 regression route, and accepts only the named generated profiles on local macOS arm64. Linux, Windows, browser, PSP/other constrained devices, hardware controls, and software release are not implied.

## Forward proposal

After v1.2, consider a Linux profile-aware reference host for the qualified A78 and DMG profiles. It would test the same SDK boundary on a second native platform. Promote that proposal only after v1.2's source/fixture/installed evidence is complete and current Linux dependencies plus an installed-consumer route are concrete; choose a toolkit from then-current evidence. This is a proposal, not pre-approved scope.

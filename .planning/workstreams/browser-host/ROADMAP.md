# Roadmap: libfuturo browser host

## Overview

A Mac user can open a local reference player in visible Chrome, select an Atari 7800 `.a78` file and play with standard NTSC two-button controls, Reset and Select. The player uses the installed public LibFuturo WebAssembly package for Muhtari v0.10.0/API 7, profile `muhtari-ntsc-v1`, configuration `muhtari-ntsc-joystick-default`. Phase 10 proves the package and relocated consumer first. Phase 11 builds and qualifies the player on macOS arm64 and retains the separate Linux API 8 baseline. See the [milestone context](milestones/v2.3-MILESTONE-CONTEXT.md) and [requirements](REQUIREMENTS.md).

## Milestones

- 🚧 **v2.3 Mac Browser Player** — Phases 10–11. Selected for planning on 2026-11-20. Package feasibility and browser qualification are pending.
- ⛔ **v2.2 Firefox Browser Host Qualification** — Phase 8 stopped on its single Firefox attempt at the trusted-input assertion. The harness ordering correction passed locally, Firefox was not retried, HOST-10/VERIFY-05 remain unqualified, and Phase 9 was not started. The stop stays in force. See the [v2.2 archive](milestones/v2.2-ROADMAP.md) and [Phase 8 summary](milestones/v2.2-phases/08-firefox-consumer-and-scenario-parity/08-01-SUMMARY.md).
- ✅ **v2.1 PAL Playback in the Browser Host** — Phases 6–7. Local API 8 Chrome qualification completed on 2026-11-12. Hosted exact-source qualification and branch protection remain unverified. See the [v2.1 archive](milestones/v2.1-ROADMAP.md).
- ✅ **v2.0 Browser Battery Save Persistence** — Phases 4–5. Local qualification completed on 2026-11-11. See the [v2.0 archive](milestones/v2.0-ROADMAP.md).
- ✅ **v1.9 Browser Host Real-Core Proof** — Phases 1–3. Completed on 2026-11-10. See the [v1.9 archive](milestones/v1.9-ROADMAP.md).

## v2.3 — Mac Browser Player

## Phases

- [x] **Phase 10: API 7 Web Package and Relocated Consumer** - Prove the exact installed API 7 package can support a downstream Wasm consumer. (completed 2026-11-21)
- [ ] **Phase 11: Mac Browser Player and Qualification** - Deliver a local player and verify the visible Chrome journey while retaining the API 8 regression.

## Phase Details

### Phase 10: API 7 Web Package and Relocated Consumer

**Goal**: An integrator can build and consume the exact API 7 Web package from a moved installation prefix through the public LibFuturo API.

**Depends on**: Nothing (first phase). Use the archived v2.1 package and Linux Chrome route as the regression baseline.

**Requirements**: BUILD-05, HOST-11, CI-03

**Success Criteria** (what must be TRUE):

1. The existing digest-pinned Linux/amd64 Emscripten toolchain builds and installs Muhtari v0.10.0/API 7 at the exact required source pin. An integrator can verify its distinct source, build, profile and configuration identity and capabilities from the installed package. The API 8 package retains its existing profile set, identity rules and output behavior.
2. A downstream C consumer configures and links against the relocated package with checkout, build and original staging paths denied. Running the generated A78 fixture through the public API verifies the exact profile and configuration, supported input mask and absence of PAL, battery-media and snapshot capabilities. Incorrect API/profile identity is rejected.
3. The canonical Linux browser workflow builds each required package once, reuses setup and passes its API 7 feasibility result downstream without removing or weakening the API 8 route. Build and consumer results are attributable to their own exact source and artifacts, and hosted status stays pending unless the tested source, authorized ref, workflow and artifacts match.

**Plans**: [11-01 installed API 7 player](phases/11-mac-browser-player-and-qualification/11-01-PLAN.md), [11-02 lifecycle and accessible controls](phases/11-mac-browser-player-and-qualification/11-02-PLAN.md), [11-03 visible Chrome qualification](phases/11-mac-browser-player-and-qualification/11-03-PLAN.md), [11-04 docs and final regressions](phases/11-mac-browser-player-and-qualification/11-04-PLAN.md).

**Feasibility gate.** Start with syntax and contract checks and a focused compile in the pinned SDK. Then run the full install, relocate, link and public consumer execution check. Player implementation starts after all package/consumer acceptance checks pass. If the route fails, isolate the first failing stage and make a focused correction when the cause is in scope. If completing API 7 would materially expand the effort or change the supported player contract, record the blocker and ask whether to scope an API 8 one-button diagnostic demo separately. Keep Phase 11 pending until the API 7 gate passes or the maintainer changes scope.

### Phase 11: Mac Browser Player and Qualification

**Goal**: A Mac user can run the installed API 7 reference player in visible Chrome with local content selection, documented controls and predictable session behavior.

**Depends on**: Phase 10

**Requirements**: HOST-12, HOST-13, ACCESS-01, VERIFY-07, VERIFY-08, DOC-05

**Success Criteria** (what must be TRUE):

1. A user serves only the built player assets over loopback HTTP with `application/wasm` for Wasm, selects one local `.a78` in the labeled picker, and can recover from invalid or unsupported input. Play becomes available after Wasm initialization. The player reads the selected file into session memory and neither sends nor persists its bytes, name or path.
2. The generated fixture renders the expected profile output and verifies the supported directions, both fire buttons, Reset and Select. An explicit Start or Resume gesture activates Web Audio and actual context state is reflected in the UI. Pause, page hide, stop and reopen release held inputs and retire pending frame and audio work so an old session cannot resume or enqueue work.
3. The user can operate the named controls by keyboard, see focus, leave the playfield, and receive status announcements. The playfield handles game keys only while focused during play. Controls remain reachable at 320 CSS pixels and 200% zoom.
4. One unfiltered local run qualifies the installed player in visible, pinned Chrome for Testing on native macOS arm64 using a temporary browser profile. The validator binds source, core, profile/configuration, SDK and package, fixture and oracle, consumer and served digests, browser and OS, origin and MIME, and individual outcomes. It rejects missing, failed, skipped, cancelled, stale or mismatched results.
5. The canonical Linux/amd64 API 8 Chrome regression executes all eight scenarios with their original independent oracles, including its profile and save coverage. Browser guidance lets a user reproduce the API 7 route and distinguishes its local-file and no-save contract, the exact macOS result, the separate Linux regression, pending hosted status where applicable, and remaining compatibility limits. The Firefox v2.2 stop remains in force.

**Plans**: 4/4 plans executed
- [x] 11-01-PLAN.md
- [x] 11-02-PLAN.md
- [x] 11-03-PLAN.md
- [x] 11-04-PLAN.md

**UI hint**: yes

**Qualification boundaries.** Use a small static reference player outside `tests/`, plain browser APIs and the public installed consumer. Keep fixture oracles and test controls in the harness. Pin the Chrome for Testing mac-arm64 artifact and checksum before the run. Preflight the served assets and browser startup, then run the full Mac and Linux routes. Launch the visible Chrome window without taking foreground focus when the check permits. Use generated, lawful fixtures and verify cleanup of the isolated browser instance. The milestone covers one local NTSC player and one exact macOS Chrome target. Additional browsers and platforms, durable saves, PAL in the player, named-game compatibility, physical audio, public hosting and software release remain outside this scope.

## Progress

**Execution order:** Phase 10 → Phase 11. Local work can proceed while exact-source hosted binding is pending.

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 10. API 7 Web Package and Relocated Consumer | 2/2 | Complete    | 2026-11-21 |
| 11. Mac Browser Player and Qualification | 4/4 | In Progress |  |

**Coverage:** All nine v2.3 requirements map to one phase each. Phase 10's BUILD-05, HOST-11 and CI-03 criteria are complete locally: the API 7 relocated consumer and canonical API 7/API 8 route passed, and current-source hosted evidence tests enforce exact authorized run binding. Hosted CI itself remains pending without an authorized remote ref. Phase 11's HOST-12 player, HOST-13 lifecycle, ACCESS-01 scoped accessibility, VERIFY-07 native Mac route, VERIFY-08 separate API 8 regression and DOC-05 guide all passed their final local checks. Phase 11 remains in progress for independent reviews and verification; hosted CI remains pending without exact tested source/ref/workflow/artifact binding.

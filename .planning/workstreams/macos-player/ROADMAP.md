# Roadmap: libfuturo

## Milestones

- 🚧 **v1.2 — Unified macOS Reference Player: GabbaBoy DMG** — Phases 4–6 selected.
- ✅ **v1.1 — A78 Console Select Support** — Phase 3 completed and archived 2026-11-19.
- ⏸ **v1.0 — Native macOS A78 Dogfood App** — Phase 1 complete; Phase 2 release gates remain pending.

## v1.2 — Unified macOS Reference Player: GabbaBoy DMG

One local macOS arm64 reference app opens Atari 7800 and the selected GabbaBoy DMG profile through the public LibFuturo SDK. The v1.2 finish line includes profile-correct input, picture and audio, standard macOS full-screen for both profiles, and local battery saves for the selected DMG cartridge route. The [v1.2 context](milestones/v1.2-MILESTONE-CONTEXT.md) and [scope research](research/v1.2-profile-aware-player/SUMMARY.md) record the decisions and scope limits.

## Phases

- [x] **Phase 4: GabbaBoy DMG Consumer Qualification** - Qualify the selected pin and generated fixture through source and relocated installed SDK consumers before app integration. (completed 2026-11-19)
- [ ] **Phase 5: A78 and DMG in One macOS Player** - Open and play either route in the same app with the correct controls, video, audio, and native full-screen.
- [ ] **Phase 6: Local DMG Battery Saves** - Carry game progress across a fresh app process and document the two supported routes.

## Phase Details

### Phase 4: GabbaBoy DMG Consumer Qualification

**Goal**: A LibFuturo adopter can reproduce the exact selected DMG route on the current tree, including from a relocated SDK installation. A passing result is required before DMG app integration starts.

**Depends on**: Existing GabbaBoy and installed-consumer routes. The previous app milestone ended at Phase 3.

**Requirements**: QUAL-01, VERIFY-04

**Success Criteria** (what must be TRUE):

1. A fresh run identifies GabbaBoy `v0.3.0` at `a3f3390451f9a893aa47475f15a722ada86daaa6`, the exact LibFuturo source tree used, and `gabbaboy-dmg-v1` / `gabbaboy-dmg-default`. The report ties that source to the fixture bytes, installed package, both consumer binaries, and both run results.
2. The project-generated DMG MBC1 cartridge independently checks as a 32 KiB ROM, type `$03`, with 8 KiB battery RAM and no RTC. Source and relocated installed consumers using public SDK calls each match independent expected input, 160×144 video, and stereo PCM observations for the selected route.
3. An independent consumer builds and runs against the relocated package with the checkout, build and original staging paths denied. A wrong pin, fixture or artifact identity, mismatched oracle result, or missing required evidence cannot pass the gate. A failed qualification blocks Phase 5.

**Plans**: 1/1 plans complete

Plans:
- [x] 04-01-PLAN.md — Qualify the pinned DMG route through source and isolated relocated installed SDK consumers.

### Phase 5: A78 and DMG in One macOS Player

**Goal**: A user can play either supported profile from one native app and enter or leave full-screen during either session.

**Depends on**: Phase 4 passing with fresh source, fixture, and relocated installed-consumer evidence.

**Requirements**: HOST-05, HOST-06, HOST-07, HOST-08, HOST-09, REG-02

**Success Criteria** (what must be TRUE):

1. A user opens an A78 or supported DMG image through the same app's normal entry point, and the corresponding profile loads. A CGB-only image is reported as unsupported, and the player offers only the selected A78 and DMG routes.
2. The production view shows the DMG fixture at its profile dimensions of 160×144, with the expected literal colors and correct fit and scaling. The existing A78 route still produces its expected presentation.
3. The documented fixed keyboard map sends DMG directions, A, B, Start and Select to the guest. Focus loss and session close release held inputs. The A78 input and console controls continue to work.
4. The native audio path submits DMG signed 16-bit stereo samples at 48 kHz with distinct left and right channels intact. The A78 audio path and mute behavior pass regression checks.
5. Standard macOS full-screen entry and exit preserve the active session and guest progress in both profiles. The A78 pause/resume, reset, open/close and ordered shutdown journeys still pass.

**Plans**: 4

Plans:
- [x] 05-01-PLAN.md — Add and prove the installed dual-profile DMG session route.
- [x] 05-02-PLAN.md — Present literal DMG shades and wire the fixed keyboard map.
- [ ] 05-03-PLAN.md — Preserve DMG stereo through the native audio path.
- [ ] 05-04-PLAN.md — Integrate the production picker, verify full-screen continuity, document and close the installed gate.

**UI hint**: yes

### Phase 6: Local DMG Battery Saves

**Goal**: The selected DMG route resumes its game-written battery progress after an orderly app close and relaunch, and users can find the supported routes and their limits in the player guide.

**Depends on**: Phase 5's working DMG session in the unified app.

**Requirements**: SAVE-07, VERIFY-05, DOC-03

**Success Criteria** (what must be TRUE):

1. Through the app's normal open/close lifecycle, the generated DMG guest reaches an independently observed battery checkpoint. A fresh app process opening the same cartridge imports the matching local save before the first guest advance and continues from that checkpoint.
2. A fixture run with mismatched content or profile identity refuses the save and leaves the previously committed bytes intact. An injected local write failure also preserves the last valid save, which a subsequent fresh process can still load.
3. The player guide shows how to open the supported A78 and DMG images, use the fixed DMG keys and macOS full-screen, and understand local battery-save behavior. It names the exact profile, fixture and platform limits and distinguishes cartridge battery RAM from machine snapshots.

**Plans**: TBD

## Verification Notes

- Begin with the cheapest preflight that can disprove the exact source or fixture route. Capture the source identity of the actual build inputs, including relevant local changes if present. Historical reports are useful for comparison. Phase 5 requires a fresh passing Phase 4 result.
- Use the existing relocated-consumer and production app harnesses where they fit. Collect actual guest input effects, production-view pixels and geometry, and native audio submission with generated content. Use the [workflow's native check guidance](../../WORKFLOW.md) for isolation, background execution and process cleanup.
- Use the player path for the save restart proof. A core-only save import check does not exercise the app's write and restore policy. Use scratch save storage for identity and write-failure cases and compare the previous committed bytes and subsequent guest progress.

## Progress

| Phase | Plans Complete | Status | Completed |
|---|---|---|---|
| 4. GabbaBoy DMG Consumer Qualification | 1/1 | Complete    | 2026-11-19 |
| 5. A78 and DMG in One macOS Player | 2/4 | Executing | — |
| 6. Local DMG Battery Saves | 0/TBD | Not started | — |

All 11 v1.2 requirements are assigned once. See the [requirements traceability table](REQUIREMENTS.md#traceability).

## Completed: v1.1 — A78 Console Select Support

The native A78 player and existing `muhtari-ntsc-v1` API 7 route now expose guest-visible Select through source and relocated installed consumers and the AppKit Game menu. All eight requirements passed. The final local route passed 90/90 CTests and 103/103 required results. The milestone audit found no unsatisfied requirements or broken flows; the UI review's 22/24 score and three evidence improvements are advisory.

- [Archived roadmap](milestones/v1.1-ROADMAP.md)
- [Archived requirements](milestones/v1.1-REQUIREMENTS.md)
- [Milestone audit](milestones/v1.1-MILESTONE-AUDIT.md)
- [Phase 3 evidence](milestones/v1.1-phases/03-a78-console-select/03-VERIFICATION.md)

## Earlier milestone still incomplete: v1.0

Do not mark v1.0 complete or treat local development installation as a release. Phase 2 still requires exact source/ref/workflow binding and Apple notarization access. Its [context](milestones/v1.0-MILESTONE-CONTEXT.md), [state](milestones/v1.0-STATE.md), [requirements](milestones/v1.0-REQUIREMENTS.md), [roadmap](milestones/v1.0-ROADMAP.md), and [phase records](milestones/v1.0-phases/) remain preserved.

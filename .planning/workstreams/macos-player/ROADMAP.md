# Roadmap: libfuturo

## Milestones

- 🚧 **v1.4 — Experimental Nesturbator Support in the macOS Player** — Phases 11–12.
- ✅ **v1.3 — Linux Profile-Aware Reference Host** — completed 2026-12-06; four phases. See [roadmap archive](milestones/v1.3-ROADMAP.md), [requirements](milestones/v1.3-REQUIREMENTS.md), and [audit](milestones/v1.3-MILESTONE-AUDIT.md).
- ✅ **v1.2 — Unified macOS Reference Player: GabbaBoy DMG** — completed and archived 2026-11-20; all three phases and 11 requirements passed. See [archive](milestones/v1.2-ROADMAP.md).
- ✅ **v1.1 — A78 Console Select Support** — completed and archived 2026-11-19. See [archive](milestones/v1.1-ROADMAP.md).
- ⏸ **v1.0 — Native macOS A78 Dogfood App** — Phase 1 complete; Phase 2 exact-source and notarization release gates remain pending. See [archived roadmap](milestones/v1.0-ROADMAP.md).

## v1.4 — Experimental Nesturbator Support in the macOS Player

Add local experimental NES playback to the existing macOS arm64 player. First establish that a fresh public LibFuturo consumer can run the exact released Nesturbator v0.1.15 library from a relocated install. Then verify that the macOS player can open local NES content, play it with keyboard controls, and recover from open failures. Formal NES support requires a later immutable upstream release with the provider receipt and independent LibFuturo qualification. The local experiment can proceed before that release. See the [requirements](REQUIREMENTS.md) and [due diligence](research/v1.4-nesturbator-experimental-package/DECISIONS.md).

## Phases

- [x] **Phase 11: Exact Nesturbator Package Consumer** - Verify the pinned package and exercise it through a relocated public LibFuturo consumer. (completed 2026-12-06)
- [ ] **Phase 12: Experimental NES Playback in the macOS Player** - Play local NES content with native video, audio, keyboard controls and clear experimental limits.

## Phase Details

### Phase 11: Exact Nesturbator Package Consumer

**Goal**: A maintainer can build against the pinned macOS arm64 Nesturbator v0.1.15 release and run a fresh public LibFuturo consumer from a relocated install.

**Depends on**: Nothing

**Requirements**: PKG-01, PKG-02

**Success Criteria** (what must be TRUE):

1. The maintainer can build the NES adapter using the selected archive after preflight verifies the downloaded SHA-256, package identity and arm64 architecture against the recorded release pins. An incorrect archive, architecture or package identity fails before use without substituting another release or a source build.
2. A fresh consumer opens generated NROM content and produces the expected video and audio through the public LibFuturo API. Both imported packages resolve inside the moved installation, and checks detect stale install paths or the wrong package identity.
3. The result records the release, source commit, downloaded archive digest, imported target and archive, fixture and consumer identity. The public consumer reports the exact profile contract needed for host admission, buffers and pacing.

**Plans**: 11-01

### Phase 12: Experimental NES Playback in the macOS Player

**Goal**: A user can play local NES content through the pinned experimental profile in the existing macOS arm64 player.

**Depends on**: Phase 11

**Requirements**: PLAYER-01, PLAYER-02, PLAYER-03, PLAYER-04, PLAYER-05

**Success Criteria** (what must be TRUE):

1. The user can open a valid local `.nes` file through `nesturbator-ntsc-v1` within its verified content limit. Malformed, unsupported, oversized or mismatched-profile inputs receive truthful feedback and can be retried.
2. A generated fixture played through the native app shows the expected first-frame pixels and raster geometry through the verified RGB24 path. Its audio reaches the native output path with the verified sample format and capacity.
3. The user can find and use the fixed keyboard map for directions, A, B, Start and Select. Held inputs clear on focus loss, replacement, error or close. Playback uses nominal 60/1 Hz host pacing, which the guide identifies as a host policy while the core cadence remains undeclared.
4. Canceling the picker preserves the active session. An invalid or unsupported replacement leaves a retryable idle state with no stale picture, sound or held input. Feedback leaves out private paths and ROM bytes.
5. The player and guide identify the route as **Experimental NES** and name the exact profile and package. The app bundle includes the required license and notices and contains no ROMs. The guide explains that NES battery saves and snapshots do not persist.

**Plans**: 12-01, 12-02, 12-03
- [x] 12-01-PLAN.md
- [ ] 12-02-PLAN.md
- [ ] 12-03-PLAN.md

**Plan sequence**:

- **Wave 1 — 12-01**: exact combined SDK, profile, display/timing path, and direct installed-session proof.
- **Wave 2 — 12-02** *(depends on Wave 1)*: bounded content, audio, controls, picker recovery, and native AppKit playback proof.
- **Wave 3 — 12-03** *(depends on Waves 1–2)*: user guide, final product checks, evidence, and local app installation.

**UI hint**: yes

## Progress

| Phase | Plans Complete | Status | Completed |
|---|---|---|---|
| 11. Exact Nesturbator Package Consumer | 1/1 | Complete    | 2026-12-06 |
| 12. Experimental NES Playback in the macOS Player | 1/3 | In Progress | — |

## Separate Earlier Release Gate

Do not treat local development installation as a release. Phase 2 still requires exact source/ref/workflow binding and Apple notarization access. Its [context](milestones/v1.0-MILESTONE-CONTEXT.md), [state](milestones/v1.0-STATE.md), [requirements](milestones/v1.0-REQUIREMENTS.md), [roadmap](milestones/v1.0-ROADMAP.md), and [phase records](milestones/v1.0-phases/) remain preserved.

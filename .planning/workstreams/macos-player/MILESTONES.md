# Native macOS player milestones

## v1.4 Experimental Nesturbator Support in the macOS Player (Complete: 2026-12-07)

**Phases completed:** 2 phases, 6 plans, 11 tasks

**Key accomplishments:**
- Phase 11's historical v0.1.15 package consumer established the exact-release and relocation pattern.
- Phase 12 refreshed that route to Nesturbator v0.1.20, whose published receipt and archive passed digest, attestation, relocated-consumer, and refusal checks.
- The installed macOS player uses that v0.1.20 package; generated NROM playback passed 39 native tests, and all 14 installer controls passed.
- The signed app at `~/Applications/LibFuturo.app` passed exact install readback and launch checks.

**Support boundary:** The app remains **Experimental NES**. The acceptance scope covers generated NROM content and one NTSC profile, not broad game/board compatibility or persistent NES saves. No public software release or product tag was created.

See the [milestone audit](milestones/v1.4-MILESTONE-AUDIT.md), [archived roadmap](milestones/v1.4-ROADMAP.md), [archived requirements](milestones/v1.4-REQUIREMENTS.md), and [phase evidence](milestones/v1.4-phases/).

---

## v1.3 Linux Profile-Aware Reference Host (Completed: 2026-12-06)

**Status:** OpenGSD milestone complete. No public software release or product tag was created.

**Closeout:** Override closeout. The milestone audit passed 11/11 requirements, 4/4 phase verifications, 3/3 integration handoffs, and 3/3 end-to-end flows. Four open artifacts (one partial quick task and three dormant seeds) were acknowledged and deferred; see the workstream [state](STATE.md#deferred-items).

**Known verification overrides:** 4 newly acknowledged, 0 carried forward (see [deferred items](STATE.md#deferred-items)).

**Phases completed:** 4 phases, 20 plans, 17 completed summaries, and 40 declared plan tasks/operation steps. The runtime summary-only counter found five task markers; many operational summaries do not repeat their plan task counts.

**Key accomplishments:**
- Qualified the pinned API 7 A78 and DMG profiles through source and relocated installed consumers, including refusal controls and the coverage matrix.
- Selected SDL 3.4.20 after the original Ubuntu desktop passed native window, picker, and audio probes; verified temporary access grants were removed.
- Delivered an installed-package Linux player for both profiles, with tested content routing, controls, output, replacement, and shutdown behavior.
- Passed DMG save recovery and the real Ubuntu desktop journey, then separately passed hosted qualification bound to its approved source and artifacts.

**Evidence limits:** Qualification covers generated fixtures on Ubuntu 24.04 x86_64 and software audio submission. It does not establish physical audio audibility or wider Linux compatibility.

See the [milestone audit](milestones/v1.3-MILESTONE-AUDIT.md), [archived roadmap](milestones/v1.3-ROADMAP.md), [archived requirements](milestones/v1.3-REQUIREMENTS.md), and [phase evidence](milestones/v1.3-phases/).

---

## v1.2 Unified macOS Reference Player: GabbaBoy DMG (Completed: 2026-11-20)

**Status:** OpenGSD milestone complete; no software release or product tag was created.

**Phases completed:** 3 phases, 12 plans, 20 tasks

**Key accomplishments:**
- Fresh source and relocated installed consumers pass for the pinned GabbaBoy DMG profile.
- Profile-aware result checks stop contradictory SDK metadata before native output while preserving both valid DMG STOP behaviors.
- The fixture-free macOS player now contains its failed-open feedback and retry flow plus ordered close and quit cleanup, with binary checks tied to implementation call sites.
- Window close and app-menu quit now join the retiring session's serialized teardown during content replacement.
- Local DMG battery saves restore an independent guest checkpoint in a fresh app process; failure recovery and the player guide are verified.

See the [milestone audit](milestones/v1.2-MILESTONE-AUDIT.md), [archived roadmap](milestones/v1.2-ROADMAP.md), and [archived requirements](milestones/v1.2-REQUIREMENTS.md).

---

## v1.1 A78 Console Select Support (Completed: 2026-11-19)

**Status:** OpenGSD milestone complete; no software release or product tag was created.

**Phases completed:** 1 phase, 4 plans, 9 tasks

**Key accomplishments:**
- The exact pinned API 7 core and generated guest passed the Select pulse gate with the documented 800/801 full-frame cadence.
- Public API 7 NTSC Select is proven through source and relocated installed consumers using the generated guest oracle.
- API 8 NTSC and PAL refuse Select while the SDK guide and example describe the normal API 7 NTSC contract.
- The macOS Game menu sends a one-advance Select pulse through the serialized host session, with automated NTSC behavior and PAL absence checks.

See the [milestone audit](milestones/v1.1-MILESTONE-AUDIT.md), [archived roadmap](milestones/v1.1-ROADMAP.md), [requirements](milestones/v1.1-REQUIREMENTS.md), and [phase evidence](milestones/v1.1-phases/03-a78-console-select/03-VERIFICATION.md).

## Current direction

v1.4 Experimental Nesturbator Support in the macOS Player is complete and archived. v1.5 Player Repro and Diagnostics is now active, with approved requirements and a three-phase roadmap awaiting approval in [ROADMAP.md](ROADMAP.md); its accepted research and capture boundary remain in [due diligence](research/v1.5-player-repro-diagnostics/DUE-DILIGENCE.md). Browser-host, Playstead, machine-state, and core-profiles retain their independent status and gates.

## Earlier milestone still incomplete

- **v1.0 — Native macOS A78 Dogfood App** (Phase 1 complete; Phase 2 release gates pending). Do not treat local development installation as a release. Exact source/ref/workflow mapping and notarization access remain required. Its [context](milestones/v1.0-MILESTONE-CONTEXT.md), [state](milestones/v1.0-STATE.md), [requirements](milestones/v1.0-REQUIREMENTS.md), [roadmap](milestones/v1.0-ROADMAP.md), and [phases](milestones/v1.0-phases/) remain preserved.

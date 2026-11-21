# Native macOS player milestones

## v1.3 Linux Profile-Aware Reference Host (In progress)

**Status:** Selected 2026-11-21; scope is one Ubuntu 24.04 LTS x86_64 target. SDL 3.4.20 remains a candidate pending native feasibility evidence.

**Goal:** Qualify the exact A78 and GabbaBoy DMG profiles through a relocated public consumer and one Linux C reference host, preserving profile-correct playback and DMG local battery saves.

See the [milestone context](MILESTONE-CONTEXT.md), [research synthesis](research/v1.3-linux-profile-aware-host/SUMMARY.md), and [requirements](REQUIREMENTS.md). Browser-host v2.3 remains independently audited with native Keychain and rendered UI gaps; resume when its safety trigger is resolved.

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

v1.3 Linux Profile-Aware Reference Host is active for Ubuntu 24.04 x86_64; keep SDL unselected until the native feasibility slice passes. Browser-host v2.3 remains a separate higher-ranked outcome to resume when the Keychain stop is resolved. Playstead remains parked.

## Earlier milestone still incomplete

- **v1.0 — Native macOS A78 Dogfood App** (Phase 1 complete; Phase 2 release gates pending). Do not treat local development installation as a release. Exact source/ref/workflow mapping and notarization access remain required. Its [context](milestones/v1.0-MILESTONE-CONTEXT.md), [state](milestones/v1.0-STATE.md), [requirements](milestones/v1.0-REQUIREMENTS.md), [roadmap](milestones/v1.0-ROADMAP.md), and [phases](milestones/v1.0-phases/) remain preserved.

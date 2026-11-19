# Native macOS player milestones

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

**v1.2 — Unified macOS Reference Player: GabbaBoy DMG** is selected. Extend the same profile-aware macOS app to A78 and GabbaBoy DMG, gated by fresh exact-source, generated-fixture, and relocated installed-consumer evidence. The accepted scope and cross-project fan-out are recorded in the [v1.2 context](milestones/v1.2-MILESTONE-CONTEXT.md) and [scope research](research/v1.2-profile-aware-player/SUMMARY.md). The player remains a spartan reference/dogfood host; Playstead and other launchers consume the SDK directly. The [rolling product roadmap](../../PRODUCT-ROADMAP.md) proposes a Linux profile-aware reference host as the next candidate after v1.2, not as approved scope. Playstead remains parked.

## Earlier milestone still incomplete

- **v1.0 — Native macOS A78 Dogfood App** (Phase 1 complete; Phase 2 release gates pending). Do not treat local development installation as a release. Exact source/ref/workflow mapping and notarization access remain required. Its [context](milestones/v1.0-MILESTONE-CONTEXT.md), [state](milestones/v1.0-STATE.md), [requirements](milestones/v1.0-REQUIREMENTS.md), [roadmap](milestones/v1.0-ROADMAP.md), and [phases](milestones/v1.0-phases/) remain preserved.

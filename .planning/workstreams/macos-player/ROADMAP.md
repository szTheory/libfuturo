# Roadmap: libfuturo

## Milestones

- ◉ **v1.2 — Unified macOS Reference Player: GabbaBoy DMG** — selected; phase roadmap being defined.
- ✅ **v1.1 — A78 Console Select Support** — Phase 3 completed and archived 2026-11-19.
- ⏸ **v1.0 — Native macOS A78 Dogfood App** — Phase 1 complete; Phase 2 release gates remain pending.

## Current direction

v1.2 extends the same macOS reference app to the approved A78 and GabbaBoy DMG routes. The fresh exact-source, generated-fixture, and relocated installed-consumer gate must pass before app integration. DMG display, a fixed keyboard map, stereo audio, standard macOS full-screen, and local battery-backed game saves are in scope; machine snapshots, CGB, rebind settings, library/sync, other platform ports, and release activity are out. See the [v1.2 context](milestones/v1.2-MILESTONE-CONTEXT.md) and [scope research](research/v1.2-profile-aware-player/SUMMARY.md). Playstead remains parked.

## Completed: v1.1 — A78 Console Select Support

The native A78 player and existing `muhtari-ntsc-v1` API 7 route now expose guest-visible Select through source and relocated installed consumers and the AppKit Game menu. All eight requirements passed. The final local route passed 90/90 CTests and 103/103 required results. The milestone audit found no unsatisfied requirements or broken flows; the UI review's 22/24 score and three evidence improvements are advisory.

- [Archived roadmap](milestones/v1.1-ROADMAP.md)
- [Archived requirements](milestones/v1.1-REQUIREMENTS.md)
- [Milestone audit](milestones/v1.1-MILESTONE-AUDIT.md)
- [Phase 3 evidence](milestones/v1.1-phases/03-a78-console-select/03-VERIFICATION.md)

## Earlier milestone still incomplete: v1.0

Do not mark v1.0 complete or treat local development installation as a release. Phase 2 still requires exact source/ref/workflow binding and Apple notarization access. Its [context](milestones/v1.0-MILESTONE-CONTEXT.md), [state](milestones/v1.0-STATE.md), [requirements](milestones/v1.0-REQUIREMENTS.md), [roadmap](milestones/v1.0-ROADMAP.md), and [phase records](milestones/v1.0-phases/) remain preserved.

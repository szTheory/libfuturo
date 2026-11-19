# Roadmap: libfuturo

## Milestones

- ✅ **v1.1 — A78 Console Select Support** — Phase 3 completed and archived 2026-11-19.
- ⏸ **v1.0 — Native macOS A78 Dogfood App** — Phase 1 complete; Phase 2 release gates remain pending.

## Current direction

No new macOS player milestone is selected. The rolling [product roadmap](../../PRODUCT-ROADMAP.md) proposes a native GabbaBoy DMG companion for the next milestone discussion. Promote it only after a fresh exact-source, generated-fixture, and installed-consumer check, and a separate scope decision for display, controls, and audio. Keep saves and snapshots out unless selected. Playstead remains parked.

## Completed: v1.1 — A78 Console Select Support

The native A78 player and existing `muhtari-ntsc-v1` API 7 route now expose guest-visible Select through source and relocated installed consumers and the AppKit Game menu. All eight requirements passed. The final local route passed 90/90 CTests and 103/103 required results. The milestone audit found no unsatisfied requirements or broken flows; the UI review's 22/24 score and three evidence improvements are advisory.

- [Archived roadmap](milestones/v1.1-ROADMAP.md)
- [Archived requirements](milestones/v1.1-REQUIREMENTS.md)
- [Milestone audit](milestones/v1.1-MILESTONE-AUDIT.md)
- [Phase 3 evidence](milestones/v1.1-phases/03-a78-console-select/03-VERIFICATION.md)

## Earlier milestone still incomplete: v1.0

Do not mark v1.0 complete or treat local development installation as a release. Phase 2 still requires exact source/ref/workflow binding and Apple notarization access. Its [context](milestones/v1.0-MILESTONE-CONTEXT.md), [state](milestones/v1.0-STATE.md), [requirements](milestones/v1.0-REQUIREMENTS.md), [roadmap](milestones/v1.0-ROADMAP.md), and [phase records](milestones/v1.0-phases/) remain preserved.

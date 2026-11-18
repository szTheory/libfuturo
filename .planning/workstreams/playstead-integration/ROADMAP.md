# Roadmap: libfuturo

## Milestones

- ✅ **v1.4 Playstead Runtime Integration Architecture Decision** — completed 2026-11-17; one decision-only phase, two plans, nine requirements. See the [archived roadmap](milestones/v1.4-ROADMAP.md), [requirements](milestones/v1.4-REQUIREMENTS.md), and [audit](milestones/v1.4-MILESTONE-AUDIT.md).
- ✅ **v1.3 Playstead GB/MBC1 Snapshot Readiness** — completed 2026-11-17; three phases, eight plans, twelve requirements. See the [archived roadmap](milestones/v1.3-ROADMAP.md), [requirements](milestones/v1.3-REQUIREMENTS.md), and [audit](milestones/v1.3-MILESTONE-AUDIT.md).

## Phases

<details>
<summary>✅ v1.4 Playstead Runtime Integration Architecture Decision — completed 2026-11-17</summary>

- [x] Phase 12: Runtime and State-Identity Architecture Decision — 2/2 plans, 9/9 requirements verified. This phase produced an ADR only; it did not inspect or modify a Playstead checkout or implement a runtime.

</details>

<details>
<summary>✅ v1.3 Playstead GB/MBC1 Snapshot Readiness — completed 2026-11-17</summary>

- [x] Phases 9–11: snapshot contract, fresh-process save-revision separation, and relocated installed qualification. See the [v1.3 archive](milestones/v1.3-ROADMAP.md) for phase details.

</details>

## Current Focus

No Playstead milestone is active. The v1.4 ADR preserves existing mGBA records and recommends that any future LibFuturo runtime be an explicit, separate choice for new sessions. Scoping implementation requires separate maintainer authorization for a read-only review of the current Playstead source and data model. No Playstead source review, write, runtime cutover, or migration is authorized by v1.4.

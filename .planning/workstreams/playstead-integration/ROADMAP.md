# Roadmap: libfuturo

## Milestones

- 🚧 **v1.4 Playstead Runtime Integration Architecture Decision** — Phase 12; decision-only scope, no runtime cutover or Playstead-repository changes.
- ✅ **v1.3 Playstead GB/MBC1 Snapshot Readiness** — Phases 9–11; audited and archived 2026-11-17.

## Current Milestone: v1.4 Playstead Runtime Integration Architecture Decision

**Goal:** Produce a reviewed, evidence-backed decision for whether and how Playstead should use LibFuturo, while keeping existing mGBA save and snapshot identities intact and making the process/trust boundary explicit.

**Selected recommendation:** Preserve existing mGBA sessions and records. If adoption proceeds, add LibFuturo as an explicit, separate runtime for selected new sessions, with independent runtime, save, and snapshot identities. Do not migrate or alias mGBA records. This is a recommendation for the architecture decision; no Playstead implementation or cutover is selected.

**Scope boundaries:** Create a LibFuturo-owned architecture decision record only. Do not modify or inspect a local Playstead checkout, replace its runtime, migrate user records, claim mGBA/GabbaBoy interoperability, or describe in-process native cores as isolated. Any later implementation requires an explicitly authorized read-only review of the current Playstead source and data model.

## Phases

Phase numbering continues after Phase 11; use `--ws playstead-integration` for every command in this workflow.

- [x] **Phase 12: Runtime and State-Identity Architecture Decision** — Choose or defer an additive LibFuturo runtime using explicit identity, persistence, and trust-boundary rules. (completed 2026-11-17)

## Phase Details

### Phase 12: Runtime and State-Identity Architecture Decision

**Goal**: A maintainer can decide whether and how Playstead should adopt LibFuturo without stranding existing mGBA saves or snapshots, and can identify the evidence and authority needed before implementation.
**Depends on**: Completed v1.3 SDK qualification and v1.4 research.
**Requirements**: ARCH-01, ARCH-02, IDENTITY-01, IDENTITY-02, IDENTITY-03, TRUST-01, MIGRATION-01, HANDOFF-01, SCOPE-01
**Success Criteria** (what must be TRUE):
  1. The reviewed ADR compares mGBA-only, additive LibFuturo for selected new sessions, and future replacement/migration, separating verified facts, inferences, unknowns, user impact, maintenance cost, compatibility risk, and evidence needed.
  2. A maintainer can identify the recommended path or explicit deferral, the conditions that could change it, and the distinct runtime/core/build/profile/content identities and save/snapshot namespaces; existing mGBA records remain attached to mGBA.
  3. The ADR distinguishes trusted in-process linking from a worker process and states what isolation is and is not provided; any proposed worker lists the required OS policy, IPC, lifecycle, and failure evidence.
  4. The migration policy forbids automatic conversion and explains the source-preservation, fail-closed refusal, reopen-and-verify, and rollback evidence required before a later converter could be selected.
  5. The implementation handoff names the authorized read-only Playstead source review, exact mGBA/runtime identities, first user workflow, and bounded consumer evidence still needed; v1.4 itself contains no Playstead edit, cutover, migration, or adoption claim.
**Plans**: 2/2 plans complete

**Wave 1**
- [x] 12-01-PLAN.md — Runtime and state-identity decision

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 12-02-PLAN.md — Independent ADR review

## Progress

**Execution Order:** Phase 12. The phase is a decision/documentation outcome; no runtime implementation phase is selected in v1.4.

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 12. Runtime and State-Identity Architecture Decision | 2/2 | Complete    | 2026-11-17 |

**Coverage:** All nine v1.4 requirements map exactly once to Phase 12. The completed v1.3 evidence remains in the [milestone archive](milestones/v1.3-ROADMAP.md).

## Archived v1.3 Overview

Expose optional snapshots through the public LibFuturo API for one exact GabbaBoy DMG MBC1 route, then prove orderly fresh-process continuation while host-owned game-save revisions remain independent. Acceptance requires both a source consumer and a relocated installed consumer using generated content and independent literal expectations. This is an SDK capability for an intended adopter; Playstead cutover and broader Game Boy compatibility require separate decisions and evidence.

**Selected tuple:** `gabbaboy-dmg-v1` / `gabbaboy-dmg-default`, generated 32 KiB ROM, MBC1 type `$03`, 8 KiB battery RAM, no RTC; local macOS arm64 consumer qualification only.

**Scope boundaries:** Keep the pinned GabbaBoy source/build and trusted in-process core model. Keep LibFuturo Player a reference host. No Playstead edits, mGBA save/state interoperability, additional cartridge/CGB routes, stable cross-build format, crash/power-loss durability, frontend, other-platform qualification, hosted CI, release, tag, or publication is selected. Existing workstream stops remain independent.

<details>
<summary>✅ v1.3 Playstead GB/MBC1 Snapshot Readiness (Phases 9–11) — completed 2026-11-17</summary>

## Phases

Phase numbering continues after the completed project's Phase 8. These phase IDs belong to `playstead-integration`; matching numbers in another workstream do not imply shared execution or dependencies. Use `--ws playstead-integration` throughout.

- [x] **Phase 9: Qualified DMG MBC1 Snapshot Contract** — Hosts discover, capture, and restore the exact route with identity-bound, mutation-safe refusals. (completed 2026-11-16)
- [x] **Phase 10: Fresh-Process Restore and Independent Save Revisions** — A source consumer restores R2 machine state while preserving the newer host-selected R3 save until explicit commit. (completed 2026-11-17)
- [x] **Phase 11: Relocated Installed Snapshot Qualification** — An isolated installed consumer proves the full journey and public guidance states the exact supported boundary. (completed 2026-11-17)

## Phase Details

### Phase 9: Qualified DMG MBC1 Snapshot Contract

**Goal**: A host can use the public snapshot API for the selected loaded cartridge with exact compatibility identity and predictable success/refusal effects.
**Depends on**: Nothing in this workstream (builds on the existing GabbaBoy DMG battery-save route and public snapshot API).
**Requirements**: PROFILE-01, SNAP-01, SNAP-02, SNAP-04, COMPAT-01
**Success Criteria** (what must be TRUE):
  1. A host can query snapshot availability for `gabbaboy-dmg-v1` / `gabbaboy-dmg-default`; only the selected 32 KiB type `$03`, 8 KiB battery RAM, no-RTC cartridge topology is accepted, and other loaded content reports unsupported.
  2. After every successful selected load, a host can query the exact opaque extent and capture into caller-owned storage without advancing guest execution; short capacity leaves the entire destination and machine unchanged.
  3. A matching snapshot restores through the public API only when its LibFuturo build, pinned GabbaBoy source/build, profile/configuration, native state format, content identity, and exact bounds match the declared compatibility identity.
  4. Malformed, truncated, over-limit, wrong-build, wrong-profile, wrong-configuration, and wrong-content snapshots are refused before output publication or mutation of native state, adapter continuation, guest media, or generation; unsupported operations return `LF_UNSUPPORTED` without mutation.
  5. The canonical regression route shows snapshot support remains optional/default-off and preserves existing GabbaBoy DMG battery saves, CGB behavior, other qualified core/profile routes, and unsupported declarations.
**Plans**: 3/3 plans complete
**Wave 1**
- [x] 09-01-PLAN.md

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 09-02-PLAN.md

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 09-03-PLAN.md

### Phase 10: Fresh-Process Restore and Independent Save Revisions

**Goal**: A source-built host consumer can resume the selected snapshot after orderly process restart while retaining a newer host-owned game save independently of rewound guest RAM.
**Depends on**: Phase 9
**Requirements**: SNAP-03, SAVE-01, SAVE-02, CONS-01
**Success Criteria** (what must be TRUE):
  1. A source consumer captures a machine checkpoint with cartridge media R2, then selects and records the newer host-managed save revision R3 before the producing process exits orderly.
  2. A fresh process using the same qualified build, profile/configuration, and exact generated content imports R3, restores the R2 snapshot through the public API, and continues to an independently specified literal checkpoint.
  3. After restore, the consumer observes R2 inside the emulated cartridge while the host-selected R3 record and its acknowledgment remain intact; snapshot restore neither writes nor acknowledges a host-managed save revision.
  4. R3 remains selected until an explicit successful commit of restored R2 bytes; the consumer reopens and verifies that R2 commit before acknowledging it.
  5. The source-built public consumer proves the complete snapshot/save journey, refusal controls, and continuation against independent literal expectations, with failures reported as failures rather than missing or skipped success evidence.
**Plans**: 3/3 plans complete

**Wave 1**
- [x] [10-01: Fresh-process R2/R3 journey](milestones/v1.3-phases/10-fresh-process-restore-and-independent-save-revisions/10-01-PLAN.md)

**Wave 2** *(blocked on Wave 1 completion)*
- [x] [10-02: Oracle controls and fail-closed source gate](milestones/v1.3-phases/10-fresh-process-restore-and-independent-save-revisions/10-02-PLAN.md)

**Wave 3** *(blocked on Wave 2 completion)*
- [x] [10-03: Review and exact-source qualification](milestones/v1.3-phases/10-fresh-process-restore-and-independent-save-revisions/10-03-PLAN.md)

### Phase 11: Relocated Installed Snapshot Qualification

**Goal**: An SDK adopter can reproduce the complete selected snapshot/save journey from relocated public artifacts and understand exactly what the result qualifies.
**Depends on**: Phase 10
**Requirements**: CONS-02, DOC-01, ADOPT-01
**Success Criteria** (what must be TRUE):
  1. A separate relocated installed public consumer independently passes the same fresh-process R2/R3 journey, refusal controls, and literal continuation checks while denied access to the checkout, build tree, and staging directory.
  2. The installed proof identifies the exact package, source, generated fixture, and consumer results so an integrator can distinguish this qualified artifact from another build or incomplete evidence.
  3. Public guidance states caller ownership, exact snapshot compatibility identity, orderly fresh-process limits, and the separation between machine snapshots and durable game-save revisions; it makes no stable portable-format or crash/power-loss durability claim.
  4. The support record names only the exact qualified GabbaBoy DMG MBC1 SDK route and executed target; it makes no Playstead cutover, mGBA save/state interoperability, or broad Game Boy compatibility claim.
**Plans**: 2/2 plans complete
- [x] 11-01-PLAN.md
- [x] 11-02-PLAN.md

## Progress

**Execution Order:** Phase 9 → Phase 10 → Phase 11. All three phases are complete for the qualified local Darwin/arm64 SDK route. The exact installed result is documented in the archived Phase 11 qualification record.

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 9. Qualified DMG MBC1 Snapshot Contract | 3/3 | Complete    | 2026-11-16 |
| 10. Fresh-Process Restore and Independent Save Revisions | 3/3 | Complete | 2026-11-17 |
| 11. Relocated Installed Snapshot Qualification | 2/2 | Complete    | 2026-11-17 |

</details>

## Coverage

All 12 approved v1.3 requirements were assigned exactly once and are complete in the [archived requirements](milestones/v1.3-REQUIREMENTS.md); Phase 9 owns five, Phase 10 owns four, and Phase 11 owns three. The [v1.3 audit](milestones/v1.3-MILESTONE-AUDIT.md) found no orphaned requirements or in-scope gaps. v1.4 is now active; its current goal and Phase 12 are described at the top of this roadmap.

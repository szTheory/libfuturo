# Requirements — Playstead Runtime Integration Architecture Decision

**Status:** Approved for v1.4 decision work  
**Workstream:** `playstead-integration`  
**Milestone:** v1.4  
**Scope source:** Maintainer-authorized recommendation after the completed v1.3 SDK qualification. The milestone evaluates runtime/process and state identity; it does not implement a Playstead cutover.

## v1 Requirements

### Architecture decision

- [x] **ARCH-01**: The architecture decision record (ADR) compares retaining mGBA as the sole runtime, adding LibFuturo as a distinct runtime for selected new sessions, and replacing/migrating existing sessions. It separates documented facts, inference, unknowns, user impact, maintenance cost, compatibility risk, and required evidence.
- [x] **ARCH-02**: The ADR recommends one bounded path or explicitly defers adoption, and records why the other paths were not selected. It identifies any condition that could change the recommendation.

### Runtime and persistence identity

- [x] **IDENTITY-01**: The ADR preserves existing mGBA save and snapshot records under their current mGBA runtime identity; it makes no claim that mGBA state or battery-save bytes are compatible with GabbaBoy or LibFuturo.
- [x] **IDENTITY-02**: If a LibFuturo path is recommended, the ADR assigns it a distinct runtime identity bound to the exact core/build, profile/configuration, content identity, and snapshot format; its battery saves and whole-machine snapshots use separate namespaces from mGBA records.
- [x] **IDENTITY-03**: The ADR states that runtime selection is explicit and cannot silently redirect an existing session or let two runtimes write the same durable revision.

### Process and trust boundary

- [x] **TRUST-01**: The ADR distinguishes LibFuturo's trusted in-process native-core model from a supervised worker process. It does not describe in-process linking, API opacity, or test-path denial as crash isolation or sandboxing; a worker recommendation includes the OS policy, IPC, lifecycle, and failure evidence it would require.

### Migration and implementation handoff

- [x] **MIGRATION-01**: v1.4 selects no automatic mGBA-to-LibFuturo state or save conversion. Any future conversion proposal must name source/target identities, retain the original record until the converted record is reopened and verified, and define fail-closed refusal and rollback behavior.
- [x] **HANDOFF-01**: The ADR lists the evidence and authority required before an implementation milestone, including an explicitly authorized read-only review of the current Playstead source/data model, exact mGBA build and state identity, named first user workflow, and a bounded installed-consumer acceptance route.
- [x] **SCOPE-01**: v1.4 changes only LibFuturo planning/evidence documents. It does not modify the Playstead repository, replace its runtime, migrate user records, or claim Playstead adoption.

## Future Requirements

- Implementing a Playstead LibFuturo runtime, package integration, runtime selector, or host adapter after the ADR and authorized source review.
- Any mGBA save/state conversion, cross-runtime portability, or migration tooling.
- Process-isolated core execution, sandbox policy, IPC protocol, crash recovery, or resource enforcement.
- Additional GabbaBoy profiles, cores, platforms, game-level compatibility, or user-data synchronization.

## Out of Scope

- Playstead repository writes, runtime cutover, data migration, or live operations.
- Reading a local Playstead sibling checkout during v1.4; any later source review requires explicit read-only authorization.
- Claims that same-size battery RAM, matching ROM content, or a console label proves save/state compatibility.
- A stable cross-core or cross-build snapshot format, crash/power-loss durability, hardware qualification, release, tag, or publication.

## Traceability

| Requirement | Phase | Status |
|-------------|-------|--------|
| ARCH-01 | Phase 12 | Complete |
| ARCH-02 | Phase 12 | Complete |
| IDENTITY-01 | Phase 12 | Complete |
| IDENTITY-02 | Phase 12 | Complete |
| IDENTITY-03 | Phase 12 | Complete |
| TRUST-01 | Phase 12 | Complete |
| MIGRATION-01 | Phase 12 | Complete |
| HANDOFF-01 | Phase 12 | Complete |
| SCOPE-01 | Phase 12 | Complete |

**Coverage:** All nine v1.4 requirements are assigned exactly once to Phase 12.

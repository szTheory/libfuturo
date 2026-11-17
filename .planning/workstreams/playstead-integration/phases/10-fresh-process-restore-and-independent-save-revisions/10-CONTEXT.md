# Phase 10: Fresh-Process Restore and Independent Save Revisions - Context

**Gathered:** 2026-11-17
**Status:** Ready for planning
**Source:** PRD Express Path (approved Phase 10 roadmap and requirements)

<domain>
## Phase Boundary

Prove through a source-built public consumer that the exact Phase 9 snapshot can be restored by a fresh process while preserving a newer host-owned save revision. Qualification remains for the selected generated GabbaBoy DMG MBC1 cartridge on local macOS arm64. Relocated installed-consumer qualification is Phase 11.

</domain>

<decisions>
## Implementation Decisions

### Process and revision journey
- Capture machine state while guest cartridge RAM is R2, then select and durably record host-managed save revision R3 before the producer exits orderly.
- A distinct fresh process using the same qualified build, profile/configuration, and exact generated content imports R3, restores the snapshot to R2 before its first positive advance, and reaches an independent literal checkpoint.
- After restore, emulated RAM is R2 while the host-selected R3 record and acknowledgment remain unchanged. Snapshot restore must not write or acknowledge a host-managed save revision.
- Keep R3 selected until an explicit successful R2 save commit is reopened and verified; acknowledge only that verified commit.

### Compatibility and evidence boundary
- Reuse the exact Phase 9 route: `gabbaboy-dmg-v1` / `gabbaboy-dmg-default`, generated 32 KiB DMG MBC1 type `$03`, 8 KiB battery RAM, no RTC or rumble, same pinned GabbaBoy source/build, and local macOS arm64.
- Preserve the public API/ABI and snapshot compatibility identity. Machine snapshots and durable host save records remain separate.
- Keep host ownership of save serialization, filesystem operations, selected revision, and acknowledgment. Use generated fixtures and independent literal expectations through the existing public consumer boundary.
- Keep the Phase 9 checksum limit visible: it detects corruption but does not authenticate provenance.
- Phase 10 proves the source consumer only. Phase 11 owns relocated installed-consumer proof and public adopter guidance.

### the agent's Discretion
- Choose the smallest process handoff protocol and generated R2/R3 byte pattern that make each revision independently observable.
- Reuse existing atomic save replacement and acknowledgment patterns; add only the failure controls needed to prove the R3-preservation boundary.
- Keep automated checks local and exact-source. Do not add commercial ROM/BIOS data, external dependencies, or human-only test steps.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Scope and requirements
- `.planning/workstreams/playstead-integration/ROADMAP.md` — approved Phase 10 goal, requirements, and success criteria.
- `.planning/workstreams/playstead-integration/REQUIREMENTS.md` — approved requirements and phase ownership.
- `.planning/WORKFLOW.md` — maintainer workflow, shared-worktree, evidence, and verification rules.

### Snapshot identity and Phase 9 boundary
- `.planning/workstreams/playstead-integration/phases/09-qualified-dmg-mbc1-snapshot-contract/09-CONTEXT.md` — locked route and snapshot decisions.
- `.planning/workstreams/playstead-integration/phases/09-qualified-dmg-mbc1-snapshot-contract/09-QUALIFICATION.md` — exact source/build/fixture identity and qualification limits.
- `.planning/workstreams/playstead-integration/phases/09-qualified-dmg-mbc1-snapshot-contract/09-VERIFICATION.md` — verified Phase 9 outcome and remaining boundaries.
- `src/gabbaboy_adapter.c` — snapshot identity and host-owned battery media callbacks.

### Consumer and save patterns
- `tests/installed-consumer/gabbaboy_session.c` — generated GabbaBoy fixtures and public-consumer controls.
- `tests/installed-consumer/muhtari_save.c` — host-owned save envelope, atomic replacement, and acknowledgment patterns.
- `tests/installed-consumer/relocate-gabbaboy.sh` — consumer staging conventions; Phase 10 remains source-consumer-only.
- `CMakeLists.txt` — canonical source test registration and result markers.

</canonical_refs>

<specifics>
## Specific Ideas

- Producer and restorer process IDs must differ; evidence should show process exit and fresh-process import/restore ordering.
- The independent checkpoint should establish restored R2 machine state, preserved R3 host record and acknowledgment, and deterministic continuation.
- A verified, explicit R2 commit may replace R3 afterward; reopening the record is the acknowledgment oracle.
- Do not represent the Phase 10 source result as installed-package or Playstead runtime qualification.

</specifics>

<deferred>
## Deferred Ideas

- Relocated installed consumer proof and adopter guidance — Phase 11.
- Playstead runtime cutover, mGBA save/state interoperability, broader cartridge/platform support, abrupt-exit recovery, portable snapshot migration, and Player frontend work — future requirements or out of scope.

</deferred>

---

*Phase: 10-fresh-process-restore-and-independent-save-revisions*
*Context gathered: 2026-11-17 via approved PRD Express Path*

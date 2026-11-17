# Phase 11: Relocated Installed Snapshot Qualification - Context

**Gathered:** 2026-11-17
**Status:** Ready for planning
**Source:** Accepted Playstead integration v1.3 roadmap and requirements; Phase 10 verified outcome

<domain>
## Phase Boundary

Qualify the exact Phase 10 fresh-process snapshot/save journey through a relocated installed LibFuturo consumer, denied access to the checkout, build tree, and staging directory, and publish guidance that states the evidence-backed support boundary. This is SDK qualification only; it does not establish Playstead runtime cutover.

</domain>

<decisions>
## Implementation Decisions

### Selected consumer route
- Preserve the selected `gabbaboy-dmg-v1` / `gabbaboy-dmg-default` tuple: generated 32 KiB DMG MBC1 type `$03`, 8 KiB battery RAM, no RTC or rumble, pinned GabbaBoy source/build, local macOS arm64.
- The relocated consumer must independently prove the complete Phase 10 fresh-process R2/R3 journey, refusal controls, and literal continuation checks while it cannot read the checkout, build tree, or staging directory.
- Keep the public API/ABI and snapshot compatibility identity unchanged. Machine snapshots remain distinct from host-managed durable save revisions.
- Bind reports to the exact package, source, generated fixture, and installed consumer results. Missing, skipped, failed, or mismatched evidence cannot count as qualification.

### Claims and boundaries
- Support guidance names only the exact qualified GabbaBoy DMG MBC1 route and executed local target, including caller ownership and orderly fresh-process limits.
- Do not claim Playstead cutover, mGBA save/state interoperability, broad Game Boy compatibility, stable cross-build snapshot portability, or crash/power-loss durability.
- Keep Playstead's current mGBA runtime identity and process boundary; no Playstead repository changes are authorized by this milestone.
- Do not run hosted qualification, publish a release/tag, or perform hardware/other-platform runs; those are excluded from this milestone.

### the agent's Discretion
- Choose the smallest extension to the established relocation and report-validation scripts that proves the existing Phase 10 journey from installed artifacts without duplicating production behavior.
- Keep generated fixtures, independent literal expectations, deterministic cleanup, and bounded local checks; introduce no dependency unless the planner finds a concrete necessity within scope.

</decisions>

<specifics>
## Specific Ideas

- The installed producer and restorer must be distinct processes; evidence should show the orderly handoff, R3 preservation, R2 restore, explicit successful replacement, and literal continuation.
- A passing source-only result is not installed-consumer qualification. Use relocated package artifacts as the sole installed consumer dependency.

</specifics>

<canonical_refs>
## Canonical References

### Accepted scope and requirements
- `.planning/workstreams/playstead-integration/ROADMAP.md` — Phase 11 goal, requirements, and success criteria.
- `.planning/workstreams/playstead-integration/REQUIREMENTS.md` — approved requirements and phase ownership.
- `.planning/WORKFLOW.md` — shared-worktree, evidence, and verification rules.

### Snapshot and save contract
- `.planning/workstreams/playstead-integration/phases/09-qualified-dmg-mbc1-snapshot-contract/09-CONTEXT.md` — locked identity and refusal behavior.
- `.planning/workstreams/playstead-integration/phases/09-qualified-dmg-mbc1-snapshot-contract/09-QUALIFICATION.md` — exact Phase 9 route identity and limits.
- `.planning/workstreams/playstead-integration/phases/10-fresh-process-restore-and-independent-save-revisions/10-CONTEXT.md` — R2/R3 journey decisions.
- `.planning/workstreams/playstead-integration/phases/10-fresh-process-restore-and-independent-save-revisions/10-VERIFICATION.md` — verified source-consumer result and Phase 11 boundary.
- `.planning/workstreams/playstead-integration/phases/10-fresh-process-restore-and-independent-save-revisions/10-QUALIFICATION.md` — exact Phase 10 source evidence.

### Consumer implementation and installed package patterns
- `tests/installed-consumer/gabbaboy_session.c` — public snapshot/save consumer and independent oracles.
- `tests/installed-consumer/relocate-gabbaboy.sh` — package staging, relocation, and checkout/build denial.
- `scripts/check-gabbaboy-snapshot.sh` — current exact-source source-consumer qualification gate.
- `docs/gabbaboy-profile.md` and `docs/support/gabbaboy-dmg-mbc5-battery.md` — current profile/support contracts to reconcile with the installed result.

</canonical_refs>

<deferred>
## Deferred Ideas

Playstead runtime cutover, mGBA state/save interchange, additional cartridge routes, portable snapshot migration, crash recovery, and broad platform qualification remain future work or out of scope.

</deferred>

---

*Phase: 11-relocated-installed-snapshot-qualification*
*Context gathered: 2026-11-17 from the approved milestone scope and verified Phase 10 outcome*

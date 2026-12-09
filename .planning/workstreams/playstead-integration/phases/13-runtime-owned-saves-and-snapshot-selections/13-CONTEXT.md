# Phase 13: Runtime-Owned Saves and Snapshot Selections - Context

**Gathered:** 2026-11-18
**Status:** Ready for planning
**Source:** PRD Express Path (.planning/workstreams/playstead-integration/REQUIREMENTS.md)

<domain>
## Phase Boundary

Make durable battery-save ownership and machine-snapshot history/selection runtime-specific for the same game content. Keep existing mGBA sessions, records, bytes, revision IDs, selections, and acknowledgments intact. Implement the generic owner dimension without claiming Playstead already consumes LibFuturo; use synthetic owner fixtures to prove separation. Exact LibFuturo core/build, installed-package, profile/configuration, content, and format binding belongs to Phase 14, when the host actually consumes the package. Keep battery-backed game saves and whole-machine snapshots as separate durable records. Refuse an incompatible operation before it changes a selected durable record or acknowledgment.

This phase covers record ownership and selection. Exact LibFuturo artifact binding, explicit session creation, and the installed end-to-end continuation journey belong to Phase 14. The maintainer authorized Phase 13 Playstead source writes and isolated local/server fixture tests and migration-recovery runs. Live-database access, app stand-up, deployment, release, hardware, and Phase 14 operational runs are not included.

</domain>

<decisions>
## Implementation Decisions

### Legacy mGBA ownership
- Existing sessions must continue to resolve to their current mGBA runtime and records unless a user explicitly creates a new LibFuturo session.
- Preserve the existing mGBA save and state bytes, revision IDs, selections, history, and acknowledgments. Do not convert, alias, or migrate those records.

### Runtime-owned identity
- Battery-save line identity must distinguish runtime owners for identical content while retaining the existing mGBA line and its revisions and acknowledgments.
- Machine-state history and manual head/slot selection must distinguish runtime owners while retaining existing mGBA revisions and selections.
- Phase 13 owner-partition fixtures use a synthetic runtime-owner key and make no LibFuturo adoption claim. Phase 14 binds real LibFuturo records to the exact core/build, package consumed by Playstead, profile/effective configuration, content digest, and relevant save or snapshot format identity. Do not infer compatibility from a console label, byte extent, revision provenance alone, or the `slot`/`save_kind` values.

### Independent persistence lanes
- Battery-backed game saves and whole-machine snapshots remain separate records with independent capture, persistence, selection, and recovery behavior.
- Restoring a machine snapshot must not silently replace or discard a newer selected battery-save revision.

### Refusal before mutation
- Refuse wrong-runtime, wrong-content, and unsupported-profile save/state operations before changing selected durable records, bytes, or acknowledgments.
- Verification must include negative controls for those refusal paths and prove existing mGBA records remain unchanged.

### Fixed qualification boundary
- Keep this phase within `gabbaboy-dmg-v1` / `gabbaboy-dmg-default`: DMG MBC1 type `$03`, 32 KiB ROM, 8 KiB battery RAM, no RTC or rumble, local macOS arm64.
- Keep the accepted trusted in-process LibFuturo model. Do not introduce a worker or sandbox, additional profiles/systems/platforms, migration, or broader compatibility claims.
- Phase 13 may change persistence ownership keys, but must not create a product LibFuturo record from a synthetic package digest. Exact package identity and product record creation are Phase 14 acceptance.
- Use generated or licensed test content. Do not require private commercial ROM/BIOS material.

### the agent's Discretion
- Select schema/API shapes and migration mechanics that add runtime ownership without rewriting existing mGBA records.
- Choose the smallest suitable local and server-side ownership keys and compatibility checks, provided both local selection and synchronized selection remain runtime-scoped.
- Choose focused tests and bounded database/test-fixture setup needed to demonstrate preservation, independent selection, refusal-before-mutation, and save-versus-snapshot separation.
- Use the current Phase 13 sibling-write and isolated-fixture authorization; do not extend it to live databases, app stand-up, deployment/release, hardware, or Phase 14 operational runs.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Phase scope and accepted constraints
- `.planning/workstreams/playstead-integration/REQUIREMENTS.md` — authoritative v1.5 requirements and selected qualification limits.
- `.planning/workstreams/playstead-integration/MILESTONE-CONTEXT.md` — milestone intent, architecture constraints, and sibling-repository authorization boundary.
- `.planning/workstreams/playstead-integration/ROADMAP.md` — Phase 13 goal, dependencies, and observable success criteria.

### Current Playstead source and data model
- `.planning/workstreams/playstead-integration/research/v1.5-playstead-source-review/SOURCE-REVIEW.md` — authorized read-only checkout identity, runtime paths, persistence keys, findings, and source pointers. Its findings apply to the documented dirty working-tree snapshot, not a released revision.

### LibFuturo runtime and persistence principles
- `docs/bootstrap/architecture.md` — ownership, snapshots, game saves, compatibility identity, and host/core responsibility boundaries.

</canonical_refs>

<specifics>
## Specific Ideas

- The source review found that the current battery line key omits runtime identity and that local manual state selection and server state-head selection are not partitioned by runtime. Address both ownership and selection; revision metadata alone is insufficient.
- The selected LibFuturo architecture links a trusted core into the host process. Keep this phase aligned with that accepted model.

</specifics>

<deferred>
## Deferred Ideas

- Exact LibFuturo package binding, explicit selection for new sessions, and the relocated installed consumer journey are Phase 14 work.
- mGBA conversion, aliasing, or migration; worker/sandbox isolation; other profiles, systems, platforms, hardware; power-loss guarantees; and broad compatibility claims are out of scope.

</deferred>

---

*Phase: 13-runtime-owned-saves-and-snapshot-selections*
*Context gathered: 2026-11-18 via PRD Express Path*

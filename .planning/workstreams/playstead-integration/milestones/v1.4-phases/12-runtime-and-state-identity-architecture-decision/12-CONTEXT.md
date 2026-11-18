# Phase 12: Runtime and State-Identity Architecture Decision - Context

**Gathered:** 2026-11-17<br>
**Status:** Ready for planning<br>
**Source:** PRD Express Path (`.planning/workstreams/playstead-integration/REQUIREMENTS.md`) and the maintainer's authorization of the documented recommendation.

<domain>
## Phase Boundary

Produce a reviewed, evidence-backed architecture decision record in LibFuturo's planning documents. It must decide whether and under what conditions Playstead could add LibFuturo while preserving existing mGBA records and making the process/trust boundary explicit. This phase does not inspect or modify a Playstead checkout, implement integration, migrate records, or claim Playstead adoption.

</domain>

<decisions>
## Implementation Decisions

### Existing runtime and records
- Keep existing mGBA sessions, battery saves, and snapshots attached to their existing mGBA runtime identity.
- Make no claim that mGBA save or state bytes are compatible with GabbaBoy or LibFuturo. Matching console labels or byte sizes are not compatibility evidence.
- Do not silently redirect an existing session or allow two runtimes to write the same durable revision.

### Recommended future adoption path
- Recommend retaining mGBA for existing sessions and, if adoption proceeds after a separate implementation decision, adding LibFuturo as an explicit runtime for selected new sessions.
- Bind every LibFuturo record to a distinct runtime identity that names the core and exact build, profile/configuration, content identity, and snapshot format.
- Keep battery saves and whole-machine snapshots in runtime-specific namespaces. A restore or save operation must fail closed on identity mismatch and leave the selected durable record unchanged.
- Treat the additive route as a recommendation for later consideration, not as a Playstead product commitment or implementation authorization.

### Process and trust boundary
- Describe LibFuturo's current linked native cores as trusted in-process code. In-process linking, opaque state, and test-path denial do not provide sandboxing or crash isolation.
- Do not select a worker process by default without a demonstrated containment requirement. If the ADR recommends a worker, require an explicit OS isolation policy, versioned IPC contract, lifecycle and resource-limit policy, host-owned persistence rules, failure semantics, and evidence from injected crash/denial cases.

### Migration policy
- Select no automatic mGBA-to-LibFuturo conversion, save alias, or state migration in v1.4.
- A later converter proposal must identify exact source and target runtime/core/build/profile/content/state identities, preserve the original record, reject unsupported or mismatched inputs without mutation, reopen and verify the converted record, and demonstrate rollback before adoption.

### Later implementation handoff
- Require a separately authorized read-only review of the current Playstead source and record model before implementation planning. Record the exact mGBA core/build and state identity as unknown until verified from that review.
- Nominate the first later acceptance journey as: explicitly create a new supported session under the LibFuturo runtime, write its battery save and machine snapshot to separate LibFuturo namespaces, close it, reopen it, and verify both records remain bound to the same exact runtime/content identity. Treat this as a proposed bounded journey; exact Playstead entry points and package identities must be confirmed during the authorized source review.
- Require a relocated installed-consumer route for the selected exact package and content, plus explicit failure controls for wrong runtime/content identity and proof that refusal preserves existing records.

### Scope
- Keep v1.4 limited to LibFuturo planning and evidence documents. No Playstead-repository read/write, runtime cutover, data migration, live operation, software release, or adoption claim is authorized here.
- Record unsupported Playstead-specific facts as unknown. Do not infer its current process model, save layout, snapshot format, mGBA version, or user workflow.

### the agent's Discretion
- Choose ADR structure, diagrams/tables, and concise wording that make verified facts, inferences, unknowns, user impact, maintenance cost, compatibility risk, and required evidence easy to distinguish.
- Cite primary sources already captured in the canonical research documents; add no dependencies or implementation artifacts.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Accepted scope and current state
- `.planning/workstreams/playstead-integration/ROADMAP.md` — v1.4 goal, recommendation, boundaries, and Phase 12 success criteria.
- `.planning/workstreams/playstead-integration/REQUIREMENTS.md` — the nine approved v1.4 requirements and explicit prohibitions.
- `.planning/workstreams/playstead-integration/STATE.md` — current workstream position and preserved v1.3 qualification identity.

### v1.4 research
- `.planning/workstreams/playstead-integration/research/v1.4-runtime-boundary/SUMMARY.md` — decision recommendation, evidence limits, and source links.
- `.planning/workstreams/playstead-integration/research/v1.4-runtime-boundary/STACK.md` — dependency and consumer-boundary findings.
- `.planning/workstreams/playstead-integration/research/v1.4-runtime-boundary/FEATURES.md` — recommended behavior and deferred capabilities.
- `.planning/workstreams/playstead-integration/research/v1.4-runtime-boundary/ARCHITECTURE.md` — runtime identity, persistence ownership, and process-boundary options.
- `.planning/workstreams/playstead-integration/research/v1.4-runtime-boundary/PITFALLS.md` — cross-runtime reuse, aliasing, silent switching, and isolation risks.

### Project architecture and prior qualification
- `docs/bootstrap/decisions.md` — accepted persistence, trust-boundary, and compatibility decision principles.
- `docs/bootstrap/architecture.md` — selected trusted in-process core model and deferred crash isolation.
- `.planning/workstreams/playstead-integration/milestones/v1.3-MILESTONE-AUDIT.md` — completed SDK qualification scope and non-claims.
- `.planning/workstreams/playstead-integration/milestones/v1.3-REQUIREMENTS.md` — archived v1.3 requirements and future-scope boundary.
- `.planning/workstreams/playstead-integration/milestones/v1.3-phases/11-relocated-installed-snapshot-qualification/11-REVIEW.md` — prior review-record structure to adapt for an independent claim/evidence review.
- `.planning/workstreams/playstead-integration/milestones/v1.3-phases/11-relocated-installed-snapshot-qualification/11-QUALIFICATION.md` — exact installed artifact and qualified route evidence.

</canonical_refs>

<specifics>
## Specific Ideas

- Keep runtime selection explicit and visible at new-session creation.
- Use a runtime identity, not a console label, as the namespace owner for durable saves and snapshots.
- The first later workflow is proposed for a new session and must not touch existing mGBA records.
- Write the decision record to `.planning/workstreams/playstead-integration/phases/12-runtime-and-state-identity-architecture-decision/12-ADR.md` so it remains in the v1.4 archive and can inform any separately authorized follow-up milestone.
- Record an independent claim-and-evidence review in `.planning/workstreams/playstead-integration/phases/12-runtime-and-state-identity-architecture-decision/12-REVIEW.md`; keep that review distinct from GSD phase verification.

</specifics>

<deferred>
## Deferred Ideas

- Playstead runtime integration implementation, runtime selector, cutover, and current-source/data-model inspection pending separate authorization.
- mGBA state or save conversion, cross-runtime portability, and migration tooling.
- Worker-process isolation, sandbox policy, IPC protocol, crash recovery, and resource enforcement unless a demonstrated need justifies a separately planned phase.
- Additional LibFuturo profiles, cores, platforms, or compatibility claims beyond the exact v1.3 qualification.

</deferred>

---

*Phase: 12-runtime-and-state-identity-architecture-decision*
*Context gathered: 2026-11-17 via PRD Express Path*

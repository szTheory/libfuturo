# Phase 1: Executable Synthetic Session - Context

**Gathered:** 2026-10-31
**Status:** Ready for planning

<domain>
## Phase Boundary

Deliver a small C host that compiles against the public SDK and runs a prescribed synthetic session through the same public boundary intended for real cores. The session demonstrates identity, capabilities and limits; owned lifecycle and cleanup; logical input and declared guest-time progress; interpretable bounded software audio/video; and prescribed in-memory persistent-media results.

Phase 1 also starts the bounded build/load probe for a publicly pinned nesturbator library and maps its timing, input, output and save seams. It does not complete the real-core session, durable save recovery, installed/relocated consumer journey, browser support, or a player UI. Those remain assigned to later phases or deferred by the approved roadmap.

</domain>

<decisions>
## Implementation Decisions

### Native profile and CI
- **D-01:** macOS arm64 is the first required native qualification profile. Do not imply support for Linux or other rows until they are separately selected and exercised.
- **D-02:** Provide one canonical local verification command and have project CI invoke that command for the selected profile. The CI provider and exact runner/toolchain pin are planning decisions; estimate any hosted-runner cost from the actual provider and account before wiring it.
- **D-03:** The maintainer is willing to use GH CLI to create and upload the public `szTheory/libfuturo` repository when Phase 1 code and CI configuration are concrete and ready for review. Do not create or upload the remote during this discussion.

### Public core-host contract
- **D-04:** Keep the public surface C-compatible and experimental, with opaque owned instances and serialized calls per instance. Do not promise a stable binary plugin ABI, isolation, or universal compatibility from the first SDK.
- **D-05:** Preserve each profile's declared guest-time unit and input sampling point. Report actual progress, stop reason, and permitted atomic-quantum overshoot; a guest-work bound is not a wall-time guarantee. The synthetic profile may use a simple named test unit, while the first real profile remains frame-oriented. Do not impose universal frame or cycle precision.
- **D-06:** Describe audio/video with explicit per-profile format and extent/layout metadata, using bounded host-owned buffers. Support the formats needed by the selected profile rather than promising a universal format set across all cores. Exact first-profile formats, capacities, and record layouts belong in planning and adapter research.
- **D-07:** Reject invalid or undersized output buffers before guest work begins and preserve guest progress/state. If an operation can otherwise stop partway through, report exact actual progress and its stop reason.

### Synthetic session and verification
- **D-08:** Use one small deterministic input sequence and independently stated expected progress, stop reason, audio/video, and persistent-media results. Expected values must not be derived from the same routine that produces the result.
- **D-09:** Exercise cleanup after a controlled partial-initialization failure and representative invalid and buffer-boundary requests through the public boundary. Include one deliberately wrong expected value to demonstrate that a consequential assertion detects the fault; do not build a general fault-injection framework without a demonstrated need.
- **D-10:** Phase 1's synthetic persistent-media result is an in-memory guest result, not proof of host durability. Fresh-process save recovery and failed durable writes remain Phase 3 work. The full installed and relocated consumer journey remains Phase 4 work.
- **D-11:** Keep the example and verification path free of unnecessary runtime and test-framework dependencies. Prefer small project-owned helpers when they are simpler; retain provenance, license, and maintenance ownership for copied code. Do not add a UI/device library to the core boundary.
- **D-12:** The C example uses public SDK declarations. Keep the full installed/relocated package test at its Phase 4 acceptance boundary; do not let packaging work displace the Phase 1 synthetic session and real-core probe.

### the agent's Discretion
- Choose the exact deterministic input sequence, output values, test unit, representative invalid request, small helper implementation, and first-profile byte formats during research/planning. Keep them explicit, bounded, reproducible, and independently checked.
- Select the build/test tooling and pinned toolchain during planning. Add a dependency only for a concrete correctness, security, portability, or maintenance benefit that outweighs its ongoing cost.
- The bounded nesturbator probe must use a declared public pin/package and only the required library target. Record an unavailable public pin or API blocker immediately; synthetic success does not satisfy the real-core gate. Do not change another repository or invoke its stopped CI/campaign work.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Accepted scope and profile
- `.planning/PROJECT.md` — accepted project direction, deployment boundary, and maintainer constraints.
- `.planning/REQUIREMENTS.md` — approved v1 requirements and phase mapping, especially SDK-01, CORE-01/02/04/05/06/07, and CONF-01.
- `.planning/ROADMAP.md` — Phase 1 goal and acceptance, the early nesturbator probe, later-phase boundaries, and evidence limits.
- `.planning/WORKFLOW.md` — due diligence, decision capture, agent-owned verification, and evidence-led CI practices.

### Contract and verification guidance
- `docs/bootstrap/architecture.md` — candidate semantics for ownership, time/input, software output, errors, and profile limits.
- `docs/bootstrap/decisions.md` — accepted choices, recommended defaults, alternatives, and evidence needs; do not treat recommendations as additional user decisions.
- `docs/bootstrap/verification.md` — generated fixtures, independent oracles, boundary checks, and calibration of consequential assertions.
- `.planning/research/FEATURES.md` — synthetic, real-core, save, installed-consumer, and CI proof sequence.
- `.planning/research/PITFALLS.md` — synthetic-only completion, false precision, buffer/lifetime, dependency, and vacuous-test risks.

### Real-core mapping and sequencing
- `docs/research/upstream-2026-10-31/09-nesturbator-integration.md` — retained source/API review of frame timing, input sampling, caller-owned A/V, buffer validation, save spans, packaging, and limits; source review is not runtime verification.
- `docs/research/upstream-2026-10-31/11-owned-core-sequence.md` — synthetic-first sequence, early thin adapter probe, generated fixtures, scope boundaries, and preserved upstream safety stops.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- There is no libfuturo implementation, build configuration, CI workflow, or codebase map yet. The reusable assets are accepted planning requirements and retained read-only core research.

### Established Patterns
- No implementation patterns exist yet. The project direction is a small public C boundary, one canonical machine per core, thin in-process adapters, host-owned output/storage, and explicit per-profile capabilities.

### Integration Points
- New work connects the public C SDK to the synthetic core and headless C host. The same host contract is intended to accept a thin libfuturo-owned nesturbator adapter after the bounded public-pin build/load probe.

</code_context>

<specifics>
## Specific Ideas

- The maintainer prefers “another copy and paste” over another dependency when a small helper is genuinely simpler, with provenance, license, and maintenance ownership recorded. This is a preference, not an absolute ban on useful dependencies.
- Use GH CLI for the public `szTheory/libfuturo` repository when the implementation and CI files are ready; the current discussion does not upload anything.

</specifics>

<deferred>
## Deferred Ideas

- Phase 2 completes the real-core session and defined failures.
- Phase 3 proves durable game progress across fresh processes and failed host writes.
- Phase 4 completes the installed, relocated consumer journey and full conformance/automation aggregation.
- Browser play, player UI, plugin loading, isolation, additional support rows, and public qualification claims remain separately scoped or evidence-gated.

</deferred>

---

*Phase: 1-Executable Synthetic Session*
*Context gathered: 2026-10-31*

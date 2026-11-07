# Phase 14: Battery-Backed Fresh-Process Restore and Save Recovery - Context

**Gathered:** 2026-11-07
**Status:** Ready for planning

<domain>
## Phase Boundary

Qualify one orderly, same-build fresh-process restore workflow for the exact battery-backed Nesturbator MMC1 route already approved in v1.7. Process A checkpoints machine state while the battery media is R2, later selects and commits host save R3, closes the checkpoint successfully, and exits orderly. A fresh Process B imports R3 before positive guest work, restores the checkpoint to R2, and leaves the host-selected save and acknowledgment at R3 until the host explicitly commits and verifies the restored R2 bytes.

Both source and relocated installed LibFuturo consumers must prove the workflow on local macOS arm64 with the exact approved core, profile, configuration, fixture, and build identity. The accepted requirements and active workstream roadmap own the detailed acceptance criteria. This phase does not add crash, abrupt-exit, power-loss, `fsync`, post-rename uncertain-readback, cross-build/core/platform portability, a stable ABI or snapshot format, another dependency, or the separate v1.3 gameplay gate.

</domain>

<decisions>
## Implementation Decisions

The following are carried forward from the approved v1.7 requirements and roadmap; discussion found no remaining maintainer-facing choice to resolve.

### Snapshot identity and refusal
- **D-01:** Bind cross-process acceptance to the envelope version, exact LibFuturo and Nesturbator builds, native state format, profile, effective configuration/options, and exact loaded-content identity. The successful-load epoch remains per-instance state and is not cross-process identity. Reject malformed, truncated, corrupt, or mismatched checkpoints before receiver mutation.
- **D-02:** Preserve independent Process B continuation, the complete active battery span, B's own generation value, and the exact selected host-save bytes and acknowledgment after every refused restore. Use the pinned core's validate-before-apply behavior only for the exact approved route; do not claim authentication or broader core compatibility.

### Battery media and host save custody
- **D-03:** Keep the approved A/B sequence: capture S2 with R2 in A; commit distinct selected save R3; close the checkpoint and exit A orderly; load matching content and import R3 in B before positive guest work; restore S2 to R2. Do not compare A's and B's generation counters or treat a guest counter as a durable save revision.
- **D-04:** Preserve the host file and acknowledgment at R3 through restore and a controlled pre-rename staging-write failure. Advance the acknowledgment only after an explicit successful commit of R2 has been reopened and verified for identity, extent, and payload. Revision IDs, save history, post-rename recovery, and crash recovery are not part of this phase.

### Qualification and contract
- **D-05:** Require both source and relocated installed public consumers for the exact Nesturbator `v0.1.12` / source commit `2338608ab184f040620a30d17756f5e06a42d4e3`, `nesturbator-ntsc-v1`, `nesturbator-default`, generated battery-backed MMC1 fixture, and local macOS arm64 artifacts. Qualification must fail closed on missing, mismatched, failed, skipped, or wrong-oracle evidence.
- **D-06:** Align the public header, shared contract, and Nesturbator profile with the selected workflow and its limits. Keep the existing API surface and dependency tree unless implementation evidence demonstrates a concrete need to change either.

### the agent's Discretion
- Choose fixture values and instruction details, private test controls, process-mode names, report fields, and how to extend the existing supervisor and source/installed consumers while retaining every accepted observable boundary.
- Follow the approved recommendations through planning, implementation, agent-run verification, review, and v1.7 closeout without asking for routine per-step approvals. Keep the existing scope, external-operation, hardware, release, and publication limits in force.
- Prefer existing understandable helpers and a small dependency surface. Add a dependency only if concrete implementation evidence shows that copying or owning a small helper is the less safe or more costly choice.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Approved scope and project rules
- `.planning/workstreams/machine-state/REQUIREMENTS.md` — SNAP-14–17, SAVE-09–10, QUAL-03, and DOC-03 acceptance requirements and explicit exclusions.
- `.planning/workstreams/machine-state/ROADMAP.md` — Phase 14 goal, success criteria, exact qualification boundary, and milestone position.
- `.planning/workstreams/machine-state/STATE.md` — accepted v1.7 decisions, current authorization, and preserved external stops.
- `.planning/PROJECT.md` — project architecture, ownership, trust model, and dependency policy.
- `.planning/WORKFLOW.md` — bounded research, recommendation feedback, automated verification, review, and CI efficiency defaults.
- `.planning/PRODUCT-ROADMAP.md` — cross-workstream priority order and the separate v1.3 gate.
- `.planning/notes/machine-state-knowledge.md` — machine-state facts, prior decisions, and boundaries.
- `.planning/workstreams/machine-state/milestones/v1.7-RESEARCH.md` — source-backed rationale, saved alternatives, failure limits, and decisive evidence for the approved milestone.

### Prior snapshot and save decisions
- `.planning/workstreams/machine-state/milestones/v1.5-phases/12-battery-backed-snapshot-and-save-recovery/12-CONTEXT.md` — exact battery-media behavior, profile-specific generation rule, host save transaction, and prior refusal evidence.
- `.planning/workstreams/machine-state/milestones/v1.6-phases/13-battery-free-fresh-process-snapshot-restore/13-CONTEXT.md` — cross-process identity, envelope, refusal ordering, and source/installed A/B consumer pattern.
- `.planning/workstreams/machine-state/milestones/v1.6-phases/13.1-close-v1-6-audit-gaps-fresh-process-snapshot-contract-and-ca/13.1-CONTEXT.md` — snapshot capability checks and prior public contract limits.

### Public contract and implementation seams
- `include/libfuturo/libfuturo.h` — public snapshot and media ownership, per-instance generation, fresh-process exception, and restore postconditions.
- `docs/contract.md` — host media import, durable acknowledgment, save commit, and snapshot obligations.
- `docs/nesturbator-profile.md` — exact profile behavior and qualified route limits.
- `docs/nesturbator-save-fixture.md` — generated MMC1 battery fixture identity and expected behavior.
- `src/nesturbator_adapter.c` — snapshot envelope and identity checks, battery-route eligibility, and restore bookkeeping.
- `src/libfuturo_internal.h` and `src/synthetic.c` — internal dispatch and capability patterns.
- `CMakeLists.txt` — canonical build, test registration, and build identity inputs.

### Consumer, process, and evidence patterns
- `tests/nesturbator_session.c` — source consumer, generated fixture, literal oracle, snapshot refusal, and save commit patterns.
- `tests/installed-consumer/nesturbator_session.c` — installed public consumer patterns.
- `tests/nesturbator_fresh_process_supervisor.sh` — ordered A/B process lifecycle and refusal evidence.
- `tests/installed-consumer/relocate-consumer.sh` and `tests/installed-consumer/CMakeLists.txt` — relocated package boundary and installed artifact identity.
- `cmake/ExpectNesturbatorFreshProcessSnapshot.cmake` — source fresh-process execution and identity-bound reporting.
- `cmake/ExpectNesturbatorSaveRestart.cmake` — generated battery fixture and controlled pre-rename save recovery pattern.
- `cmake/ValidateRequiredResults.cmake` and `scripts/check.sh` — fail-closed evidence aggregation and canonical local check command.

### Pinned primary source
- [Nesturbator state API at the approved source commit](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h) — native snapshot ownership and rejection contract.
- [Nesturbator state loader at the approved source commit](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/state.c) — exact pinned validation-before-apply behavior and battery-media restore.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `lf_get_snapshot_size`, `lf_capture_snapshot`, `lf_restore_snapshot`, `lf_copy_media`, and `lf_import_media` already provide the public consumer operations needed for the accepted workflow.
- `src/nesturbator_adapter.c` already has an identity-bound envelope, same-instance snapshot path, per-instance load epoch, and explicit battery snapshot-route eligibility seam.
- The generated battery fixture, source and installed consumers, literal continuation expectations, A/B supervisor, relocation stage, and required-result validator provide reusable evidence infrastructure.
- Existing save helpers model a selected host save, acknowledgment, pre-rename staging failure, and reopen/readback without a revision-history dependency.

### Established Patterns
- The host owns checkpoint and save bytes, file I/O, and durable acknowledgments; guest battery memory and `guest_generation` remain distinct from selected host save state.
- Snapshot rejection is checked through independent continuation and full-state preservation, not by trusting an error code alone.
- The relocated installed consumer must consume the installed package without source/build/staging paths; reports bind results to exact artifacts and route identities.
- Canonical verification uses `./scripts/check.sh`; required unexpected skips or missing results are not passes.

### Integration Points
- Extend eligibility and exact battery-backed A/B behavior in the Nesturbator adapter without generalizing the exception to other content or profiles.
- Extend both public consumer routes and the process/report harness to prove import-before-advance, restore-to-R2, preservation of R3, controlled pre-rename failure, explicit successful commit/readback, and refusal preservation.
- Update the public header, shared contract, and Nesturbator profile consistently with the new exact exception and limits.

</code_context>

<specifics>
## Specific Ideas

- The maintainer requested an automated pass through this milestone: follow the evidence-backed recommendations, run agent-owned verification and review, and close v1.7 if all acceptance criteria pass. No additional user-run verification task should be created when the agent can establish the same result.
- The maintainer prefers an owned, understandable helper over an unnecessary dependency and authorizes hosted LibFuturo test runs when useful for this accepted scope. This does not authorize upstream or sibling-repository operations, hardware, release, publication, or a broader qualification claim.
- Three independent reviews of snapshot identity/refusal, save custody/recovery, and qualification evidence found no unresolved maintainer-facing decision. Their synthesis is to execute the approved requirements as written; implementation details remain with planning and execution.

</specifics>

<deferred>
## Deferred Ideas

No new ideas were added. Existing exclusions remain: crash, abrupt-exit, power-loss, `fsync`, and post-rename uncertain-readback recovery; other cores, builds, profiles, formats, platforms, and architectures; cross-profile saves; revision IDs or save history; stable ABI/snapshot format; Playstead/browser/hardware qualification; upstream or sibling-project work; and the separate blocked v1.3 gameplay gate.

</deferred>

---

*Phase: 14-battery-backed-fresh-process-restore-and-save-recovery*
*Context gathered: 2026-11-07*

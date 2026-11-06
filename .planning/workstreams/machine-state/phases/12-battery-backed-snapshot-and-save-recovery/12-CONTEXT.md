# Phase 12: Battery-Backed Snapshot and Save Recovery - Context

**Gathered:** 2026-11-05
**Status:** Ready for planning

<domain>
## Phase Boundary

Qualify battery-backed machine snapshot restore and host save-revision recovery through the public LibFuturo consumer boundary. The exact route is Nesturbator release `v0.1.12` / source commit `2338608ab184f040620a30d17756f5e06a42d4e3`, profile `nesturbator-ntsc-v1`, effective configuration `nesturbator-default`, a project-generated battery-backed MMC1 fixture, and local macOS arm64. Both the source consumer and a separate consumer linked to relocated installed LibFuturo artifacts must prove the behavior.

Snapshot restore remains within the same process, same live instance, and same successful-load session. The host must observe and copy restored battery media, preserve its previously acknowledged save revision through a controlled failed replacement commit, and select/reopen the restored bytes after a later successful commit. This phase does not depend on or change v1.3 Phases 9–10.

</domain>

<decisions>
## Implementation Decisions

### Qualified route and restore boundary
- **D-01:** Keep the exact Phase 12 source/profile/configuration/fixture/target boundary above. The source and relocated installed consumers are both required; core-side capability or a source-only test does not qualify LibFuturo.
- **D-02:** Keep capture and restore in one live process, instance, and successful-load session. Do not imply snapshot file durability, restart restore, cross-instance restore, portability, or crash containment.
- **D-03:** Successful restore must restore machine continuation and battery RAM together. A rejected restore preserves native and adapter continuation state, the complete battery span and generation, and the host's acknowledged save record.

### Media generation
- **D-04:** Keep shared API semantics general: `guest_generation` is core media-change information, not a host save revision or durability acknowledgment. Hosts copy and validate media bytes; they do not infer durable commit state from the generation number.
- **D-05:** In the exact qualified Nesturbator profile/build, a successful restore that changes battery bytes increments the reported generation by exactly one; a restore with identical battery bytes does not increment it. The pinned native state excludes `save_generation` from snapshot bytes and increments the live counter after applying changed battery RAM. The adapter's per-load delta remains the reported value. Do not promise this exact delta as a cross-profile or future-build rule.

### Host save revision recovery
- **D-06:** Reuse the existing single-selected-save-path and host-acknowledgment model. Preserve the previous file and acknowledgment through the controlled partial staging-write failure before rename. After a successful replacement, verify that the selected/reopened save contains the restored bytes and is distinct from the prior payload. Do not add a revision-ID scheme, save-history format, or multi-writer policy for this phase.
- **D-07:** Keep guest generation, restored battery bytes, and host durable revision/acknowledgment as separate facts. Use the existing host save transaction seam; do not treat the core counter as a revision identifier.

### Refusal and qualification evidence
- **D-08:** Exercise malformed, truncated, and incompatible battery-backed snapshots. After refusal, compare literal continuation, full battery bytes, generation, and the exact host acknowledgment with their pre-call values.
- **D-09:** Include an alternate-content MMC1 negative control and refuse it without changing active state or host save record. **Resolution after code review:** because the accepted profile supports battery snapshots only for the complete generated fixture, alternate MMC1 and MMC3 routes now return `LF_UNSUPPORTED` at exact-fixture eligibility preflight before capture/native restore. The native-identity attempt proposed during discussion is unreachable through the supported public route and is superseded; source and installed controls assert early refusal and unchanged state. See 12-02-PLAN.md, 12-02-SUMMARY.md, and T-12-05.
- **D-10:** Use project-generated content and independent literal progress, video, audio, and complete media expectations. Run the public consumer workflow from source and through relocated installed artifacts using the canonical `./scripts/check.sh` route. Wrong-oracle, identity-mismatch, and missing/failed required evidence must fail qualification.

The maintainer's project instructions supplied with the execution request resolve the two plan-level transparency/scope judgments: guest media generation remains distinct from host durability acknowledgment, and this result stays inside the exact same-session/local-host scope without changing external stops or the separate gameplay gate. The current request authorizes following the reviewed recommendations and closing these recorded items; this adds no new platform, release, or external-operation scope.

### the agent's Discretion
- Choose the fixture's exact instruction sequence and battery byte values, private test controls, and result-row names while preserving the accepted literal outcomes and identity binding.
- Reuse existing snapshot, save-staging, acknowledgment, and relocation helpers where they preserve the required consumer boundary. Keep new dependencies out unless concrete implementation evidence establishes a need; no new dependency is indicated by current research.
- The API/contract wording and profile-specific wording may differ in precision: shared language remains general, while the exact `+1` effect is stated only for the selected Nesturbator route.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Project rules and accepted scope
- `.planning/PROJECT.md` — project trust model, ownership, persistent saves versus snapshots, and compatibility limits.
- `.planning/WORKFLOW.md` — bounded research, evidence-led planning, verification, and dependency defaults.
- `.planning/workstreams/machine-state/ROADMAP.md` — Phase 12 boundary, success criteria, exact qualification route, decisive evidence, and deferrals.
- `.planning/workstreams/machine-state/REQUIREMENTS.md` — SNAP-06–08, SAVE-07–08, QUAL-01, and DOC-01 acceptance requirements.
- `.planning/workstreams/machine-state/STATE.md` — accepted v1.5 decisions, current position, and preserved external stops.
- `.planning/notes/machine-state-knowledge.md` — pinned-core facts, rationale, alternatives, generation behavior, and future promotion triggers.
- `.planning/PRODUCT-ROADMAP.md` — cross-workstream immediate/near/mid/long ordering.

### Phase 11 baseline
- `.planning/workstreams/machine-state/milestones/v1.4-phases/11-in-process-snapshot-capture-and-restore/11-CONTEXT.md` — prior snapshot API decisions and code patterns; battery-backed restore was explicitly deferred there.
- `.planning/workstreams/machine-state/milestones/v1.4-phases/11-in-process-snapshot-capture-and-restore/11-VERIFICATION.md` — accepted source and relocated-consumer verification boundary.
- `.planning/workstreams/machine-state/milestones/v1.4-MILESTONE-AUDIT.md` — archived v1.4 qualification and limits.

### Public contract and profile
- `include/libfuturo/libfuturo.h` — public capability, snapshot, media-copy, and ownership declarations.
- `docs/contract.md` §LC-HOST-01 and §LC-SNAPSHOT-01 — host media/revision responsibilities and snapshot behavior.
- `docs/nesturbator-profile.md` — selected profile's snapshot and persistent-media rules; update alongside the shared contract.
- `docs/nesturbator-save-fixture.md` — generated MMC1 battery fixture identity and expected behavior.
- `docs/bootstrap/architecture.md` — separation of guest machine state, battery media, and host-owned durable saves.
- `docs/bootstrap/verification.md` — save/state refusal and consumer-boundary evidence principles.

### Existing implementation and consumer seams
- `src/nesturbator_adapter.c` — snapshot preflight/native restore order, adapter bookkeeping, media-generation mapping, and current battery-backed refusal.
- `src/libfuturo_internal.h` and `src/synthetic.c` — internal adapter dispatch and capability routing.
- `tests/nesturbator_save_fixture.h` — project-owned battery-backed MMC1 program and fixture construction.
- `tests/nesturbator_session.c` — source consumer snapshot, save acknowledgment, staging-write failure, and literal-oracle patterns.
- `tests/installed-consumer/nesturbator_session.c` — installed consumer's corresponding public-boundary patterns.
- `tests/installed-consumer/relocate-consumer.sh` and `tests/installed-consumer/CMakeLists.txt` — relocated package consumer and artifact identity boundary.
- `cmake/ExpectNesturbatorSaveRestart.cmake` — existing generated-fixture, failed-before-rename, acknowledgment, and reopen route.
- `scripts/check.sh` — canonical local acceptance command.

### Pinned primary source
- [Nesturbator `state.c` at `2338608ab184f040620a30d17756f5e06a42d4e3`](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/state.c#L13-L16) — `save_generation` is excluded from snapshot data; [restore apply behavior](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/state.c#L573-L613) increments it once only when restored battery bytes differ.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `lf_get_capability`, `LF_CAP_SNAPSHOT`, `lf_get_snapshot_size`, `lf_capture_snapshot`, and `lf_restore_snapshot` already provide the public snapshot seam; the selected adapter currently refuses battery-backed content.
- `lf_copy_media` returns the exact host-owned battery span and the selected core's per-load generation delta. Existing media-import and ownership rules can remain in place.
- The project-generated MMC1 fixture, literal source consumer, separate installed consumer, save acknowledgment record, partial staging-write failure, and relocation harness provide the needed evidence scaffolding.

### Established Patterns
- Calls on one instance are serialized; snapshot bytes and media buffers remain caller-owned. The adapter validates the envelope before native restore and commits adapter bookkeeping only after native acceptance.
- A source guest generation is not a durable host revision. The host acknowledges only after its staging/rename transaction succeeds; the prior selected save remains authoritative on pre-rename failure.
- Qualification binds to exact core/profile/configuration, fixture, target, consumer, and installed artifacts. Source tests alone do not qualify the installed package.

### Integration Points
- Extend the Nesturbator snapshot path and capability/profile behavior for the accepted battery-backed route while keeping other unqualified adapters/routes truthful.
- Add a same-session battery snapshot/save-recovery sequence and full refusal-preservation vector to both source and relocated installed consumers.
- Align the public header, shared contract, and Nesturbator profile; extend required result rows and evidence identity checks in the canonical test/relocation path.

</code_context>

<specifics>
## Specific Ideas

- The maintainer approved the exact `+1` postcondition for changed battery bytes on this pinned Nesturbator route, and asked for a role-relevant, source-backed, adversarial review followed by the coherent recommendations.
- The shared API must not turn this profile-specific counter behavior into a cross-profile or cross-version promise. Keep the host acknowledgment model independent of it.
- The initial failure review recommended a valid same-size snapshot from different-content MMC1 to exercise native identity refusal. The later CR-01 review tightened eligibility to the complete qualified fixture; the final route instead proves early refusal of altered MMC1 and MMC3 content while checking the same complete state vector.
- The host-storage review found no need for a revision ID/history scheme: prove the old acknowledgment survives the failed replacement, then prove the selected successful replacement contains the distinct restored payload.

</specifics>

<deferred>
## Deferred Ideas

- Fresh-process, different-instance, or different-load-session snapshot restore; durable snapshot files; crash/power-loss and post-commit recovery guarantees.
- Other battery layouts, profiles, cores, platforms, browser or hardware qualification, multi-writer save policy, rewind, rollback, or netplay.
- Revision-history/version-ID policy beyond the existing selected save path.
- Muhtari API 8 requalification, stable ABI/state format, software release/publication, hosted CI, hardware runs, sibling-repository operations, and the separate blocked v1.3 gameplay gate.

</deferred>

---

*Phase: 12-battery-backed-snapshot-and-save-recovery*
*Context gathered: 2026-11-05*

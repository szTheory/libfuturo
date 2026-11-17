# Phase 11 source coverage and planning decisions

Planning scope: two sequential plans, five tasks. This records coverage intent, not executed qualification. No implementation files were changed while planning, and no check below is claimed to pass until execution produces evidence.

## Decision aliases

CONTEXT.md's eight locked bullets are unnumbered. These local aliases cite them in their authored order without changing their meaning or creating new decisions.

| Alias | CONTEXT section/bullet | Plan/task |
|-------|------------------------|-----------|
| D-01 | Selected consumer route 1: exact tuple, pinned source/build, local macOS arm64 | 11-01/1; 11-02/1,3 |
| D-02 | Selected consumer route 2: independent installed journey/refusals/literals, three denied paths | 11-01/1,2 |
| D-03 | Selected consumer route 3: unchanged public API/ABI/compatibility identity; separate snapshots/revisions | 11-01/1; 11-02/1,2 |
| D-04 | Selected consumer route 4: exact package/source/fixture/results; fail closed | 11-01/1,2; 11-02/3 |
| D-05 | Claims and boundaries 1: exact qualified SDK route/target, ownership/orderly limits | 11-02/1,2,3 |
| D-06 | Claims and boundaries 2: excluded adoption/interchange/broad/portable/crash claims | 11-02/1,2 |
| D-07 | Claims and boundaries 3: preserve Playstead runtime/process boundary; no repository operations there | Both plans' objectives/actions/limits |
| D-08 | Claims and boundaries 4: no hosted/release/tag/hardware/other-platform operations | Both plans' objectives/actions/limits |

## Multi-source coverage audit

| Source | Item | Planned coverage | Status / rationale |
|--------|------|------------------|--------------------|
| GOAL | Reproduce selected journey from relocated artifacts and understand qualification | 11-01/1,2; 11-02/1–3 | COVERED: independent installed execution plus public reproduction/limits and final exact evidence |
| GOAL | Success criterion 1: journey/refusals/literals and checkout/build/staging denial | 11-01/1 | COVERED: six existing snapshot behaviors, private staging sentinel and inherited process policy |
| GOAL | Success criterion 2: package/source/fixture/consumer identity | 11-01/1,2; 11-02/3 | COVERED: report, files/digests, inventory/JUnit, final qualification |
| GOAL | Success criterion 3: ownership/identity/orderly/save separation | 11-02/1,2 | COVERED: contract/profile/support and claim review |
| GOAL | Success criterion 4: exact SDK route and executed target; adoption exclusions | 11-02/1–3 | COVERED: discoverable record, mechanical obligations and evidence review |
| REQ | CONS-02 | 11-01/1,2; 11-02/3 | COVERED |
| REQ | DOC-01 | 11-02/1,2,3 | COVERED |
| REQ | ADOPT-01 | 11-02/1,2,3 | COVERED |
| RESEARCH | Reuse shared public consumer and producer/restorer; distinct PIDs and four wrong-oracle classes | 11-01/1 | COVERED: no new behavior or copied production implementation |
| RESEARCH | Stage existing snapshot/save supervisor; separate installed positive/control CTests | 11-01/1 | COVERED: also stage snapshot-refusal oracle supervisor |
| RESEARCH | Exact moved prefix, disabled registries, ambient poisoning, imported paths/link | 11-01/1 | COVERED: preserve established checks |
| RESEARCH | Add original staging policy plus externally readable scratch sentinel | 11-01/1 | COVERED: select research A3 recommendation within granted discretion |
| RESEARCH | Synchronized registrations, inventory/count/markers/reports/checker | 11-01/1,2 | COVERED: correct expected count is 33; see correction below |
| RESEARCH | Fail closed on malformed/missing/skipped/substituted evidence | 11-01/2 | COVERED: real positive and deliberate wrong-evidence controls |
| RESEARCH | Private generated scratch, cleanup, bounded processes, no raw report payload | 11-01/1; 11-02/2,3 | COVERED |
| RESEARCH | Contract/profile stale boundary and separate exact MBC1 support record | 11-02/1 | COVERED: choose docs/support/gabbaboy-dmg-mbc1-snapshot.md per A2 discretion |
| RESEARCH | Exact compatibility identity and no changed API/ABI | 11-01/1; 11-02/1,2 | COVERED |
| RESEARCH | Native security controls, explicit ASVS limits, trusted core model | Both threat models; 11-02/2 | COVERED |
| RESEARCH | No new package/framework/dependency | Both plans | COVERED: existing tools only; install legitimacy gate activates only on an actual scope change |
| RESEARCH | Source gate separate from installed gate; final canonical route | 11-02/3 | COVERED: reuse inherited source command verbatim; final ./scripts/check.sh |
| CONTEXT | D-01 | 11-01/1; 11-02/1,3 | COVERED |
| CONTEXT | D-02 | 11-01/1,2 | COVERED |
| CONTEXT | D-03 | 11-01/1; 11-02/1,2 | COVERED |
| CONTEXT | D-04 | 11-01/1,2; 11-02/3 | COVERED |
| CONTEXT | D-05 | 11-02/1–3 | COVERED |
| CONTEXT | D-06 | 11-02/1,2 | COVERED |
| CONTEXT | D-07 | Both plan limits and 11-02 review | COVERED |
| CONTEXT | D-08 | Both plan limits and 11-02 review | COVERED |
| CONTEXT | Discretion: smallest established extension; generated fixtures, literals, cleanup/bounds, no unnecessary dependency | 11-01/1,2 | COVERED |

Deferred ideas remain excluded: Playstead runtime cutover, mGBA interoperability, other cartridge/core/platform support, portable migration and crash recovery. None becomes an implementation task.

## Research correction and discovery

Discovery level 0: existing CMake/CTest/POSIX shell behavior, no new dependency, and phase research/patterns already establish the architecture. Direct source inspection confirms current installed CMake registers no `gabbaboy_installed_snapshot_*` tests. Source CMake has replay, capture, refusals and refusal-oracle tests as well as the Phase 10 restart/oracle pair. CONS-02 and the phase success criterion require the same refusal controls through installed artifacts; adding only the Phase 10 pair would miss those existing refusal tests. Add all six, raising the installed inventory from 27 to 33. This expands test-boundary proof, not product scope. Research assumption A4's 29 count is superseded by this observation; A1/A2/A3/A5 recommendations are selected as documented in task actions.

No knowledge graph is enabled. Workstream history digest identifies Phases 9/10 as relevant and confirms shared consumer/supervisor, mutation-preservation and ordinary mismatch conventions. No external API/library discovery is required.

## Dependencies and ownership

| Task | Needs | Creates / user-visible consequence | Checkpoint |
|------|-------|-----------------------------------|------------|
| 11-01/1 | Existing installed package path and shared snapshot modes/supervisors | Adopter can execute full installed journey/refusals with real three-path denial and exact report | None |
| 11-01/2 | Installed names/markers/report contract from 11-01/1 | Canonical evidence rejects incomplete or forged installed proof | None |
| 11-02/1 | Passing installed proof and final report schema from 11-01 | Public docs explain reproduction, exact support and ownership/limits | None |
| 11-02/2 | Implementation/docs complete | Review/security disposition establishes whether claims and boundaries hold | None |
| 11-02/3 | Accepted fixes complete | Final-source source/installed qualification and actual validation evidence | None |

11-01 is Wave 1. 11-02 depends on 11-01 and is Wave 2, including shared CheckContract ownership. No same-wave file overlap or unproven interface dependency exists. Additional fixes return to the owning task before final qualification.

## Verification grounding and sizing

The current configured `build/gabbaboy-snapshot-phase9` inventory lists `gabbaboy_installed_consumer`, `gabbaboy_result_controls`, and `contract_traceability` (read-only `ctest -N` inspection on 2026-11-17). Their CTest registrations exist, with the contract test invoking `cmake -P cmake/CheckContract.cmake`. The inherited `bash scripts/check-gabbaboy-snapshot.sh --fresh-process` is preserved verbatim and remains source-only. `./scripts/check.sh` exists and is the configured canonical command. Plans use repository-relative command paths and no invented npm/project target. There are no authored text count/match verification gates requiring a HEAD baseline.

The installed outer test is bounded by 1200 seconds; it cannot honestly meet a generic sub-minute feedback target. Cheap syntax/preflight and focused evidence/contract tests provide early feedback; final exact installed proof retains its real timeout. All runs are background and agent-owned. No performance optimization is selected without timing evidence.

Estimate calibration returned factor=1, sample_count=0, confidence=low. Raw execution projections are 44000 tokens for installed wiring/controls and 29000 tokens for docs/review/final qualification; calibrated values match. Each task owns at most four changed files, each plan has 2–3 tasks, and no plan contains an external human gate.

## Edge-probe disposition

These are planning resolutions grounded in accepted contracts, not test results. Execution records the actual verification outcome.

| Requirement / probe | Disposition | Grounding and check |
|---------------------|-------------|---------------------|
| CONS-02 / unclassified | Resolved to explicit consumer seam | REQUIREMENTS.md CONS-02 and ROADMAP success criterion 1 define independent installed journey/refusals and three-path denial; 11-01/1 installed CTest, 11-01/2 evidence mutations. |
| DOC-01 / boundary | Resolved, explicit | Phase 9 identity/capacity/refusal contract retains exact tuple, 1 MiB cap, size query and short-buffer behavior; 11-01/1 installed capture/refusal modes test bounds. 11-02/1 documents these without widening support. |
| DOC-01 / precision | Dismissed as new arithmetic behavior; existing exact identities retained | This phase adds no numeric codec or arithmetic API; snapshot identity/bounds remain exact as accepted by Phase 9 and 11-CONTEXT selected-route bullet 3. 11-02/1 preserves literal revisions/extent/units and 11-01/1 reuses existing boundary checks. No rounding contract is invented. |
| DOC-01 / idempotency | Resolved, explicit | Existing save-restart marker requires idempotent=byte-identical; snapshot replay retains identical-media generation stability. Shared installed tests execute these in 11-01/1; docs distinguish local generations from durable acknowledgments. |
| DOC-01 / concurrency/interruption | Dismissed as new concurrency/recovery guarantee | docs/contract.md explicitly makes no concurrent-call promise; 11-CONTEXT selects orderly fresh-process limits and excludes crash recovery. 11-02/1 preserves that scope and 11-02/2 reviews it. Harness cleanup is a test-control responsibility, not a new product durability guarantee. |
| ADOPT-01 / idempotency | Resolved, explicit evidence/reproduction scope | Repeated harness runs use separate private mktemp run IDs and identity-bound reports per relocation architecture; 11-01/1 retains that design, while the support record names a run rather than promising global durable behavior. No extra full rerun is required solely to duplicate the same evidence. |
| ADOPT-01 / concurrency/interruption | Dismissed as unsupported adoption/runtime behavior | ADOPT-01 qualifies an SDK route only; 11-CONTEXT excludes Playstead operations and crash recovery. Existing outer relocation RUN_SERIAL and private scratch remain; docs promise neither concurrent use nor interruption durability. 11-02/2 checks the limitation explicitly. |

No unresolved new scope assumption remains. The only implementation-choice assumptions are the documented sentinel, separate support-record path, six-test inventory and unchanged dependency surface, all grounded in granted discretion.

## Must-NOT recall and precision

Two-stage pass applied per CONS-02/DOC-01/ADOPT-01. Recall candidates included source-only substitution, ambient package selection, skipped results, wrong fixture, stale hashes, leaked scratch, absent staging, raw payload publication, treating checksum as authenticity, enlarged SDK support, implied adopter migration, implied crash durability, implied concurrent recovery, portable state promises and unapproved sibling operations. Precision dropped routine correctness/process hygiene; package/path/scratch/evidence-security concerns refer to T-11-01 through T-11-04/T-11-06/T-11-07 and the configured security review. They are not minted as duplicate product prohibitions.

The bespoke product/value constraints are already explicit in accepted DOC-01/ADOPT-01 and CONTEXT claims/boundaries: evidence must not masquerade as portable/durable snapshots, or as Playstead cutover/mGBA interchange/broad Game Boy support. They are retained as existing acceptance constraints in 11-02/1 and checked by contract obligations plus the evidence-backed claim judgment in 11-02/2. No additional inferred prohibition or unresolved user decision is introduced. Judgment is agent-owned engineering review; mechanical phrase obligations alone do not prove prose is accurate.

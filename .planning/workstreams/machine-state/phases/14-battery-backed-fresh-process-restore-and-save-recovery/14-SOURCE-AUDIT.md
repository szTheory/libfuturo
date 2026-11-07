# Phase 14 source audit and edge review

Planning date: 2026-11-07. Scope: approved machine-state v1.7, Phase 14 only. Planning is not implementation or qualification evidence.

## Dependency and ownership map

| Plan | Wave | Needs | Creates | Checkpoint |
|---|---|---|---|---|
| 14-01 | 1 | Existing Phase 12 save/oracle and Phase 13/13.1 process/capability contracts | Source full A/B tracer, supervisor battery mode, source report and refusals | None |
| 14-02 | 2 | 14-01's actual process/milestone/report interface | Independent relocated public battery A/B consumer, package evidence | None |
| 14-03 | 3 | Both real route reports | Required source/installed rows, identity/lifecycle/negative-evidence controls | None |
| 14-04 | 4 | Qualified route wiring and control checks | Aligned contract, traceability, current final canonical evidence | None |

Shared supervisor/wrapper/CMake/report interfaces force sequential waves. No same-wave file overlap exists. Each implementation task touches at most five files. No new public type/export contract is needed; consumers call existing `lf_get_capability`, snapshot, media and lifecycle functions. Discovery level 0: established C17/CMake/CTest/shell patterns, no new package or external API. The research/pattern map provides current source evidence; no new library lookup is necessary. Agent-skills self-load selected the project workflow skill; graph context is disabled. Calibration factor is 0.5, five samples, confidence med; estimates retain raw projections.

## Multi-source coverage audit

| Source | Item | Feature/constraint | Plan | Status |
|---|---|---|---|---|
| GOAL | Phase 14 | Restore battery-backed machine in fresh B and explicitly select restored save without silently replacing newer R3 | 01–04 | COVERED |
| GOAL | Success 1 | Both public routes: R2 capture, R3 commit, close/orderly exit, B load/import before positive work | 01,02,03 | COVERED |
| GOAL | Success 2 | Literal continuation, complete R2, selected R3/ack, B-only generation | 01,02 | COVERED |
| GOAL | Success 3 | Pre-rename failure and explicit verified R2 commit/readback | 01,02,03 | COVERED |
| GOAL | Success 4 | Identity/bounds/native corruption refusals and complete preservation | 01,02,03 | COVERED |
| GOAL | Success 5 | Consistent contract and exact source/installed local evidence | 03,04 | COVERED |
| REQ | SNAP-14 | Real orderly A/B battery capture and restore | 01,02,03 | COVERED |
| REQ | SNAP-15 | Exact stable identity; epoch stays instance-local | 01,02,03,04 | COVERED |
| REQ | SNAP-16 | Literal frame/tick/video/audio and complete span; B generation | 01,02,03 | COVERED |
| REQ | SAVE-09 | R3 import-before-work and custody during R2 restore | 01,02,03 | COVERED |
| REQ | SAVE-10 | Pre-rename failure then explicit commit/reopen/readback-before-ack | 01,02,03 | COVERED |
| REQ | SNAP-17 | Malformed/corrupt/identity refusal with full receiver/file/ack preservation | 01,02,03 | COVERED |
| REQ | QUAL-03 | Both routes bound to exact fixture/core/target/build/artifacts | 02,03,04 | COVERED |
| REQ | DOC-03 | Header/shared/profile/fixture agreement | 04 | COVERED |
| RESEARCH | Composition | Join existing save helpers and process routes rather than creating formats | 01,02 | COVERED |
| RESEARCH | Responsibility map | Native validation in adapter/core; files/ack in consumer; process/evidence in harness | 01,02,03 | COVERED |
| RESEARCH | Stack | Existing C17/CMake/CTest/shell, no new runtime/install package | 01–04 | COVERED |
| RESEARCH | Eligibility | Full exact 40976-byte fixture/build gate; evidence-driven adapter edits only | 01,02 | COVERED |
| RESEARCH | Host ordering | Successful A close/exit before B; validate/import R3 before guest work | 01,02,03 | COVERED |
| RESEARCH | Media oracle | All 8192 bytes and independent literal frame/tick/video/audio | 01,02,03 | COVERED |
| RESEARCH | Generation | Changed +1, immediate identical unchanged, B-local baseline only | 01,02,04 | COVERED |
| RESEARCH | Refusal | State preservation after each case, not status alone; native corruption distinct from preflight | 01,02,03 | COVERED |
| RESEARCH | Save transaction | Existing staging prefix failure; exact reopen/header/extent/payload before ack | 01,02,03,04 | COVERED |
| RESEARCH | Evidence | Distinct required results, actual relocated package independence and executable identity | 02,03 | COVERED |
| RESEARCH | Fail closed | Missing/skipped/failed/wrong-oracle/identity/lifecycle evidence cannot qualify | 03 | COVERED |
| RESEARCH | Stale guidance | Replace battery same-instance-only current wording consistently | 04 | COVERED |
| RESEARCH | Security | Bounds, identity, custody and trusted in-process limits; no authentication claim | 01–04 | COVERED |
| RESEARCH | Validation | Focused battery checks, canonical ./scripts/check.sh and measured timings | 01–04 | COVERED |
| CONTEXT | D-01 | Stable envelope/build/format/profile/config/options/content identity, local epoch, rejection | 01,02,03,04 | COVERED |
| CONTEXT | D-02 | Complete B refusal preservation; only exact pinned native guarantee | 01,02,03,04 | COVERED |
| CONTEXT | D-03 | Exact A/B R2/R3 import/restore sequence; generation stays local | 01,02,03,04 | COVERED |
| CONTEXT | D-04 | R3/ack custody and pre-rename failure; readback-before-ack on R2 selection | 01,02,03,04 | COVERED |
| CONTEXT | D-05 | Exact release/pin/profile/config/fixture/target and both independent consumer artifacts | 01,02,03,04 | COVERED |
| CONTEXT | D-06 | Aligned public guidance, unchanged API/ABI/dependency surface | 01–04 | COVERED |

All source items are covered. Deferred ideas and other-phase requirements are exclusions, not gaps. Nothing in this plan authorizes another core/profile/target, crash/power-loss/fsync/post-rename recovery, revision history, stable ABI/format, publication/release/hardware/upstream operations or the separate v1.3 gameplay gate.

## Spec-less deterministic edge review

Input report supplied by the orchestrator: 16 applicable, 0 resolved, 16 unresolved, including 3 unclassified. The supplied named category prompts comprise 13 classified candidates plus the three unclassified requirement rows. This audit preserves all 16; none is auto-dismissed. Six become explicit testable truths; ten remain flagged unresolved assumptions. No backstop truth was invented because the remaining prompts would require a new scope decision rather than an unverifiable in-scope claim.

| Requirement | Edge | Disposition | Concrete criterion or flagged assumption | Plan |
|---|---|---|---|---|
| SAVE-09 | idempotency | FLAGGED UNRESOLVED | The approved single import/restore/selection flow does not define arbitrary repeated import or commit semantics. Do not claim them. | 01,02 |
| SAVE-09 | concurrency | FLAGGED UNRESOLVED | Calls are serialized and one host selects the save; multi-writer coordination remains expressly future scope. | 01,02 |
| SAVE-10 | idempotency | FLAGGED UNRESOLVED | One injected pre-rename failure followed by one verified commit is required; arbitrary replay/retry of commits or acknowledgments is unspecified. | 01,02 |
| SAVE-10 | concurrency | FLAGGED UNRESOLVED | No concurrent selected-save writers are qualified. Existing one-writer staging helpers are retained. | 01,02 |
| SNAP-17 | adjacency | RESOLVED explicit | Exact extent succeeds; header/native truncation and trailing byte are refused before mutation, with full vector intact. | 01,02 |
| SNAP-17 | empty input | RESOLVED explicit | Zero extent/null-source refusal preserves receiver/media/generation/selected-save/ack and independent continuation. | 01,02 |
| SNAP-17 | ordering | RESOLVED explicit | Validate identity/bounds before native apply; compare refusal state before independent replay, retaining R3 custody throughout. | 01,02,03 |
| SNAP-17 | idempotency | RESOLVED explicit | Repeating the same refused input without intervening positive work still refuses and leaves the same complete vector intact. No successful-commit repeat guarantee follows. | 01,02 |
| SNAP-17 | concurrency | FLAGGED UNRESOLVED | Existing API requires serialized calls on one instance. Races/reentrant restore are not defined or tested here. | 01,02 |
| QUAL-03 | boundary | RESOLVED explicit | Source plus independently moved installed artifacts are separately required; another target/fixture/core or one missing route cannot qualify. | 02,03 |
| QUAL-03 | precision | RESOLVED explicit | Exact full pin/digest/hash/build/configuration/extents/integer oracle values are compared without rounding/prefix relaxation. | 03 |
| DOC-03 | idempotency | FLAGGED UNRESOLVED | No runtime document-publication repeat contract exists; aligned deterministic traceability is required instead. | 04 |
| DOC-03 | concurrency | FLAGGED UNRESOLVED | No concurrent documentation mutation service exists in scope; do not invent one or a merge guarantee. | 04 |
| SNAP-14 | unclassified | FLAGGED UNRESOLVED | Probe supplied no edge category. Implement the exact accepted A/B lifecycle and custody requirement without adding speculative semantics. | 01,02,03 |
| SNAP-15 | unclassified | FLAGGED UNRESOLVED | Probe supplied no edge category. Implement all approved stable-identity/refusal checks and the different local epoch control. | 01,02,03 |
| SNAP-16 | unclassified | FLAGGED UNRESOLVED | Probe supplied no edge category. Implement independent literals/full span and exact B-local generation rule. | 01,02 |

These flagged assumptions are visible limits, not missing approved requirement behavior. No maintainer input is required to execute the existing approved boundary. If execution discovers a need to define one of these extra semantics, stop that scope expansion and surface the narrow decision.

## Prohibition recall and precision

Adversarial recall was performed across every requirement before precision filtering:

| Requirement | Raw MUST-NOT candidate | Precision result / owner |
|---|---|---|
| SNAP-14 | Start B before A closes/exits; silently simulate B within A | DROP routine lifecycle correctness; consumers/supervisor and edge checks own it |
| SNAP-15 | Accept another build/content; treat digest as authentication | DROP routine identity correctness; refer integrity/authentication/trust boundary to security threat model |
| SNAP-16 | Compare A/B counters; ignore most battery bytes; derive oracle from replay | DROP routine semantic/test correctness; consumers and code review own it |
| SAVE-09 | Overwrite selected R3 on restore; import after guest work | DROP routine data-custody correctness; approved save requirement and consumer tests own it |
| SAVE-10 | Acknowledge unwritten R2; destroy R3 before rename | DROP routine transaction correctness; save helpers/negative controls and security own it |
| SNAP-17 | Mutate receiver on refusal; allocate unbounded hostile length | DROP routine refusal correctness; refer memory bounds/tampering to ASVS/security owner |
| QUAL-03 | Count a skipped/missing route; accept stale wrong artifact | DROP routine evidence correctness; qualification validator/code review own it |
| DOC-03 | Contradict header/profile; imply crash/portable guarantees from orderly restart | DROP routine contract accuracy and explicit scope fidelity; contract traceability/reviewer own it |
| All | Expose private saves or copyrighted ROM bytes in logs/fixtures | Canon-referral DROP: project data/license policy and security review own generated fixtures and information disclosure |

Precision outcome: **zero retained bespoke values/safety/ethics prohibitions**. This native integration phase presents technical correctness, storage custody and explicit scope constraints already owned by approved requirements and security; no new persuasive, fairness or user-treatment surface is introduced. Do not fabricate a `must_haves.prohibitions` entry. No unresolved retained prohibition exists. Canon referrals remain in the threat model rather than being silently lost or duplicated as speculative values rules.

## Active planning contributions

- Assumption-delta deterministic scan: `detected:false` (supplied by orchestrator). No entity/identity-model change is planned; the existing stable snapshot identity and host-owned payload model remain.
- API coverage: `COVERAGE.md` records the reasoned no-new-external-integration declaration. Run the deterministic detector on actual completed plan scope and record its payload in `14-PLANNING-CHECKS.md`.
- Schema push: planned paths contain no ORM/schema model, migration or schema push command. No schema-push gate applies.
- Security: all four plans include unique T-14-01 through T-14-14 threats plus the reserved T-14-SC row; ASVS level 1, high severity blocking, all high threats mitigated by concrete task/checks.

## Artifacts this phase produces

- Modified source consumer, shared battery process supervisor, source wrapper and source CTest registration.
- Independent installed consumer, installed CMake modes and moved-package battery relocation evidence.
- Distinct source/installed required result rows, exact report/artifact identity checks, supervisor and validator mutation controls.
- Aligned public header, shared contract, Nesturbator profile and generated fixture record with executable contract traceability.
- Run-scoped source report `build/check/battery-fresh-process-source-report.txt`; installed report referenced by the new relocation marker under `build/check/relocation-reports/`; required result table and `build/check/verification-identity.txt` from the canonical command.
- Durable plan summaries, `14-EVIDENCE.md`, reconciled `14-VALIDATION.md`, followed by workflow-owned review/security/goal-verification artifacts. Raw generated cartridge, checkpoint and save bytes stay untracked.

## Reachability and verification grounding

The source route is reachable from CTest through the source wrapper and shared supervisor into the two new public consumer modes. The installed route is reachable from the new relocation mode through moved CMake package linkage and the same supervisor. Required rows are invoked by `./scripts/check.sh`; docs link those actual routes. Existing adapter/profile/media paths already exist. New flags/CTest names/report names are explicit deliverables before their verification commands run; every CTest filter uses anchors and `--no-tests=error` to prevent an empty selection from passing. Existing `nesturbator_battery_snapshot_recovery`, `nesturbator_battery_snapshot_oracle_control`, `required_result_controls` and `nesturbator_fresh_process_supervisor_controls` names were grounded in current CMake registration. No shell count/negative-grep acceptance gate is authored.

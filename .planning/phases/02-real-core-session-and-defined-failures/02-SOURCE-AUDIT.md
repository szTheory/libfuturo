# Phase 02 source coverage audit

Planning coverage only; implementation and runtime evidence are pending. There is no Phase 02 CONTEXT.md and no phase decision-ID list to invent. Approved roadmap/requirements, current STATE/WORKFLOW and the parent planning instruction govern. No deferred feature is promoted.

| Source | Item | Plan / task | Status | Notes |
|--------|------|-------------|--------|-------|
| GOAL | Public real NES session with defined failure behavior | 02-01-01 through 02-03-02 | COVERED | First task is an actual public-consumer tracer |
| GOAL | Exact pin, original generated cartridge, thin adapter, no private inputs | 02-01-01/02 | COVERED | Same verified static source route |
| GOAL | Frame input/output/progress/limits are truthful | 02-01-01/02, 02-02-02 | COVERED | Successful cumulative ticks separated from frame work and JAM |
| GOAL | Load validation/allocation failure preserves usable session | 02-02-01 | COVERED | Matched prior history and follow-up outputs |
| GOAL | Distinct errors, no partial frame as success | 02-02-01/02, 02-03-01 | COVERED | Status, stop reason, validity and effects asserted |
| GOAL | Synthetic pressure/resources and real wrong-result control | 02-03-01/02 | COVERED | Existing canonical route extended |
| REQ | CORE-03 | 02-01-01, 02-02-01 | COVERED | Bounded load, effective config, transactional replacement |
| REQ | CORE-08 | 02-01-02, 02-02-01/02, 02-03-01 | COVERED | Errors, bounds, precision, partial progress |
| REQ | CONF-02 | 02-03-01/02 | COVERED | Deterministic public-boundary tests |
| REQ | REAL-01 | 02-01-01/02, 02-02-02, 02-03-02 | COVERED | Real public route with calibrated literal oracle |
| RESEARCH | Transactional preflight, owned allocation, metadata commit, same-history comparison | 02-01-01, 02-02-01 | COVERED | Forwarded upstream load allocation is required evidence |
| RESEARCH | Honest refused-content mapping, unsupported API/config requests | 02-02-01, 02-03-01 | COVERED | No duplicate iNES classifier/parser drift |
| RESEARCH | One complete frame, frame-start two-port input, successful cumulative ticks | 02-01-01/02 | COVERED | Zero no-op, positive quantum one; no sub-frame/deadline promise |
| RESEARCH | Bounded scratch, exact checked extents, 799 samples, publish on completion | 02-01-01, 02-02-02 | COVERED | Explicit caller canaries/tails and JAM invalidation |
| RESEARCH | Provisional RGB24 numerical extraction, independent bounded literal oracle and explicit raw-index fallback rule | 02-01-01 | COVERED | Planning choice resolved; A1/A2 runtime hypotheses remain pending, no observed-byte blessing |
| RESEARCH | Fixed effective configuration, no invented machine knobs | 02-01-01, 02-02-01 | COVERED | nesturbator-default is sole setting; unknown request unsupported |
| RESEARCH | Reuse CMake/CTest, allocator patterns, no framework, owned fixture source | All plans | COVERED | Fixture builder/oracle co-located in public consumer until reuse justifies extraction |
| RESEARCH | Wrong-answer calibration and canonical local/CI parity | 02-03-02 | COVERED | Existing manual workflow already invokes canonical script; no dispatch |
| RESEARCH | Native security, pointer lifetimes, no crash containment, identity/notices | All per-plan threat models and tasks | COVERED | High threats block acceptance until mitigated; no certification claim |
| RESEARCH | Save semantics belong to Phase 03 | All plan scope/acceptance limits | COVERED | No battery span/import/restart/snapshot gate added |
| RESEARCH | Four resolved planning choices and A1/A2/A3 decisive experiments | 02-01-01/02, 02-02-01/02, 02-03-02 | COVERED | Fixed bounded oracles/failure actions; runtime evidence pending, no alternate core or proof substitution |
| RESEARCH | Seam/profile documentation and original fixture provenance/identity recipe | 02-02-02, 02-03-01/02 | COVERED | 02-02 owns docs/nesturbator-seams.md; 02-03 links it and completes any required emission support without modifying the seam file |
| CONTEXT | Phase-specific locked decisions | N/A | EXCLUDED | No Phase 02 CONTEXT.md exists; accepted project decisions honored above |

The exact requirement probe dispositions are retained in `02-VALIDATION.md` and plan frontmatter. Broad unclassified edges, unexercised lifetime maximum, unsupported interruption/concurrency, and fixture/RGB/allocator runtime assumptions remain flagged. Prohibition recall retained bespoke evidence-transparency and spent-authority constraints; routine buffer/allocator safety was referred to the STRIDE registers.

Dependency graph: 02-01 creates public load/frame records, backend and generated consumer; 02-02 needs those and creates transactional/frame failure modes, normative profile documentation and the seam/provenance recipe; 02-03 consumes that documentation and finishes deterministic synthetic pressure, README links, real oracle calibration, any required fixture-emission support and canonical required names/markers. Waves 1, 2 and 3 are sequential because files and test-result names overlap. Every plan has two tasks; each task modifies at most five files. Plan file counts are 7, 5 and 9 respectively; docs/nesturbator-seams.md belongs to 02-02 Task 2, preserving all three waves and removing 02-03's file-count warning. Estimates use calibration factor 0.5 and observed-sample confidence med.

The API detector examined real input after all plans existed and returned no integration signals; no matrix was fabricated. No database schema path or package-manager installation is selected. Discovery uses the existing phase research and source pattern map; no additional external research or runtime experiment ran during planning.

## Gap-closure source audit — 2026-11-01

This current appendix supersedes the old **planning assumptions**, not the historical delivered evidence. Phase 02 now has binding CONTEXT decisions D-01–D-12 and a current source-backed GAP-DISCUSSION-FINDINGS supplement. Original research/pattern references to no-CONTEXT, probe-only/no-media state or Phase 03/04 boundaries describe their original planning date. New battery/media and installed regression use does not redo those phases or expand current qualification. COVERED below means **planned**, never executed or accepted. CORE-03 remains pending.

| Source | ID/item | Plan/task coverage | Status | Concrete scope |
|---|---|---|---|---|
| GOAL | Native host runs real NES core and observes defined failures | Retained02-01–03; new02-04–08 | COVERED | Same exact public pin/thin adapter, new bounded refusal observations |
| GOAL | Success criterion1: real public load/input/A/V/close without private sibling/workflow inputs | Retained02-01;02-04/1,02-08/1 | COVERED | Known executable prior fixture and focused relocated installed proof |
| GOAL | Criterion2: real sampling/progress/layout/limits, no fabricated precision | Retained02-01/02,02-02/02;02-04/1,02-08/3 | COVERED | Three matched frames with distinct frame/tick validity and all output fields |
| GOAL | Criterion3: bounded load/config and refusal/allocation preserves prior session | 02-04/1–2,02-05/1–2,02-06/1 | COVERED |307 static cases,21 allocation layouts, immediate full battery media |
| GOAL | Criterion4: distinct status/state and no partial success | Retained02-02;02-04/2,02-06/1–2 | COVERED | Literal INVALID/UNSUPPORTED/LIMIT/RESOURCE and calibrated failures |
| GOAL | Criterion5: synthetic boundary/resource plus consequential wrong-result control | Retained02-03;02-06/2,02-08/2–3 | COVERED | Old synthetic/wrong-RGB controls retained; two new semantic controls |
| REQ | CORE-03 | 02-04–08 | COVERED | Full selected finite acceptance; actual execution/verification pending |
| REQ | CORE-08 | Retained02-01–03;02-04–08 | COVERED | Boundary/status/precision/regression obligations retained |
| REQ | CONF-02 | Retained02-03;02-06/1,02-08/2–3 | COVERED | Existing synthetic faults/pressure/resources and serialized-only capabilities remain required |
| REQ | REAL-01 | Retained02-01–03;02-04/1,02-07,02-08/1–3 | COVERED | Exact native pin/public consumer and current scoped instrumentation/artifact identity |
| RESEARCH | Transactional preflight/owned candidate/metadata commit/same-history comparison | Retained02-02;02-04/1,02-06/1 | COVERED | Stronger public observations, balanced live ownership; no unnecessary adapter rewrite |
| RESEARCH | Core is final validator; one refused-content mapping; fixed configuration | 02-04/2,02-05/1–2 | COVERED | Independent literal descriptors, no second runtime classifier/parser |
| RESEARCH | Complete frame/two-port sampling/cumulative ticks/staged bounded RGB+799 samples/JAM | Retained02-01–02;02-04/1,02-08/3 | COVERED | Existing exact extents/stride/sample/JAM tests retained; continuation compares every defined field |
| RESEARCH | Independent original fixtures/oracles and provenance/identity | 02-04/1–2,02-06/1–2,02-08/3 | COVERED | Known original battery guest only; deterministic classification bytes never advanced |
| RESEARCH | Existing C17/CMake/CTest/allocator/canonical local route | All new plans | COVERED | No new package, framework, fuzz campaign or build manager |
| RESEARCH | Owned-target sanitizers, native validation/lifetimes/security, exact public source/notices | 02-07/1–2 and all threat models | COVERED | Current D-09 adds actual dependency/CPU flag proof and normal archive isolation |
| RESEARCH | Wrong-answer calibration and fail-closed canonical/CI parity | 02-06/2,02-08/2 | COVERED | Local required route retained; no hosted dispatch |
| RESEARCH | Original four resolved choices/A1–A3 experiments | Historical02-01–03 evidence retained;02-06/1,02-08/3 | COVERED | Current fixture/RGB/frame conventions retained, allocation coverage expanded rather than asserted |
| RESEARCH | Save/restart belongs to its owning layer; seam docs measured vs unrun | 02-04/1,02-08/1–3 | COVERED | Reuses existing media observation/restart regressions; no new durable storage guarantee |
| RESEARCH supplement | Finite partitions/status independence/meaningful battery bytes | 02-04/1–2,02-05/1–2 | COVERED |61 rows/307 cases fixed now in02-LOAD-MATRIX.md |
| RESEARCH supplement | Every allocation index/live balance | 02-06/1 | COVERED |21 valid layout classes, observed ordinals1..N, fixed ceilings |
| RESEARCH supplement | Wrong status and real subject/control divergence | 02-06/2 | COVERED | Exact ordinary status/media mismatch diagnostics and normal counterparts |
| RESEARCH supplement | Actual isolated parser instrumentation / honest limitation | 02-07/1–2 | COVERED | Full verified core+CPU flags and sanitizer-free ordinary archives; unestablished contingency stays failed/open |
| RESEARCH supplement | Installed regression, required outcomes and measured cost | 02-08/1–3 | COVERED | Focused7 refusals+replacement, distinct consumer proof and current elapsed evidence |
| CONTEXT | D-01 finite reviewable partitions, unresolved keeps pending | 02-04/2,02-05/2,02-08/3 | COVERED | Literal matrix/partition ledger, no case-count-only closure |
| CONTEXT | D-02 enumerate all relevant fields/bounds/IDs before execution | 02-LOAD-MATRIX.md;02-04/2,02-05/1–2 | COVERED | Fixed307 descriptors/inputs/byte/frame/time/allocation bounds now |
| CONTEXT | D-03 independent public status/real spans/exact-limit distinction | 02-04/2,02-05/1–2 | COVERED | Literal statuses and actual accessible request spans |
| CONTEXT | D-04 unloaded+battery pair/full media before continuation | 02-04/1–2,02-05/1–2,02-06/1,02-08/1 | COVERED |8192 bytes/identity/extent/generation, metadata/input/ticks, three frames, caller canaries and valid result semantics |
| CONTEXT | D-05 separate positives/replacement/reset, no arbitrary payload execution | 02-04/1–2,02-05/1–2,02-06/1,02-08/1 | COVERED | Classification-only flag; unchanged executable guest and fresh reset reference |
| CONTEXT | D-06 distinct allocation refusal/all observed indices/live ownership | 02-06/1 | COVERED |21 layouts; balanced temporary allocation permitted, preflight stronger assertions retained |
| CONTEXT | D-07 wrong status+real divergence calibrated through same path | 02-06/2 | COVERED | Intended exit1/diagnostics, ordinary normal pass first |
| CONTEXT | D-08 required corpus/aggregation/install regressions/finite cost | 02-04/1–2,02-05/2,02-06/1–2,02-08/1–2 | COVERED | Same canonical command, separate named proof, no duplicated full installed corpus |
| CONTEXT | D-09 retain ASan/UBSan with exact instrumented unit scope | 02-07/1–2,02-08/3 | COVERED |Private verified target/CPU, actual flags and normal archive evidence; honest concrete fallback |
| CONTEXT | D-10 no prerequisite campaign/framework/dependency | All new plans, especially02-05/2,02-08/3 | COVERED |Finite deterministic C helpers, no randomized repetition/operational renewal |
| CONTEXT | D-11 acceptance pending, identities/bounds/results, later snapshots | 02-04–08;02-08/2–3 | COVERED | No checkbox changed by planning; historical records preserved; separate later refresh boundary |
| CONTEXT | D-12 small owned C/CMake/helpers, pin/trust/authority/agent-owned checks | All new plans | COVERED |No API/core/platform/deployment expansion or invented user verification checkpoint |

No accepted source item is unplanned. Deferred/excluded items remain: coverage-guided fuzz campaigns, another core, browser/player/hardware qualification, plugins/isolation, snapshots and broader compatibility; Phase 01/03/04 snapshot refreshes occur only after shared changes under their separate boundary. The new source audit does not change status of any requirement or historical execution.

Dependency graph:02-04 consumes already completed02-03 and creates the public full-media comparator/generator/required target;02-05 consumes those to fill all 307 cases;02-06 consumes classifications to sweep21 allocation classes and calibrate the ordinary oracle;02-07 instruments the same verified source and checks actual flags/normal artifacts;02-08 consumes all prior evidence for focused installed proof, distinct aggregation and final review/docs. Waves4–8 are sequential because shared corpus/CMake/check.sh/route contracts overlap; same-wave file overlap is absent. Every task modifies at most5 files; task counts2/2/2/2/3. Calibration factor0.5/confidence`med` comes from five historical samples. No new one-way decision or user setup is introduced.

Tracked-source recheck used git ls-files for all existing paths named as context/pattern/edit targets, including public headers, source consumer/adapter, owned fixture/oracle, CMake/scripts/docs and installed-consumer inputs. New intended files are explicitly listed in plan artifact sections; generated build outputs are read-only test evidence/executables, never edit targets. API detector detected:true is reconciled in COVERAGE.md as no **new** integration rather than fabricated capabilities. Assumption-delta detected:false and absent ORM/UI/install scope add no checkpoints/tasks. All five fresh edge entries and bespoke transparency/authority prohibitions are carried in new plan must-haves; generic security stays in unique threat registers T-02-10 throughT-02-19 plus reservedSC.

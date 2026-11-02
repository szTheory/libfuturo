---
phase: "02"
slug: "real-core-session-and-defined-failures"
status: validated
nyquist_compliant: true
wave_0_complete: false
created: "2026-10-31"
---

# Phase 02 — Validation Strategy

> Historical note from the initial three-plan audit: that local `./scripts/check.sh` run passed nine required CTests on macOS 26.6.2 arm64. The later 20-test/22-row route and verifier closure are recorded below. No hosted action or hardware run was made.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CMake 3.25+ / CTest with project-owned C17 consumers |
| **Config file** | `CMakeLists.txt`, `cmake/NesturbatorProbe.cmake` |
| **Quick run command** | `./scripts/check.sh` |
| **Full suite command** | `./scripts/check.sh` |
| **Observed warm runtime** | 5.1–6.7 seconds for local runs, including configure, required-target build, workflow-contract checks, and nine CTests; no cold-cache or hosted timing claim |

## Sampling Rate

- **After each implementation task:** Focused CTests supported diagnosis; `./scripts/check.sh` was run after the task changes and again after all three plans.
- **After each plan wave:** The canonical command passed for the completed work through the final Phase 02 run.
- **Before `$gsd-verify-work`:** The final source passed `./scripts/check.sh` with all nine required tests and sanitizer checks.
- **Hosted CI:** Remains unauthorized under the spent one-time run allowance; local verification must not imply hosted evidence.
- **Max feedback latency:** The latest warm local route took 5.1 seconds overall, with a 2.61-second CTest suite; an earlier warm route took 6.7 seconds. Cold dependency-fetch and hosted timings remain unmeasured.

## Requirement Verification Map

| Requirement | Planned automated check | Execution result | Evidence and remaining limit |
|-------------|-------------------------|------------------|-----------------------------|
| CORE-03 | `./scripts/check.sh` with the public C consumer, fixed exact-pin parser matrix, preservation checks, allocation sweep, and installed refusal consumer | Pass for the accepted finite exact-pin parser partition | The fresh route passed 307 matrix cases, supplemental I04-01, 21 observed allocation layouts, applicable same-history preservation assertions, and the selected installed refusal proof. The verifier found no remaining concrete parser partition unclassified within the accepted scope. This is not exhaustive parser-safety proof. |
| CORE-08 | `./scripts/check.sh` with public status/result assertions | Pass for documented Phase 02 behavior | `synthetic_boundaries`, `nesturbator_load_failures`, and `nesturbator_frame_failures` distinguish classes and verify state/output effects; JAM does not publish partial frame progress. |
| CONF-02 | `./scripts/check.sh` with deterministic synthetic boundary scenarios | Pass | `synthetic_boundaries` checks unsupported/invalid operations, missing and empty load spans, limits, buffer pressure, allocator failures, canaries, and same-history continuation without a real game. |
| REAL-01 | `./scripts/check.sh` with the exact pinned real adapter and public source and installed consumers | Pass for the selected pin/profile | The real session, calibrated oracle, relocated save/restart consumer, and relocated load/refusal consumer passed. This does not claim general title/board compatibility or another target. |

All required cases use project-authored generated content. No ROM payload is tracked and no test framework dependency was added.

## Exact Plan / Task / Wave Map

| Task ID | Wave | Requirement | Observable behavior / oracle | Required test or gate created/extended | Command | Execution |
|---------|------|-------------|------------------------------|----------------------------------------|---------|-----------|
| 02-01-01 | 1 | REAL-01, CORE-03, CORE-08 | Original C-generated NROM loads through public calls; input selects literal RGB output; explicit PCM/count/frame/tick metadata; close and ownership | `nesturbator_session`, required target and exact-pin session marker | `./scripts/check.sh` | Pass — Phase 02 Plan 02-01 summary and final route |
| 02-01-02 | 1 | REAL-01, CORE-08 | Zero/one/two frames, both input ports, sequential instance interleaving, stride/tails and retained output | `nesturbator_session` expanded, thin backend/private declarations | `./scripts/check.sh` | Pass — Phase 02 Plan 02-01 summary and final route |
| 02-02-01 | 2 | CORE-03, CORE-08 | Same-history continuation and caller-buffer/metadata comparison after malformed/refused/config/limit/forwarded allocation-failed load | `nesturbator_load_failures` via `--load-failures` | `./scripts/check.sh` | Pass — Phase 02 Plan 02-02 summary and final route |
| 02-02-02 | 2 | CORE-08, REAL-01 | Exact/one-under/one-over A/V extents, checked overflow, incomplete JAM invalid output, latched repeat/reload recovery and seam/provenance recipe | `nesturbator_frame_failures` via `--frame-failures` | `./scripts/check.sh` | Pass — Phase 02 Plan 02-02 summary and final route |
| 02-03-01 | 3 | CONF-02, CORE-08 | Synthetic invalid/unsupported/limit/resource/pressure cases, missing/empty load spans, canaries and unchanged continuation | Extended `synthetic_boundaries` | `./scripts/check.sh` | Pass — final 9/9 local CTests, including post-review load-span assertions |
| 02-03-02 | 3 | REAL-01, CONF-02 | Normal real literal oracle succeeds; one wrong expected byte fails the identical comparison with exit 1 and exact diagnostic; every scoped test is required | `nesturbator_oracle_negative_control`, canonical manifests/markers and existing workflow contract | `./scripts/check.sh` | Pass — final 9/9 local CTests and manual fixture identity check |

Wave 1 created the real consumer, fixture and backend; Wave 2 added transactional-load and frame-failure cases; Wave 3 completed synthetic pressure, real-oracle calibration and canonical aggregation. The scoped implementation is present and passes. No separate Wave 0 execution is recorded, so `wave_0_complete` remains false; later passing tests do not prove a historical preparation wave ran.

All task gates include an observable `<fails_when>`. Missing tests, failures, timeouts, unexpected skips or absent real-session/failure/calibration markers prevent acceptance. Each CTest has an explicit timeout; the calibration wrapper bounds both children to 10 seconds and distinguishes expected mismatch from crashes or unrelated failures. The latest CTest run completed in 2.61 seconds; earlier warm runs completed in 3.35 seconds.

## Resolved Planning Choices and Pending Experiments

The selected refused-content mapping, RGB24 literals, complete-frame progress fields, and generated NROM path have local runtime evidence through the exact public pin. The real fixture experiment remains bounded to at most 120 completed frames per input case and a 30-second CTest timeout. The independent wrong-byte control confirms the RGB oracle rejects an altered expected red byte. No raw-index fallback was needed. The later finite exact-pin parser coverage is accepted as described in the final verifier closure below; exhaustive parser safety and near-lifetime maxima remain unqualified. Save/restart and installed-consumer evidence were added in later phases and are included in the current route.

Seam/provenance documentation now belongs to Plan 02-02 Task 2 (five files); Plan 02-03 consumes its recipe and links it, completing optional fixture emission in Task 2. Plan 02-03 modifies nine unique files. All three waves and all six automated task gates are preserved. Each threat model applies the scoped ASVS level 1 lens, disclaims certification and blocks acceptance on unresolved high- or critical-severity findings.

## Edge Probe Disposition

| Original probe item | Plan representation | Resolution / remaining limit |
|---------------------|---------------------|------------------------------|
| CORE-03 unclassified | 02-01 and 02-02 `must_haves.assumptions`; expanded by 02-04–02-08 | Resolved for the accepted finite exact-pin scope after source-partition review and current passing matrix/preservation evidence; exhaustive parser safety remains unqualified |
| CORE-08 boundary | 02-01/02-02 plain-string truths; tasks 02-01-02 and 02-02-01/02 | Pass: bounded work, exact/short/excess capacities, checked overflow and state effects are covered by required CTests |
| CORE-08 precision | 02-01/02-02 plain-string truths and task 02-02-02 | Pass for tested frames and JAM: no partial frame/ticks are reported; near-lifetime maximum remains unqualified |
| CONF-02 concurrency | 02-03 plain-string truth plus assumption; tasks 02-01-02 and 02-03-01 | Resolved only for the serialized synchronous contract and explicit unsupported capability; interruption/parallel safety remains unsupported/unqualified |
| REAL-01 unclassified | 02-01/02-03 assumptions and first tracer | Pass for the exact pin, one generated NROM and public consumer path; no general compatibility/accuracy/save/installed/other-target claim |

No probe item is treated as verified only by planning. The preserved-authority prohibition remains in force: no hosted dispatch, hardware run, or sibling/upstream operation was made. Generic memory safety/content validation is handled by the per-plan threat models, not duplicated as values prohibitions.

## Source Coverage and Planning Checks

The mandatory four-source mapping is in `02-SOURCE-AUDIT.md`: roadmap goal/success criteria, all four requirements, research recommendations/constraints, and absent phase-specific CONTEXT decisions. All accepted source items map to tasks; later-phase and deferred scope is excluded explicitly.

The deterministic API-coverage scan examined the Phase 02 roadmap section plus all three complete plan bodies and returned `detected: false`, `signals: []`. No coverage matrix is required by that result. No ORM schema is in scope. Plans introduce no npm/PyPI/crates package; the existing exact-public-git source gate remains mandatory. No new one-way decision, publication, persistent format or deployment change is introduced; public experimental record changes are rated costly.

## Manual-Only Verifications

None expected. The approved product behaviors are agent-verifiable through the public consumer and local canonical route. A hosted CI run is not part of this phase's authorized evidence.

## Validation Sign-Off

- [x] Every planned task has an automated verify command and a concrete failure signal.
- [x] No three consecutive tasks lack automated verification.
- [x] Wave 1 tracer creates missing consumer/fixture support before dependent expansion checks.
- [x] The exact source/artifact identity is used by the real adapter test.
- [x] Required checks reject a deliberately wrong consequential result.
- [x] Full requirement coverage within the accepted Phase 02 scope: CORE-03 is covered for the finite exact-pin parser partition; exhaustive parser safety remains unqualified.

## Validation Audit 2026-11-01

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |

## Earlier Current-Source Refresh — 2026-11-01 (historical 14-test snapshot)

The current `./scripts/check.sh` exited 0: fourteen CTests and the separate relocated installed-consumer journey passed. Evidence: [check log](evidence/refresh-check.log), [JUnit](evidence/refresh-ctest.junit.xml), [required outcomes](evidence/refresh-required-results.tsv), and [identity](evidence/refresh-identity.txt). The local profile is macOS 26.6.2 arm64, Apple Clang 21.0.0, CMake/CTest 4.4.3 and SDK 26.5. The identity truthfully records a dirty tree because this refresh log was created before the check; no production source was edited by this refresh.

All six planned automated task gates retain passing executable coverage. At that snapshot, CORE-03's broader parser-input scope remained unresolved engineering work. This refresh adds no test-expansion scope and assigns no user-run product tests. Historical nine-test observations above remain historical. Current hosted execution was unsupported/unrun and no allowance was renewed. The later 20-CTest verifier refresh below supersedes this snapshot's CORE-03 and Nyquist conclusions.

## Validation Audit 2026-11-01

| Metric | Count |
|---|---|
| Gaps found | 1 |
| Resolved | 0 |
| Escalated | 1 |

## Gap-closure planning reconciliation — 2026-11-01

This appendix records the planning-time matrix and its later execution reconciliation below. Planning-time notes remain historical; the execution-state column reflects current evidence. The new `02-CONTEXT.md` (D-01–D-12) and `02-GAP-DISCUSSION-FINDINGS.md` postdate original research/pattern/validation assumptions; their bounded battery-session/parser-instrumentation acceptance governs plans 02-04–02-08. No product test, build, implementation, hosted action or requirement completion ran during the planning task that authored this matrix. `nyquist_compliant: false`, historical `wave_0_complete: false` and CORE-03 pending remain until parent verification reconciles the residual acceptance scope. Existing source patterns were rechecked against tracked files; no ignored runtime mirror is an edit target.

The new finite planning contract is [02-LOAD-MATRIX.md](02-LOAD-MATRIX.md): 61 rows expand to exactly 307 static cases; 66 admission/header cases precede241 size/board/RAM/iNES/extent/interaction cases. Twenty-one valid layout classes sweep every observed candidate allocation ordinal 1..N, bounded at32; unloaded and nonempty battery-backed histories are explicit. Fixed largest actual span67108865 bytes, test-owned live storage96 MiB/128 tracked entries, candidate allocation8 MiB, 3 warmup+3 continuation frames per instance, corpus/allocation timeout180 seconds, control children 15/total 50, instrumentation15 and focused installed child30 within existing relocation300. The matrix records source-derived literal statuses, independent generator inputs and selected64-bit unreachable encodings; no parser-under-test oracle or arbitrary mutated guest execution is permitted.

| Plan/task | Wave | Requirements | Required observable gate | Execution state |
|---|---|---|---|---|
| 02-04/1 | 4 | CORE-03/08, REAL-01 | Public H01-01 tracer; immediate8192-byte media/identity/extent/generation and three-frame metadata/input/tick/A/V preservation | Executed; current required route passed; see `evidence/verify-2026-11-01/` |
| 02-04/2 | 4 | CORE-03/08, REAL-01 | Required66 A/H cases with real near/exact/over-limit spans and valid/invalid record postconditions | Executed; current required route passed; see `evidence/verify-2026-11-01/` |
| 02-05/1 | 5 | CORE-03/08 | Fixed62 S/E/X size/trainer/extent/interaction cases through same ordinary comparator | Executed; current required route passed; see `evidence/verify-2026-11-01/` |
| 02-05/2 | 5 | CORE-03/08, REAL-01 | Required complete307-case matrix with every relevant partition accounted for | Executed; 307/307 cases passed in the current required route; see `evidence/verify-2026-11-01/` |
| 02-06/1 | 6 | CORE-03/08, CONF-02, REAL-01 | Required21 allocation layouts/all observed failure ordinals and separate unchanged-executable positives/replacement/reset | Executed; current required route passed; see `evidence/verify-2026-11-01/` |
| 02-06/2 | 6 | CORE-03/08, REAL-01 | Normal tracer pass; wrong literal status and real subject-only guest advance fail ordinary comparisons with exact diagnostics | Executed; calibrated controls passed in the current required route; see `evidence/verify-2026-11-01/` |
| 02-07/1 | 7 | CORE-03/08, REAL-01 | Same verified dependency compiled into isolated test-only core/CPU and linked to corpus | Executed; current instrumentation scope passed; see `evidence/verify-2026-11-01/` |
| 02-07/2 | 7 | CORE-03/08, REAL-01 | Required actual compiler/link/symbol evidence plus missing-flag/CPU/contamination controls | Executed; current instrumentation and fail-closed controls passed; see `evidence/verify-2026-11-01/` |
| 02-08/1 | 8 | CORE-03/08, REAL-01 | Seven focused installed refusals+replacement, nonempty media and three-frame proof in existing isolated relocation/save route | Executed; installed load-refusal consumer passed in the current route; see `evidence/verify-2026-11-01/` |
| 02-08/2 | 8 | CORE-03/08, CONF-02, REAL-01 | Distinct installed-load row; missing/wrong focused report controls, current identities and measured route cost | Executed; current required-result controls and 22/22 rows passed; see `evidence/verify-2026-11-01/` |
| 02-08/3 | 8 | All phase IDs | Focused review/fixes; final canonical evidence and append-only partition/source reconciliation | Executed; verifier refresh follows this evidence reconciliation |

All tasks specify automated commands immediately followed by observable `fails_when` conditions. The inherited canonical command is exactly `./scripts/check.sh`. The additional `build/check/nesturbator_load_corpus --layouts` executable is a new build output produced/registered by 02-04 and extended by02-05, not a preexisting tracked source or a mirror edit target. Existing real literal/JAM/load, synthetic pressure/resource, wrong-RGB/conformance, installed save/restart and fail-closed aggregation regressions remain required. No historical plan is re-executed merely because the canonical regression suite runs.

### Fresh spec-less probe reconciliation

| Fresh probe entry | Plan representation | Planned criterion / retained limit |
|---|---|---|
| CORE-03 / unclassified / unresolved at planning time | Explicit flagged assumptions02-04–02-08 | Selected finite matrix/preservation interpretation, all observed failure indices and accountable parser partitions; pending evidence and engineering reconciliation at that stage, never auto-dismissed |
| CORE-08 / boundary | Plain must-have truths02-04 and02-08 | Real zero/near/exact/over spans; INVALID/UNSUPPORTED/LIMIT/RESOURCE; retained work/capacity/overflow regressions |
| CORE-08 / precision | Plain must-have truths02-04 and02-08 | Integer completed frames and separately valid cumulative source ticks; JAM partial time and near-lifetime maxima stay unqualified |
| CONF-02 / concurrency | Plain truth plus unsupported-remainder assumption02-06/02-08 | Synchronous serialized calls, explicit unsupported concurrent capability, sequential instances only; no arbitrary interruption/cancellation guarantee |
| REAL-01 / unclassified / unresolved | Explicit flagged assumptions02-04–02-08 | Exact selected native public source/core/consumer qualification and unchanged known guest fixture; no general gameplay/accuracy/board/platform promise |

Five probe entries are preserved: three have explicit defensible criteria, two unclassified entries remain flagged unresolved until engineering/verifier reconciliation. No SPEC exists. Two-stage prohibition recall retained only bespoke evidence-transparency and preserved-authority constraints as descriptor-less flagged items in02-04/02-08. Routine buffer/resource correctness and generic security are referred to the per-plan STRIDE registers, not duplicated as values prohibitions. No user-dependent product test is invented.

Parser internal instrumentation is not established by historical owned-target flags. Plan 02-07 requires a separate noninstalled exact-pin core/CPU and actual per-unit flag evidence, with normal installed archives/links checked separately. If its isolated-build contingency occurs, record the concrete failure and parser instrumentation as unestablished; a missing required scope gate remains failed/open, and functional passes do not become memory-safety proof.

### Planning gates and closure authority

Level0 internal discovery used current tracked implementation and the verified acquired public exact pin; `--gaps` skipped new research and preserved original02-RESEARCH.md. Current findings supplement it. Graph context is disabled. Estimate calibration factor0.5/sample_count5/confidence`med` was applied to each new plan. The fresh API detector returned detected:true from scope wording; [COVERAGE.md](COVERAGE.md) explains no new external integration and preserves the historical implemented interface. The parent's assumption-delta scan returned detected:false; no new architecture checkpoint is invented. No ORM/schema path, registry package install, UI task or new one-way decision is in scope.

Only planning/schema/structure/path/diff checks establish this plan set's integrity. No runtime count/identity/timing result is asserted here. CORE-03 stays unchecked until all relevant classes, preservation assertions, calibrated controls, required instrumentation/installed evidence and final verification actually pass. Shared source/docs fixes finish before any separately authorized Phase 01/03/04 verifier refresh. The spent hosted allowance, existing upstream/sibling stops and phase boundary remain intact.

## 02-08 execution reconciliation — 2026-11-01

The planning-only task rows above are retained as historical planning state.
Plans 02-08 Tasks 1 and 2 executed and committed; Task 3 records this
append-only evidence reconciliation. The canonical route for the completed
Task 2 implementation passed 19/19 required CTests and 21/21 required rows
(19 CTests plus distinct installed save/restart and installed load/refusal
rows). The final post-documentation rerun is recorded in the current
`build/check/verification-identity.txt`, `required-results.tsv`,
`ctest-output.log`, `ctest-results.junit.xml`, `instrumentation-scope.txt`,
and relocation report. The identity includes per-stage elapsed seconds and
source/core/corpus/instrumentation/installed artifact references and digests.

| Executed obligation | Actual evidence and result |
|---|---|
| A/H request, configuration, record, real extent, magic, and header admission | `ctest-output.log#nesturbator_load_corpus`: 66 cases passed their independent literal status and assigned preservation/classification behavior. |
| S size encodings, B board/submapper geometry, R RAM/battery, I legacy implied RAM, E payload/trainer extents, X interactions | Same corpus marker: all 307 manifest cases executed with `executed=307/expected=307`; current case records include expected/actual status, history, digest, and observation result. See `02-LOAD-MATRIX.md` for exact IDs and the partition accountability map. |
| F01–F21 candidate allocation classes | `ctest-output.log#nesturbator_load_allocations`: 21/21 layouts, all observed ordinals, unloaded and loaded histories, balanced ownership. |
| P01–P05 separate executable positives | `ctest-output.log#nesturbator_load_positives`: default/explicit configuration, existing NROM session, replacement/reset, retained JAM regression, and known trainer executable fixture pass as assigned. |
| C01/C02 calibrated controls | `ctest-output.log#nesturbator_load_oracle_controls`: normal counterpart passes; wrong status produces ordinary mismatch; subject-only advance is caught by immediate media mismatch at offset zero. |
| T-02-18 installed refusal proof | Relocation report: isolated installed load child exits zero with its exact assertion marker; seven selected refusals plus P03 replacement, full immediate media comparison, and three continuation frames. |
| T-02-19 distinct aggregation proof | `ctest-output.log#required_result_controls`: missing marker, nonzero, timeout, cancellation, save-only, and unknown consumer controls fail closed; complete report proves two distinct consumer rows. |
| T-02-SC exact pin/artifact scope | `ctest-output.log#instrumentation_scope` and `instrumentation-scope.txt`: 22/22 actual per-unit flag records, exact pinned core including `cartridge.c` and CPU object, both libfuturo units and corpus consumer; normal installed archives and downstream link remain free of sanitizer-runtime requirements. |

The load corpus identities derive from recipe `lf-load-matrix-1`, independent
literal descriptors, generator overrides, actual extents, assigned histories,
and content digests. It distinguishes unloaded plus battery-backed refusal
histories from classification-only successful load/destroy cases. The selected
largest span is 67,108,865 bytes; test-owned live storage remains bounded at
96 MiB/128 entries, per-candidate request at 8 MiB, allocation ordinals at 32,
and the source CTest at 180 seconds. Twenty-one observed layout classes have
complete ordinal coverage. The 8192-byte battery image is compared in full
immediately after refusal and before three matched continuation frames in
the preservation cases and installed selected cases.

Instrumentation succeeded; the isolated-build contingency did not occur, so
there is no D-09 fallback failure to record. This remains selected-profile
compiler evidence, not a memory-safety certification. Board-policy rejections
can precede payload-extent checks on this exact pin. Encodings beyond the
64-bit representation, accepted size-addition overflow after board admission,
32-bit behavior, near-lifetime frame maxima, partial-JAM timing, concurrent
use, and cancellation remain unreachable or unqualified as described by the
matrix and profile. Historical entries that said there was no CONTEXT, only a
probe, or no media evidence describe their original planning date; D-01–D-12
and the later public battery/media observations supersede those assumptions.

At planning close, CORE-03 and REAL-01 still awaited verifier reconciliation
of the selected native evidence and residual source partitions. The 307-case
count alone did not close CORE-03. Hosted current-profile evidence remained
unsupported; no authority was renewed. The verifier closure below supersedes
that historical status for the accepted finite Phase 02 scope.

## Current-source verification refresh — 2026-11-01

The canonical `./scripts/check.sh` passed on the selected macOS 26.6.2 arm64
profile at source commit `e23ed6f7b078fc1b0bb104390b115bea78bfd4bb`, with the
pinned Nesturbulator source at `2338608ab184f040620a30d17756f5e06a42d4e3`.
All 20 required CTests and 22 required result rows passed, including the 307
fixed corpus cases, 21 allocation layouts, parser instrumentation controls,
both installed-consumer proofs, and the supplemental I04-01 case. The hosted
current-profile row remains unsupported and was not run. These are the current
selected-profile checks. The verifier's source-partition reconciliation below
determines CORE-03 coverage within its accepted finite scope.

Durable route evidence is preserved in
[`evidence/verify-2026-11-01`](evidence/verify-2026-11-01): the verification
identity, CTest inventory/JUnit/log, required-result rows, instrumentation
scope, corpus manifest, and relocation report. All 28 structured coverage
entries from plans 02-01–02-08 are agent-verifiable and were recorded as
automated UAT; no user-run check was assigned. The final verifier reconciled
the finite CORE-03 acceptance boundary; no manual-only verification remains.

## Validation Audit 2026-11-01

| Metric | Count |
|---|---|
| Gaps found | 1 |
| Resolved | 1 |
| Escalated | 1 |

## Gap-closure execution reconciliation — 2026-11-01

The validation audit identified a concrete missing parser partition: iNES v1
with mapper 1, 32 KiB PRG, and zero CHR-ROM banks, which uses implicit CHR RAM.
Task I04-01 now exercises that input through the public consumer using the
existing generated executable battery fixture with its CHR-ROM bank omitted.
The required assertion covers `LF_OK`, active-load metadata, caller-buffer
independence, balanced cleanup, and three continuation frames against the
existing literal save-media oracle.

| Requirement / task | Required automated check | Observable result | Status |
|---|---|---|---|
| CORE-03 / I04-01 | `build/check/nesturbator_load_corpus --ines-legacy-chr-ram` and `./scripts/check.sh` | Public iNES v1 implicit-CHR-RAM load succeeds; three expected continuation frames and save-media checks pass | Pass — final route: 20/20 CTests and 22/22 required result rows, including both relocated installed-consumer journeys |

At the time of this gap-closure audit, I04-01 closed the identified missing
test, but the CORE-03 acceptance boundary still awaited verifier reconciliation.
The 307-case count was not treated as proof of completeness, and no further
finite missing behavior was identified. This was an engineering review item,
not a manual-only test or accepted risk. The final verifier decision below
supersedes that pending status. Hosted CI, hardware, and upstream or
sibling-repository runs remain unperformed.

## Final verifier closure — 2026-11-01

The subsequent Phase 02 verifier reviewed the exact selected parser against
the accepted finite partition contract, the 307-case matrix, supplemental
I04-01 case, all observed allocation layouts, same-history preservation
assertions, and current installed-consumer evidence. It found no concrete
relevant parser partition left unclassified within that accepted scope, so
CORE-03 is covered for Phase 02. This decision is limited to the selected
exact pin and local macOS arm64 profile; the finite corpus does not establish
exhaustive parser safety, and other targets, hosted CI, and hardware remain
unqualified.

All 28 structured plan coverage entries have passing route evidence,
with no user-run checks assigned. The source route used by that verifier passed
20 CTests and 22 required result rows at source
`e23ed6f7b078fc1b0bb104390b115bea78bfd4bb`.
Accordingly `nyquist_compliant: true` records automated coverage within the
accepted phase scope; it does not widen the claims above.

## Current-source verification refresh — 2026-11-02

The final canonical route `libfuturo-relocate.lVXlbr` passed `./scripts/check.sh`
on the selected macOS 26.6.2 arm64 profile. Its identity records source commit
`c4d908401ba4b89471812c8edb9e80dff44fd3ff` and a dirty worktree. All 20 CTests
and 22 required result rows passed, including both installed-consumer proofs.
The instrumentation-scope check passed 10 negative controls and recorded 22/22
actual compile-flag records; normal installed archives and links remain free of
sanitizer runtime requirements. The hosted current-profile row remains
unsupported and was not run.

The identity, inventory, JUnit, CTest log/process facts, required-result rows,
instrumentation report, and relocation report are preserved in
[`evidence/verify-2026-11-02`](evidence/verify-2026-11-02). This refresh updates
the selected local evidence only. CORE-03 remains limited to the accepted
finite exact-pin parser partition and preservation scope, not exhaustive parser
safety.

## Validation Audit 2026-11-01

| Metric | Count |
|---|---|
| Gaps found | 1 |
| Resolved | 1 |
| Escalated | 0 |

---
phase: 02-real-core-session-and-defined-failures
verified: 2026-11-02T02:01:20Z
status: passed
score: 19/19 consolidated must-have groups verified
covered_files:
  - .github/workflows/native.yml
  - .planning/phases/02-real-core-session-and-defined-failures/02-01-PLAN.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-01-SUMMARY.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-02-PLAN.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-02-SUMMARY.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-03-PLAN.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-03-SUMMARY.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-04-PLAN.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-04-SUMMARY.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-05-PLAN.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-05-SUMMARY.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-06-PLAN.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-06-SUMMARY.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-07-PLAN.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-07-SUMMARY.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-08-PLAN.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-08-SUMMARY.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-SOURCE-AUDIT.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-UAT.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-VALIDATION.md
  - .planning/phases/02-real-core-session-and-defined-failures/evidence/verify-2026-11-02/ctest-inventory.json
  - .planning/phases/02-real-core-session-and-defined-failures/evidence/verify-2026-11-02/ctest-output.log
  - .planning/phases/02-real-core-session-and-defined-failures/evidence/verify-2026-11-02/ctest-process-facts.txt
  - .planning/phases/02-real-core-session-and-defined-failures/evidence/verify-2026-11-02/ctest-results.junit.xml
  - .planning/phases/02-real-core-session-and-defined-failures/evidence/verify-2026-11-02/instrumentation-scope.txt
  - .planning/phases/02-real-core-session-and-defined-failures/evidence/verify-2026-11-02/relocate-libfuturo-relocate.lVXlbr.txt
  - .planning/phases/02-real-core-session-and-defined-failures/evidence/verify-2026-11-02/required-results.tsv
  - .planning/phases/02-real-core-session-and-defined-failures/evidence/verify-2026-11-02/verification-identity.txt
  - CMakeLists.txt
  - README.md
  - cmake/CheckInstrumentationScope.cmake
  - cmake/CheckWorkflow.cmake
  - cmake/ExpectNesturbatorLoadFailure.cmake
  - cmake/ExpectNesturbatorOracleFailure.cmake
  - cmake/NesturbatorInstrumented.cmake
  - cmake/ValidateRequiredResults.cmake
  - docs/contract.md
  - docs/development.md
  - docs/nesturbator-profile.md
  - docs/nesturbator-seams.md
  - docs/synthetic-profile.md
  - include/libfuturo/libfuturo.h
  - scripts/check.sh
  - src/libfuturo_internal.h
  - src/nesturbator_adapter.c
  - src/synthetic.c
  - tests/installed-consumer/CMakeLists.txt
  - tests/installed-consumer/nesturbator_load.c
  - tests/installed-consumer/relocate-consumer.sh
  - tests/nesturbator_load_cases.h
  - tests/nesturbator_load_corpus.c
  - tests/nesturbator_load_support.h
  - tests/nesturbator_session.c
  - tests/synthetic_boundaries.c
covered_digest: "v4:sha256:871bbd00ee84619abf77c4efbc551d8d538d1e607ad231fc697b93c13938f0d4"
behavior_unverified: 0
overrides_applied: 0
unverified_prohibitions: 0
decision_coverage:
  honored: 12
  total: 13
  not_honored: [D-13]
re_verification:
  previous_status: passed
  previous_score: 19/19
  gaps_closed:
    - "Refreshed the supported fingerprint and current source identity against the preserved final 2026-11-02 canonical run."
    - "Reconciled CORE-03 against the exact-pin source map and executed cases; no concrete in-scope parser partition remains unclassified."
  gaps_remaining: []
  regressions: []
---

# Phase 2: Real-Core Session and Defined Failures Verification Report

**Phase Goal:** As a host integrator, I want to run a real NES core through libfuturo, so that I can observe defined failure behavior.
**Verified:** 2026-11-02T02:01:20Z
**Status:** passed
**Re-verification:** Yes — after the current-source evidence refresh and finite exact-pin parser reconciliation.

## User Flow Coverage

The MVP user story is valid. Its outcome is observable for the selected native profile: a host can run a real pinned core and distinguish tested refusal outcomes while checking whether the prior usable session remains usable.

| Step | Expected | Evidence in the codebase | Status |
|---|---|---|---|
| Build and run a public consumer | A host uses only libfuturo's public C boundary to create, load generated content, submit input, advance, read A/V, and close the exact selected core. | tests/nesturbator_session.c, src/nesturbator_adapter.c; exact pin and current source identity `c4d908401ba4b89471812c8edb9e80dff44fd3ff` are recorded in evidence/verify-2026-11-02/verification-identity.txt. The identity marks the worktree dirty. | ✓ VERIFIED |
| Observe a completed real session | The selected profile reports sampled input, complete frame progress, documented RGB24 video and bounded PCM audio with separate guest tick fields. | nesturbator_session passed; preserved marker records 8 frames, 5,718,168 ticks and 799 final samples. The public profile and adapter define result validity. | ✓ VERIFIED |
| Observe defined load failures | Invalid, unsupported, over-limit and injected-resource failures return distinct documented results and preserve the tested prior public history. | Current preserved evidence: 307-case corpus, 21-layout allocation sweep, I04-01, selected installed-consumer refusal path, and literal same-history/media comparisons passed (evidence/verify-2026-11-02/). | ✓ VERIFIED |
| Decide whether the core remains usable | Before continuation, the consumer compares the full battery media and public metadata; then it compares matched continuation frames. | Current source audit, load-corpus CTest records and relocated installed-consumer report. Seven selected refusal cases also pass after installation. | ✓ VERIFIED |

## Goal Achievement

The following 19 consolidated truths cover all five roadmap success criteria and every truth in plans 02-01 through 02-08. Plan references use 02-0N/Tn for the truth's order in that plan's must_haves.truths list. Duplicate statements about serialized use, frame/tick precision, and required-route behavior are grouped where they assert the same observable contract. Plan prohibitions are assessed separately below and do not count as truths.

| # | Consolidated truth | Plan / roadmap coverage | Status | Evidence |
|---|---|---|---|---|
| 1 | A public-only C consumer runs the exact pinned Nesturbulator machine using generated owned content, without private upstream headers or sibling paths. | 02-01/T1,T5; roadmap SC1 | ✓ VERIFIED | Consumer includes include/libfuturo/libfuturo.h; current identity records source `c4d908401ba4b89471812c8edb9e80dff44fd3ff`, dirty worktree, and the exact public Nesturbulator pin. |
| 2 | The real profile reports its one-frame quantum, frame-start input, explicit video/audio formats, completed frames and cumulative guest ticks as separate valid fields. | 02-01/T2–T4; 02-02/T6; 02-04/T4; 02-08/T4; roadmap SC2 | ✓ VERIFIED | Public consumer and literal oracle passed; nesturbator_session records the real A/V and progress result. |
| 3 | Tested refused loads and allocation failures preserve the prior usable public session, including immediate full-media equality, metadata, pending input, caller storage, ownership and matched continuation. | 02-02/T1; 02-04/T1; 02-05/T2; 02-06/T1; roadmap SC3 | ✓ VERIFIED | Corpus and allocation tests compare unloaded and battery-backed histories; installed consumer compares all 8192 bytes before three matched frames. |
| 4 | Load admission distinguishes zero, below-limit, exact 64 MiB and over-limit spans; exact-limit content still reaches parser validation. | 02-02/T2; 02-04/T2,T3; roadmap SC3, SC4 | ✓ VERIFIED | Real spans and independently expected statuses are exercised in the required matrix; installed proof includes exact and over-limit cases. |
| 5 | Unknown configuration is LF_UNSUPPORTED; malformed, truncated, unsupported-profile and outside-profile content is LF_INVALID_ARGUMENT; injected allocation refusal is LF_RESOURCE_EXHAUSTED. | 02-02/T3; 02-04/T3; roadmap SC4 | ✓ VERIFIED | Adapter mapping and literal corpus descriptors agree with passing public-boundary observations. |
| 6 | Rejected output capacities and invalid/overflowing stride requests do not advance guest state or modify rejected caller buffers. | 02-02/T4; roadmap SC4 | ✓ VERIFIED | nesturbator_frame_failures and synthetic_boundaries passed canary, status and continuation checks. |
| 7 | JAM is not reported as a completed frame or valid partial A/V/tick measurement, remains halted, and recovers after a successful load; near-lifetime and partial-JAM precision remain unclaimed. | 02-02/T5; 02-04/T4; 02-08/T4; roadmap SC2, SC4 | ✓ VERIFIED | Real frame-failure tests exercise JAM latching and reload recovery; profile docs keep the limits explicit. |
| 8 | Deterministic synthetic cases expose invalid, unsupported, over-limit, capacity, bounded-output and controlled-resource failures without depending on a real game. | 02-03/T1,T2,T3; 02-06/T3; 02-08/T5; roadmap SC5 | ✓ VERIFIED | synthetic_boundaries passed the public-boundary canary, allocation, history and sequential-instance checks. Concurrent use and cancellation stay unsupported. |
| 9 | The real literal-output oracle and load comparator pass their normal controls and reject a deliberately wrong byte, wrong status and subject-only state advance with the intended diagnostics. | 02-03/T4; 02-06/T2 | ✓ VERIFIED | oracle_negative_control, nesturbator_oracle_negative_control and nesturbator_load_oracle_controls passed. |
| 10 | The canonical local route requires the planned proofs and rejects missing, skipped, failed or cancelled evidence. | 02-03/T5; 02-05/T3; 02-08/T2; roadmap SC5 | ✓ VERIFIED | scripts/check.sh, CTest inventory, result validator and aggregation controls are wired; all required rows are present and passed. |
| 11 | The result is scoped to the selected local macOS arm64 profile; no current hosted-profile run or other target qualification is claimed. | 02-03/T6; 02-07/T2; 02-08/T3 | ✓ VERIFIED | Identity names macOS 26.6.2 arm64; hosted_current_profile is explicitly unsupported and was not run. |
| 12 | Every relevant, representable selected-pin parser partition in the finite accepted scope has a source-map entry and independent executable expectation; no concrete in-scope parser partition remains unclassified. | 02-04/T2,T3; 02-05/T1; roadmap SC3, SC4 | ✓ VERIFIED | Reviewed 02-SOURCE-AUDIT.md against 02-LOAD-MATRIX.md and the pinned parser behavior: A/H/S/B/R/I/E/X partitions, including board, size, RAM, trainer and extent interactions; I04-01 fills the identified legacy CHR-RAM gap. The preserved current route passed all 307 matrix cases and the supplemental case. This establishes the finite exact-pin partition/preservation profile only, not exhaustive parser safety. |
| 13 | Classification-only accepted inputs are destroyed without guest advance; guest execution uses known positive fixtures and replacement/reset controls. | 02-05/T2; 02-06/T2 | ✓ VERIFIED | Corpus modes separate classification from positive execution; nesturbator_load_positives passed. |
| 14 | Allocation failures are injected at every observed candidate-load ordinal for all 21 valid layout classes, with balanced ownership and preserved applicable histories. | 02-06/T1; roadmap SC3 | ✓ VERIFIED | nesturbator_load_allocations recorded complete observed ordinals for 21 layouts across unloaded and loaded histories, with balanced cleanup. |
| 15 | The corpus and known positives use the existing C17/CMake/CTest path, without randomized campaigns, new frameworks or a dependency-pin change. | 02-05/T3; 02-06/T2 | ✓ VERIFIED | Current source identity matches the required exact dependency pin; corpus and positive modes are registered in the canonical required CTest route. |
| 16 | The test-only core instruments the exact pinned parser and every linked core unit, including CPU, with actual ASan/UBSan compile records. | 02-07/T1; 02-08/T3 | ✓ VERIFIED | Current instrumentation-scope.txt records 22/22 actual flag rows across 19 core units (including cartridge.c and CPU), two libfuturo units and the corpus consumer. |
| 17 | Installed archives and downstream consumers remain free of test-only sanitizer requirements, and instrumentation checks fail closed on missing or contaminated evidence. | 02-07/T2,T3; 02-08/T2 | ✓ VERIFIED | Current run recorded 10 instrumentation controls; normal archive/link checks and the relocated plain consumer pass without sanitizer runtime requirements. |
| 18 | The relocated installed public consumer proves seven selected load refusals, media preservation and successful replacement without duplicating the entire corpus. | 02-08/T1 | ✓ VERIFIED | Current installed load-refusal proof passed in an isolated consumer process; the preserved relocation report records exit 0 and the assertion marker. |
| 19 | Source, dependency, matrix, artifacts, actual instrumentation scope and measured local route costs are identified before accepting the bounded result. | 02-08/T3 | ✓ VERIFIED | Current verification identity, CTest inventory/JUnit/log/process facts, matrix and source-map records, instrumentation scope, required-results TSV and relocation report are preserved together. |
**Score:** 19/19 consolidated must-have groups verified (0 present, behavior-unverified).

### CORE-03 and REAL-01 probe reconciliation

**CORE-03:** The prior report's failure is closed. The accepted decision D-01 defines broad coverage as a finite reviewable partition set for the exact pinned parser and contract, not as an exhaustive Cartesian product or all conceivable inputs. I traced the selected parser's format identification, header/reserved fields, NES 2 linear and exponent sizes, RAM declarations, accepted boards and refused neighbors, trainer handling, payload extents, and cross-field interactions to the source-backed case groups in the load matrix. The manifest's 307 cases all passed with independent literal status expectations, actual legal spans and public postconditions; the separately required I04-01 implicit CHR-RAM case passed; all 21 observed allocation layouts and ordinals passed. D-13's condition is met: this review found no concrete relevant selected-profile parser partition left unaccounted for, so another plan is not warranted.

This verifier addresses D-13 by reconciling the current source map and preserved final run against the selected-pin partitions; it does not close CORE-03 from the case count alone. No concrete relevant partition remains unclassified in the accepted finite profile, so no additional plan is indicated. This does not establish exhaustive parser safety. The matrix documents exclusions and unreachable selected-profile branches, and instrumentation is selected-pin local evidence rather than certification. `REQUIREMENTS.md` marks CORE-03 complete only for this finite exact-pin scope; exhaustive parser safety remains unqualified.

**REAL-01:** Verified at the exact pinned native public-consumer boundary. Current evidence records the source revision, real session, literal A/V checks, installed-consumer flow and isolated downstream artifacts. This does not qualify gameplay accuracy, all boards, other targets or platforms. The hosted current-profile row was unsupported and not run.

### Deferred Items

None. Later phases 3 and 4 address save recovery and installed-consumer reproducibility, not a missing Phase 02 parser partition. No identified Phase 02 gap is deferred.

## Required Artifacts

GSD's artifact verifier passed all 19 plan-declared artifact checks across plans 02-01–02-08. Wiring was separately checked against source and build registration.

| Artifact | Expected | Status | Details |
|---|---|---|---|
| tests/nesturbator_session.c | Real public C session and failure consumer | ✓ VERIFIED | Runs the generated session, literal output oracle and named refusal/frame paths. |
| src/nesturbator_adapter.c | Thin pinned-core adapter | ✓ VERIFIED | Applies request/extent gates, calls the public dependency API, stages output and publishes completed results. |
| src/libfuturo_internal.h | Private backend contract | ✓ VERIFIED | Internal declarations; not included by the public consumer. |
| docs/nesturbator-profile.md | Selected profile contract | ✓ VERIFIED | Records actual formats, limits, ownership and unsupported behavior. |
| docs/contract.md | Shared native boundary obligations | ✓ VERIFIED | Defines the span/lifetime, load-state, progress and error obligations shared with the selected profile. |
| cmake/ExpectNesturbatorOracleFailure.cmake | Real wrong-output calibration | ✓ VERIFIED | Requires normal success and the exact intended mismatch on the wrong literal. |
| scripts/check.sh | Canonical required local route | ✓ VERIFIED | Enforces inventory, markers and distinct required proofs. |
| tests/synthetic_boundaries.c | Synthetic public failure cases | ✓ VERIFIED | Status, capacity, pressure, allocation and continuation checks are registered. |
| tests/nesturbator_load_corpus.c | Required public parser/load corpus | ✓ VERIFIED | Executes fixed descriptors, refusal postconditions and supplemental modes. |
| tests/nesturbator_load_cases.h | Independent literal case descriptors | ✓ VERIFIED | Stable case IDs and expected status values feed the corpus. |
| tests/nesturbator_load_support.h | Bounded generator/observation helpers | ✓ VERIFIED | Owns lawful spans, tracking and public-observation support. |
| cmake/ExpectNesturbatorLoadFailure.cmake | Load comparator calibration | ✓ VERIFIED | Separately checks normal, wrong-status and subject-only divergence results. |
| cmake/NesturbatorInstrumented.cmake | Private instrumented exact-pin target | ✓ VERIFIED | Includes parser and CPU objects; not installed/exported. |
| cmake/CheckInstrumentationScope.cmake | Actual instrumentation/artifact checks | ✓ VERIFIED | Validates compile records and sanitizer-free ordinary artifacts. |
| tests/installed-consumer/nesturbator_load.c | Installed public refusal/replacement consumer | ✓ VERIFIED | Exercises seven focused refusals and the preservation/replacement outcome. |
| cmake/ValidateRequiredResults.cmake | Fail-closed result aggregation | ✓ VERIFIED | Checks distinct installed rows and missing/invalid report controls. |
| docs/development.md | Reproduction and scope documentation | ✓ VERIFIED | Documents the finite corpus, exact profile, instrumentation and local bounds. |

## Key Link Verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| tests/nesturbator_session.c | include/libfuturo/libfuturo.h | Public create/load/input/advance/destroy calls | ✓ WIRED | Complete host flow executes through the public header. |
| src/synthetic.c | src/nesturbator_adapter.c | lf_load/lf_advance backend dispatch | ✓ WIRED | Public host calls reach the exact-pin implementation. |
| src/nesturbator_adapter.c | nesturbator::nesturbator | CMake link and public core calls | ✓ WIRED | Production and test targets use the selected dependency; the installed consumer uses exported targets. |
| tests/nesturbator_load_cases.h | tests/nesturbator_load_corpus.c | Literal IDs/statuses consumed by comparator | ✓ WIRED | Executed records and the fail-closed manifest account for each specified case. |
| scripts/check.sh | Required CTest and installed-consumer rows | Build, CTest result inspection and distinct markers | ✓ WIRED | The current required inventory includes all 20 CTests and two installed proofs. |
| cmake/NesturbatorInstrumented.cmake | Exact-pin parser/CPU objects | Noninstalled target and compile flags | ✓ WIRED | Scope report records actual unit-level compile flags, not runtime linkage alone. |
| tests/installed-consumer/relocate-consumer.sh | Installed load consumer and result validator | Copy-before-isolation, installed link, bounded child result | ✓ WIRED | The preserved relocation report has the required public-consumer marker and exit 0. |

The generic key-link helper cannot infer several function-name/target-name edges, so those were verified by direct source, CMake, test-registration and executed-result inspection.

## Data-Flow Trace (Level 4)

| Artifact | Data | Source | Produces real data | Status |
|---|---|---|---|---|
| src/nesturbator_adapter.c | RGB24 video and PCM samples | Pinned core fills adapter-owned frame/audio scratch; adapter copies only completed output to caller buffers | Yes | ✓ FLOWING |
| src/nesturbator_adapter.c | Guest frame/tick progress | Pinned core run result and checked cumulative counters | Yes | ✓ FLOWING |
| tests/nesturbator_load_corpus.c | Actual load status and refusal observations | Public lf_load result, copied media/profile/load metadata and matched continuation | Yes | ✓ FLOWING |
| tests/synthetic_boundaries.c | Synthetic boundary outputs and state | Project synthetic backend with literal test expectations | Yes, deterministic test data | ✓ FLOWING |

No rendered UI or database path is part of this native-library phase.

## Behavioral Spot-Checks

These results are from the preserved final `./scripts/check.sh` route identified as source commit `c4d908401ba4b89471812c8edb9e80dff44fd3ff` with a dirty worktree, on macOS 26.6.2 arm64. The run passed after the last source change. The hosted allowance was not used.

| Behavior | Evidence | Result | Status |
|---|---|---|---|
| Required test inventory | evidence/verify-2026-11-02/ctest-results.junit.xml and required-results.tsv | 20/20 CTests passed, zero failures/skips; 22/22 required rows passed | ✓ PASS |
| Real session and A/V oracle | evidence/verify-2026-11-02/ctest-output.log#nesturbator_session | Exact pin; 8 frames, 5,718,168 ticks and 799 final samples | ✓ PASS |
| Fixed parser corpus and supplement | evidence/verify-2026-11-02/ctest-output.log#nesturbator_load_corpus, #nesturbator_ines_legacy_chr_ram | 307/307 fixed cases plus I04-01 passed | ✓ PASS |
| Allocation and comparator controls | evidence/verify-2026-11-02/ctest-output.log#nesturbator_load_allocations, #nesturbator_load_oracle_controls | All 21 layouts/observed ordinals and intended negative controls passed | ✓ PASS |
| Instrumentation scope | evidence/verify-2026-11-02/ctest-output.log#instrumentation_scope and instrumentation-scope.txt | 10 instrumentation controls; 22/22 compile records; parser and CPU included; ordinary installed archives sanitizer-free | ✓ PASS |
| Installed consumer proofs | evidence/verify-2026-11-02/required-results.tsv and relocate-libfuturo-relocate.lVXlbr.txt | Save/restart and load-refusal are separate required rows; both passed | ✓ PASS |
| Automated coverage ledger | 02-UAT.md | 28/28 rows passed; no user-run UAT row was assigned | ✓ PASS |

## Probe Execution

No phase-declared scripts/*/tests/probe-*.sh path is present and this is not a tooling/migration phase. The registered nesturbator_probe lifecycle CTest is included in the canonical route and passed; it is not used as evidence for the real session, which is covered by separate session and failure tests.

## Test Quality Audit

| Check | Result | Evidence |
|---|---|---|
| Disabled/skipped test patterns | None found | Requirement-linked C tests contain no disabled test markers; JUnit reports 0 disabled and 0 skipped. |
| Expected-value provenance | Independent literal expectations | Load statuses and case IDs are defined in tests/nesturbator_load_cases.h; RGB/audio/save expectations are literal test oracles, not captured from the core under test. |
| Fixture generation | Not circular | Test code emits generated cartridge bytes only as requested fixture/input data; the generated bytes do not populate expected results. |
| Assertion strength | Behavioral | Public outcomes include exact statuses, full media bytes, same-history continuation, caller-buffer canaries, literal A/V and intended negative-control diagnostics. |

## Requirements Coverage

| Requirement | Source plans | Description | Status | Evidence |
|---|---|---|---|---|
| CORE-03 | 02-01, 02-02, 02-04–02-08 | Bounded load/configuration and preservation after refused validation/allocation | ✓ SATISFIED only for the accepted finite exact-pin parser partition/preservation profile | Current source partitions reconciled against the preserved 307-case matrix, supplemental I04-01 and all 21 allocation layouts. No concrete in-scope partition remains unclassified; this is not exhaustive parser safety. |
| CORE-08 | 02-01–02-08 | Distinct results/effects without partial work reported as success | ✓ SATISFIED for the documented profile | Real and synthetic status, capacity, resource and JAM checks passed; near-lifetime counters and partial-JAM timing stay unqualified. |
| CONF-02 | 02-03, 02-06, 02-08 | Deterministic synthetic failure cases through the public boundary | ✓ SATISFIED | Required synthetic checks pass; calls are synchronous/serialized and concurrency/cancellation remain unsupported. |
| REAL-01 | 02-01–02-08 | Exact public Nesturbulator pin through thin adapter and host consumer | ✓ SATISFIED for the selected local profile | Real session, literal oracle, corpus and installed-consumer proofs pass on macOS arm64; no broad accuracy or platform claim. |

No additional Phase 02 requirement mapping is orphaned. The supported phase-completion transition has marked CORE-03 complete in `REQUIREMENTS.md`, matching the source/evidence review's resolution for the accepted finite exact-pin scope.

## Security Scope

The current phase security record closes T-02-01 through T-02-19 plus T-02-SC at the configured ASVS Level 1 review scope. T-02-03 remains the accepted trusted in-process risk: a core fault can affect its host, and the evidence does not establish crash containment or certification.

## Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|---|---:|---|---|---|

No actual TODO/FIXME/TBD/XXX markers or stubs were found in the phase-modified implementation files. Grep hits for return-NULL are deliberate allocation failure, lookup miss or cleanup branches; .XXXXXX strings are mktemp templates. No disabled/skipped required tests were found, and the current preserved JUnit reports zero disabled and skipped tests.

## Human Verification Required

None. All 28 UAT rows are automated and passed. The maintainer explicitly resolved the five plan-level judgment checkpoints during conversational verification on 2026-11-01; each plan records `status: resolved` and `verification: judgment`. The accepted scope remains the exact pinned public consumer and selected local macOS arm64 profile, without independent accuracy, crash-containment, exact partial-JAM timing, hidden-state equality, general compatibility, or hosted qualification claims. Phase 03 had already completed according to existing project records; this Phase 02 closeout did not enter Phase 03 to resolve the Phase 02 gap.

## Gaps Summary

No implementation or coverage gap remains in the accepted Phase 02 scope. The prior CORE-03 gap is closed by source-map reconciliation and current finite execution evidence, not by the 307-case count alone. The maintainer has resolved the five qualitative plan prohibitions. The hosted current-profile row remains unsupported and unrun; no hosted allowance was renewed.

### Decision Coverage

1 decision(s) not found in shipped artifacts:

- **D-13** (Post-execution CORE-03 reconciliation): Refresh Phase 02 goal verification against the completed gap-closure evidence before planning any more cases. The existing 02-VERIFICATION.md is dated 18:06 UTC and predates plans 02-04–02-08; its statement that no broader corpus exists does not evaluate the later 307-case matrix, allocation sweep, instrumentation evidence or installed-consumer proof. Do not close CORE-03 from the case count alone: the parent verifier must reconcile the remaining CORE-03 and REAL-01 unclassified probes against the exact-pin source map and executed evidence. Keep CORE-03 pending until that review resolves it. Create another plan only if the current verifier identifies a concrete, relevant parser partition that remains uncovered; discuss that specific gap before planning. No fuzz campaign or requirement-scope revision is selected.

The non-blocking decision-coverage query still reports D-13 as not found in shipped artifacts (12/13 honored; blocking=false). This report records the requested reconciliation: it reviewed the current source map and preserved route rather than relying on case count alone, found no concrete relevant selected-profile partition left uncovered, and therefore recommends no new plan or fuzz campaign. CORE-03 is resolved only for the accepted finite exact-pin parser partition/preservation profile.

---

_Verified: 2026-11-02T02:01:20Z_
_Verifier: the agent (gsd-verifier)_

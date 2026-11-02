---
phase: 02-real-core-session-and-defined-failures
plan: "08"
subsystem: testing
tags: [cmake, nesturbator, installed-consumer, load-validation, evidence]

requires:
  - phase: 02-07
    provides:
      - Exact-pin parser instrumentation and required per-unit flag evidence
      - Fixed load matrix, allocation, positive, and calibrated-control results
provides:
  - Seven focused load refusals and replacement/reset checked through relocated installed public artifacts
  - Distinct required-result proof for installed load/refusal alongside save/restart
  - Current partition/source reconciliation with a measured local route identity
affects: [02-VERIFICATION, CORE-03, CORE-08, CONF-02, REAL-01]

actuals:
  tokens: 23452.25
  tasks: 3
  commits: 5
plan_head_before: a595eed6ef424e0bc17b8b8ad87fb46ab0764ced
plan_head_after: e5bd42e3aab2514a51946ae17b3f0ef181e8b6ea

tech-stack:
  added: []
  patterns:
    - Separate installed-consumer proof rows dispatch by exact consumer name and require distinct evidence.
    - Load refusals compare complete media and session observations before matched continuation frames.
    - Current execution evidence is appended without rewriting historical validation/source-audit records.

key-files:
  created:
    - tests/installed-consumer/nesturbator_load.c
  modified:
    - tests/installed-consumer/CMakeLists.txt
    - tests/installed-consumer/relocate-consumer.sh
    - CMakeLists.txt
    - scripts/check.sh
    - cmake/ValidateRequiredResults.cmake
    - docs/nesturbator-profile.md
    - docs/nesturbator-seams.md
    - docs/development.md
    - .planning/phases/02-real-core-session-and-defined-failures/02-VALIDATION.md
    - .planning/phases/02-real-core-session-and-defined-failures/02-SOURCE-AUDIT.md

key-decisions:
  - "Keep installed load/refusal and installed save/restart as distinct required results; neither proof substitutes for the other."
  - "Treat the 307 cases and 21 allocation layouts as finite selected-pin evidence; the plan left CORE-03 for verifier reconciliation, which later accepted the finite exact-pin scope without claiming exhaustive parser safety."
  - "Keep ASan/UBSan parser instrumentation in private test targets and keep ordinary installed artifacts sanitizer-runtime-free."
  - "Preserve serialized synchronous operation limits and the separate unsupported concurrent/cancellation domains."

patterns-established:
  - "A relocation report records a load proof only after the isolated child exits zero and emits its exact assertion-complete marker."
  - "The required-result validator checks exact proof type, child outcome, isolation, elapsed value, and installed artifact identities."

requirements-completed:
  - CORE-03
  - CORE-08
  - CONF-02
  - REAL-01
requirements-pending: []

coverage:
  - id: D1
    description: "The fixed selected-pin load matrix, allocation layouts, executable positives, and calibrated controls have passing evidence; the finite corpus does not itself close CORE-03."
    requirement: CORE-08
    verification:
      - kind: integration
        ref: "build/check/ctest-results.junit.xml#nesturbator_load_corpus; build/check/ctest-output.log"
        status: pass
      - kind: integration
        ref: "build/check/ctest-results.junit.xml#nesturbator_load_allocations; #nesturbator_load_positives; #nesturbator_load_oracle_controls"
        status: pass
    human_judgment: false
  - id: D2
    description: "The relocated installed public consumer checks seven selected refusals, immediate full-media preservation, three matched continuation frames, and P03 replacement/reset."
    requirement: REAL-01
    verification:
      - kind: integration
        ref: "build/check/required-results.tsv#installed_consumer_load_refusal; build/check/relocation-reports/relocate-libfuturo-relocate.vfvy6W.txt"
        status: pass
    human_judgment: false
  - id: D3
    description: "The required route retains serialized synchronous contract checks, separately proven installed rows, actual instrumentation scope, and fail-closed result controls."
    requirement: CONF-02
    verification:
      - kind: integration
        ref: "build/check/ctest-results.junit.xml#contract_traceability; #required_result_controls; #instrumentation_scope"
        status: pass
      - kind: integration
        ref: "build/check/required-results.tsv"
        status: pass
    human_judgment: false
  - id: D4
    description: "The plan retained CORE-03 as pending until parent verification; the current verifier closes it for the accepted finite exact-pin partition and preservation scope, without claiming exhaustive parser safety."
    requirement: CORE-03
    verification:
      - kind: other
        ref: ".planning/phases/02-real-core-session-and-defined-failures/02-VERIFICATION.md#requirements-coverage"
        status: pass
      - kind: integration
        ref: ".planning/phases/02-real-core-session-and-defined-failures/evidence/verify-2026-11-02/verification-identity.txt"
        status: pass
    human_judgment: false

duration: 38min
completed: 2026-11-01
status: complete
---

# Phase 02 Plan 08: Installed Load Refusal and Evidence Reconciliation Summary

**Seven selected load refusals and replacement/reset pass through relocated installed artifacts, and the parent verifier closes CORE-03 for the accepted finite scope without claiming exhaustive parser safety.**

## Performance

- **Duration:** 38 min
- **Started:** 2026-11-01T20:41:22Z
- **Completed:** 2026-11-01T21:18:56Z
- **Tasks:** 3
- **Files modified:** 11

## Accomplishments

- Added a sanitizer-free C17 installed consumer that checks seven literal refusal statuses unloaded and after a battery-backed three-frame history, compares all 8192 media bytes immediately before continuation, checks three matched continuation frames, and verifies replacement/reset against a fresh reference.
- Added a distinct required `installed_consumer_load_refusal` result with exact consumer dispatch and fail-closed controls for a missing marker, nonzero child, timeout, cancellation, save-only proof, and unknown consumer name.
- Recorded actual configure/build/CTest/corpus/allocation/control/instrumentation/relocation/load-child elapsed values and current source, core, corpus, instrumentation, and installed artifact evidence.
- Reconciled the A/H/S/B/R/I/E/X source partitions, 21 allocation layouts, separate positives, negative controls, instrumentation units, installed artifacts, and historical assumptions in append-only validation/source-audit sections.
- At plan close, kept CORE-03 and REAL-01's probes flagged for parent review; the later verifier reconciled CORE-03 for the accepted finite scope.

## Task Commits

1. **Task 1 RED:** `14bae02` — installed consumer refusal assertion.
2. **Task 1 GREEN:** `3c31aa5` — installed refusal and replacement checks.
3. **Task 2 RED:** `e6bad63` — distinct installed consumer proof controls.
4. **Task 2 GREEN:** `03ea253` — required distinct installed load evidence.
5. **Task 3:** `e5bd42e` — reconcile parser and installed evidence.

The separate plan-metadata commit records this SUMMARY and sequential state/roadmap updates.

## Final Canonical Route

`./scripts/check.sh` exited 0 on macOS 26.6.2 arm64 with Apple Clang 21.0.0.21000101, CMake/CTest 4.4.3, SDK 26.5, Debug, and Nesturbulator source commit `2338608ab184f040620a30d17756f5e06a42d4e3`.

- 19/19 required CTests passed; the required-result validator reported 21/21 rows passed (19 CTests, installed save/restart, installed load/refusal). The hosted current-profile row remains unsupported.
- The corpus marker reports `executed=307/expected=307`, full immediate media checks, and three continuation frames. Allocation coverage reports 21 layouts, complete observed ordinals in unloaded and loaded histories, and balanced ownership.
- Separate default/explicit configuration, replacement/reset, and trainer positives passed. Both negative controls passed by detecting the ordinary wrong-status mismatch and subject-only media divergence at byte offset 0.
- The installed load child exited 0, emitted its exact `refusals=7 replacement=reset continuation-frames=3 result=pass` marker, and passed checkout/build/staging isolation checks.
- Instrumentation scope passed with 22/22 actual flag records: 19 exact-pin core units (including `cartridge.c` and CPU), two libfuturo units, and the corpus consumer. Normal installed archives and the downstream installed link require no sanitizer runtime.

The selected measured route identity is `libfuturo-relocate.9Wmtaq` (source commit `e5bd42e3aab2514a51946ae17b3f0ef181e8b6ea`, worktree dirty because summary/state/roadmap progress metadata was pending during the route; the reviewed product and phase evidence docs were already committed). Identity SHA-256 is `0bc1d3fa9ea057be052aaba1c2aafa2445c37a7951e4335eba5556b0402d3792`; CTest log/JUnit/inventory hashes are `c23132908c9eea18342ca8657f19f0e1d621342cd70b349368375d2bee165226`, `5b5d454a103aac6acbf206354ad03e66aaaf64c8dffa7158f7e3f238b59f0622`, and `44d659f8fdf943911086d0391777898a12dbe88b0b62151a219c229964b052f6`. Required-results, instrumentation, and relocation report hashes are `269546b88c3cf7a5b26f7f03c507af1fa84e1ad9fefd723daff5e6212dc1ad03`, `fa8ed04564eb4851b3d60b9542b3da0212cf67acd10ea94eb900546a20a29749`, and `ba7af9669228be5d276aa20fc090730291f07442f1c7c366f1014e750bbc5de9`. The installed load executable hash is `2430a45aeb64fa0c07c5e67d9e22d4e64b511adb40089677d9f4f44103db0a67`.

| Route segment | Elapsed seconds |
|---|---:|
| Configure | 1 |
| Required build | 5 |
| CTest total | 61 |
| Load corpus CTest | 42.8727 |
| Allocation CTest | 3.57843 |
| Control CTest | 0.00908146 |
| Instrumentation CTest | 1.75411 |
| Relocation route | 19 |
| Installed load-refusal child | 8 |

## TDD Gate Compliance

- **Task 1 RED:** Fresh supported JUnit at `build/check/tdd-red-task1.junit.xml`; `build/check/tdd-red-task1-evidence.json` returned `RED_EVIDENCE_OK`. Semantic inspection confirmed the installed load consumer executed and failed only because the planned assertion-complete marker was absent. Committed as `14bae02` before implementation.
- **Task 1 GREEN:** Isolated relocated installed consumer passed with the exact refusal/replacement marker, and the canonical route passed before commit `3c31aa5`.
- **Task 2 RED:** Fresh supported JUnit at `build/check/tdd-red-task2.junit.xml`; `build/check/tdd-red-task2-evidence.json` returned `RED_EVIDENCE_OK`. Semantic inspection confirmed the old generic consumer proof accepted save-only evidence for a load row. Committed as `e6bad63` before implementation.
- **Task 2 GREEN:** Fail-closed controls and the canonical route passed with distinct save/load rows before commit `03ea253`.

## Source Partition and Evidence Reconciliation

The current [load matrix](02-LOAD-MATRIX.md) remains the finite source of truth: 61 descriptors expand to 307 cases. The current corpus, allocation, positive, oracle-control, instrumentation, and installed results are mapped to source partitions in [02-SOURCE-AUDIT.md](02-SOURCE-AUDIT.md#02-08-actual-source-evidence-reconciliation); the execution state and historical planning distinction are recorded in [02-VALIDATION.md](02-VALIDATION.md#02-08-execution-reconciliation-2026-11-01).

Unrepresentable 64-bit exponent-width values and post-board size additions beyond accepted bounds remain selected-profile unreachable reasons; 32-bit behavior is unqualified. Board rejection may precede extent checks. Near-lifetime frame maxima, partial-JAM timing, concurrent operation, cancellation, broader gameplay/accuracy, hardware/browser/other-target qualification, hosted CI, stronger durability, hidden-state equality, and crash containment remain unsupported claims. No D-09 fallback occurred. No stubs, skipped tests, or unrun required checks remain in this plan.

At plan close, CORE-03 and REAL-01 still awaited parent-verifier reconciliation; the finite corpus count alone did not close CORE-03. The subsequent verifier closed CORE-03 for the accepted finite exact-pin scope and REAL-01 for the selected pin/profile. CORE-08 retains separate integer completed frames and valid cumulative ticks; CONF-02 remains serialized synchronous use with concurrent use/cancellation unsupported. No hosted jobs, sibling/upstream repositories, fuzzing, hardware, or publication were run for this refresh.

## Current-source verification refresh — 2026-11-02

The preserved final `./scripts/check.sh` run is `libfuturo-relocate.lVXlbr`, source identity `c4d908401ba4b89471812c8edb9e80dff44fd3ff` with a dirty worktree, on macOS 26.6.2 arm64. It passed 20/20 CTests and all 22 required result rows; the instrumentation scope reported 10 controls and 22/22 actual compile-flag records. Both installed-consumer proofs passed. The hosted current-profile row remains unsupported and was not run.

Evidence is preserved in [`evidence/verify-2026-11-02`](evidence/verify-2026-11-02): identity, CTest inventory/JUnit/log/process facts, required-result rows, instrumentation report, and relocated consumer report. These results cover the selected exact pin and local profile only. CORE-03 remains a finite partition/preservation claim, not exhaustive parser-safety qualification.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Corrected required-result routing exposed by the first canonical route.**
- **Found during:** Task 2
- **Issue:** An incorrect CMake conditional and a report reader that selected the last generic isolation-stage line could accept or misclassify load proof.
- **Fix:** Dispatched consumer proof by exact name and matched the exact load-refusal isolation line; added distinct negative controls.
- **Files modified:** `cmake/ValidateRequiredResults.cmake`, `tests/installed-consumer/relocate-consumer.sh`
- **Verification:** Missing marker, nonzero, timeout, cancellation, save-only, unknown-consumer controls and final canonical route passed.
- **Committed in:** `03ea253`

**Total deviations:** 1 auto-fixed issue. The fixes correct the planned fail-closed behavior and did not expand scope.

## User Setup Required

None.

## Next Phase Readiness

Plan 02-08 completed with CORE-03 explicitly deferred to parent verification. The current Phase 02 verifier closes it for the accepted finite scope, and the phase is complete in the roadmap. No user setup or further Phase 02 work is required.

---
*Phase: 02-real-core-session-and-defined-failures*
*Completed: 2026-11-01*

## Self-Check: PASSED

- The summary schema is valid and all listed plan artifacts exist.
- All five task commits are reachable from the plan's recorded `plan_head_after`.
- The final canonical route identity, required-result report, CTest outputs, instrumentation report, and relocation report were present and matched the recorded results.

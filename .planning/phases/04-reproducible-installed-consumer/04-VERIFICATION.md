---
phase: 04-reproducible-installed-consumer
verified: 2026-11-01T16:55:42Z
status: passed
score: 7/7 must-haves verified
covered_files:
  - .planning/phases/04-reproducible-installed-consumer/04-01-PLAN.md
  - .planning/phases/04-reproducible-installed-consumer/04-01-SUMMARY.md
  - .planning/phases/04-reproducible-installed-consumer/04-02-PLAN.md
  - .planning/phases/04-reproducible-installed-consumer/04-02-SUMMARY.md
  - .planning/phases/04-reproducible-installed-consumer/04-03-PLAN.md
  - .planning/phases/04-reproducible-installed-consumer/04-03-SUMMARY.md
  - .planning/phases/04-reproducible-installed-consumer/04-04-PLAN.md
  - .planning/phases/04-reproducible-installed-consumer/04-04-SUMMARY.md
  - .planning/phases/04-reproducible-installed-consumer/04-REVIEW-DISPOSITION.md
  - .planning/phases/04-reproducible-installed-consumer/04-REVIEW.md
  - .planning/phases/04-reproducible-installed-consumer/04-SECURITY.md
  - CMakeLists.txt
  - build/check/ctest-cancellation-probe.BpdncO/cases.tsv
  - build/check/ctest-cancellation-probe.BpdncO/interrupted_case.log
  - build/check/ctest-cancellation-probe.BpdncO/interrupted_case.process.txt
  - build/check/ctest-cancellation-probe.BpdncO/probe-facts.txt
  - build/check/ctest-inventory.json
  - build/check/ctest-output.log
  - build/check/ctest-process-facts.txt
  - build/check/ctest-results.junit.xml
  - build/check/relocation-reports/relocate-libfuturo-relocate.Kl7IXu.txt
  - build/check/required-results.tsv
  - build/check/verification-identity.txt
  - cmake/CheckContract.cmake
  - cmake/ExpectConformanceFailure.cmake
  - cmake/ValidateRequiredResults.cmake
  - cmake/libfuturoConfig.cmake.in
  - docs/contract.md
  - docs/development.md
  - docs/nesturbator-profile.md
  - docs/synthetic-profile.md
  - examples/synthetic/main.c
  - include/libfuturo/libfuturo.h
  - scripts/check.sh
  - scripts/probe-ctest-cancellation.sh
  - scripts/probe-process-tree-cleanup.sh
  - scripts/process-tree-cleanup.sh
  - src/synthetic.c
  - tests/conformance.c
  - tests/installed-consumer/CMakeLists.txt
  - tests/installed-consumer/nesturbator_save_fixture.h
  - tests/installed-consumer/nesturbator_save_oracle.h
  - tests/installed-consumer/nesturbator_session.c
  - tests/installed-consumer/relocate-consumer.sh
covered_digest: "v4:sha256:62d4a76e9a6541a842ad691d1128d3ca5c4c47ca4edea0e287a3bcfb54939cc0"
behavior_unverified: 0
overrides_applied: 0
decision_coverage:
  honored: 10
  total: 10
  not_honored: []
human_verification: []
---

# Phase 4: Reproducible Installed Consumer Verification Report

**Phase Goal:** As a new integrator, I want to reproduce the complete native headless journey using installed public artifacts, so that I can tell exactly which contract obligations and profile were verified.
**Verified:** 2026-11-01T16:55:42Z
**Status:** passed
**Re-verification:** No — initial verification

## User Flow Coverage

| Step | Expected | Evidence | Status |
|---|---|---|---|
| Follow the documented route | An integrator can find the supported command and its toolchain/profile prerequisites. | docs/development.md names ./scripts/check.sh, the public inputs, required CTest inventory, report locations, and evidence boundaries. The saved canonical results cover the final source implementation. | ✓ |
| Build and run a separate installed consumer | A downstream C consumer uses the moved public installation and runs the exact pinned real core through input, video, and audio. | tests/installed-consumer/CMakeLists.txt asserts the imported package configs, archives, and public include directory are under the moved prefix. The relocation report records blocked source/build/staging paths and the exact Nesturbator A/V marker. | ✓ |
| Restore game progress across fresh processes | The consumer saves game-written media, restores it in a new process, and recovers the prior commit after a controlled failed update. | The relocation report records the writer, committed restorer, failed update, fresh recovery restorer, and the 0x03-to-0x04 continuation. The required consumer result row points to this report. | ✓ |
| Identify what was verified | The integrator can identify the core, host source, toolchain, target profile, installed bytes, executable, contract obligations, and explicit unsupported profiles. | build/check/verification-identity.txt binds the source/dependency/toolchain/profile and byte digests to the CTest, required-result, and relocation reports. docs/contract.md maps eight obligation IDs to declarations, examples, profile rules, and executable assertions. The hosted current-profile row remains explicitly unsupported. | ✓ |

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---:|---|---|---|
| 1 | A separate consumer builds and runs the complete real input/A/V/save-restart journey from a moved installation using installed public files and declared dependencies. | ✓ VERIFIED | The downstream CMake project finds only libfuturo from the expected prefix and asserts both imported archives/configs and the public header stay under it (tests/installed-consumer/CMakeLists.txt:19-75). The installed target links libfuturo::libfuturo (lines 95-125). The retained relocation report contains the real A/V marker and save/restart plus prior-save recovery markers. | 
| 2 | The relocation control proves source, build, and original staging paths are inaccessible during consumer phases and restores paths after normal and interrupted controls. | ✓ VERIFIED | tests/installed-consumer/relocate-consumer.sh runs normal and SIGTERM restoration controls, probes blocked paths before each consumer phase, restores their prior modes, and records each successful phase. The retained report lists unavailable checkout/build/staging paths for configure, build, run, fixture generation, writer, both restorers, and failed update. | 
| 3 | Generated fixture construction and literal save/continuation expectations are independent, and child stages are bounded and cleaned up. | ✓ VERIFIED | nesturbator_save_fixture.h generates project-authored MMC1 data; nesturbator_save_oracle.h holds separate literal bytes, continuation, and fixture digest. The session checks the digest and literal save values. The relocation driver bounds each child, checks process-group cleanup, and removes save scratch after completion. | 
| 4 | A normative shared baseline gives implementable lifecycle, ownership, input/time, bounds, error, and host-postcondition rules, mapped to declarations, examples, profile authorities, and assertions. | ✓ VERIFIED | docs/contract.md defines eight stable LC-* obligations and a cross-reference table. Profile-specific values stay in docs/synthetic-profile.md and docs/nesturbator-profile.md. cmake/CheckContract.cmake is registered as a required CTest; its recorded result passed. | 
| 5 | Positive conformance passes, while materially different deliberate violations fail for their intended obligation with actionable diagnostics. | ✓ VERIFIED | tests/conformance.c uses the same public assertions against the normal target and two private implementation variants. cmake/ExpectConformanceFailure.cmake requires normal success and exact LC-LOAD-01 and LC-TIME-01 mismatch diagnostics. The recorded conformance CTest passed. | 
| 6 | One canonical route checks local required evidence and is wired into CI; identity and aggregation keep required outcomes separate from advisory/unsupported applicability. | ✓ VERIFIED | scripts/check.sh reconciles CMake-generated test, target, and route manifests; runs CTest and the relocated consumer; then invokes ValidateRequiredResults.cmake. The saved JUnit file has 14/14 passing CTests and required-results.tsv has 15/15 required rows passed. The hosted current-profile row is separately marked unsupported. .github/workflows/native.yml invokes the same script in its manual, activation-gated job. No hosted Phase 04 execution is claimed. | 
| 7 | Integrator documentation lists the required modes and reproduction inputs and accurately limits the profile and evidence claims. | ✓ VERIFIED | docs/development.md documents all 14 CTests including nesturbator_save_restart, the relocation consumer, identity/result files, local macOS arm64 profile, and hosted/other-target limits. The identity and relocation reports identify Nesturbator revision 2338608ab184f040620a30d17756f5e06a42d4e3 and the nesturbator-ntsc-v1 profile. | 

**Score:** 7/7 truths verified (0 behavior-unverified).

### Required Artifacts

| Artifact | Expected | Status | Details |
|---|---|---|---|
| cmake/libfuturoConfig.cmake.in | Relocatable package config that selects the colocated declared Nesturbator package. | ✓ VERIFIED | CMake config includes the package from the installed prefix and checks the imported target before loading libfuturo targets. CMakeLists.txt configures and installs the package files. |
| tests/installed-consumer/relocate-consumer.sh | Relocation/isolation driver for the separate consumer. | ✓ VERIFIED | Substantive stage driver with normal/interruption restoration controls, bounded children, moved-prefix checks, per-stage report, and cleanup; invoked by scripts/check.sh. |
| tests/installed-consumer/CMakeLists.txt | Independent downstream C project using imported installed targets. | ✓ VERIFIED | Uses find_package with the moved prefix, asserts configs/archives/header under that prefix, requires C17, and links the imported libfuturo target. |
| tests/installed-consumer/nesturbator_session.c | Real installed-consumer A/V and save/restart processes. | ✓ VERIFIED | Contains public SDK calls, literal A/V assertions, fixture emission, writer, failed writer, and restorer modes; compiled and invoked by the downstream project. |
| tests/installed-consumer/nesturbator_save_fixture.h | Lawful consumer-owned MMC1 fixture generator. | ✓ VERIFIED | Generates the declared fixture bytes from source and inputs; digest is checked against the independent literal oracle. |
| tests/installed-consumer/nesturbator_save_oracle.h | Independent literal save/continuation oracle. | ✓ VERIFIED | Stores separate expected bytes, identities, digest, and continuation values; does not derive expected output from the generator. |
| docs/contract.md | Normative baseline and stable obligation index. | ✓ VERIFIED | Defines the shared rules and links each obligation to API declarations, examples, authoritative profiles, and assertions. |
| tests/conformance.c | Public-boundary positive assertions and controlled violations. | ✓ VERIFIED | Provides the positive load/time assertions used by normal and test-only variant builds. |
| cmake/ExpectConformanceFailure.cmake | Harness for normal pass and exact deliberate failures. | ✓ VERIFIED | Checks positive baseline and exact obligation diagnostics for both negative variants. |
| cmake/ValidateRequiredResults.cmake | Required-result validator with distinct applicability/outcome. | ✓ VERIFIED | Requires registered, enabled, executed, reported proof for required rows; retained CTest covers failure, disabled, skip, cancel, missing, and evidence-free cases. |
| scripts/check.sh | Canonical local/CI command and identity/result generation. | ✓ VERIFIED | Generates/consumes required manifests, enforces the selected local profile, runs required checks and consumer, and writes the machine-readable reports. |
| docs/development.md | Integrator command, inventory, profile, and limits. | ✓ VERIFIED | Matches the 14-test inventory, save/restart route, report schema, and unsupported-profile limits. |
| CMakeLists.txt, include/libfuturo/libfuturo.h, profile docs | Install wiring and contract declarations/profile authorities. | ✓ VERIFIED | Install/export wiring is connected to the relocatable package; obligation IDs appear at relevant declarations and profile sections. |

### Key Link Verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| CMakeLists.txt | cmake/libfuturoConfig.cmake.in | Package config generation and installed export | ✓ WIRED | configure_package_config_file and install(FILES) connect the template to the published package. |
| tests/installed-consumer/CMakeLists.txt | libfuturo::libfuturo | find_package and imported-target link | ✓ WIRED | The project finds the target through the moved prefix and links it for the external consumer. |
| tests/installed-consumer/nesturbator_session.c | libfuturo::libfuturo | Public header/API calls compiled against imported target | ✓ WIRED | The C file includes the public header; the downstream CMake target links the imported libfuturo target. The helper's direct-path check did not follow this CMake boundary. |
| tests/installed-consumer/relocate-consumer.sh | tests/installed-consumer/nesturbator_session.c | Copy, configure, build, then invoke process modes | ✓ WIRED | The relocated source bundle is copied out of tree; configure/build and each session mode use that external executable. |
| docs/contract.md | include/libfuturo/libfuturo.h | Stable obligation cross-references | ✓ WIRED | The obligation table names relevant public types/functions; the header contains corresponding obligation comments. |
| docs/contract.md | tests/conformance.c | Obligation index to executable assertion | ✓ WIRED | LC-LOAD-01 and LC-TIME-01 point to the shared public assertions and exact-failure harness. |
| CMakeLists.txt | scripts/check.sh | Generated required manifests consumed by canonical command | ✓ WIRED | CMake writes required test/target/route manifests; the script reads them and compares them to its frozen expected inventories. The workflow invokes this script. |
| scripts/check.sh | cmake/ValidateRequiredResults.cmake | Actual result aggregation | ✓ WIRED | The script passes fresh inventory, JUnit, log, process facts, expected markers, and consumer report to the validator. |
| scripts/check.sh | tests/installed-consumer/relocate-consumer.sh | Required consumer stage | ✓ WIRED | The canonical command invokes the save/restart mode and feeds its report to aggregation. |

The plan-link helper returned false for the session-to-target and CMake-manifest-to-script links because it expects direct text paths. Manual tracing through the CMake imported target and generated manifests confirms both links are wired.

### Data-Flow Trace (Level 4)

| Artifact | Data | Source → destination | Produces real data | Status |
|---|---|---|---|---|
| Installed consumer | Video, audio, progress, and profile result | Imported libfuturo target → pinned Nesturbator library → public consumer buffers and literal assertions | Yes; selected real core, not synthetic/mock data | ✓ FLOWING |
| Installed save consumer | Generated cartridge and save bytes | Project-owned fixture generator → pinned core guest-written media → host envelope → fresh restorer/import → continued guest progress | Yes; save bytes are read, compared with independent expectations, restored, and advanced | ✓ FLOWING |
| Required-result report | Per-check applicability, outcome, execution, proof, and reference | Fresh CTest JSON inventory/JUnit/log/process facts plus relocated-consumer report → required-results.tsv → identity references | Yes; current saved route rows point to the test/report artifacts | ✓ FLOWING |

### Behavioral Spot-Checks

No tests were rerun during this verification, per the explicit task instruction. The checks below are read-only inspection of the saved canonical run.

| Behavior | Evidence inspected | Result | Status |
|---|---|---|---|
| Canonical local route and required CTests | build/check/ctest-results.junit.xml, ctest-inventory.json, ctest-process-facts.txt, and required-results.tsv | 14/14 CTests passed with no skipped/disabled cases; process facts report exit 0, no signal, no timeout, and no sanitizer diagnostics; all 15 required route rows passed. | ✓ PASS (saved run) |
| Relocated A/V and save/restart consumer | build/check/relocation-reports/relocate-libfuturo-relocate.Kl7IXu.txt | Exact pinned-core A/V marker, per-stage original-path unavailability, committed fresh restore, failed-update preservation, and fresh recovery are recorded. | ✓ PASS (saved run) |
| Conformance and aggregation controls | ctest-output.log and the conformance/required_result_controls JUnit cases | Normal conformance and exact mutation diagnostics passed; required failed, disabled, skipped, cancelled, missing, and evidence-free cases are exercised, with advisory/unsupported rows separate. | ✓ PASS (saved run) |

The recorded source identity is commit 1a471c08ade1e50f8b767004b995c4ad28645c6c with source_worktree=dirty. The current checkout is clean, and the commits after that source commit contain only .planning documents, including the user-story goal-format correction; no implementation files changed after the recorded source. The identity record also binds the tested installed archives and consumer executable by exact-byte digests.

### Probe Execution

The phase-declared cancellation probe was not rerun because the task explicitly prohibited running tests. Its existing output was inspected read-only; this is retained execution evidence, not a verifier-side rerun.

| Probe | Command recorded by the existing artifacts | Result | Status |
|---|---|---|---|
| scripts/probe-ctest-cancellation.sh | sh scripts/probe-ctest-cancellation.sh build/check | Existing probe facts distinguish ordinary failure, skip, timeout, disabled/missing registration, and proofless success. The interrupted CTest sidecar records requested TERM, exit 143, and no JUnit report. The current canonical route separately passed required_result_controls and process_tree_cleanup. | PASS (retained evidence; not rerun) |

### Test Quality Audit

| Test File | Linked Requirements | Active | Skipped | Circular | Assertion Level | Verdict |
|---|---|---|---:|---|---|---|
| tests/installed-consumer/nesturbator_session.c plus fixture/oracle headers | CONS-01, AUTO-01 | Yes | 0 | No — generated fixture and literal oracle are separate | Behavioral and literal-value | PASS |
| tests/conformance.c and cmake/ExpectConformanceFailure.cmake | SPEC-01, CONF-03 | Yes | 0 | No — fixed expected values are independent | Behavioral, exact obligation/diagnostic | PASS |
| cmake/ValidateRequiredResults.cmake | AUTO-03 | Yes | 0 | No — controlled status inputs exercise the validator | Status and behavioral fail-closed cases | PASS |

The linked-test disabled/pending scan found no matches. Writer utilities create generated test fixtures and temporary save envelopes, but expected save bytes/digest/continuation are literal values maintained separately; no expected result is captured from the system under test.

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|---|---|---|---|---|
| SPEC-01 | 04-03 | Implementable normative rules for lifecycle, ownership/lifetime, time/input, limits, errors, and postconditions. | ✓ SATISFIED | Eight stable obligations map to declarations, examples, profile rules, and executable assertions; contract_traceability passed. |
| CONF-03 | 04-03, 04-04 | Deliberate violations fail conformance with the relevant obligation and failure. | ✓ SATISFIED | Positive run and two isolated negative variants pass the exact-output harness; the required conformance CTest passed. |
| CONS-01 | 04-01, 04-02, 04-04 | Separate consumer uses only installed public artifacts and declared dependencies from a moved prefix. | ✓ SATISFIED | Relocation assertions, imported package paths, real A/V, and fresh-process save/restart are recorded in the required consumer report. |
| CONS-02 | 04-04 | Documented proof identifies exact source/core/build/target profile and tested artifacts. | ✓ SATISFIED | Identity includes source and worktree state, dependency origin/revision, compiler/CMake/CTest/SDK, OS/architecture, fixture, installed-file hashes, executable hash, and result references. |
| AUTO-01 | 04-01, 04-02, 04-04 | One canonical local/CI route covers real adapter, installed consumer, and save/restart. | ✓ SATISFIED (route capability) | Local canonical results pass; the manual CI workflow invokes the same script. No hosted Phase 04 run is claimed; its current-profile row is explicitly unsupported. |
| AUTO-02 | 04-04 | Maintainer receives executable references and truthful agent-run outcomes. | ✓ SATISFIED | TSV rows point to JUnit or the relocation report, and the identity links the evidence files; no user-run check is assigned. |
| AUTO-03 | 04-04 | Required failures/skips/cancellations/missing proof fail, while advisory/unsupported applicability stays distinct. | ✓ SATISFIED | Validator logic and controls cover negative categories; 15 required rows pass and hosted current-profile remains a separate unsupported row. |

All seven requirement IDs assigned to Phase 04 appear in plan frontmatter. No additional requirement is mapped to Phase 04 without a plan.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|---|---:|---|---|---|
| Phase 04 implementation files | — | No debt markers, placeholders, empty implementations, or disabled linked tests found. | — | No anti-pattern blocks the goal. |

### Decision Coverage

All trackable decisions in 04-CONTEXT.md are reflected in shipped artifacts: 10/10 honored, none unhonored. This gate is non-blocking.

### Human Verification Required

N/A — this is a deterministic native SDK, package, and verification-route phase. The tested flow and report fields have executable assertions; no visual, subjective, real-time, or user-only check remains.

### Gaps Summary

No Phase 04 truth, plan artifact, key link, requirement, or anti-pattern failed. The selected local profile is macOS 26.6.2 arm64 with Apple Clang 21, CMake/CTest 4.4.3, SDK 26.5, Debug, and Nesturbator revision 2338608ab184f040620a30d17756f5e06a42d4e3. The saved source-worktree state was dirty at execution time, and the identity reports that; later commits changed planning documents only, not implementation files.

Hosted current-profile execution, other targets, hardware, browser behavior, general game compatibility, and crash isolation remain unqualified. CORE-03 broad parser-input coverage remains pending outside Phase 04 and has no later roadmap phase assigned; it still needs bounded follow-up or an explicit requirement revision before milestone close. No hosted run is claimed here.

No tests were run during this verification, and no commit was created.

---

_Verified: 2026-11-01T16:55:42Z_  
_Verifier: the agent (gsd-verifier)_

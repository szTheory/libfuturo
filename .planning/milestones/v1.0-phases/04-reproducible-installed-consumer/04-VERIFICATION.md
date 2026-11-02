---
phase: 04-reproducible-installed-consumer
verified: 2026-11-02T02:10:36Z
status: passed
score: 9/9 must-haves verified
covered_files:
  - .github/workflows/native.yml
  - .planning/phases/02-real-core-session-and-defined-failures/evidence/verify-2026-11-02/ctest-inventory.json
  - .planning/phases/02-real-core-session-and-defined-failures/evidence/verify-2026-11-02/ctest-output.log
  - .planning/phases/02-real-core-session-and-defined-failures/evidence/verify-2026-11-02/ctest-process-facts.txt
  - .planning/phases/02-real-core-session-and-defined-failures/evidence/verify-2026-11-02/ctest-results.junit.xml
  - .planning/phases/02-real-core-session-and-defined-failures/evidence/verify-2026-11-02/instrumentation-scope.txt
  - .planning/phases/02-real-core-session-and-defined-failures/evidence/verify-2026-11-02/relocate-libfuturo-relocate.lVXlbr.txt
  - .planning/phases/02-real-core-session-and-defined-failures/evidence/verify-2026-11-02/required-results.tsv
  - .planning/phases/02-real-core-session-and-defined-failures/evidence/verify-2026-11-02/verification-identity.txt
  - .planning/phases/04-reproducible-installed-consumer/04-01-PLAN.md
  - .planning/phases/04-reproducible-installed-consumer/04-01-SUMMARY.md
  - .planning/phases/04-reproducible-installed-consumer/04-02-PLAN.md
  - .planning/phases/04-reproducible-installed-consumer/04-02-SUMMARY.md
  - .planning/phases/04-reproducible-installed-consumer/04-03-PLAN.md
  - .planning/phases/04-reproducible-installed-consumer/04-03-SUMMARY.md
  - .planning/phases/04-reproducible-installed-consumer/04-04-PLAN.md
  - .planning/phases/04-reproducible-installed-consumer/04-04-SUMMARY.md
  - .planning/phases/04-reproducible-installed-consumer/evidence/verify-2026-11-01/ctest-cancellation-probe.JH9wFN/cases.tsv
  - .planning/phases/04-reproducible-installed-consumer/evidence/verify-2026-11-01/ctest-cancellation-probe.JH9wFN/interrupted_case.process.txt
  - .planning/phases/04-reproducible-installed-consumer/evidence/verify-2026-11-01/ctest-cancellation-probe.JH9wFN/probe-facts.txt
  - CMakeLists.txt
  - cmake/CheckContract.cmake
  - cmake/CheckInstrumentationScope.cmake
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
  - tests/installed-consumer/nesturbator_load.c
  - tests/installed-consumer/nesturbator_save_fixture.h
  - tests/installed-consumer/nesturbator_save_oracle.h
  - tests/installed-consumer/nesturbator_session.c
  - tests/installed-consumer/relocate-consumer.sh
covered_digest: "v4:sha256:4ac2bedef2c6feca4a62e8ec806eefc1eca1b44d12efbbaf62de1f2b1c58cd9a"
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: passed
  previous_score: 9/9
  gaps_closed: []
  gaps_remaining: []
  regressions: []
decision_coverage:
  honored: 10
  total: 10
  not_honored: []
human_verification: []
---

# Phase 4: Reproducible Installed Consumer Verification Report

**Phase Goal:** As a new integrator, I want to reproduce the complete native headless journey using installed public artifacts, so that I can tell exactly which contract obligations and profile were verified.
**Verified:** 2026-11-02T02:10:36Z
**Status:** passed
**Re-verification:** Yes — current-source refresh. The prior report passed without a gaps section; this pass re-established the roadmap truths against the current fingerprint and saved run.

## User Flow Coverage

| Step | Expected | Evidence | Status |
|---|---|---|---|
| Follow the documented route | The integrator can find the public command and its toolchain/profile prerequisites. | docs/development.md documents ./scripts/check.sh, C17/CMake/Apple toolchain inputs, the required inventory, report locations, and evidence limits. The current identity and route artifacts are preserved in [the current run evidence](../02-real-core-session-and-defined-failures/evidence/verify-2026-11-02/). | ✓ |
| Build and run an installed consumer | A separate C consumer resolves the moved libfuturo and Nesturbator packages and runs real input, audio, and video through public targets. | tests/installed-consumer/CMakeLists.txt constrains and asserts package configs, archives, and header paths under the moved prefix; the [current relocation report](../02-real-core-session-and-defined-failures/evidence/verify-2026-11-02/relocate-libfuturo-relocate.lVXlbr.txt) has the pinned-core A/V marker and per-stage isolation records. | ✓ |
| Restore progress after restart | A new process imports guest-written media, continues it, and recovers the committed save after a controlled failed update. | The current relocation report records writer, committed restorer, failed update, fresh recovery restorer, and literal 0x03-to-0x04 continuation markers. | ✓ |
| Identify the verified profile and obligations | The integrator can identify source/worktree, core, host/toolchain, target, tested bytes, results, and unsupported applicability. | The [current identity record](../02-real-core-session-and-defined-failures/evidence/verify-2026-11-02/verification-identity.txt) binds source commit c4d908401ba4b89471812c8edb9e80dff44fd3ff with dirty worktree state, exact Nesturbulator pin, toolchain/profile, fixture and byte hashes, and result references. It records the hosted current-profile row as unsupported. | ✓ |

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---:|---|---|---|
| 1 | A separate consumer runs the complete real-core input/A/V/save-restart journey against a relocated installation using only installed public files and declared dependencies. | ✓ VERIFIED | The independent CMake project links libfuturo::libfuturo and asserts both package configs, both archives, and the public header are under the moved prefix. The [current relocation report](../02-real-core-session-and-defined-failures/evidence/verify-2026-11-02/relocate-libfuturo-relocate.lVXlbr.txt) records real input/frame/audio/video, committed fresh restoration, the controlled failed update, prior-save recovery, and cleanup. |
| 2 | The relocation control demonstrates checkout, build, and original staging paths are unavailable to downstream work, with restoration proven after normal and interrupted controls. | ✓ VERIFIED | The current relocation report records all three paths unavailable during configure, build, load-refusal, run, fixture generation, writer, committed restorer, failed update, and fresh restorer. Source inspection confirms mode restoration and named failure paths. The separately retained Nov 1 cancellation probe also passed. |
| 3 | Fixture construction is separate from literal save/continuation expectations, and consumer child stages have timeouts and cleanup. | ✓ VERIFIED | The fixture generator and oracle are separate consumer-owned headers; the oracle contains literal save bytes, continuation, and digest. The current relocation report verifies the fixture digest/provenance, each process marker, bounded stages, and save scratch cleanup. |
| 4 | Integrators can follow documented public inputs and identify the exact tested core, host/build/target profile, artifact identities, and unqualified profiles. | ✓ VERIFIED | docs/development.md gives the command, inputs, inventory, record schema, and limits. The [current identity record](../02-real-core-session-and-defined-failures/evidence/verify-2026-11-02/verification-identity.txt) contains the exact pin, source/worktree, compiler/CMake/CTest/SDK, macOS arm64 profile, fixture, 16 installed-file hashes, consumer executable hash, and relative result references. |
| 5 | A shared normative baseline defines lifecycle, ownership/lifetime, time/input, limits, errors, and owning-layer postconditions. | ✓ VERIFIED | docs/contract.md defines RFC 2119/RFC 8174 terms and eight stable LC-* obligations, while profile-specific values remain in their profile documents. The current contract_traceability CTest passed. |
| 6 | Each shared rule maps to public declarations, examples, profile rules, and executable assertions. | ✓ VERIFIED | The contract traceability table and cmake/CheckContract.cmake cover those links; the current CTest inventory records contract_traceability as passed. |
| 7 | Positive conformance passes, while deliberate implementation violations fail for the intended obligation with actionable diagnostics. | ✓ VERIFIED | tests/conformance.c supplies the same public assertions to the normal implementation and isolated load/time variants. The current conformance CTest passed its normal case and exact LC-LOAD-01 and LC-TIME-01 mismatch controls. |
| 8 | One canonical required route runs locally and is wired as the project's CI entry; required results and execution references remain truthful. | ✓ VERIFIED | The current saved route evidence records 20/20 CTests and 22/22 required rows passed. .github/workflows/native.yml invokes ./scripts/check.sh. No hosted dispatch was run; its selected-profile row remains explicitly unsupported. |
| 9 | Required failure, disabled, skip, cancellation, missing, or proofless results fail closed; advisory and unsupported applicability remain separate. | ✓ VERIFIED | cmake/ValidateRequiredResults.cmake implements separate applicability and outcome fields. The current required_result_controls CTest passed its negative controls, and the [current TSV](../02-real-core-session-and-defined-failures/evidence/verify-2026-11-02/required-results.tsv) preserves hosted_current_profile as unsupported instead of a required pass. |

**Score:** 9/9 truths verified (0 present, behavior-unverified).

### Required Artifacts

| Artifact | Expected | Status | Details |
|---|---|---|---|
| cmake/libfuturoConfig.cmake.in | Relocatable installed config that selects the colocated declared Nesturbator package. | ✓ VERIFIED | CMake configures and installs the template; it includes the colocated Nesturbator config before importing libfuturo targets. The current relocation control reports ambient override and redirect ignored. |
| tests/installed-consumer/relocate-consumer.sh | Relocation/isolation driver for the separate consumer. | ✓ VERIFIED | Substantive bounded-stage driver with restoration controls, path checks, fresh reports, and cleanup; scripts/check.sh invokes its save/restart and load-refusal modes. |
| tests/installed-consumer/CMakeLists.txt | Independent downstream project using installed imported targets only. | ✓ VERIFIED | Finds the package from the moved prefix, checks configs/archives/header under it, and links the public imported target. |
| tests/installed-consumer/nesturbator_session.c | Real-core A/V and save/restart process modes. | ✓ VERIFIED | Compiled and run by the relocated consumer; contains fixture, writer, failed-update, and restorer modes with literal assertions. |
| tests/installed-consumer/nesturbator_save_fixture.h | Consumer-owned lawful generated MMC1 fixture and identity. | ✓ VERIFIED | Generates the project-authored image and digest from declared source data; the fresh relocation report records the matching digest and notice. |
| tests/installed-consumer/nesturbator_save_oracle.h | Independent literal save and continuation oracle. | ✓ VERIFIED | Holds literal byte values, expected digest, media identity, and continuation; session calls the oracle after restore. |
| docs/contract.md | Shared normative baseline and stable obligation index. | ✓ VERIFIED | Substantive normative rules and cross-reference table; connected to header, example, profile docs, and tests. |
| tests/conformance.c | Public-boundary positive assertions shared by deliberate-violation controls. | ✓ VERIFIED | The test is built against the normal target and both private variants; the current conformance CTest passed. |
| cmake/ExpectConformanceFailure.cmake | Requires normal pass and exact obligation-linked negative failures. | ✓ VERIFIED | Harness is registered in the conformance CTest and checks the intended LC identifiers and mismatch diagnostics. |
| cmake/ValidateRequiredResults.cmake | Required-result and applicability/outcome validator. | ✓ VERIFIED | The CTest controls and canonical route exercise its negative cases and emit the current required-results.tsv. |
| scripts/check.sh | Single canonical local/CI route and identity/result generation. | ✓ VERIFIED | The preserved current run produced inventory, JUnit, process facts, relocation evidence, TSV, identity, and instrumentation records. CI workflow points to this same command. |
| docs/development.md | Public reproduction command, test inventory, profile, and evidence limits. | ✓ VERIFIED | Its 20-test and two-consumer-row inventory matches the fresh run; it clearly distinguishes unsupported hosted and other profiles. |

All plan-declared artifacts passed the CLI artifact checks (12/12). The current evidence and code were also inspected for substance and wiring.

### Key Link Verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| CMakeLists.txt | cmake/libfuturoConfig.cmake.in | Package config generation and install export | ✓ WIRED | configure_package_config_file and install(FILES) connect the template to the package. |
| tests/installed-consumer/CMakeLists.txt | libfuturo::libfuturo | find_package at moved prefix and imported target assertions | ✓ WIRED | The downstream project validates target locations and links the imported target. |
| tests/installed-consumer/nesturbator_session.c | libfuturo::libfuturo | Public SDK source plus downstream imported-target link | ✓ WIRED | The C source includes the public header; its separate CMake target links libfuturo::libfuturo. The key-link helper did not follow this CMake boundary, so it was verified manually. |
| tests/installed-consumer/relocate-consumer.sh | tests/installed-consumer/nesturbator_session.c | Copy, configure, build, and bounded child invocations | ✓ WIRED | The driver copies the consumer-owned sources and invokes their process modes from the external build. |
| docs/contract.md | include/libfuturo/libfuturo.h | Stable obligations mapped to public declarations | ✓ WIRED | Contract links and public header obligation references agree. |
| docs/contract.md | tests/conformance.c | Obligation index to executable assertion | ✓ WIRED | The contract table points to the public assertion and exact-failure harness. |
| CMakeLists.txt | scripts/check.sh | Generated required-test/target/route manifests | ✓ WIRED | CMake writes manifests; scripts/check.sh reads and reconciles them with the canonical expected inventory. The helper's direct-text check did not follow this generated-manifest connection, so it was verified manually. |
| scripts/check.sh | cmake/ValidateRequiredResults.cmake | Fresh inventory, process facts, markers, and reports | ✓ WIRED | The route passes current result files and relocation evidence to the validator. |
| scripts/check.sh | tests/installed-consumer/relocate-consumer.sh | Required installed-consumer stages | ✓ WIRED | The route invokes save/restart and load-refusal modes and supplies their report to aggregation. |

The package config uses a direct include of the colocated Nesturbator package instead of find_dependency. This is an intentional reviewed resolution to package redirect substitution; the moved consumer's ambient-package and redirect controls pass, and the imported archives remain under the moved prefix.

### Data-Flow Trace (Level 4)

| Artifact | Data | Source to destination | Produces real data | Status |
|---|---|---|---|---|
| Installed consumer | Input, frame/audio buffers, and guest save media | Pinned Nesturbator archive through libfuturo public API into consumer-owned buffers and save envelope | Yes; real pinned core, with literal output and save assertions | ✓ FLOWING |
| Save/restart consumer | Generated cartridge, committed media, continuation state | Consumer fixture generator to real core battery RAM to host envelope to fresh-process import and continuation | Yes; the current report records 0x03 committed media, 0x04 continuation, and prior-save recovery | ✓ FLOWING |
| Required-result report | Test applicability, outcomes, and proof references | CTest inventory/JUnit/log/process facts plus relocation report to validator TSV and identity record | Yes; 22 required rows have execution/proof references and unsupported applicability remains separate | ✓ FLOWING |

### Behavioral Spot-Checks

| Behavior | Command/evidence | Result | Status |
|---|---|---|---|
| Canonical local route | Preserved output from ./scripts/check.sh in the [current run evidence](../02-real-core-session-and-defined-failures/evidence/verify-2026-11-02/) | The saved current-source route passed 20/20 CTests and 22/22 required rows; parent exit 0, no signal, timeout, or sanitizer diagnostics. This verifier refresh inspected the result rather than repeating it. | ✓ PASS (preserved current-source run) |
| Relocated real-core A/V and save/restart | [Current identity](../02-real-core-session-and-defined-failures/evidence/verify-2026-11-02/verification-identity.txt), [required-results](../02-real-core-session-and-defined-failures/evidence/verify-2026-11-02/required-results.tsv), [JUnit](../02-real-core-session-and-defined-failures/evidence/verify-2026-11-02/ctest-results.junit.xml), and [relocation report](../02-real-core-session-and-defined-failures/evidence/verify-2026-11-02/relocate-libfuturo-relocate.lVXlbr.txt) | Exact pinned-core A/V marker, per-stage source/build/staging unavailability, fresh restoration, controlled failed-update recovery, and cleanup are recorded. | ✓ PASS (preserved current-source run) |
| Conformance negatives and required-result controls | conformance and required_result_controls cases in current JUnit/output | Positive conformance and exact LC-LOAD-01/LC-TIME-01 failures passed; required failure/skip/cancel/missing/proofless and applicability controls passed. | ✓ PASS (fresh preserved run) |

### Probe Execution

| Probe | Command | Result | Status |
|---|---|---|---|
| scripts/probe-ctest-cancellation.sh | gsd_run run-with-timeout 30 -- bash scripts/probe-ctest-cancellation.sh build/check | Retained Nov 1 focused probe passed. [Probe facts](evidence/verify-2026-11-01/ctest-cancellation-probe.JH9wFN/probe-facts.txt), [case statuses](evidence/verify-2026-11-01/ctest-cancellation-probe.JH9wFN/cases.tsv), and [interruption process facts](evidence/verify-2026-11-01/ctest-cancellation-probe.JH9wFN/interrupted_case.process.txt) record failure, timeout, disabled/missing registration, and proofless-success distinctions; requested SIGTERM returned 143 with no interrupted JUnit report. | PASS (retained evidence) |

### Test Quality Audit

| Test File | Linked Requirements | Active | Skipped | Circular | Assertion Level | Verdict |
|---|---|---:|---:|---|---|---|
| Installed session, fixture, and oracle sources | CONS-01, AUTO-01 | Yes | 0 | No; literal save/digest/continuation values are kept separately from generated fixture code. | Behavioral and literal-value | PASS |
| tests/conformance.c and cmake/ExpectConformanceFailure.cmake | SPEC-01, CONF-03 | Yes | 0 | No; independent expected values are asserted against normal and deliberately defective implementations. | Behavioral and exact obligation/mismatch | PASS |
| cmake/CheckContract.cmake and docs/contract.md | SPEC-01 | Yes | 0 | No; static mapping checks are supplemented by inspection of the normative clauses and referenced artifacts. | Traceability plus implementation judgment | PASS |
| cmake/ValidateRequiredResults.cmake | AUTO-03 | Yes | 0 | No; fixed negative inputs exercise the validator. | Status and behavioral fail-closed cases | PASS |

No disabled or pending linked tests were found. Fixture-writing routines create generated input and temporary save data; they do not derive expected output from the system under test. Assertions include exact bytes, markers, obligation IDs, and status outcomes appropriate to the corresponding requirement.

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|---|---|---|---|---|
| SPEC-01 | 04-03 | Normative lifecycle, ownership/lifetime, time/input, bounds, errors, and postconditions | ✓ SATISFIED | Eight stable LC-* obligations, public declarations, profiles, example, and passing contract_traceability check. |
| CONF-03 | 04-03, 04-04 | Deliberate implementation violations identify the obligation and failure | ✓ SATISFIED | Current conformance case passed its positive baseline and both exact negative controls. |
| CONS-01 | 04-01, 04-02, 04-04 | Separate consumer runs against relocated installed public artifacts and declared dependencies | ✓ SATISFIED | Current consumer report proves moved-prefix paths, real A/V, save/restart, and failed-update recovery. |
| CONS-02 | 04-04 | Reproduction identifies documented inputs and exact profile/artifact identity | ✓ SATISFIED | docs/development.md plus the current identity record and relative artifact hashes. |
| AUTO-01 | 04-01, 04-02, 04-04 | One local/CI route covers adapter, installed consumer, and save/restart | ✓ SATISFIED | Local current run passed; CI workflow invokes the same script. Hosted execution is not claimed and remains unsupported for this run. |
| AUTO-02 | 04-04 | Agent-executed outcomes and runnable evidence references without user-run checks | ✓ SATISFIED | TSV and identity provide current references; no user-run test is assigned. |
| AUTO-03 | 04-04 | Reject failed, skipped, cancelled, missing, or proofless required results and keep unsupported separate | ✓ SATISFIED | Validator source and current required_result_controls pass; hosted applicability is a separate unsupported row. |

All seven requirement IDs assigned to Phase 04 appear in plan frontmatter. REQUIREMENTS.md maps no additional requirement to Phase 04 without a plan.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|---|---:|---|---|---|
| — | — | None. The marker scan found no debt, placeholder, empty-implementation, hardcoded-empty-output, or disabled-linked-test patterns. | — | No blocker. |

### Decision Coverage

All trackable decisions in 04-CONTEXT.md are represented in shipped artifacts: 10/10 honored, none unhonored. This gate is non-blocking.

### Human Verification Required

None. This phase delivers a deterministic native SDK and command-line integration proof; the current route exercises the documented flow and asserts its outputs. The hosted current-profile row remains unsupported and is not represented as human-verified or passed.

### Gaps Summary

No Phase 04 truth, artifact, key link, requirement, or blocking anti-pattern failed. Current evidence is tied to source commit c4d908401ba4b89471812c8edb9e80dff44fd3ff with `source_worktree=dirty`; the installed-file and executable hashes identify the exact bytes used by the run. The preserved canonical route passed 20/20 CTests and all 22 required rows. The cancellation probe evidence is from Nov 1; it was inspected, not rerun during this refresh. The current route also passed 10 instrumentation controls and recorded 22/22 actual sanitizer/frame-pointer flag records.

The evidence qualifies only the selected local macOS 26.6.2 arm64 profile with Apple Clang 21.0.0, CMake/CTest 4.4.3, SDK 26.5, Debug, and Nesturbator revision 2338608ab184f040620a30d17756f5e06a42d4e3. Hosted current-profile execution, other platforms, hardware, browser behavior, broad game compatibility, clean-machine isolation, authenticity, reproducible builds, and crash isolation remain unqualified. The report makes no claim that those profiles or properties passed.

This verifier refresh reused the preserved current-source route and Nov 1 cancellation-probe evidence; it did not rerun tests or hosted jobs. Two of the eight shared contract obligations have deliberate defect variants, so the control set demonstrates consequential assertions without claiming every clause has a dedicated variant. No commit was created.

---

_Verified: 2026-11-02T02:10:36Z_
_Verifier: the agent (gsd-verifier)_

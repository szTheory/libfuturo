---
phase: 05-installed-muhtari-session
verified: 2026-11-03T00:27:13Z
status: passed
score: 16/16 must-haves verified
covered_files:
  - .planning/phases/05-installed-muhtari-session/05-01-PLAN.md
  - .planning/phases/05-installed-muhtari-session/05-01-SUMMARY.md
  - .planning/phases/05-installed-muhtari-session/05-02-PLAN.md
  - .planning/phases/05-installed-muhtari-session/05-02-SUMMARY.md
  - .planning/phases/05-installed-muhtari-session/05-03-PLAN.md
  - .planning/phases/05-installed-muhtari-session/05-03-SUMMARY.md
  - .planning/phases/05-installed-muhtari-session/05-REVIEW.md
  - .planning/phases/05-installed-muhtari-session/05-SECURITY.md
  - .planning/phases/05-installed-muhtari-session/05-VALIDATION.md
  - CMakeLists.txt
  - README.md
  - build/check/ctest-output.log
  - build/check/ctest-results.junit.xml
  - build/check/relocation-reports/relocate-libfuturo-relocate.AyoK5w.txt
  - build/check/required-results.tsv
  - build/check/verification-identity.txt
  - cmake/CheckContract.cmake
  - cmake/CheckInstrumentationScope.cmake
  - cmake/CheckMuhtariTestSeam.cmake
  - cmake/ExpectMuhtariExample.cmake
  - cmake/ExpectMuhtariOracleFailure.cmake
  - cmake/ExpectMuhtariPackage.cmake
  - cmake/MuhtariProbe.cmake
  - cmake/ValidateMuhtariDocs.cmake
  - cmake/ValidateRequiredResults.cmake
  - cmake/libfuturoConfig.cmake.in
  - cmake/muhtariConfig.cmake.in
  - docs/contract.md
  - docs/development.md
  - docs/muhtari-profile.md
  - docs/muhtari-session-fixture.md
  - examples/muhtari/main.c
  - include/libfuturo/libfuturo.h
  - scripts/check.sh
  - src/libfuturo_internal.h
  - src/muhtari_adapter.c
  - src/nesturbator_adapter.c
  - src/synthetic.c
  - tests/conformance.c
  - tests/installed-consumer/CMakeLists.txt
  - tests/installed-consumer/muhtari_disabled.c
  - tests/installed-consumer/muhtari_fixture.h
  - tests/installed-consumer/muhtari_oracle.h
  - tests/installed-consumer/muhtari_session.c
  - tests/installed-consumer/relocate-consumer.sh
  - tests/muhtari_boundaries.c
covered_digest: "v4:sha256:617b60a3a79d042f65fcb973f986e7a7d3de5aff1e3ea45a29f9af2a1b074c17"
behavior_unverified: 0
overrides_applied: 0
decision_coverage:
  honored: 13
  total: 13
  not_honored: []
---

# Phase 5: Installed Muhtari Session Verification Report

**Phase Goal:** An integrator can run the selected real Muhtari profile from relocated public artifacts and correctly interpret its input, guest progress, indexed video, and audio.

**Verified:** 2026-11-03T00:27:13Z  
**Status:** passed  
**Re-verification:** No — the prior report had no gaps section; this verification used the initial-mode contract against the refreshed evidence.

This report checks the current code and recorded canonical outputs, not summary claims. The canonical ./scripts/check.sh regression route was run before this verification and passed 29/29 CTests plus 33/33 required results (run AyoK5w). No additional test executions were performed during this static review.

## Goal Achievement

The four roadmap success criteria are covered by truths 1–4, 5, 7, and 10 below. Plan frontmatter adds the remaining selected-profile, package, example, fail-closed verification, and identity conditions. All 16 distinct plan truths are verified.

| # | Observable truth | Status | Evidence |
|---|---|---|---|
| 1 | The selected profile reports exact cadence, INDEX8 geometry, joystick mask and sample point, audio format/bounds, applicable limits, and unsupported capabilities. | ✓ VERIFIED | The adapter fills the 39375000/656711, 320×242 INDEX8, 0xF1F1, advance-start, 48000/1 mono S16, 801-sample, 1,048,704-byte and work-limit fields in src/muhtari_adapter.c. tests/installed-consumer/muhtari_session.c checks each value and confirms snapshots, hardware video, concurrency, and default media copy are unsupported. Latest CTest muhtari_session passed. (Roadmap SC 1) |
| 2 | A public consumer loads the selected real profile through the relocated package with the exact Muhtari pin and permitted owned diagnostic; a refused replacement preserves the old usable session. | ✓ VERIFIED | cmake/MuhtariProbe.cmake requires the exact public origin/revision. The relocation report records pin d5fd241e3f4d701d73867cc2e465c56a6fe6793, the 16,512-byte project-authored fixture and its SHA-256. The public refusal test passes eight cases over loaded and unloaded histories and compares three continuation intervals. (Roadmap SC 2) |
| 3 | Input is submitted at the documented sample point and bounded advances produce the expected guest progress, indexed pixels, audio, and intact buffer boundaries. | ✓ VERIFIED | make_core_input maps the supported bits per port; the consumer tests both fire controls, all eight directions, mixed/repeated masks and a later change. Its independent oracle checks startup/steady images, all 15 progress/sample observations and PCM digests. The boundary test exercises 14 invalid requests plus valid thresholds and continuation. Latest muhtari_session, muhtari_frame_boundaries, and muhtari_guest_limit results passed. (Roadmap SC 3) |
| 4 | A separate consumer configures, builds, and runs from the relocated installed package without resolving headers, libraries, or declared cores from source, build, or sibling-checkout paths. | ✓ VERIFIED | The current relocation report records checkout/build/staging unavailable during configure, build, and run. Consumer configuration asserts the libfuturo and Muhtari config files and archives are beneath the moved prefix; the required installed_muhtari_session result passed. (Roadmap SC 4) |
| 5 | Refused loads preserve metadata, pending input, guest state, caller bytes, and expected A/V continuation; successful replacement resets progress and input. | ✓ VERIFIED | src/muhtari_adapter.c updates loaded state only after muhtari_load succeeds. The recorded muhtari_load_refusals test passed eight refusals across loaded/unloaded histories, three continuation intervals, allocation ordinals, default reset, and explicit-default equivalence. |
| 6 | Each supported input bit affects the expected guest output, including input before the first opcode and subsequent updates; set_input alone does not advance the guest. | ✓ VERIFIED | The public consumer maps every supported bit to a separate literal expected color and checks set_input followed by zero-work leaves progress unchanged. The normal consumer and relocated session markers passed. |
| 7 | Invalid masks, record shapes, work, strides, extents, and capacities are rejected before guest work or caller-buffer changes; exact valid thresholds work. | ✓ VERIFIED | The adapter completes request/capacity/overflow preflight before submitting input or calling muhtari_run_frame. The recorded boundary marker reports 14 rejected cases, six unsupported input bits, 319/320/321 strides, extent and overflow edges, and 800/801/802 audio capacities; the follow-up continuation passed. |
| 8 | The same independent indexed-output comparator passes ordinary output and detects an intentionally corrupted expected index with its normal mismatch diagnostic. | ✓ VERIFIED | The recorded negative-control result confirms normal exit 0, wrong-oracle exit 1, and the expected index-mismatch diagnostic. cmake/ExpectMuhtariOracleFailure.cmake checks both invocations. |
| 9 | The canonical route requires complete source and installed Muhtari proof and fails closed on missing or unsuccessful required evidence. | ✓ VERIFIED | scripts/check.sh compares actual test, target, and result manifests to fixed expected inventories and passes the relocation report to cmake/ValidateRequiredResults.cmake. The current required_result_controls CTest and 33 required result rows passed. |
| 10 | The default SDK keeps Muhtari disabled; an enabled package contains its colocated target, header, archive, license, and notices. | ✓ VERIFIED | The package-mode control confirms Muhtari is absent by default. The enabled relocated report records the colocated target/config, public header, archive, license, and notices; the normal link passes. |
| 11 | An ordinary consumer configures, links, and uses the default installed SDK without Muhtari in its dependency surface. | ✓ VERIFIED | The fresh package control builds and runs muhtari_disabled.c from the installed package, confirms Muhtari is absent, and confirms the base profile remains usable. Latest CTest muhtari_package_modes passed. |
| 12 | An explicit Muhtari source-directory override is refused; installed package selection is not redirected to conflicting core targets. | ✓ VERIFIED | The package-mode control rejects the source override and mismatched preloaded core targets, while accepting the tested pipe-containing install prefix. Latest CTest muhtari_package_modes passed. |
| 13 | The public example queries the selected profile and uses the documented input and bounded-output rules with the owned diagnostic. | ✓ VERIFIED | examples/muhtari/main.c uses the public lf_* API and checks the profile and capability values. cmake/ExpectMuhtariExample.cmake generates and hashes the owned fixture before invoking the example; latest CTest muhtari_example passed with the exact completion marker. |
| 14 | Header, shared contract, profile, example, conformance assertions, and reproduction guide agree on INDEX8, cadence, startup progress, ownership, errors, and limits. | ✓ VERIFIED | The public consumer and example assert runtime metadata and output. Current CTest contract_traceability passed and reported that ValidateMuhtariDocs.cmake checked selector, topology, media ownership, fixture provenance, commit boundary, and evidence limits. |
| 15 | Source identity, public dependency pins, fixture provenance, installed artifact hashes, consumer hashes, and toolchain profile accompany the run. | ✓ VERIFIED | build/check/verification-identity.txt and the relocation report record both core pins, fixture details, installed and consumer hashes, and local macOS 26.6.2 arm64 / Apple clang 21.0.0 / CMake and CTest 4.4.3. The record states source_worktree=dirty and disclaims authenticity/reproducibility; those limits are retained here. |
| 16 | Qualification remains limited to the selected local profile; Phase 6 save proof and hosted or other-target qualification are classified separately. | ✓ VERIFIED | The current required-results TSV records hosted_current_profile as unsupported and not applicable to the required count. The local route records the selected pin and artifacts; no hosted, browser, hardware, other-platform, authenticity, or release qualification is claimed. |

**Score:** 16/16 truths verified (0 present, behavior-unverified)

The latest on-disk run is libfuturo-relocate.AyoK5w. Its CTest XML records 29 tests, 0 failures, and 0 skips; required-results.tsv records 33/33 required results passed. The hosted_current_profile row remains explicitly unsupported and is not counted as a required result. The run's source_worktree=dirty flag is visible in the identity record. The identity commit is cf1ea3708c448c737e15993c06991fa3cec3c91d; current tracked changes after that commit only refresh 05-VALIDATION.md, with no later implementation change. Commit 9c0a483 includes the documentation-validator registration present in the passing contract_traceability route.

### Disconfirmation Pass

- Scope candidate checked: hosted, browser, hardware, and other-platform qualification is absent. Those domains are explicitly outside Phase 5’s selected local profile acceptance, so this is not a partial Phase 5 requirement.
- Test that could mislead: contract_traceability checks declarations and references textually; by itself it does not prove runtime metadata or A/V behavior. The separate muhtari_session and muhtari_example consumer tests exercise those behaviors and passed in the current canonical record.
- Unexercised lower-level error: native MUHTARI_STATUS_ERR_UNSUPPORTED_SIZE is not reachable through the public path after the adapter rejects content above the same bound. The public max-plus-one LF_LIMIT_EXCEEDED preflight is tested; the unreachable native status is not claimed as covered.

### Required Artifacts

All plan artifact queries passed: 7/7 for Plan 05-01, 4/4 for Plan 05-02, and 6/6 for Plan 05-03. The repeated public session consumer is one artifact, leaving 16 distinct plan artifacts. The supplemental documentation validator from the WR-01 closure is also wired and exercised by the current contract_traceability run.

| Artifact | Expected | Status | Details |
|---|---|---|---|
| include/libfuturo/libfuturo.h | Public INDEX8 and cadence declarations | ✓ VERIFIED | Substantive declarations; consumed by the public tests and examples. |
| src/muhtari_adapter.c | Selected Muhtari ownership and operation mapping | ✓ VERIFIED | Creates the pinned core, maps input, enforces bounds, and copies real frame output. |
| cmake/MuhtariProbe.cmake | Default-off exact public source validation | ✓ VERIFIED | Pinned origin and revision gates feed the enabled build and installed package. |
| tests/installed-consumer/muhtari_session.c | Public session, refusal, reload, and boundary checks | ✓ VERIFIED | Compiled against libfuturo; latest CTest and relocated session evidence pass. |
| tests/installed-consumer/muhtari_fixture.h | Reproducible owned diagnostic generator | ✓ VERIFIED | Generates 16,512 bytes; fixture SHA and provenance are recorded. |
| tests/installed-consumer/muhtari_oracle.h | Independent indexed, PCM, and progress expectations | ✓ VERIFIED | Literal indexes, sample schedule and PCM hashes are separate from fixture generation; negative control proves mismatch detection. |
| docs/muhtari-profile.md | Selected values, behavior, limits, and evidence boundary | ✓ VERIFIED | Matches the public profile assertions and current documentation validation. |
| cmake/ExpectMuhtariOracleFailure.cmake | Normal-first indexed mismatch control | ✓ VERIFIED | Invokes the ordinary session and the deliberately incorrect expected index. |
| tests/muhtari_boundaries.c | Private cumulative-limit boundary test | ✓ VERIFIED | Noninstalled test seam checks UINT32_MAX and one-over behavior. |
| cmake/ValidateRequiredResults.cmake | Fail-closed Muhtari result classification | ✓ VERIFIED | Requires distinct session, refusal, boundary, oracle, identity, and archive evidence. |
| cmake/ExpectMuhtariPackage.cmake | Fresh default-off consumer and override control | ✓ VERIFIED | Invoked by muhtari_package_modes and passed in the current run. |
| tests/installed-consumer/muhtari_disabled.c | Base SDK consumer while Muhtari is absent | ✓ VERIFIED | Separate consumer checks unknown optional profile and usable base profile. |
| examples/muhtari/main.c | Public metadata, input, output, and ownership example | ✓ VERIFIED | Uses public calls; smoke route runs it on the owned diagnostic. |
| cmake/ExpectMuhtariExample.cmake | Fixture and public example smoke harness | ✓ VERIFIED | Checks generated fixture bytes, digest, provenance, and exact completion marker. |
| docs/development.md | Reproduction commands and limits | ✓ VERIFIED | Documents default-off and opted-in public routes and current evidence scope. |
| cmake/CheckContract.cmake | Shared contract-to-assertion traceability | ✓ VERIFIED | Registered and passed as contract_traceability; includes the Muhtari doc validator. |
| cmake/ValidateMuhtariDocs.cmake | Supplemental WR-01 documentation regression check | ✓ VERIFIED | Included by CheckContract and executed by the current canonical contract_traceability test. |

### Key Link Verification

The generic key-link query verified only links it could match by literal text. The remaining links were checked by source calls, CMake target wiring, report flow, and the current executed results.

| From | To | Via | Status | Evidence |
|---|---|---|---|---|
| src/synthetic.c | src/muhtari_adapter.c | Conditional LF_HAS_MUHTARI owner dispatch through public lf_* calls | WIRED | get_profile, create, set_input, load, advance, copy, and import dispatch to the adapter; installed session CTests pass. |
| cmake/libfuturoConfig.cmake.in | cmake/muhtariConfig.cmake.in | Include colocated dependency config before imported libfuturo targets | WIRED | Enabled package config sets Muhtari to the colocated path and validates its target/archive; relocation confirms paths under the moved prefix. |
| tests/installed-consumer/muhtari_session.c | tests/installed-consumer/muhtari_oracle.h | Public results checked against literal indexed and PCM values | WIRED | Consumer includes and calls the oracle; independent normal and mismatch invocations pass their expected outcomes. |
| scripts/check.sh | tests/installed-consumer/relocate-consumer.sh | Canonical combined relocated consumer route | WIRED | scripts/check.sh invokes the relocation route and requires installed_muhtari_session in its exact result inventory. |
| tests/installed-consumer/muhtari_session.c | src/muhtari_adapter.c | Public installed API reaches adapter through libfuturo | WIRED | Downstream target links libfuturo::libfuturo, not adapter sources; public load/input/advance checks pass. |
| cmake/ExpectMuhtariOracleFailure.cmake | tests/installed-consumer/muhtari_oracle.h | Change one expected byte and rerun the ordinary comparator | WIRED | Control requires normal pass followed by exact ordinary mismatch exit and diagnostic. |
| tests/installed-consumer/relocate-consumer.sh | cmake/ValidateRequiredResults.cmake | Relocation fields flow through canonical required-results report validation | WIRED | The relocation script emits stage/child/hash fields; scripts/check.sh supplies the report to the validator, which enforces the required child evidence. |
| CMakeLists.txt | scripts/check.sh | Registered tests/targets/results match exact expected inventories | WIRED | CMake emits manifests; script compares them to canonical lists and runs the validator. |
| cmake/ExpectMuhtariPackage.cmake | tests/installed-consumer/muhtari_disabled.c | Fresh default-off install, separate build, and public consumer run | WIRED | The harness copies, builds, and invokes the disabled consumer; current package-mode test passes. |
| cmake/ExpectMuhtariExample.cmake | examples/muhtari/main.c | Owned fixture emitter supplies the public example | WIRED | Harness checks size, digest and provenance, then runs the built public example. |
| docs/contract.md | docs/muhtari-profile.md | Shared obligations link to profile-specific behavior | WIRED | Contract links directly to the profile, and current doc traceability includes both. |
| cmake/CheckContract.cmake | tests/conformance.c | Shared declarations and existing-profile assertions remain mapped | WIRED | The check requires the conformance references; current conformance and contract_traceability CTests pass. |

### Data-Flow Trace (Level 4)

| Artifact | Data variable | Source | Produces real data | Status |
|---|---|---|---|---|
| src/muhtari_adapter.c | Profile information | Pinned Muhtari version/info queries plus declared selected-profile constants | Yes | ✓ FLOWING |
| src/muhtari_adapter.c | Native video/audio buffers | muhtari_run_frame on the successfully loaded core instance | Yes | ✓ FLOWING |
| src/muhtari_adapter.c | Public indexed image, PCM, and progress | Successful frame result copied from owned scratch buffers after preflight | Yes | ✓ FLOWING |
| tests/installed-consumer/muhtari_session.c | Observed input, progress, image, and PCM | Public API outputs compared with separate literal oracle values | Yes | ✓ FLOWING |
| examples/muhtari/main.c | Example metadata and displayed outputs | Public profile, capability, load, and advance results | Yes | ✓ FLOWING |

### Behavioral Spot-Checks

These are results from the current recorded canonical run, not new test executions in this verification.

| Behavior | Existing evidence | Result | Status |
|---|---|---|---|
| Selected real session produces expected input, progress, indexed video, and audio | ctest-output.log and relocation report: muhtari_session marker passed | 54 startup samples, 801 steady maximum, raw INDEX8, non-silent audio | ✓ PASS |
| Refused replacement preserves usable state and expected continuation | CTest muhtari_load_refusals plus relocated refusal marker | Eight cases, both loaded/unloaded histories, three-interval continuation passed | ✓ PASS |
| Invalid requests preserve buffers and continuation | CTest muhtari_frame_boundaries | Fourteen rejected cases and valid thresholds passed | ✓ PASS |
| Independent oracle detects a wrong indexed byte | CTest muhtari_oracle_negative_control | Normal exit 0; wrong-index exit 1 with expected diagnostic | ✓ PASS |
| Default-off and enabled package modes work | CTest muhtari_package_modes | Base consumer works without Muhtari; enabled package controls passed | ✓ PASS |
| Public example and docs contract work | CTests muhtari_example and contract_traceability | Example marker and ValidateMuhtariDocs checks passed | ✓ PASS |
| Relocated consumer needs only moved installed artifacts | AyoK5w relocation report | Configure/build/run with checkout, build, and staging unavailable | ✓ PASS |

### Probe Execution

No phase-declared probe script or conventional scripts/*/tests/probe-*.sh file was found. The canonical CTest and relocation route is the phase’s executable evidence; no separate shell probe was declared.

### Test Quality Audit

| Test File | Linked Requirements | Active | Skipped | Circular | Assertion Level | Verdict |
|---|---|---|---|---|---|---|
| tests/installed-consumer/muhtari_session.c | CORE-09, REAL-03, CORE-10 | Yes | 0 | No | Value and multi-step behavior | PASS |
| tests/muhtari_boundaries.c | CORE-09, CORE-10 | Yes | 0 | No | Exact values and continuation behavior | PASS |
| tests/conformance.c | CORE-09 | Yes | 0 | No | Value and regression assertions | PASS |
| cmake/ExpectMuhtariOracleFailure.cmake | CORE-10 | Yes | 0 | No | Positive and negative behavioral control | PASS |
| cmake/ExpectMuhtariPackage.cmake | CONS-03 | Yes | 0 | No | Separate installed-consumer behavior | PASS |
| cmake/ExpectMuhtariExample.cmake | CORE-09, REAL-03 | Yes | 0 | No | Fixture identity and public example behavior | PASS |

**Disabled tests on requirements:** 0.  
**Circular patterns detected:** 0. Fixture construction is isolated from expected values; the PCM and indexed oracles are literal and independently derived.  
**Insufficient assertions:** 0. The textual contract check is supplementary and not used as runtime evidence.

### Requirements Coverage

| Requirement | Source plans | Description | Status | Evidence |
|---|---|---|---|---|
| CORE-09 | 05-01, 05-02, 05-03 | Exact selected profile metadata, applicable limits, and unsupported capability results | ✓ SATISFIED | Runtime profile/capability assertions, public boundaries, conformance, and docs traceability passed. |
| REAL-03 | 05-01, 05-02, 05-03 | Exact pinned real Muhtari profile and owned diagnostic through public API, with refused-load preservation | ✓ SATISFIED | Current relocated session, pin/fixture identity, refusal continuation, and example evidence passed. |
| CORE-10 | 05-01, 05-02, 05-03 | Sampled input, bounded progress, independent indexed video/audio, and intact buffer boundaries | ✓ SATISFIED | All supported controls, independent observations, limit/buffer tests, and mismatch control passed. |
| CONS-03 | 05-01, 05-02, 05-03 | Relocated installed public consumer resolves declared artifacts and dependencies | ✓ SATISFIED | Relocation stages and installed config/archive paths resolve under moved prefix; required route passed. |

All requirement IDs declared by the plans are present in REQUIREMENTS.md and mapped to Phase 5. The Phase 5 roadmap mapping contains exactly CORE-09, REAL-03, CORE-10, and CONS-03; there are no orphaned Phase 5 requirements. Phase 6 requirements remain separately mapped.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|---|---:|---|---|---|
| None | — | No unreferenced debt markers or placeholder/stub implementations found | — | — |

The scan’s only XXX-like hits were mktemp’s XXXXXX random-name templates. The return-NULL matches are deliberate allocation-failure paths in the test allocator, not empty product implementations.

### Human Verification Required

N/A — this core-library integration has no subjective UI or manual user flow to assess. The required API behavior, example, and relocation conditions have automated evidence; the plans declare no deferred human-check blocks.

### Decision Coverage

The GSD decision-coverage gate reported: “All trackable CONTEXT.md decisions are honored by shipped artifacts.” It checked 13 decisions; 13 honored and none unhonored. The gate is non-blocking.

### Gaps Summary

None. Every roadmap success criterion and all 16 distinct plan truths are verified. The canonical local route establishes the selected Muhtari profile and installed consumer only; the report’s source-worktree and target-profile limits remain explicit.

---

_Verified: 2026-11-03T00:27:13Z_  
_Verifier: the agent (gsd-verifier)_

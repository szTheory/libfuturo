---
phase: 05-installed-muhtari-session
verified: 2026-11-02T20:12:10Z
status: passed
score: 16/16 must-haves verified
covered_files:
  - .planning/phases/05-installed-muhtari-session/05-01-PLAN.md
  - .planning/phases/05-installed-muhtari-session/05-01-SUMMARY.md
  - .planning/phases/05-installed-muhtari-session/05-02-PLAN.md
  - .planning/phases/05-installed-muhtari-session/05-02-SUMMARY.md
  - .planning/phases/05-installed-muhtari-session/05-03-PLAN.md
  - .planning/phases/05-installed-muhtari-session/05-03-SUMMARY.md
  - CMakeLists.txt
  - build/check/ctest-results.junit.xml
  - build/check/relocation-reports/relocate-libfuturo-relocate.uWLLkb.txt
  - build/check/required-results.tsv
  - build/check/verification-identity.txt
  - cmake/CheckContract.cmake
  - cmake/CheckInstrumentationScope.cmake
  - cmake/ExpectMuhtariExample.cmake
  - cmake/ExpectMuhtariOracleFailure.cmake
  - cmake/ExpectMuhtariPackage.cmake
  - cmake/MuhtariProbe.cmake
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
covered_digest: "v4:sha256:dc01678ba042ecb718c0c7d6fed73cff6d3494038cda3fc51759392adb6075cd"
behavior_unverified: 0
overrides_applied: 0
---

# Phase 5: Installed Muhtari Session Verification Report

**Phase Goal:** An integrator can run the selected real Muhtari profile from relocated public artifacts and correctly interpret its input, guest progress, indexed video, and audio.
**Verified:** 2026-11-02T20:12:10Z
**Status:** passed
**Re-verification:** No — initial verification

## Goal Achievement

### Observable Truths

The roadmap’s four success criteria are included below and merged with plan-specific conditions where they describe the same observable result. The three plans contribute 16 distinct verification truths after that merge.

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | The selected profile reports its exact rational cadence, INDEX8 geometry, joystick/sample semantics, audio format/bounds and limits, and explicitly reports unsupported capabilities. | ✓ VERIFIED | `src/muhtari_adapter.c` declares `39375000/656711`, 320×242 INDEX8, mono native S16 at 48000/1, 801-sample bound, and limits; public consumer asserts the profile and capability results. `muhtari_session` passed. |
| 2 | A public C17 consumer creates and loads the selected profile from the exact public Muhtari pin using the owned diagnostic. | ✓ VERIFIED | The installed consumer uses public `lf_*` calls and the separate generated fixture; relocation report records Muhtari commit `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`, 16,512-byte owned fixture and passing `muhtari_session` marker. |
| 3 | Frame advances report the expected initial and steady progress, startup rows, indexed pixels and PCM against independent expected values. | ✓ VERIFIED | Consumer marker records 54 initial and 801 steady samples and INDEX8/non-silent audio; consumer checks the independent pixel and PCM oracle. Focused `muhtari_session` passed; canonical relocation result passed. |
| 4 | Both ports’ supported directions and Button 1 affect expected guest output at the declared input sample point, including input before the first opcode and later updates. | ✓ VERIFIED | `muhtari_session.c` exercises the two-port input cases through `lf_set_input` and compares their guest-produced indexed observations with literal oracle expectations; canonical session passed. |
| 5 | A refused replacement load leaves the prior session’s metadata/input active and its later A/V/progress continuation matches independent expectations. | ✓ VERIFIED | The installed refusal mode runs eight cases across loaded/unloaded histories and checks a three-step expected continuation; relocation marker and `muhtari_load_refusals` passed. |
| 6 | Successful repeated load resets session progress and input; default and explicit-default configurations agree. | ✓ VERIFIED | The installed refusal/reload mode asserts reset behavior and configuration equivalence; marker records `default-reset=pass`; focused `muhtari_load_refusals` passed. |
| 7 | Invalid masks, work, records, strides and capacities are rejected before guest work or caller-buffer writes, while exact valid thresholds succeed. | ✓ VERIFIED | Public frame-boundary marker records 14 rejections, six unsupported input bits, strides 319/320/321, extent edges, overflow edges, audio capacities 800/801/802 and zero-work no-op; `muhtari_frame_boundaries` passed. The private cumulative limit test is registered and passed in the canonical run. |
| 8 | The same independent indexed-output comparator passes normal output and detects a deliberately corrupted expected index with its exact diagnostic. | ✓ VERIFIED | Negative-control report records normal exit 0, wrong-oracle exit 1 and the expected mismatch marker; focused `muhtari_oracle_negative_control` passed. |
| 9 | The canonical route requires source and installed normal/refusal/boundary/control evidence and cannot count missing or failed required proof as a pass. | ✓ VERIFIED | `cmake/ValidateRequiredResults.cmake` enforces required applicability, registration, execution, proof and report fields; `required_result_controls` passed. Canonical TSV has all 31 required rows passed. |
| 10 | A separate consumer configures, builds and runs from relocated installed public artifacts without source, build or sibling-checkout paths. | ✓ VERIFIED | Relocation report shows checkout/build/staging unavailable in configure, build and run stages, with normal and SIGTERM cleanup controls restored; installed Muhtari session marker passed. |
| 11 | Muhtari remains absent by default; the opted-in installed package contains its colocated target, public header, archive, license and notices. | ✓ VERIFIED | `muhtari_package_modes` passed for a fresh default-off consumer and enabled install; relocation report lists the installed header, archive, config, license and notices. `cmake/MuhtariProbe.cmake` and package config enforce the declared dependency path. |
| 12 | Source-directory override and mismatched preloaded core targets are rejected, while the enabled package configures under a prefix containing `|`. | ✓ VERIFIED | Latest package-mode control records both Nesturbator and Muhtari target conflicts, accepted pipe-containing prefix and exact source-override gate; canonical `muhtari_package_modes` passed. |
| 13 | The public Muhtari example queries the profile and runs the owned diagnostic with the documented input and output rules. | ✓ VERIFIED | `ExpectMuhtariExample.cmake` generates and digest-checks the owned fixture, then requires the example’s exact completion marker; canonical `muhtari_example` result passed. |
| 14 | Header, shared contract, profile, example, conformance assertions and reproduction guidance agree on format, cadence, startup progress, ownership, errors and limits. | ✓ VERIFIED | `CheckContract.cmake` ties declarations and profile values to conformance references; `contract_traceability` passed. The example is separately exercised by `muhtari_example`. |
| 15 | The run carries source, dependency, fixture, installed artifact, consumer and local toolchain identities, with qualification limited to the executed local profile. | ✓ VERIFIED | `build/check/verification-identity.txt` and the relocation report retain exact identities and the local macOS 26.6.2 arm64 toolchain. They explicitly make no authenticity or reproducibility claim; the hosted profile remains unsupported. |
| 16 | The final route preserves the boundary between this local session proof, later Phase 6 save work and unrun target domains. | ✓ VERIFIED | Requirements and roadmap leave SAVE-05/SAVE-06/AUTO-04 in Phase 6; required-results records the hosted profile as unsupported. Phase 05 plans declare no user-run verification. No cross-platform, hosted, browser, hardware or release qualification is inferred here. |

**Score:** 16/16 truths verified (0 present, behavior-unverified)

### Deferred Items

None. Phase 6 persistence requirements are separate roadmap scope, not missing Phase 5 criteria.

### Required Artifacts

All plan artifact queries passed: 7/7 for Plan 05-01, 4/4 for Plan 05-02 and 6/6 for Plan 05-03. The repeated `muhtari_session.c` declaration is one distinct artifact.

| Artifact | Expected | Status | Details |
|---|---|---|---|
| `include/libfuturo/libfuturo.h` | INDEX8 and rational cadence declarations | ✓ VERIFIED | Exists, declarations are substantive and used by public API consumers and conformance checks. |
| `src/muhtari_adapter.c` | Selected-profile owner and operation mapping | ✓ VERIFIED | Substantive adapter calls the pinned Muhtari API; `src/synthetic.c` routes profile/create/input/load/advance/destroy to it. |
| `cmake/MuhtariProbe.cmake` | Default-off exact source validation and install integration | ✓ VERIFIED | Pinned origin/revision and source override gate feed the enabled package build. |
| `tests/installed-consumer/muhtari_session.c` | Public session, refusal, reload and boundary consumer | ✓ VERIFIED | Uses public API only for behavior and is compiled/run by registered installed-consumer tests. |
| `tests/installed-consumer/muhtari_fixture.h` | Reproducible owned diagnostic builder | ✓ VERIFIED | Separate C17 fixture generation, with provenance and digest checked before consumption. |
| `tests/installed-consumer/muhtari_oracle.h` | Independent literal video/audio/progress expectations | ✓ VERIFIED | Holds literal pixels, sample counts and PCM digests; normal comparator also powers the negative control. |
| `docs/muhtari-profile.md` | Selected profile and capability limits | ✓ VERIFIED | Substantive values and limits reference the shared contract and are checked by traceability. |
| `cmake/ExpectMuhtariOracleFailure.cmake` | Normal-first mismatch control | ✓ VERIFIED | Runs normal comparator before intentional wrong-index case; required negative-control CTest passed. |
| `tests/muhtari_boundaries.c` | Private cumulative-limit and allocation boundaries | ✓ VERIFIED | Test-only seam is separate from installed production API; guest-limit and seam-scope CTests passed. |
| `cmake/ValidateRequiredResults.cmake` | Required Muhtari proof classification | ✓ VERIFIED | Validates fail-closed required rows and test controls; canonical required-result validation passed. |
| `cmake/ExpectMuhtariPackage.cmake` | Default-off consumer and source override checks | ✓ VERIFIED | Invoked by registered `muhtari_package_modes` CTest; package boundary result passed. |
| `tests/installed-consumer/muhtari_disabled.c` | Base SDK works without Muhtari | ✓ VERIFIED | Fresh default-off package consumer checks Muhtari is unavailable and base SDK remains usable. |
| `examples/muhtari/main.c` | Public query/load/input/bounded-output example | ✓ VERIFIED | Substantive public API example; exact example smoke test passed. |
| `cmake/ExpectMuhtariExample.cmake` | Owned fixture and example harness | ✓ VERIFIED | Invoked by registered `muhtari_example` CTest and requires its success marker. |
| `docs/development.md` | Reproduction instructions and evidence limits | ✓ VERIFIED | Provides default-off/opt-in commands and limits; aligns with current local-only evidence. |
| `cmake/CheckContract.cmake` | Contract/profile/conformance traceability | ✓ VERIFIED | Registered `contract_traceability` check passed against docs and conformance source. |

### Key Link Verification

The generic key-link query matched only 3 of 12 links because several connections use C API dispatch or CMake variable/target wiring instead of literal path strings. Manual source, build registration and executed-result traces verify the links below; the generic text matcher’s `Target not referenced in source` output is not treated as runtime disconnection.

| From | To | Via | Status | Details |
|---|---|---|---|---|
| `src/synthetic.c` | `src/muhtari_adapter.c` | Conditional owner dispatch | WIRED | `LF_HAS_MUHTARI` routes query/create/input/load/advance/destroy across public `lf_*` entry points. |
| `cmake/libfuturoConfig.cmake.in` | `cmake/muhtariConfig.cmake.in` | Colocated dependency config include and archive identity check | WIRED | Package config includes the colocated Muhtari config and validates its imported static archive against the installed archive. |
| `tests/installed-consumer/muhtari_session.c` | `tests/installed-consumer/muhtari_oracle.h` | Consumer compares public output with independent constants | WIRED | The consumer includes the oracle and invokes its pixel/progress/audio checks. |
| `scripts/check.sh` | `tests/installed-consumer/relocate-consumer.sh` | Canonical relocated consumer route | WIRED | Canonical script inventories the installed Muhtari result and invokes the relocation script; the required child proof passed. |
| `tests/installed-consumer/muhtari_session.c` | `src/muhtari_adapter.c` | Public calls exercise adapter behavior | WIRED | The consumer links the installed library and reaches adapter only through `lf_create`, `lf_load`, `lf_set_input` and `lf_advance`; refusal and boundary tests passed. |
| `cmake/ExpectMuhtariOracleFailure.cmake` | `tests/installed-consumer/muhtari_oracle.h` | Same comparator with one deliberately wrong expected index | WIRED | CTest records normal success and exact wrong-index failure. |
| `tests/installed-consumer/relocate-consumer.sh` | `cmake/ValidateRequiredResults.cmake` | Report fields feed fail-closed required-result validation | WIRED | Canonical route validates child status, stage, markers, artifact identities and reports; the required validator and row passed. |
| `CMakeLists.txt` | `scripts/check.sh` | Registered inventories and canonical required rows agree | WIRED | CMake emits required CTest/consumer inventory; shell route checks that inventory and invokes the shared validator. |
| `cmake/ExpectMuhtariPackage.cmake` | `tests/installed-consumer/muhtari_disabled.c` | Fresh default-off install and consumer | WIRED | Package-mode test configures, installs, links and executes the disabled consumer. |
| `cmake/ExpectMuhtariExample.cmake` | `examples/muhtari/main.c` | Owned fixture supplied to public example executable | WIRED | Harness calls the consumer fixture emitter, validates bytes/digest, then runs the public example and checks its marker. |
| `docs/contract.md` | `docs/muhtari-profile.md` | Shared obligations defer exact profile values | WIRED | Markdown links connect the native contract to the selected profile; traceability checks profile values. |
| `cmake/CheckContract.cmake` | `tests/conformance.c` | Contract references tied to executable assertions | WIRED | Script checks LC assertions in conformance source; registered contract traceability CTest passed. |

### Data-Flow Trace (Level 4)

| Artifact | Data variable | Source | Produces real data | Status |
|---|---|---|---|---|
| `src/muhtari_adapter.c` | Native video/audio frame buffers | `muhtari_run_frame` on the selected loaded Muhtari instance | Yes | ✓ FLOWING |
| `src/muhtari_adapter.c` | Public video/audio spans and progress fields | Native frame results copied to caller buffers after request preflight | Yes | ✓ FLOWING |
| `tests/installed-consumer/muhtari_session.c` | Pixel, sample-count, PCM and progress observations | Public API outputs checked against separate literal oracle | Yes | ✓ FLOWING |
| `examples/muhtari/main.c` | Displayed session metadata/output | Public profile, load and advance results | Yes | ✓ FLOWING |

### Behavioral Spot-Checks

| Behavior | Command/evidence | Result | Status |
|---|---|---|---|
| Real installed session produces independent A/V/progress observations | `ctest --test-dir build/check --output-on-failure --no-tests=error -R '^(muhtari_session|muhtari_load_refusals|muhtari_frame_boundaries|muhtari_oracle_negative_control)$'` | 4/4 named tests passed in 0.93s | ✓ PASS |
| Package, example, contract, seam and guest-limit route | Latest canonical `./scripts/check.sh`, `build/check/ctest-results.junit.xml` | CTest XML records 28 tests, 0 failures; required-results records 31/31 required rows passed | ✓ PASS |
| Relocation and installed consumer | `build/check/relocation-reports/relocate-libfuturo-relocate.uWLLkb.txt` | Configure/build/run all pass with checkout/build/staging paths unavailable; refusal, boundaries and negative control pass | ✓ PASS |

### Probe Execution

No phase-declared or conventional `scripts/*/tests/probe-*.sh` probe was found. Phase 05 is an integration/test phase, and its runnable checks are registered CTests and the canonical installed-consumer route; no separate shell probe was required.

### Requirements Coverage

| Requirement | Source plan | Description | Status | Evidence |
|---|---|---|---|---|
| CORE-09 | 05-01, 05-02, 05-03 | Exact profile capabilities, formats, timing and applicable limits | ✓ SATISFIED | Adapter declarations, public profile assertions, boundary checks and contract traceability passed. |
| REAL-03 | 05-01, 05-02, 05-03 | Public real Muhtari profile with exact source pin/owned diagnostic and refused-load preservation | ✓ SATISFIED | Relocated session and refusal continuation passed against recorded pin and fixture. |
| CORE-10 | 05-01, 05-02, 05-03 | Sampled joystick, bounded work, progress and indexed video/audio checked against independent values | ✓ SATISFIED | Session oracle, two-port input cases, boundary tests and deliberate mismatch control passed. |
| CONS-03 | 05-01, 05-02, 05-03 | Relocated consumer uses installed public artifacts without source paths | ✓ SATISFIED | Isolated configure/build/run and required installed Muhtari child result passed. |

All Phase 5 requirements listed in `REQUIREMENTS.md` are claimed by the plans. No Phase 5 requirement is orphaned. SAVE-05, SAVE-06 and AUTO-04 are assigned to Phase 6 and are outside this phase’s acceptance criteria.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|---|---:|---|---|---|
| — | — | None found | — | The only `XXX` text scan matches were `mktemp` `XXXXXX` templates, not debt comments or placeholders. No empty implementation or hardcoded empty render path was found in phase files. |

### Human Verification Required

None. The phase plans declare no user-run verification; the required session, refusal, boundary, package, example, traceability and mismatch behaviors have automated evidence. The recorded run is limited to macOS 26.6.2 arm64; hosted, browser, hardware, other-platform and release qualification are explicitly not claimed.

### Gaps Summary

No Phase 05 goal gaps were found. The canonical local run passed 28/28 CTests and all 31/31 required results, including relocated Muhtari session/refusal/boundary/control evidence, package identity controls and an example. `hosted_current_profile` remains explicitly unsupported and is not counted as a required result. The run identity records source commit `60412c9425ffa4782ccf346e737db4fa2e601dda` with a dirty worktree; the post-fix target-identity changes exercised by this run were committed unchanged afterward, and subsequent source changes are documentation. The retained identity proves the recorded local bytes and run, not source authenticity, independent reproducibility or qualification on other targets.

The roadmap still marks Phase 5 unchecked/In Progress. Phase tracking was outside this verifier’s ownership and remains unchanged.

---

_Verified: 2026-11-02T20:12:10Z_  
_Verifier: the agent (gsd-verifier)_

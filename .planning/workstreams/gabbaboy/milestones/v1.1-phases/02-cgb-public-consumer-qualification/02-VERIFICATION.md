---
phase: 02-cgb-public-consumer-qualification
verified: "2026-11-13T16:17:46Z"
status: passed
score: 5/5 must-haves verified
covered_files:
  - .planning/workstreams/gabbaboy/phases/02-cgb-public-consumer-qualification/02-01-PLAN.md
  - .planning/workstreams/gabbaboy/phases/02-cgb-public-consumer-qualification/02-01-SUMMARY.md
  - .planning/workstreams/gabbaboy/phases/02-cgb-public-consumer-qualification/02-02-PLAN.md
  - .planning/workstreams/gabbaboy/phases/02-cgb-public-consumer-qualification/02-02-SUMMARY.md
  - .planning/workstreams/gabbaboy/phases/02-cgb-public-consumer-qualification/02-03-PLAN.md
  - .planning/workstreams/gabbaboy/phases/02-cgb-public-consumer-qualification/02-03-SUMMARY.md
  - CMakeLists.txt
  - cmake/CheckMacOSHostEvidence.cmake
  - cmake/CheckWorkflow.cmake
  - cmake/ExpectGabbaBoyOracleFailure.cmake
  - cmake/ValidateGabbaBoyResults.cmake
  - docs/gabbaboy-profile.md
  - docs/support/gabbaboy-cgb-v1.md
  - scripts/check.sh
  - scripts/verification-identity-fields.sh
  - src/gabbaboy_adapter.c
  - src/libfuturo_internal.h
  - src/synthetic.c
  - tests/fixtures/gabbaboy/README.md
  - tests/gabbaboy_result_controls.cmake
  - tests/installed-consumer/CMakeLists.txt
  - tests/installed-consumer/gabbaboy_fixture.h
  - tests/installed-consumer/gabbaboy_oracle.h
  - tests/installed-consumer/gabbaboy_session.c
  - tests/installed-consumer/merge-macos-host-ctest.py
  - tests/installed-consumer/relocate-bounded-stage.sh
  - tests/installed-consumer/relocate-consumer.sh
  - tests/installed-consumer/relocate-gabbaboy.sh
  - tests/verification_identity_fields.sh
covered_digest: "v4:sha256:f485a49a471c33c918905a4392bb79617e5891f5d36754a0dc87b25228ca0524"
behavior_unverified: 0
overrides_applied: 0
---

# Phase 2: CGB Public Consumer Qualification — Verification Report

**Phase Goal:** A host integrator can use one explicitly selected GabbaBoy CGB-CPU-E software profile through public LibFuturo source and installed artifacts, with correct RGB24 conversion, predictable frame/input/audio behavior and truthful local qualification limits.

**Verified:** 2026-11-13 16:17:46 UTC
**Status:** passed
**Re-verification:** No — initial goal-backward verification.

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | A consumer can query and create the distinct CGB profile and configuration and read its pinned identity, frame/input semantics, RGB24 layout, audio rate/channels, cadence, limits and capabilities without public ABI or enum changes. | VERIFIED | The adapter reports the CGB identity and contract fields; synthetic dispatch routes public query/create calls. The source consumer checks metadata and capabilities. The public header has no phase diff. |
| 2 | Source and relocated installed consumers exercise both header-selected modes, frame input/progress, independent RGB output, and complete stereo output through the public API. | VERIFIED | The public consumer exercises native-CGB and compatibility fixtures. The independent oracle is separate from the fixture builder. Source and relocated reports use the same core revision, fixture digest, profile and source fingerprint; all nine installed cases are recorded passed. |
| 3 | Invalid, unsupported, over-limit and undersized requests are distinguished; failed replacement/preflight calls preserve continuation and caller spans; wrong evidence cannot pass. | VERIFIED | Adapter admission and capacity/overflow checks precede guest work. Source refusal, boundary and wrong-oracle tests passed during this verification. The installed report records refusal, boundary and oracle cases passed; identity, stale-result and deliberate-output controls are required by the canonical validator. |
| 4 | The canonical route requires matching CGB source/installed evidence and preserves default-off, DMG, API 7 and API 8 regressions with existing workflow topology. | VERIFIED | The canonical check and validator require paired route identity and negative controls. Final recorded local results are 55/55 CTests and 68/68 required rows; the separate API 8 route recorded 17/17. No workflow job or dependency-topology change was made. |
| 5 | Public guidance records provenance and the exact local software-model boundary without broad game, hardware, perceptual, persistence, snapshot or platform claims. | VERIFIED | The support record, profile guide and fixture README specify the pinned source, generated fixture, rights/notices, RGB conversion and local macOS arm64 scope, and enumerate excluded claims. |

**Score:** 5/5 roadmap truths verified.

### Required Artifacts

| Artifact | Expected | Status | Details |
|---|---|---|---|
| src/gabbaboy_adapter.c | CGB profile metadata, admission, timing and output conversion | VERIFIED | Substantive adapter selects the CGB-CPU-E model, validates ROM admission, checks extents/capacity before guest execution, and converts RGB555 to caller RGB24. |
| src/synthetic.c | Public dispatch to the CGB adapter | VERIFIED | Profile discovery, capability query and instance creation recognize the CGB profile. |
| tests/installed-consumer/gabbaboy_session.c | Public consumer behavior, refusals and boundaries | VERIFIED | Tests metadata, colors, input, progress, audio, sentinel preservation, rejected replacement continuation and boundary statuses. |
| tests/installed-consumer/gabbaboy_fixture.h and gabbaboy_oracle.h | Generated fixture and independent expectations | VERIFIED | Separate builder and literal oracle; rights, digest and derivation are recorded in the fixture README. |
| tests/installed-consumer/relocate-gabbaboy.sh | Relocated installed consumer and isolation evidence | VERIFIED | Builds and runs from a moved prefix with checkout/build/staging unavailable; the current identity-bound report records all nine downstream cases passed. |
| cmake/ValidateGabbaBoyResults.cmake and tests/gabbaboy_result_controls.cmake | Fail-closed required-result pairing and negative controls | VERIFIED | Source/install identities and required rows are checked; package, result and oracle controls passed. |
| docs/support/gabbaboy-cgb-v1.md and fixture documentation | Truthful support and rights boundary | VERIFIED | Pin, rights, generated data, local target and non-claims are explicit. |

### Key Link Verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| Optional GabbaBoy package | Adapter profile | CMake option and GabbaBoy core target | WIRED | Dependency is optional/default-off; profile selects the pinned CGB-CPU-E model. |
| Public C calls | CGB adapter | Dispatch in src/synthetic.c | WIRED | Profile/capability queries and lifecycle calls use the adapter. |
| Generated fixture | Independent output check | Public source and installed consumers | WIRED | Fixture builder is separate from RGB/input/progress/audio expected values. |
| Installed package | Downstream consumer | Relocation script and moved prefix | WIRED | Package resolution is confined to the relocated prefix while checkout/build paths are denied. |
| Source/install reports | Canonical acceptance | scripts/check.sh and result validator | WIRED | Matching source, fixture, profile/configuration and package identity are required; negative controls reject substituted proof. |

### Data-Flow Trace

| Artifact | Data | Source | Produces expected output | Status |
|---|---|---|---|---|
| CGB frame conversion | Native RGB555 pixels | Pinned GabbaBoy frame into aligned adapter scratch | R/G/B bytes in caller-owned RGB24 rows; padding/tails remain untouched | FLOWING |
| CGB audio | Native stereo frames | Pinned GabbaBoy frame audio buffer | Complete interleaved S16 pairs bounded to 804 frames / 1,608 scalar values | FLOWING |
| Public consumer oracle | Generated fixture output | Literal fixture-derived expectations, separate from builder | Exact color, input/progress and silence/audio boundary assertions | FLOWING |

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|---|---|---|---|
| CGB session, refusal and output-boundary behavior; wrong-oracle, package and result controls | ctest --test-dir build/check --output-on-failure -R '(gabbaboy_cgb_source_session|gabbaboy_cgb_source_refusals|gabbaboy_cgb_source_boundaries|gabbaboy_source_oracle_controls|gabbaboy_package_modes|gabbaboy_package_controls|gabbaboy_result_controls)' | 7/7 passed in 20.83 seconds. The three CGB source tests each completed under 0.1 seconds. | PASS |

The final canonical identity record includes all 55 CTests and source/install outcome rows. The source route and latest matching installed route both bind commit 034bc3a47266436339637161f26f841638124e66, declared-input fingerprint 7a30d29467b69dd9f1db015254dadb61e3552a58268c96abf7fd547882fca098, GabbaBoy v0.3.0 revision a3f3390451f9a893aa47475f15a722ada86daaa6, and CGB fixture ed9bb56b9b761a48de26f7bd52d53401de28f35d3bcb894d6168ce919857c4ac. I recomputed the declared-input fingerprint and it matches both reports. The long canonical and API 8 suites were not repeated because final recorded runs cover this same fingerprint.

### Probe Execution

Not applicable. This is a native profile qualification, not a migration/tooling phase; its plans declare CTest consumer checks rather than probe scripts.

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|---|---|---|---|---|
| PROFILE-04 | 02-01 | CGB profile/configuration and identity metadata | SATISFIED | Adapter metadata and public query/create consumer assertions; CGB source/install reports. |
| PROFILE-05 | 02-01, 02-02 | RGB24 layout, stride, cadence and frame input without ABI changes | SATISFIED | Public profile fields; RGB conversion, stride/boundary and frame assertions. |
| PROFILE-06 | 02-02 | ROM-header-selected CGB/compatibility mode and safe unsupported-mode refusal | SATISFIED | Probe/admission path and public refusal/continuation test. |
| OUTPUT-01 | 02-01, 02-02 | Independent RGB555 expansion and caller-span boundaries | SATISFIED | Literal oracle, exact RGB assertions, padding/capacity tests and wrong-oracle control. |
| OUTPUT-02 | 02-01, 02-02 | Frame progress, input and bounded complete stereo output | SATISFIED | Public source/installed consumer reports and current source session test. |
| OUTPUT-03 | 02-02 | Status classification and preservation on refused requests | SATISFIED | Refusal and boundary tests verify continuation and untouched caller spans. |
| CONS-02 | 02-03 | Matching source and relocated installed consumers | SATISFIED | Route reports bind the same core, fixture, profile and source fingerprint; installed report records nine passing cases and path isolation. |
| COMPAT-02 | 02-03 | Default-off, DMG, API 7 and API 8 regressions | SATISFIED | Canonical 55-test and separate API 8 17-test final records; package-mode control passed. |
| CI-02 | 02-03 | Required source/install evidence and negative controls in existing route | SATISFIED | Canonical result manifest and validator; focused package/result controls passed. |
| DOC-02 | 02-03 | Exact profile, provenance, local limits and exclusions | SATISFIED | Public guide, CGB support record, fixture rights and digest record. |

### Test Quality Audit

| Test File | Linked Requirements | Active | Skipped | Circular Oracle | Assertion Level | Verdict |
|---|---|---:|---:|---|---|---|
| tests/installed-consumer/gabbaboy_session.c | PROFILE-04/05/06, OUTPUT-01/02/03 | Yes | 0 | No; literal expectations are in a separate oracle header | Behavioral/value | PASS |
| tests/installed-consumer/relocate-gabbaboy.sh | CONS-02, CI-02 | Yes | 0 | No; it reuses the consumer oracle and binds installed artifacts | End-to-end | PASS |
| tests/gabbaboy_result_controls.cmake | CI-02 | Yes | 0 | No; it mutates evidence inputs to require fail-closed outcomes | Negative control | PASS |

No requirement-linked disabled test or circular expected-value generator was found.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|---|---|---|---|---|
| — | — | No unreferenced TODO/FIXME/XXX or placeholder markers found in the verified implementation and documentation. | — | — |

### Human Verification Required

N/A — this SDK/profile phase has no user-facing application or subjective acceptance step. All selected acceptance criteria have automated consumer and evidence checks. No maintainer UAT is due.

### Gaps Summary

No goal gaps were found within the selected scope. Qualification remains limited to the pinned CGB-CPU-E software model, project-generated fixtures and local macOS arm64 source/relocated installed routes. CGB game-level compatibility, physical/perceptual accuracy, persistence, snapshots, browser, other operating systems and hosted CI remain unqualified or out of scope; those exclusions do not contradict the v1.1 requirements.

---

_Verified: 2026-11-13 16:17:46 UTC_
_Verifier: the agent (gsd-verifier)_

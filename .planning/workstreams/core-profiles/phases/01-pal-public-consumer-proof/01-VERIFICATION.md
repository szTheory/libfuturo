---
phase: 01-pal-public-consumer-proof
verified: 2026-11-11T21:19:07Z
status: passed
score: 7/7 must-haves verified
covered_files:
  - .planning/workstreams/core-profiles/phases/01-pal-public-consumer-proof/01-01-PLAN.md
  - .planning/workstreams/core-profiles/phases/01-pal-public-consumer-proof/01-01-SUMMARY.md
  - .planning/workstreams/core-profiles/phases/01-pal-public-consumer-proof/01-02-PLAN.md
  - .planning/workstreams/core-profiles/phases/01-pal-public-consumer-proof/01-02-SUMMARY.md
  - .planning/workstreams/core-profiles/phases/01-pal-public-consumer-proof/01-03-PLAN.md
  - .planning/workstreams/core-profiles/phases/01-pal-public-consumer-proof/01-03-SUMMARY.md
  - CMakeLists.txt
  - cmake/ValidateMuhtariApi8Results.cmake
  - scripts/check-muhtari-api8.sh
  - scripts/source-worktree-fingerprint.sh
  - src/libfuturo_internal.h
  - src/muhtari_adapter.c
  - src/synthetic.c
  - tests/installed-consumer/CMakeLists.txt
  - tests/installed-consumer/muhtari_fixture.h
  - tests/installed-consumer/muhtari_pal.c
  - tests/installed-consumer/muhtari_pal_oracle.h
  - tests/installed-consumer/relocate-muhtari-api8-consumer-stage.sh
  - tests/installed-consumer/relocate-muhtari-api8.sh
  - tests/muhtari_api8_result_controls.cmake
  - tests/muhtari_api8_source_fingerprint_controls.sh
covered_digest: "v4:sha256:3ba1e3bb6c92cebe69241c19d740e487b60aace1ca5a8894c4acde1cee224674"
behavior_unverified: 0
overrides_applied: 0
decision_coverage: {honored: 0, total: 0, not_honored: []}
human_verification: []
---

# Phase 1: PAL Public Consumer Proof Verification Report

**Phase Goal:** A host integrator can safely run one explicit PAL profile through the existing public API and independently installed package on macOS arm64, with exact output evidence and unchanged NTSC behavior.
**Verified:** 2026-11-11T21:19:07Z
**Status:** Passed
**Re-verification:** No — initial verification

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | API 8 exposes the separately named `muhtari-pal-v1` profile and `muhtari-pal-joystick-default` configuration with the pinned Muhtari v0.12.0 identity, 320x292 INDEX8, 3,546,894/71,051 cadence, 48 kHz mono S16 audio, and 962-sample capacity; API 7/default-off and API 8 NTSC selectors remain unchanged. | ✓ VERIFIED | Public PAL consumer assertions in `tests/installed-consumer/muhtari_pal.c`; profile routing and metadata in `src/synthetic.c` and `src/muhtari_adapter.c`; source and installed route reports in run `api8-20261111T211112Z-19824`. |
| 2 | A public PAL session loads the generated project-owned A78 fixture and produces all 292 rows plus the independent literal pixel/PCM oracle and expected initial partial and steady 961/962 audio cadence. | ✓ VERIFIED | Source and relocated installed PAL consumers both passed. The oracle is in `tests/installed-consumer/muhtari_pal_oracle.h`; the exact run records `muhtari_api8_pal_profile` and installed PAL profile pass results. |
| 3 | Unknown/cross-profile configurations, undersized video/audio spans, PAL snapshot requests, and PAL battery-media operations are refused before progress or caller-buffer writes; PAL snapshot and battery capability remain unavailable. | ✓ VERIFIED | Public negative controls in `tests/installed-consumer/muhtari_pal.c`, registered in the source and installed API 8 inventories; fresh source and installed route results passed. |
| 4 | Refusing a PAL configuration load on a live NTSC session preserves the existing NTSC identity, continuation, and output against a control session. | ✓ VERIFIED | The public consumer runs the rejected PAL-configuration load against a live NTSC subject and control for four frames, checking matching continuation/output. This proves the explicit profile-refusal case. |
| 5 | API 7/default-off behavior and API 8 NTSC snapshot compatibility regressions pass, while PAL does not gain those NTSC-only capabilities. | ✓ VERIFIED | Saved host-access `./scripts/check.sh` results: 40/40 CTests and 51/51 required rows passed. The API 8 NTSC snapshot route passed in the fresh API 8 run; PAL capability refusals are separately asserted by the PAL consumer. |
| 6 | Source and independently installed, relocated consumers produce identity-bound PAL evidence for the same dependency, profile/configuration, fixture, source/build, binaries, and results. | ✓ VERIFIED | Fresh unfiltered API 8 run `api8-20261111T211112Z-19824`; both reports pass and bind source commit `9b15ecca701db382582c4b420a2b0891c9906620` and the same nonempty source fingerprint `sha256:c2db2b6be9c41414ad6bd30f95dbc155dcbba4841eaacd3a77aedf715d953ffe`. Source CTest passed 17/17; relocated installed CTest passed 7/7. |
| 7 | Phase 1 acceptance is limited to local macOS arm64 proof; native Linux and hosted CI qualification and the public guide remain Phase 2 work. | ✓ VERIFIED | The fresh reports target macOS arm64. The roadmap assigns CI-01 and DOC-01 to Phase 2, and the exact tested-source/authorized-ref/workflow mapping for hosted Linux is still pending. |

**Score:** 7/7 truths verified (0 present, behavior-unverified)

### Required Artifacts

| Artifact | Expected | Status | Details |
|---|---|---|---|
| `src/muhtari_adapter.c` | Profile-aware metadata, creation, load, bounded output, and capability behavior | ✓ VERIFIED | Substantive PAL routing and validation; invoked by the public dispatcher and exercised through public consumers. |
| `tests/installed-consumer/muhtari_pal.c` | Public API PAL oracle and refusal consumer | ✓ VERIFIED | Exercises metadata, load, every row, audio cadence, guards, refusal paths, and NTSC control continuation. |
| `tests/installed-consumer/muhtari_pal_oracle.h` | Independent literal fixture oracle | ✓ VERIFIED | Literal pixel/PCM expectations and cadence data; not computed from the adapter under test. |
| `tests/installed-consumer/CMakeLists.txt` | Relocated PAL consumer registration | ✓ VERIFIED | Registers and executes the same public consumer against the relocated installed package. |
| `cmake/ValidateMuhtariApi8Results.cmake` | Fail-closed evidence identity validator | ✓ VERIFIED | Requires successful source and installed PAL evidence with matching identity and artifact bindings. |
| `scripts/check-muhtari-api8.sh` | Canonical unfiltered API 8 source/installed route | ✓ VERIFIED | Requires the PAL route and mutation controls; final exact-HEAD run passed. Its fingerprint helper now includes tracked and untracked inputs across declared build roots. |

### Key Link Verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| `src/synthetic.c` | `src/muhtari_adapter.c` | Carries selected profile through lookup, configuration resolution, capabilities, creation, load, metadata, and advance | ✓ WIRED | API 8 PAL routing is selected explicitly; API 7 remains NTSC-only. |
| `tests/installed-consumer/muhtari_pal.c` | Public `lf_*` API / dispatcher | Consumer selects and exercises PAL using only public declarations | ✓ WIRED | Consumer includes the public header and calls the shipped API. |
| `tests/installed-consumer/muhtari_pal.c` | `tests/installed-consumer/muhtari_pal_oracle.h` | Compares API output with independent literal values | ✓ WIRED | The plan expressed this assertion link in the reverse direction (`adapter -> oracle`); the actual data flow is public API output compared by the consumer to the independent oracle, with no production dependency on test code. |
| `tests/installed-consumer/muhtari_pal.c` | `src/muhtari_adapter.c` | Negative controls assert refusal before guest progress or output mutation | ✓ WIRED | Public operation results, sentinels, and follow-on output are checked. |
| `tests/installed-consumer/muhtari_pal.c` | `src/synthetic.c` | Failed PAL configuration load on live NTSC subject/control | ✓ WIRED | Matching continuation and output are asserted after the refused profile change. |
| `tests/installed-consumer/muhtari_pal.c` | `tests/installed-consumer/CMakeLists.txt` | Same consumer and oracle compiled for relocated package | ✓ WIRED | Installed inventory and execution include the PAL test. |
| `scripts/check-muhtari-api8.sh` | `cmake/ValidateMuhtariApi8Results.cmake` | Passes source and installed reports to required identity validation | ✓ WIRED | Final route reports both required consumer results and passed the validator. |

### Data-Flow Trace (Level 4)

| Artifact | Data variable | Source | Produces real data | Status |
|---|---|---|---|---|
| Source PAL consumer | Video and PCM buffers | Pinned Muhtari v0.12.0 through the LibFuturo adapter and public API | Yes | ✓ FLOWING |
| Relocated PAL consumer | Video and PCM buffers | Installed LibFuturo/core package resolved from the moved prefix | Yes | ✓ FLOWING |
| PAL oracle | Expected pixels, PCM, and sample cadence | Independent literal expectations for the project-owned generated fixture | Yes | ✓ FLOWING |

### Behavioral Spot-Checks

| Behavior | Command/evidence | Result | Status |
|---|---|---|---|
| Source and relocated installed PAL consumers, required evidence identity, NTSC regression, and unfiltered API 8 route | `./scripts/check-muhtari-api8.sh`; `build/muhtari-api8/evidence/api8-20261111T211112Z-19824/` | Exit 0; source 17/17 and installed 7/7 CTests passed; both identity-bound reports passed with matching source commit and fingerprint | ✓ PASS |
| API 7/default-off and existing API 8 NTSC compatibility regressions | Saved host-access `./scripts/check.sh` results in `build/check/ctest-results.junit.xml` and `build/check/required-results.tsv` | 40/40 CTests and 51/51 required result rows passed | ✓ PASS |
| Fingerprint mutation controls added by the review fix | Required `muhtari_api8_source_fingerprint_controls` test in the fresh API 8 route | Tracked/staged, ordinary and ignored untracked input mutations detected; stable repeats, out-of-root exclusion, fail-closed behavior, and digest-only output passed | ✓ PASS |

The earlier sandboxed `./scripts/check.sh` attempt is kept separate: AVFAudio initialization failed in that sandbox and two dependent checks did not pass there. A read-only host-access component probe and the unchanged canonical host-access rerun produced the passing 40/40 and 51/51 evidence above; the sandbox failure is not counted as a product pass.

### Failure Scope

The live-session preservation test covers a PAL configuration mismatch on an existing NTSC session; LibFuturo refuses it before calling the core load. Separately, the authorized read-only Muhtari v0.12.0 source shows `muhtari_load` stages its input before applying it (`src/instance.c:317-416`, `src/cart.c:832-885`) and documents the allocation-failure guarantee (`src/internal.h:670-675`). This upstream transactional guarantee is not profile-refusal test coverage, and Phase 1 does not claim arbitrary-core load-failure behavior.

### Probe Execution

Not applicable. The phase declares no migration or probe-based checks; the public-consumer and canonical route tests above are the behavioral evidence.

### Requirements Coverage

| Requirement | Source plan | Description | Status | Evidence |
|---|---|---|---|---|
| PROFILE-01 | 01-01 | Exact PAL profile/configuration metadata and unchanged selectors | ✓ SATISFIED | Public consumer assertions and fresh source/installed API 8 route reports. |
| PROFILE-02 | 01-01 | Explicit PAL load, complete video rows, and bounded oracle-matched audio | ✓ SATISFIED | Source and relocated installed public consumers match the literal oracle and cadence. |
| PROFILE-03 | 01-02 | Invalid configuration, undersized spans, snapshots, and failed-load preservation | ✓ SATISFIED | Negative controls assert refusals, untouched buffers/progress, and NTSC control continuation. |
| CONS-01 | 01-03 | Source and relocated installed proof with exact evidence identity | ✓ SATISFIED | Fresh source and installed reports bind the same commit/fingerprint and pass the required validator. |
| COMPAT-01 | 01-02 | API 7/default-off and API 8 NTSC snapshot regressions; PAL remains unsupported for snapshots | ✓ SATISFIED | Host-access API 7/default-off check and fresh API 8 compatibility suite passed; PAL refusal assertions passed. |

CI-01 and DOC-01 are not Phase 1 requirements and remain pending in Phase 2. Native Linux/hosted qualification requires the exact tested source commit to map to an authorized remote ref containing the selected workflow; the public guide must describe only targets actually verified.

### Test Quality Audit

| Test file | Linked requirements | Active | Skipped | Circular | Assertion level | Verdict |
|---|---|---:|---:|---|---|---|
| `tests/installed-consumer/muhtari_pal.c` | PROFILE-01/02/03, CONS-01, COMPAT-01 | Yes | 0 disabled tests | No | Value and multi-step behavior | PASS |
| `tests/installed-consumer/muhtari_pal_oracle.h` | PROFILE-02, CONS-01 | Yes | N/A | No | Literal value oracle | PASS |
| `tests/muhtari_api8_result_controls.cmake` | CONS-01 | Yes | 0 disabled tests | No | Identity mutation rejection | PASS |

Disabled requirement tests: 0. Circular expected-output generators: 0. The validator mutation control creates temporary malformed evidence as negative inputs; it does not generate expected PAL output. No test-quality blocker found.

### Decision Coverage

No trackable decisions were declared for this phase (`0/0`); the decision-coverage query reported that there was nothing to reconcile.

### Anti-Patterns Found

None. The scan found no unresolved debt markers, placeholder implementations, disabled requirement tests, or hardcoded empty data flowing to output.

### Human Verification Required

None. This core/API phase has no visual or user-facing interaction criterion, and every acceptance behavior is covered by passing agent-run evidence. No user UAT is required.

### Gaps Summary

No Phase 1 gaps remain. Phase 1 is verified complete for the local macOS arm64 source and relocated installed consumer. Phase 2 remains open for canonical native Linux/hosted qualification and the public profile guide; its exact-source/ref/workflow gate is not closed by this local result.

---

_Verified: 2026-11-11T21:19:07Z_  
_Verifier: the agent (gsd-verifier)_

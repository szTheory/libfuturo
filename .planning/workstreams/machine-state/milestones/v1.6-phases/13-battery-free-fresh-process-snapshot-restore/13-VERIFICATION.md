---
phase: 13-battery-free-fresh-process-snapshot-restore
verified: 2026-11-07T06:51:32Z
status: passed
score: 17/17 must-haves verified
covered_files:
  - .planning/workstreams/machine-state/phases/13-battery-free-fresh-process-snapshot-restore/13-01-PLAN.md
  - .planning/workstreams/machine-state/phases/13-battery-free-fresh-process-snapshot-restore/13-01-SUMMARY.md
  - .planning/workstreams/machine-state/phases/13-battery-free-fresh-process-snapshot-restore/13-02-PLAN.md
  - .planning/workstreams/machine-state/phases/13-battery-free-fresh-process-snapshot-restore/13-02-SUMMARY.md
  - .planning/workstreams/machine-state/phases/13-battery-free-fresh-process-snapshot-restore/13-03-PLAN.md
  - .planning/workstreams/machine-state/phases/13-battery-free-fresh-process-snapshot-restore/13-03-SUMMARY.md
  - .planning/workstreams/machine-state/phases/13-battery-free-fresh-process-snapshot-restore/13-04-PLAN.md
  - .planning/workstreams/machine-state/phases/13-battery-free-fresh-process-snapshot-restore/13-04-SUMMARY.md
  - .planning/workstreams/machine-state/phases/13-battery-free-fresh-process-snapshot-restore/13-05-PLAN.md
  - .planning/workstreams/machine-state/phases/13-battery-free-fresh-process-snapshot-restore/13-05-SUMMARY.md
  - CMakeLists.txt
  - build/check/ctest-inventory.json
  - build/check/ctest-output.log
  - build/check/ctest-results.junit.xml
  - build/check/fresh-process-source-report.txt
  - build/check/relocation-reports/relocate-libfuturo-relocate.rOpX4C.txt
  - build/check/required-results.tsv
  - build/check/verification-identity.txt
  - cmake/CheckContract.cmake
  - cmake/CheckInstrumentationScope.cmake
  - cmake/ExpectNesturbatorFreshProcessSnapshot.cmake
  - cmake/ValidateRequiredResults.cmake
  - docs/contract.md
  - docs/nesturbator-profile.md
  - scripts/check.sh
  - src/libfuturo_internal.h
  - src/nesturbator_adapter.c
  - src/sha256.c
  - src/sha256.h
  - tests/installed-consumer/nesturbator_session.c
  - tests/installed-consumer/relocate-consumer.sh
  - tests/nesturbator_fresh_process_supervisor.sh
  - tests/nesturbator_session.c
  - tests/nesturbator_supervisor_controls.sh
covered_digest: "v4:sha256:56af2251912b857a08aaa713e8abfc8ecefbff6b182ebcd06b5baee4e67d2e6f"
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: passed
  previous_score: "17/17"
  gaps_closed: []
  gaps_remaining: []
  regressions: []
decision_coverage:
  honored: 9
  total: 9
  not_honored: []
---

# Phase 13: Battery-Free Fresh-Process Snapshot Restore Verification Report

**Phase Goal:** A LibFuturo host can resume the selected battery-free machine snapshot in a fresh process after orderly shutdown, accepting only matching stable identity and preserving the receiver on refusal.

**Verified:** 2026-11-07T06:51:32Z
**Status:** passed
**Refresh:** The prior report had no gaps, so must-haves were re-established from the current roadmap and all five plans. This refresh uses current evidence; the previous Nov 6 run is historical.

## Goal Achievement

### Observable Truths

The 17 plan must-haves were verified against the current code and the current canonical run. All five roadmap success criteria are represented by these truths and are covered through both required consumer boundaries.

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | Source Process A captures, writes and closes the checkpoint, destroys its instance, and exits before Process B reopens the exact bytes into a fresh instance. | ✓ VERIFIED | Source consumer closes the file successfully, destroys the instance, and emits its success marker before returning. The supervisor waits for A to exit, validates the close/destroy/success markers and checkpoint bytes, then starts B. The current source report records A/B exit 0 and a matching reopened checkpoint. |
| 2 | Restore identity binds envelope version, exact LibFuturo/core builds, native format, profile, effective configuration/options, and exact loaded-content digest; load epoch is same-instance-only. | ✓ VERIFIED | src/nesturbator_adapter.c preflights these fields before native restore and checks the epoch only when the instance-origin token matches. It commits the candidate content digest only after native load succeeds. Current source and installed reports contain their route-specific build IDs and matching identity fields. |
| 3 | Process B restores matching state and matches independent literal frame, tick, video and audio continuation; a deliberately wrong oracle fails. | ✓ VERIFIED | Both consumers compare against literal expected continuation. Current source and installed reports record successful continuation and wrong-oracle rejection with exit status 1; the source CTest and required-result controls are recorded as passed. |
| 4 | The relocated installed consumer completes the same orderly A/B restart through the public API. | ✓ VERIFIED | tests/installed-consumer/nesturbator_session.c includes the installed public header and uses lf_* calls. The current installed report records successful separate A/B exits, checkpoint reopen, restore and literal continuation. |
| 5 | The installed route depends only on moved consumer/package artifacts while checkout, build and staging are unavailable. | ✓ VERIFIED | The current installed report records those three paths unavailable for the fresh-process stage and binds the moved LibFuturo/core archives, consumer, supervisor, helper and package configuration by SHA-256. |
| 6 | Source and installed routes use the same literal oracle in meaning, and both reject a deliberately wrong expected value. | ✓ VERIFIED | The source and installed consumers carry corresponding frame/tick/video/audio expectations. Both current reports record wrong-oracle rejection; required-result validation checks both markers. |
| 7 | Wrong LibFuturo/core build, profile, configuration/options, and other identity mismatches are refused without changing receiver continuation. | ✓ VERIFIED | The source report has named refusal rows, zero native-attempt deltas for envelope identity preflight, and literal continuation after each refusal. The installed report records public refusal and unchanged literal continuation without claiming the private guard. |
| 8 | A valid, same-length, different battery-free content image is rejected by digest identity; only the source route claims pre-native ordering. | ✓ VERIFIED | Both reports record a generated 24,592-byte battery-free, route-eligible alternate with a different SHA-256 and preserved continuation after refusal. Source native-attempt evidence shows the digest mismatch does not reach native restore. |
| 9 | Truncated envelope and full-length corrupt native payload are separate refusal cases that preserve the receiver. | ✓ VERIFIED | Both current reports contain separate truncation and native-payload-corruption rows followed by literal continuation. The exact pinned core source at 2338608ab184f040620a30d17756f5e06a42d4e3 performs validation before its apply pass, which cannot fail. |
| 10 | Exact snapshot extent is accepted; short, oversized, overflowing, malformed, unsupported-version and native-format inputs fail closed. | ✓ VERIFIED | Current source and installed reports contain an accepted valid_exact_extent row and named rejected extent/format rows. Source preflight rejects have zero native-attempt deltas. |
| 11 | Both route reports bind the exact release/source, builds, envelope/native format, profile/configuration/options, content/checkpoint digests, target and actual artifacts. | ✓ VERIFIED | The current source and installed reports are bound from build/check/verification-identity.txt by matching report SHA-256 values. They identify Nesturbator v0.1.12 at the required full commit, profile nesturbator-ntsc-v1, configuration nesturbator-default, generated fixture and Darwin/arm64 target. |
| 12 | Required-result validation rejects missing, mismatched, failed, skipped, reordered, timed-out, cancelled, bad-hash and wrong-oracle evidence. | ✓ VERIFIED | cmake/ValidateRequiredResults.cmake contains these named negative controls. The current required_result_controls CTest passed, and ctest-output.log records the fresh-process control cases as passing. |
| 13 | The canonical local check requires both fresh-process routes and preserves the existing required tests. | ✓ VERIFIED | The latest `./scripts/check.sh` completed with exit 0. Its CTest JUnit records 39 tests, 0 failures and 0 skipped; `required-results.tsv` has 48/48 required rows passed. The Nov 6 report's 37/37 and 46/46 counts are historical. |
| 14 | Public contract and Nesturbator profile state the same stable identity fields and epoch limit. | ✓ VERIFIED | docs/contract.md and docs/nesturbator-profile.md enumerate the envelope/build/core/native-format/profile/configuration/options/content identity and limit epoch comparison to the same instance. Contract traceability is recorded as passing. |
| 15 | Both documents state host-owned checkpoint I/O and only successful close plus orderly restart, without crash/power-loss durability claims. | ✓ VERIFIED | The contract and profile assign write/close/reopen to the host and explicitly exclude abrupt termination, fsync and power-loss durability. |
| 16 | Both documents preserve the exact local macOS arm64 pin, unkeyed integrity limits, trusted in-process core boundary and no portable/shared snapshot-format promise. | ✓ VERIFIED | Current documentation specifies the selected pin/profile/configuration and local target, describes SHA-256/CRC as non-authenticating checks, and disclaims portability, a stable shared format, sandboxing and crash isolation. |
| 17 | Every requirement ID declared by the five Phase 13 plans has implementation evidence, with current requirement ownership preserved. | ✓ VERIFIED | The roadmap declares SNAP-09 through SNAP-13, QUAL-02 and DOC-02; the evidence below covers all seven. REQUIREMENTS.md currently assigns SNAP-09, QUAL-02 and DOC-02 to active Phase 13.1. This report leaves that ledger and Phase 13.1 state unchanged. |

The current aggregate reports list a-exit before the parsed checkpoint-close row because the supervisor records A's exit and then parses its buffered child output. The consumer emits the close marker, destroys the instance, and reports success before returning; the supervisor validates that producer-marker order and only then appends B-start. This is report serialization order, not an early B launch.

**Score:** 17/17 truths verified (0 present, behavior-unverified).

### Deferred Items

None. No Phase 13 goal gaps remain to defer. Phase 13.1 remains a separate active closure phase.

### Required Artifacts

The owner query verified all 14 declared artifact instances across the five plans (11 unique paths). Each exists and passed its substantive-content check; wiring is traced below.

| Artifact | Expected | Status | Details |
|---|---|---|---|
| src/sha256.c | Private owned SHA-256 implementation | ✓ VERIFIED | Original FIPS 180-4 implementation with project license/provenance; CMake links it into the library; source consumer includes independent known-answer vectors. |
| tests/nesturbator_fresh_process_supervisor.sh | Bounded A/B supervisor | ✓ VERIFIED | Checks producer exit, close/destroy/success markers, exact checkpoint bytes/digest, named refusal rows and gates B on validated A evidence. |
| tests/nesturbator_session.c | Source public consumer and oracle | ✓ VERIFIED | Capture/restore process modes, literal continuation, refusal matrix and private native-attempt seam. |
| src/nesturbator_adapter.c | Stable identity preflight | ✓ VERIFIED | Hashes exact content bytes, commits digest after native load success, preflights identity/bounds and updates continuation only after native restore succeeds. |
| tests/installed-consumer/nesturbator_session.c | Installed public consumer | ✓ VERIFIED | Uses installed public lf_* API for A/B lifecycle, literal continuation and public refusal preservation. |
| cmake/ExpectNesturbatorFreshProcessSnapshot.cmake | Required source CTest wrapper | ✓ VERIFIED | Invokes the shared supervisor, checks successful evidence and runtime identity, and writes the source report. |
| tests/installed-consumer/relocate-consumer.sh | Relocated installed route | ✓ VERIFIED | Copies and invokes the supervisor within the moved consumer route and records actual artifact hashes. |
| cmake/ValidateRequiredResults.cmake | Fail-closed result validation | ✓ VERIFIED | Validates current source/installed route reports, identities, event rows, artifact hashes and failure controls. |
| scripts/check.sh | Canonical local gate | ✓ VERIFIED | Requires the source CTest, relocated fresh-process route and required-result validation. |
| docs/contract.md | Public snapshot contract | ✓ VERIFIED | Stable identity, host I/O, orderly restart and limitations documented. |
| docs/nesturbator-profile.md | Profile-specific contract | ✓ VERIFIED | Same identity policy, exact pin/target and evidence limits documented. |

### Key Link Verification

The automatic key-link matcher found 3/10 literal references. It missed semantic links that cross C compilation, command-line modes or report files; each was traced manually against the call site and current report pipeline. All 10 declared links are wired.

| From | To | Via | Status | Details |
|---|---|---|---|---|
| src/nesturbator_adapter.c | src/sha256.c | SHA helper call and CMake target source | ✓ WIRED | Adapter includes sha256.h and calls lf_sha256_bytes; both source units are in the library target. |
| tests/nesturbator_fresh_process_supervisor.sh | tests/nesturbator_session.c | A/B consumer modes | ✓ WIRED | Supervisor launches the supplied consumer executable with capture/restore modes; the source consumer dispatches those modes. |
| CMakeLists.txt | tests/nesturbator_fresh_process_supervisor.sh | Required CTest wrapper | ✓ WIRED | nesturbator_fresh_process_snapshot invokes the CMake wrapper with the supervisor path and a 120-second timeout. |
| tests/installed-consumer/relocate-consumer.sh | tests/nesturbator_fresh_process_supervisor.sh | Relocated supervisor copy | ✓ WIRED | Relocation copies the supervisor and process helper into the moved route, then invokes that copy with the moved consumer. |
| tests/installed-consumer/nesturbator_session.c | include/libfuturo/libfuturo.h | Public API | ✓ WIRED | The installed consumer includes the public header and uses public capability, load, capture, restore, advance and destroy calls. |
| tests/nesturbator_session.c | src/nesturbator_adapter.c | Private native-attempt test seam | ✓ WIRED | The test build reads the adapter's restore-attempt counter; the adapter increments it immediately before native restore. |
| tests/installed-consumer/nesturbator_session.c | include/libfuturo/libfuturo.h | Public refusal and continuation checks | ✓ WIRED | Each installed refusal uses the public restore API and checks subsequent literal continuation; no private ordering claim is made. |
| tests/nesturbator_fresh_process_supervisor.sh | cmake/ValidateRequiredResults.cmake | Report-field interface | ✓ WIRED | Supervisor fields are serialized into the source/installed reports; scripts/check.sh supplies both reports to the validator, which rejects missing or mismatched fields. |
| scripts/check.sh | tests/installed-consumer/relocate-consumer.sh | Canonical relocated route | ✓ WIRED | The canonical gate invokes the relocation script for fresh-process snapshot evidence and then runs the required-result validator. |
| docs/contract.md | docs/nesturbator-profile.md | Shared identity/lifecycle contract | ✓ WIRED | Both documents state the same policy; contract_traceability checks the documented identity, epoch, capability and consumer evidence links. |

**Wiring:** 10/10 connections manually verified.

### Data-Flow Trace (Level 4)

| Artifact | Data | Source | Produces real data | Status |
|---|---|---|---|---|
| Source and installed consumers | Fixture, snapshot bytes and continuation | Generated battery-free NROM passed through public LibFuturo load/capture/restore/advance calls | Yes; exact content and checkpoint digests are recorded per route | ✓ FLOWING |
| Source and installed reports | Runtime identity, process statuses, checkpoint and artifact hashes | Actual child output, reopened checkpoint bytes and moved package artifacts | Yes; current route reports and artifacts are SHA-256 bound in verification-identity.txt | ✓ FLOWING |
| UI-rendered values | N/A | This phase has no UI surface | N/A | N/A |

### Behavioral Spot-Checks

No tests were run during this verification, as requested. These checks use the current completed canonical run artifacts, not SUMMARY claims.

| Behavior | Current evidence | Result | Status |
|---|---|---|---|
| Source A/B restore, literal continuation, refusal preservation and wrong-oracle rejection | build/check/ctest-results.junit.xml, build/check/fresh-process-source-report.txt | Source route and named CTest recorded passed; A/B exit 0; wrong oracle exit 1 | ✓ PASS |
| Relocated installed A/B route and refusal matrix | build/check/required-results.tsv, build/check/relocation-reports/relocate-libfuturo-relocate.rOpX4C.txt | Required installed route passed; moved-only report binds checkpoint and package artifacts | ✓ PASS |
| Missing/mismatched/failed route evidence controls | build/check/ctest-output.log, required_result_controls | CTest recorded pass; required-result controls passed | ✓ PASS |
| Canonical current suite and results | Latest `./scripts/check.sh`; JUnit and TSV | Exit 0; 39/39 CTests and 48/48 required results passed | ✓ PASS |

The earlier run under unrelated test load was inconclusive and is not used as acceptance evidence or treated as a product regression. The current canonical run followed the external suites' natural completion; no sibling-checkout output is used here.

### Test Quality Audit

Requirement-linked source and installed consumers, the shared supervisor/control scripts, and the result validator were checked for disabled tests and circular expected-value generation. Fixture/checkpoint file writes exercise the host-owned lifecycle; expected continuation remains fixed in literals/macros and the negative wrong-oracle controls fail as intended.

| Test File | Linked Req | Active | Skipped | Circular | Assertion Level | Verdict |
|---|---|---|---:|---|---|---|
| `tests/nesturbator_session.c` and `tests/nesturbator_fresh_process_supervisor.sh` | SNAP-09–13, QUAL-02 | 3 named source CTests passed: A/B, refusal matrix, oracle control | 0 | No | Behavioral/value | ✓ PASS — literal continuation, refusal preservation, and wrong-oracle rejection are exercised. |
| `tests/installed-consumer/nesturbator_session.c` and `tests/installed-consumer/relocate-consumer.sh` | SNAP-09, SNAP-11–13, QUAL-02 | Required relocated A/B route passed | 0 | No | Behavioral/value | ✓ PASS — public API results, moved-package isolation, literal continuation, and wrong-oracle rejection are recorded. |
| `tests/nesturbator_supervisor_controls.sh` | SNAP-09, QUAL-02 | Supervisor-control CTest passed | 0 | No | Behavioral | ✓ PASS — invalid event/order cases stop before B; valid order reaches B. |
| `cmake/ValidateRequiredResults.cmake` | QUAL-02 | `required_result_controls` passed | 0 | No | Behavioral/value | ✓ PASS — missing, mismatched, failed, skipped, timeout, cancellation, bad-hash, and wrong-oracle evidence controls are exercised. |

**Disabled tests on requirements:** 0 → no linked case relies on a skipped test.
**Circular patterns detected:** 0 → fixture/checkpoint writes do not generate expected continuation values.
**Insufficient assertions:** 0 → behavioral routes compare literal frame, tick, video, and audio results and include negative controls.

### Probe Execution

No Phase 13 plan or summary declares a probe path, and no conventional `scripts/*/tests/probe-*.sh` file is present. Not applicable; no probe was run.

### Requirements Coverage

The implementation evidence below satisfies the Phase 13 outcomes. Current traceability ownership is preserved: REQUIREMENTS.md maps SNAP-09, QUAL-02 and DOC-02 to Phase 13.1 while that closure phase remains active. This report does not edit the requirements ledger or mark Phase 13.1 complete.

| Requirement | Source Plan | Description | Status | Evidence |
|---|---|---|---|---|
| SNAP-09 | 13-01, 13-02, 13-04 | Host closes a battery-free checkpoint and restores it in fresh Process B. | ✓ SATISFIED in current code/evidence; ledger closure remains with Phase 13.1 | Both current process reports; canonical CTest and relocated route rows passed. |
| SNAP-10 | 13-01, 13-03, 13-05 | Stable identity accepts only exact build, native format, profile, configuration/options and content. | ✓ SATISFIED | Adapter preflight and current source/installed identity reports. |
| SNAP-11 | 13-03, 13-04 | Identity mismatches and same-length different content are refused with preserved continuation. | ✓ SATISFIED | Named rows, source native-attempt deltas and literal continuation in both routes. |
| SNAP-12 | 13-03, 13-04 | Corrupt and truncated inputs are refused while preserving continuation. | ✓ SATISFIED | Distinct report rows and exact pinned loader validate-before-apply implementation. |
| SNAP-13 | 13-01, 13-02, 13-04 | Independent literal frame/tick/video/audio continuation; wrong oracle fails. | ✓ SATISFIED | Literal consumer expectations, both wrong-oracle controls, current route reports. |
| QUAL-02 | 13-01, 13-02, 13-04, 13-05 | Source and relocated installed route evidence binds exact pin, profile, content, target and artifacts. | ✓ SATISFIED in current code/evidence; ledger closure remains with Phase 13.1 | Current source/installed reports and verification-identity hashes; required-result controls passed. |
| DOC-02 | 13-05 | Contract and selected profile communicate consistent identity and limits. | ✓ SATISFIED in current docs/evidence; ledger closure remains with Phase 13.1 | Both documents and passing contract_traceability record. |

All seven IDs are declared across Phase 13 plans; no requirement mapped to Phase 13 is absent from the plan set. The three IDs assigned to Phase 13.1 remain tracked there.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|---|---|---|---|---|
| — | — | No debt markers, placeholders, empty implementations or disabled requirement tests found in Phase 13 implementation files. | — | None |

The expected continuation values are fixed literals in the source and installed consumers. Both current wrong-oracle controls reject the altered value, so the oracle does not derive its expectations from the restore output.

### Human Verification Required

None. This is a foundation/library phase with no user-facing flow. The behavior-dependent restart, restore and refusal invariants have current automated evidence.

### Gaps Summary

No Phase 13 goal gaps were found. The current local qualification is limited to the generated battery-free Nesturbator fixture, release v0.1.12 / source commit 2338608ab184f040620a30d17756f5e06a42d4e3, profile nesturbator-ntsc-v1, configuration nesturbator-default, and source plus relocated installed consumers on macOS arm64. Battery-backed MMC1 restore remains same-process and same-live-instance only; it does not inherit this fresh-process qualification. The identity record says source_worktree=dirty and records its fingerprint; this report does not claim a clean tree. Hosted CI, sibling-repository work, other targets or cores, abrupt termination, fsync, power-loss durability, authentication, portability, hardware, release, publication, and process isolation remain unqualified or out of scope.

The prior Nov 6 report's 37/37 CTest and 46/46 required-result totals and its old relocation report are historical. This report uses the current Nov 7 JUnit, 48 passing required-result rows, source report, and exact installed report named above. The verification fingerprint covers those current artifacts.

### Decision Coverage

All trackable Phase 13 context decisions are honored by shipped artifacts: 9/9, none unhonored. This gate is advisory and does not change the verdict.

### Verification Routing

Phase 13 verification is refreshed and passed. Phase 13.1 remains active; this report does not alter workstream phase state, the requirements ledger, or milestone audit. Continue the active Phase 13.1 closure workflow and complete its separate verification/audit.

---

_Verified: 2026-11-07T06:51:32Z_
_Verifier: the agent (gsd-verifier)_

---
phase: 13-battery-free-fresh-process-snapshot-restore
verified: 2026-11-06T16:31:48Z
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
  - build/check/ctest-results.junit.xml
  - build/check/fresh-process-source-report.txt
  - build/check/relocation-reports/relocate-libfuturo-relocate.2wPbcn.txt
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
covered_digest: "v4:sha256:874d648eeaa227a3f9bdcb3d79578ab5b61711bd0ed32a122a647623a74b9c24"
behavior_unverified: 0
overrides_applied: 0
decision_coverage:
  honored: 9
  total: 9
  not_honored: []
---

# Phase 13: Battery-Free Fresh-Process Snapshot Restore Verification Report

**Phase Goal:** A LibFuturo host can resume the selected battery-free machine snapshot in a fresh process after orderly shutdown, accepting only matching stable identity and preserving the receiver on refusal.
**Verified:** 2026-11-06T16:31:48Z
**Status:** passed
**Re-verification:** No — initial verification

## Goal Achievement

### Observable Truths

The 17 plan must-have truths below were checked against implementation, wiring, and the current canonical run. State-transition and refusal-preservation truths have behavioral evidence from the source and relocated installed routes.

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | Source Process A captures, writes and closes the checkpoint, destroys its instance, and exits successfully before Process B reopens the same bytes into a fresh instance. | ✓ VERIFIED | `tests/nesturbator_session.c` writes/closes before its close marker and destroy/pass markers; `tests/nesturbator_fresh_process_supervisor.sh` waits for A's successful exit, validates those markers and checkpoint bytes, then starts B. Source report records A/B exit 0 and matching 5,290-byte checkpoint digest. `nesturbator_fresh_process_snapshot` passed in the canonical run. |
| 2 | Stable identity binds envelope version, deterministic LibFuturo build, exact core build/native format, profile, effective configuration/options, and exact loaded-content SHA-256; successful-load epoch is same-instance-only. | ✓ VERIFIED | `src/nesturbator_adapter.c` builds and checks the stable identity before native restore and uses the epoch only with the same-instance origin token. The source report records all identity fields; content is 24,592 bytes with SHA-256 `e74fae…628235`. |
| 3 | Process B's valid restore matches independent literal frame, tick, video, and audio continuation; a wrong oracle fails. | ✓ VERIFIED | Source and installed consumer code compare literal expectations. Both route reports record valid continuation and wrong-oracle rejection with status 1; required-result controls passed. |
| 4 | The relocated installed consumer completes the A-close/exit then B-reopen/fresh-instance restore flow through the public API. | ✓ VERIFIED | `tests/installed-consumer/nesturbator_session.c` includes the public header and uses public `lf_*` calls. The installed report records separate A/B exits, exact checkpoint digest, successful restore, and literal continuation. The canonical relocated route passed. |
| 5 | The installed route runs with checkout, build, and staging unavailable and binds moved consumer/package artifacts to lifecycle evidence. | ✓ VERIFIED | Installed report marks all three paths unavailable during `fresh-process-snapshot`, and records hashes for moved LibFuturo/core archives, consumer, supervisor, helper, and package configuration files. |
| 6 | Source and installed routes share the same independent literal continuation oracle in meaning, and a wrong expected result fails each route. | ✓ VERIFIED | Source and installed consumers carry the same frame/tick/video/audio oracle; both reports record `b-wrong-oracle-rejected status=1`. The source CTest and relocated installed route passed. |
| 7 | Build/profile/configuration/options/content identity mismatches are rejected without receiver mutation, followed by independent continuation. | ✓ VERIFIED | Process B reports named mismatch cases with invalid-argument status and literal continuation. Source-side attempt evidence shows identity preflight cases do not enter native restore; installed coverage claims public refusal and preserved continuation only. |
| 8 | Same-length different content remains a valid battery-free route input but is refused by digest identity before receiver mutation. | ✓ VERIFIED | The generated alternate is 24,592 bytes, battery-free, route-eligible, and has a different SHA-256. Source report shows `content_digest` rejection before native entry; both source and installed routes preserve literal continuation. |
| 9 | Truncated envelope and full-length corrupt native payload are separate refusal cases, and each preserves receiver continuation under the pinned loader's validate-before-apply behavior. | ✓ VERIFIED | Both routes report separate truncated and native-payload-corruption cases followed by literal continuation. The exact pinned `build/check/_deps/nesturbator-src/src/state.c` validates metadata, size, checksum, and serialized fields before applying any fields; its APPLY pass cannot fail. |
| 10 | Exact extent is accepted; short, oversized, overflowing, malformed, unsupported-version, and native-format inputs fail closed before native entry. | ✓ VERIFIED | Source and installed reports list `valid_exact_extent` as passing and the malformed/bounds cases as rejected. Source restore-attempt deltas are zero for preflight rejects. |
| 11 | Both route reports bind exact source/core release, builds, envelope/native format, profile/configuration/options, content/checkpoint digests, target, and actual route artifacts. | ✓ VERIFIED | `build/check/verification-identity.txt` matches current HEAD `58f51b0ca04238ceacb870cbd99871ef84cb1988`; the source and installed report hashes match the identity record. Reports record Nesturbator `v0.1.12` / `2338608ab184f040620a30d17756f5e06a42d4e3`, profile, configuration, local Darwin/arm64 target, checkpoint and artifact hashes. |
| 12 | Required-result validation rejects absent, mismatched, failed, skipped, reordered, timed-out, cancelled, bad-hash, and wrong-oracle evidence. | ✓ VERIFIED | `cmake/ValidateRequiredResults.cmake` contains those negative controls, and the `required_result_controls` CTest passed. Canonical validation accepted only complete route evidence. |
| 13 | `./scripts/check.sh` requires both fresh-process routes while retaining existing required tests. | ✓ VERIFIED | `scripts/check.sh` invokes source and relocated fresh-process routes and then validates required-result rows. Current canonical run passed build, 37/37 CTests, both routes, and all 46/46 required-result checks. |
| 14 | Public contract and Nesturbator profile agree on stable identity and limit the load epoch to same-instance stale-state checks. | ✓ VERIFIED | `docs/contract.md` and `docs/nesturbator-profile.md` state the same stable identity fields and epoch rule; `contract_traceability` passed. |
| 15 | Both documents make checkpoint I/O host-owned and qualify only successful close plus orderly shutdown/start, without crash/power-loss durability claims. | ✓ VERIFIED | Both documents state the host-owned I/O boundary and orderly-restart limit; this matches the source/installed route code and reports. |
| 16 | Both documents identify exact-pin local macOS arm64 qualification, unkeyed integrity limits, the trusted in-process core boundary, and no portable/shared snapshot-format promise. | ✓ VERIFIED | Contract/profile content matches the reported pin/target and accurately distinguishes identity/integrity from authentication and process isolation. No broader portability or durability claim was found. |
| 17 | The complete phase requirement set is assigned to Phase 13 and each requirement has implementation evidence. | ✓ VERIFIED | `REQUIREMENTS.md` maps SNAP-09/10/11/12/13, QUAL-02, and DOC-02 to Phase 13; each is covered below. The seven are the complete v1 set, with zero unmapped requirements. |

**Score:** 17/17 truths verified (0 present, behavior-unverified).

### Deferred Items

None. The workstream roadmap contains only Phase 13 for this milestone, so there is no later phase to receive a gap. Documented out-of-scope items are listed under limits below and are not gaps against this goal.

### Required Artifacts

All declared artifact checks passed through `gsd_run query verify.artifacts` (14 plan artifact instances; 11 unique paths). Source and report-level connections were also checked manually.

| Artifact | Expected | Status | Details |
|---|---|---|---|
| `src/sha256.c` | Owned SHA-256 implementation | ✓ VERIFIED | Substantive implementation; linked in CMake; known-answer vectors pass. |
| `tests/nesturbator_fresh_process_supervisor.sh` | Bounded A/B lifecycle and refusal supervisor | ✓ VERIFIED | Checks child status, close/destroy/pass markers, checkpoint bytes/hash and gates B on validated A evidence. |
| `tests/nesturbator_session.c` | Source public consumer and independent oracle | ✓ VERIFIED | Capture/restore modes, literal continuation, refusal matrix and private native-attempt test seam; source route passed. |
| `src/nesturbator_adapter.c` | Snapshot identity and restore preflight | ✓ VERIFIED | SHA-256 identity and bounds checked before native restore; adapter bookkeeping follows native success. |
| `tests/installed-consumer/nesturbator_session.c` | Installed public API consumer | ✓ VERIFIED | Uses `<libfuturo/libfuturo.h>` and `lf_*` operations; relocated route passed. |
| `cmake/ExpectNesturbatorFreshProcessSnapshot.cmake` | Required bounded source CTest wrapper | ✓ VERIFIED | Registered by `CMakeLists.txt`; canonical CTest passed. |
| `tests/installed-consumer/relocate-consumer.sh` | Moved-prefix installed route | ✓ VERIFIED | Executes moved artifacts under isolated paths; current installed report passed. |
| `cmake/ValidateRequiredResults.cmake` | Fail-closed evidence validation | ✓ VERIFIED | Checks both reports, identity, ordered event schema, result rows, hashes and negative controls. |
| `scripts/check.sh` | Canonical gate | ✓ VERIFIED | Requires source and installed fresh-process routes and required-result validation. |
| `docs/contract.md` | Public host/snapshot contract | ✓ VERIFIED | Identity, epoch and evidence boundaries agree with code and profile. |
| `docs/nesturbator-profile.md` | Exact adapter profile contract | ✓ VERIFIED | Same stable identity and orderly-restart scope as public contract. |

### Key Link Verification

The automated key-link matcher verified 4 of 11 declared links by literal reference and reported the other 7 as “Target not referenced in source.” Those are semantic links through compile registration, header/API use, report consumption, or shared terminology, so I traced them manually. All 11 are wired; none is orphaned.

| From | To | Via | Status | Details |
|---|---|---|---|---|
| `src/nesturbator_adapter.c` | `src/sha256.c` | CMake compilation and helper call through `src/sha256.h` | ✓ WIRED | Exact loaded bytes are hashed; digest is retained only after a successful core load. |
| `CMakeLists.txt` | `tests/nesturbator_fresh_process_supervisor.sh` | required CTest wrapper | ✓ WIRED | `nesturbator_fresh_process_snapshot` calls the wrapper, which invokes the supervisor. |
| `tests/nesturbator_fresh_process_supervisor.sh` | `tests/nesturbator_session.c` | A and B child consumer modes | ✓ WIRED | Supervisor starts capture, waits, validates A, then starts restore mode. |
| `tests/installed-consumer/relocate-consumer.sh` | `tests/nesturbator_fresh_process_supervisor.sh` | shared supervisor with moved consumer/package paths | ✓ WIRED | Installed route invokes the same lifecycle supervisor. |
| `tests/installed-consumer/nesturbator_session.c` | `include/libfuturo/libfuturo.h` | public `lf_*` API | ✓ WIRED | Consumer includes and calls the installed public API. |
| `tests/nesturbator_session.c` | `src/nesturbator_adapter.c` | private attempt-count test seam | ✓ WIRED | Source-side identity rejects prove they occur before native restore entry. |
| `tests/installed-consumer/nesturbator_session.c` | `include/libfuturo/libfuturo.h` | public refusal and continuation checks | ✓ WIRED | Installed route does not claim private ordering evidence. |
| `tests/nesturbator_fresh_process_supervisor.sh` | `cmake/ValidateRequiredResults.cmake` | report fields and event rows | ✓ WIRED | Supervisor emits fields consumed and cross-checked by the validator. |
| `scripts/check.sh` | `tests/installed-consumer/relocate-consumer.sh` | canonical relocated route | ✓ WIRED | Canonical gate requires the moved-package fresh-process report. |
| `docs/contract.md` | `docs/nesturbator-profile.md` | shared identity and lifecycle terminology | ✓ WIRED | Text comparison and `contract_traceability` confirm aligned scope. |
| `cmake/ValidateRequiredResults.cmake` | `build/check` source/installed reports | identity, event, checkpoint and artifact checks | ✓ WIRED | Current required-results validation passed with both report references. |

Report event rows list `a-exit` before the parsed `checkpoint-close` marker because the supervisor records the observed exit before it parses buffered A output. The consumer performs successful `fclose`, emits the close marker, destroys the instance, then emits success and returns; the supervisor validates marker order and checkpoint bytes after exit and starts B only after those checks. This is an evidence-ledger ordering convention, not an early B start.

### Data-Flow Trace (Level 4)

| Artifact | Data variable | Source | Produces real data | Status |
|---|---|---|---|---|
| Source/installed consumers | Snapshot bytes and continuation values | Public LibFuturo API with the generated battery-free fixture and pinned Nesturbator core | Yes | ✓ FLOWING |
| Source/installed reports | Checkpoint, runtime and package identity | Child output, reopened checkpoint bytes, supervisor SHA-256, moved artifact hashes | Yes | ✓ FLOWING |
| UI-rendered values | N/A | Phase has no UI surface | N/A | N/A |

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|---|---|---|---|
| Source A/B restore, literal continuation, refusal preservation and wrong-oracle control | `./scripts/check.sh` (canonical full gate; includes `nesturbator_fresh_process_snapshot`) | Passed; 37/37 CTests, including the source lifecycle test | ✓ PASS |
| Relocated installed A/B route and evidence validation | `./scripts/check.sh` (same single canonical run) | Source and relocated installed routes passed; 46/46 required-result checks passed | ✓ PASS |

The full workspace gate was run once. No additional suite runs were needed.

### Probe Execution

No Phase 13 plan or summary declares a `probe-*.sh` path, and no conventional `scripts/*/tests/probe-*.sh` file exists. Probe execution is not applicable.

### Requirements Coverage

All seven requirements declared across plans match the seven Phase 13 mappings in `REQUIREMENTS.md`; there are no orphaned or unmapped requirements.

| Requirement | Source Plan | Description | Status | Evidence |
|---|---|---|---|---|
| SNAP-09 | 13-01, 13-02, 13-04 | Close and stop A, reopen exact checkpoint in fresh B and restore | ✓ SATISFIED | Both source and installed lifecycle reports; CTest and canonical relocated route passed. |
| SNAP-10 | 13-01, 13-04 | Accept only matching stable cross-process identity | ✓ SATISFIED | Adapter preflight, full report identity, identity mismatch cases; epoch remains same-instance-only. |
| SNAP-11 | 13-03, 13-04 | Reject wrong build/profile/config/content without receiver mutation | ✓ SATISFIED | Source native-attempt deltas and literal continuation; installed public refusal and continuation. |
| SNAP-12 | 13-03, 13-04 | Reject corrupt/truncated checkpoint before receiver mutation | ✓ SATISFIED | Separate cases, pinned loader validate-before-apply, literal continuation in both routes. |
| SNAP-13 | 13-01, 13-02, 13-04 | Match independent frame/tick/video/audio oracle | ✓ SATISFIED | Literal continuation in both routes; wrong-oracle controls fail as expected. |
| QUAL-02 | 13-01, 13-02, 13-04, 13-05 | Bind source and relocated route evidence to exact pin and artifacts | ✓ SATISFIED | Current source identity and report hashes, Darwin/arm64 target, moved artifact hashes, 46/46 required results. |
| DOC-02 | 13-05 | Keep public contract and profile consistent | ✓ SATISFIED | Both docs align and `contract_traceability` passed. |

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|---|---:|---|---|---|
| — | — | No debt markers, placeholder implementations, empty user-facing data paths, or disabled requirement tests found in the phase files scanned. | — | None. |

Test-quality review found no disabled or skipped requirement tests. The expected continuation values are literal in the consumers rather than generated from the run being tested; the wrong-oracle controls demonstrate that a mismatched expectation is rejected. The generated alternate content is input data, not an oracle generated from system output.

### Human Verification Required

None. This phase has no UI surface or live user flow. Its lifecycle and refusal behaviors are exercised in the canonical automated routes.

### Decision Coverage

All trackable CONTEXT.md decisions are honored by shipped artifacts (9/9; none unhonored). The coverage gate is advisory and does not affect the passed verdict.

### Gaps Summary

No goal gaps were found. The successful evidence is limited to the selected battery-free Nesturbator `v0.1.12` pin, profile `nesturbator-ntsc-v1`, configuration `nesturbator-default`, generated fixture, and local macOS arm64 source and relocated-installed routes. Hosted CI, other operating systems/architectures or cores, cross-build restore, hardware/release qualification, and crash, abrupt-termination, fsync, or power-loss durability were not run or claimed. The SHA-256 identity/integrity values are unkeyed and are not authentication. The linked core remains trusted in-process.

## Verification Routing

**Route:** Phase verification passed; hand control to the workstream owner for normal phase/milestone bookkeeping. `roadmap.analyze --ws machine-state` shows no later phase in this milestone.

**Next action:** Record/advance the completed phase through the workstream progress workflow. This report does not update the roadmap checkbox or commit artifacts.

**Next command:** `$gsd-progress --ws machine-state`

---

_Verified: 2026-11-06T16:31:48Z_  
_Verifier: the agent (gsd-verifier)_

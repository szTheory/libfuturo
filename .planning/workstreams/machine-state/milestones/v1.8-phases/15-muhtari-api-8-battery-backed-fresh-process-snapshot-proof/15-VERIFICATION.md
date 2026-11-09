---
phase: 15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof
verified: 2026-11-09T04:15:40Z
status: passed
score: 6/6 must-haves verified
covered_files:
  - .planning/workstreams/machine-state/milestones/v1.8-phases/15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof/15-01-PLAN.md
  - .planning/workstreams/machine-state/milestones/v1.8-phases/15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof/15-01-SUMMARY.md
  - .planning/workstreams/machine-state/milestones/v1.8-phases/15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof/15-02-PLAN.md
  - .planning/workstreams/machine-state/milestones/v1.8-phases/15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof/15-02-SUMMARY.md
  - .planning/workstreams/machine-state/milestones/v1.8-phases/15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof/15-03-PLAN.md
  - .planning/workstreams/machine-state/milestones/v1.8-phases/15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof/15-03-SUMMARY.md
  - .planning/workstreams/machine-state/milestones/v1.8-phases/15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof/15-04-PLAN.md
  - .planning/workstreams/machine-state/milestones/v1.8-phases/15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof/15-04-SUMMARY.md
  - .planning/workstreams/machine-state/milestones/v1.8-phases/15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof/15-05-PLAN.md
  - .planning/workstreams/machine-state/milestones/v1.8-phases/15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof/15-05-SUMMARY.md
  - .planning/workstreams/machine-state/milestones/v1.8-phases/15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof/15-REVIEW.md
  - .planning/workstreams/machine-state/milestones/v1.8-phases/15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof/15-SECURITY.md
  - .planning/workstreams/machine-state/milestones/v1.8-phases/15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof/15-VALIDATION.md
  - .planning/workstreams/machine-state/milestones/v1.8-phases/15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof/COVERAGE.md
  - .planning/workstreams/machine-state/milestones/v1.8-phases/15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof/deferred-items.md
  - .planning/workstreams/machine-state/milestones/v1.8-phases/15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof/evidence/local-macos-arm64.md
  - CMakeLists.txt
  - cmake/CheckContract.cmake
  - cmake/ExpectMuhtariApi8Package.cmake
  - cmake/MuhtariProbe.cmake
  - cmake/ValidateMuhtariApi8Results.cmake
  - cmake/ValidateMuhtariDocs.cmake
  - cmake/ValidateRequiredResults.cmake
  - cmake/libfuturoConfig.cmake.in
  - cmake/muhtariConfig.cmake.in
  - docs/contract.md
  - docs/muhtari-profile.md
  - docs/muhtari-snapshot-fixture.md
  - include/libfuturo/libfuturo.h
  - scripts/check-muhtari-api8.sh
  - src/libfuturo_internal.h
  - src/muhtari_adapter.c
  - src/synthetic.c
  - tests/installed-consumer/CMakeLists.txt
  - tests/installed-consumer/muhtari_snapshot.c
  - tests/installed-consumer/muhtari_snapshot_faults.h
  - tests/installed-consumer/muhtari_snapshot_fixture.h
  - tests/installed-consumer/muhtari_snapshot_host.h
  - tests/installed-consumer/muhtari_snapshot_oracle.h
  - tests/installed-consumer/relocate-consumer.sh
  - tests/installed-consumer/relocate-muhtari-api8-consumer-stage.sh
  - tests/installed-consumer/relocate-muhtari-api8.sh
  - tests/installed-macos-host/LFAudioOutput.m
  - tests/installed-macos-host/main.m
  - tests/muhtari_api8_result_controls.cmake
  - tests/muhtari_fresh_process_oracle_controls.sh
  - tests/muhtari_fresh_process_supervisor.sh
  - tests/muhtari_supervisor_controls.sh
covered_digest: "v4:sha256:58c2ab08f0a4399089952fb090c6289ae3ca345cda9cc2cfa10e0e381fd44062"
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: passed
  previous_score: 6/6
  gaps_closed: []
  gaps_remaining: []
  regressions: []
---

# Phase 15: Muhtari API 8 Battery-Backed Fresh-Process Snapshot Proof Verification

**Phase Goal:** A host can restore one exact Muhtari API 8 battery-backed machine snapshot after an orderly process restart, preserving its selected durable save until an explicit verified commit, with independent source and relocated installed consumer evidence on local macOS arm64.

**Verified:** 2026-11-09T04:15:40Z  
**Status:** passed  
**Re-verification:** Yes — refreshed after the resolved API 7 verification note was marked complete; implementation is unchanged.

## Goal Achievement

| # | Observable truth | Status | Evidence |
|---|---|---|---|
| 1 | A host can explicitly select `muhtari-ntsc-v2` at the exact API 8 pin and observe API 8 / ABI 1 / behavior 6 / state format 1. API 7 remains the default `muhtari-ntsc-v1`, default-off installation stays dependency-free, and package paths identify the selected API. | ✓ VERIFIED | `MuhtariProbe.cmake`, package configs, selector controls, and API 8 profile/package CTests establish the API 8 identity and API 7/default-off selection behavior. The final `build/check` JUnit has 40 test cases, zero failures, and zero skips; its required-results ledger has 51 passing required rows and marks the hosted profile unsupported. |
| 2 | The selected API 8 battery-diagnostic route reports bounded snapshot capability and size, captures caller-owned bytes without guest advance, and rejects unsupported profiles/configurations. | ✓ VERIFIED | Public dispatch in `src/synthetic.c` is API 8 gated; `src/muhtari_adapter.c` queries live native size, applies the 416-byte version-2 envelope bounds, and captures through `muhtari_save_state`. `muhtari_api8_snapshot_contract` passed in the final route evidence and again as a named verifier spot-check (0.02s). |
| 3 | Separate source and relocated installed consumers complete orderly A/B restart: A captures pending-write R2 then commits R3 and exits; fresh B validates exact identity, imports R3 before guest work, restores R2, and reaches the independent R3 continuation. | ✓ VERIFIED | Run `api8-20261109T032021Z-36597` has two independently passing route reports and separate archive, consumer, fixture, checkpoint, and report digests. Both reports bind Darwin arm64, Muhtari v0.11.1/source `d58f125297c4d63a7a8108112a5eafff6f53a76a`, API 8/ABI 1/behavior 6/state format 1, profile `muhtari-ntsc-v2`, and the battery-diagnostic configuration. The source and installed JUnit records show 12/12 and 6/6 run tests, with zero failures or skips. The B import event precedes positive advance; the route uses R2 at frame 2 and publishes the pending SaveKey write at R3/frame 3, offset 2051. |
| 4 | Malformed, wrong-identity, corrupt, invalid-extent, and checksum-valid native-semantic snapshots are refused before receiver mutation; media, B-local generation, independent continuation, selected R3 file, and acknowledgment are preserved. | ✓ VERIFIED | Each route report contains the named refusal matrix and records `continuation,full-media,generation,selected-save,ack` preservation. `native_semantic_invalid` is separately identified as outer-valid and native-checksum-valid with native `invalid-state` refusal. The changed-content eligibility case is distinct from the wrong content-digest preflight. Wrong frame/video/audio/media, capability-denial, lifecycle, and evidence mutations are separately controlled; the final source and installed route suites pass. |
| 5 | Restore and a controlled pre-rename failure preserve host-selected R3; only an explicit successful commit after exact reopen/readback advances the acknowledgment. | ✓ VERIFIED | Both route reports record the R3 save and acknowledgment through restore and `pre-rename-failure-preserved-r3`; the subsequent R2 commit records exact readback before acknowledgment. Production host file operations remain in the consumer helper; the library has no checkpoint/save path ownership. |
| 6 | Source and relocated installed evidence cannot substitute for one another, the production validator rejects false evidence, and the public contract/profile/API disposition matrix match the evidence and scope. | ✓ VERIFIED | `required-results.tsv` has separate source and installed rows with registration, enablement, execution, and proof all `TRUE`; the production API 8 validator re-hashes route artifacts and checks current CTest evidence. The 29 planned mutations, report-identity mutation, and missing-report control are rejected. Current contract and docs checkers pass. `COVERAGE.md` gives all 17 declared Muhtari API functions an explicit integrate/opt-out disposition. |

**Score:** 6/6 truths verified (0 present, behavior-unverified)

## Required Artifacts

| Artifact | Expected | Status | Details |
|---|---|---|---|
| `scripts/check-muhtari-api8.sh` | Separate API 8 local configure/build/CTest entry point | ✓ VERIFIED | Substantive runner has allowlisted focus modes and full qualification validation; full route completed. |
| `tests/installed-consumer/muhtari_snapshot.c` | Shared public-only API 8 consumer | ✓ VERIFIED | Implements profile, fixture, snapshot, A/B, refusal, and oracle paths through `lf_*`; both route builds use it. |
| `cmake/ExpectMuhtariApi8Package.cmake` | Selector and package identity controls | ✓ VERIFIED | Package-mode controls execute and reject invalid selectors/foreign package identities. |
| `tests/installed-consumer/muhtari_snapshot_fixture.h` | Project-authored A78 generation and deterministic public-frame schedule | ✓ VERIFIED | Builds the 16,512-byte fixture; route reports bind its digest. |
| `tests/installed-consumer/muhtari_snapshot_oracle.h` | Independent fixed output vectors and full battery-span checks | ✓ VERIFIED | Literal frame/video/PCM and full 34,816-byte R2/R3 expectations; wrong-oracle controls pass. |
| `src/muhtari_adapter.c` | Qualified API 8 native snapshot size/save/load behind public dispatch | ✓ VERIFIED | Bounded envelope, exact identity checks, and native load after preflight are wired and behavior-tested. |
| `docs/muhtari-snapshot-fixture.md` | Fixture provenance, derivation, and measured boundary | ✓ VERIFIED | Documents the measured pending R2 / published R3 route and its exact scope. |
| `tests/installed-consumer/muhtari_snapshot_host.h` | Bounded host-owned checkpoint/save and verified acknowledgment | ✓ VERIFIED | Exact readback and pre-rename failure custody exercised in both A/B routes. |
| `tests/installed-consumer/muhtari_snapshot_faults.h` | Outer and checksum-valid native-semantic refusal construction | ✓ VERIFIED | Native layout mutation stays test-only; separate semantic refusal appears in both route reports. |
| `tests/muhtari_fresh_process_supervisor.sh` | Bounded A/B lifecycle and private payload custody | ✓ VERIFIED | Runs distinct child processes and validates close, orderly exit, reopen, order, results, and cleanup. |
| `tests/muhtari_supervisor_controls.sh` | Adversarial lifecycle and process cleanup controls | ✓ VERIFIED | Registered control group passes; wrong/missing/reordered lifecycle evidence fails closed. |
| `tests/installed-consumer/relocate-muhtari-api8.sh` | Moved-prefix API 8 public consumer route | ✓ VERIFIED | Runs against the relocated install with source/build fallback unavailable; separate installed route passes. |
| `cmake/ValidateMuhtariApi8Results.cmake` | Production validation of route-specific evidence | ✓ VERIFIED | Dispatch and actual route proof checks accept the current pair and reject mutations. |
| `tests/muhtari_api8_result_controls.cmake` | Adversarial evidence mutation controls | ✓ VERIFIED | 29 planned mutations plus report identity and absent installed-report controls are exercised. |
| `docs/muhtari-profile.md` | API 7/API 8 identity, eligibility, and custody rules | ✓ VERIFIED | Documents selected profile, default-off/API 7 behavior, exact route, and limits. |
| `cmake/CheckContract.cmake` | Executable public contract traceability | ✓ VERIFIED | Current checker passes and links documented obligations to actual consumer assertions. |
| `.planning/workstreams/machine-state/milestones/v1.8-phases/15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof/evidence/local-macos-arm64.md` | Actual local source/installed and API 7 evidence with limits | ✓ VERIFIED | Contains current route identities and clearly separates local qualification from unsupported/unrun scopes. |

All declared plan artifact queries passed. Files were checked for substantive implementations and wiring; no required artifact is a placeholder or orphan.

## Key Link Verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| `cmake/MuhtariProbe.cmake` | `src/muhtari_adapter.c` | Validated selector, pin, and compile definition | ✓ WIRED | API 8 package-mode and profile checks exercise the selected path; API 7 remains the default. |
| `tests/installed-consumer/CMakeLists.txt` | `cmake/libfuturoConfig.cmake.in`, `cmake/muhtariConfig.cmake.in` | Expected package metadata and prefix-contained real paths | ✓ WIRED | API 8 profile/package test and relocated package resolution checks pass. |
| `src/synthetic.c` | `src/muhtari_adapter.c` | Public capability/size/capture/restore dispatch | ✓ WIRED | API 8 calls are gated and tested; API 7 remains unsupported for snapshots. |
| `src/muhtari_adapter.c` | `src/sha256.c` | Content and snapshot-header identity digest | ✓ WIRED | Digest and full identity preflight occur before `muhtari_load_state`; route mutation controls cover header identity. |
| `tests/installed-consumer/muhtari_snapshot.c` | `tests/installed-consumer/muhtari_snapshot_oracle.h` | Independent public output/media assertions | ✓ WIRED | Fixed literal expectations are compared with public frame and media output in source and installed consumers. |
| `tests/muhtari_fresh_process_supervisor.sh` | `tests/installed-consumer/muhtari_snapshot.c` | Separate A and B entry modes | ✓ WIRED | Route event records show orderly A close/exit before fresh B reopen and import. |
| `tests/installed-consumer/muhtari_snapshot_host.h` | `lf_import_media`, `lf_restore_snapshot` | Host readback and import before guest work; restore has no file I/O | ✓ WIRED | Both route reports record R3 import before positive advance and restore/custody ordering. |
| `tests/installed-consumer/muhtari_snapshot_faults.h` | `lf_restore_snapshot` | Outer-valid, checksum-valid semantic-invalid candidate | ✓ WIRED | Distinct native semantic refusal and no-mutation continuation evidence is present in both reports. |
| `tests/installed-consumer/relocate-muhtari-api8.sh` | `tests/installed-consumer/CMakeLists.txt` | Moved prefix and expected API/pin | ✓ WIRED | Installed link audit says only moved prefix; original stage and source/build fallback are unavailable. |
| `scripts/check-muhtari-api8.sh` | `cmake/ValidateRequiredResults.cmake` | Separate source and installed result rows | ✓ WIRED | Final manifest accepted both current route reports. |
| `cmake/ValidateRequiredResults.cmake` | `cmake/ValidateMuhtariApi8Results.cmake` | API 8 actual-result dispatch | ✓ WIRED | Actual result validation is distinct from sampling and preserves API 7 handling. |
| `include/libfuturo/libfuturo.h` | `docs/contract.md`, `docs/muhtari-profile.md` | Consistent LC-SNAPSHOT contract and route limits | ✓ WIRED | Current contract and documentation checks pass. |

## Data-Flow Trace (Level 4)

| Artifact | Data variable | Source | Produces real data | Status |
|---|---|---|---|---|
| `src/muhtari_adapter.c` / public `lf_advance` | Video and PCM buffers | Pinned Muhtari `run_frame` through the adapter | Yes; the consumer hashes returned frame buffers against frozen literals | ✓ FLOWING |
| `src/muhtari_adapter.c` / public `lf_copy_media` | Active HSC plus SaveKey span | Pinned Muhtari battery query through the adapter | Yes; all 34,816 bytes are compared with independent R2/R3 expectations | ✓ FLOWING |
| Public snapshot capture/restore | Caller-owned envelope and native state | Muhtari state-size/save/load after exact identity/extent preflight | Yes; source and installed A/B reports bind distinct checkpoint digests | ✓ FLOWING |
| Host save helper | Selected R3/R2 payload and acknowledgment | Host-owned file staging and exact reopen/readback | Yes; selected save and acknowledgment hashes are checked around restore/failure/commit | ✓ FLOWING |

No UI rendering path exists in this phase; outputs are consumed by the public test consumer and compared directly with independent expected values. The consumer contains no direct native Muhtari calls.

## Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|---|---|---|---|
| Snapshot capability, exact size, caller ownership, no-advance capture, restore, and receiver-local generation | `ctest --test-dir build/muhtari-api8 -R '^muhtari_api8_snapshot_contract$' --output-on-failure --no-tests=error` | 1/1 passed in 0.04s in verification refresh | ✓ PASS |
| Orderly source A/B restart, import-before-work, restore, refusals, save custody, explicit readback commit, and continuation | `ctest --test-dir build/muhtari-api8 -R '^muhtari_api8_source_fresh_process$' --output-on-failure --no-tests=error` | 1/1 passed in 0.60s in verification refresh | ✓ PASS |
| Current source/relocated installed API 8 qualification and result validation | `./scripts/check-muhtari-api8.sh` (recorded final run `api8-20261109T032021Z-36597`) | Source 12/12 and installed 6/6; separate route rows passed; zero skipped tests | ✓ PASS |
| API 7/default-off canonical regression | `./scripts/check.sh` (recorded final local run) | 40/40 CTests, zero failures or skips; 51/51 required rows pass | ✓ PASS |
| Public contract and documentation consistency | `cmake -P cmake/CheckContract.cmake && cmake -P cmake/ValidateMuhtariDocs.cmake && git diff --check` | All commands exit 0 during verification | ✓ PASS |

## Verification refresh

The earlier passing report was refreshed after the resolved API 7 harness notes gained an explicit `status: resolved` marker. No implementation or test source changed. The current content fingerprint now includes `deferred-items.md`; the pre-close audit reports no unresolved items. Fresh named snapshot-contract and source fresh-process tests passed above. The recorded source and relocated-installed API 8 reports still match their documented SHA-256 values and each reports `result=pass`; the final API 7 canonical log remains 40/40 passing CTests with 51 passing required-result rows and the hosted profile separately marked unsupported. No full suite was repeated for this document-only refresh.

## Probe Execution

No phase plan declares a `probe-*.sh` check, and no conventional probe file exists under `scripts/`. This native integration phase's checks are registered CTest and production evidence-validator routes instead.

## Requirements Coverage

| Requirement | Source plan | Description | Status | Evidence |
|---|---|---|---|---|
| PROFILE-01 | 15-01, 15-04, 15-05 | API 8 identity plus API 7/default-off behavior | ✓ SATISFIED | Package-mode/profile tests, both API 8 reports, and 40-test API 7 canonical run. |
| SNAP-18 | 15-02, 15-04, 15-05 | Truthful capability, bounded size, caller-owned no-advance capture | ✓ SATISFIED | Public snapshot contract test passes in the source and installed suite; named local spot-check passed. |
| SNAP-19 | 15-02, 15-03, 15-04, 15-05 | Exact identity/content/extent preflight before native restore | ✓ SATISFIED | Both route reports show identity and extent refusal coverage, including semantic native validation. |
| SNAP-20 | 15-03, 15-04, 15-05 | A/B orderly restart with R2 snapshot and R3 save | ✓ SATISFIED | Independent source and moved-installed reports with their own checkpoint and artifact digests. |
| SNAP-21 | 15-02, 15-03, 15-04, 15-05 | Independent frame, video, audio, and full battery replay | ✓ SATISFIED | Frame 3, video/PCM digests, full-span R3 literal, and R2/R3 public boundary in each route report. |
| SNAP-22 | 15-03, 15-04, 15-05 | Refusal preserves continuation, media, B generation, R3 save and acknowledgment | ✓ SATISFIED | Named refusal rows in both route reports contain the complete preservation set. |
| SAVE-11 | 15-03, 15-04, 15-05 | R3 custody, pre-rename failure, explicit verified restored-media commit | ✓ SATISFIED | Both lifecycle reports record exact file readback and acknowledgment ordering. |
| QUAL-04 | 15-01, 15-04, 15-05 | Independent artifact-bound source and moved-install qualification | ✓ SATISFIED | Two required API 8 result rows are current, distinct, and accepted by the production validator. |
| DOC-04 | 15-05 | Public contract and profile match tested route and limits | ✓ SATISFIED | Header, contract, profile, fixture documentation, and both documentation checkers agree. |

All nine requirements are mapped once to Phase 15; no additional requirement mapped to this phase is orphaned. The workstream `REQUIREMENTS.md` still has pending bookkeeping labels; implementation evidence above is verified, and the orchestrator should reconcile those labels when it completes the phase record.

## Test Quality and Anti-Patterns

The source and installed JUnit reports contain 12 and 6 executed test cases respectively, with zero failures and zero skipped cases. The API 7 JUnit has 40 executed tests, zero failures, and zero skipped cases. The API 8 result validator checks current test registration/execution and artifact identities. Oracle literals are defined independently of live output; deliberate frame, video, audio, and media mismatches are required to fail at the targeted assertion. The production validator's mutation suite includes missing, swapped, stale, malformed, and mismatched route evidence controls.

The planned 27-file code review is clean (zero findings). The phase security register reports 22 closed threats and zero open threats, with the accepted limit that SHA/CRC detects corruption or identity mismatch but does not authenticate snapshots. A scan of modified implementation, test, package, and documentation files found no unreferenced `TBD`, `FIXME`, or `XXX` markers, no placeholder or empty implementation stubs, and no disabled or skipped acceptance tests. No failure is being deferred to a later roadmap phase; the only unrun or unsupported scopes (hosted CI, hardware, alternate platforms/profiles/cores, crash or abrupt-exit, `fsync`/power-loss, uncertain post-rename recovery, release/publication, and stable-format or authenticated-snapshot guarantees) are explicitly outside this phase's accepted scope.

| File | Line | Pattern | Severity | Impact |
|---|---:|---|---|---|
| — | — | None found | — | — |

## Human Verification Required

None. All nine requirements have agent-run local evidence, and no visual, real-time, or external-service acceptance criterion remains.

## Gaps Summary

No implementation or acceptance gaps found. The verified claim is limited to the exact API 8 profile and generated fixture, plus the preserved API 7 regression route, on local macOS arm64. It proves successful checkpoint close, orderly process exit, and fresh-process reopen. It does not prove hosted CI, hardware, other targets/configurations, crash or power-loss durability, post-rename recovery, authentication, or cross-build portability. No later phase in this milestone is assigned these exclusions.

---

_Verified: 2026-11-09T04:15:40Z_  
_Verifier: the agent (gsd-verifier)_

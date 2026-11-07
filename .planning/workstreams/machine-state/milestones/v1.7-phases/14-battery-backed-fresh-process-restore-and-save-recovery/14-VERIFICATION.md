---
phase: 14-battery-backed-fresh-process-restore-and-save-recovery
verified: 2026-11-07T23:12:54Z
status: passed
score: "8/8 must-haves verified"
covered_files:
  - .planning/workstreams/machine-state/milestones/v1.7-phases/14-battery-backed-fresh-process-restore-and-save-recovery/14-01-PLAN.md
  - .planning/workstreams/machine-state/milestones/v1.7-phases/14-battery-backed-fresh-process-restore-and-save-recovery/14-01-SUMMARY.md
  - .planning/workstreams/machine-state/milestones/v1.7-phases/14-battery-backed-fresh-process-restore-and-save-recovery/14-02-PLAN.md
  - .planning/workstreams/machine-state/milestones/v1.7-phases/14-battery-backed-fresh-process-restore-and-save-recovery/14-02-SUMMARY.md
  - .planning/workstreams/machine-state/milestones/v1.7-phases/14-battery-backed-fresh-process-restore-and-save-recovery/14-03-PLAN.md
  - .planning/workstreams/machine-state/milestones/v1.7-phases/14-battery-backed-fresh-process-restore-and-save-recovery/14-03-SUMMARY.md
  - .planning/workstreams/machine-state/milestones/v1.7-phases/14-battery-backed-fresh-process-restore-and-save-recovery/14-04-PLAN.md
  - .planning/workstreams/machine-state/milestones/v1.7-phases/14-battery-backed-fresh-process-restore-and-save-recovery/14-04-SUMMARY.md
  - .planning/workstreams/machine-state/milestones/v1.7-phases/14-battery-backed-fresh-process-restore-and-save-recovery/14-EVIDENCE.md
  - .planning/workstreams/machine-state/milestones/v1.7-phases/14-battery-backed-fresh-process-restore-and-save-recovery/14-VALIDATION.md
  - CMakeLists.txt
  - cmake/CheckContract.cmake
  - cmake/ExpectNesturbatorFreshProcessSnapshot.cmake
  - cmake/ValidateRequiredResults.cmake
  - docs/contract.md
  - docs/nesturbator-profile.md
  - docs/nesturbator-save-fixture.md
  - include/libfuturo/libfuturo.h
  - scripts/check.sh
  - tests/installed-consumer/CMakeLists.txt
  - tests/installed-consumer/nesturbator_session.c
  - tests/installed-consumer/relocate-consumer.sh
  - tests/nesturbator_fresh_process_supervisor.sh
  - tests/nesturbator_session.c
  - tests/nesturbator_supervisor_controls.sh
covered_digest: "v4:sha256:2794a13f2078bf62562edbdfdcad6d578e93a47a12284c85cd686a59cd82ef3a"
behavior_unverified: 0
overrides_applied: 0
decision_coverage:
  honored: 6
  total: 6
  not_honored: []
---

# Phase 14: Battery-Backed Fresh-Process Restore and Save Recovery Verification Report

**Phase Goal:** Host integrators can restore a battery-backed checkpoint in a fresh process, observe the captured machine and battery state, and explicitly commit restored save bytes without silently replacing a newer selected host save.
**Verified:** 2026-11-07T23:12:54Z
**Status:** passed
**Re-verification:** Yes — refreshed against the final canonical evidence on 2026-11-07

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | Source and relocated installed consumers complete separate A/B lifetimes: A captures S2 at R2, selects R3, closes and exits before B starts; B validates and imports R3 before positive work. | ✓ VERIFIED | Source supervisor checks checkpoint close, destroy and A exit before its `b-start`; B emits import-before-advance. The canonical source row and relocated installed row both passed against distinct route reports. See `tests/nesturbator_fresh_process_supervisor.sh`, `tests/nesturbator_session.c`, and the two route reports listed in `14-EVIDENCE.md`. |
| 2 | B accepts only the exact stable cross-process identity and rejects malformed or mismatched envelopes before receiver mutation; A's successful-load epoch is not B's identity. | ✓ VERIFIED | `src/nesturbator_adapter.c:905` validates bounds, core/runtime/profile/config/options/content identity and checks load epoch only for the same instance before calling the native loader. Source and installed refusal matrices exercise wrong build, native format, ABI/behavior, profile, configuration/options, content digest and native corruption, with receiver preservation assertions. |
| 3 | Restore returns the complete 8192-byte battery span to R2 and restores literal continuation; only B's own generation changes by one for changed bytes, and an identical restore leaves it unchanged. | ✓ VERIFIED | Both B handlers check complete media, frame 3, 2,144,280 ticks, RGB `5a5a5a`, 799 silent samples, and B-local generation. Canonical source and installed reports record these results and the installed report binds the moved package artifacts. |
| 4 | Restoring R2 leaves selected host save R3 and its acknowledgment at R3 until the host explicitly selects a replacement. | ✓ VERIFIED | Both consumers compare the exact selected file and acknowledgment after restore and throughout each refusal. The source and installed reports include the R3 preservation and custody events. |
| 5 | A controlled pre-rename staging-write failure preserves R3 and its acknowledgment; an explicit R2 commit is acknowledged only after exact identity, header, extent and payload readback. | ✓ VERIFIED | `commit_save_envelope` stages, reopens and checks via `acknowledge_committed_save` before assigning the acknowledgment. Both consumers assert the failed write preserves R3, then reopen and compare all 8192 R2 bytes before advancing the acknowledgment. |
| 6 | Malformed, truncated, corrupt and identity-incompatible restores preserve continuation, full media, B generation, selected R3 bytes and acknowledgment at both consumer boundaries, including consecutive repeated refusals and invalid adjacent extents. | ✓ VERIFIED | The source and installed refusal helpers compare the full vector after every restore call. The repeated candidate is issued twice consecutively with checks between calls; zero, null-zero, truncated header/payload, exact success and trailing-byte cases are distinguished. Reports include 22 refusal result events, counting the second repeated-call result. |
| 7 | Qualification requires separate current source and relocated installed evidence with exact core, fixture, platform and artifact identities; missing, wrong, skipped, reordered or false-oracle evidence is rejected. | ✓ VERIFIED | `scripts/check.sh` requires distinct source and installed battery rows; `cmake/ValidateRequiredResults.cmake` validates report schemas, exact identity, hashes, events and refusal vectors. Canonical evidence records 40/40 CTests and 51/51 required validations; both route rows and wrong-oracle controls passed. |
| 8 | The public header, shared contract, Nesturbator profile and fixture guidance describe the same exact exception and its limits. | ✓ VERIFIED | Header, `docs/contract.md`, `docs/nesturbator-profile.md` and `docs/nesturbator-save-fixture.md` agree on the pinned MMC1 route, host save/checkpoint ownership, ordering, generation, acknowledgment and exclusions. `contract_traceability` passed in the canonical run; all six trackable context decisions were honored. |

**Score:** 8/8 truths verified (0 present, behavior-unverified)

### Decision Coverage

All 6 trackable decisions in `14-CONTEXT.md` are represented in the plans, implementation, or docs. The GSD decision-coverage check reported 6 honored and 0 not honored. This check is non-blocking.

### Required Artifacts

All plan artifacts passed GSD's existence and substantive checks. Wiring was also traced manually where the generic link checker could not resolve an abstract endpoint or CMake imported target.

| Artifact | Expected | Status | Details |
|---|---|---|---|
| `tests/nesturbator_session.c` | Source A/B consumer, refusal matrix and save custody assertions | ✓ VERIFIED | Substantive source consumer; `nesturbator_session` CTest target calls its battery modes through `lf_*`. Test-only restore-attempt observation distinguishes envelope rejection from native corruption. |
| `tests/nesturbator_fresh_process_supervisor.sh` | Ordered A/B process lifecycle and route result checks | ✓ VERIFIED | Runs source consumer modes; validates A close/destroy/zero exit before B, exact refusal events, ordering and timeout/cancellation cleanup. |
| `cmake/ExpectNesturbatorFreshProcessSnapshot.cmake` | Source report validator and publisher | ✓ VERIFIED | Registered by the source battery CTest; rejects incomplete custody events, wrong fixture digest and missing battery generation evidence. |
| `tests/installed-consumer/nesturbator_session.c` | Installed public A/B consumer | ✓ VERIFIED | Substantive consumer uses public API operations; installed target is linked to `libfuturo::libfuturo`. |
| `tests/installed-consumer/relocate-consumer.sh` | Isolated moved-package route and identity report | ✓ VERIFIED | Runs the installed battery CTest under a relocated prefix with checkout/build/staging paths inaccessible; records archive and executable hashes. |
| `cmake/ValidateRequiredResults.cmake` | Fail-closed source/installed report validation and mutation controls | ✓ VERIFIED | Called by `scripts/check.sh`; validates each route's distinct report schema and exact identities, lifecycle, oracle and artifact hashes. |
| `scripts/check.sh` | Canonical required route inventory and validation | ✓ VERIFIED | Requires both Phase 14 battery rows alongside existing required checks; canonical run completed successfully. |
| `tests/nesturbator_supervisor_controls.sh` | Battery lifecycle failure-stop controls | ✓ VERIFIED | Registered as a CTest; covers failed close/exit, timeout, cancellation, missing import/restore and valid ordered A/B. |
| `include/libfuturo/libfuturo.h` | Public ownership, compatibility and qualification boundary | ✓ VERIFIED | Contains the exact battery-backed exception and explicit exclusions; no declaration or ABI change. |
| `docs/nesturbator-profile.md` | Profile identity, generation and restore rules | ✓ VERIFIED | Defines the exact fixture identity, stable fields, B-local epoch, restore effects and non-claims. |
| `cmake/CheckContract.cmake` | Executable documentation-to-consumer traceability | ✓ VERIFIED | `contract_traceability` passed and checks both route markers and required rows. |
| `14-EVIDENCE.md` | Final local source/installed run evidence and limitations | ✓ VERIFIED | Records exact source/runtime/package identities, report paths and hashes, canonical results and scope limits. |

### Key Link Verification

The generic `verify.key-links` query marked five plan links unverified because the source/target fields contain an abstract consumer, CMake target or report collection rather than a literal file reference. Manual tracing establishes each connection:

| From | To | Via | Status | Details |
|---|---|---|---|---|
| `tests/nesturbator_fresh_process_supervisor.sh` | `tests/nesturbator_session.c` | Battery capture/restore mode dispatch | ✓ WIRED | Supervisor launches the consumer's capture and restore modes and verifies A success before `b-start`. |
| `tests/nesturbator_session.c` | `src/nesturbator_adapter.c` | Public `lf_get_snapshot_size`, capture, restore and media APIs | ✓ WIRED | The source CTest target links the source adapter build; the consumer exercises `lf_*` calls. The test-only restore counter observes native-entry attribution but does not replace or alter the public operation path. |
| `tests/installed-consumer/relocate-consumer.sh` | `tests/nesturbator_fresh_process_supervisor.sh` | Shared supervisor in isolated installed route | ✓ WIRED | The relocation stage uses the shared A/B supervisor and preserves its child event checks. |
| `tests/installed-consumer/nesturbator_session.c` | `libfuturo::libfuturo` | Installed exported CMake target | ✓ WIRED | `tests/installed-consumer/CMakeLists.txt` requires the imported target and links the installed consumer; report confirms the actual moved-prefix archive. |
| `scripts/check.sh` | `cmake/ValidateRequiredResults.cmake` | Required report references, CTest results and artifact roots | ✓ WIRED | Canonical script passes the separate source and installed reports to the validator. |
| `cmake/ValidateRequiredResults.cmake` | Source and relocated battery reports | Exact schemas, identities, event order and artifact hashes | ✓ WIRED | Validator has distinct parsers for both route reports; canonical required rows show both passed. |
| Public docs/header | Source and installed consumer routes | `cmake/CheckContract.cmake` traceability assertions | ✓ WIRED | Contract checker references both consumer modes, CTest/required rows and matching public rules. |

### Data-Flow Trace (Level 4)

| Artifact | Data variable | Source | Produces real data | Status |
|---|---|---|---|---|
| `tests/nesturbator_session.c` | restored media, continuation outputs, selected save bytes | Live source adapter calls plus reopened run-scoped save/checkpoint files | Yes — complete media and outputs are read from the running core and exact files; oracle values are separately authored literals | ✓ FLOWING |
| `tests/installed-consumer/nesturbator_session.c` | restored media, continuation outputs, selected save bytes | Relocated installed library calls plus reopened run-scoped files | Yes — the report binds the moved package, archive and executable hashes | ✓ FLOWING |
| `cmake/ValidateRequiredResults.cmake` | route result fields and hashes | Current source/installed report files and required-result inventory | Yes — parses actual run artifacts and compares exact fields; no static success fallback | ✓ FLOWING |

No UI or database-rendering artifact is in this phase.

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|---|---|---|---|
| Source A/B restore, save custody and refusal matrix | `node $HOME/.codex/gsd-core/bin/gsd-tools.cjs run-with-timeout 600 -- bash -c './scripts/check.sh'` | Final canonical run passed; `build/check/battery-fresh-process-source-report.txt` (SHA-256 `3538cbf09165d09e571bfbd44f724552f26545f9abc2d05c78633ed5976502d0`) records A exit before B, R3 import, R2 restore, literal replay and preservation checks. | ✓ PASS |
| Relocated installed A/B restore, exact artifacts and refusal matrix | `node $HOME/.codex/gsd-core/bin/gsd-tools.cjs run-with-timeout 600 -- bash -c './scripts/check.sh'` | Required row passed with installed battery report `libfuturo-relocate.tcZJSc`, SHA-256 `244c728afa7ed89435b154ad7c82bc473af7f664dbb3a96318814dd1a708c6d1`. | ✓ PASS |
| Evidence mutation and supervisor lifecycle controls | `node $HOME/.codex/gsd-core/bin/gsd-tools.cjs run-with-timeout 600 -- bash -c './scripts/check.sh'` | `required_result_controls` and `nesturbator_fresh_process_supervisor_controls` passed in the canonical 40/40 CTest record; required-result validation passed 51/51. | ✓ PASS |
| Public documentation traceability | `node $HOME/.codex/gsd-core/bin/gsd-tools.cjs run-with-timeout 600 -- bash -c './scripts/check.sh'` | `contract_traceability` passed in the canonical CTest record. | ✓ PASS |

The final canonical `./scripts/check.sh` run is bound by `build/check/verification-identity.txt` (SHA-256 `99baa9e8fb9b55c931785aea4ddee683dc327d7d1efbc61f704f6fe46cf7a466`) to run `libfuturo-relocate.5PMvKn` and source commit `454dc20ce7934ea095efb7863d2f33113d181eca`. That commit includes the WR-01 fix from `e4b9b0e6bad6b28ddfbe1b182890ae7c1ed3ed1e` and the phase documentation/review records. The canonical run exited 0 with 40/40 CTests and 51/51 required validations passed, including `installed_macos_host`. Its required-result inventory is SHA-256 `33c7dc77d9ea42beb7563902979e497441be82c5a942bb7f0aa3def9a2a804b2`; it names the source battery report and the installed battery report `libfuturo-relocate.tcZJSc`. The canonical relocation report `libfuturo-relocate.5PMvKn` has SHA-256 `02a2e0b3427716f9da4f4fbd645e0a94893612243367b71555256180536faa53`. All 13 artifact hashes listed in `14-EVIDENCE.md` were independently recomputed and matched the files on disk. The current `HEAD` (`f9eddc9`) is later than the canonical run; the commits since `454dc20` update planning/evidence/verification records only, with no phase implementation or public-contract file changes. This report refresh checked those saved results and hashes without rerunning product tests.

### Probe Execution

No phase-declared or conventional `scripts/*/tests/probe-*.sh` file was found. The applicable executable checks are the named CTests and relocated consumer route recorded above; no separate probe command was substituted.

### Requirements Coverage

| Requirement | Source plan | Description | Status | Evidence |
|---|---|---|---|---|
| SNAP-14 | 14-01, 14-02 | Orderly A close/exit and fresh B restore using exact loaded identity | ✓ SATISFIED | Source and installed A/B reports plus canonical required rows. |
| SNAP-15 | 14-01, 14-02 | Exact stable identity; local epoch excluded from cross-process matching | ✓ SATISFIED | Adapter preflight and both wrong-identity refusal matrices. |
| SNAP-16 | 14-01, 14-02 | Machine continuation, battery state, literal outputs and B-local generation rule | ✓ SATISFIED | Both route consumers and reports check all literals and full media span. |
| SAVE-09 | 14-01, 14-02 | Import selected R3 before work; preserve host selection through restore | ✓ SATISFIED | Both B handlers and route custody events. |
| SAVE-10 | 14-01, 14-02 | Pre-rename failure preserves R3; explicit R2 readback precedes acknowledgment | ✓ SATISFIED | Both consumers assert exact file/header/extent/payload and ack ordering. |
| SNAP-17 | 14-01, 14-02, 14-03 | Refusals preserve continuation, media, generation, selected save and acknowledgment | ✓ SATISFIED | Source and installed per-call preservation vectors, including repeated invalid input. |
| QUAL-03 | 14-02, 14-03, 14-04 | Exact source and relocated installed qualification; fail closed on wrong evidence | ✓ SATISFIED | Separate required rows, artifact hashes, mutation controls, 51 passing required results. |
| DOC-03 | 14-04 | Consistent public contract and profile guidance with exact limits | ✓ SATISFIED | Header/docs plus passing contract traceability checks. |

All eight IDs appear in `REQUIREMENTS.md` and the union of plan `requirements` frontmatter; each maps to Phase 14 exactly once. No orphaned Phase 14 requirement was found.

### Anti-Patterns Found

None. The debt-marker scan only matched `XXXXXX` temporary-file templates used by `mktemp`; these are not TODO/FIXME/XXX debt comments. No placeholder implementations or disabled required tests were found.

### Human Verification Required

None. This is a native API and qualification phase with automated source and installed consumer acceptance; the validation strategy explicitly requires no user-run UAT. All behavior-dependent transitions have passing named test evidence.

### Gaps Summary

No gaps found. The goal is achieved for the exact Nesturbator v0.1.12 MMC1 fixture, source and relocated installed consumers, on local macOS arm64. Evidence does not extend to another core/profile/build/architecture, crash or power-loss recovery, `fsync`, post-rename uncertain recovery, hardware, browser, stable ABI/format, or public release; those exclusions are consistent across the code, contract and evidence.

---

_Verified: 2026-11-07T23:12:54Z_
_Verifier: the agent (gsd-verifier)_

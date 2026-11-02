---
phase: 06-durable-muhtari-progress-and-verification
verified: 2026-11-02T23:37:14Z
status: passed
score: 13/13 must-haves verified
covered_files:
  - .planning/phases/06-durable-muhtari-progress-and-verification/06-01-PLAN.md
  - .planning/phases/06-durable-muhtari-progress-and-verification/06-01-SUMMARY.md
  - .planning/phases/06-durable-muhtari-progress-and-verification/06-02-PLAN.md
  - .planning/phases/06-durable-muhtari-progress-and-verification/06-02-SUMMARY.md
  - .planning/phases/06-durable-muhtari-progress-and-verification/06-03-PLAN.md
  - .planning/phases/06-durable-muhtari-progress-and-verification/06-03-SUMMARY.md
  - .planning/phases/06-durable-muhtari-progress-and-verification/06-04-PLAN.md
  - .planning/phases/06-durable-muhtari-progress-and-verification/06-04-SUMMARY.md
  - CMakeLists.txt
  - cmake/ExpectMuhtariOracleFailure.cmake
  - cmake/ExpectMuhtariPackage.cmake
  - cmake/ValidateMuhtariDocs.cmake
  - cmake/ValidateRequiredResults.cmake
  - docs/contract.md
  - docs/muhtari-profile.md
  - docs/muhtari-save-fixture.md
  - examples/muhtari/main.c
  - examples/synthetic/main.c
  - include/libfuturo/libfuturo.h
  - scripts/check.sh
  - src/libfuturo_internal.h
  - src/muhtari_adapter.c
  - src/synthetic.c
  - tests/conformance.c
  - tests/installed-consumer/CMakeLists.txt
  - tests/installed-consumer/muhtari_disabled.c
  - tests/installed-consumer/muhtari_save.c
  - tests/installed-consumer/muhtari_save_oracle.h
  - tests/installed-consumer/muhtari_session.c
  - tests/installed-consumer/nesturbator_load.c
  - tests/installed-consumer/relocate-consumer.sh
  - tests/nesturbator_load_corpus.c
  - tests/nesturbator_session.c
  - tests/synthetic_boundaries.c
  - tests/synthetic_session.c
covered_digest: "v4:sha256:b900178046e7d677541924afdca75328bbc11b917405ddad7bc14eb6d3aca561"
behavior_unverified: 0
overrides_applied: 0
decision_coverage:
  honored: 9
  total: 9
  not_honored: []
---

# Phase 06: Durable Muhtari Progress and Verification

**Phase Goal:** A host using the installed Muhtari artifacts can recover game-written battery progress in a fresh process, preserve its last committed save after a failed commit, and obtain an honest canonical verification result.
**Verified:** 2026-11-02T23:37:14Z
**Status:** passed
**Re-verification:** No — initial verification.

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | Configuration-aware discovery exposes Muhtari's default joystick and named battery diagnostic configurations, with `NULL` selecting the unchanged default. | ✓ VERIFIED | `include/libfuturo/libfuturo.h` declares configuration-aware queries; `src/synthetic.c` dispatches to Muhtari configuration resolution. The installed session consumer checks both configurations and default selection; canonical `muhtari_session` passed. |
| 2 | Unknown configurations return `LF_UNSUPPORTED`, and the default configuration does not advertise media-copy support. | ✓ VERIFIED | Adapter capability resolution in `src/muhtari_adapter.c` restricts copy/import to the diagnostic configuration. The installed session consumer checks unsupported selectors and default capability; canonical session result passed. |
| 3 | A relocated installed writer copies the complete owned 34,816-byte diagnostic media, commits independently expected 1/1 progress, and a fresh process imports it before guest work and continues to 2/2. | ✓ VERIFIED | `muhtari-save-writer-marker` and `muhtari-save-restorer-marker` in `build/check/relocation-reports/relocate-libfuturo-relocate.vvAlly.txt` record the exact extent, configuration/media identity, pre-work import, restored 1/1 and continuation 2/2. `tests/installed-consumer/muhtari_save_oracle.h` supplies independent full-span expectations. |
| 4 | Wrong content/configuration/media/extent/envelope values are rejected before import without changing live media, and a valid import then succeeds. | ✓ VERIFIED | The relocation report records ten invalid-import cases, zero imports, unchanged 34,816-byte live span, and valid pre-work import. `muhtari_save.c` validates before calling the public import and compares the full span after rejection. |
| 5 | A controlled pre-rename commit failure preserves the previous save and acknowledgment, removes staging data, and a fresh process recovers 1/1 and continues to 2/2. | ✓ VERIFIED | Relocation report markers show failed prefix write before rename, exact prior file and acknowledgment preserved, stage cleanup, then fresh recovery at 1/1 and continuation to 2/2. The canonical required save/restart result passed. |
| 6 | A durable acknowledgment follows same-directory rename and exact envelope, payload, and generation readback; copied bytes or a changed core generation alone do not count as a commit. | ✓ VERIFIED | `tests/installed-consumer/muhtari_save.c` orders acknowledgment after rename and exact readback. The writer/failure markers distinguish `rename-readback` commit from the core generation token and verify the prior acknowledgment on failed staging. These transitions are exercised by the installed four-process save journey. |
| 7 | The canonical check requires distinct installed Muhtari session and save/restart evidence bound to source, child status, markers, and installed artifact identities. | ✓ VERIFIED | `build/check/required-results.tsv` has separate passed `installed_muhtari_session` and `installed_muhtari_save_restart` rows. The relocation report carries source/dependency/fixture identities, child exits, stage markers, executable digest, and installed archive hashes; `cmake/ValidateRequiredResults.cmake` consumes these fields. |
| 8 | Missing, disabled, failed, skipped, cancelled, unsupported, and incomplete required results stay distinguishable and cannot produce overall success. | ✓ VERIFIED | `cmake/ValidateRequiredResults.cmake` classifies these outcomes and fails closed on absent or incomplete required proof. The current result file marks every required row registered, enabled, executed, proven, and passed; the hosted profile is separately `unsupported` and not counted as required success. `required_result_controls` passed. |
| 9 | The normal independent save oracle succeeds, while a deliberately wrong byte/progress expectation fails through the same comparator and its wrapper accepts only that ordinary mismatch. | ✓ VERIFIED | The latest canonical run passed `muhtari_save_oracle_negative_control`; its output says normal exit 0 and wrong expectation exit 1 after detecting a full-span mismatch. The positive save/restart markers pass through the same independent comparator. |
| 10 | The existing indexed-output negative control and unrelated required-result controls remain part of the canonical required set. | ✓ VERIFIED | `build/check/required-results.tsv` includes passed `muhtari_oracle_negative_control` and `required_result_controls` rows, among the 29 passed CTests. `scripts/check.sh` retains both required controls. |
| 11 | Existing synthetic, Nesturbator, and default Muhtari discovery callers explicitly pass `NULL` and retain their previous profile behavior. | ✓ VERIFIED | Inspected migrated examples, conformance/session tests, and installed optional-core consumers; calls pass `NULL`. The canonical test inventory includes successful synthetic, Nesturbator, Muhtari, conformance, and disabled-package coverage. |
| 12 | The configuration-aware API migration compiles across examples, source tests, and installed optional-core consumers. | ✓ VERIFIED | Latest canonical build and 29/29 CTest run includes `synthetic_tracer`, `muhtari_example`, `nesturbator_session`, `conformance`, `muhtari_package_modes`, and the installed Muhtari consumers; all passed. Plan artifact and link checks pass. |
| 13 | The evidence and documentation claim only the clean serialized fixture journey and ordinary process relaunch; no general idempotency, interruption, retry, or concurrency guarantee is introduced. | ✓ VERIFIED | `docs/muhtari-save-fixture.md`, `docs/contract.md`, `docs/muhtari-profile.md`, and `cmake/ValidateMuhtariDocs.cmake` state and enforce the evidence boundary. The relocation report is scoped to a selected Darwin/arm64 profile and reports exact identities, not authenticity or reproducibility claims. |

**Score:** 13/13 truths verified (0 present, behavior-unverified).

### Decision Coverage

The GSD decision-coverage query reports 9/9 trackable CONTEXT decisions honored and none unhonored.

## Required Artifacts

All 16 PLAN-declared artifacts exist, are substantive, and are wired. The GSD artifact queries returned `all_passed: true` for each plan; manual source inspection confirmed the runtime/test connections below.

| Artifact | Expected | Status | Details |
|---|---|---|---|
| `include/libfuturo/libfuturo.h` | Configuration-aware public query API | ✓ VERIFIED | Public declarations include optional configuration selection and media identity/copy/import surfaces; called by adapters and installed consumers. |
| `src/muhtari_adapter.c` | Muhtari configuration resolver and owned media bridge | ✓ VERIFIED | Resolves diagnostic configuration; copies and imports the exact loaded-owner battery span with identity and timing checks. |
| `tests/installed-consumer/muhtari_save.c` | Writer, restorer, rejection, and failure modes | ✓ VERIFIED | Implements public-boundary process modes and full-span validation; invoked from relocation harness. |
| `tests/installed-consumer/muhtari_save_oracle.h` | Independent full-span byte/progress oracle | ✓ VERIFIED | Contains fixture identity, extent, and separately authored expected bytes/counters; used in normal and negative paths. |
| `tests/installed-consumer/relocate-consumer.sh` | Moved-prefix process and identity-bound evidence | ✓ VERIFIED | Executes installed consumer stages and emits the proof fields consumed by required-result validation. |
| `tests/installed-consumer/muhtari_save.c` | Reject incompatible save envelopes before import | ✓ VERIFIED | Checks identity, media, and exact extent before dispatch; rejection tests confirm live bytes remain unchanged. |
| `tests/installed-consumer/relocate-consumer.sh` | Four distinct save/recovery process stages | ✓ VERIFIED | Report records writer, committed restorer, failed updater, and fresh restorer against relocated artifacts. |
| `docs/muhtari-save-fixture.md` | Fixture provenance, commit boundary, and evidence limits | ✓ VERIFIED | Documents fixture source/license, independent oracle, pre-rename boundary, and limits. |
| `cmake/ValidateMuhtariDocs.cmake` | Enforce documentation claims | ✓ VERIFIED | Semantic checks cover selectors, media, provenance, commit boundary, and evidence limits. |
| `CMakeLists.txt` | Register separate required save and negative-control tests | ✓ VERIFIED | Registers installed save/restart and save-oracle negative-control results. |
| `cmake/ValidateRequiredResults.cmake` | Fail-closed required-result aggregation | ✓ VERIFIED | Requires complete proof and distinguishes result categories. |
| `cmake/ExpectMuhtariOracleFailure.cmake` | Normal-first save mismatch control | ✓ VERIFIED | Runs ordinary positive comparison, then verifies expected mismatch from the same comparator. |
| `scripts/check.sh` | Canonical single-command verification route | ✓ VERIFIED | Builds/runs registered checks and requires distinct installed session/save rows. |
| `examples/synthetic/main.c` | Explicit default selection in example | ✓ VERIFIED | Uses the configuration-aware API with `NULL`. |
| `tests/nesturbator_session.c` | Preserve Nesturbator default selection | ✓ VERIFIED | Uses the new query API with `NULL`; canonical session test passed. |
| `tests/installed-consumer/muhtari_disabled.c` | Preserve disabled optional-core behavior | ✓ VERIFIED | Explicitly selects default with `NULL`; package-mode consumer passed. |

## Key Link Verification

All 9 PLAN-declared links passed GSD verification (`all_verified: true`) and were confirmed in code or the latest relocation evidence.

| From | To | Via | Status | Details |
|---|---|---|---|---|
| `include/libfuturo/libfuturo.h` | `src/synthetic.c` | Public query routes through profile/configuration dispatch | ✓ WIRED | Both discovery functions accept optional configuration IDs. |
| `src/muhtari_adapter.c` | `src/synthetic.c` | Loaded-owner aggregate media copy/import dispatch | ✓ WIRED | Generic dispatch reaches Muhtari bridge; default media capability remains unsupported. |
| `tests/installed-consumer/muhtari_save.c` | `tests/installed-consumer/relocate-consumer.sh` | Separate writer/restorer modes and markers | ✓ WIRED | Relocation harness invokes modes against moved installation. |
| `tests/installed-consumer/muhtari_save.c` | `tests/installed-consumer/muhtari_save_oracle.h` | Shared full-byte and progress comparator | ✓ WIRED | Normal, rejection, and recovery assertions use the independent oracle. |
| `tests/installed-consumer/muhtari_save.c` | `tests/installed-consumer/relocate-consumer.sh` | Failed updater and fresh recovery stages | ✓ WIRED | Harness launches them as distinct processes. |
| `tests/installed-consumer/relocate-consumer.sh` | `cmake/ValidateRequiredResults.cmake` | Proof markers and exact source/artifact identities | ✓ WIRED | Required result validator checks the emitted relocation report. |
| `cmake/ExpectMuhtariOracleFailure.cmake` | `cmake/ValidateRequiredResults.cmake` | Ordinary wrong-save comparison as required negative control | ✓ WIRED | Separate negative-control test result is required. |
| `scripts/check.sh` | `CMakeLists.txt` | Build/test inventory and required save row | ✓ WIRED | Canonical route runs registered tests and verifies required results. |
| `examples/synthetic/main.c` | `include/libfuturo/libfuturo.h` | Existing consumers select unchanged default | ✓ WIRED | Example calls the configuration-aware API with `NULL`. |

## Data-Flow Trace (Level 4)

| Artifact | Data variable | Source | Produces real data | Status |
|---|---|---|---|---|
| `src/muhtari_adapter.c` → `tests/installed-consumer/muhtari_save.c` | 34,816-byte battery span | Selected loaded Muhtari core state copied through the public API to caller-owned storage | Yes — pinned real core, no static return or mock | ✓ FLOWING |
| `tests/installed-consumer/muhtari_save.c` → fresh process | Save payload and generation | Exact envelope written to the host file, renamed, read back, then validated and imported through the installed public API | Yes — exact file readback and full-span oracle | ✓ FLOWING |

## Behavioral Spot-Checks

Used the latest completed build/check artifacts; did not rerun the suite. `LastTest.log` is dated Nov 2, 2026, and the required-results and relocation reports are from the same canonical run.

| Behavior | Evidence/command | Result | Status |
|---|---|---|---|
| Canonical local check | `build/check/Testing/Temporary/LastTest.log`; `build/check/required-results.tsv` | macOS arm64; 29/29 CTests and 33/33 required results passed | ✓ PASS |
| Installed Muhtari session | `LastTest.log` `muhtari_session`; relocation report session marker | Selected pinned Muhtari source, ordinary session, and boundaries passed | ✓ PASS |
| Save/restart and failure recovery | Relocation report four-stage markers | 1/1 committed; fresh restore and 2/2 continuation; failed update preserved old save/ack; fresh recovery continued | ✓ PASS |
| Save oracle negative control | `muhtari_save_oracle_negative_control` CTest and required row | Normal exit 0; deliberately wrong full-span expectation exit 1 | ✓ PASS |
| Required-result classification controls | `required_result_controls` CTest | Passed; unsupported hosted profile remains visibly unsupported and outside required rows | ✓ PASS |
| Bounded Phase 5 regression rerun | Result supplied with the verification task | Reported 29/29 CTests and 33/33 required results on macOS arm64; no separate transcript was present in the checked build directory | ✓ PASS (task-provided result) |

## Probe Execution

No phase-declared or conventional `scripts/*/tests/probe-*.sh` probes were present. The applicable installed-consumer stages are included in the passed canonical CTest/required-result evidence above.

## Requirements Coverage

| Requirement | Source plan | Description | Status | Evidence |
|---|---|---|---|---|
| SAVE-05 | 06-01, 06-02, 06-04 | Identify, copy, and import selected battery media; reject incompatible identity/extent before changing active data | ✓ SATISFIED | Public adapter bridge and installed rejection/valid-import journey; full 34,816-byte preservation check. |
| SAVE-06 | 06-01, 06-02 | Restore committed battery bytes in a fresh process and preserve the last durable save after host commit failure | ✓ SATISFIED | Four-process relocated save journey proves fresh restore, pre-rename failure, prior-save/ack preservation, and continued progress. |
| AUTO-04 | 06-03 | Canonical route requires installed Muhtari session/save proof, truthful result classes, and an independent mismatch negative control | ✓ SATISFIED | Canonical results include separate required rows, full identity report, fail-closed controls, and normal-first oracle mismatch test. |

No additional Phase 06 requirements are mapped in REQUIREMENTS.md without a claiming plan; there are no orphaned requirement IDs.

## Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|---|---:|---|---|---|
| — | — | None found | — | No unreferenced debt markers, placeholders, empty implementations, or user-visible static data stubs found in the phase files. |

The Phase 06 code review's three warnings were disposed as fixed; the security review reports no open threats. Test-quality inspection found an independently authored literal byte/progress oracle, complete-span comparisons, and active negative controls; no disabled Phase 06 checks or fixture-generated expected values were found.

## Human Verification Required

None. This phase's required behavior is a bounded native installed-consumer journey, and its transitions, recovery, and mismatch behavior are exercised by the recorded automated tests. No visual or external-service criterion applies.

## Gaps Summary

No uncovered Phase 06 criterion or artifact was found. The evidence qualifies the selected installed Muhtari path on macOS arm64 for serialized ordinary process relaunch and the documented fixture journey. Hosted profile qualification and broader crash, power-loss, retry, migration, and concurrency guarantees remain outside this phase's stated scope.

---

_Verified: 2026-11-02T23:37:14Z_  
_Verifier: the agent (gsd-verifier)_

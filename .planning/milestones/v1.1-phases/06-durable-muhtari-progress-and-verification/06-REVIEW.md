---
phase: 06-durable-muhtari-progress-and-verification
reviewed: 2026-11-02T23:18:47Z
depth: standard
files_reviewed: 27
files_reviewed_list:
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
findings:
  critical: 0
  warning: 3
  info: 0
  total: 3
status: issues_found
---

# Phase 06: Code Review Report

**Reviewed:** 2026-11-02T23:18:47Z
**Depth:** standard
**Files Reviewed:** 27
**Status:** issues_found

## Narrative Findings (AI reviewer)

## Summary

Reviewed the Muhtari configuration API and media adapter, the installed save/restart consumer and its evidence checks, default-query callers, and consumer-facing documentation. The implementation and required-result path match the planned local proof boundaries. Three documentation issues misstate or obscure configuration-specific behavior and completed evidence.

## Warnings

### WR-01: Profile documentation says the completed battery recovery has not run

**Severity:** WARNING
**File:** `docs/muhtari-profile.md:212-213`
**Issue:** The profile says that battery recovery from the Phase 6 fixture “has not been run,” while the Phase 06 summaries record a passing canonical run of the relocated four-process save/recovery journey. This leaves downstream readers with an obsolete qualification statement.
**Fix:** Update this sentence to state that the battery save/recovery journey passed for the documented local macOS arm64 profile, while retaining the explicit limits on other platforms and environments.

### WR-02: The detailed input-mask row does not identify its configuration

**Severity:** WARNING
**File:** `docs/muhtari-profile.md:96`
**Issue:** This row describes `0xF1F1` as the profile input mask without qualifying it as the default configuration. The battery diagnostic reports `0xF1` and rejects port-1 input bits, as the selector table at lines 36-39 states. A consumer relying on the later row can send unsupported bits when using the diagnostic configuration.
**Fix:** Mark `0xF1F1` as the default-configuration mask and add the diagnostic mask `0xF1` to this section. Strengthen `cmake/ValidateMuhtariDocs.cmake` so its semantic check associates each mask with its selector.

### WR-03: Fixture documentation and its validator retain a pre-execution caveat

**Severity:** WARNING
**File:** `docs/muhtari-save-fixture.md:40-44`; `cmake/ValidateMuhtariDocs.cmake:99-104`
**Issue:** The fixture record says the offset derivation remains source-based inference “until the installed consumer executes,” and the validator requires that inference phrase. The Phase 06 summaries record that the installed consumer did execute and matched the full-span 1/1 and 2/2 expectations, so the current wording and validation rule retain a stale evidence boundary.
**Fix:** Describe the offsets as source-derived and state that the installed journey verified the full aggregate and progress values. Update the validator to require the completed-evidence wording rather than requiring “source-based inference.”

---

_Reviewed: 2026-11-02T23:18:47Z_
_Reviewer: the agent (gsd-code-reviewer)_
_Depth: standard_

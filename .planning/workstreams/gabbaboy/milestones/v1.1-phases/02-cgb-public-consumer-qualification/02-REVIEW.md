---
phase: 02-cgb-public-consumer-qualification
reviewed: 2026-11-13T15:46:19Z
depth: standard
files_reviewed: 22
files_reviewed_list:
  - CMakeLists.txt
  - src/synthetic.c
  - src/gabbaboy_adapter.c
  - src/libfuturo_internal.h
  - cmake/CheckWorkflow.cmake
  - cmake/CheckMacOSHostEvidence.cmake
  - cmake/ExpectGabbaBoyOracleFailure.cmake
  - cmake/ValidateGabbaBoyResults.cmake
  - scripts/check.sh
  - scripts/verification-identity-fields.sh
  - tests/verification_identity_fields.sh
  - tests/fixtures/gabbaboy/README.md
  - tests/installed-consumer/CMakeLists.txt
  - tests/installed-consumer/gabbaboy_fixture.h
  - tests/installed-consumer/gabbaboy_oracle.h
  - tests/installed-consumer/gabbaboy_session.c
  - tests/installed-consumer/merge-macos-host-ctest.py
  - tests/installed-consumer/relocate-bounded-stage.sh
  - tests/installed-consumer/relocate-consumer.sh
  - tests/installed-consumer/relocate-gabbaboy.sh
  - docs/gabbaboy-profile.md
  - docs/support/gabbaboy-cgb-v1.md
findings:
  critical: 0
  warning: 2
  info: 0
  total: 2
  necessity: 0
resolved: 2
active: 0
status: resolved
---

# Phase 2: Code Review Report

**Reviewed:** 2026-11-13T15:46:19Z  
**Depth:** standard  
**Files Reviewed:** 22  
**Status:** resolved after focused fixes and final canonical verification

## Summary

Reviewed the CGB adapter, generated-fixture source and relocated consumers, evidence validation, scripts, and profile guidance. The two warnings were fixed and the final canonical `scripts/check.sh` and required `scripts/check-muhtari-api8.sh` runs passed. An initial final run exposed one stale expected-proof marker after the host evidence contract added a LaunchServices-stage marker; the marker was updated, its focused control passed, and the single final canonical rerun passed all required evidence.

## Findings (resolved)

### WR-01: CGB boundary test trusts an unchecked output count

**File:** `tests/installed-consumer/gabbaboy_session.c:644-649`  
**Classification:** WARNING  
**Issue:** The test checks that `audio_produced_samples` is at most the declared capacity, but records failure in `okay` and continues. If an adapter regression returns a count greater than `CGB_AUDIO_STORAGE_SAMPLES`, the loop at line 644 reads past `audio`; the sentinel loop also uses the untrusted count. That can make the regression check itself invoke undefined behavior instead of reporting the bad result reliably.
**Fix:** Reject an out-of-range count before iterating over the output buffer. Only inspect produced samples and the unused tail when the count is no greater than `CGB_AUDIO_STORAGE_SAMPLES`.

**Resolution:** The boundary test now guards both sample loops with `audio_produced_samples <= CGB_AUDIO_STORAGE_SAMPLES`. The CGB boundary case passed in the final 55-test canonical run.

### WR-02: Published evidence counts and qualification status are stale

**File:** `cmake/ValidateGabbaBoyResults.cmake:586-588`; `docs/gabbaboy-profile.md:181-184`  
**Classification:** WARNING  
**Issue:** The source result inventory now requires 10 tests and the installed consumer requires 9, but the validator comment still says the source route has seven passing cases and the public profile guide still says six installed checks passed. The guide also says canonical compatibility verification remains unqualified even though the phase's final canonical and API 8 routes have passed. These statements no longer describe the checked routes and can mislead maintainers or integrators about the evidence available.
**Fix:** Update the validator comment and profile-guide status to reflect the current 10 source and 9 installed tests and the completed local canonical/API 8 checks. Keep other targets and hosted qualification marked unqualified.

**Resolution:** The validator comment and public guide now report the 10 source and 9 installed checks and scope qualification to local macOS arm64. The final canonical run passed 55/55 CTests and 68/68 required rows; the API 8 route passed 17/17 CTests. Hosted CI and other targets remain unqualified.

---

_Reviewed: 2026-11-13T15:46:19Z_  
_Reviewer: the agent (gsd-code-reviewer)_  
_Depth: standard_

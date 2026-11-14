---
phase: 03-dmg-battery-save-consumer-proof
reviewed: 2026-11-14T02:51:55Z
depth: standard
files_reviewed: 20
files_reviewed_list:
  - CMakeLists.txt
  - src/gabbaboy_adapter.c
  - src/libfuturo_internal.h
  - src/synthetic.c
  - tests/installed-consumer/gabbaboy_fixture.h
  - tests/installed-consumer/gabbaboy_oracle.h
  - tests/installed-consumer/gabbaboy_session.c
  - cmake/ExpectGabbaBoySaveRestart.cmake
  - cmake/ExpectGabbaBoyOracleFailure.cmake
  - cmake/ValidateGabbaBoyResults.cmake
  - scripts/check.sh
  - tests/gabbaboy_result_controls.cmake
  - tests/installed-consumer/CMakeLists.txt
  - tests/installed-consumer/relocate-gabbaboy.sh
  - docs/contract.md
  - docs/gabbaboy-profile.md
  - tests/fixtures/gabbaboy/README.md
  - cmake/ExpectGabbaBoyPackage.cmake
  - scripts/verification-identity-fields.sh
  - tests/verification_identity_fields.sh
findings:
  critical: 0
  warning: 0
  info: 0
  total: 0
  necessity: 0
status: clean
---

# Phase 03: Code Review Report

**Reviewed:** 2026-11-14T02:51:55Z  
**Depth:** standard  
**Files Reviewed:** 20  
**Status:** clean

## Summary

Reviewed the source and consumer changes attributed to Phase 03 Plans 03-01 through 03-05, including the final refusal-control changes and their source/installed CTest registrations. WR-01 is resolved by the helper-level fault injection described below. The recorded regression simulation made both source and installed controls fail when the helper was temporarily changed back to `return fail(...)`; both controls passed after restoring the boolean return. WR-02 is also resolved: the trailing EOF probe retries `EINTR`, accepts only EOF, and rejects trailing bytes and other errors. The phase executor reported focused source save/refusal/oracle controls passing 4/4 and the relocated installed consumer passing 1/1 outside the restricted macOS sandbox; this reviewer did not rerun those checks. The subsequent full canonical and API 8 results ran on the same final fingerprint and are recorded below.

The original 03-05 false-green diagnosis and correction are preserved below. WR-01 was raised in the first review iteration and is closed in this second review iteration. The final full canonical result passed 60/60 CTests and 73/73 required results; the sequential API 8 route passed 17/17 CTests. Both were rerun after WR-02 on the final source fingerprint. Exact identities and timings are recorded in [03-QUALIFICATION.md](./03-QUALIFICATION.md).

## Resolved Phase 03 Diagnosis and Fixes

1. **Package-mode scratch input omitted an included helper.** The package-mode test copied `gabbaboy_session.c` without its `nesturbator_save_fixture.h` include. That helper was added to the scratch input copy list.
2. **Current evidence checks were stale or did not match the emitted route facts.** The installed GabbaBoy test count was updated to 14, the identity-control marker was aligned with its two malformed-field cases, the source executable report was changed to its relative artifact reference, and duplicated source inventory entries were reconciled. The validator resolves that relative reference against the source root for command matching.
3. **Execution evidence did not attribute build IDs to the tests that emitted them.** The source route now requires one build-ID marker in its session test. The installed route requires one in each of its session and unsanitized-link tests. Result-control fixtures model CTest sections and exercise the same attribution rule.
4. **The battery refusal path had a stale post-advance media expectation and a false-green boolean result.** After the first guest frame, the independent battery oracle expects progress byte `0x00`; the rejected-import preservation helper had compared against erased `0xFF` media. Its failure path also returned `fail()`'s process-failure value `1`, although its caller treated the return as boolean success. That combination printed the internal assertion diagnostic and still allowed the success marker. The replacement matrix did execute during the failing case; the `||` did not skip it. The fix compares against live `0x00` media and returns boolean false after the diagnostic. The orchestrator stores and evaluates both check results independently, then emits the marker only if both pass.

## Narrative Findings (AI reviewer)

## Resolved Findings

### WR-02: Retry an interrupted trailing EOF probe

**Severity:** WARNING  
**Disposition:** Fixed. Re-review confirms the read retries only `EINTR`; the subsequent `trailing_count != 0` check accepts EOF (`0`) and rejects a positive byte or any remaining error. The phase executor reported source save/refusal/oracle controls passing 4/4 and the relocated installed consumer passing 1/1 outside the restricted macOS sandbox. This reviewer did not run tests.  
**File:** `tests/installed-consumer/gabbaboy_session.c:2679-2681`  
**Original issue:** `save_read_file` performed a one-byte `read` to reject trailing data, then treated every nonzero result as invalid. If interrupted before returning data, it yielded `-1` with `errno == EINTR`, spuriously rejecting a valid envelope during source or relocated restart/refusal tests.  
**Fix:** Retry the trailing read while it returns `-1` with `errno == EINTR`; accept only EOF (`0`) and reject a positive byte or any other read error.

### WR-01: Copy/import fault control bypasses the helper failure return

**Severity:** WARNING  
**Disposition:** Fixed. Source and installed refusal/control CTests pass; both controls rejected a simulated `return fail(...)` regression.  
**File:** `$HOME/projects/libfuturo/tests/installed-consumer/gabbaboy_session.c:77-80, 2351-2352`; `$HOME/projects/libfuturo/cmake/ExpectGabbaBoyOracleFailure.cmake:64-70`  
**Issue:** The `copy-import` mode runs `verify_battery_copy_import_boundaries()` normally, then overwrites `copy_import_ok` with `0` in the caller. The CTest therefore proves that the orchestrator rejects a false result, but it never makes the helper itself fail. If the helper's assertion branch regressed to `return fail(...)` (which returns `EXIT_FAILURE`, or `1`) instead of returning boolean false, these controls would still pass because the injected caller assignment hides the helper's return. That is the same false-green failure mode this plan is intended to prevent.  
**Fix:** Inject the fault inside `verify_battery_copy_import_boundaries()` by forcing its local `okay` value false immediately before its actual failure branch, then exercise that branch through the refusal CLI. Keep the replacement-matrix injection as an orchestration-level fault so it continues to check independent result propagation.

**Re-review iteration 2 (2026-11-14T02:08:37Z):** Confirmed the current helper accepts the `copy-import` injection flag, forces local `okay` false immediately before its own `if (!okay)` branch, and returns boolean `0` after the diagnostic. The orchestrator checks the two results after both functions run; the CMake control requires exit `1` and absence of the refusal success marker. The fixer temporarily changed the helper back to `return fail(...)`; both source and installed controls failed as intended, then both passed after the boolean return was restored. The parent also reran the focused source build/refusal/oracle-control CTests, which passed 2/2. WR-01 is resolved. The full canonical and API 8 reruns were pending at this review iteration; both subsequently passed as recorded below.

---

## Security and Correctness Review Notes

- Admission is limited to the selected DMG ROM-only image and MBC1 battery cartridge type `0x03`, ROM-size code `0x00`, RAM-size code `0x02`; unrelated mapper, RAM, RTC, CGB battery, and malformed or oversized content paths remain rejected.
- Media copies are independent caller-owned buffers. Import checks content/media identity and exact extent, rejects stale generation or post-advance use, and does not change native generation for byte-identical imports.
- After the first guest frame, the rejected post-advance import is compared against progress `0x00` and the expected generation, preserving the actual live medium rather than the erased startup state.
- The refusal orchestrator runs both the copy/import check and replacement matrix, treats each result as boolean success, and withholds the success marker if either fails. Source and installed CTests exercise the helper-specific and orchestration-level refusal injections.
- The test consumer validates envelope framing, version, sizes, full content/profile/configuration/media identity, and payload digest before importing. Reads are bounded and require expected regular-file contents.
- The save/restart journey stages before rename and acknowledges only after reopen/decode verification. Its selected injected partial-write failure occurs before rename and preserves the previous selected bytes and acknowledgment. This is an orderly process-restart test, not a crash or power-loss guarantee.
- The oracle checks the complete 8,192-byte media span against independent literals; progress, tail, and identity corruptions are negative controls.
- Evidence validators pair exact reports, inventories, JUnit, process facts, route identities, and required-result rows. Source and installed routes are checked separately. Public header/API layout did not change in this plan.
- Native core code remains trusted in-process code. The tests do not provide a sandbox or fault-containment boundary.

## Residual Limits and Review Disposition

Qualification is limited to the pinned GabbaBoy v0.3.0 source on local macOS arm64, generated fixtures, the source consumer, and the relocated installed package. CGB execution compatibility remains separately covered and ROM-only; the released support ledger has no CGB game-level evidence. RTC catch-up, other cartridge topologies, snapshots, broad retail-game behavior, hardware, other platforms, crash or power-loss recovery, hosted CI, and release qualification remain outside scope.

The first canonical attempts in the restricted workspace could not apply the documented macOS `sandbox-exec` path-deny profile. The approved reruns outside that restricted boundary passed the same checks; no checkout or build permissions were changed. The independent Phase 03 verifier remains the next acceptance step, so requirement checkboxes stay pending.

The plan's fallback flags remain unresolved: 18 spec-less assumption rows (six in Plan 03-01, six in 03-02, five in 03-03, one in 03-04), three descriptor-less scope/ownership/qualification prohibitions, and the unclassified `DOC-03` fallback projection. Passing exact requirement checks does not resolve or recategorize those records.

**Disposition:** WR-01 is resolved by the helper-level `copy-import` injection and the passing source/installed refusal controls. WR-02 is resolved by the EINTR retry and EOF-only acceptance check confirmed above. The subsequent full current-source routes are recorded below; no result from an earlier source revision is attributed to the final change.

### Post-review qualification update

The full `bash scripts/check.sh` route passed 60/60 CTests and 73/73 required results in 410.65 seconds of CTest time; the sequential `bash scripts/check-muhtari-api8.sh` route passed 17/17 CTests in 100.70 seconds. Both routes ran after WR-02 on the final fingerprint. The focused source checks also passed 4/4, and the relocated installed route passed 1/1 CTest with all 14 installed cases. This reviewer did not run tests.

**Updated disposition:** WR-01 and WR-02 are resolved. The full route results below close the pending verification noted at the earlier review iteration; the focused post-fix results for WR-02 are recorded above.

---

_Reviewed: 2026-11-14T02:51:55Z_  
_Reviewer: the agent (gsd-code-reviewer)_  
_Depth: standard_

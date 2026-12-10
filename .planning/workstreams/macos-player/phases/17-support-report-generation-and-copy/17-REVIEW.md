---
phase: 17-support-report-generation-and-copy
reviewed: 2026-12-10T18:05:00Z
depth: standard
files_reviewed: 10
files_reviewed_list:
  - docs/native-macos-host.md
  - scripts/check-macos-player.sh
  - src/macos-host/LFHostApplication.m
  - src/macos-host/LFHostDiagnostics.h
  - src/macos-host/LFHostDiagnostics.m
  - tests/installed-macos-host/CMakeLists.txt
  - tests/installed-macos-host/LFHostDiagnosticsTests.m
  - tests/installed-macos-host/diagnostics_evidence.py
  - tests/installed-macos-host/run-native-diagnostics.sh
  - tests/installed-macos-host/test_diagnostics_evidence.py
findings:
  critical: 0
  warning: 1
  info: 10
  total: 11
  necessity: 0
status: issues_found
---

# Phase 17: Code Review Report

**Reviewed:** 2026-12-10T18:05:00Z
**Depth:** standard
**Files Reviewed:** 10
**Status:** issues_found

## Summary

Re-review after two fixes (`9deb750` for WR-01, `535b281` for WR-02). Both targeted defects are materially improved:

- **WR-01 is resolved.** `diagnostics_evidence.py` now masks structured `"monotonic_ns": <digits>` values before applying the bare 12-digit machine-identifier regex. I reran the checked-in contract suite (95 tests, pass, including the two new 12-digit regression tests), and independently verified that a JSON line with duplicate twelve-digit `monotonic_ns` values and an unrelated twelve-digit value is accepted for the masked fields but still rejected for the unrelated value (`privacy-machine-identifier`). The mask is applied in `_scan_text`, which covers `events.json`, `failure.json`, `report.json`, `events.jsonl`, `manifest.json`, and the human text files, so the fix reaches every writer surface named in the fix commit.
- **WR-02 is only partially resolved.** `lf_diag_message_is_path_free` now rejects C0 controls and DEL, matching the summary/report one-line assumption for those characters, and the extended writer test asserts newline, CR, and `0x01` messages never reach `failure.json`, `report.json`, or `summary.txt`. However, Unicode line separators U+0085 (NEL), U+2028 (LINE SEPARATOR), and U+2029 (PARAGRAPH SEPARATOR) are still accepted by the writer, while the verifier's `str.splitlines()` splits on them. I reproduced the resulting rejection against the shipped verifier (`REJECTED: failure-summary-message`). This is the same class of writer/verifier contract mismatch the fix intended to close (new WR-03). It is latent today because every `coreMessage` call site passes a fixed session `localizedDescription`.

No Critical issues and no regressions from either fix were found. The remaining findings are one Warning (incomplete WR-02 fix) and Info items carried forward from the previous review plus two new latent/coverage notes.

Checks run: `python3 -B test_diagnostics_evidence.py` (95 tests, OK), `python3 -m py_compile` on both Python files, `bash -n` on `check-macos-player.sh`, `sh -n` on `run-native-diagnostics.sh`, plus the reproduction probes cited below. Native AppKit journeys were not run (they are the phase gate, not a review step).

## Verification of prior findings

### WR-01 — resolved

`tests/installed-macos-host/diagnostics_evidence.py:180-186` adds `_MONOTONIC_NS_TOKEN = re.compile(r'("monotonic_ns"\s*:\s*)\d+')`, applied at `:998-999` before `_PRIVATE_IDENTIFIER`. Reproduction: masking two twelve-digit `monotonic_ns` values while an unrelated twelve-digit value on the same line still fails proves the mask is scoped to structured timestamp data. The new tests `test_monotonic_ns_digit_run_is_not_a_machine_identifier` and `test_failure_monotonic_ns_digit_run_is_not_a_machine_identifier` cover capture and failure bundles.

### WR-02 — resolved for C0 controls, incomplete for Unicode line separators (see WR-03)

`src/macos-host/LFHostDiagnostics.m:345-355` rejects `character < 0x20 || character == 0x7F`; the extended test at `tests/installed-macos-host/LFHostDiagnosticsTests.m:637-675` covers `\n`, `\r`, and `0x01` and confirms omission from all three published files. The fix does not cover the three Unicode line terminators described in WR-03.

## Warnings

### WR-03: Control-character fix misses Unicode line separators that still break the one-line message contract

**File:** `src/macos-host/LFHostDiagnostics.m:350-355` (validator), `:1647-1650` (human report `Message:`), `:1808-1811` (failure summary `Message:`)
**Issue:** The validator rejects characters below `0x20` and DEL, but Python's `str.splitlines()` — used by `_validate_failure_summary` (`tests/installed-macos-host/diagnostics_evidence.py:1100`) and `_scan_text` (`:986`) — also splits on U+0085, U+2028, and U+2029, all of which are greater than `0x20` and are therefore admitted by the writer. A `coreMessage` containing any of those characters is embedded verbatim in `summary.txt`/`report.txt` as `Message: <text>`, is split into multiple physical lines by the verifier, and the bundle is rejected. I reproduced the mismatch with the shipped verifier and a writer-admissible message (`"unsupported mapper Status: Complete"`) → `REJECTED: failure-summary-message`. The message is also copied verbatim by Copy Support Report. Current call sites pass fixed session error descriptions, so this is latent rather than reachable today, but the writer's stated contract (and the fix's own goal) is that it never publishes a bundle its verifier rejects.
**Fix:** Reject the remaining line terminators in `lf_diag_message_is_path_free`: `character == 0x0085U || character == 0x2028U || character == 0x2029U` (or reject any Unicode general category `Zl`/`Zp` plus NEL), and add a negative test for one of them. Optionally make the renderer fold the message to a single physical line as a second defense.

## Info

### IN-01: Exported `LFHostDiagnosticsReportMaxEvents` duplicates the static cap and has no consumer

**File:** `src/macos-host/LFHostDiagnostics.h:29`, `src/macos-host/LFHostDiagnostics.m:33`, `:58`
**Issue:** The public constant `LFHostDiagnosticsReportMaxEvents = 20U` is referenced nowhere; behavior is governed by the separate static `kLFDiagReportMaxEvents = 20U`. Two sources of truth for the same versioned value can drift, and the public symbol currently promises nothing.
**Fix:** Have `kLFDiagReportMaxEvents` alias `LFHostDiagnosticsReportMaxEvents` (or remove the exported symbol) so the versioned contract has one owner.

### IN-02: Constant cross-check omits the report-only bounds and schema version

**File:** `tests/installed-macos-host/test_diagnostics_evidence.py:1201-1223`
**Issue:** `test_verifier_bounds_match_writer_constants` ties 10 writer constants to verifier constants, but not `kLFDiagReportMaxDurationSeconds`, `kLFDiagReportMaxFrames`, `LFHostDiagnosticsReportSchemaVersion`, or the report events cap via the exported symbol. `bounds.max_duration_seconds`, `bounds.max_frames`, and `report_schema` could drift from the verifier without any unit failure; the only guard would be the non-CI native journey.
**Fix:** Add those names to `expected` (e.g. `kLFDiagReportMaxFrames -> de.MAX_REPORT_FRAMES`, `kLFDiagReportMaxDurationSeconds -> de.MAX_DURATION_SECONDS`) and tie `REPORT_SCHEMA_VERSION` to a parsed writer constant.

### IN-03: Header method docs omit the newly published report pair

**File:** `src/macos-host/LFHostDiagnostics.h:101-108`, `:120-126`
**Issue:** The class comment says every finalized capture and failure bundle carries `report.json`/`report.txt`, but `finalizeFailureWithEvents:` still documents publishing only "failure.json, summary.txt, and manifest.json", and `finalizeWithReason:` documents only "events.json and summary.txt ... rewrites the manifest". The interface docs are inconsistent with behavior (AGENTS.md requires docs/declarations/tests to stay aligned).
**Fix:** Extend both method comments to name the report pair and the all-or-nothing removal on failure.

### IN-04: Copy clears the clipboard before the write can fail

**File:** `src/macos-host/LFHostApplication.m:6138-6141`
**Issue:** `performSupportReportCopy` calls `[pasteboard clearContents]` and then `setString:`. If `setString:` fails, the function returns `NO` after the user's existing clipboard contents have already been destroyed. (This is user clipboard state, not bundle data.)
**Fix:** Stage the write on a temporary/owned pasteboard item, or accept the loss explicitly; at minimum note it in the failure path.

### IN-05: Test pasteboard falls back to the general pasteboard and is never released

**File:** `src/macos-host/LFHostApplication.m:6130-6136`; `tests/installed-macos-host/run-native-diagnostics.sh:199-207`
**Issue:** The test isolation comment says the copy journey "never reads or writes the user's general pasteboard", but if `pasteboardWithName:` returns nil the code silently falls through to `generalPasteboard`. The uniquely named pasteboards are also never released (`releaseGlobally` is absent), leaving run-owned system pasteboard state behind after the journey.
**Fix:** In the testing branch, treat a nil named pasteboard as a copy failure instead of falling back, and release the named pasteboard in the journey cleanup.

### IN-06: The copy-report shell check cannot detect copy-time mutation

**File:** `tests/installed-macos-host/run-native-diagnostics.sh:506-519`, `:545-556`
**Issue:** `snapshot_report` is called after `wait_for_result`, i.e. after the app has already performed the copy (the result marker is written after the copy phase), and again after termination. The diff therefore only proves termination did not mutate the report; the failure message "copy changed the report digest/mtime" overstates what is checked. The real mutation guard is the in-app SHA-256 re-read in `performSupportReportCopy` (testing build).
**Fix:** Snapshot before launching the copy action (or have the app record pre-copy digests), or reword the assertion to what it actually proves.

### IN-07: Usage text omits the new test diagnostics mode

**File:** `src/macos-host/LFHostApplication.m:11951`
**Issue:** The `--test-diagnostics` usage string lists `...|copy-report|copy-report-failure` but not `report-write-failure` (and already omitted the `failure-*` modes). The parser accepts the mode, so only the help text is stale.
**Fix:** Add `report-write-failure` (and the failure-* modes) to the usage string.

### IN-08: `_TRUSTED_REPORT_LINES`/`_TRUSTED_SUMMARY_LINES` skip logic does not survive wrapping

**File:** `tests/installed-macos-host/diagnostics_evidence.py:981-1006`, `:211-215`
**Issue:** `_scan_text` skips lines that equal a trusted sentence exactly, but the privacy paragraph exceeds 80 columns and is wrapped, so none of its physical lines equal `REPORT_PRIVACY`/`SUMMARY_PRIVACY`. The sentences are consequently scanned anyway. They pass today only because their wording happens not to match `_SENSITIVE`/`_PRIVATE_IDENTIFIER`; a future trusted sentence containing e.g. "machine id" or a 12-digit run would be rejected despite the "trusted" set.
**Fix:** Scan the pre-wrap logical lines (or compare against wrapped forms) when applying the trusted-line exemption, or drop the misleading exemption and assert the fixed sentences are scanner-safe in a test.

### IN-09: Writer and verifier still disagree on admitted message/identity content beyond control characters

**File:** `src/macos-host/LFHostDiagnostics.m:332-397` (`lf_diag_message_is_path_free`), `:236-243` (`lf_diag_bounded_identity`); `tests/installed-macos-host/diagnostics_evidence.py:194-199` (`_SENSITIVE`), `:1002`, `:231-240` (`_bounded_identity`)
**Issue:** The writer's message validator checks path-like and filename/extension tokens, but the verifier additionally applies `_SENSITIVE` to the published text. A message the writer admits, such as `"invalid cartridge serial"`, `"hostname lookup failed"`, or `"bad grader token"`, is rejected by the verifier with `privacy-credential` — I reproduced all three against the checked-in verifier using the repo's own failure fixtures. Separately, `lf_diag_bounded_identity` rejects only `/`, `\`, `\n`, and `\r`, while `_bounded_identity` requires every character `>= 0x20`, so an identity containing a tab or other C0 control would be published and then rejected (`manifest-app`/`manifest-profile`). Identity values and current error descriptions are fixed literals, so this is latent, but it is another writer/verifier contract gap of the same class as WR-02.
**Fix:** Either make the writer reject the same sensitive-word and control-character set the verifier enforces (documenting it as a versioned policy), or relax the verifier for writer-generated prose fields and constrain the privacy scan to structural fields. Add a negative test for one sensitive-word message.

### IN-10: No regression test for twelve-digit `monotonic_ns` in the interrupted `events.jsonl` sidecar

**File:** `tests/installed-macos-host/test_diagnostics_evidence.py:286-300` (interrupted fixture), `:730-753` (new monotonic tests)
**Issue:** The WR-01 fix masks `monotonic_ns` inside `_scan_text`, which is shared by the sidecar path, but the two new regression tests cover only complete-capture `events.json`/`report.json` and failure `failure.json`/`report.json`. The interrupted fixture still uses `seq * 1000` timestamps, so the exact `events.jsonl` surface named in the fix commit has no twelve-digit regression test.
**Fix:** Seed `interrupted()` (or add a variant) with twelve-digit `monotonic_ns` values and assert `verify_bundle` returns an incomplete pass.

---

_Reviewed: 2026-12-10T18:05:00Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_

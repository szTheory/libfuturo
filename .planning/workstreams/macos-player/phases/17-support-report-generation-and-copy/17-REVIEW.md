---
phase: 17-support-report-generation-and-copy
reviewed: 2026-12-10T17:48:22Z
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
  warning: 2
  info: 8
  total: 10
  necessity: 0
status: issues_found
---

# Phase 17: Code Review Report

**Reviewed:** 2026-12-10T17:48:22Z
**Depth:** standard
**Files Reviewed:** 10
**Status:** issues_found

## Summary

The support-report pair is implemented coherently on both sides of the installed-player boundary. The writer (`LFHostDiagnostics.m`) and the stdlib verifier (`diagnostics_evidence.py`) agree on the report schema, fixed sentences, event tail, metric arithmetic, bounds, failure fragments, and 80-column wrapping; I traced those paths field by field and found no writer/verifier drift in the normal cases. The report-write-failure injection is correctly shaped in both the capture (`interrupted` evidence, no report pair) and failure (`nothing published`) directions, and the copy action resolves the last successfully finalized bundle, re-validates the file privately, and verifies the pasteboard round-trip.

Two Warning-level defects remain. The verifier's bare 12-digit "machine identifier" heuristic false-rejects legitimate absolute `monotonic_ns` values (100 s–1000 s of host uptime) that the writer now also embeds in `report.json`; I reproduced the rejection against the checked-in verifier. Separately, the writer's path-free message validator accepts newlines/control characters that the verifier then rejects, so a message the writer admits can make its own bundle unverifiable and inject lines into the human report.

I ran the fast verifier contract suite (`python3 -B test_diagnostics_evidence.py`, 93 tests, pass), `bash -n`/`sh -n`/`py_compile` on the changed scripts, and the reproduction probes below. The native app journeys were not run (they launch AppKit windows and are the phase gate, not a review step).

## Warnings

### WR-01: Privacy scan false-rejects real `monotonic_ns` values (100 s–1000 s uptime)

**File:** `tests/installed-macos-host/diagnostics_evidence.py:198-201` (regex), `:1143-1149` (new `report.json` scan), `:1240-1243` (`events.json` scan)
**Issue:** `_PRIVATE_IDENTIFIER` treats any isolated run of exactly 12 decimal digits as a machine identifier. The writer records absolute `CLOCK_MONOTONIC` nanoseconds (`src/macos-host/LFHostDiagnostics.m:201-208`, events sourced from `LFHostApplication.m:186-194`). A `monotonic_ns` value is a bare 12-digit integer whenever host uptime is roughly 100 s to 1000 s — exactly the window a freshly booted CI runner or a just-rebooted Mac is in. `_scan_text` runs over both `events.json` and, now, `report.json` (which stores the same raw `monotonic_ns` for the last 20 events), so a legitimate bundle is rejected with `privacy-machine-identifier`.

I reproduced it with the repo's own verifier and fixtures (rewriting a bundle's timestamps to `300000000000 + i*1000`):
```
REJECTED: privacy-machine-identifier
```
The checked-in unit tests miss this because their fixtures use tiny timestamps (e.g. `seq * 1000`), and `test_sha256_digit_run_is_not_a_machine_identifier` only masks 64-hex digests. This is a pre-existing latent flaw in the `events.json` scan, but Phase 17 extends the same surface to the new `report.json`, and the native `success`/`copy-report`/`copy-report-failure`/`limit`/... journeys all run `verify_bundle`, so `native_diagnostics` can fail on a freshly booted host despite correct writer output.
**Fix:** Do not apply the bare 12-digit-run heuristic to structured timestamp data. Either mask `"monotonic_ns": <digits>` (and JSONL event timestamps) before `_PRIVATE_IDENTIFIER`, or drop the 12-digit-only alternative and rely on the structured MAC/email/IPv4 patterns plus the explicit `_SENSITIVE` field-name scan. Add a regression fixture whose `monotonic_ns` is a 12-digit integer.

### WR-02: Path-free validation accepts newlines/control chars; the verifier then rejects the writer's own bundle

**File:** `src/macos-host/LFHostDiagnostics.m:332-382` (`lf_diag_message_is_path_free`), reached via `:1564`, `:1637`, `:1753-1800`, `:1879-1881`
**Issue:** `lf_diag_message_is_path_free` rejects `/`, `\`, `~`, `://`, `%2f/%5c`, `..`, and filename/extension tokens, but it never rejects newline, CR, NUL, or other control characters. By contrast, `lf_diag_bounded_identity` (`:236-243`) explicitly rejects `\n`/`\r` for the neighboring fields. The failure summary and human report assume each `Message:` is one physical line: `failureSummaryTextWithEnded` (`:1797-1800`) and `reportTextWithDocument` (`:1636-1639`) append `@"Message: %@"`, then wrap and join with `\n`. A message containing `\n` therefore becomes multiple physical lines. The verifier splits on lines and requires an exact one-line `Message:` for both `summary.txt` (`_validate_failure_summary`, `diagnostics_evidence.py:1124-1125`) and `report.txt` (`_validate_report_text`), so the writer publishes a bundle that the shipped verifier cannot validate. I reproduced the mismatch with a writer-accepted message (`"unsupported mapper\nStatus: Complete"`): `REJECTED: failure-summary-message`. The embedded line is also copied verbatim to the clipboard by the new Copy Support Report action. Current call sites pass fixed `NSError.localizedDescription` strings, so this is latent rather than currently reachable, but the writer's contract admits it.
**Fix:** In `lf_diag_message_is_path_free`, reject any character `< 0x20` or `== 0x7F` (matching `lf_diag_bounded_identity`), and add a negative test that a newline-bearing `coreMessage` is omitted rather than written. Optionally make the report/summary renderer fold such messages to a single line.

## Info

### IN-01: Exported `LFHostDiagnosticsReportMaxEvents` duplicates the static cap and has no consumer

**File:** `src/macos-host/LFHostDiagnostics.h:29`, `src/macos-host/LFHostDiagnostics.m:33`, `:58`
**Issue:** The public constant `LFHostDiagnosticsReportMaxEvents = 20U` is referenced nowhere (grep finds only its declaration/definition); behavior is governed by the separate static `kLFDiagReportMaxEvents = 20U`. Two sources of truth for the same versioned value can drift, and the public symbol currently promises nothing.
**Fix:** Have `kLFDiagReportMaxEvents` alias `LFHostDiagnosticsReportMaxEvents` (or remove the exported symbol) so the versioned contract has one owner.

### IN-02: Constant cross-check omits the report-only bounds and schema version

**File:** `tests/installed-macos-host/test_diagnostics_evidence.py:1144-1166`
**Issue:** `test_verifier_bounds_match_writer_constants` ties 10 writer constants to verifier constants, but not `kLFDiagReportMaxDurationSeconds`, `kLFDiagReportMaxFrames`, `LFHostDiagnosticsReportSchemaVersion`, or the report events cap via the exported symbol. `bounds.max_duration_seconds`, `bounds.max_frames`, and `report_schema` could drift from the verifier without any unit failure; the only guard would be the non-ci native journey.
**Fix:** Add those names to `expected` (e.g. `kLFDiagReportMaxFrames -> de.MAX_REPORT_FRAMES`, `kLFDiagReportMaxDurationSeconds -> de.MAX_DURATION_SECONDS`) and tie `REPORT_SCHEMA_VERSION` to a parsed writer constant.

### IN-03: Header method docs omit the newly published report pair

**File:** `src/macos-host/LFHostDiagnostics.h:101-108`, `:120-126`
**Issue:** The class comment says every finalized capture and failure bundle carries `report.json`/`report.txt`, but `finalizeFailureWithEvents:` still documents publishing only "failure.json, summary.txt, and manifest.json", and `finalizeWithReason:` documents only "events.json and summary.txt ... rewrites the manifest". The interface docs are now inconsistent with behavior (AGENTS.md requires docs/declarations/tests to stay aligned).
**Fix:** Extend both method comments to name the report pair and the all-or-nothing removal on failure.

### IN-04: Copy clears the clipboard before the write can fail

**File:** `src/macos-host/LFHostApplication.m:6138-6141`
**Issue:** `performSupportReportCopy` calls `[pasteboard clearContents]` and then `setString:`. If `setString:` fails, the function returns `NO` after the user's existing clipboard contents have already been destroyed. (This is user clipboard state, not bundle data.)
**Fix:** Stage the write on a temporary/owned pasteboard item, or accept the loss explicitly; at minimum note it in the failure path.

### IN-05: Test pasteboard falls back to the general pasteboard and is never released

**File:** `src/macos-host/LFHostApplication.m:6130-6136`; `tests/installed-macos-host/run-native-diagnostics.sh:199-207`
**Issue:** The test isolation comment says the copy journey "never reads or writes the user's general pasteboard", but if `pasteboardWithName:` returns nil the code silently falls through to `generalPasteboard`. The uniquely named pasteboards are also never released (`releaseGlobally`), leaving run-owned system pasteboard state behind after the journey.
**Fix:** In the testing branch, treat a nil named pasteboard as a copy failure instead of falling back, and release the named pasteboard in the journey cleanup.

### IN-06: The copy-report shell check cannot detect copy-time mutation

**File:** `tests/installed-macos-host/run-native-diagnostics.sh:506-519`, `:545-556`
**Issue:** The digest/mtime snapshots are both taken after `wait_for_result`, i.e. after the app has already performed the copy (the result marker is written after the copy phase). The diff therefore only proves termination did not mutate the report; the failure message "copy changed the report digest/mtime" overstates what is checked. The real mutation guard is the in-app SHA-256 re-read in `performSupportReportCopy` (testing build).
**Fix:** Snapshot before launching the copy action (or have the app record pre-copy digests), or reword the assertion to what it actually proves.

### IN-07: Usage text omits the new test diagnostics mode

**File:** `src/macos-host/LFHostApplication.m:11951`
**Issue:** The `--test-diagnostics` usage string lists `...|copy-report|copy-report-failure` but not `report-write-failure` (and already omitted the `failure-*` modes). The parser accepts the mode, so only the help text is stale.
**Fix:** Add `report-write-failure` (and the failure-* modes) to the usage string.

### IN-08: `_TRUSTED_REPORT_LINES`/`_TRUSTED_SUMMARY_LINES` skip logic does not survive wrapping

**File:** `tests/installed-macos-host/diagnostics_evidence.py:974-998`, `:208`, used at `:1149`, `:1265`
**Issue:** `_scan_text` skips lines that equal a trusted sentence exactly, but the privacy paragraph exceeds 80 columns and is wrapped, so none of its physical lines equal `REPORT_PRIVACY`/`SUMMARY_PRIVACY`. The sentences are consequently scanned anyway. They pass today only because their wording happens not to match `_SENSITIVE`/`_PRIVATE_IDENTIFIER`; a future trusted sentence containing e.g. "machine id" or a 12-digit run would be rejected despite the "trusted" set.
**Fix:** Scan the pre-wrap logical lines (or compare against wrapped forms) when applying the trusted-line exemption, or drop the misleading exemption and assert the fixed sentences are scanner-safe in a test.

---

_Reviewed: 2026-12-10T17:48:22Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_

---
phase: 17-support-report-generation-and-copy
verified: 2026-12-10T23:42:17Z
status: passed
score: 16/16 must-haves verified
covered_files:
  - ".planning/workstreams/macos-player/phases/17-support-report-generation-and-copy/17-01-PLAN.md"
  - ".planning/workstreams/macos-player/phases/17-support-report-generation-and-copy/17-01-SUMMARY.md"
  - ".planning/workstreams/macos-player/phases/17-support-report-generation-and-copy/17-02-PLAN.md"
  - ".planning/workstreams/macos-player/phases/17-support-report-generation-and-copy/17-02-SUMMARY.md"
  - ".planning/workstreams/macos-player/phases/17-support-report-generation-and-copy/17-03-PLAN.md"
  - ".planning/workstreams/macos-player/phases/17-support-report-generation-and-copy/17-03-SUMMARY.md"
  - "docs/native-macos-host.md"
  - "scripts/check-macos-player.sh"
  - "src/macos-host/LFHostApplication.m"
  - "src/macos-host/LFHostDiagnostics.h"
  - "src/macos-host/LFHostDiagnostics.m"
  - "tests/installed-macos-host/CMakeLists.txt"
  - "tests/installed-macos-host/LFHostDiagnosticsTests.m"
  - "tests/installed-macos-host/diagnostics_evidence.py"
  - "tests/installed-macos-host/run-native-diagnostics.sh"
  - "tests/installed-macos-host/test_diagnostics_evidence.py"
covered_digest: "v4:sha256:89bb98fb053bb27969d988448aa47e752b7392564ff3f8a629c3b42f62c78b6a"
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: passed
  previous_score: 16/16
  gaps_closed: []
  gaps_remaining: []
  regressions: []
---

# Phase 17: Support Report Generation and Copy Verification Report

**Phase Goal:** A user can generate one complete support report pair — a human-readable summary and a versioned machine-readable document — for a failed open or a captured session, with bounded timing evidence and the settled privacy contract, and can copy the redacted summary to the clipboard.
**Verified:** 2026-12-10T23:42:17Z
**Status:** passed
**Re-verification:** Yes — stale-verification refresh after later phases changed shared files (no gap-closure plans re-run)

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
| --- | --- | --- | --- |
| 1 | Every newly finalized capture/failure bundle carries `report.json` + `report.txt` and manifest `report_schema` 1; legacy bundles without the marker are still accepted. | ✓ VERIFIED | `manifest[@"report_schema"] = @(LFHostDiagnosticsReportSchemaVersion)` at `LFHostDiagnostics.m:1092`; reports built/written in both finalize paths (1935-1978, 2091-2113); verifier accepts marker-present/marker-absent branches (`diagnostics_evidence.py:407`). Tests: `test_complete_zero_frames_report_pair_passes`, `test_legacy_complete_without_report_passes`, `test_legacy_failure_without_report_passes` pass. |
| 2 | Report pair carries player/build identity, core/profile identity, content digest + bounded byte length, and failure stage/error chain where a failure occurred. | ✓ VERIFIED | `reportDocumentWithStatus` builds `app`, `profile`, `content`, optional `failure` (stage, stage_description, error.code/underlying_code/core_status, core_message) at `LFHostDiagnostics.m:1537-1605`. `test_failure_basic` and report tests pass. |
| 3 | Human report is concise/one page: identities, optional failure detail, timing summary, last 20 events, wrapped at 80 columns. | ✓ VERIFIED | `reportTextWithDocument` (1608-1713) emits the full template and wraps every logical line with `lf_diag_wrap_line(line, 80)`; `lf_test_zero_frames` asserts every line <= 80; `lf_test_report_tail` asserts events 6–25 of a 25-event capture. |
| 4 | Machine report has the same facts with `report_schema` 1 and is parseable without human text. | ✓ VERIFIED | `report_schema` 1 plus `kind`, `status`, `generated`, `app`, `profile`, `content`, `failure`, `bounds`, `timing`, `events` written by `reportDocumentWithStatus` (`document[@"report_schema"]` at 1548); verifier independently loads and validates the JSON (`_verify_report`, `_validate_report_document`). |
| 5 | Timing summary reports frame interval, advance duration, render latency, input-to-sample delay (mean/p95/max ms), dropped-audio intervals, and frame total from recorded events with units and a stated boundary. | ✓ VERIFIED | `reportTimingForEvents` (`LFHostDiagnostics.m:1433-1535`) implements the pairing rules; `units: milliseconds` and the fixed `boundary` sentence emitted at 1526-1527; verifier recomputes with `compute_timing` (`diagnostics_evidence.py:717`). `lf_test_report_timing` plus contract tests pass. |
| 6 | Zero-event bundle emits a valid report stating no events/samples; one-event report serializes. | ✓ VERIFIED | `lf_test_zero_frames` asserts empty `events`, four metrics `sample_count 0` with nulls, and `No events were recorded.` (`LFHostDiagnostics.m:1686`); `test_complete_zero_frames_report_pair_passes` passes; `copy-report` journey finalizes a zero-event capture successfully. |
| 7 | Verifier independently recomputes timing/tail/bounds/identities and rejects disagreement. | ✓ VERIFIED | `_validate_report_document` compares `timing` to `compute_timing(events)` and `report["events"]` to the exact last-20 tail (965-975); truncated-report tail handling bounds tampering (1156-1181). Negative tests: `test_report_timing_mismatch_rejected`, `test_report_non_tail_events_rejected`, `test_metric_value_must_be_three_decimal_string`, `test_wrong_report_schema_rejected` pass. |
| 8 | Report content excludes ROM/save bytes, paths/filenames, credentials, machine identifiers; verifier re-scans rather than trusting the writer. | ✓ VERIFIED | `_verify_report` runs `_scan_raw` then `_scan_text` on both files (1425-1483). Tests: `test_report_text_filename_sentinel_rejected`, `test_report_json_raw_content_sentinel_rejected`, `test_report_home_path_rejected`, `test_report_credential_token_rejected`, `test_report_machine_identifier_rejected` pass. |
| 9 | Game menu copies `report.txt` verbatim to the clipboard and confirms non-modally, never a modal alert. | ✓ VERIFIED | `_copyMenuItem` titled `Copy Support Report` in Game menu (`LFHostApplication.m:3466-3470`); `performSupportReportCopy` reads bytes and does `setString:forType:` + read-back equality (6270+); `copySupportReport:` posts accessibility announcements only (6396-6415), no `NSAlert` in the copy path. `copy-report` journey passes. |
| 10 | Copy performs no network/upload/screen-capture/telemetry and never mutates the bundle or report file. | ✓ VERIFIED | Copy path only opens/reads `report.txt` with `O_RDONLY|O_CLOEXEC|O_NOFOLLOW` and writes the pasteboard; no network call added. Script snapshots report digest+mtime before/after and compares copied bytes to `report.txt` (run-native-diagnostics.sh:574-645). `native_diagnostics` passes 1/1. |
| 11 | Action enabled only when a completed report exists; zero-event report is a valid copy source; disabled rather than copying when none exists. | ✓ VERIFIED | `validateMenuItem` returns `[self supportReportTextURL] != nil` (4261-4262); `copy-report` phase 0 asserts disabled and announces `No support report is available to copy.` without touching the pasteboard; phase 1 asserts zero-event report copies successfully. |
| 12 | Copy source is the last finalized report in this run, including a failure record's report. | ✓ VERIFIED | `_lastSupportReportBundleURL` set only in `finalizeDiagnosticsWithReason` (5441) and in `recordOpenFailure` after a successful failure finalize (6210); `copy-report-failure` asserts the failure bundle is the copy source and copies byte-for-byte. |
| 13 | Installed-player checks accept the pair for success/limit/failure, prove copied bytes equal `report.txt`, and leave evidence unchanged. | ✓ VERIFIED | `assert_complete_bundle`/`assert_failure_bundle` require the pair + `report_schema` 1; interrupted bundles forbid report files; `verify_bundle` invoked on every bundle; copy digest/mtime snapshots. `native_diagnostics` 1/1 pass. |
| 14 | Report-write failure never publishes a partial report: capture stays an accepted interrupted bundle; failure record publishes no partial evidence. | ✓ VERIFIED | Injection stages consumed once in both finalize paths (`LFHostDiagnostics.m` 1959, 2041); `removePublished*FilesIfPresent` unlinks both report files; a failed failure-record finalize now also `rmdir`s the empty bundle (1737-1741, added after the previous verification). Writer tests `lf_test_report_write_failure_capture{,midpair}` and `lf_test_report_write_failure_failure{,midpair}` assert no partial files; `report-write-failure` native journey passes. |
| 15 | Zero-event report remains valid/copyable; disabled state is stated and non-modal. | ✓ VERIFIED | Same evidence as truths 6 and 11; `copySupportReport:` disabled branch announces instead of touching the pasteboard. |
| 16 | In-phase docs name the report pair, timing summary/boundary, copy action, and local-only privacy contract; docs gate pins those facts. | ✓ VERIFIED | `docs/native-macos-host.md` Local diagnostics section (364+) carries the report pair, timing boundary, copy action, and local-only contract prose; `check_docs()` pins the report/copy facts scoped to that section, including `report.json`, `report.txt`, `report_schema`, `Copy Support Report`, `host monotonic timestamps`, `input-to-photon`, `last 20 events`, `input-to-sample`, `no upload or network` (`check-macos-player.sh:209-257`). `./scripts/check-macos-player.sh --docs` printed `product_documentation: result=pass`. |

**Score:** 16/16 truths verified (0 present, behavior-unverified)

### Required Artifacts

| Artifact | Expected | Status | Details |
| -------- | -------- | ------ | ------- |
| `src/macos-host/LFHostDiagnostics.h` | Schema constants + report-pair contract + test seam | ✓ VERIFIED | Report schema/event constants and report-write-failure seam declaration present |
| `src/macos-host/LFHostDiagnostics.m` | Report generation, manifest marker, deterministic timing, failure injection | ✓ VERIFIED | `reportTimingForEvents`, `reportDocumentWithStatus`, `reportTextWithDocument`, write paths, removal helpers all present on current tree |
| `tests/installed-macos-host/diagnostics_evidence.py` | Independent report/timing/tail/bounds/legacy/privacy validation | ✓ VERIFIED | `compute_timing`, `_validate_report_document`, `_validate_report_text`, `_verify_report`, constants present |
| `tests/installed-macos-host/test_diagnostics_evidence.py` | Accept/reject fixtures + writer-constant cross-check | ✓ VERIFIED | Contract suite passes within `diagnostics_evidence_contract` |
| `tests/installed-macos-host/LFHostDiagnosticsTests.m` | Writer-level report/timing/no-partial assertions | ✓ VERIFIED | `lf_test_report_timing`, `_tail`, `_failure_empty_report`, four write-failure tests in `lf_run_all` |
| `src/macos-host/LFHostApplication.m` | Copy menu/action, bounded read, pasteboard round-trip, journeys, failure-write mode | ✓ VERIFIED | Menu 3466; `supportReportTextURL` 6251; `performSupportReportCopy` 6270; `copySupportReport:` 6396; drivers present |
| `tests/installed-macos-host/run-native-diagnostics.sh` | Copy + write-failure journeys, report-pair assertions, byte comparison | ✓ VERIFIED | `copy-report`/`copy-report-failure` journeys, `assert_complete_bundle`/`assert_failure_bundle`, `verify_bundle` |
| `tests/installed-macos-host/CMakeLists.txt` | Measured native diagnostics wall time and updated timeout | ✓ VERIFIED | `native_diagnostics` PASS regex + `TIMEOUT 900`; comment now records twenty-seven journeys / 33.1 s measured (later phases added journeys; intent preserved) |
| `docs/native-macos-host.md` | Report pair, timing boundary, copy, local-only contract | ✓ VERIFIED | Local diagnostics section complete and gate-pinned |
| `scripts/check-macos-player.sh` | Section-scoped docs pins | ✓ VERIFIED | `require_local_diagnostics_text` + report/copy/local-only pins |

### Key Link Verification

| From | To | Via | Status | Details |
| ---- | -- | --- | ------ | ------- |
| `src/macos-host/LFHostDiagnostics.m` | `tests/installed-macos-host/diagnostics_evidence.py` | report_schema marker, key sets, timing algorithm, 20-event tail, 512 KiB bound | ✓ WIRED | Matching constants/logic on both sides; verifier recomputes and rejects mismatches; contract test passes |
| `src/macos-host/LFHostDiagnostics.m` | `tests/installed-macos-host/LFHostDiagnosticsTests.m` | finalize paths write the pair atomically; injection consumed by report path | ✓ WIRED | Writer tests call `finalizeWithReason`/`finalizeFailureWithEvents` and assert report/no-report shapes |
| `src/macos-host/LFHostApplication.m` | `src/macos-host/LFHostDiagnostics.m` | finalized bundle URL and its `report.txt` | ✓ WIRED | `_lastSupportReportBundleURL = writer.bundleURL`; `supportReportTextURL` appends `report.txt` |
| `tests/installed-macos-host/run-native-diagnostics.sh` | `tests/installed-macos-host/diagnostics_evidence.py` | `verify_bundle` on every report-carrying bundle | ✓ WIRED | `verify_bundle` in complete/failure assertions and copy journeys |
| `src/macos-host/LFHostDiagnostics.m` | `tests/installed-macos-host/LFHostDiagnosticsTests.m` | report-write-failure injection consumed only by report write | ✓ WIRED | `takeInjectedReportWriteFailure` before report writes only |
| `tests/installed-macos-host/test_diagnostics_evidence.py` | `src/macos-host/LFHostDiagnostics.m` | parsed compiled bound constants vs verifier constants | ✓ WIRED | Constant cross-check passes in contract suite |
| `docs/native-macos-host.md` | `scripts/check-macos-player.sh` | exact docs-contract phrases pinned by `check_docs` | ✓ WIRED | Section-scoped pins; docs gate passes |

### Data-Flow Trace (Level 4)

| Artifact | Data Variable | Source | Produces Real Data | Status |
| -------- | ------------- | ------ | ------------------ | ------ |
| `LFHostDiagnostics.m` report.json | `events`, `timing`, `bounds` | Recorded capture/failure events | Yes | ✓ FLOWING |
| `LFHostDiagnostics.m` report.txt | Human report lines | Same report document, wrapped | Yes | ✓ FLOWING |
| `LFHostApplication.m` copy | clipboard text | `report.txt` bytes read from the finalized bundle | Yes | ✓ FLOWING |
| `diagnostics_evidence.py` | expected timing/tail | Bundle's own `events` / `failure.events` | Yes | ✓ FLOWING |

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
| -------- | ------- | ------ | ------ |
| Writer + verifier contract CTest | `ctest --test-dir build/macos-player-nes --no-tests=error -R '^(host_diagnostics|diagnostics_evidence_contract)$' --output-on-failure` | 2/2 passed (1.06 s + 0.27 s) | ✓ PASS |
| Installed-player report + copy journeys | same command including `^native_diagnostics$` | 1/1 passed (46.30 s on this host) | ✓ PASS |
| Full evidence set, combined | `ctest --test-dir build/macos-player-nes --no-tests=error -R '^(host_diagnostics\|diagnostics_evidence_contract\|native_diagnostics)$' --output-on-failure` | 3/3 passed, 100% | ✓ PASS |
| Docs contract gate | `./scripts/check-macos-player.sh --docs` | `product_documentation: result=pass` | ✓ PASS |

### Probe Execution

No phase-declared or conventional `scripts/*/tests/probe-*.sh` probes exist for this phase; not applicable. Behavioral evidence came from the CTest suites above.

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
| ----------- | ----------- | ----------- | ------ | -------- |
| RPT-01 | 17-01, 17-02 | Human report with identity, stage/error, bounded events | ✓ SATISFIED | Report template + writer/native tests (truths 1-3, 9, 13) |
| RPT-02 | 17-01, 17-03 | Timing summary, units, stated measurement boundary | ✓ SATISFIED | `reportTimingForEvents`, verifier `compute_timing`, docs pins (truths 5, 16) |
| RPT-03 | 17-01, 17-02 | Versioned machine report parseable without human text | ✓ SATISFIED | `report_schema: 1` document + independent verifier (truths 4, 7) |
| SHR-01 | 17-02, 17-03 | Clipboard copy, confirmation, no data leaves machine | ✓ SATISFIED | Copy menu/action, pasteboard round-trip, byte comparison, docs (truths 9-13, 15) |
| PRIV-03 | 17-01, 17-02, 17-03 | Reports exclude sensitive content; no upload/network/capture | ✓ SATISFIED | Verifier re-scans + negative tests; no network surface (truths 8, 10, 14) |

No orphaned requirements: REQUIREMENTS.md maps only RPT-01, RPT-02, RPT-03, SHR-01, PRIV-03 to Phase 17, and all five appear in plan frontmatter and remain verified.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
| ---- | ---- | ------- | -------- | ------ |
| — | — | No `TBD`/`FIXME`/`XXX` debt markers in phase-modified files | — | None |

No stubs or hardcoded-empty render paths found: report content is derived from recorded events, and static returns are absent from the write/copy paths. The post-verification `fix(19)` change only removed an empty failure-record bundle directory and relaxed the writer test to accept an absent directory; it strengthens, not weakens, the no-partial-report contract. Ten Info-level code-review findings remain open in `17-REVIEW-DISPOSITION.md` (latent, non-blocking); the three Warnings were fixed and re-verified during execution.

### Human Verification Required

None. All acceptance criteria are covered by automated writer tests, the stdlib verifier contract, the installed-player native journeys, and the docs gate. No visual, real-time, or external-service behavior depends on human judgment for this phase.

### Gaps Summary

No gaps found on the current tree. The report pair is generated for both captured sessions and failed opens, the machine document is versioned and independently recomputed, the timing summary is bounded with explicit units and boundary, the privacy contract is enforced by an independent scanner, the copy action works for capture and failure reports with non-modal confirmation, and report-write failures cannot publish partial evidence. Documentation states and pins the delivered contract. The only change since the prior verification was a post-phase `fix(19)` commit that removes an empty failure-record bundle directory; it does not regress any Phase 17 truth, and all re-run evidence passes.

---

_Verified: 2026-12-10T23:42:17Z_
_Verifier: Claude (gsd-verifier)_

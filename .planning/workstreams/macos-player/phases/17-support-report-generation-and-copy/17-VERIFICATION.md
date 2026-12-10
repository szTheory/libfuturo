---
phase: 17-support-report-generation-and-copy
verified: 2026-12-10T18:20:00Z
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
covered_digest: "v4:sha256:73d0ad752462f0521439f1bc2cfb222e516c6a0ae5f2c21c8c24f0b244f94660"
behavior_unverified: 0
overrides_applied: 0
---

# Phase 17: Support Report Generation and Copy Verification Report

**Phase Goal:** A user can generate one complete support report pair — a human-readable summary and a versioned machine-readable document — for a failed open or a captured session, with bounded timing evidence and the settled privacy contract, and can copy the redacted summary to the clipboard.
**Verified:** 2026-12-10T18:20:00Z
**Status:** passed
**Re-verification:** No — initial verification

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
| --- | --- | --- | --- |
| 1 | Every newly finalized capture/failure bundle carries `report.json` + `report.txt` and manifest `report_schema` 1; legacy bundles without the marker are still accepted. | ✓ VERIFIED | `manifest[@"report_schema"] = @1` at `LFHostDiagnostics.m:1092`; reports written in both finalize paths (lines 1930-1978, 2085-2113); verifier `_validate_manifest_base` (405-408) and complete/failure branches (1168-1247). Tests: `test_complete_zero_frames_report_pair_passes`, `test_legacy_complete_without_report_passes`, `test_legacy_failure_without_report_passes` — all pass. |
| 2 | Report pair carries player/build identity, core/profile identity, content digest + bounded byte length, and failure stage/error chain where a failure occurred. | ✓ VERIFIED | `reportDocumentWithStatus` builds `app`, `profile`, `content`, optional `failure` (stage, stage_description, error.code/underlying_code/core_status, core_message) at `LFHostDiagnostics.m:1552-1584`. `test_failure_basic` and report tests pass. |
| 3 | Human report is concise/one page: identities, optional failure detail, timing summary, last 20 events, wrapped at 80 columns. | ✓ VERIFIED | `reportTextWithDocument` (1608-1712) emits the full template and wraps every logical line with `lf_diag_wrap_line(line, 80)`; `lf_test_zero_frames` asserts `line.length <= 80` for every line; `lf_test_report_tail` asserts events 6–25 of a 25-event capture. |
| 4 | Machine report has the same facts with `report_schema` 1 and is parseable without human text. | ✓ VERIFIED | `report_schema`, `kind`, `status`, `generated`, `app`, `profile`, `content`, `failure`, `bounds`, `timing`, `events` written by `reportDocumentWithStatus`; verifier independently loads and validates the JSON (`_verify_report`, `_validate_report_document`). |
| 5 | Timing summary reports frame interval, advance duration, render latency, input-to-sample delay (mean/p95/max ms), dropped-audio intervals, and frame total from recorded events with units and a stated boundary. | ✓ VERIFIED | `reportTimingForEvents` (`LFHostDiagnostics.m:1433-1535`) implements all pairing rules; `units: milliseconds` and fixed `boundary` sentence emitted; verifier recomputes with `compute_timing` (diagnostics_evidence.py:717-782). `lf_test_report_timing` plus contract tests pass. |
| 6 | Zero-event bundle emits a valid report stating no events/samples; one-event report serializes. | ✓ VERIFIED | `lf_test_zero_frames` asserts empty `events`, four metrics `sample_count 0` with nulls, and `No events were recorded.`; `test_complete_zero_frames_report_pair_passes` passes; `copy-report` native journey finalizes a zero-event capture successfully. |
| 7 | Verifier independently recomputes timing/tail/bounds/identities and rejects disagreement. | ✓ VERIFIED | `_validate_report_document` compares `timing` to `compute_timing(events)` and `report["events"]` to the exact last-20 tail. Negative tests: `test_report_timing_mismatch_rejected`, `test_report_non_tail_events_rejected`, `test_metric_value_must_be_three_decimal_string`, `test_wrong_report_schema_rejected` — all pass. |
| 8 | Report content excludes ROM/save bytes, paths/filenames, credentials, machine identifiers; verifier re-scans rather than trusting the writer. | ✓ VERIFIED | `_verify_report` runs `_scan_raw` then `_scan_text` on both files (diagnostics_evidence.py:1145-1161). Tests: `test_report_text_filename_sentinel_rejected`, `test_report_json_raw_content_sentinel_rejected`, `test_report_home_path_rejected`, `test_report_credential_token_rejected`, `test_report_machine_identifier_rejected` — all pass. |
| 9 | Game menu copies `report.txt` verbatim to the clipboard and confirms non-modally, never a modal alert. | ✓ VERIFIED | `_copyMenuItem` titled `Copy Support Report` in Game menu (`LFHostApplication.m:3391-3397`); `performSupportReportCopy` reads bytes, `setString:forType:`, read-back equality (6092-6216); `copySupportReport:` posts accessibility announcement only, no NSAlert (6218-6237). `copy-report` journey passes. |
| 10 | Copy performs no network/upload/screen-capture/telemetry and never mutates the bundle or report file. | ✓ VERIFIED | Copy path only opens/reads `report.txt` with `O_RDONLY|O_NOFOLLOW`, writes pasteboard, and (test path) SHA-256 pre/post compares; no network calls added. Script snapshots report digest+mtime before/after and `cmp`s copied bytes to `report.txt` (run-native-diagnostics.sh:484-560). `native_diagnostics` passes 1/1 (21.1 s). |
| 11 | Action enabled only when a completed report exists; zero-event report is a valid copy source; disabled instead of copying when none exists. | ✓ VERIFIED | `validateMenuItem` returns `[self supportReportTextURL] != nil` (4171-4173); `copy-report` phase 0 asserts disabled, invoking it posts `No support report is available to copy.`, and the pasteboard/output are untouched; phase 1 asserts zero-event report copies successfully. |
| 12 | Copy source is the last finalized report in this run, including a failure record's report. | ✓ VERIFIED | `_lastSupportReportBundleURL` set only in `finalizeDiagnosticsWithReason` when `finalized` and in `recordOpenFailure` after a successful `finalizeFailureWithEvents:` (5334, 6061); `copy-report-failure` asserts the failure bundle is the copy source and copies byte-for-byte. |
| 13 | Installed-player checks accept the pair for success/limit/failure, prove copied bytes equal `report.txt`, and leave evidence unchanged. | ✓ VERIFIED | `assert_complete_bundle`/`assert_failure_bundle` require the pair + `report_schema` 1; `assert_interrupted_bundle` forbids report files; `verify_bundle` invoked on every bundle; copy digest/mtime snapshots. `native_diagnostics` 1/1 pass, 18 journeys. |
| 14 | Report-write failure never publishes a partial report: capture stays an accepted interrupted bundle; failure record publishes no partial evidence. | ✓ VERIFIED | Injection stages consumed once in both finalize paths (`LFHostDiagnostics.m:1953-1978, 2035-2113`); `removePublished*FilesIfPresent` unlinks both report files. Writer tests `lf_test_report_write_failure_capture{,midpair}` and `lf_test_report_write_failure_failure{,midpair}` assert no report/partial files; `report-write-failure` native journey passes. |
| 15 | Zero-event report remains valid/copyable; disabled state is stated and non-modal. | ✓ VERIFIED | Same evidence as truths 6 and 11; `copySupportReport:` disabled branch announces instead of touching the pasteboard. |
| 16 | In-phase docs name the report pair, timing summary/boundary, copy action, and local-only privacy contract; docs gate pins those facts. | ✓ VERIFIED | `docs/native-macos-host.md` Local diagnostics section contains all required prose; `check_docs()` pins nine phrases scoped to that section (`check-macos-player.sh:202-215`); `./scripts/check-macos-player.sh --docs` printed `product_documentation: result=pass`. |

**Score:** 16/16 truths verified (0 present, behavior-unverified)

### Required Artifacts

| Artifact | Expected | Status | Details |
| -------- | -------- | ------ | ------- |
| `src/macos-host/LFHostDiagnostics.h` | Schema constants + report-pair contract + test seam | ✓ VERIFIED | Lines 20-29, 133-147; exported constants defined at `LFHostDiagnostics.m:32-33` |
| `src/macos-host/LFHostDiagnostics.m` | Report generation, manifest marker, deterministic timing, failure injection | ✓ VERIFIED | `reportTimingForEvents`, `reportDocumentWithStatus`, `reportTextWithDocument`, write paths, removal helpers |
| `tests/installed-macos-host/diagnostics_evidence.py` | Independent report/timing/tail/bounds/legacy/privacy validation | ✓ VERIFIED | `compute_timing`, `_validate_report_document`, `_validate_report_text`, `_verify_report`, constant cross-check |
| `tests/installed-macos-host/test_diagnostics_evidence.py` | Accept/reject fixtures + writer-constant cross-check | ✓ VERIFIED | 95 tests pass |
| `tests/installed-macos-host/LFHostDiagnosticsTests.m` | Writer-level report/timing/no-partial assertions | ✓ VERIFIED | `lf_test_report_timing`, `_tail`, `_failure_empty_report`, four write-failure tests in `lf_run_all` |
| `src/macos-host/LFHostApplication.m` | Copy menu/action, bounded read, pasteboard round-trip, journeys, failure-write mode | ✓ VERIFIED | Menu 3391; `supportReportTextURL` 6073; `performSupportReportCopy` 6092; drivers 6742/7359/7480 |
| `tests/installed-macos-host/run-native-diagnostics.sh` | Copy + write-failure journeys, report-pair assertions, byte comparison | ✓ VERIFIED | Lines 200, 321-360, 400-420, 484-560, 595-743 |
| `tests/installed-macos-host/CMakeLists.txt` | Measured 18-journey timeout | ✓ VERIFIED | Comment contains `eighteen journeys` and `measured wall time ... 23.5 s`, TIMEOUT 900 |
| `docs/native-macos-host.md` | Report pair, timing boundary, copy, local-only contract | ✓ VERIFIED | Local diagnostics section complete |
| `scripts/check-macos-player.sh` | Section-scoped docs pins | ✓ VERIFIED | `require_local_diagnostics_text` + nine pins |

### Key Link Verification

| From | To | Via | Status | Details |
| ---- | -- | --- | ------ | ------- |
| `src/macos-host/LFHostDiagnostics.m` | `tests/installed-macos-host/diagnostics_evidence.py` | report_schema marker, key sets, timing algorithm, 20-event tail, 512 KiB bound | ✓ WIRED | Matching constants/logic on both sides; verifier recomputes and rejects mismatches; 95 tests pass |
| `src/macos-host/LFHostDiagnostics.m` | `tests/installed-macos-host/LFHostDiagnosticsTests.m` | finalize paths write the pair atomically; injection consumed by report path | ✓ WIRED | Writer tests call `finalizeWithReason`/`finalizeFailureWithEvents` and assert report/no-report shapes |
| `src/macos-host/LFHostApplication.m` | `src/macos-host/LFHostDiagnostics.m` | finalized bundle URL and its `report.txt` | ✓ WIRED | `_lastSupportReportBundleURL = writer.bundleURL`; `supportReportTextURL` appends `report.txt` |
| `tests/installed-macos-host/run-native-diagnostics.sh` | `tests/installed-macos-host/diagnostics_evidence.py` | `verify_bundle` on every report-carrying bundle | ✓ WIRED | `verify_bundle "$BUNDLE"` in complete/failure assertions and copy journeys |
| `src/macos-host/LFHostDiagnostics.m` | `tests/installed-macos-host/LFHostDiagnosticsTests.m` | report-write-failure injection consumed only by report write | ✓ WIRED | `takeInjectedReportWriteFailure` before report writes only; no effect on event/frame writes |
| `tests/installed-macos-host/test_diagnostics_evidence.py` | `src/macos-host/LFHostDiagnostics.m` | parsed compiled bound constants vs verifier constants | ✓ WIRED | `test_verifier_bounds_match_writer_constants` parses ten `kLFDiag*` constants; passes |
| `docs/native-macos-host.md` | `scripts/check-macos-player.sh` | exact docs-contract phrases pinned by `check_docs` | ✓ WIRED | Nine section-scoped pins; docs gate passes |

### Data-Flow Trace (Level 4)

| Artifact | Data Variable | Source | Produces Real Data | Status |
| -------- | ------------- | ------ | ------------------ | ------ |
| `LFHostDiagnostics.m` report.json | `events`, `timing`, `bounds` | Recorded capture/failure events (`_events`, `retained`) | Yes | ✓ FLOWING |
| `LFHostDiagnostics.m` report.txt | Human report lines | Same report document, wrapped | Yes | ✓ FLOWING |
| `LFHostApplication.m` copy | clipboard text | `report.txt` bytes read from the finalized bundle | Yes | ✓ FLOWING |
| `diagnostics_evidence.py` | expected timing/tail | Bundle's own `events` / `failure.events` | Yes | ✓ FLOWING |

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
| -------- | ------- | ------ | ------ |
| Verifier contract suite | `python3 -B tests/installed-macos-host/test_diagnostics_evidence.py` | 95 tests, OK | ✓ PASS |
| Writer + contract CTest | `ctest --test-dir build/macos-player-nes -R '^(host_diagnostics|diagnostics_evidence_contract)$'` | 2/2 passed | ✓ PASS |
| Installed-player report + copy journeys | `ctest --test-dir build/macos-player-nes -R '^native_diagnostics$'` | 1/1 passed (21.11 s, 18 journeys) | ✓ PASS |
| Docs contract gate | `./scripts/check-macos-player.sh --docs` | `product_documentation: result=pass` | ✓ PASS |

### Probe Execution

No phase-declared or conventional `scripts/*/tests/probe-*.sh` probes exist for this phase; not applicable. Behavioral evidence came from the CTest suites above.

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
| ----------- | ----------- | ----------- | ------ | -------- |
| RPT-01 | 17-01, 17-02 | Human report with identity, stage/error, bounded events | ✓ SATISFIED | Report template + writer/native tests (truths 1-3, 9, 13) |
| RPT-02 | 17-01, 17-03 | Timing summary, units, stated measurement boundary | ✓ SATISFIED | `reportTimingForEvents`, verifier `compute_timing`, docs pins (truths 5, 16) |
| RPT-03 | 17-01, 17-02 | Versioned machine report parseable without human text | ✓ SATISFIED | `report_schema: 1` document + independent verifier (truths 4, 7) |
| SHR-01 | 17-02, 17-03 | Clipboard copy, confirmation, no data leaves machine | ✓ SATISFIED | Copy menu/action, named-pasteboard round-trip, byte comparison, docs (truths 9-13, 15) |
| PRIV-03 | 17-01, 17-02, 17-03 | Reports exclude sensitive content; no upload/network/capture | ✓ SATISFIED | Verifier re-scans + negative tests; no network surface (truths 8, 10, 14) |

No orphaned requirements: REQUIREMENTS.md maps only RPT-01, RPT-02, RPT-03, SHR-01, PRIV-03 to Phase 17, and all five appear in plan frontmatter and are verified.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
| ---- | ---- | ------- | -------- | ------ |
| — | — | No `TBD`/`FIXME`/`XXX` debt markers in phase-modified files | — | None |

No stubs or hardcoded-empty render paths found: report content is derived from recorded events, and static returns are absent from the write/copy paths. Ten Info-level code-review findings remain open (latent, non-blocking, recorded in `17-REVIEW-DISPOSITION.md`); the three Warnings (WR-01/02/03) were fixed and re-verified.

### Human Verification Required

None. All acceptance criteria are covered by automated writer tests, the stdlib verifier contract, the installed-player native journeys, and the docs gate. No visual, real-time, or external-service behavior depends on human judgment for this phase.

### Gaps Summary

No gaps found. The report pair is generated for both captured sessions and failed opens, the machine document is versioned and independently recomputed, the timing summary is bounded with explicit units and boundary, the privacy contract is enforced by an independent scanner, the copy action works for capture and failure reports with a non-modal confirmation, and report-write failures cannot publish partial evidence. Documentation states and pins the delivered contract.

---

_Verified: 2026-12-10T18:20:00Z_
_Verifier: Claude (gsd-verifier)_

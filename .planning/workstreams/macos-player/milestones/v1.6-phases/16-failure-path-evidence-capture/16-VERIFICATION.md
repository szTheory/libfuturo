---
phase: 16-failure-path-evidence-capture
verified: 2026-12-10T23:39:32Z
status: passed
score: 19/19 must-haves verified
covered_files:
  - ".planning/workstreams/macos-player/phases/16-failure-path-evidence-capture/16-01-PLAN.md"
  - ".planning/workstreams/macos-player/phases/16-failure-path-evidence-capture/16-01-SUMMARY.md"
  - ".planning/workstreams/macos-player/phases/16-failure-path-evidence-capture/16-02-PLAN.md"
  - ".planning/workstreams/macos-player/phases/16-failure-path-evidence-capture/16-02-SUMMARY.md"
  - ".planning/workstreams/macos-player/phases/16-failure-path-evidence-capture/16-03-PLAN.md"
  - ".planning/workstreams/macos-player/phases/16-failure-path-evidence-capture/16-03-SUMMARY.md"
  - "docs/native-macos-host.md"
  - "scripts/check-macos-player.sh"
  - "src/macos-host/LFHost.h"
  - "src/macos-host/LFHostApplication.m"
  - "src/macos-host/LFHostDiagnostics.h"
  - "src/macos-host/LFHostDiagnostics.m"
  - "src/macos-host/LFHostSession.m"
  - "tests/installed-macos-host/CMakeLists.txt"
  - "tests/installed-macos-host/LFHostDiagnosticsTests.m"
  - "tests/installed-macos-host/diagnostics_evidence.py"
  - "tests/installed-macos-host/run-native-diagnostics.sh"
  - "tests/installed-macos-host/test_diagnostics_evidence.py"
covered_digest: "v4:sha256:2334d344ae3b8cd6d386f8b684226c87c095f112ede700363c56f04c36d3e1d0"
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: passed
  previous_score: 19/19
  gaps_closed: []
  gaps_remaining: []
  regressions: []
---

# Phase 16: Failure-Path Evidence Capture Verification Report

**Phase Goal:** A user can produce bounded, session-independent support evidence when content fails to open and recover incomplete capture evidence after an abnormal exit, with no playback session and no claim that an in-app logger captured the crash.
**Verified:** 2026-12-10T23:39:32Z
**Status:** passed
**Re-verification:** Yes — stale-verification refresh after Phases 17–19 changed shared host files; plans were not re-run.

## Goal Achievement

All 19 truths were re-checked against the current source tree, not copied from the prior report. The three phase evidence tests were re-run on the current tree and pass: `diagnostics_evidence_contract` (0.25 s), `host_diagnostics` (0.11 s), `native_diagnostics` (35.54 s, 27 journeys).

### Observable Truths

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | Failure record is a bounded, session-independent bundle with manifest kind `failure`, fixed-schema `failure.json`, and `summary.txt`. | ✓ VERIFIED | `LFHostDiagnostics.m:923` (`_bundleKind=@"failure"`), `:1073` (manifest kind), `:1744-1780` (failure document), `:1833-2015` (atomic failure.json/summary.txt/manifest writes). No session identity is written. Writer tests `lf_test_failure_basic`/`failure-ring`/`failure-message_redaction` pass. |
| 2 | Record always carries player/build identity, attempted profile, stable stage token, and raw error codes. | ✓ VERIFIED | `failureDocumentWithEvents` writes `app.version/build_revision`, `profile`, `stage`, `error.code/underlying_code/core_status`; stage tokens from `LFHostDiagnosticsFailureStage*`. Asserted in `failure.json` and the three native journeys. |
| 3 | Content digest and bounded byte length appear only when the open reached a successful content read. | ✓ VERIFIED | Digest retained immediately after a successful `readAtPath:` (`LFHostSession.m:1828-1849`); failure document emits `content` only when `_contentDigest != nil` (`LFHostDiagnostics.m:1767-1773`). Native journeys: content-read no content; profile-rejection/session-create content present. |
| 4 | Failure records retain the last N events before the failure, not the first N. | ✓ VERIFIED | `finalizeFailureWithEvents` keeps the last 32 (`kLFDiagFailureMaxEvents=32`, `LFHostDiagnostics.m:56`, `:1878-1884`); `lf_test_failure_ring` asserts 40 events → seq 9..40 written. |
| 5 | Path-like or filename-like core message is omitted, fail-closed. | ✓ VERIFIED | `lf_diag_message_is_path_free` (`LFHostDiagnostics.m:332-398`) rejects `/`, `\`, `~`, `://`, `%2f/%5c`, `..`, control/Unicode separators, known extensions and `name.ext`; store gated at `:1774-1776`, summary/report gate at `:1899-1901`. `lf_test_failure_message_redaction` passes. |
| 6 | Verifier accepts failure shape and rejects missing stage, missing error, and over-limit records. | ✓ VERIFIED | `diagnostics_evidence.py:1449-1493` failure branch; tests `test_failure_bundle_passes`, `test_failure_missing_stage_rejected`, `test_failure_missing_error_code_rejected`, `test_failure_event_count_bound`, `test_failure_document_byte_bound`, `test_failure_bundle_total_byte_bound`, `test_failure_one_sided_content_rejected`, `test_unknown_manifest_kind_rejected` pass. |
| 7 | Existing capture bundles still validate after manifest `kind` was added. | ✓ VERIFIED | `diagnostics_evidence.py:1517-1531` capture branch unchanged; `test_complete_with_frames_passes`, `test_interrupted_passes`, `test_stopped_at_limit_summary_passes` pass; `LFHostDiagnosticsTests.m` asserts `kind == capture` for complete/zero-frame/interrupted/duration/write-failure. |
| 8 | A failed open writes the bounded failure record before the alert appears. | ✓ VERIFIED | `LFHostApplication.m:11170` `recordOpenFailure:` precedes `:11172` `showOpenError:`; finalize is synchronous inside `recordOpenFailure` (`:6121-6216`). Native failure journeys assert the bundle exists at alert time. |
| 9 | Content-read, profile-rejection, and session-create each produce the named stage and raw error code. | ✓ VERIFIED | `LFHostFailureStageForOpenError` (`LFHostSession.m:92-122`); native journeys assert content-read/3/no-core, profile-rejection/5/no-core, session-create/5/core-status (`run-native-diagnostics.sh:1175-1190`, driver `LFHostApplication.m:7726-7782`). |
| 10 | A failed open leaves no opened playback session and no surviving core in every stage, including session-create. | ✓ VERIFIED | Driver asserts `!session.isOpened` for all three stages, no `instance-created` for content-read/profile-rejection, and created==1/destroyed==1 for session-create (`LFHostApplication.m:7762-7782`). |
| 11 | The open-failure alert offers `Show Diagnostics` that reveals the recorded bundle. | ✓ VERIFIED | Second button added when `_lastOpenFailureBundleURL != nil` (`LFHostApplication.m:11458-11466`); `NSAlertSecondButtonReturn` reveals via `revealDiagnosticsBundleURL:` (`:11654`); driver asserts the two-button alert and reveal recorder (`:7784-7796`). |
| 12 | Advance, Scheduler, and PlaybackStopped failures do not produce a session-independent record. | ✓ VERIFIED | Mapper returns nil for those codes (`LFHostSession.m:117-121`); `recordOpenFailure` clears the witness and returns without writing when the stage is empty (`LFHostApplication.m:6125-6132`). Playback-failure journeys keep one `Dismiss Error` button. |
| 13 | Installed-player checks inject all three stages and the v1.5 capture journeys still pass. | ✓ VERIFIED | `native_diagnostics` passed (35.54 s) with failure-content-read/profile-rejection/session-create plus all capture journeys. Later phases expanded the suite to 27 journeys; the CMake comment still records the measured wall time and an explicit journey count (`CMakeLists.txt:1051`). |
| 14 | On first launch after abnormal exit, each incomplete bundle yields one alert labeling incomplete in-app evidence with Show in Finder. | ✓ VERIFIED | Scan `incompleteDiagnosticsBundlesAtRoot:` (`LFHostApplication.m:5601-5661`); detection on shipped launch path (`:4065`); alert title/body/buttons (`:5767-5774`) says "It is not a crash report and does not capture the crash itself."; driver asserts exact copy and `_openPanel == nil` (`:7820-7836`). |
| 15 | `Inspect Incomplete Diagnostics` menu item is enabled while incomplete evidence exists. | ✓ VERIFIED | Menu item created at `LFHostApplication.m:3460-3465`; `validateMenuItem:` returns count>0 (`:4258-4260`); `refreshIncompleteDiagnosticsMenu` enables accordingly (`:5707-5715`). Driver asserts title and validated-enabled. |
| 16 | One-offer state is tracked in app preferences, never by changing the evidence. | ✓ VERIFIED | `markIncompleteBundleOffered` writes `libfuturo.diagnostics.incomplete-offered.<bundle>` to NSUserDefaults (`:5681-5704`), called at alert presentation (`:5766`), never inside the bundle. |
| 17 | A second launch does not repeat the offer for the same bundle, while the menu remains enabled. | ✓ VERIFIED | `incompleteBundleWasOffered:` gates offers (`:5687-5693`, `:5730-5737`); `recovery-repeat` driver asserts no alert, menu enabled, bundles present, no reveal (`:7870-7890`). |
| 18 | Recovery only reads the incomplete bundle; file bytes and mtimes are unchanged. | ✓ VERIFIED | Scan is read-only (`lstat`, private-owner checks, bounded read; root never created). Script snapshots SHA-256 + mtime of `manifest.json`, `INCOMPLETE`, `events.jsonl` across both launches and diffs them (`run-native-diagnostics.sh:1065-1080, 1198-1227`); `recovery-absent-root` asserts a nonexistent root stays absent (`:1034-1048`). |
| 19 | Copy and documentation never claim an in-app logger captured the crash. | ✓ VERIFIED | Recovery alert "It is not a crash report and does not capture the crash itself." (`LFHostApplication.m:5769-5772`); failure summary "This is in-app failure evidence; it is not a crash report." (`LFHostDiagnostics.m:1823-1824`); docs pin `not a crash report` (`docs/native-macos-host.md:467`); docs gate `product_documentation: result=pass`. |

**Score:** 19/19 truths verified (0 present-but-behavior-unverified)

### Required Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `src/macos-host/LFHostDiagnostics.h` | Failure initializer/finalize API | ✓ VERIFIED | Declarations at `:86`, `:106`. |
| `src/macos-host/LFHostDiagnostics.m` | Failure writer, manifest kind, last-N ring, redaction | ✓ VERIFIED | Substantive implementation used by the app and exercised by writer tests. Later phases added `report.json`/`report.txt` to finalized bundles; the failure contract and its verifier branch accept both shapes (`diagnostics_evidence.py:1452-1456`). |
| `src/macos-host/LFHost.h` / `LFHostSession.m` | Stage mapping, `isOpened`, `attemptedProfileIdentity`, early digest | ✓ VERIFIED | Mapper `:92-122`; accessors `:521`, `:541`, `:719`; digest retained post-read `:1828-1849`. |
| `src/macos-host/LFHostApplication.m` | Write-before-alert, witness ring, Show Diagnostics, recovery scan/offer/menu | ✓ VERIFIED | All wiring present and exercised by native journeys. |
| `tests/installed-macos-host/diagnostics_evidence.py` | Failure-shape branch + refusal cases | ✓ VERIFIED | Kind branch, exact key/file sets, independent privacy re-scan of failure files. |
| `tests/installed-macos-host/test_diagnostics_evidence.py` | Accept/reject fixtures | ✓ VERIFIED | Failure-specific accept/reject tests present (`:1057-1137`) and pass. |
| `tests/installed-macos-host/LFHostDiagnosticsTests.m` | Writer-level failure/ring/redaction tests | ✓ VERIFIED | 4 failure test functions executed in `host_diagnostics`. |
| `tests/installed-macos-host/run-native-diagnostics.sh` | Failure and recovery journeys | ✓ VERIFIED | 27 journeys including 3 failure + 3 recovery; suite passed. |
| `tests/installed-macos-host/CMakeLists.txt` | Measured timeout | ✓ VERIFIED | Comment records measured wall time and journey count for the current 27-journey suite; `TIMEOUT 900`. Expanded by later phases, not a regression. |
| `docs/native-macos-host.md` / `scripts/check-macos-player.sh` | Docs prose + pins | ✓ VERIFIED | Stage tokens, optional digest, last-32 rule, one offer per bundle, no-crash limit; 7 pins present; docs gate passes. |

### Key Link Verification

| From | To | Via | Status | Details |
|------|----|-----|--------|---------|
| `LFHostApplication.m` | `LFHostDiagnostics.m` | Failure initializer + finalize on open-completion failure | ✓ WIRED | `recordOpenFailure:` at `:6121`, called before alert at `:11170`. |
| `LFHostSession.m` | `LFHostApplication.m` | `attemptedProfileIdentity`, `contentDigest`, `contentByteLength`, `isOpened` | ✓ WIRED | Consumed in `recordOpenFailure` and the native driver. |
| `run-native-diagnostics.sh` | `diagnostics_evidence.py` | Verifier per injected stage with content sentinel | ✓ WIRED | `assert_failure_bundle` passes each fixture sentinel. |
| `LFHostApplication.m` | Diagnostics root / NSUserDefaults | Read-only scan and one-offer key | ✓ WIRED | Scan + `diagnosticsOfferDefaults`; evidence untouched. |

### Data-Flow Trace (Level 4)

| Artifact | Data Variable | Source | Produces Real Data | Status |
|----------|---------------|--------|--------------------|--------|
| `failure.json` | stage/error/content/events | Real `NSError` + session digest + witness ring from the open attempt | Yes (native journeys produced real bundles) | ✓ FLOWING |
| Recovery alert | incomplete bundle URLs | Real `INCOMPLETE` + `manifest.status=recording` scan of diagnostics root | Yes (seeded interrupt bundle detected) | ✓ FLOWING |

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|----------|---------|--------|--------|
| Writer + verifier + installed-player routes | `ctest --test-dir build/macos-player-nes --no-tests=error -R '^(host_diagnostics|diagnostics_evidence_contract|native_diagnostics)$' --output-on-failure` | 3/3 passed (native 35.54 s) | ✓ PASS |
| Docs contract pins | `./scripts/check-macos-player.sh --docs` | `product_documentation: result=pass` | ✓ PASS |

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|-------------|-------------|-------------|--------|----------|
| FAIL-01 | 16-01, 16-02 | Bounded support record on failed open naming stage and error, without a playback session | ✓ SATISFIED | Failure writer + stage mapping + 3 native failure journeys + session-independent assertions. |
| FAIL-02 | 16-03 | Detect incomplete session after abnormal exit, offer inspect/export, never claim crash capture | ✓ SATISFIED | Recovery scan/offer/menu + recovery/recovery-repeat/recovery-absent-root journeys + unchanged digests/mtimes + no-crash-copy. |

No orphaned requirements: REQUIREMENTS.md maps only FAIL-01 and FAIL-02 to Phase 16, and both appear in plan frontmatter. Both are marked complete in REQUIREMENTS.md.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|------|------|---------|----------|--------|
| — | — | None | — | No `TBD`/`FIXME`/`XXX` debt markers in modified files (`XXXXXX` matches are mktemp templates, not debt markers). No stub implementations; data paths are wired. |

### Human Verification Required

None. All acceptance behavior is covered by automated installed-player journeys and contract tests; no subjective or external-service-dependent item remains.

### Gaps Summary

No gaps and no regressions from later-phase changes. The failure-record contract (manifest kind, fixed-schema `failure.json`, last-32 ring, fail-closed redaction), the real open-failure integration (three stages, write-before-alert, no session/core survivors, Show Diagnostics), and abnormal-exit recovery (read-only scan, one-offer-per-bundle preferences, enabled menu item, unchanged evidence) all still hold on the current tree. The v1.5 capture contract still passes. Later phases (17–19) added `report.json`/`report.txt` to finalized bundles and expanded the native suite to 27 journeys; the diagnostics verifier accepts the extended failure shape and the capture regression remains green.

---

_Verified: 2026-12-10T23:39:32Z_
_Verifier: Claude (gsd-verifier)_

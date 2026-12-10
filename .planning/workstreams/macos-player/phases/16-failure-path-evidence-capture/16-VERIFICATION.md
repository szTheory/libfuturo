---
phase: 16-failure-path-evidence-capture
verified: 2026-12-10T05:38:00Z
status: passed
score: 19/19 must-haves verified
covered_files:
  - ".planning/workstreams/macos-player/phases/16-failure-path-evidence-capture/16-01-PLAN.md"
  - ".planning/workstreams/macos-player/phases/16-failure-path-evidence-capture/16-01-SUMMARY.md"
  - ".planning/workstreams/macos-player/phases/16-failure-path-evidence-capture/16-02-PLAN.md"
  - ".planning/workstreams/macos-player/phases/16-failure-path-evidence-capture/16-02-SUMMARY.md"
  - ".planning/workstreams/macos-player/phases/16-failure-path-evidence-capture/16-03-PLAN.md"
  - ".planning/workstreams/macos-player/phases/16-failure-path-evidence-capture/16-03-SUMMARY.md"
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
covered_digest: "v4:sha256:19be9cfc5d0704eff9134d53ebe0052cee3407887b526ea155727d7458b77d84"
behavior_unverified: 0
overrides_applied: 0
---

# Phase 16: Failure-Path Evidence Capture Verification Report

**Phase Goal:** A user can produce bounded, session-independent support evidence when content fails to open and recover incomplete capture evidence after an abnormal exit, with no playback session and no claim that an in-app logger captured the crash.
**Verified:** 2026-12-10T05:38:00Z
**Status:** passed
**Re-verification:** No — initial verification

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | Failure record is a bounded, session-independent bundle with manifest kind `failure`, fixed-schema `failure.json`, and `summary.txt`. | ✓ VERIFIED | `LFHostDiagnostics.m:732-806` (failure initializer, `_bundleKind=@"failure"`, no session identity), `:1287-1323` (failure document), `:1449-1496` (atomic failure.json/summary/manifest). `lf_test_failure_basic` + `test_failure_bundle_passes` pass. |
| 2 | Record always carries player/build identity, attempted profile, stable stage token, and raw error codes. | ✓ VERIFIED | `failureDocumentWithEvents` writes `app.version/build_revision`, `profile`, `stage`, `error.code`; stage tokens from `LFHostDiagnosticsFailureStage*`. Verified in `failure.json` assertions and 3 native journeys. |
| 3 | Content digest and bounded byte length appear only when the open reached a successful content read. | ✓ VERIFIED | Digest retained immediately after successful read (`LFHostSession.m:1836-1849`, `2020-2032`); writer emits `content` only when `_contentDigest != nil` (`LFHostDiagnostics.m:1310-1316`). Native journeys: content-read no content, profile-rejection/session-create yes. |
| 4 | Failure records retain the last N events before the failure, not the first N. | ✓ VERIFIED | `finalizeFailureWithEvents` keeps last 32 (`LFHostDiagnostics.m:1421-1431`); `lf_test_failure_ring` asserts 40 events → seq 9..40 written. |
| 5 | Path-like or filename-like core message is omitted, fail-closed. | ✓ VERIFIED | `lf_diag_message_is_path_free` (`LFHostDiagnostics.m:220-270`) rejects `/`, `\`, `~`, `://`, `%2f/%5c`, `..`, known extensions and `name.ext`; store is gated at `:1317-1320`. `lf_test_failure_message_redaction` asserts `/tmp/game.nes` and `game.nes` dropped, plain message kept. |
| 6 | Verifier accepts failure shape, rejects missing stage, missing error, and over-limit records. | ✓ VERIFIED | `diagnostics_evidence.py` kind branch and `_validate_failure_document`; tests `test_failure_missing_stage_rejected`, `test_failure_missing_error_code_rejected`, `test_failure_event_count_bound`, `test_failure_document_byte_bound`, `test_failure_bundle_total_byte_bound`, `test_failure_one_sided_content_rejected`, `test_unknown_manifest_kind_rejected` all pass. |
| 7 | Existing capture bundles still validate after manifest `kind` was added. | ✓ VERIFIED | `test_complete_with_frames_passes`, `test_interrupted_passes`, `test_stopped_at_limit_summary_passes` pass; `LFHostDiagnosticsTests.m` asserts `kind == capture` for complete/zero-frame/interrupted/write-failure. `diagnostics_evidence_contract` passed. |
| 8 | A failed open writes the bounded failure record before the alert appears. | ✓ VERIFIED | `LFHostApplication.m:9247` calls `recordOpenFailure:` before `showOpenError:` (`:9248`); recordOpenFailure finalizes synchronously before the alert. Native failure journeys pass. |
| 9 | Content-read, profile-rejection, and session-create each produce the named stage and raw error code. | ✓ VERIFIED | `LFHostFailureStageForOpenError` (`LFHostSession.m:92-122`); native journeys assert content-read/3/no-core, profile-rejection/5/no-core, session-create/5/core-status. |
| 10 | A failed open leaves no opened playback session and no surviving core in every stage, including session-create. | ✓ VERIFIED | Native driver asserts `!session.isOpened` for all three stages, no `instance-created` for content-read/profile-rejection, and created==1/destroyed==1 for session-create (`LFHostApplication.m:6904-6920`). |
| 11 | The open-failure alert offers `Show Diagnostics` that reveals the recorded bundle. | ✓ VERIFIED | Second button added when `_lastOpenFailureBundleURL != nil` (`LFHostApplication.m:9539-9543`); `NSAlertSecondButtonReturn` calls `revealDiagnosticsBundleURL:` (`:9730-9731`); driver asserts two-button alert and reveal recorder. |
| 12 | Advance, Scheduler, and PlaybackStopped failures do not produce a session-independent record. | ✓ VERIFIED | `LFHostFailureStageForOpenError` returns nil for those codes; `recordOpenFailure` returns without writing when stage is empty (`LFHostApplication.m:5904-5911`). Existing playback-failure journeys keep one `Dismiss Error` button. |
| 13 | Installed-player checks inject all three stages and the v1.5 capture journeys still pass. | ✓ VERIFIED | `native_diagnostics` passed (22.44 s) executing 15 journeys including the three failure modes and all nine capture journeys. |
| 14 | On first launch after abnormal exit, each incomplete bundle yields one alert labeling incomplete in-app evidence with Show in Finder. | ✓ VERIFIED | Scan `incompleteDiagnosticsBundlesAtRoot:` (`LFHostApplication.m:5424-5484`); alert title/body/buttons at `:5591-5597`; driver `LFHostTestDiagnosticsModeRecovery` asserts exact copy and `_openPanel == nil`; `recovery` journey passed. |
| 15 | `Inspect Incomplete Diagnostics` menu item is enabled while incomplete evidence exists. | ✓ VERIFIED | Menu item created at `LFHostApplication.m:3330-3335`; `validateMenuItem:` returns count>0 (`:4106-4107`); `refreshIncompleteDiagnosticsMenu` enables accordingly. `recovery-repeat` asserts title and validated-enabled. |
| 16 | One-offer state is tracked in app preferences, never by changing the evidence. | ✓ VERIFIED | `markIncompleteBundleOffered` writes `libfuturo.diagnostics.incomplete-offered.<bundle>` to NSUserDefaults (`:5504-5528`), called at alert presentation, never inside the bundle. |
| 17 | A second launch does not repeat the offer for the same bundle, while the menu remains enabled. | ✓ VERIFIED | `incompleteBundleWasOffered:` gates offers (`:5510-5516`, `:5553-5560`); `recovery-repeat` driver asserts no alert, menu enabled, bundles present, no reveal. Journey passed. |
| 18 | Recovery only reads the incomplete bundle; file bytes and mtimes are unchanged. | ✓ VERIFIED | Scan is read-only (`lstat`, `O_NOFOLLOW`, bounded read; root never created). Script snapshots SHA-256 + mtime of `manifest.json`, `INCOMPLETE`, `events.jsonl` before/after both launches and diffs them; `recovery-absent-root` asserts a nonexistent root stays absent. |
| 19 | Copy and documentation never claim an in-app logger captured the crash. | ✓ VERIFIED | Recovery alert: "It is not a crash report and does not capture the crash itself." (`:5593-5595`); failure summary "This is in-app failure evidence; it is not a crash report." (`LFHostDiagnostics.m:1369-1370`); docs pin `not a crash report` (`docs/native-macos-host.md:407`), docs gate passed. |

**Score:** 19/19 truths verified (0 present-but-behavior-unverified)

### Required Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `src/macos-host/LFHostDiagnostics.h` | Failure initializer/finalize API | ✓ VERIFIED | Declarations at lines 76, 96; stage token exports. |
| `src/macos-host/LFHostDiagnostics.m` | Failure writer, manifest kind, last-N ring, redaction | ✓ VERIFIED | Substantive implementation; used by app and exercised by writer tests. |
| `src/macos-host/LFHost.h` / `LFHostSession.m` | Stage mapping, `isOpened`, `attemptedProfileIdentity`, early digest | ✓ VERIFIED | Mapper + accessors present; digest retained post-read. |
| `src/macos-host/LFHostApplication.m` | Write-before-alert, witness ring, Show Diagnostics, recovery scan/offer/menu | ✓ VERIFIED | All wiring present and exercised by native journeys. |
| `tests/installed-macos-host/diagnostics_evidence.py` | Failure-shape branch + refusal cases | ✓ VERIFIED | Kind branch, exact key/file sets, privacy re-scan of failure files. |
| `tests/installed-macos-host/test_diagnostics_evidence.py` | Accept/reject fixtures | ✓ VERIFIED | 8 failure-specific tests plus kind tests pass. |
| `tests/installed-macos-host/LFHostDiagnosticsTests.m` | Writer-level failure/ring/redaction tests | ✓ VERIFIED | 4 failure test functions executed in `host_diagnostics`. |
| `tests/installed-macos-host/run-native-diagnostics.sh` | 15 journeys incl. 3 failure + 3 recovery | ✓ VERIFIED | All modes and assertions present; suite passed. |
| `tests/installed-macos-host/CMakeLists.txt` | Measured timeout for fifteen journeys | ✓ VERIFIED | Comment records measured wall time for fifteen journeys; `TIMEOUT 600`. |
| `docs/native-macos-host.md` / `scripts/check-macos-player.sh` | Docs prose + 7 pins | ✓ VERIFIED | Pins present; docs gate `result=pass`. |

### Key Link Verification

| From | To | Via | Status | Details |
|------|----|-----|--------|---------|
| `LFHostApplication.m` | `LFHostDiagnostics.m` | Failure initializer + finalize on open-completion failure | ✓ WIRED | `recordOpenFailure` at `:5900-5998`, called before alert at `:9247`. |
| `LFHostSession.m` | `LFHostApplication.m` | `attemptedProfileIdentity`, `contentDigest`, `contentByteLength`, `isOpened` | ✓ WIRED | Consumed in `recordOpenFailure` and native driver. |
| `run-native-diagnostics.sh` | `diagnostics_evidence.py` | Verifier per injected stage with content sentinel | ✓ WIRED | `assert_failure_bundle` calls `verify_bundle` with each fixture sentinel. |
| `LFHostApplication.m` | Diagnostics root / NSUserDefaults | Read-only scan and one-offer key | ✓ WIRED | Scan + `diagnosticsOfferDefaults`; evidence untouched. |

### Data-Flow Trace (Level 4)

| Artifact | Data Variable | Source | Produces Real Data | Status |
|----------|---------------|--------|--------------------|--------|
| `failure.json` | stage/error/content/events | Real `NSError` + session digest + witness ring from the open attempt | Yes (native journeys produced real bundles) | ✓ FLOWING |
| Recovery alert | incomplete bundle URLs | Real `INCOMPLETE` + `manifest.status=recording` scan of diagnostics root | Yes (seeded interrupt bundle detected) | ✓ FLOWING |

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|----------|---------|--------|--------|
| Writer + verifier + installed-player routes | `ctest --test-dir build/macos-player-nes -R '^(native_diagnostics\|host_diagnostics\|diagnostics_evidence_contract)$'` | 3/3 passed (native 22.44 s) | ✓ PASS |
| Docs contract pins | `./scripts/check-macos-player.sh --docs` | `product_documentation: result=pass` | ✓ PASS |

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|-------------|-------------|-------------|--------|----------|
| FAIL-01 | 16-01, 16-02 | Bounded support record on failed open naming stage and error, without a playback session | ✓ SATISFIED | Failure writer + stage mapping + 3 native failure journeys + session-independent assertions. |
| FAIL-02 | 16-03 | Detect incomplete session after abnormal exit, offer inspect/export, never claim crash capture | ✓ SATISFIED | Recovery scan/offer/menu + recovery/recovery-repeat/recovery-absent-root journeys + unchanged digests/mtimes + no-crash-copy. |

No orphaned requirements: REQUIREMENTS.md maps only FAIL-01 and FAIL-02 to Phase 16, and both appear in plan frontmatter.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|------|------|---------|----------|--------|
| — | — | None | — | No `TBD`/`FIXME`/`XXX` debt markers in modified files (`XXXXXX` matches are mktemp templates, not debt markers). No stub implementations; data paths are wired. |

### Human Verification Required

None. All acceptance behavior is covered by automated installed-player journeys and contract tests; no subjective or external-service-dependent item remains.

### Gaps Summary

No gaps. The failure-record contract (manifest kind, fixed-schema `failure.json`, last-32 ring, fail-closed redaction), the real open-failure integration (three stages, write-before-alert, no session/core survivors, Show Diagnostics), and abnormal-exit recovery (read-only scan, one-offer-per-bundle preferences, enabled menu item, unchanged evidence) are all implemented and proven at the installed-player boundary. The v1.5 capture contract still passes unchanged. All checks were run on the current tree during this verification.

---

_Verified: 2026-12-10T05:38:00Z_
_Verifier: Claude (gsd-verifier)_

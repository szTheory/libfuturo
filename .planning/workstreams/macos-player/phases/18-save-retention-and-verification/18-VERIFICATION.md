---
phase: 18-save-retention-and-verification
verified: 2026-12-10T21:38:25Z
status: passed
score: 29/29 must-haves verified
covered_files: [".planning/workstreams/macos-player/phases/18-save-retention-and-verification/18-01-PLAN.md", ".planning/workstreams/macos-player/phases/18-save-retention-and-verification/18-01-SUMMARY.md", ".planning/workstreams/macos-player/phases/18-save-retention-and-verification/18-02-PLAN.md", ".planning/workstreams/macos-player/phases/18-save-retention-and-verification/18-02-SUMMARY.md", ".planning/workstreams/macos-player/phases/18-save-retention-and-verification/18-03-PLAN.md", ".planning/workstreams/macos-player/phases/18-save-retention-and-verification/18-03-SUMMARY.md", "docs/native-macos-host.md", "scripts/check-macos-player.sh", "src/macos-host/CMakeLists.txt", "src/macos-host/LFHostApplication.m", "src/macos-host/LFHostDiagnosticsStore.h", "src/macos-host/LFHostDiagnosticsStore.m", "src/macos-host/LFSupportReportExport.h", "src/macos-host/LFSupportReportExport.m", "tests/installed-macos-host/CMakeLists.txt", "tests/installed-macos-host/LFHostDiagnosticsTests.m", "tests/installed-macos-host/diagnostics_evidence.py", "tests/installed-macos-host/run-native-diagnostics.sh", "tests/installed-macos-host/test_diagnostics_evidence.py"]
covered_digest: "v4:sha256:330780399f059b5ff0f3688c4fdbc84dcab878becff465e7ee5c3abc8c16941b"
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: none
  previous_score: 0/0
  gaps_closed: []
  gaps_remaining: []
  regressions: []
---

# Phase 18: Save, Retention, and Verification Report

**Phase Goal:** A user can save the redacted support report pair locally and manage retained diagnostics, and the canonical installed-player route proves the complete support-report behavior.
**Verified:** 2026-12-10T21:38:25Z
**Status:** passed
**Re-verification:** No — initial verification

## Goal Achievement

### Observable Truths

| #   | Truth   | Status     | Evidence       |
| --- | ------- | ---------- | -------------- |
| 1   | Save writes exactly report.txt and report.json; a new folder is created, an existing folder replaced atomically, an unrelated file untouched | ✓ VERIFIED | `save-report-new`/`save-report-existing` journeys assert exactly 2/3 entries, `cmp` byte equality, `keep.txt` unchanged; `lf_test_export_new_folder`/`lf_test_export_existing_folder`; `renamex_np(..., RENAME_EXCL)` and staged/backup path in `LFSupportReportExport.m` |
| 2   | Cancelling the save panel writes nothing, creates no destination, posts no announcement | ✓ VERIFIED | `completeSavePanel:` early-returns on non-OK before any I/O; `save-cancel` journey asserts destination absent; driver asserts announcement count unchanged |
| 3   | A forced save failure leaves the prior pair or none; no partial, staged, or backup file | ✓ VERIFIED | `save-failure` journey asserts 3 entries, byte-identical prior pair, no hidden entries; `lf_test_export_forced_failure` cleanup |
| 4   | Save enabled only when both files pass the bounded private read; disabled invocation announces `No support report is available to save.` and writes nothing | ✓ VERIFIED | `validateMenuItem:` save branch → `supportReportPairIsReadable`; driver phase 0 asserts disabled, exact copy, medium priority, no panel/alert/file; `lf_test_export_pair_readability` covers missing/group-readable files |
| 5   | Save remains available for an earlier completed report while a new capture records | ✓ VERIFIED | `save-report-new` driver phase 1 starts a capture, asserts `supportReportPairIsReadable` and `validateMenuItem:` YES, then stops |
| 6   | Saved pair byte-identical to source; source bundle report bytes/mtimes unchanged | ✓ VERIFIED | Journeys `cmp` both files and `diff` digest/mtime snapshots before/after |
| 7   | Success announcement names both files and folder display name; failure names recovery; no NSAlert; every outcome medium priority | ✓ VERIFIED | Exact strings asserted in drivers/journeys; `postAccessibilityAnnouncement:...NSAccessibilityPriorityMedium`; drivers assert `_errorAlert == nil` on success, failure, cancel |
| 8   | Only the destination folder's last path component is announced | ✓ VERIFIED | `saveFolderDisplayName:` uses `lastPathComponent`/`displayNameAtPath:` and strips control characters; journeys match folder-name-only string |
| 9   | Standard save panel is the only in-flight state; a second invocation while open is ignored | ✓ VERIFIED | `_savePanel != nil` guard; driver issues a second invocation and asserts `savePanelPresentationCountForTest == 1` and one success announcement |
| 10  | Capture start prunes so at most 10 bundles remain after the new bundle | ✓ VERIFIED | `retention-prune` journey asserts exactly 10 bundles; prune called with `leavingAtMost:10U` after writer creation |
| 11  | Oldest finalized bundles pruned first; incomplete only after eligible finalized exhausted | ✓ VERIFIED | Two-loop prune in `LFHostDiagnosticsStore.m`; `lf_test_store_finalized_before_incomplete`, `lf_test_store_incomplete_after_finalized` |
| 12  | Currently revealed/inspected bundle and the being-created bundle are never pruned | ✓ VERIFIED | `_inspectedDiagnosticsBundleURL` set in reveal and inspect action, passed in `protecting`; new `writer.bundleURL` added; `retention-prune` keeps protected `...-01`; `lf_test_store_protection` covers finalized + incomplete |
| 13  | Failure-record creation applies the same prune; absolute 10 cap holds for both paths | ✓ VERIFIED | Prune hook in `recordOpenFailure` after finalize; `retention-prune-failure` journey asserts 10 bundles and a valid failure bundle |
| 14  | Pruning is silent: no announcement, no footer change beyond disabled-state refresh | ✓ VERIFIED | No announcement call in prune; driver asserts `_testPruneAnnouncementDelta == 0` and `!_testPruneFooterChanged` in both journeys |
| 15  | Pruning removes whole bundle directories only; failed prune restores name or leaves only a hidden quarantine | ✓ VERIFIED | `lf_store_remove_bundle` renames to hidden quarantine, `FTS_PHYSICAL` walk, restores on no-op failure; `lf_test_store_deletion_failure`, `lf_test_store_partial_delete_quarantine` |
| 16  | Non-bundle files and the diagnostics root are never deleted by pruning | ✓ VERIFIED | `bundleURLsUnderRootURL:` requires private real dir + manifest; `lf_test_store_non_bundle_preservation`; journey keeps `not-a-bundle` |
| 17  | Absent/empty root: prune is a no-op and creates nothing | ✓ VERIFIED | `pruneRootURL:` returns 0 for nil root and when count ≤ max; `lf_test_store_absent_and_empty` |
| 18  | Delete All is two-step: first invocation arms/retitles/announces without deleting; second deletes and posts result | ✓ VERIFIED | `deleteAllLocalDiagnostics:` arm/confirm branches; `delete-all` journey asserts armed title, unchanged count before confirm, then deletion; arm announcement exact |
| 19  | Confirm deletes every bundle, removes root only when empty, reports count/bytes/incomplete | ✓ VERIFIED | `deleteAllBundlesUnderRootURL:` returns `removed`/`failed`/`bytes`/`incomplete_removed`; journey asserts `Deleted 3 diagnostics bundles (B bytes), including 1 incomplete.` and root absent |
| 20  | Singular/plural bundle wording; root-emptied race uses `No local diagnostics were found to delete.` | ✓ VERIFIED | `deleteResultAnnouncementForResult:` noun selection; race branch in action; `delete-all-partial` journey asserts exact race copy |
| 21  | Per-bundle deletion failure does not abort the rest; reports removed and failed; bytes summed only for fully removed bundles | ✓ VERIFIED | Store continues after failure; `delete-all-partial` journey asserts exact partial copy with bytes excluding failed bundle; `lf_test_store_delete_all` partial case |
| 22  | Armed state survives menu reopen and disarms on Start/Stop, Inspect, Copy, Save invocation, or capture start; save-panel cancel/completion has no extra effect | ✓ VERIFIED | `disarmDeleteAll` at top of `toggleDiagnostics:`, `inspectIncompleteDiagnostics:`, `copySupportReport:`, `saveSupportReport:`, `startDiagnosticsCapture:`; title re-derived in `validateMenuItem:`; `delete-all-partial` exercises Copy/Save/Inspect |
| 23  | Empty root, active capture, root-emptied race each produce exact copy and perform no deletion | ✓ VERIFIED | Three branches with exact strings; `delete-all-partial` journey greps all three |
| 24  | All delete announcements medium priority, no content filename or path | ✓ VERIFIED | Every delete announcement uses `NSAccessibilityPriorityMedium` and carries only counts/bytes |
| 25  | After deletion cached support-report, failure, last-bundle, incomplete, offer-queue, inspected references reflect the deletion | ✓ VERIFIED | Action re-derives incomplete/offer state and clears each cached URL when its path no longer exists; full-delete journey leaves root absent and recreated capture works |
| 26  | Next Start recreates the root normally; delete-all does not disable recording | ✓ VERIFIED | `delete-all` journey starts a new capture after confirm and verifies the recreated bundle |
| 27  | Canonical installed-player route proves generation, failure capture, clipboard, save, pruning, delete-all via injectable seams | ✓ VERIFIED | `ctest -R '^native_diagnostics$'` passed; script asserts `JOURNEYS_RUN == 27` before printing `result=pass` |
| 28  | Contract verifier accepts capturable and failure saved pairs and rejects malformed, over-limit, foreign, privacy-leaking variants | ✓ VERIFIED | `verify-saved-pair` accepts zero-event, full-inclusion, unrelated-file, and `kind=failure`; 132 unit tests pass incl. hidden/staging, extra artifact, over-limit, foreign kind, missing keys, privacy, truncated-tail timing tampers |
| 29  | User documentation and docs-contract pins state local-only, bounded 10-bundle, save-pair, and two-step delete contract | ✓ VERIFIED | `docs/native-macos-host.md` Local diagnostics paragraphs; section-scoped pins incl. `Pruning runs after the new bundle`, `At most 10`, `second confirmation step`; `./scripts/check-macos-player.sh --docs` passed |

**Score:** 29/29 truths verified (0 present, behavior-unverified)

### Required Artifacts

| Artifact | Expected    | Status | Details |
| -------- | ----------- | ------ | ------- |
| `src/macos-host/LFSupportReportExport.h/.m` | Foundation-only bounded read + atomic pair publication | ✓ VERIFIED | 59/384 lines; `O_NOFOLLOW` private read, `renamex_np(RENAME_EXCL)`, staged/backup/rollback, test failure seam |
| `src/macos-host/LFHostDiagnosticsStore.h/.m` | Enumeration, finalization, prune, delete-all | ✓ VERIFIED | 101/547 lines; `FTS_PHYSICAL`, quarantine removal, byte measurement, partial-failure set, quarantine sweep |
| `src/macos-host/LFHostApplication.m` | Save/retention/delete menu actions, seams, drivers | ✓ VERIFIED | Menu items at 3472-3487, validate at 4264-4273, save at 6418-6590, delete at 6593-6735, prune hooks at 5856/6212, drivers registered |
| `tests/installed-macos-host/diagnostics_evidence.py` | `verify-save` subcommand + standalone validator | ✓ VERIFIED | `verify_saved_pair`, `_validate_standalone_report`, failure-kind validation, CLI wiring |
| `tests/installed-macos-host/test_diagnostics_evidence.py` | Accept/reject matrix | ✓ VERIFIED | 132 tests pass, `SavedPairContractTests` with accept + reject cases |
| `tests/installed-macos-host/LFHostDiagnosticsTests.m` | Export + store unit matrix | ✓ VERIFIED | Export new/existing/symlink/file/forced-failure/readability; store ordering/protection/quarantine/absent/malformed/non-bundle/delete-all |
| `tests/installed-macos-host/run-native-diagnostics.sh` | 9 new journeys + count assertion | ✓ VERIFIED | All nine present and dispatched; `JOURNEYS_RUN -eq 27` guard before pass line |
| `docs/native-macos-host.md` | Save/retention/delete facts | ✓ VERIFIED | Local diagnostics section 401-427 |
| `scripts/check-macos-player.sh` | Section-scoped docs pins | ✓ VERIFIED | 23 pins scoped via `require_local_diagnostics_text` |

### Key Link Verification

| From | To  | Via | Status | Details |
| ---- | --- | --- | ------ | ------- |
| `LFHostApplication.m` | `LFSupportReportExport.m` | `validateMenuItem:` → `supportReportPairIsReadable` | ✓ WIRED | Line 4264-4265, 6418-6424 |
| `LFHostApplication.m` | `LFSupportReportExport.m` | `saveSupportReport:` → `publishReportPairFromBundleURL:toFolderURL:error:` | ✓ WIRED | `completeSavePanel:` 6570-6573 |
| `LFHostApplication.m` | `LFHostDiagnosticsStore.m` | capture-start / failure-record → `pruneRootURL:leavingAtMost:protecting:` | ✓ WIRED | Lines 5871, 6227 |
| `LFHostApplication.m` | `LFHostDiagnosticsStore.m` | `deleteAllLocalDiagnostics:` → `deleteAllBundlesUnderRootURL:` | ✓ WIRED | Line 6691 |
| `LFHostApplication.m` | `LFHostApplication.m` | reveal/inspect → `_inspectedDiagnosticsBundleURL` for protection | ✓ WIRED | Lines 5808, 5918; passed at 5861/6217 |
| `run-native-diagnostics.sh` | `diagnostics_evidence.py` | save journeys run `verify-save` on exported folder | ✓ WIRED | `verify_saved_pair()` in save-new/existing/failure-record journeys |
| `docs/native-macos-host.md` | `scripts/check-macos-player.sh` | section-scoped pins require save/retention/delete facts | ✓ WIRED | `local_diagnostics_pins` 204-228; docs check passes |

### Data-Flow Trace (Level 4)

| Artifact | Data Variable | Source | Produces Real Data | Status |
| -------- | ------------- | ------ | ------------------ | ------ |
| `LFSupportReportExport` | report bytes | `lf_export_read_private` of bundle report.txt/report.json | Yes — real bounded read, copied verbatim | ✓ FLOWING |
| `LFHostDiagnosticsStore` prune | bundle list | `bundleURLsUnderRootURL:` real `opendir`/`lstat`/manifest read | Yes | ✓ FLOWING |
| `deleteAllBundlesUnderRootURL:` | removed/failed/bytes | `lf_store_measure_tree` over real regular files; live removal results | Yes | ✓ FLOWING |
| Save announcement | folder display name | `folderURL.lastPathComponent` from panel result | Yes | ✓ FLOWING |

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
| -------- | ------- | ------ | ------ |
| Verifier accept/reject matrix | `python3 -B tests/installed-macos-host/test_diagnostics_evidence.py` | Ran 132 tests, OK | ✓ PASS |
| Docs contract pins | `./scripts/check-macos-player.sh --docs` | `product_documentation: result=pass` | ✓ PASS |
| Store/export unit matrix | `ctest -R '^(host_diagnostics|diagnostics_evidence_contract)$'` | 2/2 passed (0.34 s) | ✓ PASS |
| Full installed-player route (27 journeys) | `ctest -R '^native_diagnostics$'` | 1/1 passed (33.14 s), script asserts 27 journeys | ✓ PASS |

### Probe Execution

Not applicable — this phase declares no `scripts/*/tests/probe-*.sh` probes; verification runs through the registered CTest journeys and the Python contract verifier.

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
| ----------- | ---------- | ----------- | ------ | -------- |
| SHR-02 | 18-01 | Save report pair through a save panel with exact confirmation; cancellation leaves no partial artifacts | ✓ SATISFIED | Export helper + save journeys + `verify-save` |
| RET-01 | 18-02 | Capture start prunes to at most 10, never deleting the new or inspected bundle | ✓ SATISFIED | Store prune + retention journeys + unit matrix |
| RET-02 | 18-03 | Delete all local diagnostics with confirmation, reporting what was removed | ✓ SATISFIED | Two-step action + delete-all journeys + unit matrix |
| VER-01 | 18-01, 18-02, 18-03 | Canonical installed-player route proves generation, failure capture, clipboard, save, pruning, delete-all; verifier accepts new shapes and rejects malformed/over-limit/foreign/privacy-leaking variants | ✓ SATISFIED | 27-journey `native_diagnostics` pass; 132 verifier tests |

No orphaned Phase 18 requirement IDs: all four IDs from `REQUIREMENTS.md` traceability are claimed by at least one plan. VER-02 remains assigned to Phase 19 and is out of scope here.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
| ---- | ---- | ------- | -------- | ------ |
| — | — | No `TBD`/`FIXME`/`XXX` debt markers in phase-modified files | — | `XXX` matches are `mktemp` templates only |
| — | — | No placeholder/stub returns or hardcoded empty data paths in new helpers | — | New helpers perform real filesystem reads/removals |

The 10 open Info findings in `18-REVIEW-DISPOSITION.md` (IN-01..IN-10) are latent and non-blocking; none contradicts a must-have truth. The three warning residuals (WR-01..WR-03) are fixed and their fixes were confirmed in the current code (bounded truncated-tail timing checks, corrected prune-after-creation docs + pin, quarantine sweep in delete-all/prune).

### Human Verification Required

None. Every acceptance behavior is covered by agent-run installed-player journeys, unit tests, the contract verifier, or the docs-contract check. Visual/UX quality was assessed by the recorded UI review (22/24, no blockers); remaining polish was applied in-phase.

### Gaps Summary

No gaps. The save surface, 10-bundle retention with inspected-bundle protection, two-step delete-all with partial-failure reporting, the standalone saved-pair verifier, and the canonical 27-journey installed-player route are present, wired, exercised by passing tests, and documented with contract pins.

---

_Verified: 2026-12-10T21:38:25Z_
_Verifier: Claude (gsd-verifier)_

---
phase: 18-save-retention-and-verification
verified: 2026-12-10T23:45:58Z
status: passed
score: 29/29 must-haves verified
covered_files: [".planning/workstreams/macos-player/phases/18-save-retention-and-verification/18-01-PLAN.md", ".planning/workstreams/macos-player/phases/18-save-retention-and-verification/18-01-SUMMARY.md", ".planning/workstreams/macos-player/phases/18-save-retention-and-verification/18-02-PLAN.md", ".planning/workstreams/macos-player/phases/18-save-retention-and-verification/18-02-SUMMARY.md", ".planning/workstreams/macos-player/phases/18-save-retention-and-verification/18-03-PLAN.md", ".planning/workstreams/macos-player/phases/18-save-retention-and-verification/18-03-SUMMARY.md", "docs/native-macos-host.md", "scripts/check-macos-player.sh", "src/macos-host/CMakeLists.txt", "src/macos-host/LFHostApplication.m", "src/macos-host/LFHostDiagnostics.m", "src/macos-host/LFHostDiagnosticsStore.h", "src/macos-host/LFHostDiagnosticsStore.m", "src/macos-host/LFSupportReportExport.h", "src/macos-host/LFSupportReportExport.m", "tests/installed-macos-host/CMakeLists.txt", "tests/installed-macos-host/LFHostDiagnosticsTests.m", "tests/installed-macos-host/diagnostics_evidence.py", "tests/installed-macos-host/run-native-diagnostics.sh", "tests/installed-macos-host/test_diagnostics_evidence.py"]
covered_digest: "v4:sha256:cdc31ec1c0f84f1019156cbd04565e658572cd07647f28d39970bb87f3d95d4b"
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: passed
  previous_score: 29/29
  gaps_closed: []
  gaps_remaining: []
  regressions: []
---

# Phase 18: Save, Retention, and Verification Report

**Phase Goal:** A user can save the redacted support report pair locally and manage retained diagnostics, and the canonical installed-player route proves the complete support-report behavior.
**Verified:** 2026-12-10T23:45:58Z
**Status:** passed
**Re-verification:** Yes — stale-verification refresh after Phase 19 changed shared files (source tree re-checked, fingerprint recomputed). No plans re-run.

## Goal Achievement

### Observable Truths

| #   | Truth   | Status     | Evidence       |
| --- | ------- | ---------- | -------------- |
| 1   | Save writes exactly report.txt and report.json; a new folder is created, an existing folder replaced atomically, an unrelated file untouched | ✓ VERIFIED | `save-report-new`/`save-report-existing` journeys assert exact entry sets, `cmp` byte equality, `keep.txt` unchanged; `lf_test_export_new_folder`/`lf_test_export_existing_folder`; `renamex_np(..., RENAME_EXCL)` and staged/backup path in `LFSupportReportExport.m` |
| 2   | Cancelling the save panel writes nothing, creates no destination, posts no announcement | ✓ VERIFIED | `save-cancel` journey asserts destination absent; `completeSavePanel:` early-returns before I/O; `ctest native_diagnostics` passed |
| 3   | A forced save failure leaves the prior pair or none; no partial, staged, or backup file | ✓ VERIFIED | `save-failure` journey asserts exact entries, byte-identical prior pair, no hidden entries; `lf_test_export_forced_failure` cleanup |
| 4   | Save enabled only when both files pass the bounded private read; disabled invocation announces `No support report is available to save.` and writes nothing | ✓ VERIFIED | `validateMenuItem:` save branch → `supportReportPairIsReadable`; announcement at `LFHostApplication.m:6436`; `lf_test_export_pair_readability` |
| 5   | Save remains available for an earlier completed report while a new capture records | ✓ VERIFIED | `save-report-new` driver phase starts a capture, asserts readability and `validateMenuItem:` YES, then stops |
| 6   | Saved pair byte-identical to source; source bundle report bytes/mtimes unchanged | ✓ VERIFIED | Journeys `cmp` both files and `diff` digest/mtime snapshots before/after |
| 7   | Success announcement names both files and folder display name; failure names recovery; no NSAlert; every outcome medium priority | ✓ VERIFIED | Exact strings at `LFHostApplication.m:6575` and `:6588`; drivers assert medium priority and `_errorAlert == nil` |
| 8   | Only the destination folder's last path component is announced | ✓ VERIFIED | `saveFolderDisplayName:` uses `lastPathComponent`/`displayNameAtPath:` and strips control characters |
| 9   | Standard save panel is the only in-flight state; a second invocation while open is ignored | ✓ VERIFIED | `_savePanel != nil` guard at `LFHostApplication.m:6442`; driver asserts `savePanelPresentationCountForTest == 1` |
| 10  | Capture start prunes so at most 10 bundles remain after the new bundle | ✓ VERIFIED | `pruneRootURL:leavingAtMost:10U` at `LFHostApplication.m:5871` after writer creation, new bundle protected; `retention-prune` journey asserts exactly 10 |
| 11  | Oldest finalized bundles pruned first; incomplete only after eligible finalized exhausted | ✓ VERIFIED | Two-loop prune in `LFHostDiagnosticsStore.m`; `lf_test_store_finalized_before_incomplete`, `lf_test_store_incomplete_after_finalized` |
| 12  | Currently revealed/inspected bundle and the being-created bundle are never pruned | ✓ VERIFIED | `_inspectedDiagnosticsBundleURL` added to `protecting` at `:5861`/`:6217`; `writer.bundleURL` protected at `:5864`/`:6220`; `lf_test_store_protection` |
| 13  | Failure-record creation applies the same prune; absolute 10 cap holds for both paths | ✓ VERIFIED | Prune hook after finalize at `LFHostApplication.m:6227`; `retention-prune-failure` journey asserts 10 bundles and a valid failure bundle |
| 14  | Pruning is silent: no announcement, no footer change beyond disabled-state refresh | ✓ VERIFIED | Driver asserts `_testPruneAnnouncementDelta == 0` and `!_testPruneFooterChanged` in both retention journeys |
| 15  | Pruning removes whole bundle directories only; failed prune restores name or leaves only a hidden quarantine | ✓ VERIFIED | `lf_store_remove_bundle` renames to hidden quarantine, `FTS_PHYSICAL` walk, restores on no-op failure; `lf_test_store_deletion_failure`, `lf_test_store_partial_delete_quarantine` |
| 16  | Non-bundle files and the diagnostics root are never deleted by pruning | ✓ VERIFIED | `bundleURLsUnderRootURL:` requires private real dir + manifest; `lf_test_store_non_bundle_preservation`; journey keeps `not-a-bundle` |
| 17  | Absent/empty root: prune is a no-op and creates nothing | ✓ VERIFIED | `pruneRootURL:` returns 0 for nil root and when count ≤ max; `lf_test_store_absent_and_empty` |
| 18  | Delete All is two-step: first invocation arms/retitles/announces without deleting; second deletes and posts result | ✓ VERIFIED | `deleteAllLocalDiagnostics:` arm/confirm branches at `:6659`/`:6676`; `delete-all` journey asserts armed title, unchanged count before confirm, then deletion |
| 19  | Confirm deletes every bundle, removes root only when empty, reports count/bytes/incomplete | ✓ VERIFIED | `deleteAllBundlesUnderRootURL:` returns `removed`/`failed`/`bytes`/`incomplete_removed`; `rmdir` only when empty at `LFHostDiagnosticsStore.m:535`; `delete-all` journey asserts exact copy and root absent |
| 20  | Singular/plural bundle wording; root-emptied race uses `No local diagnostics were found to delete.` | ✓ VERIFIED | `deleteResultAnnouncementForResult:` noun selection; race branch at `LFHostApplication.m:6686`; `delete-all-partial` journey asserts exact race copy |
| 21  | Per-bundle deletion failure does not abort the rest; reports removed and failed; bytes summed only for fully removed bundles | ✓ VERIFIED | Store continues after failure; `delete-all-partial` journey asserts exact partial copy with bytes excluding failed bundle |
| 22  | Armed state survives menu reopen and disarms on Start/Stop, Inspect, Copy, Save invocation, or capture start; save-panel cancel/completion has no extra effect | ✓ VERIFIED | `disarmDeleteAll` at `:5023`, `:5802`, `:5813`, `:6398`, `:6428`; title re-derived in `validateMenuItem:`; `delete-all-partial` exercises Copy/Save/Inspect |
| 23  | Empty root, active capture, root-emptied race each produce exact copy and perform no deletion | ✓ VERIFIED | Three branches with exact strings at `:6649`, `:6662`, `:6686`; `delete-all-partial` journey greps all three |
| 24  | All delete announcements medium priority, no content filename or path | ✓ VERIFIED | Every delete announcement uses `NSAccessibilityPriorityMedium` and carries only counts/bytes |
| 25  | After deletion cached support-report, failure, last-bundle, incomplete, offer-queue, inspected references reflect the deletion | ✓ VERIFIED | Action clears each cached URL when its path no longer exists (`:6726`); full-delete journey leaves root absent and a recreated capture works |
| 26  | Next Start recreates the root normally; delete-all does not disable recording | ✓ VERIFIED | `delete-all` journey starts a new capture after confirm and verifies the recreated bundle |
| 27  | Canonical installed-player route proves generation, failure capture, clipboard, save, pruning, delete-all via injectable seams | ✓ VERIFIED | `ctest -R '^native_diagnostics$'` passed (35.17 s); script asserts `JOURNEYS_RUN -eq 27` before `result=pass` |
| 28  | Contract verifier accepts capturable and failure saved pairs and rejects malformed, over-limit, foreign, privacy-leaking variants | ✓ VERIFIED | `verify-saved-pair` accept cases and `SavedPairContractTests` (failure accept/malformed/missing rejects); 132 tests pass |
| 29  | User documentation and docs-contract pins state local-only, bounded 10-bundle, save-pair, and two-step delete contract | ✓ VERIFIED | `docs/native-macos-host.md` Local diagnostics section; section-scoped pins in `scripts/check-macos-player.sh:204-255`; `./scripts/check-macos-player.sh --docs` passed |

**Score:** 29/29 truths verified (0 present, behavior-unverified)

### Shared-file change review (commit 41b258e)

`removePublishedFailureFilesIfPresent` now calls `rmdir(_bundlePath)` after unlinking the five evidence files (`src/macos-host/LFHostDiagnostics.m:1737-1741`). `rmdir` succeeds only when the directory is empty, so any surviving evidence keeps the bundle directory in place. The writer tests were relaxed to accept `st_mode == -1` (directory absent) in addition to `0700` (`tests/installed-macos-host/LFHostDiagnosticsTests.m:942-944`, `:969-971`), while still asserting every partial-evidence file is absent.

**Verdict: strengthens, does not regress.** Previously a failed failure-record finalize could leave an empty bundle directory with no manifest; retention and delete-all enumeration require a manifest, so that directory was invisible to them and blocked delete-all root removal. Removing it only when empty closes that leak. The atomic writer unlinks its hidden temp on failure (`lf_diag_write_atomic`), so no staged file keeps it alive. No partial evidence becomes visible; the no-partial-evidence contract is intact.

### Required Artifacts

| Artifact | Expected    | Status | Details |
| -------- | ----------- | ------ | ------- |
| `src/macos-host/LFSupportReportExport.h/.m` | Foundation-only bounded read + atomic pair publication | ✓ VERIFIED | 384 lines; `O_NOFOLLOW` private read, `renamex_np(RENAME_EXCL)`, staged/backup/rollback, test failure seam |
| `src/macos-host/LFHostDiagnosticsStore.h/.m` | Enumeration, finalization, prune, delete-all | ✓ VERIFIED | 547 lines; `FTS_PHYSICAL`, quarantine removal, byte measurement, partial-failure set, quarantine sweep |
| `src/macos-host/LFHostApplication.m` | Save/retention/delete menu actions, seams, drivers | ✓ VERIFIED | Menu items, validate at `:4265-4277`, save at `:6426-6591`, delete at `:6645-6735`, prune hooks at `:5871`/`:6227` |
| `tests/installed-macos-host/diagnostics_evidence.py` | `verify-save` subcommand + standalone validator | ✓ VERIFIED | `verify_saved_pair`, `_validate_standalone_report`, failure-kind validation |
| `tests/installed-macos-host/test_diagnostics_evidence.py` | Accept/reject matrix | ✓ VERIFIED | 132 tests pass; `SavedPairContractTests` with failure accept + reject cases |
| `tests/installed-macos-host/LFHostDiagnosticsTests.m` | Export + store unit matrix | ✓ VERIFIED | Export new/existing/symlink/file/forced-failure/readability; store ordering/protection/quarantine/absent/malformed/non-bundle/delete-all |
| `tests/installed-macos-host/run-native-diagnostics.sh` | 9 new journeys + count assertion | ✓ VERIFIED | All nine dispatched; `JOURNEYS_RUN -eq 27` guard at `:1225` |
| `docs/native-macos-host.md` | Save/retention/delete facts | ✓ VERIFIED | Local diagnostics section 401-430 |
| `scripts/check-macos-player.sh` | Section-scoped docs pins | ✓ VERIFIED | Pins scoped via `require_local_diagnostics_text` |

### Key Link Verification

| From | To  | Via | Status | Details |
| ---- | --- | --- | ------ | ------- |
| `LFHostApplication.m` | `LFSupportReportExport.m` | `validateMenuItem:` → `supportReportPairIsReadable` | ✓ WIRED | `:4265`, `:6418-6423` |
| `LFHostApplication.m` | `LFSupportReportExport.m` | `saveSupportReport:` → `publishReportPairFromBundleURL:toFolderURL:error:` | ✓ WIRED | `:6569-6572` |
| `LFHostApplication.m` | `LFHostDiagnosticsStore.m` | capture-start / failure-record → `pruneRootURL:leavingAtMost:protecting:` | ✓ WIRED | `:5871`, `:6227` |
| `LFHostApplication.m` | `LFHostDiagnosticsStore.m` | `deleteAllLocalDiagnostics:` → `deleteAllBundlesUnderRootURL:` | ✓ WIRED | `:6691` |
| `LFHostApplication.m` | `LFHostApplication.m` | reveal/inspect → `_inspectedDiagnosticsBundleURL` for protection | ✓ WIRED | `:5808`, `:5918`; passed at `:5861`/`:6217` |
| `run-native-diagnostics.sh` | `diagnostics_evidence.py` | save journeys run `verify-save` on exported folder | ✓ WIRED | `verify_saved_pair()` in save journeys |
| `docs/native-macos-host.md` | `scripts/check-macos-player.sh` | section-scoped pins require save/retention/delete facts | ✓ WIRED | docs check passes |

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
| Store/export/verifier-contract matrix | `ctest --test-dir build/macos-player-nes --no-tests=error -R '^(host_diagnostics|diagnostics_evidence_contract|native_diagnostics)$' --output-on-failure` | 3/3 passed (35.62 s total; native_diagnostics 35.17 s) | ✓ PASS |
| Verifier accept/reject matrix | `python3 -B tests/installed-macos-host/test_diagnostics_evidence.py` | Ran 132 tests, OK | ✓ PASS |
| Docs contract pins | `./scripts/check-macos-player.sh --docs` | `product_documentation: result=pass` | ✓ PASS |

### Probe Execution

Not applicable — this phase declares no `scripts/*/tests/probe-*.sh` probes; verification runs through the registered CTest journeys and the Python contract verifier.

### Decision Coverage

No trackable decisions in CONTEXT.md.

### Test Quality Audit

| Test File | Linked Req | Active | Skipped | Circular | Assertion Level | Verdict |
|-----------|-----------|--------|---------|----------|-----------------|---------|
| `tests/installed-macos-host/LFHostDiagnosticsTests.m` | SHR-02, RET-01, RET-02 | All | 0 | None | Behavioral (filesystem end-state) | PASS |
| `tests/installed-macos-host/test_diagnostics_evidence.py` | VER-01 | 132 | 0 | None | Value/negative-reject | PASS |
| `tests/installed-macos-host/run-native-diagnostics.sh` | SHR-02, RET-01, RET-02, VER-01 | 27 journeys | 0 | None | Behavioral (end-to-end) | PASS |

**Disabled tests on requirements:** 0. **Circular patterns detected:** 0. **Insufficient assertions:** 0. `XXX` matches are `mktemp` templates only; no `TBD`/`FIXME` debt markers.

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
| ----------- | ---------- | ----------- | ------ | -------- |
| SHR-02 | 18-01 | Save the text and JSON report pair through a save panel with exact confirmation; cancellation leaves no partial artifacts | ✓ SATISFIED | Export helper + four save journeys + `verify-save` |
| RET-01 | 18-02 | Starting a capture prunes to at most 10, never deleting the new or inspected bundle | ✓ SATISFIED | Store prune + two retention journeys + unit matrix |
| RET-02 | 18-03 | Delete all local diagnostics with confirmation, reporting what was removed | ✓ SATISFIED | Two-step action + delete-all journeys + unit matrix |
| VER-01 | 18-01, 18-02, 18-03 | Canonical installed-player route proves generation, failure capture, clipboard, save, pruning, delete-all; verifier accepts new shapes and rejects malformed/over-limit/foreign/privacy-leaking variants | ✓ SATISFIED | 27-journey `native_diagnostics` pass; 132 verifier tests |

No orphaned Phase 18 requirement IDs: all four IDs from `REQUIREMENTS.md` traceability are claimed by at least one plan. VER-02 remains assigned to Phase 19 and is out of scope here.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
| ---- | ---- | ------- | -------- | ------ |
| — | — | No `TBD`/`FIXME`/`XXX` debt markers in phase-modified files | — | `XXX` matches are `mktemp` templates only |
| — | — | No placeholder/stub returns or hardcoded empty data paths in new helpers | — | New helpers perform real filesystem reads/removals |

The 10 open Info findings in `18-REVIEW-DISPOSITION.md` (IN-01..IN-10) remain latent and non-blocking; none contradicts a must-have truth. The three warning residuals (WR-01..WR-03) are fixed and their fixes are confirmed in the current code.

### Advisory (New Scope, Unevidenced)

None. No new-scope blockers were raised by this refresh; the one shared-file change (41b258e) is a verified strengthening.

### Human Verification Required

None. Every acceptance behavior is covered by agent-run installed-player journeys, unit tests, the contract verifier, or the docs-contract check, all re-run on the current tree.

### Gaps Summary

No gaps. The save surface, 10-bundle retention with inspected-bundle protection, two-step delete-all with partial-failure reporting, the standalone saved-pair verifier, and the canonical 27-journey installed-player route are present, wired, exercised by passing tests, and documented with contract pins on the current tree.

---

_Verified: 2026-12-10T23:45:58Z_
_Verifier: Claude (gsd-verifier)_

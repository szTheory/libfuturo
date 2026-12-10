---
phase: 18-save-retention-and-verification
reviewed: 2026-12-10T20:00:00Z
depth: standard
files_reviewed: 13
files_reviewed_list:
  - docs/native-macos-host.md
  - scripts/check-macos-player.sh
  - src/macos-host/CMakeLists.txt
  - src/macos-host/LFHostApplication.m
  - src/macos-host/LFHostDiagnosticsStore.h
  - src/macos-host/LFHostDiagnosticsStore.m
  - src/macos-host/LFSupportReportExport.h
  - src/macos-host/LFSupportReportExport.m
  - tests/installed-macos-host/CMakeLists.txt
  - tests/installed-macos-host/LFHostDiagnosticsTests.m
  - tests/installed-macos-host/diagnostics_evidence.py
  - tests/installed-macos-host/run-native-diagnostics.sh
  - tests/installed-macos-host/test_diagnostics_evidence.py
findings:
  critical: 0
  warning: 8
  info: 8
  total: 16
  necessity: 0
status: issues_found
---

# Phase 18: Code Review Report

**Reviewed:** 2026-12-10T20:00:00Z
**Depth:** standard
**Files Reviewed:** 13
**Status:** issues_found

## Summary

Reviewed the Phase 18 change set at standard depth: the Foundation-only `LFSupportReportExport` report-pair publisher, the `LFHostDiagnosticsStore` retention/quarantine store, the AppKit Save/Delete-All menu actions and their test seam, the `verify-save` verifier extension, the 27-journey diagnostics runner, CMake wiring, and docs.

The overall design is sound: symlink-refusing POSIX I/O with `O_NOFOLLOW`, private modes, a quarantine-then-remove deletion pattern, inspect-protection, and explicit failure handling are consistently applied. No BLOCKER-level correctness or security defect was found. Eight warnings remain, mostly around state that is cleared or announced after a partial/all-failed delete, verifier soundness for standalone saved pairs, and doc claims that overstate what the two-file publication can guarantee. Eight info items cover dead/duplicated literals, incomplete CLI usage text, naming/sorting edge cases, and comment accuracy.

Local checks that were run for this review: `./scripts/check-macos-player.sh --docs` → `product_documentation: result=pass`; `python3 -B tests/installed-macos-host/test_diagnostics_evidence.py` → 124 tests, OK. The native build, installed-player journeys, and `host_diagnostics` binary were not run during review. Two verifier behaviors cited below were reproduced directly against `diagnostics_evidence.py`.

## Warnings

### WR-01: Delete-all clears report and incomplete-evidence state even when bundles remain

**File:** `src/macos-host/LFHostApplication.m:6673-6686`
**Issue:** `deleteAllLocalDiagnostics:` clears `_lastSupportReportBundleURL`, `_lastOpenFailureBundleURL`, `_diagnosticsLastBundleURL`, `_incompleteDiagnosticsBundleURLs`, `_incompleteDiagnosticsOfferQueue`, and `_inspectedDiagnosticsBundleURL` unconditionally after calling `deleteAllBundlesUnderRootURL:`. The result can report `failed > 0` (partial failure, or all bundles failed — the case the recent fix commit added copy for), yet the caches are still wiped. Consequences: Copy/Save become disabled though the report pair still exists; `Inspect Incomplete Diagnostics` is disabled by `refreshIncompleteDiagnosticsMenu` (line 5701-5708) even though a failed-to-delete incomplete bundle remains; the inspected bundle loses prune protection. This is user-visible functional regression after a failed delete and is untested — `LFHostTestDiagnosticsModeDeleteAllPartial` never re-checks Copy/Save/Inspect after the partial delete.
**Fix:** Only clear cached sources for bundles actually removed. For example, gate the clearing on `removed > 0`, and after the store call re-derive `_incompleteDiagnosticsBundleURLs` from the remaining `bundleURLsUnderRootURL:` rather than assigning `@[]`. Preserve `_inspectedDiagnosticsBundleURL` unless that exact bundle was removed.

### WR-02: Disabled delete-all branch resets the title but not the accessibility label

**File:** `src/macos-host/LFHostApplication.m:4262-4272`
**Issue:** When `available` is false, `validateMenuItem:` sets `_deleteAllArmed = NO` and rewrites `menuItem.title`, but never rewrites `accessibilityLabel`. If the item was armed (label `"Delete All Local Diagnostics (Confirm)"`) and the root later becomes empty/invalid before the next menu open, the title reverts to `"Delete All Local Diagnostics…"` while the accessibility label stays `"(Confirm)"`. This is the same label/title desynchronization that commit 83c9da5 fixed for the arm/disarm paths, left in the validation path.
**Fix:** Call `[self disarmDeleteAll]` in the `!available` branch instead of assigning `_deleteAllArmed = NO` directly, so both title and accessibility label are reset together.

### WR-03: `verify_save` raises an uncaught `KeyError` for a failure report missing `stage_description`

**File:** `tests/installed-macos-host/diagnostics_evidence.py:1025-1035`
**Issue:** `_validate_standalone_failure` checks `set(failure) <= SAVED_FAILURE_KEYS` but then indexes `failure["stage_description"]` unconditionally. A failure object without that key raises `KeyError`, which is not caught by `main` (`except (OSError, ValueError, UnicodeError)`, lines 1601-1608). Reproduced: deleting `failure["stage_description"]` yields `KeyError: 'stage_description'` and a traceback instead of `diagnostics_evidence: status=fail stage=...`. The shell wrapper still fails the journey on the nonzero exit, so this is error-clarity/robustness rather than a false pass, but the verifier's malformed-input contract is broken.
**Fix:** Require the field, e.g. `if not {"stage", "stage_description", "error"} <= set(failure): raise ValueError("failure-fields")`, or read it with `.get` and reject when absent; also widen the CLI catch to `Exception`-safe categories if tracebacks must never escape.

### WR-04: `verify_save` never validates timing for truncated-tail reports, and its fallback check is dead

**File:** `tests/installed-macos-host/diagnostics_evidence.py:1135-1141`
**Issue:** Timing is recomputed only when `bounds["events_recorded"] == bounds["events_included"]`. Any capture with more than `MAX_REPORT_EVENTS` (20) recorded events is saved as a tail, so `verify-save` skips timing validation entirely; the `elif timing["frame_total"] < 0` branch is unreachable because `frame_total >= 0` was already enforced at line 1118. Reproduced: a zero-event pair with `events_recorded` bumped to 5 and `timing.frame_total` tampered to 999 is accepted. In practice nearly every real capture report hits this branch, so the standalone verifier cannot detect a corrupted timing summary.
**Fix:** Fail closed when the timing block cannot be recomputed, or make the verifier accept the source bundle and cross-check against it (the journeys already `cmp` bytes, so the bundle is available). At minimum remove the dead `elif` so the skip is not mistaken for a check, and document the limitation in the docstring.

### WR-05: Pruning runs before the replacement bundle is known to be creatable

**File:** `src/macos-host/LFHostApplication.m:5834-5838`, `src/macos-host/LFHostApplication.m:6154-6158`
**Issue:** Both bundle-creation paths call `pruneRootURL:leavingAtMost:9U` before `LFHostDiagnostics initWithRootURL:` / `initWithFailureRootURL:` is attempted, and `startDiagnosticsCapture` also prunes before validating `profileIdentity` (lines 5857-5861). If bundle creation then fails (disk full, root privacy failure, exhaustion of the name-collision loop), up to `count - 9` older bundles are already deleted with nothing replacing them. The comment justifies pruning first so the new bundle cannot be selected, but the failure path silently destroys retained evidence.
**Fix:** Create the new writer/bundle first (or at least confirm it initializes), then prune with the new bundle in the protected set. That preserves the "never select the bundle being created" invariant without losing old evidence on failure.

### WR-06: Delete-all silently stops at 100 directory entries

**File:** `src/macos-host/LFHostDiagnosticsStore.m:17`, `src/macos-host/LFHostDiagnosticsStore.m:203-205`, `src/macos-host/LFHostDiagnosticsStore.m:346-407`
**Issue:** `bundleURLsUnderRootURL:` reads at most `kLFStoreScanMaxEntries` (100) `readdir` entries, and `seen` increments for `.`, `..`, and non-bundle entries too. `deleteAllBundlesUnderRootURL:` is built on that enumeration, so with more than ~98 stray entries or bundle directories in the root it deletes only the bundles found in the first 100 entries and leaves the rest. The root then cannot be removed (it is non-empty), and the announcement reports the partial count with `failed == 0`, contradicting the doc contract "deletes every bundle under the diagnostics root" (`docs/native-macos-host.md:415-422`). A large out-of-band copy into the diagnostics folder or accumulated leftovers makes this reachable; the retention cap (10) makes it unlikely under pure app operation.
**Fix:** Do not cap delete-all enumeration (or loop until exhaustion), and count only non-dot entries when bounding. If a cap is required, report the truncation in the delete result instead of silently stopping.

### WR-07: Failed tree removal restores a half-deleted bundle under its real name

**File:** `src/macos-host/LFHostDiagnosticsStore.m:68-105`, `src/macos-host/LFHostDiagnosticsStore.m:133-153`
**Issue:** `lf_store_remove_tree` unlinks files while it walks and returns `-1` only after partial work has already happened (an unlink/rmdir error). `lf_store_remove_bundle` then renames the quarantine back to the original name, so a failed deletion can leave a partially deleted directory under its real name. If `manifest.json` was among the removed files, the remnant is no longer enumerable as a bundle, is not deletable by a later delete-all, and keeps the root in place. This contradicts the security contract's claim "never leave a half-deleted bundle under its real name" (`18-SECURITY.md:39`, T-18-09); the header comment's "restores the original directory name when possible" is the actual behavior.
**Fix:** Keep the partially removed tree under the hidden quarantine name (and report/preserve it) rather than restoring it, or restore only when nothing was removed. Update T-18-09 to describe the real rollback semantics.

### WR-08: Docs claim atomic pair replacement that the existing-folder path cannot provide

**File:** `docs/native-macos-host.md:401-407`, `src/macos-host/LFSupportReportExport.m:220-314`
**Issue:** The user guide says "the two files are staged and published atomically, and an existing pair is replaced as a unit." Only the new-folder path is atomic (one `renamex_np` of the staging directory). The existing-folder path backs up the prior pair and performs two independent `rename` calls (lines 276-285); between them a reader sees new `report.txt` with old/missing `report.json`, and a crash after the backups removes both final names while leaving hidden `.bak`/`.tmp` entries. That is not atomic replacement, and a crash is not covered by the "no partial pair" claim.
**Fix:** Either implement a single-directory swap (stage a sibling directory and swap the folder) or narrow the documentation to "handled failures roll back to the prior pair; the two files are not crash-atomic."

## Info

### IN-01: All-zero delete result announces "Deleted 0 diagnostics bundles" as success

**File:** `src/macos-host/LFHostApplication.m:6593-6626`
**Issue:** The new all-failed branch covers `removed == 0 && failed > 0`, but a race where bundles disappear between the pre-check enumeration and the store's own enumeration yields `removed == 0 && failed == 0`, which falls through to "Deleted 0 diagnostics bundles (0 bytes)." This reads as success. The window requires external deletion between two adjacent enumerations, so impact is small.
**Fix:** Add a `removed == 0 && failed == 0` branch such as "No diagnostics bundles were deleted." and consider re-scanning before announcing.

### IN-02: `verify_save` rejects common unrelated entries in a user-chosen folder

**File:** `tests/installed-macos-host/diagnostics_evidence.py:1151-1161`
**Issue:** Besides bundle artifacts and hidden staging entries, the loop rejects any non-hidden name starting with `report` (so an unrelated `reports.txt` fails as `saved-extra-report-artifact`) and any hidden entry (so a Finder-created `.DS_Store` fails as `saved-hidden-entry`). The docstring says unrelated files are allowed, but a real user-selected folder commonly contains `.DS_Store`. Reproduced for both names. This is test tooling only, but it makes `verify-save` unsuitable for real saved folders.
**Fix:** Reject only the specific staging/backup name patterns the publisher can create (e.g. `.report.txt.*.tmp`, `.report.json.*.bak`) and the exact bundle artifact allowlist, and allow unrelated hidden files such as `.DS_Store`.

### IN-03: Retention cap duplicated as a magic literal in two call sites

**File:** `src/macos-host/LFHostApplication.m:5837`, `src/macos-host/LFHostApplication.m:6157`
**Issue:** Both prune call sites hard-code `leavingAtMost:9U` to produce a documented cap of 10. The relationship to the documented cap is implicit and duplicated; changing one call site would silently diverge from `docs/native-macos-host.md:409` and from the other.
**Fix:** Define one constant (e.g. `kLFDiagnosticsRetainedBundles = 10U`) and pass `kLFDiagnosticsRetainedBundles - 1U`, or have the store take the absolute cap and prune after the new bundle exists.

### IN-04: Prune docs say incomplete bundles are pruned only after every finalized bundle is gone

**File:** `docs/native-macos-host.md:409-413`, `src/macos-host/LFHostDiagnosticsStore.m:304-327`
**Issue:** The implementation prunes finalized candidates first and then incomplete ones, but a *protected* finalized bundle is skipped; if excess remains after all unprotected finalized bundles are exhausted, an incomplete bundle is pruned while the protected finalized one still exists. The sentence "incomplete bundles only after every finalized bundle is gone" is therefore not literally true.
**Fix:** Reword to "incomplete bundles only after all prune-eligible finalized bundles are gone," or state the protected-bundle exception.

### IN-05: Test-usage string omits new modes and flags

**File:** `src/macos-host/LFHostApplication.m:13468`
**Issue:** The rejected-arguments usage message lists `save-report-*`, `retention-prune*`, but omits `delete-all`, `delete-all-partial`, `save-failure-record`, and the `--test-delete-failure` flag that the new journeys require. The message is the only usage aid for these modes.
**Fix:** Add the missing mode names and `--test-delete-failure path` to the usage string.

### IN-06: CMake test comment misstates the prior journey count and the additions

**File:** `tests/installed-macos-host/CMakeLists.txt:1051`
**Issue:** The comment says "the prior twenty-four plus save-failure-record, delete-all, and delete-all-partial." The pre-Phase-18 file said eighteen journeys, and this change adds nine (the three named plus save-report-new/existing/cancel/failure, retention-prune, retention-prune-failure), giving 27, which the script enforces. The comment's "prior twenty-four" and its enumeration of additions are both inaccurate.
**Fix:** Say "the prior eighteen plus nine new save/retention/delete journeys."

### IN-07: Bundle names use local wall-clock time, so lexical "oldest first" is not strictly chronological

**File:** `src/macos-host/LFHostDiagnostics.m:839-851`, `src/macos-host/LFHostDiagnosticsStore.m:227-231`
**Issue:** Bundle directory names are formatted with `NSDateFormatter` in the local time zone (`yyyy-MM-dd'T'HH-mm-ss`) and the store sorts them with a lexical compare. Across a DST fall-back (or a manual clock change) wall-clock time repeats or jumps, so a newer bundle can sort before an older one and be pruned first. The store header states "sorted by bundle name (lexical ascending, so oldest first)," which is only true for monotonic local time.
**Fix:** Include a UTC timestamp or a monotonic/sequence component in the bundle name, or sort by the manifest `started` timestamp instead of the directory name.

### IN-08: Save-folder announcement strips C0/DEL but not Unicode line separators or bidi controls

**File:** `src/macos-host/LFHostApplication.m:6456-6472`
**Issue:** `saveFolderDisplayName:` strips characters `< 32` and `127`, but not U+2028/U+2029 or bidirectional control characters. The result is inserted into an accessibility announcement. Phase 17 deliberately rejected Unicode line separators in diagnostics core messages; this path leaves the same class of text-shaping character in user-facing output. The input is a user-chosen folder name, so the risk is limited to the user's own announcement.
**Fix:** Reject or strip Unicode line/paragraph separators and bidi-format characters in addition to C0 controls.

---

_Reviewed: 2026-12-10T20:00:00Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_

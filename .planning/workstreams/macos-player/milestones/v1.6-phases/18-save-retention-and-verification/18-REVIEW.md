---
phase: 18-save-retention-and-verification
reviewed: 2026-12-10T21:16:34Z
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
  warning: 3
  info: 10
  total: 13
  necessity: 0
status: issues_found
---

# Phase 18: Code Review Report (Iteration 2)

**Reviewed:** 2026-12-10T21:16:34Z
**Depth:** standard
**Files Reviewed:** 13
**Status:** issues_found

## Summary

Re-reviewed the Phase 18 change set after the eight warning fixes (WR-01..WR-08). Of those,
seven are fully resolved: WR-01 (delete-all cache refresh), WR-02 (accessibility-label
disarm), WR-03 (`stage_description` required), WR-05 (prune moved after writer creation),
WR-06 (unbounded enumeration), WR-07 (partial-delete quarantine), and WR-08 (atomicity
docs). WR-04 is only partially resolved: the truncated-tail timing path now rejects some
tampered summaries but still accepts metric-value and metric-count corruption, and its new
comment claims an upper bound the code does not enforce.

The four specific regression areas called out in the assignment were checked against the
current code:

- **Delete-all cache re-derivation**: caches are now cleared only when the path no longer
  exists, and incomplete list/offer queue are re-derived. Correct; no regression found.
- **Prune-after-init ordering**: prune now runs after the writer's bundle (manifest +
  `INCOMPLETE`) is on disk, with the new and inspected bundles protected and the cap
  including the new bundle. Correct.
- **Quarantine rollback**: a no-op failure restores the real name; a partial failure stays
  hidden. Correct, but it exposes an unaddressed cleanup/retry gap (WR-03 below).
- **Verify-save timing**: bounds/tail arithmetic is correct and cannot false-reject writer
  output, but the tamper check is incomplete (WR-01 below).

One new documentation regression was introduced by the WR-05 fix: `docs/native-macos-host.md`
still states pruning happens *before* a new bundle is created, and the docs pin set does not
cover the ordering phrase, so `check-macos-player.sh --docs` passes against a false statement.

Checks run during this review (all pass): `cmake --build ... installed_macos_host`,
`ctest -R '^host_diagnostics$'` (store unit matrix incl. new 105-bundle and
partial-quarantine cases), `ctest -R '^native_diagnostics$'` (all 27 journeys, 35.3 s),
`python3 -B tests/installed-macos-host/test_diagnostics_evidence.py` (128 tests, OK), and
`./scripts/check-macos-player.sh --docs`. Two verifier behaviors were reproduced directly
(WR-01). The Info findings carried from iteration 1 (IN-02..IN-09 below) were re-confirmed
present; they were out of fix scope.

## Warnings

### WR-01: Truncated-tail timing check is still bypassable; the comment overstates what it enforces (residual of prior WR-04)

**File:** `tests/installed-macos-host/diagnostics_evidence.py:1139-1165`
**Issue:** For reports with more than `MAX_REPORT_EVENTS` recorded events, the verifier now
checks `frame_total` only against `[tail_frame_total, events_recorded]` and checks each metric
`sample_count` only for a *lower* bound. The inline comment says "the summary counts can only
be larger than the tail's, the frame total cannot exceed the number of recorded events, and
the dropped-audio count cannot exceed the recorded events", implying upper bounds on counts,
but no metric `sample_count` upper bound and no checks on `mean_ms`/`p95_ms`/`max_ms` exist.
The standalone verifier therefore still cannot detect a corrupted timing summary in the
truncated case — the condition the original finding was about.

Reproduced against a valid 21-recorded/20-included pair (all four variants were **accepted**):

```
baseline ACCEPTED
frame_total=recorded ACCEPTED
frame_total=tail(0) but dropped_audio=max ACCEPTED
inflated render_latency sample_count=100000 + mean/p95/max=999.000 ACCEPTED
```

`frame_total` can be moved anywhere in `[tail, events_recorded]`, `dropped_audio_intervals`
can be set to the maximum, and `render_latency` (and the other metrics) can be replaced with
arbitrary values and counts. The added `report-bounds` consistency check is sound and does
close the "zero events masquerading as a tail" hole, but the timing hardening is incomplete.
**Fix:** Add the upper bounds the comment claims, e.g.:

```python
for _, key in REPORT_METRIC_FIELDS:
    tail_count = tail_timing[key]["sample_count"]
    if not tail_count <= timing[key]["sample_count"] <= bounds["events_recorded"]:
        raise ValueError("report-timing-mismatch")
```

and either (a) document plainly that truncated metric values are not verifiable from the pair
alone, plus validate internal consistency (`max_ms >= p95_ms >= mean_ms` when `sample_count > 0`),
or (b) have `verify-save` accept the source bundle (`--source-bundle`) and compare the full
timing against `compute_timing` over the complete event set. At minimum, remove the
unsupported upper-bound claim from the comment so the remaining gap is not mistaken for a check.

### WR-02: Docs still state pruning runs before bundle creation (regression from the WR-05 fix)

**File:** `docs/native-macos-host.md:414-418`, `scripts/check-macos-player.sh:215-223`
**Issue:** The user guide says "At most 10 diagnostics bundles are retained. Pruning runs
before a new bundle is created: oldest finalized bundles are pruned first...". After the
WR-05 fix, both prune call sites (`LFHostApplication.m:5872`, `:6228`) run *after* the
replacement bundle exists, and the cap now counts the new bundle. The pinned facts include
`'At most 10 diagnostics bundles are retained'` and `'oldest finalized bundles are pruned
first'`, but neither the ordering phrase nor the "cap includes the replacement" behavior, so
the docs check passes while the statement is false.
**Fix:** Reword to "A new bundle is created first, then pruning removes older bundles down to
the cap (including the new bundle); the inspected bundle is never pruned." Add a pinned fact
for the corrected ordering (for example `'pruned after the replacement bundle is created'`)
so future reordering is caught by `check-macos-player.sh --docs`.

### WR-03: A partial delete leaves evidence that no later operation can clean, and the "retry" guidance cannot succeed (gap exposed by the WR-07 fix)

**File:** `src/macos-host/LFHostDiagnosticsStore.m:151-176`, `src/macos-host/LFHostDiagnosticsStore.m:338-395`, `src/macos-host/LFHostApplication.m:6613-6630`, `src/macos-host/LFHostDiagnosticsStore.h:48-54`
**Issue:** With WR-07, a deletion that removes some files and then fails leaves the remnant
under the hidden quarantine name (correctly never under the real name). But every consumer
skips dot entries: `bundleURLsUnderRootURL:` ignores the quarantine, `deleteAllBundlesUnderRootURL:`
cannot re-enumerate it, and `pruneRootURL:` will never select it. Consequences:

- The delete-all result counts `failed = 1` and the announcement says "choose Delete All
  Local Diagnostics again to retry", but a retry sees an empty root and reports "No local
  diagnostics are available to delete." The guidance is guaranteed futile for exactly this
  failure mode.
- The partially deleted, user-requested-to-delete evidence stays on disk indefinitely (privacy
  and storage retention), and the root can never be removed.

The store header's contract is also now inaccurate: `failed — bundles that could not be
removed and remain in place` (`LFHostDiagnosticsStore.h:49-50`) is false for a partial
failure, which is no longer "in place" and is no longer enumerable.
**Fix:** Give partial-delete remnants a recovery path — e.g., enumerate and size-bound hidden
`.name.prune.*` entries in delete-all so a later invocation attempts their removal, and only
announce "retry" when a retry could help. Alternatively, surface them as "some files could
not be deleted" without the retry instruction. Update the `failed` key documentation to state
that a partial failure remains under a hidden quarantine name.

## Info

### IN-01: Host incomplete-evidence scan still stops at 100 entries after the store cap removal

**File:** `src/macos-host/LFHostApplication.m:5601-5615`
**Issue:** `incompleteDiagnosticsBundlesAtRoot:` still bounds the readdir loop with
`kLFIncompleteScanMaxEntries` (100) and increments `seen` for `.`/`..`/non-bundle entries.
WR-06 removed the equivalent cap from `LFHostDiagnosticsStore` but not from this recovery
scan, so on a cluttered root an incomplete bundle can be missed at launch and after delete-all
re-derivation. Under normal operation the retention cap (10) makes this unlikely.
**Fix:** Enumerate without the cap (as the store now does) or count only non-dot entries and
document the residual bound.

### IN-02: All-zero delete result still announces "Deleted 0 diagnostics bundles" (carried from prior IN-01)

**File:** `src/macos-host/LFHostApplication.m:6613-6630`
**Issue:** A race where bundles vanish between the pre-check and the store enumeration yields
`removed == 0 && failed == 0`, which falls through to a success-sounding "Deleted 0
diagnostics bundles (0 bytes)."
**Fix:** Add a `removed == 0 && failed == 0` branch such as "No diagnostics bundles were deleted."

### IN-03: `verify_save` rejects common unrelated entries in a user folder (carried from prior IN-02)

**File:** `tests/installed-macos-host/diagnostics_evidence.py:1173-1182`
**Issue:** Any hidden entry (including `.DS_Store`) and any non-hidden name starting with
`report` is rejected (`saved-hidden-entry` / `saved-extra-report-artifact`), despite the
docstring saying unrelated files are allowed. Makes `verify-save` unsuitable for a real
user-selected folder.
**Fix:** Reject only the exact staging/backup name patterns the publisher can create and the
bundle-artifact allowlist; allow unrelated hidden files.

### IN-04: Retention cap remains a duplicated magic literal (carried from prior IN-03)

**File:** `src/macos-host/LFHostApplication.m:5871-5873`, `:6227-6229`
**Issue:** Both prune call sites hard-code `leavingAtMost:10U`; the documented cap is implicit
and duplicated, and would silently diverge from `docs/native-macos-host.md` if one changed.
**Fix:** Define `kLFDiagnosticsRetainedBundles = 10U` and pass it at both call sites.

### IN-05: Prune docs overstate ordering for protected finalized bundles (carried from prior IN-04)

**File:** `docs/native-macos-host.md:415-418`, `src/macos-host/LFHostDiagnosticsStore.m:337-360`
**Issue:** "incomplete bundles only after every finalized bundle is gone" is not literally
true: a protected finalized bundle is skipped, and an incomplete bundle can be pruned while
that protected finalized bundle still exists.
**Fix:** Say "after all prune-eligible finalized bundles are gone" or note the protected exception.

### IN-06: Test-usage string omits new modes and flags (carried from prior IN-05)

**File:** `src/macos-host/LFHostApplication.m:13541`
**Issue:** The rejected-arguments usage message does not list `delete-all`,
`delete-all-partial`, `save-failure-record`, or `--test-delete-failure` (nor the partial
fixture's `--test-inspected-bundle` in that mode).
**Fix:** Add the missing mode names and flags to the usage string.

### IN-07: CMake test comment misstates the prior journey count (carried from prior IN-06)

**File:** `tests/installed-macos-host/CMakeLists.txt:1051`
**Issue:** The comment says "the prior twenty-four plus save-failure-record, delete-all, and
delete-all-partial"; the prior total was eighteen and this phase adds nine journeys (27).
**Fix:** Say "the prior eighteen plus nine save/retention/delete journeys."

### IN-08: Bundle names use local wall-clock time, so lexical "oldest first" is not strictly chronological (carried from prior IN-07)

**File:** `src/macos-host/LFHostDiagnostics.m:839-851`, `src/macos-host/LFHostDiagnosticsStore.m:254-259`
**Issue:** Names are formatted in the local time zone and sorted lexically; across a DST
fall-back or manual clock change, a newer bundle can sort before an older one and be pruned
first.
**Fix:** Include a UTC or monotonic component in the name, or sort by the manifest start time.

### IN-09: Save-folder announcement strips C0/DEL but not Unicode separators or bidi controls (carried from prior IN-08)

**File:** `src/macos-host/LFHostApplication.m:6482-6491`
**Issue:** `saveFolderDisplayName:` filters characters `< 32` and `127` only, leaving
U+2028/U+2029 and bidi-format characters in an accessibility announcement.
**Fix:** Also reject/strip Unicode line/paragraph separators and bidi controls.

### IN-10: Partial-failure test seam says names are "consumed" but they are not

**File:** `src/macos-host/LFHostDiagnosticsStore.h:65-69`, `src/macos-host/LFHostDiagnosticsStore.m:159-170`
**Issue:** The header says the partial-failure names are "consumed only by delete-all", but
`gLFStorePartialFailureBundleNames` is never cleared (unlike the forced-failure name, which
`lf_store_consume_forced_failure` consumes). A repeated delete-all on the same name keeps
simulating a partial failure. Test-only seam, but the contract comment is wrong.
**Fix:** Consume/remove the name on first use, or correct the comment.

---

_Reviewed: 2026-12-10T21:16:34Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_

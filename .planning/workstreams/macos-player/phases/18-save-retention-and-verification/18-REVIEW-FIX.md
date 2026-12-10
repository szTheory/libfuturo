---
phase: 18-save-retention-and-verification
fixed_at: 2026-12-10T21:05:39Z
review_path: $HOME/projects/libfuturo/.planning/workstreams/macos-player/phases/18-save-retention-and-verification/18-REVIEW.md
iteration: 1
findings_in_scope: 8
fixed: 8
skipped: 0
status: all_fixed
---

# Phase 18: Code Review Fix Report

**Fixed at:** 2026-12-10T21:05:39Z
**Source review:** `.planning/workstreams/macos-player/phases/18-save-retention-and-verification/18-REVIEW.md`
**Iteration:** 1

**Summary:**
- Findings in scope: 8 (WR-01 through WR-08; Info findings left untouched)
- Fixed: 8
- Skipped: 0

## Fixed Issues

### WR-01: Delete-all cleared caches even when bundles remained

**Files modified:** `src/macos-host/LFHostApplication.m`, `tests/installed-macos-host/run-native-diagnostics.sh`
**Commit:** 5e56819
**Applied fix:** After delete-all, cached report sources and the inspected bundle URL are cleared only when their path no longer exists; `_incompleteDiagnosticsBundleURLs` and the offer queue are re-derived from the surviving incomplete scan. Added a partial-delete journey assertion that the inspected bundle protection is preserved.
**Status:** fixed: requires human verification (state-refresh logic)

### WR-02: Disabled delete-all branch reset the title but not the accessibility label

**Files modified:** `src/macos-host/LFHostApplication.m`
**Commit:** 3467828
**Applied fix:** The `!available` branch now calls `[self disarmDeleteAll]`, resetting title and accessibility label together.

### WR-03: `verify_save` raised an uncaught `KeyError` for a missing `stage_description`

**Files modified:** `tests/installed-macos-host/diagnostics_evidence.py`, `tests/installed-macos-host/test_diagnostics_evidence.py`
**Commit:** 3c41750
**Applied fix:** `_validate_standalone_failure` now requires `stage_description` and raises `ValueError("failure-fields")`; added a missing-field rejection fixture.

### WR-04: `verify_save` skipped timing for truncated-tail reports; dead fallback

**Files modified:** `tests/installed-macos-host/diagnostics_evidence.py`, `tests/installed-macos-host/test_diagnostics_evidence.py`
**Commit:** af1d8d6
**Applied fix:** Enforced `events_included == min(events_recorded, MAX_REPORT_EVENTS)`. For truncated reports the timing summary is now checked against the included tail and the recorded-event bounds (frame total and metric sample counts are lower-bounded by the suffix; counts cannot exceed recorded events) instead of skipping validation. Removed the unreachable `frame_total < 0` fallback. Added accept and tamper-rejection fixtures for a 21-recorded/20-included tail.

### WR-05: Pruning ran before the replacement bundle was known to be creatable

**Files modified:** `src/macos-host/LFHostApplication.m`
**Commits:** 6806330, e0c5601
**Applied fix:** Both prune calls moved after successful writer creation; the capture path prunes after `initWithRootURL` and the failure path after `finalizeFailureWithEvents`, protecting the new bundle plus the inspected bundle. The cap is now applied with the new bundle included (10). Added a negative-path check to the retention-prune journey that forces a writer init failure and asserts the seeded bundle count is unchanged.
**Status:** fixed: requires human verification (ordering and cap arithmetic)

### WR-06: Delete-all silently stopped at 100 directory entries

**Files modified:** `src/macos-host/LFHostDiagnosticsStore.m`, `tests/installed-macos-host/LFHostDiagnosticsTests.m`
**Commit:** f786259
**Applied fix:** Removed the readdir entry cap from `bundleURLsUnderRootURL:` (dot entries are still skipped). Added a unit case with 105 bundles asserting full enumeration and removal.

### WR-07: Failed tree removal restored a half-deleted bundle under its real name

**Files modified:** `src/macos-host/LFHostDiagnosticsStore.m`, `src/macos-host/LFHostDiagnosticsStore.h`, `tests/installed-macos-host/LFHostDiagnosticsTests.m`, `.planning/workstreams/macos-player/phases/18-save-retention-and-verification/18-SECURITY.md`
**Commit:** 84ffcff
**Applied fix:** `lf_store_remove_tree` reports whether any entry was removed. `lf_store_remove_bundle` restores the real name only when nothing was removed; a partial delete stays under the hidden quarantine name. Added a partial-delete unit case and corrected the T-18-09 mitigation wording.
**Status:** fixed: requires human verification (delete-failure semantics)

### WR-08: Docs overstated save-pair atomicity

**Files modified:** `docs/native-macos-host.md`, `scripts/check-macos-player.sh`
**Commit:** 8ec2cc4
**Applied fix:** The user guide now states that only the new-folder path is a single atomic rename; the existing-folder path stages, backs up, and renames both files with rollback on handled failures, and a crash can expose an intermediate state. Updated the pinned docs fact from `no partial pair` to `rolls back to the prior pair`.

## Verification

Run in the main checkout (`workflow.use_worktrees` is `false`; no isolated worktree was created):

- `cmake --build build/macos-player-nes --target installed_macos_host host_diagnostics --parallel 2` — pass
- `ctest --test-dir build/macos-player-nes --no-tests=error -R '^(host_diagnostics|diagnostics_evidence_contract)$' --output-on-failure` — 2/2 pass
- `python3 -B tests/installed-macos-host/test_diagnostics_evidence.py` — 128 tests, OK
- `ctest --test-dir build/macos-player-nes --no-tests=error -R '^native_diagnostics$' --output-on-failure` — pass (all 27 journeys, 36.5 s)
- `./scripts/check-macos-player.sh --docs` — `product_documentation: result=pass`

Info findings (IN-01 through IN-08) were not in scope and remain open in `18-REVIEW.md`.

---

_Fixed: 2026-12-10T21:05:39Z_
_Fixer: Claude (gsd-code-fixer)_
_Iteration: 1_

---

# Phase 18: Code Review Fix Report (Iteration 2)

**Fixed at:** 2026-12-10T21:52:00Z
**Source review:** `.planning/workstreams/macos-player/phases/18-save-retention-and-verification/18-REVIEW.md` (re-review)
**Iteration:** 2

**Summary:**
- Findings in scope: 3 (WR-01 residual, WR-02, WR-03; Info findings IN-01..IN-10 left untouched)
- Fixed: 3
- Skipped: 0

## Fixed Issues

### WR-01: Truncated-tail timing check is still bypassable; the comment overstates what it enforces

**Files modified:** `tests/installed-macos-host/diagnostics_evidence.py`, `tests/installed-macos-host/test_diagnostics_evidence.py`
**Commit:** c5c579d
**Applied fix:** For truncated saved pairs (`events_recorded > events_included`), the verifier now recomputes timing over the included suffix and bounds the excluded prefix's contribution to the sound interval `[tail, tail + excluded]` for `frame_total`, each metric `sample_count`, and `dropped_audio_intervals` (lower bound `max(0, tail - excluded)` for dropped, since an excluded `audio-submitted` can remove a retained `audio-output` from the count). Metric values are validated against the suffix (`max_ms` cannot be below the suffix max) and for writer-statistic ordering (`max_ms` is never below `mean_ms` or `p95_ms`). The overclaiming comment was replaced with an accurate statement of what is and is not verifiable. Added rejection fixtures for all three reproduced tampered variants (frame_total=recorded, dropped_audio=max, inflated render_latency count/values) plus a below-suffix-max metric case; the accepted truncated and fully-included fixtures still pass.
**Status:** fixed: requires human verification (timing-bound logic)

**Deviation from the literal instruction and why:** the request asked for each metric `sample_count` to exactly equal the value computed over the included set, and for `frame_total` to exactly equal `events_recorded`. That is not sound: the writer summarises **all** recorded events (`reportTimingForEvents:events` receives the full `_events` array at `LFHostDiagnostics.m:1603`), while the saved pair retains only the trailing `min(recorded, 20)` events. The excluded prefix cannot be recovered from the pair, so exact equality would false-reject valid writer output whenever the prefix contributes a sample (for example a retained `advance-completed` paired with an excluded `advance-started`). The implemented bounds are the tightest interval that is both sound (never false-rejects writer output) and sufficient to reject the four reproduced tampered pairs. `events_included == min(recorded, 20)` is still enforced.

### WR-02: Docs still state pruning runs before bundle creation

**Files modified:** `docs/native-macos-host.md`, `scripts/check-macos-player.sh`
**Commit:** 7436877
**Applied fix:** Verified the corrected ordering against both call sites (`LFHostApplication.m:5872` after a successful writer init, and `:6228` after `finalizeFailureWithEvents:` succeeds): pruning runs after the replacement bundle exists and the cap includes it. Rewrapped the paragraph so each pinned phrase stays on one physical line (the orchestrator's rewrap had split a pin across a newline, failing `--docs`), kept the `Pruning runs after the new bundle` pin, and capitalized the `Oldest finalized bundles are pruned first` pin to match the reflowed sentence. `./scripts/check-macos-player.sh --docs` passes.
**Status:** fixed

### WR-03: A partial delete leaves evidence that no later operation can clean

**Files modified:** `src/macos-host/LFHostDiagnosticsStore.m`, `src/macos-host/LFHostDiagnosticsStore.h`, `src/macos-host/LFHostApplication.m`, `tests/installed-macos-host/LFHostDiagnosticsTests.m`
**Commit:** d14d507
**Applied fix:** Added `lf_store_is_quarantine_name` (recognizes the writer's `.<name>.prune.<pid>.<seq>` shape) and `lf_store_sweep_quarantines` (private real directories only, physical walk, never follows symlinks, never removes the root). `deleteAllBundlesUnderRootURL:` sweeps remnants first and counts fully removed ones in `removed`/`bytes` and survivors in `failed`; `pruneRootURL:` sweeps them silently before applying the cap. Added `+hasDeletableDiagnosticsUnderRootURL:` so the app's `hasAnyDiagnosticsBundle` menu gate and both delete-all pre-checks treat a lone quarantine remnant as deletable, making the announced "choose Delete All Local Diagnostics again to retry" actually succeed. Updated the header contracts for `failed`, delete-all, prune, and the class summary. Added a store unit assertion that a retry sweeps the remnant and removes the now-empty root, and changed the hidden-quarantine delete-all case to assert the sweep.
**Status:** fixed: requires human verification (filesystem deletion path)

## Verification

Run in the main checkout (`workflow.use_worktrees` is `false`; no isolated worktree was created):

- `cmake --build build/macos-player-nes --target installed_macos_host host_diagnostics --parallel 2` — pass
- `ctest --test-dir build/macos-player-nes --no-tests=error -R '^(host_diagnostics|diagnostics_evidence_contract)$' --output-on-failure` — 2/2 pass
- `python3 -B tests/installed-macos-host/test_diagnostics_evidence.py` — 132 tests, OK
- `./scripts/check-macos-player.sh --docs` — `product_documentation: result=pass`
- `ctest --test-dir build/macos-player-nes --no-tests=error -R '^native_diagnostics$' --output-on-failure` — pass (27 journeys, 33.0 s), after the final change

Info findings (IN-01 through IN-10) were not in scope and remain open in `18-REVIEW.md`.

---

_Fixed: 2026-12-10T21:52:00Z_
_Fixer: Claude (gsd-code-fixer)_
_Iteration: 2_

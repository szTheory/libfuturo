---
phase: 13-deterministic-nes-replay
reviewed: 2026-12-09T16:41:50Z
depth: standard
files_reviewed: 7
files_reviewed_list:
  - docs/native-macos-host.md
  - scripts/check-macos-player.sh
  - src/macos-host/LFHostApplication.m
  - tests/installed-macos-host/check-product-boundary.py
  - tests/installed-macos-host/replay_evidence.py
  - tests/installed-macos-host/test_replay_app_context.py
  - tests/installed-macos-host/test_replay_evidence.py
findings:
  critical: 0
  warning: 2
  info: 3
  total: 5
  necessity: 0
status: issues_found
---

# Phase 13: Code Review Report

**Reviewed:** 2026-12-09T16:41:50Z
**Depth:** standard
**Files Reviewed:** 7
**Status:** issues_found

## Summary

Refresh review of Phase 13 (`13-deterministic-nes-replay`) after the files covered
by the 2026-12-08 clean review changed. The diff since `6adb20c` is the Phase 14
correlated-replay work: new monotonic-ns `events`/`frames` capture, PNG
publishing/verification, bounded failure-bundle retention, and the ObjC replay
event emitter in `LFHostApplication.m`.

The event model is internally consistent: the session emits
`advance-started → input-received → input-sampled → core-advance-started →
audio-output → audio-submitted → advance-completed → frame-output →
invalidation-scheduled → render-*`, which matches the strict rank/predecessor
rules in `_validate_event_stream`. PNG parsing, privacy checks, symlink
rejection, and fail-closed boundary validation are sound. The Python contract
suite passes 55/55 locally; the native app/consumer paths were not rerun.

Two defects are reported: a cleanup regression in `write_replay_report` that
leaks the staging temp file (and an fd) on failure, and a contract mismatch where
1, 2, or 4–16 checkpoint scenarios are accepted by the schema and docs but can
never produce a report — the report path raises an unhandled
`frame-scenario-checkpoints` exception. Three minor diagnostics/doc
inconsistencies are also noted.

## Critical Issues

None.

## Warnings

### WR-01: `write_replay_report` leaks its staging temp file and fd on failure

**File:** `tests/installed-macos-host/replay_evidence.py:1143-1169`
**Category:** bug
**Issue:** The previous implementation closed `fd` and unlinked `temporary` in the
exception handler. The new handler only unlinks the destination and published
frames, so any failure after `tempfile.mkstemp` (line 1143) — `os.fchmod`,
`output.write`/`fsync` (e.g. disk full), `os.link` returning `EEXIST` on a
concurrent destination, or `os.unlink`/directory `fsync` — leaves a
`.replay-report.XXXXXX` file behind in the user's report directory. If the
exception occurs before `os.fdopen` takes ownership of `fd`, the descriptor is
also leaked. Reproduced locally by forcing `os.link` to raise: the directory
retained `.replay-report.dhwgkjv7` while the frames were correctly removed. The
stray file is `0600` and contains only facts/hashes, but it is unexpected state in
the chosen output directory and a regression from the previously correct cleanup.
**Fix:**
```python
    fd, temporary = tempfile.mkstemp(prefix=".replay-report.", dir=parent)
    try:
        os.fchmod(fd, 0o600)
        with os.fdopen(fd, "wb", closefd=True) as output:
            ...
        os.link(temporary, destination, follow_symlinks=False)
        published_report = True
    finally:
        try:
            os.unlink(temporary)
        except FileNotFoundError:
            pass
```
(or restore the old `except Exception:` branch that closed `fd` and unlinked
`temporary` before re-raising).

### WR-02: 1–16 checkpoint scenarios pass schema validation but crash the report path

**File:** `tests/installed-macos-host/replay_evidence.py:338-339`
**Category:** bug
**Issue:** `validate_definition` accepts `1 <= len(steps) <= MAX_SCENARIO_STEPS`
(16) (`replay_evidence.py:663`), and `docs/native-macos-host.md:280` documents
"1–16 checkpoints". But `_validate_frame_records` unconditionally raises
`frame-scenario-checkpoints` when `len(expected_advances) != MAX_FRAME_PAIRS`
(3). Because `validate_report` always calls `_validate_frame_records`, any
scenario that is not exactly three steps can never produce or verify a report:

- `scripts/check-macos-player.sh` `--replay --scenario` validates a 2-step
  scenario as valid and proceeds.
- The app capture only publishes `complete` for exactly 6 frames
  (`LFHostApplication.m` `publishNESReplayCaptureStatus`), so a non-3-step app
  run is downgraded to `incomplete`.
- `prepare_replay(...)` then calls `validate_report`, which raises
  `frame-scenario-checkpoints`. This is outside the `try/except` in
  `prepare_replay`, so the canonical `--replay` report-generation script exits
  with an unhandled Python traceback, writes no report, and `retain-failure`
  then prints `replay_diagnostics: status=refused stage=retention`.

Verified empirically: a 2-step definition passes `validate_definition`, then
`prepare_replay(..., capture_status="incomplete")` raises
`ValueError: frame-scenario-checkpoints`. The 2026-12-08 review's "clean" status
and `test_scenario_step_count_bounds_are_inclusive` only exercise
`validate_definition`, so this late failure is untested.
**Fix:** Align the three layers. Either (a) reject non-`MAX_FRAME_PAIRS`
scenarios up front (`validate_definition` requires exactly 3 steps, and/or
`run_replay` emits `replay_scenario: status=refused` for other counts), or
(b) make capture/report generic: bound `len(expected_advances) <= MAX_FRAME_PAIRS`,
use `len(expected_advances) * 2` for the complete-capture frame count, change the
app's fixed `6U` checks to `2U * steps.count`, and update the docs. Whichever is
chosen, a scenario the schema accepts must not reach an unhandled exception.

## Info

### IN-01: Docs say logs are "capped" at 128 KiB, but oversized logs drop the whole bundle

**File:** `docs/native-macos-host.md:246`, `tests/installed-macos-host/replay_evidence.py:1537`
**Category:** bug
**Issue:** The guide states the failure command "caps each log at 128 KiB". In
practice `_read_private_regular_file(..., MAX_DIAGNOSTIC_LOG_BYTES, ...)` raises
`diagnostic-log-too-large` when a raw log exceeds the limit, so
`write_failure_bundle` refuses the entire bundle and the CI step has nothing to
upload (`test_oversized_log_is_refused_without_publishing_a_partial_bundle`
encodes this refusal). A verbose consumer/app log on a real failure therefore
yields no diagnostics, contrary to the "caps" wording.
**Fix:** Either truncate to `MAX_DIAGNOSTIC_LOG_BYTES` before sanitizing and keep
the bundle, or reword the guide to say logs larger than 128 KiB cause the bundle
to be rejected.

### IN-02: `verify`/`compare` report `schema=1` for a schema-2 report

**File:** `tests/installed-macos-host/replay_evidence.py:1627,1644`
**Category:** bug
**Issue:** Both commands print `schema={SCHEMA_VERSION}` (1, the scenario
definition schema), while the report they validate uses
`REPORT_SCHEMA_VERSION` (2, as the docs state). The diagnostic is misleading.
**Fix:** Print `REPORT_SCHEMA_VERSION` (or label it `definition_schema=` /
`report_schema=`).

### IN-03: Consumer-skip runs emit a spurious "capture invalid" diagnostic

**File:** `scripts/check-macos-player.sh:737-758`
**Category:** bug
**Issue:** The report generator now inspects `replay-events.json` regardless of
`app_status`. When the consumer fails, the app is skipped and no event file is
written, so `os.lstat` raises `FileNotFoundError` and the script prints
`replay_capture: status=invalid reason=filenotfounderror`. That reads as a
corrupt capture when the capture was simply never attempted.
**Fix:** Only run the capture-inspection block (and emit the invalid diagnostic)
when the app actually ran (`app_status != 125` / not `app_skipped`), or
distinguish "absent" from "invalid".

---

_Reviewed: 2026-12-09T16:41:50Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_

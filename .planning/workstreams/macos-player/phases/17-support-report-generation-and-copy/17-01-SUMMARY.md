---
phase: 17-support-report-generation-and-copy
plan: 01
subsystem: diagnostics
tags: [support-report, diagnostics, timing, privacy, verifier, macos-host]

requires:
  - phase: 16-failure-path-evidence-capture
    provides: manifest/events/summary/failure bundle writer and stdlib verifier
provides:
  - versioned report.json/report.txt pair for capture and failure bundles
  - manifest report_schema marker and legacy acceptance
  - deterministic timing summary recomputed by the verifier
  - report-level privacy and size rejection
affects: [17-02 copy action, 17-03 hardening and docs, 19 product boundary]

actuals:
  tokens: 19497
  tasks: 3
  commits: 3

tech-stack:
  added: []
  patterns:
    - "Integer-microsecond timing formatting as a three-decimal string"
    - "Independent verifier recomputation of writer-persisted statistics"

key-files:
  created: []
  modified:
    - src/macos-host/LFHostDiagnostics.h
    - src/macos-host/LFHostDiagnostics.m
    - tests/installed-macos-host/diagnostics_evidence.py
    - tests/installed-macos-host/test_diagnostics_evidence.py
    - tests/installed-macos-host/LFHostDiagnosticsTests.m

key-decisions:
  - "Report timing metrics are serialized as three-decimal millisecond strings from integer microseconds, never JSON floats."
  - "p95 uses nearest rank ceil(95*n/100)-1 on ascending nanosecond samples; mean/max/p95 round half-up once to integer microseconds."
  - "The verifier independently recomputes timing, the 20-event tail, bounds, and identities rather than trusting the writer."
  - "A recording manifest may carry report_schema with no report; report files are written only at finalize."

patterns-established:
  - "Report pair: report.json is authoritative, report.txt is a 80-column reconstruction of the same facts."
  - "Fail closed: a report write failure reverts the bundle to an interrupted recording with no published report."

requirements-completed: [RPT-01, RPT-02, RPT-03, PRIV-03]

coverage:
  - id: D1
    description: "Every finalized capture and failure bundle carries report.json and report.txt with manifest report_schema 1"
    requirement: "RPT-01"
    verification:
      - kind: integration
        ref: "ctest -R host_diagnostics (host_diagnostics tests complete_with_frames, zero_frames, failure_basic)"
        status: pass
      - kind: unit
        ref: "tests/installed-macos-host/test_diagnostics_evidence.py#test_complete_zero_frames_report_pair_passes"
        status: pass
    human_judgment: false
  - id: D2
    description: "Deterministic timing summary: frame interval, advance duration, render latency, input-to-sample delay, dropped audio, frame total"
    requirement: "RPT-02"
    verification:
      - kind: integration
        ref: "ctest -R host_diagnostics (lf_test_report_timing, lf_test_report_tail, lf_test_failure_empty_report)"
        status: pass
      - kind: unit
        ref: "tests/installed-macos-host/test_diagnostics_evidence.py#test_report_timing_mismatch_rejected"
        status: pass
      - kind: unit
        ref: "tests/installed-macos-host/test_diagnostics_evidence.py#test_metric_value_must_be_three_decimal_string"
        status: pass
    human_judgment: false
  - id: D3
    description: "Versioned machine report parseable without the human text, independently verified"
    requirement: "RPT-03"
    verification:
      - kind: unit
        ref: "tests/installed-macos-host/test_diagnostics_evidence.py#test_wrong_report_schema_rejected"
        status: pass
      - kind: unit
        ref: "tests/installed-macos-host/test_diagnostics_evidence.py#test_report_non_tail_events_rejected"
        status: pass
    human_judgment: false
  - id: D4
    description: "Report content excludes paths, filenames, ROM/save bytes, credentials, and machine identifiers; legacy bundles remain valid"
    requirement: "PRIV-03"
    verification:
      - kind: unit
        ref: "tests/installed-macos-host/test_diagnostics_evidence.py#test_report_home_path_rejected"
        status: pass
      - kind: unit
        ref: "tests/installed-macos-host/test_diagnostics_evidence.py#test_report_json_raw_content_sentinel_rejected"
        status: pass
      - kind: unit
        ref: "tests/installed-macos-host/test_diagnostics_evidence.py#test_legacy_complete_without_report_passes"
        status: pass
    human_judgment: false

duration: not-measured
completed: 2026-12-10
status: complete
---

# Phase 17 Plan 01: Support Report Generation and Copy Summary

**Versioned report.json/report.txt pair generated at capture and failure finalize, with a deterministic timing summary and an independent stdlib verifier that recomputes every reported fact.**

## Performance

- **Duration:** not-measured (worktree executor; timestamps not captured at start)
- **Tasks:** 3
- **Files modified:** 5
- **Commits:** 3

## Accomplishments
- The single diagnostics writer now emits a versioned support-report pair beside the existing files for both capture and failure bundles, and the manifest carries `report_schema: 1`.
- The timing summary reports frame interval, advance duration, render latency, input-to-sample delay (mean/p95/max in three-decimal milliseconds), dropped-audio intervals, and frame total, computed once by the writer and independently recomputed by the verifier.
- The verifier accepts legacy bundles without the pair, rejects one-sided or schema-less report files, and re-scans both report files for paths, filenames, credentials, machine identifiers, and raw ROM/save sentinels before enforcing 512 KiB per-report and 16 MiB bundle bounds.

## Task Commits

1. **Task 1: Trace a zero-event capture report pair from the writer to the verifier** - `09c8a69` (feat)
2. **Task 2: Compute the deterministic timing summary and populate capture and failure reports** - `cce5013` (feat)
3. **Task 3: Prove backward compatibility and the privacy contract for the report pair** - `a41306b` (test)

## Files Created/Modified
- `src/macos-host/LFHostDiagnostics.h` - report-schema constants and report-pair contract documentation
- `src/macos-host/LFHostDiagnostics.m` - report.json/report.txt generation, manifest report_schema, deterministic timing
- `tests/installed-macos-host/diagnostics_evidence.py` - independent report document, timing, tail, bounds, legacy, privacy, and size validation
- `tests/installed-macos-host/test_diagnostics_evidence.py` - accept/reject fixtures for zero-event, one-event, timing, tampered, legacy, and privacy variants
- `tests/installed-macos-host/LFHostDiagnosticsTests.m` - writer-level report-pair, timing, tail, and mode assertions

## Decisions Made
- Timing values are three-decimal millisecond strings derived from integer microseconds so `NSJSONSerialization` and binary floating point cannot perturb a persisted fact; the verifier parses the same string back to integer microseconds.
- p95 uses nearest rank `ceil(95*n/100)-1`; mean uses `(sum_ns + 500*n)/(1000*n)`; p95/max use `(ns + 500)/1000`, all in integer arithmetic with one half-up rounding to microseconds.
- The verifier recomputes timing, event tail, bounds, and identities from the bundle's own events and rejects any disagreement, so a tampered or buggy report cannot pass.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Configured a host build against the existing installed package**
- **Found during:** Task 1 setup
- **Issue:** The worktree had no `build/macos-player-nes` directory, and a full NES SDK rebuild needs package acquisition; the plan's `<verify>` commands assume a configured tree.
- **Fix:** Configured `tests/installed-macos-host` in the worktree against the existing installed `macos-player-nes-prefix` package and fixtures from the main checkout, keeping all host sources from the worktree.
- **Files modified:** none tracked (build output is gitignored)
- **Verification:** baseline `ctest -R '^(host_diagnostics|diagnostics_evidence_contract)$'` passed before edits and after each task
- **Committed in:** n/a (environment setup)

**2. [Rule 1 - Bug] Implemented timing computation in Task 1 rather than deferring it**
- **Found during:** Task 1
- **Issue:** The plan's Task 1 text says the tracer uses a zero-sample timing shape and empty event list, but its own verifier requirement mandates that the report events equal the last ≤20 bundle events and that timing metrics be present. Those statements conflict.
- **Fix:** Implemented the full deterministic timing computation and event tail in Task 1 so the tracer's verifier requirement and the zero-event acceptance both hold; Task 2 then added failure reports, the independent recompute contract, and the one-sample/zero-sample/tail tests.
- **Files modified:** `src/macos-host/LFHostDiagnostics.m`, `tests/installed-macos-host/diagnostics_evidence.py`
- **Verification:** both target CTests pass on every task
- **Committed in:** `09c8a69`, strengthened in `cce5013`

**3. [Rule 1 - Bug] Made the zero-frame writer test a true zero-event bundle**
- **Found during:** Task 1
- **Issue:** `lf_test_zero_frames` appended one event while the plan requires a zero-event report with `events: []` and `No events were recorded.`
- **Fix:** Removed the single append so the fixture is a genuine zero-event, zero-frame capture; other writer tests still exercise non-empty event captures.
- **Files modified:** `tests/installed-macos-host/LFHostDiagnosticsTests.m`
- **Verification:** `host_diagnostics` passes with the empty-report assertions
- **Committed in:** `09c8a69`

---

**Total deviations:** 3 auto-fixed (2 bug, 1 blocking)
**Impact on plan:** No scope creep. The timing computation moved earlier only to satisfy the plan's own tracer verifier requirement; the report contract, schema, and privacy surface match the plan.

## Issues Encountered
- The verifier test that removes one report file needed a clean bundle directory per verification; `verify()` now clears the scratch root before writing, so one-sided and leakage fixtures are isolated.

## User Setup Required
None - no external service configuration required.

## Next Phase Readiness
- The report contract is in place for 17-02's clipboard copy (copy `report.txt` verbatim) and 17-03's hardening/docs.
- Target CTests `host_diagnostics` and `diagnostics_evidence_contract` pass on the worktree tree.

## Self-Check: PASSED

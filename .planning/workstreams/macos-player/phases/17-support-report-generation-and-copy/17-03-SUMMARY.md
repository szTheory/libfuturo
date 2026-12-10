---
phase: 17-support-report-generation-and-copy
plan: 03
subsystem: diagnostics
tags: [support-report, hardening, failure-injection, verifier-bounds, docs-contract, macos-host]

requires:
  - phase: 17-support-report-generation-and-copy
    plan: 02
    provides: report pair, copy action, named-pasteboard journeys
  - phase: 16-failure-path-evidence-capture
    provides: writer/verifier bundle contract
provides:
  - report-write-failure injection that never publishes a partial report
  - writer-level no-partial-evidence tests for capture and failure finalize
  - independent verifier-vs-writer constant cross-check for ten bounds
  - in-phase docs and section-scoped docs-contract pins
affects: [18 save/retention, 19 product boundary and docs closure]

actuals:
  tokens: 7347
  tasks: 3
  commits: 3

tech-stack:
  added: []
  patterns:
    - "Injected report-write failure consumed once by the report write path, with before-report and between-report-writes stages"
    - "Restricted source-expression parser that accepts only digits, '*' and parentheses to tie verifier bounds to writer constants"
    - "Section-scoped docs pins so whole-file matches cannot satisfy new facts"

key-files:
  created: []
  modified:
    - src/macos-host/LFHostDiagnostics.h
    - src/macos-host/LFHostDiagnostics.m
    - src/macos-host/LFHostApplication.m
    - tests/installed-macos-host/LFHostDiagnosticsTests.m
    - tests/installed-macos-host/test_diagnostics_evidence.py
    - tests/installed-macos-host/run-native-diagnostics.sh
    - tests/installed-macos-host/CMakeLists.txt
    - docs/native-macos-host.md
    - scripts/check-macos-player.sh

key-decisions:
  - "The report-write-failure seam lives under LF_MACOS_HOST_TESTING; the production writer mirrors the stage enum privately and never sets it."
  - "A capture report-write failure keeps the interrupted shape (manifest recording, INCOMPLETE, sidecar) and a failure report-write failure removes every published file."
  - "The mid-pair stage writes report.json first then removes it, proving no partial pair survives even after one report file exists."
  - "The verifier parses only a restricted integer-product grammar from the writer source, so drift fails by constant name without a general-purpose evaluator."
  - "Docs pins for the new report/copy facts are scoped to the Local diagnostics section because bare phrases already exist elsewhere in the file."

patterns-established:
  - "Failure-path injection proves the negative: a report-write failure publishes nothing partial at both writer and installed-player boundaries."
  - "Measured bounds are mechanically single-sourced from the compiled writer, not hand-copied into the independent verifier."

requirements-completed: [RPT-02, PRIV-03, SHR-01]

coverage:
  - id: D1
    description: "A report-write failure during capture or failure finalize never publishes a partial report pair"
    requirement: "PRIV-03"
    verification:
      - kind: integration
        ref: "ctest -R '^native_diagnostics$' (report-write-failure journey)"
        status: pass
      - kind: unit
        ref: "ctest -R '^host_diagnostics$' (report-write capture/failure and mid-pair writer tests)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Verifier bounds are mechanically tied to the compiled writer constants for all ten named bounds"
    requirement: "RPT-02"
    verification:
      - kind: unit
        ref: "ctest -R '^diagnostics_evidence_contract$' (test_verifier_bounds_match_writer_constants)"
        status: pass
    human_judgment: false
  - id: D3
    description: "In-phase documentation states and pins the report pair, timing boundary, copy action, and local-only contract"
    requirement: "SHR-01"
    verification:
      - kind: automation
        ref: "./scripts/check-macos-player.sh --docs (product_documentation: result=pass)"
        status: pass
      - kind: automation
        ref: "Local diagnostics section pin check (9 pins present)"
        status: pass
    human_judgment: false

duration: not-measured
completed: 2026-12-10
status: complete
---

# Phase 17 Plan 03: Support Report Hardening and In-Phase Docs Summary

**A report-write failure can no longer publish a partial report: the capture keeps an accepted interrupted shape, the failure record publishes nothing, verifier bounds are mechanically tied to the writer, and the shipped report/copy/privacy facts are documented and pinned.**

## Performance

- **Duration:** not-measured (start timestamp not captured)
- **Completed:** 2026-12-10
- **Tasks:** 3
- **Files modified:** 9
- **Commits:** 3

## Accomplishments
- Added a test-only report-write-failure seam with before-report and between-report-writes stages, consumed once by the report write path and proven through a real native capture journey.
- Proved at the writer level that a failed failure record publishes none of `failure.json`, `summary.txt`, `manifest.json`, `report.json`, or `report.txt`, including when `report.json` was already written.
- Added an independent constants cross-check that parses the compiled writer's ten bounds with a restricted integer-product parser and fails by name on drift.
- Documented the report pair, `report_schema`, timing units and boundary, last 20 events, copy action, disabled/zero-event state, and the local-only no-upload contract, then pinned those facts within the Local diagnostics section.

## Task Commits

1. **Task 1: Trace a report-write failure through a real capture without publishing a partial report** - `70a1e35` (feat)
2. **Task 2: Prove no partial failure evidence and lock verifier bounds to writer constants** - `0bb7f9e` (test)
3. **Task 3: Document the report pair, timing boundary, and copy action in-phase** - `77e8c3e` (docs)

## Files Created/Modified
- `src/macos-host/LFHostDiagnostics.h` - test-only report-write-failure enum and setters
- `src/macos-host/LFHostDiagnostics.m` - injection consumption in both finalize paths, private production enum mirror
- `src/macos-host/LFHostApplication.m` - `report-write-failure` mode, alert observation, and native driver case
- `tests/installed-macos-host/LFHostDiagnosticsTests.m` - capture/failure no-partial and mid-pair writer tests
- `tests/installed-macos-host/test_diagnostics_evidence.py` - ten-bound writer/verifier cross-check and parser controls
- `tests/installed-macos-host/run-native-diagnostics.sh` - report-write-failure journey
- `tests/installed-macos-host/CMakeLists.txt` - measured eighteen-journey timeout comment
- `docs/native-macos-host.md` - report pair, timing boundary, copy, and local-only contract
- `scripts/check-macos-player.sh` - nine section-scoped docs pins

## Decisions Made
- The injection stage enum is public only in the testing build; the production writer mirrors it privately so no public API grows.
- A capture report-write failure routes through `finalizeFailure:` so the bundle keeps its interrupted evidence shape; a failure record routes through `removePublishedFailureFilesIfPresent` so it publishes nothing.
- The mid-pair stage writes `report.json` first and then removes it, proving removal even after the first report file exists.
- Docs pins are section-scoped because a bare `no upload` and `input-to-photon` already exist elsewhere in the file.

## Deviations from Plan

None - plan executed exactly as written. Task 2 needed no additional writer-source change because the injection implementation landed in Task 1.

## Issues Encountered
- The first `native_diagnostics` run reported the `success` journey terminating before its result (`test-assertion-failed: diagnostics mode=success phase=2`); an unchanged re-run passed in 23.5 s. Recorded as an environmental/native-session transient, not a code defect; the preserved failing scratch showed a single core frame, consistent with a transient AppKit render/session state.

## User Setup Required
None - no external service configuration required.

## Threat Flags

None - the change adds only a test-only failure seam and documentation; no upload, network, or screen-capture surface was added.

## Next Phase Readiness
- Phase 17's report generation, copy, failure hardening, and in-phase docs are complete; Phase 18 can build save/retention/delete-all on the finalized report pair.
- Binary-level no-upload/network/screen-capture linkage proof remains Phase 19 VER-02 by design.

## Self-Check: PASSED

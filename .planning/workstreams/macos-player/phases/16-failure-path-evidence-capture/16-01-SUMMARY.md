---
phase: 16-failure-path-evidence-capture
plan: 01
subsystem: diagnostics
tags: [macos-host, diagnostics, failure-evidence, verifier, last-n-ring]

# Dependency graph
requires:
  - phase: 15
    provides: v1.5 diagnostics writer (manifest/summary/events/frames) and stdlib bundle verifier
provides:
  - failure-kind initializer and finalize API on LFHostDiagnostics
  - manifest kind field with capture and failure values
  - fixed-schema failure.json carrying stage, error chain, identity/profile, optional digest-only content, and events
  - last-32 failure event ring and fail-closed path/filename message redaction
  - verifier failure branch plus accept/reject regression coverage
affects: [16-02, 16-03, phase-17]

# Actuals (#2632) — same estimateTokens scale (chars/4 over the realized diff).
actuals:
  tokens: 16160
  tasks: 3
  commits: 3

plan_head_before: 87a85fdd06588f3a6f9c44dfa9015d297a59fb57
plan_head_after: fae3c7757b9f26f13f13dc5dc1db1abaa8eb538f

tech-stack:
  added: []
  patterns:
    - "Last-N failure event ring nearest the fault (failure-only; capture keeps first-N)"
    - "Fail-closed path-token message redaction that keeps the codes"
    - "Kind-branched bundle verifier with independent privacy re-scan"

key-files:
  created: []
  modified:
    - src/macos-host/LFHostDiagnostics.h
    - src/macos-host/LFHostDiagnostics.m
    - tests/installed-macos-host/diagnostics_evidence.py
    - tests/installed-macos-host/test_diagnostics_evidence.py
    - tests/installed-macos-host/LFHostDiagnosticsTests.m

key-decisions:
  - "Failure bundles create the same timestamped directory but write no events.jsonl, INCOMPLETE, or frames, and start inactive until finalize"
  - "Manifest kind is always written; content is required for capture and optional for failure (digest-only, never a path)"
  - "Failure events are capped at the last 32 and validated for exact keys, strictly increasing seq, and non-decreasing monotonic time"
  - "A core message is stored only when lf_diag_message_is_path_free accepts it; ambiguity omits the message and keeps stage/codes"
  - "The verifier re-scans failure.json and the failure summary independently rather than trusting the writer"

requirements-completed: [FAIL-01]

coverage:
  - id: D1
    description: "Failure bundle contract: manifest kind, fixed-schema failure.json, failure summary, and atomic finalize"
    requirement: FAIL-01
    verification:
      - kind: unit
        ref: "tests/installed-macos-host/LFHostDiagnosticsTests.m#lf_test_failure_basic"
        status: pass
      - kind: unit
        ref: "tests/installed-macos-host/test_diagnostics_evidence.py#test_failure_bundle_passes"
        status: pass
    human_judgment: false
  - id: D2
    description: "Last-N event retention and fail-closed path/filename redaction"
    requirement: FAIL-01
    verification:
      - kind: unit
        ref: "tests/installed-macos-host/LFHostDiagnosticsTests.m#lf_test_failure_ring"
        status: pass
      - kind: unit
        ref: "tests/installed-macos-host/LFHostDiagnosticsTests.m#lf_test_failure_message_redaction"
        status: pass
    human_judgment: false
  - id: D3
    description: "Capture route preserved with manifest kind capture across complete, zero-frame, recording, and write-failure"
    requirement: FAIL-01
    verification:
      - kind: unit
        ref: "tests/installed-macos-host/LFHostDiagnosticsTests.m#lf_test_complete_with_frames"
        status: pass
      - kind: unit
        ref: "ctest -R diagnostics_evidence_contract"
        status: pass
    human_judgment: false
  - id: D4
    description: "Verifier rejects missing stage/error, over-32 events, oversized records/bundles, one-sided content, and unknown kind"
    requirement: FAIL-01
    verification:
      - kind: unit
        ref: "tests/installed-macos-host/test_diagnostics_evidence.py#test_failure_event_count_bound"
        status: pass
    human_judgment: false

duration: 7 min
completed: 2026-12-10
status: complete
---

# Phase 16 Plan 01: Failure-Path Evidence Capture Summary

**Session-independent failure bundles through the existing diagnostics writer: manifest kind, fixed-schema failure.json, last-32 event ring, fail-closed message redaction, and a kind-branched verifier.**

## Performance

- **Duration:** 7 min
- **Started:** 2026-12-10T04:50:25Z
- **Completed:** 2026-12-10T04:57:05Z
- **Tasks:** 3
- **Files modified:** 5

## Accomplishments

- Added `initWithFailureRootURL:...` and `finalizeFailureWithEvents:error:` to `LFHostDiagnostics`, producing a bounded, path-free failure bundle with no playback session.
- Added manifest `kind` (`capture`/`failure`); capture keeps its v1.5 events/frames/summary contract unchanged.
- Wrote the fixed-schema `failure.json` (schema_version, kind, stage, stage_description, error code/underlying/core status, profile, app, optional digest-only content, optional path-free message, events) plus an 80-column failure summary.
- Enforced a last-32-event ring for failures, exact event keys, strictly increasing sequence, and non-decreasing monotonic time.
- Implemented `lf_diag_message_is_path_free` (slash, backslash, tilde, URL, percent-encoded separators, `..`, dotted filename/extension tokens) and drop messages fail-closed.
- Extended the stdlib verifier with a failure branch that validates the exact file set, key sets, stage tokens, positive codes, optional content pair, optional message, and event order, re-scanning `failure.json` and the summary for privacy.

## Task Commits

Each task was committed atomically:

1. **Task 1: Failure-kind bundle and verifier branch** - `e205333` (feat)
2. **Task 2: Last-N ring and path-token redaction** - `80c3990` (feat)
3. **Task 3: Capture-kind regression assertions** - `fae3c77` (test)

**Plan metadata:** this SUMMARY commit.

## Files Created/Modified

- `src/macos-host/LFHostDiagnostics.h` - Failure initializer/finalize declarations, stage token exports, ring doc note.
- `src/macos-host/LFHostDiagnostics.m` - Failure initializer, ring, redaction, failure.json/summary writer, manifest kind.
- `tests/installed-macos-host/diagnostics_evidence.py` - Kind branch, failure validation, failure summary validation, privacy re-scan.
- `tests/installed-macos-host/test_diagnostics_evidence.py` - Failure accept/reject fixtures and bounds.
- `tests/installed-macos-host/LFHostDiagnosticsTests.m` - Writer-level failure, ring, redaction, reject, and capture-kind assertions.

## Decisions Made

- Failure bundle creation shares the private timestamped-directory helper but skips sidecar/INCOMPLETE/frames and stays inactive until finalize.
- Content identity is optional and digest-only; the required `contentKind` is written only when the digest pair is present.
- The last-N ring is failure-only; the v1.5 capture writer's first-N behavior and summary/frame rules are untouched.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Verified in a fresh worktree build rather than the shared build**
- **Found during:** Task 1 verification
- **Issue:** The worktree had no `build/macos-player-nes`, and the shared build directory is configured against the main checkout, so building it would verify the wrong tree.
- **Fix:** Configured `tests/installed-macos-host` into the worktree build dir against the existing installed prefix and ran the plan's exact `ctest` filter there.
- **Files modified:** none (build output only; ignored).
- **Verification:** `ctest -R '^(host_diagnostics|diagnostics_evidence_contract)$'` -> 2/2 passed.
- **Committed in:** n/a (verification setup).

**2. [Rule 2 - Missing Critical] Added the writer-level failure fixture in Task 1**
- **Found during:** Task 1
- **Issue:** The plan's Task 1 file list omitted `LFHostDiagnosticsTests.m`, but the tracer `<done>` calls for a bundle written end-to-end by the writer.
- **Fix:** Authored the writer-level failure test and committed it with Task 2/3 (where the plan lists that file), keeping the Task 1 commit scoped to its declared files.
- **Files modified:** `tests/installed-macos-host/LFHostDiagnosticsTests.m`
- **Verification:** `host_diagnostics` passes with the failure fixtures.
- **Committed in:** `80c3990`, `fae3c77`

---

**Total deviations:** 2 auto-fixed (1 blocking verification setup, 1 missing critical coverage).
**Impact on plan:** No scope creep, no dependency, no build topology change. The failure route is additive and the capture contract is unchanged.

## Issues Encountered

None affecting the outcome.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- The failure writer API and verifier branch are ready for 16-02 to integrate the open-failure path and alert flow.
- FAIL-01 remains shared with 16-02; the orchestrator's post-merge pass settles requirement completion once both plans land.

## Self-Check

Verification commands and results:

- `cmake --build build/macos-player-nes --target host_diagnostics --parallel 4` -> built.
- `ctest --test-dir build/macos-player-nes -R '^(host_diagnostics|diagnostics_evidence_contract)$' --output-on-failure` -> 2/2 passed.
- `host_diagnostics` -> `result=pass`.
- `grep -v '^#' src/macos-host/LFHostDiagnostics.m | grep -c 'kLFDiagFailureMaxEvents = 32U'` -> 1.

## Self-Check: PASSED

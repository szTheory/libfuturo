---
phase: quick-261104-cop
plan: "01"
subsystem: verification
tags: [macos, canonical-check, installed-consumer, evidence]
requires: []
provides:
  - One complete outside-sandbox canonical run with retained root and nested installed-host evidence.
  - Evidence-limited reconciliation of the AJD and BJ7 full-route findings.
affects: [installed-macos-host, quick-task-records]
actuals:
  tokens: 99952
  tasks: 1
  commits: 1
plan_head_before: 23299cc4bc285fc74fef59cf8d2c6144847d2c06
plan_head_after: dac5d3a7b74fbb5ae78a75f612969c3049f9a8e7
tech-stack:
  added: []
  patterns: [run-bound-verification-evidence]
key-files:
  created:
    - .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/canonical-check.log
    - .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/canonical-check.exit
    - .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/evidence/
  modified:
    - .planning/quick/261104-ajd-validate-and-reject-unsupported-or-misma/261104-ajd-SUMMARY.md
    - .planning/quick/261104-ajd-validate-and-reject-unsupported-or-misma/261104-ajd-VERIFICATION.md
    - .planning/quick/261104-bj7-increase-the-outer-relocated-macos-host-/261104-bj7-SUMMARY.md
    - .planning/quick/261104-bj7-increase-the-outer-relocated-macos-host-/261104-bj7-VERIFICATION.md
    - .planning/STATE.md
key-decisions:
  - "Run the existing canonical command once outside the confirmed workspace-sandbox AVFAudio boundary, without changing source or timeout settings."
  - "Close only full-route and established-output gaps supported by fresh evidence; keep metadata failure injection and live signal cancellation open."
patterns-established:
  - "Bind retained consumer reports to their run IDs, root result references, hashes, and process facts."
requirements-completed: []
coverage:
  - id: D1
    description: "One captured outside-sandbox canonical run passes the root route and complete installed macOS host route."
    verification:
      - kind: integration
        ref: ".planning/quick/261104-cop-run-one-full-canonical-check-outside-the/261104-cop-VERIFICATION.md#installed-host-route"
        status: pass
    human_judgment: false
  - id: D2
    description: "Prior full-route records are reconciled while branch-specific gaps and Phase 9's external stop remain intact."
    verification:
      - kind: other
        ref: ".planning/quick/261104-cop-run-one-full-canonical-check-outside-the/261104-cop-VERIFICATION.md#record-reconciliation"
        status: pass
    human_judgment: false
duration: "about 24 minutes"
completed: 2026-11-04
status: complete
---

# Quick 261104-cop Summary

**One outside-sandbox canonical run passed 30 root CTests, 35 required results, and all 12 relocated macOS-host tests.**

## Accomplishments

- Ran `./scripts/check.sh` exactly once through `/bin/bash` outside the workspace sandbox. It exited `0`; no retry, source edit, hosted CI, or sibling-repository operation occurred.
- Preserved the complete stdout/stderr log, shell exit status, root manifests and test reports, both run-referenced relocation reports, and the full `gg2LWQ` host-artifact directory. The evidence manifest records 32 SHA-256 identities.
- Verified that the root required-result row points to the `gg2LWQ` installed-host report and that this report's ID matches its nested JUnit, inventory, log, and process facts. The separate root `Vx8RPW` verification identity matches its save/restart report.
- Reconciled only completed full-route coverage in [AJD](../261104-ajd-validate-and-reject-unsupported-or-misma/261104-ajd-SUMMARY.md) and [BJ7](../261104-bj7-increase-the-outer-relocated-macos-host-/261104-bj7-SUMMARY.md). Both remain `Gaps` because behavior-specific evidence is still missing.
- Kept Phase 9's external receipt and notice gate unchanged.

## Verification and Limits

The root suite passed 30/30 CTests and the required-result validator passed 35/35. The relocated host passed `host_tracer`, `host_content`, `host_input`, `host_input_session`, `host_timing`, `host_display`, `host_audio`, `native_window_smoke`, `native_smoke_cleanup_controls`, `native_smoke_protocol_controls`, `native_open_retry`, and `native_lifecycle`.

The live system-path marker reported the expected S16 mono 48 kHz source, 48 kHz/two-channel output, a playback completion, and orderly player/engine stop. This is system-output evidence; it does not prove physical audibility.

Metadata mismatch/failure cleanup and live `run_bounded` signal-cancellation paths were not exercised by this normal route. The earlier AVFAudio aborts remain historical evidence. The outside-sandbox process check found both recorded CTest PIDs and all named native test/app processes absent; the smoke reported the native window closed and scratch removed. No process termination was needed, and the protected checkout/build paths remained accessible at their original modes.

## Task Commit

- Evidence and prior-record reconciliation: `dac5d3a` (`docs(quick-261104-cop): retain full canonical route evidence`).
- The final summary, verification report, and STATE continuity are recorded in the metadata commit.

## Deviations from Plan

None. Runtime evidence was read-only after the single planned canonical run; copied evidence was hash-checked against the run outputs.

## Scope

No source, test, CI, dependency, Phase 9, or external project changes were made. The pre-existing `.DS_Store`, `.planning/research/.cache/`, `docs/coordination/`, and `macos-host-evidence-controls/` paths were left untouched.

## Self-Check

PASSED — the canonical log, exit, evidence tree, summary, verification report, and both reconciled records exist. Evidence commit `dac5d3a` is reachable from HEAD; the Quick row and continuity update are staged for the final records commit.

---
*Quick task: 261104-cop*
*Recorded: 2026-11-04*

---
gsd_state_version: "1.0"
milestone: v2.4
milestone_name: Browser Host Reliability Closeout
current_phase: 13
current_plan: Not started
status: completed
stopped_at: Phase 13 complete — all phases complete
last_updated: "2026-11-23T06:40:17.544Z"
last_activity: 2026-11-23
last_activity_desc: Phase 13 complete
state_head: f87a19a2fd1fe108d8a688f35fa3ec10d81ec255
progress:
  total_phases: 1
  completed_phases: 1
  total_plans: 2
  completed_plans: 2
  percent: 100
---

# Project State

## Project Reference

See the [project](../../PROJECT.md), [rolling product roadmap](../../PRODUCT-ROADMAP.md), [v2.4 requirements](REQUIREMENTS.md), [browser-host roadmap](ROADMAP.md), [v2.4 research](research/v2.4-browser-host-reliability/SUMMARY.md), and [v2.3 audit](milestones/v2.3-MILESTONE-AUDIT.md).

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** Phase 13 is complete and verified. The v2.4 audit found no requirement or flow gaps and records one inherited, non-blocking process-lifetime risk for a closeout decision.

## Current Position

Phase: 13
Current Plan: Not started
Total Plans in Phase: 2
Progress: 2/2 plans complete ([██████████] 100%)
Plan: Phase 13 — Qualification Cleanup and Process Exit; goal verification passed 4/4
Status: Phase complete; v2.4 milestone audit records T-11-13 as non-blocking tech debt
Last activity: 2026-11-23 — Phase 13 passed goal verification; v2.4 integration audit found no wiring gaps

## Performance Metrics

**Velocity:** 10 unique plans completed. End-to-end execution time and trend were not measured.

| Phase | Plans | Verification | Validation |
|-------|-------|--------------|------------|
| 10 | 2/2 | Passed 4/4 | Nyquist compliant |
| 11 | 6/6 | Passed 8/8 | Nyquist compliant |
| 12 | 1/1 | Passed 15/15 | Nyquist compliant |
| 12.1 | 1/1 | Passed 3/3 | Nyquist compliant |
| 13 | 2/2 | Passed 4/4 | Nyquist compliant |
**Per-Plan Metrics:**

| Plan | Duration | Tasks | Files |
|------|----------|-------|-------|
| Phase 13 P01 | 20min | 2 tasks | 3 files |
| Phase 13 P02 | 62min | 2 tasks | 4 files |

## Accumulated Context

### Decisions

- The player uses Muhtari v0.10.0/API 7 `muhtari-ntsc-v1` and `muhtari-ntsc-joystick-default`; evidence is limited to generated A78 content and the selected NTSC profile.
- API 7 native Mac and API 8 Linux results are separate source trees/routes; never describe them as one paired same-tree run.
- Preserve the v2.2 Firefox one-attempt stop. Keep hosted exact-source binding pending until a matching source, ref, workflow, and artifact identity exists.
- Verification defaults are recorded in [WORKFLOW.md](../../WORKFLOW.md): automate useful checks, avoid duplicate human UAT, preflight cheaply, assess CI timings, and name/clean only task-owned Docker resources.
- v2.4 covers cleanup when evidence preservation fails, cleanup of every temporary input owned by a run, and separate Docker CLI exit and log completeness evidence. Phase 13 starts with focused local checks.
- [Phase 13]: Normal and EXIT Mac cleanup share one idempotent finalizer; cleanup evidence uses lstat so dangling symlinks are not reported as removed.
- [Phase 13]: A started Docker invocation with incomplete lifecycle evidence publishes `failed` even if the worker wrote `not-run`; prelaunch `not-run` remains `not-run` and the earlier failure stage is preserved.

### Pending Todos

- Decide whether to complete v2.4 while carrying T-11-13 as medium, non-blocking tech debt, or add a bounded phase to investigate further mitigation.
- Keep hosted exact-source binding pending until the exact source/ref/workflow/artifact gate can be established.
- WR-01 and WR-02 are closed by Phase 13. T-11-13 remains open: after bounded TERM/KILL and close waiting, the report fails closed if direct Docker CLI exit/close cannot be observed, but it cannot prove the OS retired that process.
- Keep the previous full-check failure with its macOS product-bundle owner; do not repair or rerun it from browser-host scope.

### Blockers/Concerns

- No blocking v2.3 requirement or integration gap remains.
- The previous full `scripts/check.sh` run failed 89/90 CTests at the installed macOS bundle license-notice boundary, outside browser-host scope; it was not rerun here.
- Phase 13 closes WR-01 and WR-02. T-11-13 remains medium and non-blocking: the supervisor sends bounded TERM/KILL and fails closed when exit/close is unobserved, but cannot prove the OS retired the direct child in that exceptional case.
- The native Mac report records mock-Keychain mode only; it does not establish OS-dialog state or system-Keychain isolation. No Keychain reset or permission change occurred.
- The worktree remains mixed across workstreams. v2.3 planning and phase evidence are preserved in the milestone archive; unrelated source and planning changes remain untouched. Do not reset, checkout, discard, or broadly clean the worktree.

## Session Continuity

Last session: 2026-11-23T06:53:59Z
Stopped at: v2.4 milestone audit completed with status `tech_debt`; closeout choice is pending.
Resume file: .planning/workstreams/browser-host/milestones/v2.4-MILESTONE-AUDIT.md
**Next actor:** Maintainer chooses whether to close v2.4 carrying T-11-13 or add another mitigation phase.
**Clear to clear context:** No. Phase 13 and its verification are durable; the v2.4 debt/closure decision is not yet recorded.

## Operator Next Steps

- If accepting the bounded non-blocking debt and closing v2.4, run `$gsd-complete-milestone v2.4 --ws browser-host`.
- If requiring additional T-11-13 mitigation, run `$gsd-phase --insert 13 "Investigate Docker CLI process retirement after bounded wait" --ws browser-host`.

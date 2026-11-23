---
gsd_state_version: "1.0"
milestone: v2.4
milestone_name: Browser Host Reliability Closeout
status: Awaiting next milestone
stopped_at: Phase 13 complete — all phases complete
last_updated: "2026-11-23T11:09:30.559Z"
last_activity: 2026-11-23
last_activity_desc: Milestone v2.4 completed and archived
state_head: eb9d5c092377dbb5ca85939b58fa15c28bfb0bd9
progress:
  total_phases: 1
  completed_phases: 1
  total_plans: 2
  completed_plans: 2
  percent: 100
current_phase: 13
---

# Project State

## Project Reference

See the [project](../../PROJECT.md), [rolling product roadmap](../../PRODUCT-ROADMAP.md), [v2.4 requirements archive](milestones/v2.4-REQUIREMENTS.md), [browser-host roadmap](ROADMAP.md), [v2.4 roadmap archive](milestones/v2.4-ROADMAP.md), and [v2.4 audit](milestones/v2.4-MILESTONE-AUDIT.md).

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** v2.4 is complete and archived. The selected closeout carries T-11-13 forward as medium, non-blocking debt; no blocking requirement or integration gaps remain.

## Current Position

Milestone: v2.4 complete and archived
Phase 13: 2/2 plans complete; verification passed 4/4 truths
Status: Awaiting a new portfolio trigger before selecting another milestone
Last activity: 2026-11-23 — Milestone v2.4 completed and archived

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

### Open Items

- T-11-13 remains medium and non-blocking by the accepted v2.4 closeout. Reassess only if new evidence or a practical mitigation changes the risk.
- Keep hosted exact-source binding pending until the exact source/ref/workflow/artifact gate can be established.
- Keep the previous full-check failure with its macOS product-bundle owner; do not repair or rerun it from browser-host scope.

### Blockers/Concerns

- No blocking v2.4 requirement or integration gap remains.
- The previous full `scripts/check.sh` run reached 89/90 CTests and failed at the installed macOS bundle license-notice boundary, outside browser-host scope; it was not rerun here.
- Phase 13 closes WR-01 and WR-02. T-11-13 remains medium and non-blocking: the supervisor sends bounded TERM/KILL and fails closed when exit/close is unobserved, but cannot prove the OS retired the direct child in that exceptional case.
- The native Mac report records mock-Keychain mode only; it does not establish OS-dialog state or system-Keychain isolation. No Keychain reset or permission change occurred.
- The worktree remains mixed across workstreams. v2.3 planning and phase evidence are preserved in the milestone archive; unrelated source and planning changes remain untouched. Do not reset, checkout, discard, or broadly clean the worktree.

## Session Continuity

Last session: 2026-11-23 — v2.4 archived with T-11-13 carried as accepted non-blocking debt.
Stopped at: Milestone v2.4 complete; no unblocked successor is selected while the Linux desktop and exact-source gates remain unavailable.
Resume file: .planning/workstreams/browser-host/milestones/v2.4-MILESTONE-AUDIT.md
**Next actor:** No user action is needed now. Reassess portfolio priority when a documented target or source/ref gate changes.
**Clear to clear context:** Yes. Phase implementation, verification, audit, accepted debt, and archive are recorded in the milestone files and commit; the mixed shared worktree remains preserved.

## Operator Next Steps

- When a target or source/ref gate changes, run `$gsd-new-milestone --ws browser-host` to rank the full portfolio and define the next milestone.

---
gsd_state_version: "1.0"
milestone: v2.3
milestone_name: Mac Browser Player
current_phase: 11
current_phase_name: Mac Browser Player and Qualification
current_plan: 4
status: verifying
stopped_at: Completed 11-04-PLAN.md
last_updated: "2026-11-21T14:04:40.323Z"
last_activity: 2026-11-21
last_activity_desc: Plan 11-03 pinned Chrome smoke and strict evidence checks passed; final native/API 8 qualification remains in Plan 11-04.
state_head: 85f95a3082d8ebe02a21f447023b539e8ecc3a0d
progress:
  total_phases: 2
  completed_phases: 1
  total_plans: 6
  completed_plans: 6
  percent: 50
---

# Project State

## Project Reference

See the [project](../../PROJECT.md), [rolling product roadmap](../../PRODUCT-ROADMAP.md), [v2.3 context](milestones/v2.3-MILESTONE-CONTEXT.md), [research synthesis](research/v2.3-chrome-macos-player/SUMMARY.md), [requirements](REQUIREMENTS.md), and [roadmap](ROADMAP.md).

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** Phase 11 — Mac Browser Player and Qualification

## Current Position

Phase: 11 — Mac Browser Player and Qualification
Current Plan: 4
Total Plans in Phase: 4
Plan: 11-04 — Documentation and final regressions
Status: Phase complete — ready for verification
Last activity: 2026-11-21 — Plan 11-03 pinned Chrome smoke and strict evidence checks passed; full qualification remains pending.

Progress: [█████░░░░░] 50%

## Performance Metrics

**Velocity:** Three v2.3 plans completed. Overall execution duration and trend remain unmeasured.

| Phase | Completed plans | Duration |
|-------|-----------------|----------|
| 10 | 2/2 | Complete |
| 11 | 3/4 | In progress |
**Per-Plan Metrics:**

| Plan | Duration | Tasks | Files |
|------|----------|-------|-------|
| Phase 11 P01 | 15min | 2 tasks | 8 files |
| Phase 11 P02 | not recorded | 2 tasks | 3 files |
| Phase 11 P03 | 32min | 2 tasks | 7 files |
| Phase 11 P04 | 41m | 2 tasks | 7 files |

## Accumulated Context

### Decisions

- The portfolio review selected the Mac browser player first. A profile-aware Linux desktop player is the next candidate when its target and proof are actionable. See the [rolling product roadmap](../../PRODUCT-ROADMAP.md).
- The player uses exact Muhtari v0.10.0/API 7 `muhtari-ntsc-v1` and `muhtari-ntsc-joystick-default` for standard A78 two-button controls, Reset and Select. Selected files stay local and in session memory. The evidence covers one NTSC profile and generated A78 content.
- Phase 10 gates Phase 11 with the pinned Emscripten build, distinct API 7 package identity, installation relocation and public consumer execution. Phase 11 needs its own visible pinned Chrome for Testing run on native macOS arm64, plus the full separate API 8 Linux/amd64 Chrome regression.
- [Phase 11]: Built through the exact relocated Muhtari v0.10.0/API 7 public package tuple and kept the browser frame bridge bounded.
- [Phase 11]: Kept fixture generation and browser report validation in the harness, outside shipped player assets.
- [Phase 11]: A failed destroy keeps fixed refusal feedback visible and prevents retry until cleanup succeeds.
- [Phase 11]: Kept smoke as diagnostic evidence; the full unfiltered macOS and API 8 routes remain in Plan 11-04.
- [Phase 11]: Required all five ordered smoke outcomes, including picker admission retry.
- [Phase 11]: Record measured served-body digests before the smoke early return.
- [Phase 11]: Keep API 7 native Mac evidence and API 8 Linux regression results in separate rows and reports.
- [Phase 11]: Keep hosted qualification pending until exact tested source, authorized ref, workflow, and artifact binding exists.
- [Phase 11]: Verify the pinned browser is frontmost before issuing the real browser-zoom shortcut.

### Pending Todos

None for this milestone beyond the roadmap.

### Blockers/Concerns

- Phase 10 passed its canonical local API 7 and API 8 route on the preserved synthetic worktree snapshot. The API 8 Linux/amd64 eight-scenario regression passed; hosted CI remains pending because this snapshot has no authorized remote ref binding. See [Phase 10 verification](phases/10-api-7-web-package-and-relocated-consumer/10-VERIFICATION.md) and [route evidence](phases/10-api-7-web-package-and-relocated-consumer/evidence/10-final-route.md).
- The broad browser `*.test.mjs` diagnostic remains incomplete: it recorded 386 passes, one unrelated native-route digest mismatch for the existing dirty `scripts/check.sh`, and a lifecycle route canceled after about 90 seconds. The focused Phase 10 checks and canonical browser route passed; preserve the unrelated worktree failure and do not count the canceled test as passing.
- The API 8 one-button diagnostic demo remains a separate weaker promise and is not substituted for API 7. The API 7 gate passed, so Phase 11 is unblocked.
- Hosted CI acceptance needs exact tested source, authorized ref, workflow and artifact identity. Treat absent binding as pending and continue the local route.
- Phase 11 pins full Chrome for Testing 158.0.8127.36 / revision 1727472 for mac-arm64, archive SHA-256 `b86d3b393def1f87d369b022abff0a51acb015d6fcb79ddfd1c379c9d72fbbe2`. The route must recheck the digest at download and use a temporary browser profile with generated fixtures.
- Plan 11-01's isolated browser smoke observed the expected generated frame and PCM, but its wrapper exits 1 because the runner emits five scenarios while the strict smoke validator expects four. Plan 11-03 owns reconciliation and a passing strict smoke rerun; keep the smoke preflight unqualified until then.

## Historical Browser Evidence

- v2.1 passed all eight API 8 NTSC/PAL scenarios in pinned Linux/amd64 Chrome at its recorded source. See the [v2.1 audit](milestones/v2.1-MILESTONE-AUDIT.md).
- v2.2 Phase 8 stopped at the trusted-input assertion on its single Firefox attempt. A harness ordering correction passed local checks, Firefox was not rerun, HOST-10/VERIFY-05 remain unqualified, and Phase 9 was not started. This history is independent of v2.3. See the [archived state](milestones/v2.2-STATE.md) and [Phase 8 summary](milestones/v2.2-phases/08-firefox-consumer-and-scenario-parity/08-01-SUMMARY.md).

## Session Continuity

Last session: 2026-11-21T14:04:40.136Z

Milestone setup: v2.3 scope and research are saved; Phase 10 package and separate API 7/API 8 local route passed. Phase 11 context, research, UI contract, patterns, four plans, coverage map and independent plan review are saved. Hosted CI remains pending.
Stopped at: Completed 11-04-PLAN.md
Resume file: None
**Next actor:** The phase orchestrator runs the independent adversarial, code, UI, security and verification reviews, then the v2.3 audit. No maintainer action is needed.
**Next command:** $gsd-verify-work 11 --ws browser-host (after the orchestrator's independent reviews)
**Clear to clear context:** No. Phase 11 reviews and verification, the v2.3 milestone audit, cross-workstream roadmap refresh, and milestone close remain outstanding.

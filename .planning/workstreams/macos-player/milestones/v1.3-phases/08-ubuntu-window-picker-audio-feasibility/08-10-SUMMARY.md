---
phase: 08-ubuntu-window-picker-audio-feasibility
plan: "08-10"
subsystem: infra
tags: [ubuntu, ssm, dcv, sdl, audio, evidence]

requires:
  - phase: 08-09
    provides: "D8-13 authorization and the fixed Phase 8 attempt route"
provides:
  - "One fresh-gated, parameter-free SSM attempt-5 send and bounded readback"
  - "Sanitized attempt-5 evidence bound to the operation review used at dispatch"
affects: [Phase 8, Linux desktop qualification]

actuals:
  tokens: 49967
  tasks: 3
  commits: 3
plan_head_before: d8461dd4672549b002e54b9924ea094ad703edc3
plan_head_after: 621411def5e40d03318d14dd1509221a468978ec

tech-stack:
  added: []
  patterns:
    - "One-shot fixed SSM dispatch with durable reservation and readback-only recovery"
    - "Historical evidence validation against the frozen send-time source and operation binding"
key-files:
  created:
    - ../aws-personal/scripts/libfuturo-phase8-attempt5.py
    - ../aws-personal/tests/test_phase8_attempt5.py
    - .planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-10-OPERATION-REVIEW.md
    - .planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-10-READBACK-FIX-REVIEW.md
    - .planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/evidence/desktop-feasibility-attempt-5.json
  modified:
    - ../aws-personal/scripts/libfuturo-aws
    - scripts/check-ubuntu-desktop-feasibility.py
    - tests/ubuntu-desktop-feasibility/attempt-5-evidence-test.py
    - .planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-10-REVIEW.md
key-decisions:
  - "Keep attempt 5 as the last SSM guest attempt; do not send again."
  - "Keep HOST-13, QUAL-05, and SDL selection unqualified because the native desktop probe did not run."
  - "Keep the attempt-5 operation review frozen to the exact source and review hashes used at send time."
patterns-established:
  - "Keep private readback review digest and public operation-review digest as separate bindings."
requirements-completed: []
coverage:
  - id: D1
    description: "Attempt-5 fixed route and sanitized evidence contract"
    requirement: QUAL-05
    verification:
      - kind: unit
        ref: "tests/ubuntu-desktop-feasibility/attempt-5-evidence-test.py"
        status: pass
      - kind: unit
        ref: "../aws-personal/tests/test_phase8_attempt5.py"
        status: pass
    human_judgment: false
  - id: D2
    description: "Real Ubuntu desktop window, picker, event-loop, and audio feasibility"
    requirement: HOST-13
    verification:
      - kind: other
        ref: "evidence/desktop-feasibility-attempt-5.json"
        status: unknown
    human_judgment: true
    rationale: "The guest stopped at preflight with dcv_inventory_invalid; no native desktop probe ran."
duration: "approximately 35m; start time was not recorded"
completed: 2026-12-05
status: complete
---

# Phase 08 Plan 08-10 Summary

**One authorized attempt-5 send ended at guest preflight with a DCV inventory blocker; no native Linux desktop evidence was produced.**

## Performance

- **Duration:** Approximately 35 minutes; the task start time was not recorded.
- **Tasks:** 3 completed.
- **Files modified or created:** 10, including the private helper files and sanitized evidence.

## Accomplishments

- Added a distinct, one-shot attempt-5 route with fresh identity, document, policy, health, heartbeat, history, and attempt-4 no-send gates before reservation.
- Completed the independent code review and operation binding. The binding verified before dispatch and remains frozen to the reviewed source, document, target scope, package allowlist, and one-send limit used for the attempt.
- The single SSM send completed with terminal `Failed` / response code `22`. The guest returned `dcv_inventory_invalid` at preflight; cleanup passed, package setup was not run, SDL was not built, and the native window/picker/audio probes did not run.
- Saved [attempt-5 evidence](evidence/desktop-feasibility-attempt-5.json) as a sanitized blocked result with `send_count=1` and `candidate_selected=false`. The first public capture rejected the private review digest due to a schema mismatch; the fixed readback-only selector then returned the complete terminal result. A narrowly scoped parser correction and regression test were independently reviewed. The evidence validator now checks the recorded result against the frozen send-time operation binding.
- Preserved the attempt-4 reservation and all prior public evidence records unchanged.

## Verification

The following offline checks passed:

- Private attempt-5, attempt-4, delivery-readonly, and recovery suites: 10, 34, 13, and 10 tests.
- Public attempt-4 and attempt-5 evidence suites: 8 and 8 tests.
- Local feasibility preflight and shell/Python syntax checks.
- Operation review binding verification before dispatch and independent review of the post-send readback correction.

The offline preflight reported `aws_called=false`, `network_used=false`, and `gui_launched=false`. The attempt-5 evidence validator returns `status=blocked` and `candidate_selected=false`, as expected for this terminal guest result. No AWS or guest operation was made after the fixed readback.

## Task Commits

1. **Task 1: Attempt-5 route and evidence contract** — `9f741d8` (`fix`)
2. **Task 2: Independent review and operation binding** — `57ca219` (`docs`)
3. **Task 3: Sanitized attempt-5 result** — `621411d` (`docs`)

The final summary and current State/Roadmap updates remain in the shared worktree and are not committed. The sibling `aws-personal` helper edits also remain uncommitted because that checkout is on its protected `main` branch with unrelated dirty work; no unrelated changes were staged or committed.

## Decisions and Deviations

- **D8-13:** The reviewed one-send allowance is consumed. Do not attempt another SSM guest send.
- **D8-14:** Continue with a private interactive-access design for the same VM, with no public ingress. The existing plan remains no-SSH/no-shell; no guest SSH configuration, key, IAM policy, or network rule was changed here. Prefer a private Session Manager tunnel if the exact session permission can be scoped and reviewed.
- **Rule 1 auto-fix:** Corrected the public capture check to distinguish the private independent-review digest from the operation-review document digest. Added a regression test and a separate clean follow-up review. The dispatch-time operation binding was not rewritten after the send.
- **Workflow limitation:** The private helper artifacts could not be committed safely from the sibling repository's protected main branch. They remain present in that worktree.

## Remaining Blocker

HOST-13 and QUAL-05 remain unqualified; SDL 3.4.20 is not selected. The VM produced no native window, picker, event-loop, or audio evidence. D8-14 access design is the next step, with the same VM and private-only access boundary.

## Self-Check: PASSED

The summary, attempt-5 evidence, operation review, and both review reports exist. The evidence validates as blocked and confirms one send; prior attempt-4 evidence hashes remain unchanged. No plan requirement is marked complete.


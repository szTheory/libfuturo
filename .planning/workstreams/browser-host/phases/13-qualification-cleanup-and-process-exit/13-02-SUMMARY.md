---
phase: 13-qualification-cleanup-and-process-exit
plan: "02"
subsystem: testing
tags: [node, docker, process-lifecycle, api7]

requires: []
provides:
  - Docker CLI exit and stdio-close observations are recorded independently and gate API 7 readiness.
  - Timed-out, incomplete, or unknown child lifecycle evidence cannot qualify as ready.
  - Docker cleanup uses exact run-owned container IDs and confirms absence before worker evidence is read.
affects: [browser-host-api7-readiness]

actuals:
  tokens: 8598
  tasks: 2
  commits: 3

tech-stack:
  added: []
  patterns: [separate-child-exit-and-stdio-close, bounded-signal-escalation, cidfile-bound-container-retirement]

key-files:
  created:
    - tests/browser/docker-container-cleanup.mjs
    - tests/browser/docker-container-cleanup.test.mjs
  modified:
    - tests/browser/api7-headless-readiness.mjs
    - tests/browser/mac-player-build.test.mjs

key-decisions:
  - "Only the direct exit event supplies code or signal; close is separate proof that captured logs drained."
  - "Timeout remains a failure after late events, and TERM/KILL escalation stops once exit is observed."
  - "A report may describe unconfirmed retirement, but worker evidence stays withheld until every exact run-owned container ID is confirmed absent."
  - "A started Docker invocation with failed lifecycle evidence is a failed qualification even when its worker report said not-run; prelaunch not-run remains not-run."

patterns-established:
  - "Use controlled child events for deadline and late-event cases, plus one real child to verify Node's exit-before-close ordering."
  - "Name and label Docker resources with project, task, stage, and run identity; retire only full IDs read from regular run-owned cidfiles."

requirements-completed: [PROC-01]

coverage:
  - id: D1
    description: "The shared supervisor records start, direct exit, stdio closure, timeout, and bounded close-wait evidence without signaling after exit."
    requirement: PROC-01
    verification:
      - kind: unit
        ref: "node --test tests/browser/docker-container-cleanup.test.mjs — controlled event matrix and real Node child"
        status: pass
    human_judgment: false
  - id: D2
    description: "Both API 7 Docker stages gate readiness on the same lifecycle rule and read worker evidence only after exact-ID retirement is confirmed."
    requirement: PROC-01
    verification:
      - kind: integration
        ref: "node --test --test-name-pattern='API 7 diagnostic cleanup' tests/browser/mac-player-build.test.mjs"
        status: pass
      - kind: e2e
        ref: "build/browser-api7-readiness/13-02-process-lifecycle.json — both Docker children exited 0, closed stdio, were not timed out, and their exact IDs were absent; report verification passed. Runtime readiness failed because this preserved bundle has no player factory export."
        status: pass
    human_judgment: false
  - id: D3
    description: "A started worker whose lifecycle gate fails cannot retain a not-run or ready result, while prelaunch not-run remains not-run and an earlier worker failure stage is preserved."
    requirement: PROC-01
    verification:
      - kind: unit
        ref: "node --test tests/browser/docker-container-cleanup.test.mjs — started-worker outcome downgrade and prelaunch preservation cases"
        status: pass
      - kind: integration
        ref: "node --test --test-name-pattern='API 7 diagnostic cleanup' tests/browser/mac-player-build.test.mjs — caller uses the tested classifier"
        status: pass
    human_judgment: false

metrics:
  duration: 62min
  started: 2026-11-23T00:24:55-05:00
  completed: 2026-11-23T01:26:41-05:00
  tasks: 2
  files: 4

completed: 2026-11-23
status: complete
---

# Phase 13 Plan 02: Docker Process Lifecycle Summary

**The API 7 supervisor now distinguishes Docker CLI exit from stdio closure and refuses to qualify incomplete or timed-out process evidence.**

## Performance

- **Duration:** 62 min
- **Started:** 2026-11-23T00:24:55-05:00
- **Completed:** 2026-11-23T01:26:41-05:00
- **Tasks:** 2
- **Files changed for this plan:** 4

## Accomplishments

- Added a shared bounded Docker child supervisor. It records spawn, direct `exit`, and stdio `close` independently; it never fills an unknown exit from a signal request or close event.
- Added controlled deadline, escalation, signal, late-event, and cleanup tests, plus a real Node child that confirms normal exit-before-close behavior and complete output capture.
- Routed preflight and worker calls through the same lifecycle gate. A launched worker without its required report is failed, even after a clean exit; worker evidence is withheld until every run-owned container ID is confirmed absent.
- Added a regression guard so a started worker cannot retain `not-run` after its lifecycle gate fails. Prelaunch `not-run` remains unchanged, and an earlier worker failure stage and diagnostic reason are preserved.
- Added task-owned Docker labels for project, task, stage, and run. The single integration route left no labeled containers or volumes behind.

## Task Commits

1. `da92ac5` — add the bounded Docker lifecycle helper and regression tests.
2. `0efb273` — gate API 7 diagnostics on complete Docker lifecycle evidence.
3. `f87a19a` — fail started workers whose lifecycle evidence is incomplete.

## Checks Run

- The focused Phase 13 suite passed after the final lifecycle fix: 10 shell-cleanup tests, 26 Docker lifecycle and retirement tests, and the API 7 source-contract test. The regression confirms a started invocation cannot retain `not-run` after its lifecycle gate fails; prelaunch `not-run` remains intact.
- Historical API 7 report compatibility passed all 11 checks. The integration report verifier passed and confirmed cleanup.
- One bounded Docker route was run using the preserved Phase 11 smoke bundle. Both Docker CLI children reported exit code 0 and stdio closure, and both exact container IDs were confirmed absent. The diagnostic itself failed later at browser readiness because the preserved bundle's WebAssembly module has no player factory export; this browser/player issue is outside Phase 13, so the optional route was not repeated.

## Deviations and Issues

The implementation was staged from the current base without the unrelated UI work in the shared worktree. The live API 7 check verified process lifecycle and cleanup, but did not qualify the historical player bundle. No browser/player repair or repeat run was made because that route is outside the accepted phase scope.

## User Setup Required

None.

## Next Phase Readiness

Both plans for Phase 13 are complete. Goal-backward phase verification remains before closing v2.4; no user action is needed.

## Self-Check: PASSED

- Commits `da92ac5`, `0efb273`, and `f87a19a` exist in the current history.
- The helper, helper tests, API 7 integration, and source-contract test are present.
- The final focused Phase 13 suite and historical API 7 report checks passed; the published integration report confirms both container IDs were retired. The follow-up code review is clean.

---
*Phase: 13-qualification-cleanup-and-process-exit*
*Completed: 2026-11-23*

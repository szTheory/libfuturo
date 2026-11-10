---
phase: 03
slug: browser-qualification-and-linux-ci
status: in_progress
nyquist_compliant: false
wave_0_complete: false
created: 2026-11-10
---

# Phase 3 validation strategy

This was written as the pre-execution contract; its status rows now record actual plan evidence. Plans 03-01 through 03-04 have their own passing summaries. Plan 03-05 Task 1's hosted-evidence implementation/review controls pass locally. Canonical clean-source and hosted qualification remain a separate Task 2 gate and are not inferred from synthetic controls.

## Commands and cadence

| Check | Command or agent-owned operation | Expected duration | Cadence |
|-------|----------------------------------|-------------------|---------|
| Aggregate and fake-child controls | node --test tests/browser/qualification.test.mjs | Under 60 seconds | After relevant edits, canonical container preflight |
| Workflow controls | node --test tests/browser/workflow-contract.test.mjs | Under 60 seconds | After workflow/checker edits, canonical preflight |
| Native workflow parser | cmake -DWORKFLOW_FILE=.github/workflows/native.yml -P cmake/CheckWorkflow.cmake | Under 60 seconds | After native workflow/checker edits |
| Documentation controls | node --test tests/browser/browser-docs-contract.test.mjs | Under 60 seconds | After guide/link/identity edits, canonical preflight |
| Hosted evidence controls | node --test tests/browser/hosted-evidence-contract.test.mjs | Under 60 seconds | After validator edits, canonical preflight |
| Final log evidence and hosted CLI | node --test tests/browser/hosted-evidence-contract.test.mjs | Under 60 seconds | After marker, parser, or CLI changes |
| Diagnostic end-to-end suite | scripts/check-browser-host-worktree.sh all | Longer, bounded compiler/browser setup | After architectural wiring/provenance changes; synthetic source is noncanonical |
| Canonical browser | ./scripts/check-browser-package.sh | Longer, bounded compiler/browser setup | Final clean reviewed candidate, identical Linux CI command |
| Canonical native | ./scripts/check.sh | Longer, bounded native/integration checks | Final candidate, separate local and recurring macOS CI |
| Actual aggregate validation | node tests/browser/qualification.mjs --validate REPORT | Under 60 seconds | Exact emitted report, not a synthetic fixture |
| Hosted result validation | node tests/browser/hosted-evidence.mjs --validate --run RUN --jobs JOBS --qualification REPORT --expected-source SHA --native-run NATIVE_RUN --native-jobs NATIVE_JOBS | Under 60 seconds | Actual saved API/log evidence for the exact candidate |

Uppercase command arguments are replaced by the exact observed evidence paths/source in Plan 03-05; no path is guessed. Shell/JavaScript syntax and intentionally precommit uncommitted-tree whitespace checks supplement these behavioral commands. They are not completion evidence alone. The existing host-lifecycle.tdd.test.mjs launches a whole browser build and is deliberately excluded from the cheap *-contract.test.mjs preflight.

## Requirement/task matrix

| Task | Requirement | Boundary and decisive evidence | Threat Ref | Status |
|------|-------------|--------------------------------|------------|--------|
| 03-01/1 | VERIFY-01 | Seven real CDP scenarios passed against one relocated consumer in a worktree diagnostic; not archived-HEAD acceptance | T-03-01, T-03-02, T-03-03 | Pass; source limit retained |
| 03-01/2 | VERIFY-01, VERIFY-02 | Exact inventory, identity/timing faults, child/cancel/retry controls | T-03-01, T-03-02 | Pass; see 03-01-SUMMARY |
| 03-02/1 | VERIFY-01 | Observed identity tuple, actual generated link command and mismatch controls | T-03-04, T-03-05 | Pass; see 03-02-SUMMARY |
| 03-02/2 | VERIFY-01, VERIFY-02 | Typed timing domains/intervals, finalization and invalid timing refusal | T-03-06 | Pass; see 03-02-SUMMARY |
| 03-03/1 | VERIFY-02 | Recurring native workflow, event mutation refusals and unchanged native script | T-03-07, T-03-08 | Pass; see 03-03-SUMMARY |
| 03-03/2 | VERIFY-02 | Linux workflow trigger/permission/pin/guard/skip/command controls | T-03-07, T-03-08, T-03-09 | Pass; enforcement stays unverified |
| 03-04/1 | DOC-01 | Browser guide identity, scope and entry-point links | T-03-10, T-03-11 | Pass; see 03-04-SUMMARY |
| 03-04/2 | DOC-01 | Guide mutation refusals for pin/link/source/limitation drift | T-03-10 | Pass; see 03-04-SUMMARY |
| 03-05/1 | VERIFY-02 | Hosted validator API/report/PR controls, final-log extraction, saved-evidence CLI, full Phase 3 code/security review | T-03-12, T-03-13, T-03-14 | Local controls/reviews pass; T-03-14 waits on Task 2 source proof |
| 03-05/2 | VERIFY-01, VERIFY-02, DOC-01 | Exact-source canonical local browser/native and first-attempt recurring Linux/native jobs; actual timings and automated UAT | T-03-12, T-03-13, T-03-14, T-03-15 | Pending; source-transfer gate is outside this task |

## Acceptance boundaries

- All acceptance checks are agent-owned; human_judgment is false. No user is asked to repeat executable UAT.
- The shared workspace has unrelated untracked files. Preserve them and use a clean isolated committed-source checkout for final qualification. A synthetic worktree snapshot may support development but is never canonical evidence.
- Native scripts/check.sh must remain byte-for-byte unchanged: baseline SHA-256 2e03ed0d0f3ebb101c129244f3289c7e10346c6cab14fe192fa833832947a37d, measured during planning. The contract checker may change to accommodate accepted recurring triggers.
- Branch administration was not observable through the available read path (403). Complete project-owned checks and retain the externally unverified required-check enforcement limitation. Never convert that limitation into a fabricated passing administration check.
- SDK/browser pins remain exact; apt runtime packages are resolved/inventoried, not pinned. Physical audio, BFCache restoration, other targets/content, stable ABI and release remain outside qualification.
- CI queue duration comes from actual Actions run/job timestamps. Separate outer Ubuntu runner and SDK Linux/amd64 container. No unmeasured image/cache/sharding/concurrency change is planned.
- Failed/cancelled/retried runs stay failed/unrun evidence. Investigate and fix the cause before a new candidate; do not rerun a job into a qualifying pass.
- The initial hosted-log assumption was insufficient: the aggregate's scenario references named seven separate browser-report files, but those sidecars were not uploaded as artifacts and could not be recovered from the exact job log. The aggregate now embeds a field-allowlisted copy of each scenario report. The run emits a provisional diagnostic marker, and timing finalization emits one distinct final marker; the hosted parser selects exactly one final block and rejects duplicates.
- PR workflow identity retains both SHAs: Actions run/job metadata and the saved PR REST object bind the expected candidate head and base; the archived checkout report's GITHUB_SHA/source commit must equal the PR test merge SHA. The PR object must report `mergeable: true` and `merged: false` for that pre-merge test-merge identity.

## Completion checklist

- [x] Plan 03-05 Task 1 positive/refusal controls and review findings passed after final edits; see `03-REVIEW.md`, `03-SECURITY.md`, and the command recorded below.
- [ ] Every phase task's final canonical acceptance has exact-source evidence.
- [ ] Full diagnostic suite proved actual architecture without mislabeling snapshot source.
- [ ] Exact clean committed candidate passed local browser/native canonical commands.
- [ ] Matching first-attempt hosted Linux/native runs and actual aggregate validated.
- [ ] Hosted queue/setup/build/browser/execution measured; optimization assessment recorded.
- [ ] Code/security review resolved and threat mitigations verified.
- [ ] Goal-backward verification and automated UAT cite real evidence with honest limitations.
- [ ] Set nyquist_compliant and status only after actual coverage justifies them.

## Plan 03-05 Task 1 execution record

- `node --test tests/browser/qualification.test.mjs tests/browser/workflow-contract.test.mjs tests/browser/browser-docs-contract.test.mjs tests/browser/hosted-evidence-contract.test.mjs` — PASS, 168/168 after final code changes; covers the existing seven-scenario strict validator, final log block selection, saved API/PR/CLI evidence, wrong repository/workflow/source, missing job metadata, job/step state, mergeability, embedded report omission/mismatch, timing omissions, and nested-data leak canaries.
- `git diff --check` — PASS after final code changes.
- `./scripts/check-browser-package.sh` and `./scripts/check.sh` — not run in Task 1. Task 2 requires the exact isolated reviewed source; the parent is establishing a safe source-transfer route because the current local history is not on the configured public repository history. No remote refs or hosted jobs were mutated by this task.
- Review outcome: no remaining code/security finding from the changes that can be resolved within Task 1. T-03-14 stays open for exact reviewed-source transfer and hosted qualification; this is not a hosted pass.

---
phase: 03
slug: browser-qualification-and-linux-ci
status: draft
nyquist_compliant: false
wave_0_complete: false
created: 2026-11-10
---

# Phase 3 validation strategy

This is the pre-execution contract. No Phase 3 implementation or hosted qualification has run. Executors replace pending status with real command/report/source evidence; artifact existence is not passing proof. Every behavioral task creates its necessary tests before the first verification, so no separate foundation-only wave is needed.

## Commands and cadence

| Check | Command or agent-owned operation | Expected duration | Cadence |
|-------|----------------------------------|-------------------|---------|
| Aggregate and fake-child controls | node --test tests/browser/qualification.test.mjs | Under 60 seconds | After relevant edits, canonical container preflight |
| Workflow controls | node --test tests/browser/workflow-contract.test.mjs | Under 60 seconds | After workflow/checker edits, canonical preflight |
| Native workflow parser | cmake -DWORKFLOW_FILE=.github/workflows/native.yml -P cmake/CheckWorkflow.cmake | Under 60 seconds | After native workflow/checker edits |
| Documentation controls | node --test tests/browser/browser-docs-contract.test.mjs | Under 60 seconds | After guide/link/identity edits, canonical preflight |
| Hosted evidence controls | node --test tests/browser/hosted-evidence-contract.test.mjs | Under 60 seconds | After validator edits, canonical preflight |
| Diagnostic end-to-end suite | scripts/check-browser-host-worktree.sh all | Longer, bounded compiler/browser setup | After architectural wiring/provenance changes; synthetic source is noncanonical |
| Canonical browser | ./scripts/check-browser-package.sh | Longer, bounded compiler/browser setup | Final clean reviewed candidate, identical Linux CI command |
| Canonical native | ./scripts/check.sh | Longer, bounded native/integration checks | Final candidate, separate local and recurring macOS CI |
| Actual aggregate validation | node tests/browser/qualification.mjs --validate REPORT | Under 60 seconds | Exact emitted report, not a synthetic fixture |
| Hosted result validation | node tests/browser/hosted-evidence.mjs --validate --run RUN --jobs JOBS --qualification REPORT --expected-source SHA --native-run NATIVE_RUN --native-jobs NATIVE_JOBS | Under 60 seconds | Actual saved API/log evidence for the exact candidate |

Uppercase command arguments are replaced by the exact observed evidence paths/source in Plan 03-05; no path is guessed. Shell/JavaScript syntax and intentionally precommit uncommitted-tree whitespace checks supplement these behavioral commands. They are not completion evidence alone. The existing host-lifecycle.tdd.test.mjs launches a whole browser build and is deliberately excluded from the cheap *-contract.test.mjs preflight.

## Requirement/task matrix

| Task | Requirement | Boundary and decisive evidence | Threat Ref | Status |
|------|-------------|--------------------------------|------------|--------|
| 03-01/1 | VERIFY-01 | Single relocated public consumer; seven real CDP scenarios and immutable shared JS/Wasm; one configure/build/setup log | T-03-01, T-03-02, T-03-03 | Pending |
| 03-01/2 | VERIFY-01, VERIFY-02 | Exact inventory and each single-fault aggregate/child/cancel/retry rejection diagnostic | T-03-01, T-03-02 | Pending |
| 03-02/1 | VERIFY-01 | Observed tuple, actual link command, archive/browser/runtime identity and individual mismatch controls | T-03-04, T-03-05 | Pending |
| 03-02/2 | VERIFY-01, VERIFY-02 | Typed phase timing intervals/domains with valid total, missing/invalid timing refusal | T-03-06 | Pending |
| 03-03/1 | VERIFY-02 | Actual recurring native workflow and existing duplicate/quoted/escaped/merge trigger refusals; unchanged native script SHA-256 | T-03-07, T-03-08 | Pending |
| 03-03/2 | VERIFY-02 | Actual Linux workflow plus trigger/permission/pin/guard/skip/command mutation refusals | T-03-07, T-03-08, T-03-09 | Pending |
| 03-04/1 | DOC-01 | Actual three entry-point links and browser guide command/identity | T-03-10, T-03-11 | Pending |
| 03-04/2 | DOC-01 | Real guide and malformed pin/link/source/limitation refusal controls | T-03-10 | Pending |
| 03-05/1 | VERIFY-02 | Hosted validator positive/mutated API/report evidence; complete internal/security review | T-03-12, T-03-13, T-03-14 | Pending |
| 03-05/2 | VERIFY-01, VERIFY-02, DOC-01 | Exact-source canonical local browser/native and first-attempt recurring Linux/native jobs; real timings and automated UAT | T-03-12, T-03-13, T-03-14, T-03-15 | Pending |

## Acceptance boundaries

- All acceptance checks are agent-owned; human_judgment is false. No user is asked to repeat executable UAT.
- The shared workspace has unrelated untracked files. Preserve them and use a clean isolated committed-source checkout for final qualification. A synthetic worktree snapshot may support development but is never canonical evidence.
- Native scripts/check.sh must remain byte-for-byte unchanged: baseline SHA-256 2e03ed0d0f3ebb101c129244f3289c7e10346c6cab14fe192fa833832947a37d, measured during planning. The contract checker may change to accommodate accepted recurring triggers.
- Branch administration was not observable through the available read path (403). Complete project-owned checks and retain the externally unverified required-check enforcement limitation. Never convert that limitation into a fabricated passing administration check.
- SDK/browser pins remain exact; apt runtime packages are resolved/inventoried, not pinned. Physical audio, BFCache restoration, other targets/content, stable ABI and release remain outside qualification.
- CI queue duration comes from actual Actions run/job timestamps. Separate outer Ubuntu runner and SDK Linux/amd64 container. No unmeasured image/cache/sharding/concurrency change is planned.
- Failed/cancelled/retried runs stay failed/unrun evidence. Investigate and fix the cause before a new candidate; do not rerun a job into a qualifying pass.

## Completion checklist

- [ ] Every task's cheap positive and negative controls executed after its final relevant edit.
- [ ] Full diagnostic suite proved actual architecture without mislabeling snapshot source.
- [ ] Exact clean committed candidate passed local browser/native canonical commands.
- [ ] Matching first-attempt hosted Linux/native runs and actual aggregate validated.
- [ ] Hosted queue/setup/build/browser/execution measured; optimization assessment recorded.
- [ ] Code/security review resolved and threat mitigations verified.
- [ ] Goal-backward verification and automated UAT cite real evidence with honest limitations.
- [ ] Set nyquist_compliant and status only after actual coverage justifies them.

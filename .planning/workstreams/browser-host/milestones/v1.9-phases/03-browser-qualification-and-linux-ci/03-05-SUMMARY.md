---
phase: 03-browser-qualification-and-linux-ci
plan: "05"
subsystem: qualification
tags: [browser-host, hosted-ci, installed-consumer, verification]

requires:
  - phase: 03-03
    provides: Separate recurring Linux browser and macOS native workflows.
  - phase: 03-04
    provides: Exact-route browser consumer guide and drift controls.
provides:
  - Exact clean-source local browser and native acceptance for candidate `51a639c`.
  - First-attempt hosted browser and native runs with API, PR, job, step and aggregate evidence validated together.
  - Automated UAT and timing-based CI efficiency assessment with honest scope limits.
affects: [browser-host, v1.9, ci]

tech-stack:
  added: []
  patterns:
    - Hosted evidence binds workflow runs to the PR candidate and test-merge commit, then validates the actual aggregate from the browser job log.

key-decisions:
  - Raise only the deliberate negative-control process and outer CTest timeout after hosted evidence showed the prior bound was too short; keep the full bounded loop and assertions.
  - Keep the exact hosted candidate as a draft PR; no merge or software release is part of this phase.
  - Add no CI cache, shard, concurrency or dependency change because current timing evidence did not identify a safe recurring bottleneck.

requirements-completed: [VERIFY-01, VERIFY-02, DOC-01]

coverage:
  - id: B1
    description: Exact local archived-source browser package and relocated installed consumer pass all seven pinned Chromium scenarios.
    requirement: VERIFY-01
    verification:
      - kind: command
        ref: ./scripts/check-browser-package.sh; qualification.mjs --validate actual report
        status: pass
    human_judgment: false
  - id: B2
    description: Exact local macOS native integration and relocated-consumer route pass on the same candidate.
    requirement: VERIFY-02
    verification:
      - kind: command
        ref: ./scripts/check.sh; build/check/required-results.tsv
        status: pass
    human_judgment: false
  - id: B3
    description: First-attempt hosted Linux browser job executes and validates the matching seven-scenario report.
    requirement: VERIFY-02
    verification:
      - kind: workflow
        ref: https://github.com/szTheory/libfuturo/actions/runs/42910520359
        status: pass
    human_judgment: false
  - id: B4
    description: First-attempt recurring macOS native job passes independently on the identical candidate.
    requirement: VERIFY-02
    verification:
      - kind: workflow
        ref: https://github.com/szTheory/libfuturo/actions/runs/42910520712
        status: pass
    human_judgment: false
  - id: B5
    description: Consumer documentation describes the exact route, identity and limitations.
    requirement: DOC-01
    verification:
      - kind: command
        ref: node --test tests/browser/browser-docs-contract.test.mjs
        status: pass
    human_judgment: false

duration: not-recorded
completed: 2026-11-10
status: complete
---

# Phase 03 Plan 05: Exact-source and hosted qualification summary

**The reviewed browser host now passes the exact local route and both recurring first-attempt hosted checks.**

## Accomplishments

- Qualified clean archived-head candidate `51a639c2e0e1cfa2c166d7ba002b9597a453c1a0` with `./scripts/check-browser-package.sh` and `./scripts/check.sh`.
- Fixed the hosted native timeout failure discovered on the prior candidate without weakening its wrong-oracle assertion or bounded workload.
- Captured run/job/step/PR metadata and the final browser aggregate; the hosted evidence validator accepted the actual Linux and native first-attempt runs together.
- Updated the draft PR description with exact evidence, source identities, timing and remaining limits. The PR remains unmerged and no release was created.
- Measured the hosted route and found no justified CI infrastructure/dependency optimization.

## Verification

- Browser: seven scenarios passed locally and in the first-attempt [hosted Linux run](https://github.com/szTheory/libfuturo/actions/runs/42910520359).
- Native: 40/40 local CTests and 51/51 required rows passed; the first-attempt [hosted macOS run](https://github.com/szTheory/libfuturo/actions/runs/42910520712) passed.
- Focused contract suite: 169/169 passed after final source changes; `git diff --check` passed.
- Actual local and hosted aggregates passed their validators. Exact source, digests, timing and scope are in [hosted evidence](03-HOSTED-EVIDENCE.md); agent-owned acceptance rows are in [UAT](03-UAT.md).

## Files Created or Updated

- `03-HOSTED-EVIDENCE.md` — exact candidate, hosted identities, failures/fixes, timings and limitations.
- `03-UAT.md` — seven automated acceptance rows; `human_judgment: false`.
- `03-VALIDATION.md`, `03-REVIEW.md`, `03-SECURITY.md` — final execution status, review follow-up and threat closure.
- `../REQUIREMENTS.md` and `../ROADMAP.md` — Phase 3 requirements and plan progress.

## Remaining boundary

Phase 2 verification has been refreshed against the final candidate source and passes using preserved browser and native evidence; the canonical routes were not repeated solely to refresh its fingerprint. Branch-rule administration remains externally unverified, and this candidate is not a release.

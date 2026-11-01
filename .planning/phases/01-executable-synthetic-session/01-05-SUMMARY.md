---
phase: 01-executable-synthetic-session
plan: "05"
subsystem: publication-and-ci
tags: [GitHub-Actions, billing, publication-review, macOS-arm64]

requires:
  - phase: 01-executable-synthetic-session
    provides:
      - Manual-only, activation-gated macOS arm64 workflow
      - Local canonical verification route and clean source code review
provides:
  - Verified account, destination, and bounded-run cost evidence
  - Approved 20-file source-only public package with Apache-2.0 license
  - One successful hosted macOS arm64 run tied to the reviewed source commit
affects: [01-05-continuation, public-publication, GitHub-Actions]

actuals:
  tokens: 4633
  tasks: 2
  commits: 2
commits: 2
plan_head_before: c3ef371ad66e732189e4c8fb94aea5e9102b78f3
plan_head_after: 3eaaaa90dadbbce389261416aff16c8d06b1ef06

tech-stack:
  added: []
  patterns:
    - Keep account facts separate from public provider policy and the hosted-run estimate
    - Bind publication and hosted acceptance to exact Git tree and commit identities

key-files:
  created:
    - .planning/phases/01-executable-synthetic-session/01-05-SUMMARY.md
    - .planning/phases/01-executable-synthetic-session/01-05-PUBLIC-CANDIDATE.md
  modified:
    - LICENSE
    - README.md
    - docs/ci-activation.md
    - docs/development.md
    - .planning/phases/01-executable-synthetic-session/01-USER-SETUP.md

key-decisions: []
patterns-established: []
requirements-completed: [SDK-01, CONF-01]

coverage:
  - id: D1
    description: The authenticated owner, destination, actual account controls, and current runner policy were checked without recording payment identifiers.
    requirement: SPEC-02
    verification:
      - kind: other
        ref: "Read-only GitHub CLI and account Billing pages on 2026-10-31; destination rechecked immediately before creation"
        status: pass
    human_judgment: false
  - id: D2
    description: The exact source-only package and proposed Apache-2.0 license received maintainer approval before public publication.
    requirement: SPEC-02
    verification:
      - kind: other
        ref: "01-05-PUBLIC-CANDIDATE.md; approved initial tree 8ee3f3cff9a3bb08d77c04c96165b53d0668f28a; public initial commit c11145bb5b4197c5a65ef8cc570f1eededdd7ea4"
        status: pass
    human_judgment: true
    rationale: The maintainer explicitly approved public creation of szTheory/libfuturo under Apache-2.0 and exactly one bounded manual macOS arm64 run.
  - id: D3
    description: The reviewed source commit ran on the public standard macOS arm64 workflow and all five required checks passed.
    requirement: CONF-01
    verification:
      - kind: other
        ref: "Workflow run 41255584562; workflow_dispatch on main at c11145bb5b4197c5a65ef8cc570f1eededdd7ea4; success"
        status: pass
    human_judgment: false
  - id: D4
    description: The canonical local route passes on the final main-checkout documentation and license state.
    requirement: CONF-01
    verification:
      - kind: test
        ref: "./scripts/check.sh on 2026-11-01; five required CTests passed"
        status: pass
    human_judgment: false

duration: 27 min
completed: 2026-11-01
status: complete
---

# Phase 01 Plan 05: Publication and Hosted CI Summary

**The approved source-only package is public, and its one bounded hosted macOS arm64 run passed all required checks.**

## Progress

- **Plan status:** Complete after the maintainer approved the exact package and one hosted run passed.
- **Tasks:** Task 1 decision and Task 2 publication/hosted verification completed. No retry or second dispatch occurred.
- **Local task commits:** `08523d3` prepared the package and setup record; `3eaaaa9` records the approved license and hosted result. The checkpoint metadata is in a separate local commit.
- **Approved initial public source:** commit `c11145bb5b4197c5a65ef8cc570f1eededdd7ea4`, tree `8ee3f3cff9a3bb08d77c04c96165b53d0668f28a`, 20 files, no imported history.
- **Public evidence update:** documentation-only commit `fa1908a`, tree `559bf415a689c5c035e48d2b84a0c2bc8e261230`.

## Account and cost evidence

- The authenticated GitHub owner was `szTheory`; CLI scopes were `gist`, `read:org`, `repo`, and `workflow`. No scopes changed. The destination was absent from the paginated owner-repository listing immediately before creation. GitHub now reports `szTheory/libfuturo` as public with default branch `main`.
- The personal account is GitHub Pro. Before dispatch, the billing overview showed `$0.59` of `$18.00` included compute used and `$0` billed for current-month Actions usage. The account-wide `$100` Actions budget has stop-at-limit and alerts enabled; a payment method is on file. Payment identifiers are not recorded. No post-run billing-page read was performed.
- Current GitHub policy makes standard hosted-runner compute free for public repositories. The one run was on that public standard `macos-15` runner, with a 20-minute job timeout. The private-run upper estimate of `$1.24` was not used. No retries, recurring triggers, cache, or artifact upload were configured.

## Published package and hosted result

The public repository starts from the approved source-only tree, not the original project history. It contains the 20 files listed in [`01-05-PUBLIC-CANDIDATE.md`](01-05-PUBLIC-CANDIDATE.md), including the canonical Apache-2.0 license approved by the maintainer. It excludes `.planning/`, `AGENTS.md`, `START-HERE.md`, `docs/bootstrap/`, `docs/research/`, build outputs, and the previous 37-commit history with its workstation-path disclosures. GitHub's recursive tree check found 20 files and no `.planning` paths. The only later public commit records the successful run in product documentation.

The repository variable `LIBFUTURO_CI_ACTIVATED` was set to `true` after public visibility and source identity were verified. Exactly one `workflow_dispatch` run was submitted for `main`:

- Run: [41255584562](https://github.com/szTheory/libfuturo/actions/runs/41255584562)
- Source: `c11145bb5b4197c5a65ef8cc570f1eededdd7ea4`
- Result: success; the job, checkout, canonical-check step, and required CTests all completed without skips.
- Runner: `macos-15`, image `macos15` version `20261028.0489.1`, macOS 15.8.2 arm64.
- Toolchain: Apple Clang 17.0.0 (`clang-1700.0.13.5`), CMake/CTest 4.4.4, macOS SDK 15.5.
- `./scripts/check.sh` ran all five required tests and passed: `synthetic_tracer`, `synthetic_session`, `oracle_negative_control`, `synthetic_boundaries`, and `nesturbator_probe`. CTest reported 1.02 seconds; the full hosted job took 18 seconds.

The public documentation follow-up is commit `fa1908a`; it did not trigger another run because the workflow is manual-only. A final closeout `./scripts/check.sh` passed on macOS 26.6.2 arm64 with all five tests and no sanitizer diagnostics; CTest reported 0.48 seconds. This verifies the selected source-tree route only. Installation, relocation, browser play, real-core sessions, and persistent-save behavior remain outside Phase 1 evidence.

## Next action

Plan 05 and Phase 1 are complete. The goal verifier passed all 28 must-haves and traced all nine Phase 1 requirements; see [`01-VERIFICATION.md`](01-VERIFICATION.md). GSD advanced project state to Phase 2, which is ready for planning when the maintainer starts it. No further Phase 1 action is needed.

---
*Phase: 01-executable-synthetic-session*
*Completion date: 2026-11-01*

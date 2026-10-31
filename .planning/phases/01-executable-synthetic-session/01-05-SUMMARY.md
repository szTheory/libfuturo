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
  - Read-only GitHub owner, billing, budget, and runner-cost evidence
  - Exact source-only candidate tree, local checks, and public-content privacy findings
affects: [01-05-continuation, public-publication, GitHub-Actions]

actuals:
  tokens: 4633
  tasks: 0
  commits: 1
commits: 1
plan_head_before: c3ef371ad66e732189e4c8fb94aea5e9102b78f3
plan_head_after: 08523d33b1365efcf4b9d7b9881f556565a204a9

tech-stack:
  added: []
  patterns:
    - Keep account facts separate from public provider policy and the hosted-run estimate
    - Bind every publication decision to the exact reviewed Git tree

key-files:
  created:
    - .planning/phases/01-executable-synthetic-session/01-05-SUMMARY.md
    - .planning/phases/01-executable-synthetic-session/01-05-PUBLIC-CANDIDATE.md
  modified:
    - README.md
    - docs/ci-activation.md
    - docs/nesturbator-seams.md
    - .planning/phases/01-executable-synthetic-session/01-USER-SETUP.md

key-decisions: []
patterns-established: []
requirements-completed: []

coverage:
  - id: D1
    description: The authenticated owner, destination lookup, account plan, included compute, Actions budget controls, payment-method presence, and current runner policy are recorded without exposing payment identifiers.
    requirement: SPEC-02
    verification:
      - kind: other
        ref: "Read-only GitHub CLI, paginated owner repository listing, and account Billing and licensing pages on 2026-10-31; current official GitHub Actions billing and runner documentation"
        status: pass
    human_judgment: false
  - id: D2
    description: A clean source-only candidate was reviewed for privacy and local behavior. Its proposed Apache-2.0 license and publication still require the maintainer decision; no history or internal account/planning records are included.
    requirement: SPEC-02
    verification:
      - kind: other
        ref: "01-05-PUBLIC-CANDIDATE.md; staged tree 8ee3f3cff9a3bb08d77c04c96165b53d0668f28a; clean staged-tree scan"
        status: unknown
    human_judgment: true
    rationale: The source-only tree removes internal history and account records. The maintainer must approve the proposed Apache-2.0 license and exact public contents before any upload.
  - id: D3
    description: The selected-profile hosted route remains unrun; the destination is absent and no publication or activation was authorized.
    requirement: CONF-01
    verification:
      - kind: other
        ref: "No repository was created, no activation variable was set, and no hosted dispatch occurred"
        status: unknown
    human_judgment: false

duration: 8 min
completed: 2026-10-31
status: halted
---

# Phase 01 Plan 05: Publication Gate Preparation Summary

**Account review and a clean source-only candidate are ready for the maintainer decision; publication and hosted CI remain stopped.**

## Progress

- **Plan status:** Halted before the maintainer decision; Plan 05 is not complete.
- **Tasks:** Task 1 preparation is recorded; its approval decision is pending. Task 2 did not start.
- **Commits:** One local documentation commit prepared the public-safe docs and corrected setup record. The candidate itself remains local and has no commit or remote.
- **Reviewed base source:** `c3ef371ad66e732189e4c8fb94aea5e9102b78f3`.
- **Publication candidate:** staged tree `8ee3f3cff9a3bb08d77c04c96165b53d0668f28a`, 20 files, no imported history; exact contents are listed in [`01-05-PUBLIC-CANDIDATE.md`](01-05-PUBLIC-CANDIDATE.md).

## Account and CI evidence

- `gh auth status` reports GitHub CLI authenticated as `szTheory` with `gist`, `read:org`, `repo`, and `workflow` scopes; no scope changed and the token value stayed masked. On 2026-10-31, `gh api --paginate 'user/repos?visibility=all&affiliation=owner&per_page=100' --jq '.[] | select(.name == "libfuturo") | .full_name'` returned no match; `gh repo view szTheory/libfuturo` could not resolve the repository. The target is currently absent; recheck before any future creation.
- The personal account is GitHub Pro. The billing overview showed `$0.59` used of `$18.00` included compute; current-month Actions usage showed `$0` billed. An account-wide `$100` Actions budget has stop-at-limit and alerts enabled. A payment method is on file; no personal or payment identifiers are recorded.
- Official GitHub policy says standard hosted runners are free for public repositories. For this one manual standard `macos-15` run, the intended public-repository compute estimate is `$0`. If the repository were private, the current `$0.062/min` macOS rate and 20-minute job timeout give a `$1.24` theoretical job bound before included compute. This contingency is not authorization to run privately. No retries or recurring triggers are proposed.
- `./scripts/check.sh` passed on the exact staged candidate tree. All five required CTests passed; CTest reported 0.44 seconds and the final configure/build/check command took 2.65 seconds with the exact dependency pin already populated. No hosted execution occurred.

## Source-only candidate review

The previously reviewed full-history candidate was commit `c3ef371ad66e732189e4c8fb94aea5e9102b78f3`, tree `2c64f0c38e9e81871e9dee074c2d66c09517ee0a`, with 80 tracked files and 37 commits. Six historical files contain ten local workstation-path occurrences; internal setup/account evidence and project planning also appeared in that tree. Those records are excluded from the prepared source-only candidate. The tracked `01-USER-SETUP.md` is corrected in the working tree but excluded from publication.

The local candidate at `build/public-candidate/repo/` contains 20 product and user-facing files, with staged tree `8ee3f3cff9a3bb08d77c04c96165b53d0668f28a` and no imported commit history. It excludes `.planning/`, `AGENTS.md`, `START-HERE.md`, `docs/bootstrap/`, `docs/research/`, and build outputs. Its proposed `LICENSE` is canonical Apache-2.0 text from the Apache Software Foundation and remains local pending the maintainer's explicit rights/license approval. The exact file list, provenance boundary, and scans are in [`01-05-PUBLIC-CANDIDATE.md`](01-05-PUBLIC-CANDIDATE.md). The staged-tree scan found no workstation paths, `.planning` references, common token formats, or private-key headers; all relative Markdown links resolve.

`./scripts/check.sh` passed on this exact staged tree on macOS 26.6.2 arm64; all five required CTests passed. The final configure/build/check took 2.65 seconds with the exact dependency pin already populated, with 0.44 seconds in CTest. Workflow contract positives and three extra-event negative controls passed. The candidate tree has no commit or remote, and no public upload, activation change, or hosted run occurred. The standard code review remains clean across the unchanged source/configuration; this candidate adds documentation-only edits and the proposed license, all covered by the final canonical check and source-only content review.

## Next action

The next actor is the maintainer: decide whether to approve public creation of `szTheory/libfuturo` using this exact source-only tree and proposed Apache-2.0 license, plus one manual `macos-15` run with the existing 20-minute timeout. Current policy makes standard hosted runners free for public repositories; a private run could be up to `$1.24` at the published rate and is not authorized. Before an approved publication, the agent must recheck destination absence and public visibility prerequisites, then publish only the approved staged tree. Until approval arrives, do not create a repository, upload, set variables, change triggers, or dispatch hosted CI.

---
*Phase: 01-executable-synthetic-session*
*Checkpoint date: 2026-10-31*

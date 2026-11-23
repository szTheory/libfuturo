---
phase: 10-api-7-web-package-and-relocated-consumer
plan: "02"
subsystem: browser-package
tags: [emscripten, api7, api8, chrome, hosted-evidence]
requires:
  - phase: 10-api-7-web-package-and-relocated-consumer
    provides: API 7 package identity and relocated public consumer from Plan 10-01
provides:
  - One canonical API 7 package/consumer gate followed by the complete API 8 browser regression
  - Snapshot-bound local reports with exact API, source, package, browser and scenario identities
  - Hosted evidence validation bound to authorized refs, workflows, API 7/API 8 consumers and the canonical route
affects: [browser-host, browser-qualification, v2.3-phase-11]
actuals:
  tasks: 2
  commits: 0
tech-stack:
  added: []
  patterns: [single canonical API7-then-API8 route, isolated consumer container, authorized-ref evidence validation]
key-files:
  created:
    - scripts/check-browser-api7-consumer.sh
    - .planning/workstreams/browser-host/phases/10-api-7-web-package-and-relocated-consumer/evidence/10-final-route.md
    - .planning/workstreams/browser-host/phases/10-api-7-web-package-and-relocated-consumer/evidence/10-hosted-ref-policy.md
    - .planning/workstreams/browser-host/phases/10-api-7-web-package-and-relocated-consumer/10-02-REVIEW.md
    - .planning/workstreams/browser-host/phases/10-api-7-web-package-and-relocated-consumer/10-SECURITY.md
  modified:
    - scripts/check-browser-package.sh
    - scripts/check-browser-host-worktree.sh
    - tests/browser/workflow-contract.test.mjs
    - tests/browser/profile-contract.test.mjs
    - tests/browser/qualification.mjs
    - tests/browser/qualification-fixtures.mjs
    - tests/browser/qualification.test.mjs
    - tests/browser/hosted-evidence-contract.test.mjs
    - tests/browser/hosted-evidence.mjs
key-decisions:
  - Keep one canonical Linux workflow and build each API package once; run API 7 before the complete API 8 regression.
  - Treat the dirty-worktree snapshot as local evidence only and do not infer hosted CI from its synthetic identity.
  - Restrict hosted qualification evidence to main PR, push, manual and merge-queue refs; require API 7, API 8, qualification and canonical reports from one exact hosted run before accepting combined status.
  - Keep the API 8 one-button diagnostic route separate from the accepted API 7 player contract.
patterns-established:
  - Route reports bind package, browser, source snapshot and individual scenario identities.
  - Hosted evidence validates the authorized workflow ref and base branch, then checks API 7, API 8, qualification and canonical report digests and package/source/runner identities against the same run.
requirements-completed: [CI-03, BUILD-05, HOST-11]
coverage:
  - id: D1
    description: Canonical API 7 package and relocated-consumer gate followed by the complete API 8 regression.
    requirement: CI-03
    verification:
      - kind: integration
        ref: build/browser-host-worktree/all-20261121T055005Z-16519/api8-browser/canonical-route-report.json
        status: pass
      - kind: integration
        ref: build/browser-host-worktree/all-20261121T055005Z-16519/api8-browser/browser-qualification.json
        status: pass
    human_judgment: false
  - id: D2
    description: Hosted status accepts only authorized exact-source refs and keeps unbound hosted qualification pending.
    requirement: CI-03
    verification:
      - kind: unit
        ref: .planning/workstreams/browser-host/phases/10-api-7-web-package-and-relocated-consumer/evidence/10-hosted-ref-policy.md
        status: pass
      - kind: review
        ref: .planning/workstreams/browser-host/phases/10-api-7-web-package-and-relocated-consumer/10-02-REVIEW.md
        status: pass
    human_judgment: false
  - id: D3
    description: A relocated public API 7 consumer verifies package identity, generated fixture output, controls, refusal boundaries and path isolation.
    requirement: HOST-11
    verification:
      - kind: integration
        ref: build/browser-host-worktree/all-20261121T055005Z-16519/api7-package/consumer-report.json
        status: pass
    human_judgment: false
  - id: D4
    description: API 7 and API 8 package identities and their independent outputs remain distinct.
    requirement: BUILD-05
    verification:
      - kind: unit
        ref: tests/browser/profile-contract.test.mjs
        status: pass
      - kind: integration
        ref: .planning/workstreams/browser-host/phases/10-api-7-web-package-and-relocated-consumer/evidence/10-final-route.md
        status: pass
    human_judgment: false
duration: 25min
completed: 2026-11-21
status: complete
---

# Phase 10 Plan 10-02: Canonical API 7 and API 8 browser route

**The canonical browser route now validates the API 7 relocated consumer before the full API 8 Chrome regression, and hosted evidence is limited to authorized refs.**

## Accomplishments

- Added the exact API 7 package and installed-consumer check before the existing API 8 route without adding another workflow job or duplicate package builds.
- Kept the API 8 Linux/amd64 Chrome package and all eight scenario oracles intact. The canonical route passed once against an isolated dirty-worktree snapshot; the final route identity and limits are recorded in [route evidence](evidence/10-final-route.md).
- Ran the API 7 downstream consumer in a separate pinned SDK container with only the relocated package, copied consumer source, build/output and required evidence mounts. It passed all 16 input cases and guest-visible Reset/Select oracles, refused API 8/PAL and unsupported media/snapshot operations, and preserved its live session after refusal.
- Closed the hosted-ref and combined-artifact review findings. Pull requests must target `main` and use the matching PR merge ref; push and manual runs must use `refs/heads/main`; merge-group runs must use the main queue namespace. The canonical route emits bounded API 7, API 8 consumer and canonical report markers in the job log, and the validator binds them and the qualification aggregate to the same run, source, ref, workflow, job and attempt. See [hosted evidence](evidence/10-hosted-ref-policy.md).
- The independent code review is clean with zero findings; the independent phase verifier records goal-backward status in [10-VERIFICATION.md](10-VERIFICATION.md).

## Checks and evidence boundaries

- Canonical `scripts/check-browser-host-worktree.sh all` passed on local macOS arm64 through a Docker Linux/aarch64 daemon running Linux/amd64 emulation. The snapshot commit/tree and complete API 7/API 8 artifact identities are in [10-final-route.md](evidence/10-final-route.md).
- Current-source tests passed: 332/332 across browser docs, hosted evidence, profile contracts and qualification; 7/7 browser workflow contracts; JavaScript/shell syntax and focused whitespace checks passed.
- The broad `node --test tests/browser/*.test.mjs` diagnostic was interrupted after about 90 seconds while a test re-ran the full host-lifecycle route: 386 tests had passed, the separate native `scripts/check.sh` digest contract failed against the known unrelated dirty SHA, and the lifecycle test was canceled. This is not treated as a passing suite. The direct Phase 10 canonical route and the completed focused current-source groups are recorded separately.
- The preserved canonical route snapshot predates the hosted-ref and evidence-marker changes. Those changes update hosted report validation and log output only; they do not change package builds or API 7/API 8 browser execution. Their current-source evidence is the focused hosted validator and workflow contract suite.

## Limits and preservation

- Hosted qualification remains pending because the tested synthetic local snapshot has no authorized remote ref/workflow binding. No hosted dispatch occurred.
- Firefox remains at its single v2.2 attempt (`v2_2_attempts: 1`, `retries: 0`); no retry or API 8 one-button substitution occurred. Native Linux, hardware, publication, tag, and release qualification were not run.
- No Git commit was created because repository metadata is read-only in this session. Phase evidence and planning changes remain in the shared worktree, and unrelated dirty changes were preserved.

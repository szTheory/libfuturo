---
phase: quick-261110-ipp
plan: "01"
status: complete
subsystem: documentation
tags: [public-docs, evidence-links]
requires: []
provides:
  - Public Nesturbator load-case source link.
  - Product fixture page without an unavailable maintainer-local evidence link.
affects: [DOC-01, browser-host]
actuals:
  tokens: 650
  tasks: 2
  commits: 1
plan_head_before: 0a3216954c0bb4c815f6e3f575d8a5a13cddc71e
plan_head_after: 9a652ec0a7648a40a37833847180466a091fa1f2
tech-stack:
  added: []
  patterns: [public-doc links target shipped source]
key-decisions:
  - "Keep GSD evidence local; public product docs do not link to maintainer-only planning paths."
  - "Link the 307-case description to the source header that declares those cases."
requirements-completed: [DOC-01]
coverage:
  - id: D1
    description: "The Nesturbator profile points to the shipped load-case definitions and their counts still total 307."
    requirement: DOC-01
    verification:
      - kind: command
        ref: "inline Node assertion from 261110-ipp-PLAN.md"
        status: pass
    human_judgment: false
  - id: D2
    description: "Both edited product documents have resolving relative links and no maintainer-only .planning targets."
    requirement: DOC-01
    verification:
      - kind: command
        ref: "inline Node link check from 261110-ipp-PLAN.md"
        status: pass
      - kind: command
        ref: "git diff --check d2d6058 -- docs/nesturbator-profile.md docs/muhtari-snapshot-fixture.md"
        status: pass
    human_judgment: false
---

# Quick Summary: Public documentation links

Updated the Nesturbator profile's load-case reference to [`tests/nesturbator_load_cases.h`](../../../../../tests/nesturbator_load_cases.h), the public source header for the same 307 cases. Removed the Muhtari fixture page's link to the local machine-state report; the route limits remain unchanged and the evidence stays in `.planning`.

## Verification

- The case-count assertion confirmed the declared counts total 307.
- The relative-link check passed for both edited documents and rejected `.planning` targets.
- `git diff --check` passed for the two documentation files.
- No product code, test code, CI workflow, dependency, or hosted run changed.

## Commits

- `9a652ec` — repair public evidence links.

Human UAT: not required for this documentation-only correction.

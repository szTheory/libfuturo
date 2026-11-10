---
phase: 03-browser-qualification-and-linux-ci
plan: "01"
subsystem: testing
tags: [browser, CDP, Emscripten, Node.js, Linux]
requires:
  - phase: 02-real-browser-host
    provides: Installed public-consumer browser host scenarios
provides:
  - One relocated-consumer route for all seven browser qualification scenarios
  - Strict aggregate identity, result, stale-path, and cancellation controls
affects: [03-02, 03-03, 03-04, 03-05, VERIFY-01, VERIFY-02]
actuals:
  tokens: 20932
  tasks: 2
  commits: 4
commits: 4
plan_head_before: 06640197eee01a1a3f8a8c4c737ae0131a3af979
plan_head_after: 8161d597e3aa0075b0ba836d1cd0ddc9f178f285
tech-stack:
  added: []
  patterns: [Node built-in test controls, serial CDP child orchestration]
key-files:
  created:
    - tests/browser/qualification.mjs
    - tests/browser/qualification.test.mjs
    - .planning/workstreams/browser-host/phases/03-browser-qualification-and-linux-ci/03-01-tdd-red-evidence.json
    - .planning/workstreams/browser-host/phases/03-browser-qualification-and-linux-ci/03-01-task2-tdd-red-evidence.json
  modified:
    - scripts/check-browser-package.sh
    - scripts/check-browser-host-worktree.sh
    - tests/browser/cdp.mjs
key-decisions:
  - "Run each required scenario once against the same relocated JS/Wasm and browser identities."
  - "Reject malformed, mismatched, retried, stale, or incomplete evidence before an aggregate can pass."
  - "Keep worktree snapshots diagnostic and noncanonical; the clean archived-HEAD check belongs to Plan 03-05."
patterns-established:
  - "Qualification evidence is serial, identity-bound, and preserved under a unique per-run directory."
  - "Cancellation tests wait for a child readiness marker before exercising bounded SIGTERM/SIGKILL cleanup."
requirements-completed: []
coverage:
  - id: D1
    description: "Seven browser scenarios run serially against one relocated consumer and produce a noncanonical worktree diagnostic aggregate."
    requirement: VERIFY-01
    verification:
      - kind: e2e
        ref: "scripts/check-browser-host-worktree.sh all; build/browser-host-worktree/all-20261110T145117Z-71980/browser-qualification.json"
        status: pass
    human_judgment: false
  - id: D2
    description: "Aggregate validation and cancellation controls reject malformed evidence and bound child cleanup."
    requirement: VERIFY-02
    verification:
      - kind: unit
        ref: "node --test --test-reporter=tap tests/browser/qualification.test.mjs (42/42 pass)"
        status: pass
    human_judgment: false
duration: 162 min
completed: 2026-11-10
status: complete
---

# Phase 03 Plan 01: Browser Qualification and Linux CI Summary

**One relocated Muhtari consumer now runs seven serial Chromium scenarios with strict source, package, browser, and artifact identity plus a fail-closed aggregate validator.**

## Accomplishments

- Added one no-argument package route that builds and relocates once, then runs identity and six host scenarios without setup inside the scenario loop.
- Added aggregate validation and executable controls for result mutations, identity mismatches, stale paths, first-failure stopping, cancellation propagation, and bounded child cleanup.
- Preserved the diagnostic snapshot as explicitly noncanonical and retained per-scenario reports, logs, and provenance.

## Verification

- `scripts/check-browser-host-worktree.sh all` — PASS, seven scenarios each passed once against one relocated consumer. Aggregate run ID `1794322363892-1567-7a54d7e6c8`; source snapshot `fce21a5d25f9bcb008ad563f5798c8248f70f472`; elapsed 73.3 seconds. Evidence: `build/browser-host-worktree/all-20261110T145117Z-71980/`.
- `scripts/check-browser-host-worktree.sh host-ui` — PASS. The interruption evidence records a running-to-suspended context transition, 0 input buttons, queue 1 frame/800 samples before and 0 after, stopped sources 3→4, and the `audio-interrupted` lifecycle event. Evidence: `build/browser-host-worktree/host-ui-20261110T144755Z-42135/browser-report.json`.
- `node --test --test-reporter=tap tests/browser/qualification.test.mjs` — PASS, 42/42; the canonical container route also ran these controls before browser qualification and passed 42/42.
- `node --check tests/browser/qualification.mjs && node --check tests/browser/cdp.mjs && node --check tests/browser/qualification.test.mjs && bash -n scripts/check-browser-package.sh scripts/check-browser-host-worktree.sh && git diff --check` — PASS.
- No hosted CI or canonical archived-HEAD check was run. Plan 03-05 owns the clean-source check; hosted CI belongs to later Phase 3 work.

## Task Commits

1. Task 1 RED controls — `a44482c`; implementation — `ec9cf9e`.
2. Task 2 RED controls and evidence — `f42acb6`; implementation — `8161d59`.

The plan ledger records four task commits from `06640197eee01a1a3f8a8c4c737ae0131a3af979` through `8161d597e3aa0075b0ba836d1cd0ddc9f178f285`.

## TDD Evidence

- Task 1 RED evidence: `03-01-tdd-red-evidence.json`.
- Task 2 RED evidence: `03-01-task2-tdd-red-evidence.json`; it demonstrated that a changed ABI revision was previously accepted.

## Deviations from Plan

### Auto-fixed Issues

1. **[Rule 1 - Bug] Bound browser reports to core and ABI identity and reject malformed/stale evidence.** Added strict field typing, core/version/revision and ABI comparisons, and refusal of existing evidence directories. Verified by the independent mutation controls. Commit: `8161d59`.
2. **[Rule 1 - Test race] Stabilized cancellation and audio-interruption controls without removing assertions.** The cancellation child now signals readiness before the test aborts it. One full diagnostic run failed only `audio_interrupted`; the targeted UI run showed the real lifecycle event and queued source, so the UI check now waits for a nonempty active queue and reports sanitized before/after facts. The final full run passed. Commit: `8161d59`.

## Next Phase Readiness

Plan 03-02 can continue with observed provenance, link settings, and stage timings. `VERIFY-01` and `VERIFY-02` remain phase-level requirements until their clean-source and Linux CI acceptance work is complete.

## Self-Check: PASSED

The summary exists at the plan output path, and all four recorded task commits are ancestors of the current plan head.

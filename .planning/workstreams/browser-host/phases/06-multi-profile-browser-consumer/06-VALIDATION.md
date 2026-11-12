---
phase: "6"
slug: "multi-profile-browser-consumer"
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-11-11"
---

# Phase 6 — Validation Strategy

> Per-phase validation contract for fast feedback during execution.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Node.js built-in `node:test`; installed consumer and browser route use existing CMake/Emscripten/CDP harness |
| **Config file** | None for Node test runner |
| **Quick run command** | `node --test tests/browser/host-lifecycle.tdd.test.mjs tests/browser/battery-save-contract.test.mjs tests/browser/qualification.test.mjs` |
| **Full suite command** | `./scripts/check-browser-package.sh` (final unfiltered relocated-consumer route, after Phase 7 changes) |
| **Estimated runtime** | Focused Node suite expected under 30 seconds; measure first run. Existing full browser route historically took about 152 seconds. |

## Sampling Rate

- **After every task commit:** Run the smallest relevant Node test file; use the quick run command when changes cross host lifecycle, persistence, or result aggregation.
- **After each implementation wave:** Run the quick run command and the relevant relocated-package/build check.
- **Before phase verification:** Run all Phase 6 focused checks and one installed-consumer validation. Reserve the final unfiltered browser route for Phase 7 after the last relevant source change.
- **Max feedback latency:** Target under 30 seconds for focused checks; record actual timing before changing the target.

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| Pending plan decomposition | 01 | 1 | BUILD-04, HOST-06, HOST-07, HOST-08 | — | Validate exact public profile identity before content access; PAL performs no media/IndexedDB work | Node contracts + relocated consumer | See quick run command; planner must add requirement-specific assertions and update this row | Existing test files; new assertions planned | ⬜ pending |

*The planner must split this row into the actual task/requirement checks once PLAN.md tasks are created.*

## Wave 0 Requirements

- [ ] Add profile-set, switch/reset, PAL palette/pixel, PAL input/bounds, and zero-media assertions to existing Node contract/lifecycle tests.
- [ ] Add relocated-consumer checks for both profile pairs and the shipped palette notice; retain the existing Emscripten exports and artifact validation.
- [ ] Measure the quick Node suite once before using its feedback-latency estimate as evidence.

## Manual-Only Verifications

All in-scope Phase 6 behaviors have automated verification. No user-run UAT is planned.

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 30s measured
- [ ] `nyquist_compliant: true` set after implementation evidence

**Approval:** pending implementation

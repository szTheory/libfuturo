---
phase: "6"
slug: "multi-profile-browser-consumer"
status: complete
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-11"
---

# Phase 6 — Validation Strategy

> Per-phase validation contract for fast feedback during execution.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Node.js built-in `node:test`; installed consumer and browser route use existing CMake/Emscripten/CDP harness |
| **Config file** | None for Node test runner |
| **Quick run command** | `node --test tests/browser/battery-save-contract.test.mjs tests/browser/profile-contract.test.mjs tests/browser/qualification.test.mjs` (profile contract file created by 06-01 Task 2) |
| **Full suite command** | `./scripts/check-browser-package.sh` (final unfiltered relocated-consumer route, after Phase 7 changes) |
| **Estimated runtime** | Focused Node suite expected under 30 seconds; measure first run. Existing full browser route historically took about 152 seconds. |

## Sampling Rate

- **Before every task commit:** Run the smallest relevant Node test file; use the quick run command when changes cross host lifecycle, persistence, or result aggregation. Accept each task only after its required installed check also passes against the committed source.
- **After each implementation wave:** Run the quick run command and the relevant relocated-package/build check.
- **Before phase verification:** Run all Phase 6 focused checks and one installed-consumer validation. Reserve the final unfiltered browser route for Phase 7 after the last relevant source change.
- **Max feedback latency:** Target under 30 seconds for focused checks; record actual timing before changing the target.

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 06-01-01 | 01 | 1 | BUILD-04 | T-06-01 | Exact ordered package/source identity; installed prefix containment | Node docs + installed link | `node --test tests/browser/browser-docs-contract.test.mjs`; `./scripts/check-browser-package.sh --consumer-only` | Existing files | ✅ passed — 10/10 docs contracts and relocated consumer link; [06-01 summary](06-01-SUMMARY.md) |
| 06-01-02 | 01 | 1 | BUILD-04, HOST-06, HOST-07, HOST-08 | T-06-02 | Public validation before operations; active extents; C PAL media refusal | Node contracts + installed link | `node --test tests/browser/profile-contract.test.mjs tests/browser/battery-save-contract.test.mjs`; `./scripts/check-browser-package.sh --consumer-only` | Profile contracts created by task | ✅ passed — 33/33 contracts and relocated consumer; [06-01 summary](06-01-SUMMARY.md) |
| 06-02-01 | 02 | 2 | HOST-06, HOST-07, HOST-08 | T-06-04, T-06-05, T-06-07, T-06-08 | Active metadata/output; full independent palette oracle; zero PAL storage | Real-host VM contracts | `node --test tests/browser/battery-save-contract.test.mjs tests/browser/profile-contract.test.mjs` | Existing tests + new palette fixture | ✅ passed — 40/40 plus post-commit rerun; [06-02 summary](06-02-SUMMARY.md) |
| 06-02-02 | 02 | 2 | HOST-06, HOST-07, HOST-08 | T-06-06 | Generation-safe profile switch and committed-row preservation | Async VM contracts | `node --test tests/browser/battery-save-contract.test.mjs tests/browser/profile-contract.test.mjs tests/browser/qualification.test.mjs` | Existing + prior task | ✅ passed — 236/236 after final Phase 6 source; [06-02 summary](06-02-SUMMARY.md) |
| 06-03-01 | 03 | 3 | BUILD-04, HOST-06, HOST-07, HOST-08 | T-06-09, T-06-10 | Real moved C/Wasm PAL query/output; notice; no public media/IndexedDB | Node mutation + focused CDP | `node --test tests/browser/profile-contract.test.mjs tests/browser/qualification.test.mjs`; `bash scripts/check-browser-host-worktree.sh host-tracer` | Existing + prior tasks | ✅ passed — strict mutations and real PAL/NTSC route; see [focused checks](evidence/06-focused-checks.md) |
| 06-03-02 | 03 | 3 | BUILD-04, HOST-06, HOST-07, HOST-08 | T-06-11 | Current-source NTSC persistence/lifecycle regression; truthful evidence | Node + focused CDP | `node --test tests/browser/battery-save-contract.test.mjs tests/browser/profile-contract.test.mjs tests/browser/qualification.test.mjs tests/browser/browser-docs-contract.test.mjs tests/browser/workflow-contract.test.mjs`; `bash scripts/check-browser-host-worktree.sh host-lifecycle`; `bash scripts/check-browser-host-worktree.sh host-saves` | Existing + prior tasks | ✅ passed — 303/303 contracts and both focused browser routes on final host source; see [focused checks](evidence/06-focused-checks.md) |

The package/CDP commands are slower integration checks, not quick Node feedback. `host-lifecycle.tdd.test.mjs` itself launches Docker/Chrome (300-second process bound), so it is excluded from the quick command. Package commands require a clean committed source; use a clean isolated local checkout when unrelated shared-tree files exist. Worktree-helper reports remain labeled diagnostic snapshots. Phase 7 owns the single final unfiltered route and full old-build compatibility journey. Hosted results stay pending exact authorized source/ref/workflow binding.

## Wave 0 Requirements

- [ ] Add profile-set, switch/reset, PAL palette/pixel, PAL input/bounds, and zero-media assertions to existing Node contract/lifecycle tests.
- [ ] Add relocated-consumer checks for both profile pairs and the shipped palette notice; retain the existing Emscripten exports and artifact validation.
- [ ] Measure the quick Node suite once before using its feedback-latency estimate as evidence.

## Manual-Only Verifications

All in-scope Phase 6 behaviors have automated verification. No user-run UAT is planned.

## Validation Sign-Off

- [x] All tasks have `<automated>` verify or Wave 0 dependencies
- [x] Sampling continuity: no 3 consecutive tasks without automated verify
- [x] Wave 0 covers all MISSING references
- [x] No watch-mode flags
- [x] Feedback latency under 30 seconds measured (final 303-test contract group: 13.42 seconds)
- [x] `nyquist_compliant: true` set after implementation evidence

**Validation:** complete from recorded agent-run unit, installed-consumer and pinned-Chrome evidence. Hosted CI and Phase 7's final canonical/compatibility routes remain outside this phase's validation scope.

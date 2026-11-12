---
phase: "7"
slug: "pal-browser-qualification-and-guidance"
status: draft
nyquist_compliant: false
wave_0_complete: true
created: "2026-11-12"
---

# Phase 7 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution. This is planned coverage; no Phase 7 tests or browser routes have run.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Existing Node.js built-in `node:test`; relocated C/Wasm consumer and pinned Chrome through the existing Emscripten/CDP route |
| **Config file** | None for Node test runner; existing canonical script owns route pins |
| **Quick run command** | `node --test tests/browser/battery-save-contract.test.mjs tests/browser/profile-contract.test.mjs tests/browser/qualification.test.mjs` |
| **Full suite command** | `./scripts/check-browser-package.sh` — one final unfiltered route after final relevant source/docs commit |
| **Estimated runtime** | Target under 30 seconds for quick Node feedback, to be measured on Phase 7 source. Phase 6's final five-file group took 13.42 seconds; the historical full route took about 152 seconds. These are historical local measurements, not current or hosted results. |

## Sampling Rate

- **Before each task commit:** Run the task's smallest relevant Node command; use the quick group when storage, profile selection and report aggregation cross boundaries. Run the required focused browser check after fast contracts pass.
- **After Wave 1:** Node profile/report contracts plus one focused `host-tracer` diagnostic establish runtime profile capture; later mutation-only edits require the relevant Node rerun, not another unchanged browser run.
- **After Wave 2:** Quick contracts plus one focused `host-saves` diagnostic establish the full compatibility journey. Diagnose failures with targeted checks and bounded retests after fixes.
- **After Wave 3 / before phase verification:** The five-file Node group and final source/docs commit precede one final no-argument canonical route. Do not repeat the full route merely for bookkeeping or unchanged evidence.
- **Max feedback latency:** Target 30 seconds for quick contracts; record actual latency before changing the target. Package/browser commands are slower integration checks and use the existing bounded process/route timeouts.

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 07-01-01 | 01 | 1 | VERIFY-04 | T-07-01, T-07-02 | Runtime-selected profile pairs survive strict report validation/projection independently of package declaration | Node contracts + focused relocated CDP | `node --test tests/browser/profile-contract.test.mjs tests/browser/qualification.test.mjs`; `bash scripts/check-browser-host-worktree.sh host-tracer` | Existing files | ⬜ pending |
| 07-01-02 | 01 | 1 | VERIFY-04 | T-07-01, T-07-02 | Each scenario rejects absent/incorrect profile evidence; tracer order and sanitizer controls reject false/unsafe claims | Node one-fault mutations | `node --test tests/browser/profile-contract.test.mjs tests/browser/qualification.test.mjs` | Existing files | ⬜ pending |
| 07-02-01 | 02 | 2 | HOST-09, VERIFY-04 | T-07-03, T-07-04, T-07-05 | Valid historical identity refuses before import; trusted no-save play preserves full old row with no replacement/acknowledgment | Node storage/profile/report contracts and mandatory-field mutations | `node --test tests/browser/battery-save-contract.test.mjs tests/browser/profile-contract.test.mjs tests/browser/qualification.test.mjs` | Existing files | ⬜ pending |
| 07-02-02 | 02 | 2 | HOST-09, VERIFY-04 | T-07-03, T-07-04, T-07-05 | Confirmed selected deletion preserves independent row; current save/readback reloads before advance; private data stays in-page | Node mutations + focused real IndexedDB/CDP | `node --test tests/browser/battery-save-contract.test.mjs tests/browser/profile-contract.test.mjs tests/browser/qualification.test.mjs`; `bash scripts/check-browser-host-worktree.sh host-saves` | Existing files | ⬜ pending |
| 07-03-01 | 03 | 3 | DOC-03, VERIFY-04 | T-07-07 | Guide matches exact profiles, bounds, compatibility choices and evidence limits; mutations catch broadened/stale guidance | Node docs/workflow and regression contracts | `node --test tests/browser/battery-save-contract.test.mjs tests/browser/profile-contract.test.mjs tests/browser/qualification.test.mjs tests/browser/browser-docs-contract.test.mjs tests/browser/workflow-contract.test.mjs` | Existing files | ⬜ pending |
| 07-03-02 | 03 | 3 | HOST-09, VERIFY-04, DOC-03 | T-07-06, T-07-07, T-07-08 | Exact clean committed source, all eight attempt-one scenarios, relocated artifacts, profile/output/save/privacy evidence and honest hosted boundary | Canonical package + installed consumer + pinned-browser aggregate | `./scripts/check-browser-package.sh` | Existing script; evidence record created by task | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky. No row is an execution result until the agent records fresh evidence.*

The no-argument script rejects every untracked file. Plan 07-03 therefore uses a clean temporary verification clone at the exact final source SHA/tree, preserving unrelated files in the shared checkout. Focused worktree-helper reports remain diagnostic snapshots. Final acceptance must inspect all eight child results and the strict aggregate; a selected-scenario pass cannot substitute for it.

## Required Failure Controls

- **Selected profiles:** For each scenario, absent/incorrect selected-profile evidence fails; malformed/extra/crossed pairs and wrong tracer order fail. Safe projection preserves only reviewed pair fields.
- **Legacy row:** Historical validity and build-mismatch refusal are explicit required observations, not an arbitrary damaged-row refusal. Missing/false legacy identity, refusal preservation or no-save observations fail.
- **User choices:** Actual trusted positive no-save play cannot import, replace or acknowledge the old row. Confirmed selected deletion preserves an independent row; missing/false post-delete current-save and pre-advance-restore observations fail.
- **Existing regressions:** Retain PAL last-pixel/raster/cadence/PCM/bounded-audio/no-media/no-IndexedDB controls, NTSC save/reload/continuation, abort, stale-writer, selected-delete and privacy checks.
- **Aggregate integrity:** Preserve the exact eight-scenario inventory, one attempt, empty retry history, exact run/source/build/fixture/browser/served-artifact binding, and rejection of missing/failed/skipped/cancelled/mismatched/unsafe evidence.
- **Guidance:** One-fault docs mutations cover preserved old saves, explicit no-save/deletion choices, current-build reload and exact unsupported/evidence limits; workflow contracts retain the existing single Linux job and canonical invocation.

## Wave 0 Requirements

Existing infrastructure covers all phase requirements. All referenced test files, route scripts and browser/store seams already exist; no framework install, scaffold, new dependency or product test API is required. Plans 07-01 and 07-02 add the new required observations, fixtures and mutation cases before accepting their behavior; Plan 07-03 extends the existing docs contract.

- [x] Ground all automated command paths in existing files.
- [x] Map every task and HOST-09/VERIFY-04/DOC-03 to automated verification.
- [x] Separate cheap contract feedback, focused diagnostics and one final canonical route.
- [x] Preserve hosted execution as pending until exact tested-source/ref/workflow binding; no unchanged remote discovery is required.

## Manual-Only Verifications

All in-scope phase behaviors have automated verification. No maintainer-run UAT is planned. Hosted CI execution is an external source/ref gate, not a manual verification substitute; local success cannot mark it passed.

## Validation Sign-Off

- [x] All tasks have `<automated>` verify; no missing test-file dependencies.
- [x] Sampling continuity: every task has automated feedback.
- [x] Wave 0 covers all infrastructure references.
- [x] No watch-mode flags or scenario retries.
- [ ] Current-source feedback latency measured against the 30-second target.
- [ ] Focused actual-browser profile and full save-choice journeys pass.
- [ ] Final exact-source unfiltered canonical aggregate passes with all required controls.
- [ ] `nyquist_compliant: true` set after implementation evidence and validation review.

**Approval:** Pending execution and validation review. `status: draft` and `nyquist_compliant: false` deliberately prevent this strategy from being mistaken for completed qualification.

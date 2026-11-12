---
phase: "7"
slug: "pal-browser-qualification-and-guidance"
status: complete
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-12"
completed: "2026-11-12"
---

# Phase 7 — Validation Strategy

> Phase 7 validation record. All planned task checks have passing automated evidence; the local final route is qualified for its exact pinned consumer and browser scope.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Existing Node.js built-in `node:test`; relocated C/Wasm consumer and pinned Chrome through the existing Emscripten/CDP route |
| **Config file** | None for Node test runner; existing canonical script owns route pins |
| **Quick run command** | `node --test tests/browser/battery-save-contract.test.mjs tests/browser/profile-contract.test.mjs tests/browser/qualification.test.mjs tests/browser/browser-docs-contract.test.mjs tests/browser/workflow-contract.test.mjs` |
| **Full suite command** | `./scripts/check-browser-package.sh` — one final unfiltered route after final relevant source/docs commit |
| **Measured runtime** | The five-file quick group passed 361/361 in 13.85 seconds on the reviewed Phase 7 source. It meets the 30-second target. The final local browser route took 152.42 seconds; hosted queue/run timing is unavailable. |

## Sampling Rate

- **Before each task commit:** The planned focused Node commands passed. Focused browser checks followed their fast contracts: `host-tracer` after Wave 1 and `host-saves` after Wave 2.
- **After Wave 1:** Profile/report contracts and the relocated `host-tracer` diagnostic passed; the observed sequence was NTSC → PAL → NTSC.
- **After Wave 2:** Storage/profile/report contracts passed 287/287 and the relocated `host-saves` journey passed, including the privacy scan and old-save choices.
- **After Wave 3 / before phase verification:** The five-file Node group passed 307/307; one no-argument canonical route passed all eight scenarios on attempt one at `66e849c`.
- **Review follow-up:** Independent review found three report-evidence gaps. After fixes in `d181005`, the five-file group passed 361/361, focused `host-content` passed, and the clean exact-source no-argument route again passed all eight scenarios on attempt one.
- **Max feedback latency:** Target 30 seconds for quick contracts; the reviewed five-file suite took 13.85 seconds. The 152.42-second package/browser route is an integration check, not quick feedback.

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 07-01-01 | 01 | 1 | VERIFY-04 | T-07-01, T-07-02 | Runtime-selected profile pairs survive strict report validation/projection independently of package declaration | Node contracts + focused relocated CDP | `node --test tests/browser/profile-contract.test.mjs tests/browser/qualification.test.mjs`; `bash scripts/check-browser-host-worktree.sh host-tracer` | Existing files | ✅ passed — profile contracts and relocated tracer; observed NTSC→PAL→NTSC in [07-01 summary](07-01-SUMMARY.md) and [browser report](../../../../../build/browser-host-worktree/host-tracer-20261112T063710Z-36726/browser-report.json) |
| 07-01-02 | 01 | 1 | VERIFY-04 | T-07-01, T-07-02 | Each scenario rejects absent/incorrect profile evidence; tracer order and sanitizer controls reject false/unsafe claims | Node one-fault mutations | `node --test tests/browser/profile-contract.test.mjs tests/browser/qualification.test.mjs` | Existing files | ✅ passed — missing, malformed, crossed, extra, reordered and unsafe-field mutations; [07-01 summary](07-01-SUMMARY.md) |
| 07-02-01 | 02 | 2 | HOST-09, VERIFY-04 | T-07-03, T-07-04, T-07-05 | Valid historical identity refuses before import; trusted no-save play preserves full old row with no replacement/acknowledgment | Node storage/profile/report contracts and mandatory-field mutations | `node --test tests/browser/battery-save-contract.test.mjs tests/browser/profile-contract.test.mjs tests/browser/qualification.test.mjs` | Existing files | ✅ passed — valid historical row, build-only refusal, trusted no-save play and preserved row; [07-02 summary](07-02-SUMMARY.md) |
| 07-02-02 | 02 | 2 | HOST-09, VERIFY-04 | T-07-03, T-07-04, T-07-05 | Confirmed selected deletion preserves independent row; current save/readback reloads before advance; private data stays in-page | Node mutations + focused real IndexedDB/CDP | `node --test tests/browser/battery-save-contract.test.mjs tests/browser/profile-contract.test.mjs tests/browser/qualification.test.mjs`; `bash scripts/check-browser-host-worktree.sh host-saves` | Existing files | ✅ passed — contracts 287/287; relocated save route and privacy scan passed; [07-02 summary](07-02-SUMMARY.md) |
| 07-03-01 | 03 | 3 | DOC-03, VERIFY-04 | T-07-07 | Guide matches exact profiles, bounds, compatibility choices and evidence limits; mutations catch broadened/stale guidance | Node docs/workflow and regression contracts | `node --test tests/browser/battery-save-contract.test.mjs tests/browser/profile-contract.test.mjs tests/browser/qualification.test.mjs tests/browser/browser-docs-contract.test.mjs tests/browser/workflow-contract.test.mjs` | Existing files | ✅ passed — final five-file group 307/307; [07-03 summary](07-03-SUMMARY.md) |
| 07-03-02 | 03 | 3 | HOST-09, VERIFY-04, DOC-03 | T-07-06, T-07-07, T-07-08 | Exact clean committed source, all eight attempt-one scenarios, relocated artifacts, profile/output/save/privacy evidence and honest hosted boundary | Canonical package + installed consumer + pinned-browser aggregate | `./scripts/check-browser-package.sh` | Existing script; evidence record created by task and refreshed after review fixes | ✅ passed — 8/8 on attempt one, latest source `d181005`, `qualification-pass`; [final route evidence](evidence/07-final-route.md) |

*Status: ✅ green · ❌ red · ⚠️ flaky. Rows link to the phase's recorded execution evidence.*

The no-argument script rejects every untracked file. Plan 07-03 therefore used clean temporary verification clones at exact source SHAs/trees, preserving unrelated files in the shared checkout. The latest aggregate and all eight child reports passed on `d181005`; no scenario retry occurred. The final requalification followed three independent review findings and their fixes. The first candidate's aggregate failure due to missing package profile-set wiring was fixed and requalified at `66e849c`; details and the current exact-source artifacts are in the [final route evidence](evidence/07-final-route.md).

## Required Failure Controls

- **Selected profiles:** For each scenario, absent/incorrect selected-profile evidence fails; malformed/extra/crossed pairs and wrong tracer order fail. Safe projection preserves only reviewed pair fields.
- **Legacy row:** Historical validity and build-mismatch refusal are explicit required observations, not an arbitrary damaged-row refusal. Missing/false legacy identity, refusal preservation or no-save observations fail.
- **User choices:** Actual trusted positive no-save play cannot import, replace or acknowledge the old row. Confirmed selected deletion preserves an independent row; missing/false post-delete current-save and pre-advance-restore observations fail.
- **Existing regressions:** Retain PAL last-pixel/raster/cadence/PCM/bounded-audio/no-media/no-IndexedDB controls, NTSC save/reload/continuation, abort, stale-writer, selected-delete and privacy checks.
- **Aggregate integrity:** Preserve the exact eight-scenario inventory, one attempt, empty retry history, exact run/source/build/fixture/browser/served-artifact binding, and rejection of missing/failed/skipped/cancelled/mismatched/unsafe evidence.
- **Guidance:** One-fault docs mutations cover preserved old saves, explicit no-save/deletion choices, current-build reload and exact unsupported/evidence limits; workflow contracts retain the existing single Linux job and canonical invocation.

## Wave 0 Requirements

Existing infrastructure covers all phase requirements. All referenced test files, route scripts and browser/store seams already exist; no framework install, scaffold, new dependency or product test API was required. Plans 07-01 and 07-02 added required observations, fixtures and mutation cases; Plan 07-03 extended the existing docs contract.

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
- [x] Current-source feedback latency measured at 13.85 seconds against the 30-second target.
- [x] Focused actual-browser profile and full save-choice journeys pass.
- [x] Final exact-source unfiltered canonical aggregate passes with all required controls after review fixes.
- [x] `nyquist_compliant: true` set after implementation evidence and validation review.

**Validation review:** Complete. All six planned task checks are covered by passing automated evidence, and the exact-source local aggregate passed. No in-scope behavior requires maintainer UAT. Hosted CI remains pending exact source/ref/workflow authorization; branch-protection enforcement remains unverified. Those external boundaries are recorded in [final route evidence](evidence/07-final-route.md) and are not represented as local validation failures.

---
phase: "10"
slug: "fresh-process-restore-and-independent-save-revisions"
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-17"
---

# Phase 10 — Validation Strategy

> Actual acceptance map for the final Phase 10 source-consumer gate. It passed on fingerprint 447f3082cf39b9e88d4e469db7dd23c67f9032af652b8f2a86c7fb491df958f2; all selected tests passed with zero skips.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CMake + CTest; public source consumer, exact inventory/JUnit and source fingerprint gate |
| **Build tree** | `build/gabbaboy-snapshot-phase9` |
| **Quick run command** | `bash scripts/check-gabbaboy-snapshot.sh --fresh-process-focused` (added in Plan 10-02) |
| **Full suite command** | `bash scripts/check-gabbaboy-snapshot.sh --fresh-process` (added in Plan 10-02) |
| **Target** | Local macOS arm64 only; no hosted, installed-relocation, or alternate-platform qualification |

## Sampling Rate

- After adding the producer/restorer: compile the changed public consumer object, link `gabbaboy_source_consumer`, then run the single fresh-process CTest.
- After adding pre-rename preservation: run the combined journey with existing snapshot/save regressions.
- After adding wrong-oracle controls: run journey and oracle-control CTests together; require ordinary class-specific exit 1 and no success marker for each negative.
- After adding the fresh-process modes: run the exact ten-test focused set with JSON/JUnit membership and unchanged source fingerprint.
- After review fixes: rerun affected object/link preflight and focused mode, then run the full `--fresh-process` route once on final inputs.

## Per-Task Verification Map

| Task ID | Plan | Requirement | Threat Ref | Behavior to prove | Test type | Planned command | Status |
|---------|------|-------------|------------|-------------------|-----------|-----------------|--------|
| 10-01-01 | 01 | SNAP-03, SAVE-01/02, CONS-01 | T-10-01, T-10-03, T-10-04 | Producer captures R2 and records R3; a different normal-exit process imports R3 and restores R2 before positive work; full-span R2 coexists with unchanged R3 envelope/ack; explicit R2 is reopened before acknowledgment; literal continuation passes. | CTest | `ctest --test-dir build/gabbaboy-snapshot-phase9 --output-on-failure --no-tests=error -R '^gabbaboy_source_snapshot_save_restart$'` | pass |
| 10-01-02 | 01 | SAVE-01/02, CONS-01 | T-10-02, T-10-04 | Injected pre-rename R2 write failure preserves exact R3 record, acknowledgment and live R2; stage is removed; explicit restage/verified replacement and existing snapshot/save refusals pass. | CTest | `ctest --test-dir build/gabbaboy-snapshot-phase9 --output-on-failure --no-tests=error -R '^gabbaboy_source_(snapshot_save_restart|save_restart|save_envelope_refusals|snapshot_replay|snapshot_capture|snapshot_refusals|snapshot_oracle_controls)$'` | pass |
| 10-02-01 | 02 | SNAP-03, SAVE-01/02, CONS-01 | T-10-06, T-10-09 | Four independent wrong expectations reach real media/envelope/ack/continuation comparisons and fail ordinarily with exact class diagnostics; positive precursor and required membership pass. | CTest / oracle controls | `ctest --test-dir build/gabbaboy-snapshot-phase9 --output-on-failure --no-tests=error -R '^gabbaboy_source_snapshot_save_(restart|oracle_controls)$'` | pass |
| 10-02-02 | 02 | SNAP-03, SAVE-01/02, CONS-01 | T-10-07, T-10-08 | Exact ten-test fresh-process inventory/JUnit and target map pass with no skip and one unchanged source fingerprint; full mode is configured for final phase qualification. | Source gate | `bash scripts/check-gabbaboy-snapshot.sh --fresh-process-focused` | pass |
| 10-03-01 | 03 | SNAP-03, SAVE-01/02, CONS-01 | T-10-01 through T-10-09 | Scoped review closes blocking implementation/evidence findings; final focused feedback matches reviewed source. | Review + source gate | `bash scripts/check-gabbaboy-snapshot.sh --fresh-process-focused` | pass |
| 10-03-02 | 03 | SNAP-03, SAVE-01/02, CONS-01 | T-10-10, T-10-11 | Current full source/default-off/API 8/focused inventories, identities and process evidence pass on one final fingerprint; qualification, security and validation records match actual results and limits. | Canonical source gate | `bash scripts/check-gabbaboy-snapshot.sh --fresh-process` | pass |

## Wave 0 Requirements

The existing public source consumer, snapshot API, generated MBC1 fixture, save-envelope helpers and CMake/CTest infrastructure cover the phase. Phase 10 adds the combined route and its required controls; no dependency or manual environment setup is planned.

## Manual-Only Verifications

None planned. The acceptance path is generated-content public-consumer behavior on local macOS arm64.

## Validation Sign-Off

- [x] Every planned task has an automated check.
- [x] The ten-test focused inventory and complete JUnit membership pass.
- [x] Final source fingerprint is unchanged across qualification stages.
- [x] Negative controls fail ordinarily with the intended class diagnostic.
- [x] No user-only acceptance step is required.
- [x] Set `nyquist_compliant: true` only after execution evidence is recorded and checked.


The main route passed 50/50 tests, default-off 1/1, API 8 9/9, and focused 10/10. No tests were skipped. This phase proves the local source consumer only; relocated installed-consumer qualification remains Phase 11.

## Validation Audit 2026-11-17

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |

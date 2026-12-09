---
phase: 07-cgb-mbc1-battery-save-and-restart
plan: "02"
subsystem: host-persistence
tags: [gabbaboy, cgb, mbc1, save-envelope, recovery, installed-consumer]
requires:
  - phase: 07
    plan: "01"
    provides: exact CGB MBC1 fixture and source-consumer route
provides:
  - Source-consumer refusal, oracle-negative, restart, and pre-rename recovery checks
  - Tracked focused installed-consumer route with eight passing CGB MBC1 cases and exact CTest results
affects: [07-03]
actuals:
  tokens: "not separately measurable: scoped files overlap Plan 07-01 and shared dirty edits"
  tasks: 2
  commits: 0
tech-stack:
  added: []
  patterns:
    - Complete save-envelope validation before native import with prior record and acknowledgment preservation
    - Fresh-process recovery after controlled pre-rename replacement failure
    - Relocated installed qualification requires per-child checkout, build, and staging read denial
key-files:
  created:
    - .planning/workstreams/gabbaboy/phases/07-cgb-mbc1-battery-save-and-restart/07-02-SUMMARY.md
  modified:
    - tests/installed-consumer/gabbaboy_session.c
    - CMakeLists.txt
    - cmake/ExpectGabbaBoySaveRestart.cmake
    - tests/installed-consumer/CMakeLists.txt
    - cmake/ExpectGabbaBoyPackage.cmake
    - tests/installed-consumer/relocate-gabbaboy.sh
    - .planning/workstreams/gabbaboy/STATE.md
    - .planning/workstreams/gabbaboy/ROADMAP.md
    - .planning/workstreams/gabbaboy/REQUIREMENTS.md
    - .planning/workstreams/gabbaboy/state.json
decisions:
  - Keep the required process-scoped path denial; the runner's elevated execution allowance applied it successfully after the default runtime rejected profiles.
metrics:
  duration: not recorded
  completed: 2026-11-18
  tasks: 2 of 2 verified
  commits: 0
status: complete
requirements-completed: [SAVE-10, SAVE-11, SAVE-12, CONS-07]
requirements-pending: [COMPAT-07]
---

# Phase 7 Plan 02: CGB MBC1 Save Refusal and Recovery Through Source and Installed Consumers

**Source and relocated installed consumers now prove repeated malformed and foreign record refusal, fresh-process restart, and recovery after a controlled pre-rename failure, with the installed child denied checkout, build, and original staging reads.**

## Task Outcomes

### Task 1 — Complete-record refusals and fresh-process recovery: verified

- The CGB MBC1 route exercises malformed envelope fields, invalid extents, and foreign DMG MBC1 and CGB MBC5 identities with the same 8 KiB media extent. Refusals must make zero imports and preserve guest media, generation, selected envelope, acknowledgment, and continuation; one foreign refusal is repeated on the same guest.
- The controlled pre-rename failure preserves the previous envelope and acknowledgment byte-for-byte, removes the failed writer's stage, then restores and continues in a separate process without changing the retained record.
- Wrong progress, tail, identity, and refusal-helper controls fail ordinarily without emitting a success marker.
- The four focused source CTests passed: restart, envelope refusals, recovery, and oracle controls.

### Task 2 — Relocated installed consumer: verified

- The generated CGB MBC1 fixture passed its exact 32 KiB header/checksum check. The configured pinned source build passed the source preflight and rebuilt its consumer.
- `cmake --install` produced the moved package. The staged consumer passed syntax-only compilation against the moved public headers. The staged fixture emitter built and reproduced the exact CGB MBC1 fixture digest.
- The initial default-runtime attempt stopped before downstream configure when `sandbox-exec` returned `sandbox_apply: Operation not permitted`; a minimal allow-default profile failed the same way. That diagnostic is retained at `/private/tmp/libfuturo-gabbaboy-relocate.dxhDFMkH`.
- The parent reran the exact focused route once with the runner's elevated execution allowance. This remediation allowed the existing child sandbox to deny checkout, build, and original staging reads while the parent retained read access. All eight installed CGB MBC1 tests passed.
- The successful report at `build/gabbaboy/relocation-reports/libfuturo-gabbaboy-relocate.AIhv8wbZ/installed-route.report` has SHA-256 `840efc82f4a2814b80c65e614bb75049b39d6201f464b3bc8cb6786abf3bf491`. Its inventory records all 41 installed GabbaBoy cases, its selected CTest log and JUnit contain exactly the eight focused cases with 8/8 passed and no failures or skips, and the evidence hashes match the retained artifacts.

## Verification

- PASS — `bash scripts/check-gabbaboy-cgb-mbc1-preflight.sh --fixture-only`
- PASS — `bash scripts/check-gabbaboy-cgb-mbc1-preflight.sh --source build/gabbaboy`
- PASS — `ctest --test-dir build/gabbaboy --no-tests=error --output-on-failure -R '^gabbaboy_source_cgb_mbc1_save_(restart|envelope_refusals|recovery|oracle_controls)$'` (4/4)
- PASS — the retained `build/gabbaboy/Testing/Temporary/LastTest.log` has a `Test Pass Reason` for each focused source case; `LastTestsFailed.log` is older residual metadata from the preceding attempt.
- PASS — `sh -n tests/installed-consumer/relocate-gabbaboy.sh`
- PASS — `sh tests/installed-consumer/relocate-gabbaboy.sh --check-ctest-pass-parser`; accepted a padded dotted Passed row and rejected same-name Failed and Not Run rows.
- PASS — `sh tests/installed-consumer/relocate-gabbaboy.sh --preflight-cgb-mbc1 build/gabbaboy`, rerun once by the parent under the runner's elevated execution allowance; all eight installed CGB MBC1 cases passed with per-child path denial.
- PASS — report verification checked the recorded report SHA-256, exact 41-case inventory, eight matching JUnit and CTest results, artifact hashes, and checkout/build/staging denial.
- NOT RUN — full installed consumer suite, canonical aggregate, hosted CI, hardware, Playstead, release, and sibling-repository work.

## Successful Installed Artifact Identity

The successful report binds the run to source commit `2f9c97c954a9c8489fc5ba59ba5b145ba38a7fea`, worktree fingerprint `sha256:2c0741ce88d16e06b3504ed4dbc9fcf86c99b9d0ab468c316196a8c9b2c72649`, and pinned GabbaBoy source `a3f3390451f9a893aa47475f15a722ada86daaa6`. The fixture is 32,768 bytes with SHA-256 `650f7d8d7782862ea07db1bcdf0c4c48ca72c096051af3d8ef51f266473d4fc2`; its staged builder, checker, and oracle hashes are recorded in the report. The moved LibFuturo archive is `sha256:9013d3c6582c02ea8fe6ac86e46cef769f067a6868869e28cf7619177db04076`, and the GabbaBoy archive is `sha256:a822f7137d3e7e375f9d00557a8f08dab07b1959b87cfdd7989f8fed9ad00e57`. The executed installed consumer is `sha256:9e969b24c108df9c6762ddc52a899a49dfa4f56c16986896f60933ff33b1068f`; the unsanitized link check is `sha256:ee51823da985c70c043f226f5315e5a809e511c9b88380fb9b627fed01f2d4b6`.

## Deviations and Remaining Work

- The default runtime rejected sandbox profile application, but the runner's elevated execution allowance established the required per-process denial for the one scoped rerun. No permissions on the live checkout, build, or stage were changed.
- The tracked relocation owner now includes the focused eight-case CGB MBC1 mode and exact inventory/JUnit/log parser. The full installed inventory was updated to 41 cases, and the CGB MBC5 installed preflight is aligned to behavior revision 3.
- Task 1 is marked `tdd=true`, but the shared source edits were already present when the passing CTests were run; no separate RED-only run was captured, so this execution does not claim a full RED/GREEN/REFACTOR sequence.
- No files were staged or committed, per the explicit no-Git-mutation boundary. All edits remain in the shared checkout; no unrelated dirty edits were reverted.
- SAVE-10, SAVE-11, SAVE-12, and CONS-07 are complete from the source and focused installed evidence. COMPAT-07 remains pending for the compatibility route in Plan 07-03.

## Self-Check: PASSED

- Summary file exists at the planned workstream phase path.
- The required verification and the first failing installed stage are recorded with their actual outcomes.
- The successful installed report hash, 8/8 selected results, and per-process isolation facts were checked against the retained evidence bundle.
- Plan 07-02 is complete; workstream progress is 2/3 plans, with canonical compatibility and documentation work remaining in Plan 07-03.

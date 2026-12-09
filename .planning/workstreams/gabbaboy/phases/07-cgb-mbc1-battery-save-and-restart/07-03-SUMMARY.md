---
phase: 07-cgb-mbc1-battery-save-and-restart
plan: "03"
subsystem: core-profiles
tags: [gabbaboy, cgb, mbc1, qualification, evidence, documentation]
requires:
  - phase: 07
    plan: "02"
    provides: focused source and relocated installed CGB MBC1 consumers
provides:
  - Canonical exact-result checks and adversarial paired-report controls
  - Public CGB MBC1 support contract and fixture provenance linked to final qualification
  - Deep review findings dispositioned and public guide wording reconciled
  - Passing current-source canonical and sequential API 8 qualification with retained evidence
affects: [gabbaboy-cgb-support, v1.6-qualification]
requirements-completed: [COMPAT-07, CHECK-03, DOC-07]
requirements-pending: []
actuals:
  tokens: "not separately measurable: shared uncommitted changes overlap Plans 07-01 and 07-02"
  tasks: 3
  commits: 0
  plan_head_before: 2f9c97c954a9c8489fc5ba59ba5b145ba38a7fea
  plan_head_after: 2f9c97c954a9c8489fc5ba59ba5b145ba38a7fea
tech-stack:
  added: []
  patterns:
    - Paired source/installed evidence validated against current source and artifact identities
    - Adversarial report controls mutate one evidence property at a time
key-files:
  created:
    - .planning/workstreams/gabbaboy/phases/07-cgb-mbc1-battery-save-and-restart/07-03-SUMMARY.md
    - .planning/workstreams/gabbaboy/phases/07-cgb-mbc1-battery-save-and-restart/07-VERIFICATION.md
    - .planning/workstreams/gabbaboy/phases/07-cgb-mbc1-battery-save-and-restart/07-REVIEW.md
    - .planning/workstreams/gabbaboy/phases/07-cgb-mbc1-battery-save-and-restart/07-REVIEW-DISPOSITION.md
    - .planning/workstreams/gabbaboy/phases/07-cgb-mbc1-battery-save-and-restart/07-REVIEW-FOLLOWUP.md
  modified:
    - scripts/check.sh
    - cmake/ValidateGabbaBoyResults.cmake
    - tests/gabbaboy_result_controls.cmake
    - tests/installed-consumer/relocate-gabbaboy.sh
    - docs/gabbaboy-profile.md
    - docs/support/gabbaboy-cgb-v1.md
    - tests/fixtures/gabbaboy/README.md
    - cmake/CheckContract.cmake
    - .planning/workstreams/gabbaboy/REQUIREMENTS.md
    - .planning/workstreams/gabbaboy/ROADMAP.md
    - .planning/workstreams/gabbaboy/STATE.md
    - .planning/workstreams/gabbaboy/phases/07-cgb-mbc1-battery-save-and-restart/07-QUALIFICATION.md
    - .planning/workstreams/gabbaboy/phases/07-cgb-mbc1-battery-save-and-restart/07-VALIDATION.md
decisions:
  - Qualify only the selected generated native-CGB MBC1 fixture through the pinned source and relocated installed consumer on local Darwin/arm64.
  - Preserve the full route captures and no-commit boundary; do not expand to hosted, hardware, Playstead, other-platform, or release claims.
metrics:
  duration: "canonical pair 6m 08s; sequential API 8 1m 11s"
  completed: 2026-11-19
  status: completed
status: completed
---

# Phase 7 Plan 03: Canonical Evidence, Adversarial Controls, and Support Contract

**The exact source/installed pair and sequential API 8 route pass for the selected local qualification scope.**

## Task outcomes

### Task 1 — Required evidence producer and validator controls: passed

- Extended the canonical source and relocated installed evidence with the exact eight CGB MBC1 tests, route-specific results, emitted fixture bytes, and builder/checker/oracle identities.
- Strengthened the paired report validator and synthetic controls for missing, failed, skipped, stale, substituted, misattributed, and reused-process evidence.
- Updated CGB MBC5 revision-3 expectations and repaired test harness assumptions for the newly supported CGB MBC1 tuple. The focused `gabbaboy_result_controls` suite accepts the valid pair, rejects the reason-specific mutations, and leaves accepted evidence unchanged on repeat validation.
- The full canonical check later exposed a stale CGB STOP compatibility marker (`behavior=2` while the current contract requires `behavior=3`). The producer and its exact CTest expression were corrected; the focused source STOP test passed 1/1.

### Task 2 — Public contract and fixture provenance: passed

- Updated the GabbaBoy profile guide, CGB support record, and fixture provenance with the exact `$80/$03/$00/$02` native-CGB tuple, API 1/behavior 3, the distinct `gabbaboy-cgb-mbc1-battery-v1` identity, 8,192-byte media span, host-owned validation/import ordering, controlled pre-rename recovery, provenance hashes, and claim limits.
- The support record links the final bounded Phase 7 qualification and states its local generated-fixture limits.
- The core-free fixture preflight and `cmake -P cmake/CheckContract.cmake` passed.
- Marked DOC-07 complete because its required documentation contract and explicit evidence boundary passed. At that point COMPAT-07 and CHECK-03 remained pending the canonical route completed in Task 3.

### Task 3 — Current canonical and sequential API 8 qualification: passed

- The plan's bounded retry ran at commit `2f9c97c954a9c8489fc5ba59ba5b145ba38a7fea`, fingerprint `sha256:283b65b92dcbcd484e4c7a36198ce74a380761514d5c05d9278cf7e739ba1b74`, with matching before/after identities. CTest passed 90/90 in 369.84s, but required-result aggregation failed 3 of 103 rows because the current CGB STOP marker still reported behavior 2. The behavior-3 correction passed its focused CTest and changed the fingerprint to `sha256:2f73d66403676cd50f44f997a983245b418df4c50d270f8bf7ac9eb3f722a861`.
- The separately authorized full pair at fingerprint `sha256:2f73d664…` passed CTest 90/90 but failed 2 of 103 required results because the installed report omitted the builder/checker source references; API 8 stayed gated. That producer repair passed the focused eight-case installed route at fingerprint `sha256:9ba9e425…`.
- A subsequent bounded pair at `9ba9e425…` passed CTest 90/90 in 294.23s but exposed a second report-producer omission: all eight MBC1 summary marker fields were absent even though the installed log markers and fresh-process checks had passed. The validator stayed strict, and API 8 stayed gated. The producer now writes those exact fields only after the log/PID checks pass, asserts one copy of each, and has a missing-field negative control.
- The focused relocated CGB MBC1 route after this repair passed 8/8 and emitted all eight exact summary fields once. Its report is `build/gabbaboy/relocation-reports/libfuturo-gabbaboy-relocate.Dw5yuGTg/installed-route.report` (SHA-256 `681a7549a1a343a9fed53474d1ef58a975a339dbf7ee8e7682910e3075035ea8`) at fingerprint `sha256:c577e4dc539f94b1c1841d18b3a437db9193c7e054431a3c47c9a408de902580`.
- The first passing guarded pair at `c577e4dc…` ran at the same commit/fingerprint with matching before/after identities. Canonical CTest passed 90/90 in 275.71s; required-result validation accepted 103/103. The installed GabbaBoy route recorded 41/41 cases. The wrapper then ran API 8 `api8-20261119T034608Z-97507`: source CTest 17/17, installed CTest 7/7, and required results 2/2.
- The milestone integration audit then found the optional CGB MBC5 preflight selected the full 41-case installed test set instead of its eight-case filter; its collector also expected behavior revision 2 and a retired two-path denial record. These harness expectations were corrected. The source preflight and focused installed CGB MBC5 route passed 8/8, with checkout/build/staging denial and behavior revision 3 recorded.
- Final qualification was repeated at commit `2f9c97c954a9c8489fc5ba59ba5b145ba38a7fea`, fingerprint `sha256:cbb7c28e6fc9586fbc2db21eeca8b2367fc1c7e55c6b98422a91e077d02b4f65`. CTest passed 90/90 in 283.50s, required results passed 103/103, and API 8 `api8-20261119T042841Z-20519` passed source 17/17, installed 7/7, and required results 2/2. The 142-file retained evidence manifest SHA-256 is `067726a3c93ab5d4d3b954fc2d873dc259fee02ae6492f6bda19bc99f2222d5a`. Current report identities are in [07-QUALIFICATION.md](07-QUALIFICATION.md) and [07-VERIFICATION.md](07-VERIFICATION.md).

## Verification

- PASS — `bash -n scripts/check.sh` and shell syntax checks for the relocation owners.
- PASS — `cmake -DPROJECT_ROOT="$PWD" -P tests/gabbaboy_result_controls.cmake`.
- PASS — `bash scripts/check-gabbaboy-cgb-mbc1-preflight.sh --fixture-only` (32,768 bytes; header `80/03/00/02`; checksum valid; digest `650f7d8d7782862ea07db1bcdf0c4c48ca72c096051af3d8ef51f266473d4fc2`).
- PASS — `cmake -P cmake/CheckContract.cmake`.
- PASS — focused `gabbaboy_cgb_source_stop_compat` CTest after the behavior-3 marker correction.
- PASS — deep read-only review found no confirmed code defect; both documentation warnings and one adjacent stale summary phrase were corrected. The final report-summary repair received a focused read-only review with no findings; see [07-REVIEW-FOLLOWUP.md](07-REVIEW-FOLLOWUP.md) and [07-REVIEW-DISPOSITION.md](07-REVIEW-DISPOSITION.md).
- PASS — focused relocated installed CGB MBC1 route after the producer repair: 8/8 selected cases, exact CTest inventory/JUnit/log, and report SHA-256 recorded above.
- PASS — focused report-provenance consistency check confirmed exact builder/checker references and matching source/copied artifact digests.
- PASS — the updated guarded wrapper's shell body passed `bash -n`; failed route reports are copied and hashed before route-status checks.
- PASS — installed MBC1 report summaries match the exact validators and occur once each after log/PID validation.
- PASS — final guarded canonical route: CTest 90/90; required results 103/103; source/installed pair bound to the same commit and fingerprint.
- PASS — sequential API 8 route: source 17/17, installed 7/7, required results 2/2; report identity matches the canonical input.
- PASS — focused installed CGB MBC5 preflight: source preflight plus all eight installed cases; corrected behavior revision and denial metadata validated.
- NOT RUN — hosted CI, hardware, Playstead, release, and sibling-repository actions, all outside scope.

## Deviations from Plan

**1. Rule 1 — Corrected stale CGB STOP marker revision.**

- **Found during:** Task 3
- **Issue:** The CGB STOP source test and paired consumer evidence printed behavior revision 2 after the shared CGB profile advanced to revision 3, so final required-result validation rejected the otherwise passing cases.
- **Fix:** Updated the source marker and its exact CTest output expectation to behavior revision 3. The focused source CTest passed.
- **Files modified:** `tests/installed-consumer/gabbaboy_session.c`, `CMakeLists.txt`
- **Historical outcome:** The first retry was unqualified at that point because the shared wrapper still emitted behavior revision 2. The later final pair and API 8 route are recorded under Task 3.

**2. Explicit no-Git-mutation boundary.** No files were staged or committed. HEAD remained `2f9c97c954a9c8489fc5ba59ba5b145ba38a7fea`; all changes remain in the shared dirty checkout.

**3. Installed report provenance omitted two required source references.**

- **Found during:** the separately authorized additional full pair
- **Issue:** The source route reported the builder and checker references, but the full relocated installed report omitted both, so pair validation rejected the current result even though all 90 CTests passed.
- **Fix:** Added the two references to the shared installed-route report metadata; the focused relocated CGB MBC1 route passed all eight selected cases and emitted the references.
- **Historical outcome:** That pair correctly remained unqualified because the installed report omitted two source references. The producer was fixed, and the later final pair passed as recorded under Task 3.

**4. Installed report omitted validated MBC1 summary fields.**

- **Found during:** the bounded full pair at fingerprint `9ba9e425…`
- **Issue:** The installed CTest log contained the eight MBC1 proof markers, and the route had checked them and the fresh-process PIDs, but the final installed report serialized none of the summary fields required by `ValidateGabbaBoyResults.cmake`. Two of 103 required rows therefore failed, and API 8 remained correctly gated.
- **Fix:** Add the exact eight validator values to the installed report after all relevant log and process-identity checks. Assert each field occurs exactly once and add a synthetic missing-field rejection control.
- **Files modified:** `tests/installed-consumer/relocate-gabbaboy.sh`, `tests/gabbaboy_result_controls.cmake`
- **Outcome:** Shell syntax, report controls, fixture/document contract, and focused installed 8/8 passed. The final current-fingerprint pair then passed CTest 90/90 and required results 103/103; sequential API 8 passed 17/17 source and 7/7 installed cases with 2/2 required rows. Evidence is linked in [07-QUALIFICATION.md](07-QUALIFICATION.md).

**4. Preserve diagnostic reports before returning a failed route.**

- **Found during:** evidence reconciliation after the additional full pair
- **Issue:** The prior retry's shared `build/check/source-route.report` was reused by the later pair, so the old report bytes were overwritten; only its recorded SHA-256 remains.
- **Fix:** Updated the Plan 07-03 guarded wrapper to copy each safe report and record its digest in the unique capture directory before checking route status or identity.
- **Outcome:** The historical missing report bytes are not reconstructed. Future failed routes retain their report when one was produced.

**5. Repair optional CGB MBC5 installed preflight found during milestone integration review.**

- **Issue:** The route filtered CTest to eight CGB MBC5 cases but validated it as the full 41-case set. Its collector also expected behavior revision 2 and the old checkout/build-only denial schema.
- **Fix:** Select the exact eight CGB MBC5 cases; expect behavior revision 3 and the full checkout/build/staging denial record.
- **Verification:** Source preflight passed; the focused relocated installed route passed 8/8. A fresh final canonical/API 8 pair then passed at fingerprint `sha256:cbb7c28e…` with 103/103 and 2/2 required results respectively. Captures and hashes are recorded in the qualification file.

## Remaining scope limits

- Qualification covers the selected generated fixture on local Darwin/arm64 only. Retail games, general CGB MBC1 behavior, hardware, other platforms, hosted CI, Playstead interoperability, release behavior, crash/power-loss durability, and cross-process locking remain outside this plan.
- No unrelated dirty changes were reverted or modified intentionally.

## Self-Check: PASSED

- This summary, qualification record, and validation record exist at the Phase 7 workstream paths.
- The summary distinguishes historical failed aggregates from the final passing canonical and API 8 results.
- Plan 07-03 is complete. Milestone status is determined by the separate goal-backward and integration audit.
- No Git staging, commit, or ref mutation was performed.

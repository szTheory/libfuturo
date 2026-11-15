---
phase: "05"
slug: "cgb-profile-current-baseline-requalification"
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-14"
---

# Phase 05 — Validation Strategy

> Current-source qualification contract for the GabbaBoy CGB profile.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CMake/CTest |
| **Config file** | `CMakeLists.txt`; canonical config is in `scripts/check.sh` |
| **Quick run command** | `cmake --build build/check --target gabbaboy_source_consumer --parallel 2 && ctest --test-dir build/check --output-on-failure --no-tests=error -R '^gabbaboy_cgb_source_(session|refusals|boundaries)$'` |
| **Full suite command** | `./scripts/check.sh` |
| **Measured runtime** | Plan 05-05: 374 seconds; CTest passed 67/67 and required-result validation passed 80/80 after restoring the source report newline |

## Sampling Rate

- **After each implementation task:** Run the smallest CGB source CTest matching the changed behavior; build `gabbaboy_source_consumer` first when its source or fixtures change.
- **Before any full native relocation route:** Run the exact-source CGB build and three-test source preflight above, plus the MBC5 relocation preflight when relocation staging or save helpers change.
- **After the final plan wave:** Run `./scripts/check.sh` once against the final worktree.
- **Max feedback latency:** Keep source checks under one minute where practical; measure the first full canonical run rather than guessing.

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 05-01 Task 1 | 05-01 | 1 | PROFILE-09, CONTENT-03, OUTPUT-04 | T-05-01 | Native CGB fixture reports its profile and exercises frame, input, RGB24, and audio through the public source consumer | source consumer | `cmake --build build/check --target gabbaboy_source_consumer --parallel 2 && ctest --test-dir build/check --output-on-failure --no-tests=error -R '^gabbaboy_cgb_source_session$'` | ✅ | ✅ passed |
| 05-01 Task 2 | 05-01 | 1 | REFUSAL-01, OUTPUT-04 | T-05-02 | Invalid content and spans refuse before mutation; guest and caller spans remain intact | source consumer | `cmake --build build/check --target gabbaboy_source_consumer --parallel 2 && ctest --test-dir build/check --output-on-failure --no-tests=error -R '^gabbaboy_cgb_source_(session|refusals|boundaries)$'` | ✅ | ✅ passed |
| 05-02 Task 1 | 05-02 | 2 | CONS-05 | T-05-03, T-05-04 | Relocated child launches and is denied checkout/build access; the installed inventory includes the required CGB cases | installed preflight + canonical installed consumer | `bash tests/installed-consumer/relocate-gabbaboy.sh --preflight-mbc5 build/check`; canonical installed route in Plan 05-05 | ✅ | ✅ passed |
| 05-02 Task 2 | 05-02 | 2 | COMPAT-05, CHECK-01 | T-05-05 | Result validator rejects stale inventory and requires exact source/installed identities and isolation evidence | result controls + canonical route | `cmake -DLIBFUTURO_SOURCE_DIR="$PWD" -P tests/gabbaboy_result_controls.cmake && bash -n scripts/check.sh && sh -n tests/installed-consumer/relocate-gabbaboy.sh` | ✅ | ✅ passed |
| 05-03 Task 1 | 05-03 | 3 | DOC-05 | T-05-06 | Support claim stays within pinned model, generated fixtures, RGB24 mapping, and explicit limits | contract + documentation | `cmake -DLIBFUTURO_SOURCE_DIR="$PWD" -P cmake/CheckContract.cmake && git diff --check -- docs/gabbaboy-profile.md docs/support/gabbaboy-cgb-v1.md cmake/CheckContract.cmake` | ✅ | ✅ passed |
| 05-03 Task 2 | 05-03 | 3 | CONS-05, COMPAT-05, CHECK-01 | T-05-06, T-05-SC | Installed consumer must deny checkout/build access and bind current source/package identities | canonical source + installed consumer | `./scripts/check.sh` (historical attempt failed; current route recorded in Plan 05-05) | ✅ | ✅ covered by Plan 05-05; historical failure retained |
| 05-04 Task 1 | 05-04 | 3 | CONS-05, COMPAT-05, CHECK-01 | T-05-08 | Host-permitted child denies checkout/build reads | relocated MBC5 preflight | `bash tests/installed-consumer/relocate-gabbaboy.sh --preflight-mbc5 build/check` (one invocation; exact denial marker; exit 0) | ✅ | ✅ passed |
| 05-04 Task 2 | 05-04 | 3 | CONS-05, COMPAT-05, CHECK-01 | T-05-07, T-05-08 | Source and installed identity pair validates with isolated consumer | canonical source + installed consumer | `./scripts/check.sh` (historical attempt failed; current route recorded in Plan 05-05) | ✅ | ✅ covered by Plan 05-05; historical failure retained |
| 05-04 Task 3 | 05-04 | 3 | CHECK-01 | T-05-07 | Qualification, validation, requirements, roadmap, and state preserve the exact failed result | metadata consistency | `git diff --check -- .planning/workstreams/gabbaboy/STATE.md .planning/workstreams/gabbaboy/ROADMAP.md .planning/workstreams/gabbaboy/REQUIREMENTS.md` (reconciled again in Plan 05-05) | ✅ | ✅ passed |
| 05-05 Task 1 | 05-05 | 4 | CHECK-01 | T-05-09 | Source report marker ends with an escaped newline and regression is caught before route execution | producer control + shell syntax | `cmake -DLIBFUTURO_SOURCE_DIR="$PWD" -P tests/gabbaboy_result_controls.cmake && bash -n scripts/check.sh && git diff --check -- scripts/check.sh tests/gabbaboy_result_controls.cmake` | ✅ | ✅ passed |
| 05-05 Task 2 | 05-05 | 4 | CONS-05 | T-05-10 | Relocated child launches and cannot read checkout/build paths | MBC5 isolation preflight | `bash tests/installed-consumer/relocate-gabbaboy.sh --preflight-mbc5 build/check` (one invocation; exact denial marker; exit 0) | ✅ | ✅ passed |
| 05-05 Task 3 | 05-05 | 4 | CONS-05, COMPAT-05, CHECK-01 | T-05-09, T-05-10 | Source and installed reports bind the same source/fingerprint and all required evidence passes | canonical source + installed consumer | `./scripts/check.sh` (one invocation; 374s; exit 0; required results 80/80) | ✅ | ✅ passed |
| 05-05 Task 4 | 05-05 | 4 | CONS-05, COMPAT-05, CHECK-01 | T-05-09 | Validation and workstream metadata agree with the observed canonical result | metadata consistency | `git diff --check -- .planning/workstreams/gabbaboy/STATE.md .planning/workstreams/gabbaboy/ROADMAP.md .planning/workstreams/gabbaboy/REQUIREMENTS.md` | ✅ | ✅ passed |
| 05-06 Task 1 | 05-06 | 5 | DOC-05 | T-05-11 | Support record links to the committed passing qualification; the contract requires the exact destination and existing evidence file | contract + documentation | `cmake -DLIBFUTURO_SOURCE_DIR="$PWD" -P cmake/CheckContract.cmake && git diff --check -- docs/support/gabbaboy-cgb-v1.md cmake/CheckContract.cmake` (the plan's required addendum-field assertions also passed) | ✅ | ✅ passed |

## Wave 0 Requirements

Existing CMake/CTest and generated fixture infrastructure cover the phase requirements. Plan 02 reconciled the installed inventory to 19, Plan 05-05 added a producer-contract control for the source-report newline, and Plan 05-06 closed the evidence-link gap with an exact destination/file-existence assertion. Plan 05-03 and Plan 05-04 remain historical failures. Under D-09, Plan 05-05 passed the host-permitted MBC5 preflight and the one canonical route; source and installed CGB/DMG reports share the current source and worktree identities, the separate Darwin/arm64 target fields validate, and all 80 required results pass. Route-dependent requirements are covered by current-source evidence. The later contract-only fingerprint has its own targeted checks and is explicitly not claimed as a second native qualification.

## Manual-Only Verifications

Review the profile guide and support ledger for accurate software-model and scope language. Hardware, perceptual, retail-game, and other-platform behavior are explicitly outside this phase and are not claimed.

## Validation Sign-Off

- [x] Every planned task has an automated verify command or documented reason it is manual
- [x] Sampling continuity: no 3 consecutive tasks without automated verification
- [x] Wave 0 preflight covers the CGB source scenarios
- [x] No watch-mode flags
- [x] Feedback latency is measured for the canonical run
- [x] `nyquist_compliant: true` — the final canonical route passed 67/67 CTests and all 80 required results

**Approval:** validation audited — every planned task maps to automated evidence, route requirements are covered by Plan 05-05's single successful canonical invocation, and metadata reconciliation passed. Plans 05-03 and 05-04 remain failed historical attempts; their outcomes are retained. D-09's additional invocation is spent. Manual-only limits remain the generated fixtures, pinned software model, and local macOS arm64 evidence.

## Validation Audit 2026-11-15

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |

## Validation Audit 2026-11-15

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 1 |
| Escalated | 0 |

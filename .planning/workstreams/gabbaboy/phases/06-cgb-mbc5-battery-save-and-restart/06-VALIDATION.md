---
phase: "6"
slug: "cgb-mbc5-battery-save-and-restart"
status: draft
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-15"
---

# Phase 6 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CMake + CTest, C17 consumers, shell/Python evidence validators |
| **Config file** | `CMakeLists.txt`, `tests/installed-consumer/CMakeLists.txt` |
| **Quick run command** | `bash scripts/check-gabbaboy-cgb-mbc5-preflight.sh --source build/gabbaboy`; then focused source CTests |
| **Full suite command** | `./scripts/check.sh` |
| **Estimated runtime** | New route not measured. Comparable v1.4 canonical runs took 315–374 seconds; use those as historical context, not a Phase 6 prediction. |

## Sampling Rate

- **After every implementation task:** Compile the changed adapter/consumer object first, then run the narrowest relevant CTest.
- **After every plan wave:** Run all focused source CGB MBC5 media/save/refusal tests; run the relocated installed focused cases when their package/staging work is complete.
- **Before phase verification:** Run `./scripts/check.sh` once against the final Phase 6 source and its current evidence, then the established API 8 regression sequentially if not already included.
- **Max feedback latency:** Keep compile/header checks within a short preflight; actual timings for new cases are not yet measured.

## Per-Task Verification Map

Task IDs, waves, threat links, and focused commands are mapped to the reviewed plans.

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | Harness Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|---------------|--------|
| 06-01-01 | 06-01 | 1 | PROFILE-10, MEDIA-05, SAVE-07 | T-06-01..03 | Exact native topology and identity; independent 8 KiB oracle; fresh restore before positive advance | fixture/object/media/process preflight | `bash scripts/check-gabbaboy-cgb-mbc5-preflight.sh --fixture-only && bash scripts/check-gabbaboy-cgb-mbc5-preflight.sh --journey build/gabbaboy` | Yes: fixture/oracle and staged preflight added | ✅ passed |
| 06-01-02 | 06-01 | 1 | PROFILE-10, MEDIA-05, SAVE-07 | T-06-02..03 | Focused public source cases require exact markers and independent process evidence | CTest | `cmake -S . -B build/gabbaboy && ctest --test-dir build/gabbaboy -R '^gabbaboy_source_cgb_mbc5_(preflight|media|save_restart)$' --output-on-failure --timeout 45` | Yes: three focused source CTests added | ✅ passed |
| 06-02-01 | 06-02 | 2 | CONTENT-04, MEDIA-06, SAVE-08/09 | T-06-04..06 | Rejections preserve active guest, caller outputs, full media, generation, and previous save/ack | refusal and failure injection | `bash scripts/check-gabbaboy-cgb-mbc5-preflight.sh --source build/gabbaboy && build/gabbaboy/gabbaboy_source_consumer --cgb-mbc5-admission && build/gabbaboy/gabbaboy_source_consumer --cgb-mbc5-refusals` | Yes: admission/media/envelope drivers and helper injections added | ✅ passed |
| 06-02-02 | 06-02 | 2 | CONTENT-04, MEDIA-06, SAVE-08/09 | T-06-05..07 | Hostile records cause zero imports; failed pre-rename replacement restores old record; oracle failures exit ordinarily | focused CTest and negative controls | `ctest --test-dir build/gabbaboy -R '^gabbaboy_source_cgb_mbc5_' --output-on-failure --timeout 45` | Yes: required focused CTests and result controls added | ✅ passed |
| 06-03-01 | 06-03 | 3 | CONS-06, SAVE-07/08/09 | T-06-08..09 | Installed consumer uses staged artifacts, proves checkout/build denial, and reports actual package identity | relocated installed consumer | `bash tests/installed-consumer/relocate-gabbaboy.sh --preflight-cgb-mbc5 build/gabbaboy` | Partial: existing relocation route | ⬜ pending |
| 06-03-02 | 06-03 | 3 | CONS-06, CHECK-02, SAVE-07/08/09 | T-06-09..10 | Paired evidence rejects stale, missing, substituted, skipped, or abnormal results | validator mutation controls | `cmake -DPROJECT_ROOT=. -P tests/gabbaboy_result_controls.cmake && ctest --test-dir build/gabbaboy -R '^gabbaboy_source_cgb_mbc5_' --output-on-failure --timeout 45` | Partial: existing validator/control harness | ⬜ pending |
| 06-04-01 | 06-04 | 4 | COMPAT-06, DOC-06 | T-06-11 | Support text and contract checks match implemented topology, ownership, restore order, and limits | contract/documentation | `cmake -DPROJECT_ROOT=. -P cmake/CheckContract.cmake` | Yes: existing contract harness | ⬜ pending |
| 06-04-02 | 06-04 | 4 | PROFILE-10, CONTENT-04, MEDIA-05/06, SAVE-07/08/09, CONS-06, COMPAT-06, CHECK-02, DOC-06 | T-06-11..13 | Current source/installed identities, normal child exits, full-span checkpoints, recovery, and actual isolation support only the bounded local claim | final canonical qualification | `bash scripts/check-gabbaboy-cgb-mbc5-preflight.sh --source build/gabbaboy && ctest --test-dir build/gabbaboy -R '^gabbaboy_source_cgb_mbc5_' --output-on-failure --timeout 45 && bash scripts/check.sh && bash scripts/check-muhtari-api8.sh` | Yes: canonical scripts exist; new evidence rows planned | ⬜ pending |

## Wave 0 Requirements

Existing CMake/CTest, source consumer, relocated consumer, and canonical evidence infrastructure cover the phase. Add no test framework. Plan 06-01 added the CGB MBC5 fixture/header/oracle preflight and focused source CTests; later plans add refusal and installed-consumer evidence.

## Manual-Only Verifications

All phase behaviors are intended to have automated verification. No user-run test or hardware check is required.

## Validation Sign-Off

- [x] Every plan task has an automated verify command or documented Wave 0 dependency.
- [x] Sampling continuity: no three consecutive implementation tasks lack focused automated checks.
- [ ] The exact fixture/header preflight and changed-object compile run before a long native route.
- [x] No watch-mode flags.
- [x] `nyquist_compliant: true` set after the planned validation map is complete.

**Approval:** Plan review passed; validation remains active until all Phase 6 checks finish.

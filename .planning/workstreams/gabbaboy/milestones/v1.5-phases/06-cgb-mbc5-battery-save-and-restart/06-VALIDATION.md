---
phase: "6"
slug: "cgb-mbc5-battery-save-and-restart"
status: complete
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
| **Config file** | CMakeLists.txt, tests/installed-consumer/CMakeLists.txt |
| **Quick run command** | bash scripts/check-gabbaboy-cgb-mbc5-preflight.sh --source build/gabbaboy; then focused source CTests |
| **Full suite command** | bash scripts/check.sh |
| **Estimated runtime** | Final canonical CTest took 214 seconds; API 8 took 72 seconds. This is measured on the recorded local macOS arm64 host. |

## Sampling Rate

- **After every implementation task:** Compile the changed adapter/consumer object first, then run the narrowest relevant CTest.
- **After every plan wave:** Run all focused source CGB MBC5 media/save/refusal tests; run the relocated installed focused cases when their package/staging work is complete.
- **Before phase verification:** Run bash scripts/check.sh once against the final Phase 6 source, then the established API 8 regression sequentially.
- **Max feedback latency:** The focused source CGB suite takes under one second after the preflight build on this host; full native qualification takes several minutes.

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | Harness Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|---------------|--------|
| 06-01-01 | 06-01 | 1 | PROFILE-10, MEDIA-05, SAVE-07 | T-06-01..03 | Exact native topology and identity; independent 8 KiB oracle; fresh restore before positive advance | fixture/object/media/process preflight | bash scripts/check-gabbaboy-cgb-mbc5-preflight.sh --fixture-only && bash scripts/check-gabbaboy-cgb-mbc5-preflight.sh --journey build/gabbaboy | Yes: fixture/oracle and staged preflight added | ✅ passed |
| 06-01-02 | 06-01 | 1 | PROFILE-10, MEDIA-05, SAVE-07 | T-06-02..03 | Focused public source cases require exact markers and independent process evidence | CTest | cmake -S . -B build/gabbaboy && ctest --test-dir build/gabbaboy -R '^gabbaboy_source_cgb_mbc5_(preflight\|media\|save_restart)$' --output-on-failure --timeout 45 | Yes: three focused source CTests added | ✅ passed |
| 06-02-01 | 06-02 | 2 | CONTENT-04, MEDIA-06, SAVE-08/09 | T-06-04..06 | Rejections preserve active guest, caller outputs, full media, generation, and previous save/ack | refusal and failure injection | bash scripts/check-gabbaboy-cgb-mbc5-preflight.sh --source build/gabbaboy && build/gabbaboy/gabbaboy_source_consumer --cgb-mbc5-admission && build/gabbaboy/gabbaboy_source_consumer --cgb-mbc5-refusals | Yes: admission/media/envelope drivers and helper injections added | ✅ passed |
| 06-02-02 | 06-02 | 2 | CONTENT-04, MEDIA-06, SAVE-08/09 | T-06-05..07 | Hostile records cause zero imports; failed pre-rename replacement restores old record; oracle failures exit ordinarily | focused CTest and negative controls | ctest --test-dir build/gabbaboy -R '^gabbaboy_source_cgb_mbc5_' --output-on-failure --timeout 45 | Yes: required focused CTests and result controls | ✅ passed |
| 06-03-01 | 06-03 | 3 | CONS-06, SAVE-07/08/09 | T-06-08..09 | Installed consumer uses staged artifacts, proves checkout/build denial, and reports actual package identity | relocated installed consumer | bash tests/installed-consumer/relocate-gabbaboy.sh --preflight-cgb-mbc5 build/gabbaboy | Yes: relocated installed route | ✅ passed; Plan 06-03 evidence remains historical, and final current-source evidence is in Plan 06-04 |
| 06-03-02 | 06-03 | 3 | CONS-06, CHECK-02, SAVE-07/08/09 | T-06-09..10 | Paired evidence rejects stale, missing, substituted, skipped, or abnormal results | validator mutation controls | cmake -DPROJECT_ROOT=. -P tests/gabbaboy_result_controls.cmake | Yes: strict validator and mutation controls | ✅ passed |
| 06-04-01 | 06-04 | 4 | COMPAT-06, DOC-06 | T-06-11 | Support text and contract checks match implemented topology, ownership, restore order, and limits | contract/documentation | cmake -DPROJECT_ROOT=. -P cmake/CheckContract.cmake | Yes: existing contract harness | ✅ passed at final fingerprint 885882db |
| 06-04-02 | 06-04 | 4 | PROFILE-10, CONTENT-04, MEDIA-05/06, SAVE-07/08/09, CONS-06, COMPAT-06, CHECK-02, DOC-06 | T-06-11..13 | Current source/installed identities, normal child exits, full-span checkpoints, recovery, and actual isolation support only the bounded local claim | final canonical qualification | bash scripts/check-gabbaboy-cgb-mbc5-preflight.sh --source build/gabbaboy && ctest --test-dir build/gabbaboy -R '^gabbaboy_source_cgb_mbc5_' --output-on-failure --timeout 45 && bash scripts/check.sh && bash scripts/check-muhtari-api8.sh | Yes: canonical scripts and evidence validators | ✅ passed at final fingerprint 885882db; canonical CTest 75/75, required 88/88, API 8 17/17 |

## Wave 0 Requirements

Existing CMake/CTest, source consumer, relocated consumer, and canonical evidence infrastructure cover the phase. The CGB MBC5 fixture/oracle preflight, focused source tests, refusal controls, and installed evidence were added without a new test framework.

## Manual-Only Verifications

All phase behaviors are intended to have automated verification. No user-run test or hardware check is required.

## Validation Sign-Off

- [x] Every plan task has an automated verify command or documented Wave 0 dependency.
- [x] Sampling continuity: no three consecutive implementation tasks lack focused automated checks.
- [x] Exact fixture/header preflight and changed-object compile ran before the long native route.
- [x] Final canonical and API 8 reports share the final source fingerprint.
- [x] No watch-mode flags.
- [x] nyquist_compliant: true set after the planned validation map is complete.

**Approval:** Current-source source and relocated-installed CGB MBC5 evidence passed on local macOS arm64 with actual per-process checkout/build denial. The hosted-current-profile check remains explicitly unsupported and does not weaken the local qualification claim.

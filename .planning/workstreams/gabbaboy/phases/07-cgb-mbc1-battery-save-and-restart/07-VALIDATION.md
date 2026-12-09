---
phase: "07"
slug: "cgb-mbc1-battery-save-and-restart"
status: validated
nyquist_compliant: true
wave_0_complete: false
created: "2026-11-18"
---

# Phase 7 — Validation Strategy

## Feedback order

All commands run from the checkout root. Native checks run in background
sessions. The core-free fixture check should complete in under ten seconds. The
source preflight then verifies the pinned configured build and compiles the
exact adapter and consumer objects before linking. The relocated check verifies
staged input hashes and compiles its downstream object before linking. Measure
canonical timings from the first actual run. Preserve elapsed time, the first
failing stage, and untouched prior evidence. Diagnose that failure before a
bounded repair and scoped rerun. A pinned-core refusal or incorrect
generated-fixture behavior triggers the stop in [Phase 7 context](07-CONTEXT.md).

## Per-task verification

| Plan / task | Executor command | Observable fail signal | State |
|---|---|---|---|
| 07-01 / 1 | Standalone checker and exact object, source-build, pin and writer/restorer commands in [Plan 01](07-01-PLAN.md) | Core-free fixture check fails, exact object/link command fails, source cannot admit the fixture, writer/restorer do not prove the independent full-span and ordered literal checkpoints in separate processes | PASS — source fixture, admission/media/refusal CTests, and restart journey passed; see [Plan 01 summary](07-01-SUMMARY.md) |
| 07-01 / 2 | `bash scripts/check-gabbaboy-cgb-mbc1-preflight.sh --fixture-only` then `bash scripts/check-gabbaboy-cgb-mbc1-preflight.sh --journey build/gabbaboy` then `ctest --test-dir build/gabbaboy --no-tests=error --output-on-failure -R '^gabbaboy_source_cgb_mbc1_(preflight\|media\|admission\|refusals)$'` | Any stage fails, literal image digest or expected child marker differs, distinct PIDs are absent, or four exact source cases fail or are absent | PASS — source preflight, journey, and four exact CTests passed; see [Plan 01 summary](07-01-SUMMARY.md) |
| 07-02 / 1 | `bash scripts/check-gabbaboy-cgb-mbc1-preflight.sh --source build/gabbaboy` then `ctest --test-dir build/gabbaboy --no-tests=error --output-on-failure -R '^gabbaboy_source_cgb_mbc1_save_(restart\|envelope_refusals\|recovery\|oracle_controls)$'` | Any of four cases is absent, a refusal reaches import, any protected bytes/acknowledgment change, prior recovery fails or an oracle control lacks the intended ordinary failure | PASS — four source refusal/restart/recovery/oracle cases passed; see [Plan 02 summary](07-02-SUMMARY.md) |
| 07-02 / 2 | `bash scripts/check-gabbaboy-cgb-mbc1-preflight.sh --fixture-only` then `sh -n tests/installed-consumer/relocate-gabbaboy.sh` then `sh tests/installed-consumer/relocate-gabbaboy.sh --preflight-cgb-mbc1 build/gabbaboy` | A staged input or object is absent or mismatched, package link escapes the moved install, denial or preserved parent access fails, or any of eight installed cases is missing, skipped or failed | PASS — all eight focused installed cases passed with child checkout/build/staging reads denied; see [Plan 02 summary](07-02-SUMMARY.md) |
| 07-03 / 1 | `bash -n scripts/check.sh` then `cmake -DPROJECT_ROOT="$PWD" -P tests/gabbaboy_result_controls.cmake` | Good synthetic pair fails, an individually mutated reason-specific pair passes, or revalidation mutates evidence | PASS — shell syntax and reason-specific adversarial controls passed |
| 07-03 / 2 | `bash scripts/check-gabbaboy-cgb-mbc1-preflight.sh --fixture-only` then `cmake -P cmake/CheckContract.cmake` | Fixture digest or public guide/support/provenance evidence contract differs | PASS — fixture header/checksum/digest and documentation/provenance assertions passed |
| 07-03 / 3 | The guarded shell wrapper in [Plan 03](07-03-PLAN.md): runs `bash scripts/check.sh`, validates its fresh source report against checkout identity captures, then starts `bash scripts/check-muhtari-api8.sh` only after canonical success and matching identity | Either route fails, required evidence is absent/skipped/stale, API 8 report PID/run identity is ambiguous, either route report mismatches the checkout, or source identity changes before/after/between runs | PASS — final canonical CTest 90/90, required results 103/103, and sequential API 8 source 17/17 plus installed 7/7 with required results 2/2; all reports bind the same commit/fingerprint. See [qualification record](07-QUALIFICATION.md) and [goal-backward verification](07-VERIFICATION.md). |

Table expressions use escaped vertical bars for Markdown rendering. Copy the
literal shell commands from the plans.

## Coverage and sign-off

Plans 07-01 and 07-02 passed their focused source and installed checks. Plan
07-03's fixture, documentation, adversarial controls, canonical pair, and
sequential API 8 route all passed. Acceptance checks are mapped to executable
source/installed CTests, exact report validators, and the documentation
contract; all required rows passed on the final shared fingerprint. Nyquist
validation is complete for this local generated-fixture scope. No manual game,
hardware, hosted, Playstead, or release verification was run.

---
phase: "04"
slug: gabbaboy-dmg-consumer-qualification
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-11-19"
---

# Phase 4 Validation Strategy

## Test infrastructure

Use the existing CTest registrations in `CMakeLists.txt`, the public consumer in `tests/installed-consumer/gabbaboy_session.c`, and the existing relocation harness. Use `$BUILD_DIR` and `$RUN_ROOT` established by Task 1. The fast preflight checks the declared and configured pin, then independently checks the newly emitted fixture bytes. Run source positives before controls and relocation. Read registered per-test timeouts from CTest. The relocated case has a 1,200-second ceiling.

## Per-task verification map

| Task | Requirement | Threat reference | Observable behavior | Automated command | Status |
|---|---|---|---|---|---|
| 04-01-01 | QUAL-01, VERIFY-04 | T-04-01 | The configured pin and source fingerprint match, the generated MBC1 fixture passes its independent byte check, and source consumers furnish literal DMG input, picture, audio and RAM observations. | Task 1 Python fixture command and `ctest --test-dir "$BUILD_DIR" --no-tests=error -R '^gabbaboy_source_(session\|input_stop\|battery_media)$'` | Pending |
| 04-01-02 | QUAL-01, VERIFY-04 | T-04-02, T-04-03, T-04-04 | Wrong expectations and malformed or mismatched package/proof data are refused. The moved package builds and runs under all three path denials and exact installed case coverage is recorded. | Task 2 focused controls, `ctest --test-dir "$BUILD_DIR" --no-tests=error -R '^gabbaboy_installed_consumer$'`, and `cmake -P "$RUN_ROOT/validate-installed.cmake"` | Pending |
| 04-01-03 | QUAL-01, VERIFY-04 | T-04-01, T-04-03 | Only a real current attempt with intact, complete evidence can set the pass status. Tampered and incomplete evidence cannot pass. | Task 3 manifest validator, its two copied-manifest refusal checks, and scoped `git diff --check` | Pending |

For a stopped attempt, keep the earliest failing logs and current gate status. Rerun a stage only after identifying its failure. If inputs change, start a fresh attempt and rebind every result. Record execution statuses from the actual attempt before signing off on the phase.

## Wave 0 requirements

The product-facing harness and curated tests already exist. The plan's temporary fixture and evidence checks use the Python standard library and the existing CMake validator. They require no additional test framework, external package or manual step.

## Manual-only verification

The phase acceptance checks run unattended. Qualification requires a macOS arm64 environment with effective per-process path denial.

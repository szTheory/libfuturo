---
phase: "04"
slug: gabbaboy-dmg-consumer-qualification
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-19"
---

# Phase 4 Validation Strategy

## Test infrastructure

Use the existing CTest registrations in `CMakeLists.txt`, the public consumer in `tests/installed-consumer/gabbaboy_session.c`, and the existing relocation harness. Use `$BUILD_DIR` and `$RUN_ROOT` established by Task 1. The fast preflight checks the declared and configured pin, then independently checks the newly emitted fixture bytes. Run source positives before controls and relocation. Read registered per-test timeouts from CTest. The relocated case has a 1,200-second ceiling.

## Per-task verification map

| Task | Requirement | Threat reference | Observable behavior | Automated command | Status |
|---|---|---|---|---|---|
| 04-01-01 | QUAL-01, VERIFY-04 | T-04-01 | The configured pin and source fingerprint match, the generated MBC1 fixture passes its independent byte check, and source consumers furnish literal DMG input, picture, audio and RAM observations. | Independent fixture byte check; `ctest --test-dir "$BUILD_DIR" --no-tests=error -R '^gabbaboy_source_(session|input_stop|battery_media)$' --verbose --output-on-failure --output-junit "$RUN_ROOT/source.junit.xml"` | Pass |
| 04-01-02 | QUAL-01, VERIFY-04 | T-04-02, T-04-03, T-04-04 | Wrong expectations and malformed or mismatched package/proof data are refused. The moved package builds and runs under all three path denials and exact installed case coverage is recorded. | Four focused control cases; `ctest --test-dir "$BUILD_DIR" --no-tests=error -R '^gabbaboy_installed_consumer$' --verbose --output-on-failure --output-junit "$RUN_ROOT/relocation-retry.junit.xml"`; `cmake -P "$RUN_ROOT/validate-installed.cmake"` | Pass |
| 04-01-03 | QUAL-01, VERIFY-04 | T-04-01, T-04-03 | Only a real current attempt with intact, complete evidence can set the pass status. Tampered and incomplete evidence cannot pass. | `python3 "$RUN_ROOT/verify-qualification.py" .planning/workstreams/macos-player/phases/04-gabbaboy-dmg-consumer-qualification/evidence/qualification-manifest.json`; changed-digest and missing-row refusal checks; scoped `git diff --check` | Pass |

For a stopped attempt, keep the earliest failing logs and current gate status. Rerun a stage only after identifying its failure. If inputs change, start a fresh attempt and rebind every result. Record execution statuses from the actual attempt before signing off on the phase.

## Wave 0 requirements

The product-facing harness and curated tests already exist. The plan's temporary fixture and evidence checks use the Python standard library and the existing CMake validator. They require no additional test framework, external package or manual step.

## Manual-only verification

The phase acceptance checks run unattended. Qualification requires a macOS arm64 environment with effective per-process path denial.

## Validation Audit 2026-11-20

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |

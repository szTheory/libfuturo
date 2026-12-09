---
phase: "02"
slug: "companion-packaging-and-installed-qualification"
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-19"
---

# Phase 2 — Validation Strategy

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CMake/CTest with native C/Objective-C tests, Python bundle checks, and shell/workflow contract checks |
| **Config file** | `tests/installed-macos-host/CMakeLists.txt` |
| **Quick run command** | `bash -n scripts/check-macos-player-pal.sh scripts/check-macos-player.sh && ./scripts/check-macos-player-pal.sh --docs && ./scripts/check-macos-player.sh --docs` |
| **Full suite command** | Focused moved-prefix PAL CTests, explicit API 7 target build and seven-test regression group, both documentation checks, plus the local workflow contract checks. Canonical API 8 source qualification and hosted CI remain gated. |
| **Estimated runtime** | Existing PAL CTests range from under one second to about 9.5 seconds including visible app/lifecycle checks. Moved-prefix host configure/build time has not been measured. |

## Sampling Rate

- Run shell syntax, docs, and workflow-contract checks before native package builds.
- After Phase 2 Plan 01, run the PAL bundle boundary and documentation checks.
- After Plan 02, run all nine moved-prefix PAL product/host CTests and all seven API 7 regression CTests.
- After Plan 03, run the native workflow contract plus its mutation tests; do not dispatch hosted CI in this session.
- Before phase verification, rerun the full local checks after the final source change.

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 02-01-01 | 02-01 | 1 | PAL-01 | T-02-01 | PAL output is exactly `LibFuturo PAL.app` with matching product name/executable, PAL identifier, final signature, and exact app instance; API 7 path and identity stay unchanged | integration | `./scripts/check-macos-player-pal.sh --relocated-tests '^(pal_product_bundle_boundary|pal_product_launch_smoke)$'` | ✅ | ✅ passed |
| 02-01-02 | 02-01 | 1 | PAL-10 | T-02-02, T-02-03 | PAL signature covers all notices; inventory has no content; negative controls reject wrong identity, missing notice, and injected content | integration | `./scripts/check-macos-player-pal.sh --docs && ./scripts/check-macos-player.sh --docs && ./scripts/check-macos-player-pal.sh --configure && ./scripts/check-macos-player-pal.sh --tests '^pal_product_bundle_boundary$'` | ✅ | ✅ passed |
| 02-02-01 | 02-02 | 2 | PAL-09 | T-02-04, T-02-05 | Package configs, headers, archives, and cache locations stay under the moved prefix | integration | `./scripts/check-macos-player-pal.sh --relocated-tests '^pal_product_bundle_boundary$'` | ✅ | ✅ passed (included in moved-prefix 9-test run) |
| 02-02-02 | 02-02 | 2 | PAL-09, PAL-11 | T-02-06, T-02-07 | Generated PAL output and lifecycle checks pass; API 7 product/control/display/audio regressions remain intact | integration/regression | `./scripts/check-macos-player-pal.sh --relocated-tests '^(pal_product_bundle_boundary|pal_product_launch_smoke|host_pal_session|host_pal_timing|host_audio_pal|host_display|host_pal_controls|host_pal_view|native_lifecycle)$' && cmake -S tests/installed-macos-host -B build/macos-player && cmake --build build/macos-player --target sign_libfuturo_player product_app_supervisor host_display host_input host_input_session host_audio native_smoke_supervisor --parallel 2 && ./scripts/check-macos-player.sh --tests '^(host_display|host_input|host_input_session|host_audio|product_bundle_boundary|product_bundle_boundary_controls|native_lifecycle)$' && ./scripts/check-macos-player.sh --docs` | ✅ | ✅ passed (9/9 PAL; 7/7 API 7) |
| 02-03-01 | 02-03 | 3 | PAL-12 | T-02-08 | CI package preparation is pinned and runs no canonical core CTests | contract | `bash -n scripts/check-macos-player-pal.sh && ./scripts/check-macos-player-pal.sh --docs` | ✅ | ✅ passed; static mode contract included |
| 02-03-02 | 02-03 | 3 | PAL-12 | T-02-08, T-02-09, T-02-10 | Native workflow requires source identity and PAL checks, preserves least privilege, and propagates failures | contract/mutation | `cmake "-DWORKFLOW_FILE=$PWD/.github/workflows/native.yml" -P cmake/CheckWorkflow.cmake && node --test tests/browser/workflow-contract.test.mjs` | ✅ | ✅ passed (10/10) |

## Planned Test Coverage

- [x] PAL product boundary CTest checks exact `.app` basename, name, identifier, embedded executable, API 8 profile, notices, and content-free inventory.
- [x] PAL product-launch smoke CTest launches the PAL bundle independently from the test host's visible-window and lifecycle tests.
- [x] Moved-prefix route constrains package configs, public include paths, and imported archives, and rejects the original prefix in its fresh host configuration.
- [x] Existing generated PAL diagnostic and literal oracles cover raster rows, cadence, audio bounds, input mask, refusals, and lifecycle cleanup.
- [x] API 7 product identity, controls, display, audio, and lifecycle remain an explicit regression group.
- [x] Workflow contract tests guard PAL step ordering, failure propagation, source/ref/workflow identity, triggers, checkout pin, and read-only permissions.
- [x] No new dependency or test framework is required.

## Deferred Qualification Gates

| Gate | Requirement | Current status | Next action |
|------|-------------|----------------|-------------|
| Canonical API 8 exact-source qualification | PAL-09 | Deferred by active no-Git boundary; local cached-package relocation is not canonical source identity evidence. | Re-run only when the source-qualified route is permitted. |
| Hosted native workflow run | PAL-12 | Not dispatched; no exact tested-source, authorized-ref, and selected-workflow match has been established. | Dispatch only after that mapping is established and within the standing project authorization. |

## Validation Sign-Off

- [x] Every task has an executable command and an observable failure condition.
- [x] Task IDs, requirements, threat references, and commands match the three plans.
- [x] Product boundary, moved-prefix, API 7 regression, and workflow contract each cover a distinct failure class.
- [x] Cheap syntax/documentation checks precede package and native app tests.
- [x] App/audio tests remain in the supported macOS context; neither app is installed into Applications.
- [x] Canonical source identity and hosted-run gates remain explicitly separate from local results.

**Approval:** validated 2026-11-19. All six planned task rows have passing local evidence. The API 8 canonical source route and hosted workflow remain deferred qualification gates, not local test failures.

## Validation Audit

| Gaps found | Resolved | Escalated |
|------------|----------|-----------|
| 0 | 0 | 0 |

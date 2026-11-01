---
phase: "04"
slug: "reproducible-installed-consumer"
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-01"
validated: "2026-11-01"
---

# Phase 04 — Validation Strategy and Results

This map was reconciled after implementation against all four plan verification blocks, their summaries, the registered tests, and the saved canonical run. The audit reused the saved run as requested; it did not rerun the canonical suite or dispatch hosted CI.

## Test Infrastructure

| Property | Value |
|----------|-------|
| Framework | C17, CMake, CTest/JUnit; no added test framework |
| Canonical command | `./scripts/check.sh` |
| Focused commands | The task-level commands listed below; all remain runnable from the checkout root |
| Validated profile | macOS 26.6.2 arm64, Apple Clang 21, CMake/CTest 4.4.3, SDK 26.5, Debug |
| Dependency | Nesturbator revision `2338608ab184f040620a30d17756f5e06a42d4e3` |

The route enforces Darwin/arm64, configures and builds required targets, runs required CTests, runs a separate consumer against the relocated install, and validates fresh result evidence. Other profiles are not treated as passing.

## Planned Task Coverage

Every task has an executable verification command and retained passing evidence. The evidence references below distinguish task-level runs recorded in the plan summaries from the latest canonical run.

| Task | Requirement | Runnable check and type | Observable failure condition | Retained result |
|------|-------------|-------------------------|-----------------------------|-----------------|
| 04-01.1 — relocated installed consumer smoke | CONS-01 | `sh tests/installed-consumer/relocate-consumer.sh --smoke` — integration | Nonzero exit; package/config/archive/header outside the moved prefix; source/build/stage path available; missing real A/V success marker; failed cleanup control | Pass. [04-01 summary](04-01-SUMMARY.md); smoke report `build/check/relocation-reports/relocate-20261101T150759Z-97568.txt` records configure, build, run, and restoration controls passing. |
| 04-01.2 — fresh sequential smoke reruns | AUTO-01 | `sh tests/installed-consumer/relocate-consumer.sh --smoke && sh tests/installed-consumer/relocate-consumer.sh --smoke` — sequential integration | Either invocation fails; report/scratch paths collide; stale evidence reused; cleanup fails | Pass. [04-01 summary](04-01-SUMMARY.md); separate reports `relocate-20261101T150759Z-97568.txt` and `relocate-20261101T150832Z-4038.txt` have distinct names and passing markers. |
| 04-02.1 — installed save/restart journey | CONS-01 | `sh tests/installed-consumer/relocate-consumer.sh --save-restart` — integration | Missing generated-fixture provenance/digest, writer/restorer/failed-update marker, literal continuation, prior-save recovery, timeout/cleanup, or installed-boundary assertion | Pass. [04-02 summary](04-02-SUMMARY.md); the latest canonical consumer report below repeats the complete journey. |
| 04-02.2 — path isolation for every consumer stage | CONS-01, AUTO-01 | `sh tests/installed-consumer/relocate-consumer.sh --save-restart` — integration | Any required stage lacks its own isolation record, any original path resolves, package lookup escapes the moved prefix, or cleanup fails | Pass. `build/check/relocation-reports/relocate-libfuturo-relocate.Kl7IXu.txt` records eight stages with checkout/build/staging unavailable. |
| 04-03.1 — normative obligation traceability | SPEC-01 | `cmake -P cmake/CheckContract.cmake && git diff --check HEAD` — contract check and repository hygiene | Missing obligation mapping/reference, undefined RFC keywords, duplicated profile authority, or nonzero command | Pass. [04-03 summary](04-03-SUMMARY.md); the canonical `contract_traceability` CTest also passed. |
| 04-03.2 — positive conformance and deliberate violations | CONF-03 | `cmake --build build/check --target conformance && ctest --test-dir build/check --output-on-failure -R conformance --no-tests=error` — integration | Positive case fails, a defect variant passes, or either negative control lacks its expected obligation ID and exact mismatch | Pass. [04-03 summary](04-03-SUMMARY.md); canonical `conformance` CTest output is in `build/check/ctest-output.log`. |
| 04-04.1 — cancellation and result-normalizer controls | AUTO-03 | `sh scripts/probe-ctest-cancellation.sh build/check && cmake -DRESULT_CASES=all -P cmake/ValidateRequiredResults.cmake` — integration | Required failure, skip, cancellation, timeout, missing/disabled registration, absent report, or absent proof is accepted; optional applicability counts as required pass | Pass. [04-04 summary](04-04-SUMMARY.md); retained probe `build/check/ctest-cancellation-probe.BpdncO/` records SIGTERM, exit 143, and no JUnit for interruption; canonical `required_result_controls` passed. |
| 04-04.2 — canonical identity-bound route | CONS-01, CONS-02, AUTO-01, AUTO-02, AUTO-03 | `./scripts/check.sh` — end-to-end integration | Required inventory/result missing, disabled, skipped, cancelled, proofless, wrong marker/digest, leaked local path/data, or inaccurate profile claim | Pass. Latest saved identity is `build/check/verification-identity.txt`, run `libfuturo-relocate.Kl7IXu`; it binds the canonical CTest and consumer reports. |

## Requirement-to-Evidence Map

| Requirement | Observable proof | Automated oracle | Coverage | Status |
|-------------|------------------|------------------|----------|--------|
| SPEC-01 | Eight stable normative obligations map to declarations, example, both profile authorities, and executable assertions. | `contract_traceability` in `./scripts/check.sh`; `cmake -P cmake/CheckContract.cmake` | `cmake/CheckContract.cmake`, `docs/contract.md`, public header/profile/example references | Pass |
| CONF-03 | Normal public assertions pass; selected load-state and guest-time defects fail with their exact obligation diagnostics. | `conformance` in `./scripts/check.sh` | `tests/conformance.c`, `cmake/ExpectConformanceFailure.cmake`, private test variants | Pass |
| CONS-01 | Independent C consumer resolves installed targets from the moved prefix and completes real A/V plus fresh-process save/recovery. | `installed_consumer_save_restart` in `./scripts/check.sh` | `tests/installed-consumer/*`, latest relocation report | Pass |
| CONS-02 | Identity records source/worktree, exact core pin, toolchain/profile, generated fixture, installed byte hashes, consumer executable hash, and result references. | `./scripts/check.sh`; inspect `build/check/verification-identity.txt` and `docs/development.md` | Identity record plus relocated package/consumer hashes and reproduction documentation | Pass, with recorded dirty-source caveat |
| AUTO-01 | One canonical local route includes the real adapter, all required CTests, and the relocated save/restart consumer; the workflow uses the same route. | `./scripts/check.sh` | `scripts/check.sh`, required manifests, `.github/workflows/native.yml` | Pass locally; hosted run remains unsupported |
| AUTO-02 | Required outcomes carry registration, execution, proof, applicability, and relative evidence references; unsupported remains distinct. | `./scripts/check.sh`; inspect `build/check/required-results.tsv` | `cmake/ValidateRequiredResults.cmake`, identity and result files | Pass |
| AUTO-03 | Required negative outcomes fail closed; advisory/unsupported rows remain visible and non-required. | `required_result_controls` in `./scripts/check.sh`; cancellation probe | `cmake/ValidateRequiredResults.cmake`, probe sidecars and canonical result rows | Pass |

## Canonical Evidence Inspected

At validation time, the saved identity at `build/check/verification-identity.txt` pointed to run `libfuturo-relocate.Kl7IXu`, CTest JUnit/inventory/log/process facts, `required-results.tsv`, and `relocation-reports/relocate-libfuturo-relocate.Kl7IXu.txt`. The retained files show:

- 14/14 CTests passed, with zero failures, errors, or skips.
- All 15 required rows passed with registration, enabled, executed, and proof fields true. The hosted current-profile row is separately marked unsupported.
- CTest parent facts show exit 0, no signal, no timeout, and no sanitizer diagnostics.
- The relocated consumer report has the real Nesturbator A/V marker, save/restart and prior-save recovery markers, cleanup success, and eight passing path-isolation stages.
- The identity names exact installed-file and consumer-executable digests. It records `source_worktree=dirty`; the source commit is recorded, and the digests identify the tested installed artifacts. This is not a clean-worktree or reproducible-build claim.

The source commit recorded by this run is `1a471c08ade1e50f8b767004b995c4ad28645c6c`. At the time, checkout HEAD was `865d54f`; later changes are planning artifacts, not implementation files. The audit inspected saved evidence rather than rerunning the suite, as requested.

## Nyquist Sign-Off and Limits

- [x] Every planned task has an automated check; none is left pending or skipped.
- [x] No consecutive task block lacks verification.
- [x] Conformance, aggregation, cancellation, relocation, and process cleanup have non-vacuous controls.
- [x] The final canonical route passed and emitted identity-bound evidence.
- [x] Performance/feedback latency is not claimed; it was not retained as a measured route result.

The selected local macOS arm64 profile is validated. Hosted execution, other OS/architectures, browser behavior, hardware accuracy, broad title/board compatibility, and crash isolation remain unqualified. Broader parser-input coverage tracked by `CORE-03` is outside this phase. No new test files were needed because the actual plan checks and canonical tests cover the identified validation gaps; this update records their current commands, behavior, and saved results.

**Validation status:** complete for Phase 04's planned acceptance scope.

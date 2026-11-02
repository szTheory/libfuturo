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

This map was refreshed against all four plan verification blocks, their summaries, the registered tests, and a current canonical run. `./scripts/check.sh` passed locally on 2026-11-01; no hosted CI was dispatched.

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
| 04-02.2 — path isolation for every consumer stage | CONS-01, AUTO-01 | `sh tests/installed-consumer/relocate-consumer.sh --save-restart` — integration | Any required stage lacks its own isolation record, any original path resolves, package lookup escapes the moved prefix, or cleanup fails | Pass. [Current relocation report](evidence/verify-2026-11-01/relocate-libfuturo-relocate.khjpTT.txt) records eight stages with checkout/build/staging unavailable. |
| 04-03.1 — normative obligation traceability | SPEC-01 | `cmake -P cmake/CheckContract.cmake && git diff --check HEAD` — contract check and repository hygiene | Missing obligation mapping/reference, undefined RFC keywords, duplicated profile authority, or nonzero command | Pass. [04-03 summary](04-03-SUMMARY.md); the canonical `contract_traceability` CTest also passed. |
| 04-03.2 — positive conformance and deliberate violations | CONF-03 | `cmake --build build/check --target conformance && ctest --test-dir build/check --output-on-failure -R conformance --no-tests=error` — integration | Positive case fails, a defect variant passes, or either negative control lacks its expected obligation ID and exact mismatch | Pass. [04-03 summary](04-03-SUMMARY.md); canonical `conformance` CTest output is in `build/check/ctest-output.log`. |
| 04-04.1 — cancellation and result-normalizer controls | AUTO-03 | `sh scripts/probe-ctest-cancellation.sh build/check && cmake -DRESULT_CASES=all -P cmake/ValidateRequiredResults.cmake` — integration | Required failure, skip, cancellation, timeout, missing/disabled registration, absent report, or absent proof is accepted; optional applicability counts as required pass | Pass. [04-04 summary](04-04-SUMMARY.md); the [fresh focused probe](evidence/verify-2026-11-01/ctest-cancellation-probe.JH9wFN/probe-facts.txt) records SIGTERM, exit 143, and no JUnit for interruption; the canonical `required_result_controls` CTest also passed. |
| 04-04.2 — canonical identity-bound route | CONS-01, CONS-02, AUTO-01, AUTO-02, AUTO-03 | `./scripts/check.sh` — end-to-end integration | Required inventory/result missing, disabled, skipped, cancelled, proofless, wrong marker/digest, leaked local path/data, or inaccurate profile claim | Pass. [Current identity](evidence/verify-2026-11-01/verification-identity.txt), run `libfuturo-relocate.khjpTT`, binds the canonical CTest and consumer reports. |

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

The current identity and its supporting files are preserved in [the 2026-11-01 run evidence](evidence/verify-2026-11-01/). Run `libfuturo-relocate.khjpTT` records the CTest JUnit/inventory/log/process facts, required-result rows, and relocated consumer report. The evidence shows:

- 20/20 CTests passed, with zero failures, errors, or skips.
- All 22 required result rows passed with registration, enabled, executed, and proof fields true. The hosted current-profile row is separately marked unsupported.
- CTest parent facts show exit 0, no signal, no timeout, and no sanitizer diagnostics.
- The relocated consumer report has the real Nesturbator A/V marker, save/restart and prior-save recovery markers, cleanup success, and eight passing path-isolation stages.
- The identity names exact installed-file and consumer-executable digests. It records `source_worktree=dirty`; the source commit is recorded, and the digests identify the tested installed artifacts. This is not a clean-worktree or reproducible-build claim.

The source commit recorded by this run is `c4d908401ba4b89471812c8edb9e80dff44fd3ff`. The worktree was dirty, and the installed header digest identifies the exact tested copy. These results qualify only the selected macOS 26.6.2 arm64 profile and the exact Nesturbator pin shown in the identity record.

## Nyquist Sign-Off and Limits

- [x] Every planned task has an automated check; none is left pending or skipped.
- [x] No consecutive task block lacks verification.
- [x] Conformance, aggregation, cancellation, relocation, and process cleanup have non-vacuous controls.
- [x] The final canonical route passed and emitted identity-bound evidence.
- [x] Performance/feedback latency is not claimed; it was not retained as a measured route result.

The selected local macOS arm64 profile is validated. Hosted execution, other OS/architectures, browser behavior, hardware accuracy, broad title/board compatibility, and crash isolation remain unqualified. Broader parser-input coverage tracked by `CORE-03` is outside this phase. No new test files were needed because the actual plan checks and canonical tests cover the identified validation gaps; this update records their current commands, behavior, and saved results.

**Validation status:** complete for Phase 04's planned acceptance scope.

## Validation Audit 2026-11-02

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |

## Current-source verification refresh — 2026-11-02

The final canonical route `libfuturo-relocate.lVXlbr` passed `./scripts/check.sh`
on the selected macOS 26.6.2 arm64 profile. Its identity records source commit
`c4d908401ba4b89471812c8edb9e80dff44fd3ff` and a dirty worktree. All 20 CTests
and 22 required result rows passed; the instrumentation-scope check passed 10
negative controls and recorded 22/22 actual compile-flag records. The two
relocated installed-consumer proofs passed. The current-run identity, reports,
and logs are preserved in the shared evidence at
[`Phase 02 evidence`](../02-real-core-session-and-defined-failures/evidence/verify-2026-11-02/).

The hosted current-profile row remains unsupported and unrun. These results
qualify only the selected local macOS arm64 profile and exact Nesturbulator
pin; they do not claim other targets, browser behavior, hardware accuracy, or
exhaustive parser safety.

---
phase: "01"
slug: "muhtari-emscripten-package-and-consumer"
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-09"
---

# Phase 1 — Validation Strategy

> Validate the exact installed public consumer from clean, relocated artifacts in the pinned browser; keep the established native route green.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CMake/CTest for C package and consumer checks; Node built-ins with direct Chrome DevTools Protocol for actual Chromium execution |
| **Config file** | Root `CMakeLists.txt`; new browser consumer CMake configuration and verification script are phase outputs |
| **Quick run command** | `scripts/check-browser-package.sh --compile-only` (to be implemented; focused exact SDK build and dependency-graph control) |
| **Full suite command** | `scripts/check-browser-package.sh` (to be implemented; final JS/Wasm, relocated consumer, loopback HTTP, pinned Chromium identity and mismatch checks) |
| **Estimated runtime** | Planning estimate was not measured at the time; the later exact-candidate run and stage timings are recorded in Phase 3 hosted evidence. |

## Sampling Rate

- **After each implementation task:** run the narrowest matching CMake/CTest or browser check; use the quick command once implemented.
- **After each plan wave:** run that plan's complete route. Run the full browser acceptance route after Wave 2 and the native regression after the final source/build-graph change.
- **Before phase verification:** require the full browser route and `scripts/check.sh` to pass.
- **Max feedback latency:** measure the first run; keep subsequent package checks targeted and avoid redundant full native runs between unrelated edits.

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 01-01-01 | 01 | 1 | BUILD-01 | T-01-01, T-01-02 | Exact core pin; browser target excludes Nesturbator; native default preserved | configure/build + CTest | `scripts/check-browser-package.sh` — final candidate `51a639c`; `build/browser-package/20261110T215551Z-39240/evidence/compile-route.log` | ✅ | ✅ pass |
| 01-01-02 | 01 | 1 | BUILD-01 | T-01-03 | Web package exports an independent identity while native defaults remain unchanged | package + native regression | `scripts/check-browser-package.sh` and `./scripts/check.sh` — candidate `51a639c`; see `03-HOSTED-EVIDENCE.md` | ✅ | ✅ pass |
| 01-02-01 | 02 | 2 | BUILD-02 | T-01-04, T-01-05 | Exported package identity survives relocation; consumer uses only moved install | installed-consumer integration | `scripts/check-browser-package.sh` — final candidate `51a639c`; relocated consumer and identity refusal pass | ✅ | ✅ pass |
| 01-02-02 | 02 | 2 | BUILD-03 | T-01-05, T-01-06 | Exact JS/Wasm artifacts and identity checked before content load; mismatch refused | browser integration | `scripts/check-browser-package.sh` — final candidate `51a639c`; seven pinned-browser scenarios pass | ✅ | ✅ pass |

## Wave 0 Requirements

- [x] `scripts/check-browser-package.sh` — bounded local build/install/relocate/browser route and focused `--compile-only` mode are implemented; the exact final candidate route passed.
- [x] Browser runner — official Chrome for Testing version/checksum, isolated temporary profile, loopback server, preserved diagnostics, and fail-closed result checks are covered by the pinned route.
- [x] CMake/CTest inventory — Muhtari-only target, dependency-graph exclusion, relocated public consumer, and identity refusal controls passed.

## Manual-Only Verifications

All Phase 1 behaviors have automated verification. A real browser process is part of the automated route. Human physical-audio testing, broad browser compatibility and full user-host UAT are outside this phase.

## Validation Sign-Off

- [x] Every planned task has an automated check or a Wave 0 dependency.
- [x] No three consecutive tasks lack automated verification.
- [x] Wave 0 covers the browser/package test infrastructure required by the plans.
- [x] Commands run in non-watch mode and fail on absent or mismatched evidence.
- [x] Feedback latency is recorded in final candidate evidence without an arbitrary threshold.
- [x] Phase verification confirms BUILD-01 through BUILD-03 and the exact automated controls.

**Validation audit (2026-11-10):** 0 behavior-coverage gaps, 0 unresolved validation rows, 0 escalations. The original draft map was not reconciled at phase close; current task rows now cite the completed exact-candidate route and its preserved local/native results. No additional test file or canonical rerun was needed.

## Planning Gates

- Both plan files pass GSD structural validation with complete task and failure criteria.
- API coverage gate passes with 7 capability decisions and 4 reasoned Phase 1 opt-outs.
- Independent plan review passes after correcting phase metadata, public API call semantics, generated-output naming and validation command consistency.
- No implementation build, test, browser run or CI job has run yet.

## Validation Audit 2026-11-10

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |

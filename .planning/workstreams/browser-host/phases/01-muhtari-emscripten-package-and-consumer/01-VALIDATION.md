---
phase: "01"
slug: "muhtari-emscripten-package-and-consumer"
status: draft
nyquist_compliant: false
wave_0_complete: false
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
| **Estimated runtime** | Not measured; measure image/browser cold setup and warm critical path during implementation |

## Sampling Rate

- **After each implementation task:** run the narrowest matching CMake/CTest or browser check; use the quick command once implemented.
- **After each plan wave:** run that plan's complete route. Run the full browser acceptance route after Wave 2 and the native regression after the final source/build-graph change.
- **Before phase verification:** require the full browser route and `scripts/check.sh` to pass.
- **Max feedback latency:** measure the first run; keep subsequent package checks targeted and avoid redundant full native runs between unrelated edits.

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 01-01-01 | 01 | 1 | BUILD-01 | T-01-01, T-01-02 | Exact core pin; browser target excludes Nesturbator; native default preserved | configure/build + CTest | `scripts/check-browser-package.sh --compile-only` | ❌ Wave 0 | ⬜ pending |
| 01-01-02 | 01 | 1 | BUILD-01 | T-01-03 | Web package exports an independent identity while native defaults remain unchanged | package + native regression | `scripts/check-browser-package.sh --package-only && ./scripts/check.sh` | ❌ Wave 0 | ⬜ pending |
| 01-02-01 | 02 | 2 | BUILD-02 | T-01-04, T-01-05 | Exported package identity survives relocation; consumer uses only moved install | installed-consumer integration | `scripts/check-browser-package.sh --consumer-only` | ❌ Wave 0 | ⬜ pending |
| 01-02-02 | 02 | 2 | BUILD-03 | T-01-05, T-01-06 | Exact JS/Wasm artifacts and identity checked before content load; mismatch refused | browser integration | `scripts/check-browser-package.sh` | ❌ Wave 0 | ⬜ pending |

## Wave 0 Requirements

- [ ] `scripts/check-browser-package.sh` — create the bounded local build/install/relocate/browser route and its `--compile-only` mode before relying on it for repeated feedback.
- [ ] Browser runner — resolve one official Chrome for Testing build by exact version/checksum; run with an isolated temporary profile and loopback server; preserve failure diagnostics and fail on missing/mismatched required results.
- [ ] CMake/CTest inventory — ensure the Muhtari-only target and separate installed consumer have targeted named tests, including dependency-graph exclusion and relocation controls.

## Manual-Only Verifications

All Phase 1 behaviors have automated verification. A real browser process is part of the automated route. Human physical-audio testing, broad browser compatibility and full user-host UAT are outside this phase.

## Validation Sign-Off

- [ ] Every planned task has an automated check or a Wave 0 dependency.
- [ ] No three consecutive tasks lack automated verification.
- [ ] Wave 0 covers missing browser/package test infrastructure.
- [ ] Commands run in non-watch mode and fail on absent or mismatched evidence.
- [ ] Feedback latency measured and reported; avoid an arbitrary performance threshold.
- [ ] Set `nyquist_compliant: true` only after phase verification confirms the map and automated controls.

**Approval:** pending automated phase verification

## Planning Gates

- Both plan files pass GSD structural validation with complete task and failure criteria.
- API coverage gate passes with 7 capability decisions and 4 reasoned Phase 1 opt-outs.
- Independent plan review passes after correcting phase metadata, public API call semantics, generated-output naming and validation command consistency.
- No implementation build, test, browser run or CI job has run yet.

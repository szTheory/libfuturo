---
phase: "05"
slug: "installed-muhtari-session"
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-02"
updated: "2026-11-03"
---

# Phase 05 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | C17, CMake, and CTest with required-test, target, and result manifests |
| **Config file** | `CMakeLists.txt`; canonical test inventory in `scripts/check.sh` |
| **Quick run command** | `ctest --test-dir build/check --output-on-failure -R '^muhtari_(session|load_refusals|frame_boundaries|oracle_negative_control|guest_limit|test_seam_scope|package_modes|example)$' --no-tests=error` |
| **Full suite command** | `./scripts/check.sh` |
| **Estimated runtime** | About 137 seconds from the latest canonical run's recorded configure, build, CTest, and relocation stages |

## Sampling Rate

- Run the task-specific command in the map after a task change; all eight task rows now have automated evidence.
- Run `./scripts/check.sh` after each plan wave and before `$gsd-verify-work`.
- **Measured feedback latency:** The latest full route recorded configure 2s, required build 5s, CTest 95s, and relocation 35s (about 137s combined). The slowest Phase 05 CTest was `muhtari_package_modes` at 15.08s; the focused behavior tests were under 0.5s each. See `build/check/verification-identity.txt` and `build/check/ctest-results.junit.xml`.

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Evidence | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|----------|--------|
| 05-01-01 | 01 | 1 | CORE-09, REAL-03, CONS-03 | T-05-01, T-05-04 | Exact pinned Muhtari metadata and public installed session are required; default-off package behavior is independently checked. | installed consumer | `ctest --test-dir build/check --output-on-failure -R '^muhtari_session$' --no-tests=error`; `ctest --test-dir build/check --output-on-failure -R '^muhtari_package_modes$' --no-tests=error`; `./scripts/check.sh` | `tests/installed-consumer/muhtari_session.c`; `tests/installed-consumer/relocate-consumer.sh`; `cmake/ExpectMuhtariPackage.cmake` | `ctest-results.junit.xml#muhtari_session`; `ctest-results.junit.xml#muhtari_package_modes`; `required-results.tsv#installed_muhtari_session` | green |
| 05-01-02 | 01 | 1 | CORE-10 | T-05-03 | Each port's controls, startup and steady sampling, indexed output, PCM, and ownership match the independent oracle. | public and installed consumer | `ctest --test-dir build/check --output-on-failure -R '^muhtari_session$' --no-tests=error`; `sh tests/installed-consumer/relocate-consumer.sh --muhtari-session` | `tests/installed-consumer/muhtari_session.c`; `tests/installed-consumer/muhtari_oracle.h` | `ctest-results.junit.xml#muhtari_session`; `relocation-reports/relocate-libfuturo-relocate.wijgAS.txt#muhtari-session-marker` | green |
| 05-02-01 | 02 | 2 | REAL-03 | T-05-06 | Refused replacement loads preserve prior state and independently expected continuation; successful replacement resets the session. | public and installed consumer | `build/check/muhtari_session --load-refusals`; `sh tests/installed-consumer/relocate-consumer.sh --muhtari-session` | `tests/installed-consumer/muhtari_session.c`; `tests/installed-consumer/relocate-consumer.sh` | `ctest-results.junit.xml#muhtari_load_refusals`; relocation report `#muhtari-load-refusal-marker` | green |
| 05-02-02 | 02 | 2 | CORE-09, CORE-10 | T-05-07, T-05-08 | Valid and rejected buffer/input/work thresholds preserve state; the ordinary indexed comparator detects a deliberate mismatch. | boundary and negative control | `build/check/muhtari_session --frame-boundaries`; `cmake -DMUHTARI_SESSION_EXE=build/check/muhtari_session -P cmake/ExpectMuhtariOracleFailure.cmake` | `tests/installed-consumer/muhtari_session.c`; `cmake/ExpectMuhtariOracleFailure.cmake` | `ctest-results.junit.xml#muhtari_frame_boundaries`; `ctest-results.junit.xml#muhtari_oracle_negative_control`; relocation report boundary and oracle-control markers | green |
| 05-02-03 | 02 | 2 | CORE-09, CORE-10, CONS-03 | T-05-07, T-05-08 | Exact cumulative limit and one-over rejection are exercised; the canonical inventory rejects incomplete installed proof. | private boundary and canonical inventory | `ctest --test-dir build/check --output-on-failure -R '^(muhtari_guest_limit|muhtari_test_seam_scope)$' --no-tests=error`; `./scripts/check.sh` | `tests/muhtari_boundaries.c`; `cmake/ValidateRequiredResults.cmake`; `scripts/check.sh` | `ctest-results.junit.xml#muhtari_guest_limit`; `ctest-results.junit.xml#muhtari_test_seam_scope`; `required-results.tsv#installed_muhtari_session` | green |
| 05-03-01 | 03 | 3 | CONS-03 | T-05-04, T-05-09, T-05-SC | Fresh default-off consumption works without Muhtari artifacts; mismatched preloaded Nesturbator and Muhtari targets are rejected; an enabled package configures from a prefix containing `|`; source-directory override is rejected. | installed package identity controls | `ctest --test-dir build/check --output-on-failure -R '^muhtari_package_modes$' --no-tests=error`; `./scripts/check.sh` | `cmake/ExpectMuhtariPackage.cmake`; `cmake/libfuturoConfig.cmake.in`; `tests/installed-consumer/CMakeLists.txt` | `ctest-results.junit.xml#muhtari_package_modes` marker `core-target-conflicts=nesturbator,muhtari pipe-prefix=accepted`; latest CTest 15.08s | green |
| 05-03-02 | 03 | 3 | CORE-09, CORE-10 | T-05-10 | The public example uses the owned fixture, selected metadata, bounded output, and host-owned buffers. | example smoke | `cmake --build build/check --target muhtari_host muhtari_session`; `ctest --test-dir build/check --output-on-failure -R '^muhtari_example$' --no-tests=error` | `examples/muhtari/main.c`; `cmake/ExpectMuhtariExample.cmake` | `ctest-results.junit.xml#muhtari_example`; fixture digest/provenance and example marker in canonical CTest output | green |
| 05-03-03 | 03 | 3 | CORE-09, REAL-03, CORE-10, CONS-03 | T-05-10 | Shared declarations, conformance, traceability, package, example, and exact local installed evidence agree. | conformance and full route | `./scripts/check.sh` | `tests/conformance.c`; `cmake/CheckContract.cmake`; `scripts/check.sh` | `ctest-results.junit.xml#conformance`; `ctest-results.junit.xml#contract_traceability`; `required-results.tsv` | green |

## Wave 0 Requirements

No standalone Wave 0 was needed. The first tracer task supplied the fixture/oracle and installed-consumer harness, and its focused and canonical checks passed.

## Manual-Only Verifications

All Phase 05 behaviors have automated verification. No user-run verification is required for this phase.

## Evidence Scope

The original Phase 05 canonical run `libfuturo-relocate.uWLLkb` passed 28/28 CTests and all 31 required result rows. Its package-mode control includes conflicting preloaded Nesturbator and Muhtari targets, a successful enabled configure from a prefix containing `|`, and the source-override rejection. The hosted current-profile row remains explicitly unsupported and is outside this local Phase 05 qualification.

The refreshed canonical run on 2026-11-03 passed 29/29 CTests and all 33 required result rows, including the Muhtari installed save/restart proof. `contract_traceability` also ran `ValidateMuhtariDocs.cmake`, checking the selector, media ownership, fixture provenance, commit boundary, and evidence-limit claims. The latest run is `libfuturo-relocate.AyoK5w`, with relocation report `build/check/relocation-reports/relocate-libfuturo-relocate.AyoK5w.txt`; the identity file records the selected source/dependency pins and local macOS 26.6.2 arm64 toolchain. This evidence does not claim hosted CI, hardware, or other-target qualification.

The original run identity records source commit `60412c9425ffa4782ccf346e737db4fa2e601dda` with a dirty worktree; the path-handling fix exercised by that run was committed unchanged afterward. The refreshed run identity records source commit `ed4523d0346e19eab25d37088dc1ff650049dac9` with a dirty worktree because the documentation-validator registration was checked before commit. The tested bytes are preserved in the committed fix.

The latest run identity records source commit `cf1ea3708c448c737e15993c06991fa3cec3c91d` and marks the worktree dirty. It includes the validator registration preserved in commit `9c0a483`.

## Validation Sign-Off

- [x] All eight plan tasks have executed automated checks.
- [x] Sampling continuity: no task is missing automated evidence.
- [x] No standalone Wave 0 was required; the first tracer supplied and ran the test harness.
- [x] No watch-mode flags are used.
- [x] Feedback latency is measured: approximately 137 seconds for the canonical run; the slowest individual Phase 05 CTest was 15.08 seconds.
- [x] `nyquist_compliant: true` is set in frontmatter.

**Approval:** Automated evidence complete; no manual judgment was required (2026-11-02).

## Validation Audit 2026-11-02

| Metric | Count |
|---|---|
| Gaps found | 8 |
| Resolved | 8 |
| Escalated | 0 |

## Validation Audit 2026-11-03

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |

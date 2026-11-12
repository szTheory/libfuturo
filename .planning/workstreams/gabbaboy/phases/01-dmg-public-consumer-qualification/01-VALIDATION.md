---
phase: 01
slug: dmg-public-consumer-qualification
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-12"
---

# Phase 1 — Validation Strategy

## Test infrastructure

| Property | Value |
|---|---|
| Framework | CMake and CTest; shell contract/relocation helpers |
| Config file | `CMakeLists.txt` and `tests/installed-consumer/CMakeLists.txt` |
| Quick run command | `ctest --test-dir build/gabbaboy -R '^gabbaboy_' --output-on-failure --no-tests=error` |
| Full suite command | `bash scripts/check.sh` |
| Compatibility command | `bash scripts/check-muhtari-api8.sh` |
| Feedback latency | Focused CTests run in seconds; final canonical CTest stage took 257 seconds. |

## Sampling rate

- Plan 01 used its focused exact-source feasibility CTest after both tasks.
- Plans 02–05 used focused consumer, contract, package, and result-validator CTests after each task and plan.
- Plan 06 used focused documentation checks followed by the complete canonical and API 8 compatibility routes.
- The final canonical route passed 51/51 CTests and 64/64 required results. The final API 8 route passed 17/17 CTests.

## Per-task verification map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated command | File exists | Status |
|---|---|---:|---|---|---|---|---|---|---|
| 01-01-01 | 01 | 1 | PROFILE-01, PROFILE-02, CONS-01 | — | Public-source bounds and lawful fixture | integration | `ctest --test-dir build/gabbaboy-probe -R '^gabbaboy_feasibility$' --output-on-failure --no-tests=error` | Yes | Green |
| 01-01-02 | 01 | 1 | PROFILE-01, PROFILE-02, PROFILE-03 | — | Input, STOP and output bounds | integration | `ctest --test-dir build/gabbaboy-probe -R '^gabbaboy_feasibility$' --output-on-failure --no-tests=error` | Yes | Green |
| 01-02-01 | 02 | 2 | PROFILE-01, PROFILE-02 | — | Public API creation/load/advance | integration | `ctest --test-dir build/gabbaboy -R '^gabbaboy_source_session$' --output-on-failure --no-tests=error` | Yes | Green |
| 01-02-02 | 02 | 2 | PROFILE-01, COMPAT-01, DOC-01 | — | Stable public layout and accurate count semantics | contract | `ctest --test-dir build/gabbaboy -R '^(gabbaboy_source_session|contract_traceability)$' --output-on-failure --no-tests=error` | Yes | Green |
| 01-03-01 | 03 | 3 | PROFILE-02, PROFILE-03 | — | All logical inputs and STOP wake behavior | integration | `ctest --test-dir build/gabbaboy -R '^gabbaboy_source_input_stop$' --output-on-failure --no-tests=error` | Yes | Green |
| 01-03-02 | 03 | 3 | PROFILE-02, PROFILE-03, CONS-01, COMPAT-01 | — | Refusal preservation, limits and wrong-oracle detection | integration | `ctest --test-dir build/gabbaboy -R '^(gabbaboy_source_(session|input_stop|refusals|boundaries|oracle_controls)|gabbaboy_cumulative_overflow)$' --output-on-failure --no-tests=error` | Yes | Green |
| 01-04-01 | 04 | 4 | CONS-01, PROFILE-02, PROFILE-03 | — | Moved installed package uses only public files | integration | `sh tests/installed-consumer/relocate-gabbaboy.sh build/gabbaboy` | Yes | Green |
| 01-04-02 | 04 | 4 | CONS-01, COMPAT-01, DOC-01 | — | Default-off artifacts and package/source substitution | contract | `ctest --test-dir build/gabbaboy -R '^gabbaboy_package_(modes|controls)$' --output-on-failure --no-tests=error` | Yes | Green |
| 01-05-01 | 05 | 5 | CI-01, CONS-01 | — | Source/installed result pair validation | contract | `ctest --test-dir build/gabbaboy -R '^gabbaboy_result_controls$' --output-on-failure --no-tests=error` | Yes | Green |
| 01-05-02 | 05 | 5 | CI-01, COMPAT-01, CONS-01 | — | Missing, failed, skipped and mismatched results fail closed | contract | `ctest --test-dir build/gabbaboy -R '^(gabbaboy_result_controls|required_result_controls)$' --output-on-failure --no-tests=error` | Yes | Green |
| 01-06-01 | 06 | 6 | DOC-01, PROFILE-01, PROFILE-02 | — | Public guidance matches executable contract | contract | `ctest --test-dir build/gabbaboy -R '^(contract_traceability|gabbaboy_source_session)$' --output-on-failure --no-tests=error` | Yes | Green |
| 01-06-02 | 06 | 6 | CI-01, COMPAT-01, CONS-01, PROFILE-01, PROFILE-02, PROFILE-03 | — | Final source/install artifacts and existing profile compatibility | integration | `bash scripts/check.sh` and `bash scripts/check-muhtari-api8.sh` | Yes | Green |

## Wave 0 requirements

None. Existing CMake/CTest and installed-consumer infrastructure covers every phase requirement.

## Manual-only verifications

None. All phase behaviors are automated and agent-verifiable; physical hardware and subjective game compatibility are outside this phase.

## Validation sign-off

- [x] All 12 plan tasks have automated verification.
- [x] No three consecutive tasks lack automated verification.
- [x] Wave 0 covers every requirement; no new test files were needed.
- [x] No watch-mode flags are used.
- [x] Focused feedback is fast; the longer final canonical route is deliberately run once after the last source change.
- [x] `nyquist_compliant: true`.

**Approval:** Agent-verified from the retained plan summaries, final route reports, and test inventory on 2026-11-12. No test was rerun during this retrospective coverage audit.

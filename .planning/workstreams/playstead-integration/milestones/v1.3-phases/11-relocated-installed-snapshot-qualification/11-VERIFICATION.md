---
phase: 11-relocated-installed-snapshot-qualification
verified: 2026-11-17T22:47:33Z
status: passed
score: 10/10 must-haves verified
covered_files:
  - .planning/workstreams/playstead-integration/phases/11-relocated-installed-snapshot-qualification/11-01-PLAN.md
  - .planning/workstreams/playstead-integration/phases/11-relocated-installed-snapshot-qualification/11-01-SUMMARY.md
  - .planning/workstreams/playstead-integration/phases/11-relocated-installed-snapshot-qualification/11-02-PLAN.md
  - .planning/workstreams/playstead-integration/phases/11-relocated-installed-snapshot-qualification/11-02-SUMMARY.md
  - CMakeLists.txt
  - cmake/CheckContract.cmake
  - cmake/ValidateGabbaBoyResults.cmake
  - docs/contract.md
  - docs/gabbaboy-profile.md
  - docs/support/gabbaboy-dmg-mbc1-snapshot.md
  - scripts/check.sh
  - tests/gabbaboy_result_controls.cmake
  - tests/installed-consumer/CMakeLists.txt
  - tests/installed-consumer/relocate-gabbaboy.sh
covered_digest: "v4:sha256:25419a5adcf997cf811a0daf6016960e7091304f79c32da3762496bedcbd7c46"
behavior_unverified: 0
overrides_applied: 0
decision_coverage:
  honored: 0
  total: 0
  not_honored: []
---

# Phase 11: Relocated Installed Snapshot Qualification — Verification

**Phase Goal:** An SDK adopter can reproduce the complete selected snapshot/save journey from relocated public artifacts and understand exactly what the result qualifies.

**Status:** passed. The installed consumer, reports, public documents, and focused contract obligations are present and connected. This verification uses retained route evidence; it does not rerun the one-time source or canonical routes.

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | A separately relocated public consumer completes the producer/restorer R2/R3 journey with distinct processes and literal continuation. | ✓ VERIFIED | Installed report records the `gabbaboy_installed_snapshot_save_restart` case passed; the JUnit row is active. The consumer registration expects distinct PIDs, R3 retention, R2 reopen-before-ack, and literal continuation. |
| 2 | Installed snapshot capture, replay, refusal, wrong-oracle and save-oracle controls execute as installed cases. | ✓ VERIFIED | `installed-route.report` has passed rows for all six `gabbaboy_installed_snapshot_*` cases; JUnit has those six active cases and no skips or failures. The installed CMake registrations link to the public consumer or copied supervisor. |
| 3 | The downstream process is denied read access to checkout, build, and original staging while the outside-policy probes pass. | ✓ VERIFIED | Report field `isolation_stage` records `checked_paths=checkout,build,staging`, `outside_read=passed,passed,passed`, and `child_read=denied,denied,denied`; the relocation script stages and reads the sentinel before applying the child policy. |
| 4 | Missing, skipped, failed, duplicated, substituted or identity-mismatched evidence fails closed. | ✓ VERIFIED | `cmake/ValidateGabbaBoyResults.cmake` checks required case membership, markers, JUnit and artifact identities; `tests/gabbaboy_result_controls.cmake` includes positive and deliberate mutations. The canonical 82-case CTest run passed its required-result control. |
| 5 | Evidence binds the selected package, source, DMG fixture, build, executables and results to this installed run. | ✓ VERIFIED | The installed report binds source commit `48006ffc7f894d433a8b6ef4d735463456deaaf7`, fingerprint `sha256:cd824cd3f5726965e5fe27633ace3bbfa9b3296749020b2da078370bbeba30fa`, build ID, GabbaBoy v0.3.0/revision, selected `battery_fixture` digest, archives/configs, executable and result artifacts. SHA-256s for referenced report/JUnit/inventory and package/config/executables were recomputed and match. |
| 6 | An adopter can follow public commands to reproduce the relocated proof and find its run-specific records. | ✓ VERIFIED | `docs/support/gabbaboy-dmg-mbc1-snapshot.md` gives the source preflight plus installed CTest command and report/log/JUnit/inventory/package-resolution locations. `contract_traceability` requires the public support file and links. |
| 7 | Public docs state caller-owned opaque spans, exact compatibility identity, capability/default-off behavior and orderly fresh-process scope. | ✓ VERIFIED | `docs/contract.md`, the profile, and the support record state these semantics; `cmake/CheckContract.cmake` asserts the tuple and obligations. The canonical `contract_traceability` case passed. |
| 8 | Guidance keeps guest R2 machine media separate from host R3 save/acknowledgment through the tested failure and successful reopen boundary. | ✓ VERIFIED | Public support and contract describe import-before-advance, restore-before-advance, retained R3 and acknowledgment, controlled pre-rename failure, and R2 reopen-before-ack. Installed JUnit and the report marker show the journey case passed. |
| 9 | Public support qualifies only the exact generated GabbaBoy DMG MBC1 route on Darwin/arm64 and disclaims adoption, interchange, portable-format and crash-durability claims. | ✓ VERIFIED | The support tuple, profile scope and contract exception agree on API/behavior 1/4 and the generated 32 KiB type `$03` route. The docs explicitly exclude Playstead cutover, mGBA interchange, broader compatibility, other targets, stable cross-build state and crash/power-loss durability. |
| 10 | Final-source source and canonical qualification, review and security evidence support the same installed result without overclaiming. | ✓ VERIFIED | Source and installed reports bind the same source commit/fingerprint; the reports record DMG API/behavior 1/4. The retained route commands passed, `11-REVIEW.md` is clean, and `11-SECURITY.md` dispositions T-11-01 through T-11-07 and T-11-SC with no open high-severity finding. |

**Score:** 10/10 must-haves verified; 0 behavior-dependent truths lack test evidence.

### Roadmap Success Criteria

| # | Criterion | Status | Evidence |
|---|---|---|---|
| 1 | Installed public consumer passes the same journey, refusal controls and literal continuation under three-path denial. | ✓ VERIFIED | Report/JUnit and installed registrations described above. |
| 2 | Installed proof identifies exact package, source, fixture and consumer results. | ✓ VERIFIED | Report records source identity, `battery_fixture_bytes=32768`, DMG battery fixture SHA-256 `6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a`, package/config/archive/executable and result digests. |
| 3 | Public guidance states ownership, exact compatibility, orderly limits and save separation without portable/crash promises. | ✓ VERIFIED | Public contract/profile/support records plus passing contract traceability check. |
| 4 | Support is limited to the exact GabbaBoy route/target and excludes Playstead cutover, mGBA interchange and broad Game Boy support. | ✓ VERIFIED | Support record and profile scope sections; confirmed against the exact report tuple. |

## Required Artifacts

| Artifact | Expected | Status | Details |
|---|---|---|---|
| `tests/installed-consumer/CMakeLists.txt` | Six installed snapshot cases using public consumer behavior | ✓ VERIFIED | Six registrations bind replay, capture, refusals, oracle controls, fresh-process save restart and save oracle controls; each has timeout/result marker expectations. |
| `tests/installed-consumer/relocate-gabbaboy.sh` | Moved-prefix-only build, path denial and run report | ✓ VERIFIED | Uses moved prefix with package registries disabled, copies required supervisors before policy, probes all three paths, and emits exact case rows and artifact identities. |
| `cmake/ValidateGabbaBoyResults.cmake` | Fail-closed installed evidence validation | ✓ VERIFIED | Requires exact inventory/results, revision 1/4, markers, JUnit and evidence identity. |
| `tests/gabbaboy_result_controls.cmake` | Positive and deliberate invalid-report controls | ✓ VERIFIED | Includes missing/duplicate/skipped/failed and identity/revision/isolation mutations; positive control remains present. |
| `docs/support/gabbaboy-dmg-mbc1-snapshot.md` | Reproduction, identity, ownership and claim limits | ✓ VERIFIED | Substantive support guide links the actual consumer route and distinguishes SDK qualification from adoption. |
| `docs/contract.md`, `docs/gabbaboy-profile.md` | Discoverable shared contract/profile explanation | ✓ VERIFIED | Both link to the support guide and state bounded claims. |
| `cmake/CheckContract.cmake` | Executable contract obligations | ✓ VERIFIED | Requires support path, links, tuple and scoped ownership/limit claims. |
| `11-QUALIFICATION.md`, `11-REVIEW.md`, `11-SECURITY.md`, `11-VALIDATION.md` | Exact evidence and phase disposition | ✓ VERIFIED | Present; each refers to the current revision-1/4 result and preserves the run boundary. |

## Key Link Verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| `tests/installed-consumer/CMakeLists.txt` | `libfuturo::libfuturo` | Imported package lookup constrained to the moved install prefix | ✓ WIRED | `NO_DEFAULT_PATH` lookup and imported target links are present; installed report identifies the moved package. |
| `tests/installed-consumer/relocate-gabbaboy.sh` | `ExpectGabbaBoySnapshotFailure.cmake`, `ExpectGabbaBoySnapshotSaveRestart.cmake` | Copy supervisors before child path denial | ✓ WIRED | The relocation script copies both files and checks they are nonempty before downstream work. |
| `scripts/check.sh` | Gabbaboy result validator and installed report | Canonical CTest result/report parsing and outer consumer marker | ✓ WIRED | Script extracts the installed report path and consumes CTest output; `check-gabbaboy-snapshot.sh` owns the direct source result validator. Canonical log and required-results inventory bind the passing installed result. |
| `docs/gabbaboy-profile.md` | `docs/support/gabbaboy-dmg-mbc1-snapshot.md` | Relative support link | ✓ WIRED | Exact Markdown link present and required by `CheckContract.cmake`. |
| `docs/contract.md` | `docs/support/gabbaboy-dmg-mbc1-snapshot.md` | Relative support link | ✓ WIRED | Exact Markdown link present and required by `CheckContract.cmake`. |
| `cmake/CheckContract.cmake` | Support/profile/contract docs | Required file and scoped text obligations | ✓ WIRED | Support file and links plus identity/claim-boundary text are asserted. |

The generic `verify.key-links` helper reported only direct-text matches and missed several CMake/script/document links. Direct source inspection above resolved those false negatives; no link remains unverified.

## Behavioral Spot-Checks

| Behavior | Saved evidence | Result | Status |
|---|---|---|---|
| Final source route and compatibility controls | `build/check/source-route.report` (SHA-256 `f692a8a4f14d225adf89f94f1f5e273e3da542dc5ebbd3e62af557e3f9891f6a`); final gate output retained by the phase execution | Source 50/50; default-off 1/1; API 8 9/9; fresh-process 10/10 per the executed gate record | ✓ PASS |
| Relocated installed consumer | `build/check/relocation-reports/libfuturo-gabbaboy-relocate.RHnBtrYN/installed-route.report` (SHA-256 `1b720c0761ba8377d64ab0f076c000cec548509186adf78c6e38825d95c272ef`) | 33 installed cases passed; six snapshot cases passed; checkout/build/staging denied to child process | ✓ PASS |
| Installed JUnit/inventory completeness | `installed-consumer.junit.xml` and `installed-consumer.inventory.json` in the same report directory | JUnit says 33 tests, zero failures, zero skips; inventory contains 33 cases; all six snapshot case names appear | ✓ PASS |
| Canonical project route | `build/check/ctest-output.log`, `build/check/required-results.tsv` | CTest 82/82, required-results 95/95; three relocated consumers passed | ✓ PASS |
| Focused report-control and contract checks after final doc corrections | Phase executor's retained focused CTest result | `gabbaboy_result_controls` and `contract_traceability` passed 2/2 | ✓ PASS |

The source/install result files bind source commit `48006ffc7f894d433a8b6ef4d735463456deaaf7` plus fingerprint `sha256:cd824cd3f5726965e5fe27633ace3bbfa9b3296749020b2da078370bbeba30fa`. The later `4505aed9d3e21395c9cb843e9a9325ff665d167e` docs/CheckContract commit is subsequent history, not the executed source commit; its build-input bytes were already present in the fingerprinted tree.

## Test Quality Audit

| Test File | Linked Req | Active | Skipped | Circular | Assertion Level | Verdict |
|---|---|---:|---:|---|---|---|
| `tests/installed-consumer/CMakeLists.txt` and `tests/installed-consumer/gabbaboy_session.c` | CONS-02 | 33 installed suite cases | 0 | No | Multi-step behavioral checks and literal values | PASS |
| `cmake/ValidateGabbaBoyResults.cmake`, `tests/gabbaboy_result_controls.cmake` | CONS-02 | Positive plus mutation controls | 0 | No | Exact identity, membership and semantic result assertions | PASS |
| `cmake/CheckContract.cmake` | DOC-01, ADOPT-01 | 1 focused CTest | 0 | No | Required support links/tuple/claim obligations | PASS |

The independent consumer oracle is `tests/installed-consumer/gabbaboy_oracle.h`; the test code compares the full expected media span and literal continuation values. The current retained JUnit has no disabled/skipped installed case. No circular expected-value generation or insufficient assertion was identified.

**Disabled tests on requirements:** 0. **Circular patterns detected:** 0. **Insufficient assertions:** 0.

## Decision Coverage

The GSD decision-coverage check returned `total: 0`, `honored: 0`, `not_honored: []` because `11-CONTEXT.md` contains no trackable `<decisions>` block. This is not a coverage gap.

## Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|---|---:|---|---|---|
| `tests/installed-consumer/gabbaboy_session.c` | 2491–2503 | `video_placeholder` / `audio_placeholder` | Info | Sentinel output buffers used by a test helper, not an unimplemented code path. |
| `tests/installed-consumer/gabbaboy_session.c` | 6954 | `XXXXXX` | Info | `mktemp` stage-file template, not a TODO or stub. |
| `tests/installed-consumer/relocate-gabbaboy.sh` | 124 | `XXXXXXXX` | Info | `mktemp` scratch directory template, not a TODO or stub. |

No blocking TODO/FIXME/TBD/XXX markers, empty implementation, or unresolved stub was found in the scoped deliverables.

## Probe Execution

No separate probe script is declared by either plan. The installed test itself runs the outside-policy sentinel read and in-policy checkout/build/staging denial probes; their result is retained in `installed-route.report`.

## Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|---|---|---|---|---|
| CONS-02 | 11-01 | Relocated installed consumer independently proves the selected journey/refusals with checkout/build/staging denial and bound evidence. | ✓ SATISFIED | Report + JUnit + inventory; canonical CTest 82/82 and required-results 95/95. |
| DOC-01 | 11-02 | Public guidance explains ownership, compatibility, orderly fresh-process limits and save/snapshot separation without portable/crash promises. | ✓ SATISFIED | Contract/profile/support documents; focused `contract_traceability` pass. |
| ADOPT-01 | 11-02 | Support record limits claims to exact GabbaBoy route and target and excludes Playstead cutover, mGBA interchange and broad compatibility. | ✓ SATISFIED | Support/profile text, review/security reports and the exact installed report tuple. |

## Human Verification Required

N/A — this is an SDK qualification and documentation phase without a user-facing application flow. All acceptance criteria are verifiable from retained test and review evidence.

## Gaps Summary

No phase-goal gaps found. The installed evidence contains all 33 cases, six snapshot tests, three-path denial, exact source/package/fixture identity, and zero skips/failures. The documentation and contract assertions reflect the qualified route. Qualification is limited to the generated DMG MBC1 type `$03` route on Darwin/arm64, with orderly close/exit only. Playstead runtime cutover, mGBA interchange, other targets, stable portable state, crash/power-loss durability, hardware, release, and publication remain outside this phase.

---

_Verified: 2026-11-17T22:47:33Z_  
_Verifier: gsd-verifier_

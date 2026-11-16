---
phase: 06-cgb-mbc5-battery-save-and-restart
verified: 2026-11-16T01:20:43Z
status: passed
score: 16/16 plan must-haves; 5/5 roadmap truths; 11/11 requirements
covered_files:
  - .planning/workstreams/gabbaboy/phases/06-cgb-mbc5-battery-save-and-restart/06-01-PLAN.md
  - .planning/workstreams/gabbaboy/phases/06-cgb-mbc5-battery-save-and-restart/06-01-SUMMARY.md
  - .planning/workstreams/gabbaboy/phases/06-cgb-mbc5-battery-save-and-restart/06-02-PLAN.md
  - .planning/workstreams/gabbaboy/phases/06-cgb-mbc5-battery-save-and-restart/06-02-SUMMARY.md
  - .planning/workstreams/gabbaboy/phases/06-cgb-mbc5-battery-save-and-restart/06-03-PLAN.md
  - .planning/workstreams/gabbaboy/phases/06-cgb-mbc5-battery-save-and-restart/06-03-SUMMARY.md
  - .planning/workstreams/gabbaboy/phases/06-cgb-mbc5-battery-save-and-restart/06-04-PLAN.md
  - .planning/workstreams/gabbaboy/phases/06-cgb-mbc5-battery-save-and-restart/06-04-SUMMARY.md
  - CMakeLists.txt
  - build/check/ctest-inventory.json
  - build/check/ctest-output.log
  - build/check/ctest-process-facts.txt
  - build/check/ctest-results.junit.xml
  - build/check/relocation-reports/libfuturo-gabbaboy-relocate.BafUKIPD/installed-route.report
  - build/check/required-results.tsv
  - build/check/source-route.report
  - build/check/verification-identity.txt
  - build/muhtari-api8/evidence/api8-20261116T005540Z-6713/installed-route.report
  - build/muhtari-api8/evidence/api8-20261116T005540Z-6713/source-route.report
  - cmake/CheckContract.cmake
  - cmake/ExpectGabbaBoyOracleFailure.cmake
  - cmake/ExpectGabbaBoySaveRestart.cmake
  - cmake/ValidateGabbaBoyResults.cmake
  - docs/gabbaboy-profile.md
  - docs/support/gabbaboy-cgb-v1.md
  - scripts/check-gabbaboy-cgb-mbc5-preflight.sh
  - scripts/check-muhtari-api8.sh
  - scripts/check.sh
  - src/gabbaboy_adapter.c
  - src/synthetic.c
  - tests/fixtures/gabbaboy/README.md
  - tests/gabbaboy_result_controls.cmake
  - tests/installed-consumer/CMakeLists.txt
  - tests/installed-consumer/collect-gabbaboy-cgb-mbc5.sh
  - tests/installed-consumer/gabbaboy_cgb_mbc5_fixture.h
  - tests/installed-consumer/gabbaboy_cgb_mbc5_fixture_check.c
  - tests/installed-consumer/gabbaboy_cgb_mbc5_oracle.h
  - tests/installed-consumer/gabbaboy_session.c
  - tests/installed-consumer/relocate-gabbaboy.sh
covered_digest: "v4:sha256:63f03320ab6b76a97efbee531d17a7362523918c2af8c665d3bd9bfa9f3e1246"
behavior_unverified: 0
overrides_applied: 0
decision_coverage:
  honored: 8
  total: 8
  not_honored: []
---

# Phase 06: CGB MBC5 Battery Save and Restart Verification

**Phase goal:** A LibFuturo host can preserve and restore the selected generated native-CGB MBC5 cartridge's progress across processes through the public source and relocated installed package, while invalid media and failed save replacement preserve the guest and prior save.

**Verified:** 2026-11-16T01:20:43Z  
**Status:** passed

## Goal Achievement

### Roadmap Success Criteria

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | Public profile selects behavior revision 2 and admits only native CGB $1B / 32 KiB ROM / 8 KiB RAM. | VERIFIED | src/gabbaboy_adapter.c checks mode, CGB flag/support, mapper, ROM and RAM sizes before replacement; source and installed reports record API 1 / behavior 2 and fixture digest 0ae72990…537808. |
| 2 | Public media copy/import uses 8,192 caller-owned bytes, a CGB-specific identity, generation rules and refusal preservation. | VERIFIED | Source and installed JUnit rows show the 8,192-byte CGB identity, generations 0/1/2, import generation +1, capacity/identity/extent/timing refusals, preserved outputs/media and continuation. The independent oracle checks the full span. |
| 3 | A fresh process restores host-owned progress before positive advance; hostile records and failed replacement preserve the prior save and usable guest. | VERIFIED | Both JUnit reports show distinct writer/restorer PIDs, import-before-advance, continuation 1→2, zero imports for malformed records, and distinct failed-writer/recovery PIDs with exact prior envelope and acknowledgment. |
| 4 | Source and relocated installed consumers pass the same cases on the qualified local target, with exact paired identity and checkout/build denial; evidence validation fails closed. | VERIFIED | Current source report and installed report both bind to fingerprint sha256:885882db8abad9a8af0deaff50cd29e7217a3a7351b180572b5d8fcd30059932. Installed report records 27/27 passed and checkout/build unavailable to the child; mutation-control CTests reject missing, skipped, stale and substituted evidence. |
| 5 | Existing compatibility behavior and default-off packaging remain covered; public support claims match the bounded evidence. | VERIFIED | Canonical route passed 75/75 CTests and required-results 88/88; the sequential API 8 route passed 17/17 on the same source fingerprint. The support record and contract checks state the selected topology, host ownership/order, local target, recovery limit and unsupported scope. |

**Roadmap score:** 5/5 truths verified.

### Plan Must-Haves

| Plan | Must-have truth | Status | Evidence |
|---|---|---|---|
| 06-01 | CGB profile reports behavior revision 2 without changing API revision or identities. | VERIFIED | Adapter profile query sets API 1 and CGB behavior 2; canonical contract and source/installed reports agree. |
| 06-01 | Selected native CGB MBC5 exposes exactly 8,192 caller-owned bytes under a distinct CGB identity. | VERIFIED | Adapter admission and media callbacks implement this contract; source and installed media cases pass with identity gabbaboy-cgb-mbc5-battery-v1 and exact extent. |
| 06-01 | A different process imports saved progress before positive advance and reaches a second literal checkpoint. | VERIFIED | Source JUnit records distinct writer/restorer PIDs; the installed JUnit records its own distinct PIDs; both show import-before-advance and continuation to literal 2. |
| 06-01 | Fixture validation and exact changed-object checks precede linked public checks in the preflight. | VERIFIED | The preflight script enforces fixture compile/header/digest, pinned source check, exact adapter and consumer object builds, then link and public checks. Verification run: bash scripts/check-gabbaboy-cgb-mbc5-preflight.sh --source build/check, exit 0; all stages passed with the expected fixture digest. The final qualification record also records the cheap gates as passed before its canonical route. |
| 06-02 | Unsupported neighboring cartridges and compatibility-mode battery content cannot replace the active guest. | VERIFIED | Source and installed admission tests pass after exercising neighboring topology and compatibility candidates while checking active guest preservation. |
| 06-02 | Invalid media and records preserve guest state, caller outputs and prior complete save as promised. | VERIFIED | Refusal and envelope tests pass; markers assert full media/generation/output preservation, zero imports, and exact prior record/acknowledgment. |
| 06-02 | Controlled pre-rename failure preserves the prior record/acknowledgment and a fresh process restores it. | VERIFIED | Source and installed recovery JUnit rows record ordinary failure injection, exact previous envelope/acknowledgment, clean stage, and distinct recovery process. |
| 06-02 | Wrong progress, tail and identity expectations fail with ordinary nonzero exits. | VERIFIED | Oracle-control CTest runs the positive path then checks each deliberate mismatch exits 1 with its diagnostic and without a success marker. |
| 06-03 | Relocated installed consumer passes CGB media, restart, refusal, recovery and oracle cases. | VERIFIED | Installed JUnit records all eight CGB MBC5 cases passed from the moved package. |
| 06-03 | Installed execution cannot read checkout/build paths under per-process isolation, with live permissions unchanged. | VERIFIED | Installed report records checkout/build unavailable during downstream configure/build/test; verification identity records the actual denial and preserved host access. |
| 06-03 | Source and installed evidence match exact source, dependency, fixture/oracle, consumer, package and target identities. | VERIFIED | Both route reports carry the same source fingerprint, pinned core revision, CGB fixture/oracle hashes, artifact hashes and Darwin/arm64 target. |
| 06-03 | Canonical evidence validator rejects stale, missing, failed, skipped, malformed and substituted evidence. | VERIFIED | The 75-test canonical run includes the result-control case; retained output shows mutations for omitted rows, skipped tests, wrong identities/digests and malformed reports rejected. Required-results reports 88/88. |
| 06-04 | Final current-source canonical route requires and passes both source and relocated-installed CGB evidence. | VERIFIED | Current source and installed route reports have matching fingerprint sha256:885882db8abad9a8af0deaff50cd29e7217a3a7351b180572b5d8fcd30059932; canonical route passed 75/75 and required-results 88/88. |
| 06-04 | Default-off, API 7, Muhtari API 8, DMG and existing CGB behavior retain their compatibility checks. | VERIFIED | Canonical required route passed 75/75; package mode tests retain default-off/API 7 checks; API 8 source and installed reports both pass at the same fingerprint, 17/17 overall. Existing DMG MBC1/MBC5 and CGB playback rows pass. |
| 06-04 | Public support wording matches the tested topology, ownership, ordering, target and orderly-replacement limits. | VERIFIED | docs/support/gabbaboy-cgb-v1.md and fixture README describe those limits; CheckContract and contract_traceability pass. |
| 06-04 | Passing, failed, unsupported and unrun checks remain visibly distinct. | VERIFIED | 06-QUALIFICATION.md identifies current passed routes, superseded failures, and the hosted-current-profile check as unsupported; no stale run is presented as current qualification. |

**Plan score:** 16/16 must-haves verified. No behavior-dependent truth remains untested.

## Requirements Coverage

| Requirement | Status | Evidence |
|---|---|---|
| PROFILE-10 | SATISFIED | Public CGB profile query reports behavior revision 2 with API revision 1; compatibility contract passed. |
| CONTENT-04 | SATISFIED | Exact native topology is admitted; neighboring and compatibility-mode battery candidates are refused before replacing the active guest. |
| MEDIA-05 | SATISFIED | Caller-owned 8,192-byte copy, distinct CGB identity, full-span oracle and generation 0/1/2 checks pass. |
| MEDIA-06 | SATISFIED | Invalid identity, capacity, extent and timing calls preserve promised outputs, media, generation and continuation. |
| SAVE-07 | SATISFIED | Host-owned envelope restores in a distinct fresh process before positive advance and reaches the next literal checkpoint. |
| SAVE-08 | SATISFIED | Malformed and mismatched envelope matrix is rejected before import and preserves the prior save and usable guest. |
| SAVE-09 | SATISFIED | Controlled pre-rename failure preserves previous bytes/acknowledgment; fresh process restores the previous record. |
| CONS-06 | SATISFIED | Source and relocated installed consumers pass paired exact-identity cases under actual checkout/build denial. |
| COMPAT-06 | SATISFIED | Default-off/API 7, existing DMG/CGB behavior and API 8 compatibility checks pass; no API/ABI or dependency pin change. |
| CHECK-02 | SATISFIED | Canonical route passes; fail-closed evidence mutation controls reject incomplete or substituted results. |
| DOC-06 | SATISFIED | Support guide, profile guide and fixture provenance state the exact tested topology, host contract, qualification target and limitations. |

All 11 Phase 6 requirement IDs in the workstream REQUIREMENTS.md are claimed by the plans and have implementation plus current acceptance evidence. No Phase 6 requirement is orphaned.

## Required Artifacts

| Artifact | Status | Evidence |
|---|---|---|
| tests/installed-consumer/gabbaboy_cgb_mbc5_fixture.h | VERIFIED | Substantive generated fixture; included by source and installed consumer. |
| tests/installed-consumer/gabbaboy_cgb_mbc5_oracle.h | VERIFIED | Separate full-span oracle; expected bytes do not come from core export. |
| scripts/check-gabbaboy-cgb-mbc5-preflight.sh | VERIFIED | Ordered fixture, source identity, exact-object, link and public checks; also passed during verification. |
| tests/installed-consumer/gabbaboy_session.c | VERIFIED | Public consumer roles cover admission, media, save, restore, refusals and negative controls. |
| cmake/ExpectGabbaBoySaveRestart.cmake | VERIFIED | Drives fresh writer/restorer/recovery processes against consumer-owned selected.save. |
| tests/installed-consumer/relocate-gabbaboy.sh | VERIFIED | Stages headers and builds/runs the moved installed consumer under path denial. |
| cmake/ValidateGabbaBoyResults.cmake | VERIFIED | Enforces exact CGB markers, identities, process facts and current evidence fields. |
| tests/gabbaboy_result_controls.cmake | VERIFIED | Positive and hostile-report controls are part of the passing canonical route. |
| docs/gabbaboy-profile.md | VERIFIED | Describes the selected CGB behavior and its separation from DMG claims. |
| docs/support/gabbaboy-cgb-v1.md | VERIFIED | Bounded current support record links the exact qualification. |
| 06-QUALIFICATION.md | VERIFIED | Records exact source/installed/API8 evidence, hashes, target and limitations. |

GSD artifact checks passed for all declared plan artifacts (11/11). Substantive content and live wiring were checked manually; the generic key-link matcher missed several dynamic/public-boundary relationships, which were traced through the consumer, CMake test registrations and route scripts below.

## Key Link Verification

| From | To | Status | Evidence |
|---|---|---|---|
| src/gabbaboy_adapter.c | tests/installed-consumer/gabbaboy_session.c | WIRED | Session calls the public load/copy/import API; the API dispatch reaches the adapter. Source and installed tests exercise those calls. |
| cmake/ExpectGabbaBoySaveRestart.cmake | consumer-owned selected.save | WIRED | Driver passes the selected.save path to writer, refusal, failed-writer and fresh-restorer process roles. |
| CMakeLists.txt | tests/installed-consumer/gabbaboy_session.c | WIRED | Required focused CTests invoke the consumer roles and require exact markers. |
| cmake/ExpectGabbaBoySaveRestart.cmake | consumer-owned selected.save recovery | WIRED | Recovery route first commits a save, injects a pre-rename failure, then passes the same path to another process and verifies exact previous bytes/ack. |
| tests/installed-consumer/relocate-gabbaboy.sh | tests/installed-consumer/CMakeLists.txt | WIRED | Relocation script copies the driver and both CGB headers, configures the staged CMake consumer, builds against the moved package and runs the focused installed test set. |
| scripts/check.sh | cmake/ValidateGabbaBoyResults.cmake | WIRED | Canonical route invokes ValidateRequiredResults.cmake, which includes the GabbaBoy validator; that validator checks both current reports and their identities. |
| scripts/check.sh | 06-QUALIFICATION.md evidence | WIRED | The qualification record names the exact source/installed report paths and hashes produced by the canonical route and matches their source fingerprint. |
| docs/support/gabbaboy-cgb-v1.md | 06-QUALIFICATION.md | WIRED | Support record links the current qualification and states the same bounded scope. |

The CLI key-link heuristic returned false for six rows because it searches simple source references and cannot resolve public API dispatch, dynamic paths, or the canonical validator include chain. Manual traces above confirm those connections; no link is orphaned.

## Data-Flow Trace

| Data | Source | Flow | Status |
|---|---|---|---|
| ROM fixture | Project-authored CGB fixture builder | Fixture → public source/installed consumer → adapter probe/load | FLOWING |
| Battery media | Pinned GabbaBoy core | Core copy → adapter temporary buffer → caller-owned 8,192-byte storage → independent oracle | FLOWING |
| Save record | Consumer-owned envelope | Full envelope validation → public import before positive advance → restored guest progress | FLOWING |
| Installed execution | Moved LibFuturo/GabbaBoy package | Staged consumer links moved archives and runs with checkout/build reads denied | FLOWING |

There is no rendered UI or database-backed value in this infrastructure phase; rendered-value tracing is not applicable.

## Behavioral Spot-Checks

| Behavior | Command/evidence | Result | Status |
|---|---|---|---|
| Exact fixture and source object preflight | bash scripts/check-gabbaboy-cgb-mbc5-preflight.sh --source build/check | Exit 0; fixture digest, pinned core, exact adapter/consumer objects, link and public profile/media checks all passed. Run during verification. | PASS |
| Source CGB journey and refusal invariants | build/check/ctest-results.junit.xml and source-route.report | Eight named CGB MBC5 CTests passed; report records distinct writer/restorer and recovery PIDs, full-span checkpoints, refusal preservation and source identity. | PASS |
| Relocated installed journey and isolation | build/check/relocation-reports/libfuturo-gabbaboy-relocate.BafUKIPD/installed-consumer.junit.xml and installed-route.report | Eight CGB MBC5 CTests passed; 27/27 installed tests passed and checkout/build were unavailable to the downstream process. | PASS |
| Canonical current-source route | build/check/ctest-output.log, required-results.tsv and verification-identity.txt | CTest 75/75; required results 88/88; source and installed reports share the current fingerprint. Hosted-current-profile remains separately unsupported. | PASS |
| API 8 compatibility route | build/muhtari-api8/evidence/api8-20261116T005540Z-6713 source and installed reports | Source and installed routes passed sequentially; 17/17, same source fingerprint. | PASS |
| Contract and result mutation controls | Canonical CTest log/JUnit | Contract traceability and evidence mutation controls passed; malformed, missing, stale, skipped and substituted cases were rejected. | PASS |

The canonical suite and API 8 route were not rerun during verification; their retained final-source reports and process/JUnit evidence were inspected. Only the focused preflight was executed here.

## Probe Execution

No phase-declared probe path or conventional scripts/*/tests/probe-*.sh belongs to this feature phase. The CGB preflight above is the relevant focused executable check and passed. Existing process-cleanup probes are unrelated to this phase's success criteria.

## Anti-Patterns Found

| File | Pattern | Severity | Impact |
|---|---|---|---|
| — | None. | — | No TODO/FIXME/XXX or placeholder stubs were found in the phase implementation files. Matches for XXXXXX are mktemp templates, not debt markers. No empty implementation pattern or disabled requirement-linked test was found. |

The independent media oracle is a separate fixture header and compares literal progress plus the remaining 8,191 bytes; it does not derive expected media from the core export. The host test writes the host-owned envelope as the consumer integration under test.

## Decision Coverage

All 8 trackable decisions in 06-CONTEXT.md are represented in the plans, implementation, support contract or qualification evidence. None were missing. This gate is warning-only and does not change the phase status.

## Human Verification

N/A — infrastructure/library phase. The acceptance criteria cover automated public-consumer behavior and exact qualification evidence; no UI, hardware, or user-facing flow is claimed.

## Residuals

The product goal and all planned qualification truths are verified for generated fixtures on local macOS arm64 with pinned GabbaBoy 0.3.0. Other cartridge topologies, compatibility-mode battery, RTC/rumble, snapshots, crash or power-loss durability, cross-process locking, hardware, browser/other platforms, hosted qualification, game-level compatibility and publication remain outside this claim.

Workstream bookkeeping is stale relative to the verified evidence: STATE.md still says Plan 06-04 is blocked by sandbox denial and 3/4 plans are complete; ROADMAP.md still shows 06-03 and 06-04 unchecked. This verification task did not modify workstream state. The orchestrator should reconcile those records after accepting this report. The stale bookkeeping does not contradict the current fingerprint-bound reports or the achieved code goal.

---

Verified: 2026-11-16T01:20:43Z  
Verifier: gsd-verifier agent

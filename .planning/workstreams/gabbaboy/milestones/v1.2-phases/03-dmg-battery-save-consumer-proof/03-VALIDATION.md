---
phase: "03"
slug: dmg-battery-save-consumer-proof
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-13"
validated: "2026-11-14"
---

# Phase 03 — Validation Strategy

> Behavioral coverage map refreshed after Plans 03-01 through 03-05. All accepted Phase 03 requirements have automated checks; no manual-only requirement remains.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CTest with CMake-built public C consumers and CMake evidence controls |
| **Configuration** | `CMakeLists.txt`; generated source and relocated-installed inventories under `build/check` |
| **Focused command** | `cmake --build build/check --target gabbaboy_source_consumer --parallel 2 && ctest --test-dir build/check -R '^(gabbaboy_source_battery_media|gabbaboy_source_battery_refusals|gabbaboy_source_save_restart|gabbaboy_source_save_envelope_refusals|gabbaboy_source_battery_oracle_controls|gabbaboy_result_controls|required_result_controls|contract_traceability)$' --output-on-failure --no-tests=error` |
| **Canonical commands** | `bash scripts/check.sh` then `bash scripts/check-muhtari-api8.sh` (sequential) |
| **Installed route bound** | `gabbaboy_installed_consumer` CTest timeout is 1,200 seconds; route has 14 required consumer cases |

## Verification Map

| Task ID | Plan | Requirements | Behavioral coverage | Automated command | Evidence/status |
|---------|------|--------------|---------------------|-------------------|-----------------|
| 03-01-01 | 01 | PROFILE-07, CONTENT-01, MEDIA-01, MEDIA-02 | Public DMG profile/capability and revision, exact cartridge selection, full-span media copy/import, and unchanged ROM-only/CGB sessions | `cmake --build build/check --target gabbaboy_source_consumer --parallel 2 && ctest --test-dir build/check -R '^(gabbaboy_source_session|gabbaboy_source_battery_media|gabbaboy_cgb_source_session)$' --output-on-failure --no-tests=error` | Green; current source media/session checks passed |
| 03-01-02 | 01 | CONTENT-01, MEDIA-01, MEDIA-02 | Capacity and identity boundaries, ownership, generation behavior, rejected imports and replacement-topology preservation; deliberate wrong progress/tail/identity oracles fail | `ctest --test-dir build/check -R '^(gabbaboy_source_battery_(media|refusals|oracle_controls))$' --output-on-failure --no-tests=error` | Green; battery media, refusal and oracle-control tests passed |
| 03-02-01 | 02 | SAVE-01, MEDIA-02 | Separate writer/restorer processes validate identity, import before positive work, restore complete checkpoint 1 and continue to literal checkpoint 2 | `ctest --test-dir build/check -R '^gabbaboy_source_save_restart$' --output-on-failure --no-tests=error` | Green; source fresh-process restart passed in the focused post-WR-02 run and final canonical run at fingerprint `4d17e9c…` |
| 03-02-02 | 02 | SAVE-02, SAVE-03, MEDIA-02 | Malformed and mismatched envelopes refuse before import; partial pre-rename failure preserves exact prior save/acknowledgment and fresh recovery | `ctest --test-dir build/check -R '^gabbaboy_source_save_envelope_refusals$' --output-on-failure --no-tests=error` | Green; source envelope refusal/recovery passed in the focused post-WR-02 run and final canonical run at fingerprint `4d17e9c…` |
| 03-03-01 | 03 | CONS-03, SAVE-01, SAVE-02, SAVE-03 | Relocated public-package consumer repeats the save journey under checkout/build path denial | `ctest --test-dir build/check -R '^gabbaboy_installed_consumer$' --output-on-failure --no-tests=error` | Green; relocated CTest passed after WR-02 and again in the final canonical run, with all 14 installed cases and checkout/build path denial at fingerprint `4d17e9c…` |
| 03-03-02 | 03 | CONS-03, SAVE-01, SAVE-02, SAVE-03 | Paired source/installed evidence validates required fields, artifact identities, route rows, and rejects missing, duplicate, failed or substituted evidence | `ctest --test-dir build/check -R '^(gabbaboy_result_controls|required_result_controls)$' --output-on-failure --no-tests=error` | Green; both result-control tests passed |
| 03-03-03 | 03 | CONS-03, MEDIA-01, SAVE-01 | Deliberately wrong battery progress, tail byte and fixture identity are rejected by source and relocated installed consumer controls | `ctest --test-dir build/check -R '^(gabbaboy_source_battery_oracle_controls|gabbaboy_installed_consumer)$' --output-on-failure --no-tests=error` | Green; source controls passed in focused and final runs; installed controls passed in post-WR-02 and final relocated routes |
| 03-04-01 | 04 | DOC-03, PROFILE-07, CONTENT-01, MEDIA-01, MEDIA-02 | Public documentation and fixture provenance agree with the executable contract and generated independent oracle | `ctest --test-dir build/check -R '^(contract_traceability|gabbaboy_source_battery_media|gabbaboy_source_save_restart)$' --output-on-failure --no-tests=error` | Green; contract traceability and behavioral consumers passed |
| 03-04-02 | 04 | COMPAT-03 and all Phase 03 requirements | Local source/installed compatibility routes cover DMG, CGB, API 7 and API 8 without changing selected limits | `bash scripts/check.sh && bash scripts/check-muhtari-api8.sh` | Green at current fingerprint `4d17e9c…`: 60/60 CTests, 73/73 required results in 410.65 seconds, then API 8 17/17 in 100.70 seconds |
| 03-05-01 | 05 | CONTENT-01, MEDIA-01, MEDIA-02, CONS-03 | Copy/import assertion and replacement-matrix injected failures traverse the same refusal CLI; each must exit nonzero and omit the success marker in source and installed routes | `ctest --test-dir build/check -R '^(gabbaboy_source_battery_oracle_controls|gabbaboy_installed_consumer)$' --output-on-failure --no-tests=error` | Green; source and installed controls passed in focused, post-WR-02 relocation, and final canonical runs |
| 03-05-02 | 05 | CONTENT-01, MEDIA-01, MEDIA-02, CONS-03, COMPAT-03, DOC-03 | Refreshed review/qualification records distinguish baseline results from final-source canonical, compatibility, and post-fix focused evidence | `bash scripts/check.sh && bash scripts/check-muhtari-api8.sh` | Green; final canonical/API 8 results and current route identities are recorded in `03-QUALIFICATION.md` at fingerprint `4d17e9c…` |

## Latest Run Evidence

- Final full local canonical route ran at fingerprint `sha256:4d17e9cda6d26ecfd9faaa22ce8284408b293a6a9f67c4fe93441d0ab56f9607`: `bash scripts/check.sh` exited 0 with **60/60 CTests**, **73/73 required results**, and 410.65 seconds elapsed; `bash scripts/check-muhtari-api8.sh` then exited 0 with **17/17 CTests** in 100.70 seconds. Both source and installed route reports bind to this fingerprint.
- After review finding WR-02 changed only the save test consumer's trailing EOF read, the current source consumer rebuilt successfully and its save restart, save envelope refusal, battery refusal, and battery oracle control checks passed **4/4**. The relocated installed consumer CTest passed **1/1** outside the restricted macOS runner; its new report records all **14 installed cases** and checkout/build path denial at fingerprint `sha256:4d17e9cda6d26ecfd9faaa22ce8284408b293a6a9f67c4fe93441d0ab56f9607`.
- The 4/4 focused source run and 1/1 installed run after WR-02 remain retained alongside the final full-suite result. The final canonical and API 8 reruns supersede the older-fingerprint distinction for phase acceptance.
- The EINTR retry itself is not independently fault-injected; it is a test-harness robustness improvement outside the accepted requirement set. Existing save restart/refusal tests pass after the change, and trailing data remains rejected by the envelope mutation matrix.
- The GabbaBoy source/relocated-installed evidence pair records **15 source consumer tests** and **14 installed consumer tests**. Source and installed battery refusal failure injections both require a nonzero process result and no success marker. Qualification is limited to the pinned core, generated fixtures, and local macOS arm64 route described in `03-QUALIFICATION.md`.
- The prior false-green refusal result is superseded by Plan 03-05. The corrected current test expects live progress `0x00` after the first positive frame, returns an unambiguous false result on assertion failure, evaluates both checks, and prints success only after both pass.

## Sampling and Wave 0

- Focused public-consumer and failure-control tests exist and are registered in CTest; source and installed routes execute the same behavioral modes where applicable.
- Result validators have positive source/installed pair controls and deliberate malformed/substitution controls.
- Documentation has an executable contract-traceability check.
- Both canonical commands ran after the Plan 03-05 and WR-02 changes at the current fingerprint. The installed consumer, native host, and compatibility routes remain bounded by their existing test timeouts and isolation rules.
- Sampling is defined per task above; no task lacks an automated check and no watch-mode command is used.

## Manual-Only Verifications

| Behavior | Requirement | Why manual | Test instructions |
|----------|-------------|-----------|-------------------|
| None | — | Every accepted scoped requirement is agent-verifiable through source consumers, relocated installed consumers, evidence controls, documentation checks, or canonical compatibility suites. | — |

The unresolved spec-less assumptions and descriptor-less scope/ownership/qualification prohibitions remain explicit fallback flags in the plans and qualification record. They are not requirements falsely marked as tests and do not create user-run UAT tasks.

## Validation Sign-Off

- [x] All task requirements map to registered behavioral checks.
- [x] Current evidence includes the added Plan 03-05 false-green controls.
- [x] Source and installed test paths were both exercised by the canonical route.
- [x] No manual-only verification is required.
- [x] Wave 0 infrastructure and checks are complete.
- [x] `nyquist_compliant: true`.

**Approval:** Validation audited against the live CTest registrations and current run evidence on 2026-11-14.

## Validation Audit 2026-11-14

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |

Final-source refresh (2026-11-14): the verification map now records `scripts/check.sh` at fingerprint `sha256:4d17e9cda6d26ecfd9faaa22ce8284408b293a6a9f67c4fe93441d0ab56f9607` (60/60 CTests, 73/73 rows, 410.65 seconds) followed by API 8 (17/17 CTests, 100.70 seconds). Both route reports bind to that fingerprint. Audit counts remain unchanged because all ten requirements already had automated coverage.

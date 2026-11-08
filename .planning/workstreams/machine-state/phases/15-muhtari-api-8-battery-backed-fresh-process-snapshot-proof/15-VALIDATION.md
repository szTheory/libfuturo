---
phase: "15"
slug: "muhtari-api-8-battery-backed-fresh-process-snapshot-proof"
status: planned
nyquist_compliant: false
wave_0_complete: false
created: "2026-11-08"
---

# Phase 15 — Validation Strategy

> Per-phase validation contract. All checks are agent-run; no user-run UAT is planned.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Existing CMake/CTest, C17 consumers, shell process supervisor, generated fixture and installed-consumer relocation route |
| **Config files** | Root `CMakeLists.txt`, `tests/installed-consumer/CMakeLists.txt`, existing required-result validators |
| **API 7 regression command** | `./scripts/check.sh` |
| **API 8 focused command** | Planned in 15-01-03: `./scripts/check-muhtari-api8.sh`; separate arm64 API 8 build/prefix. `--focus profile\|fixture\|snapshot\|fresh-process\|installed\|evidence\|contract` runs sampling only; no empty selection is accepted. Default full acceptance first runs after 15-04-03 registers the complete evidence controls. |
| **Hosted CI** | None; no hosted workflow edit or run is in this phase's scope |
| **Measured runtime** | Not measured; research only inspected the existing validation structure |

## Sampling Rate

- After each implementation task, run its focused CTest or contract checker.
- After each plan wave, run the completed source and relocated installed routes relevant to that wave.
- Before phase closeout, run `./scripts/check-muhtari-api8.sh` and the API 7 regression command `./scripts/check.sh` after the final relevant changes.
- Record real command durations and source/build/package/report identities in phase evidence; do not invent estimates or claim unrun checks.
- Keep CI efficiency review out of this phase because hosted CI is expressly out of scope and there is no timing evidence. The durable workflow asks for evidence-led critical-path review whenever a future hosted CI run is in scope.

## Requirement Validation Map

All test names below are new implementation deliverables unless explicitly described as existing. Exact registration ordering, labels and dependency/file ownership appear in [15-SOURCE-AUDIT.md](15-SOURCE-AUDIT.md). No API 8 test has been run, and this map is not evidence.

| Requirement | Task IDs | Required behavior / new checks | Automated command | Status |
|-------------|----------|-------------------------------|-------------------|--------|
| PROFILE-01 | 15-01-01..03; 15-04-01; 15-05-02 | muhtari_api8_profile/package_modes; exact metadata, API 7 and default-off preserved | `./scripts/check-muhtari-api8.sh --focus profile`; `./scripts/check.sh` | pending |
| SNAP-18 | 15-02-02; 15-04-01 | muhtari_api8_snapshot_contract in source and moved consumer; bounded size/ownership/capacity/no advance/unsupported cases | `./scripts/check-muhtari-api8.sh --focus snapshot`; `./scripts/check-muhtari-api8.sh --focus installed` | pending |
| SNAP-19 | 15-02-02; 15-03-02; 15-04-01..03 | Exact-build/config/options/content/extents before native loader; source and installed shared refusal matrix | `./scripts/check-muhtari-api8.sh --focus fresh-process`; `./scripts/check-muhtari-api8.sh --focus installed` | pending |
| SNAP-20 | 15-03-01; 15-04-01 | muhtari_api8_source_fresh_process and downstream muhtari_api8_installed_fresh_process: A R2/R3 close/exit, fresh B R3 import-before-work/R2 restore | `./scripts/check-muhtari-api8.sh --focus fresh-process`; `./scripts/check-muhtari-api8.sh --focus installed` | pending |
| SNAP-21 | 15-02-01..02; 15-03-01..03; 15-04-01 | fixture_boundary/fixture_oracle_controls, shared literal frame/video/audio/full-media oracle, B-local generation; pending boundary or explicit completed-write fallback | `./scripts/check-muhtari-api8.sh --focus fixture`; `./scripts/check-muhtari-api8.sh --focus fresh-process`; `./scripts/check-muhtari-api8.sh --focus installed` | pending |
| SNAP-22 | 15-03-02..03; 15-04-01..03 | Outer envelope versus checksum-valid native semantic invalid; immediate full preservation plus independent continuation; actual oracle/capability controls | `./scripts/check-muhtari-api8.sh --focus fresh-process`; `./scripts/check-muhtari-api8.sh --focus installed`; `./scripts/check-muhtari-api8.sh --focus evidence` | pending |
| SAVE-11 | 15-03-01..02; 15-04-01..03 | R3 selected envelope/payload/ack custody, controlled pre-rename failure, restored R2 explicit verified-readback commit | `./scripts/check-muhtari-api8.sh --focus fresh-process`; `./scripts/check-muhtari-api8.sh --focus installed` | pending |
| QUAL-04 | 15-01-02..03; 15-04-01..03; 15-05-02 | moved package suite, exact route reports, supervisor_controls/result_controls and current actual validator; source report cannot satisfy installed row | `./scripts/check-muhtari-api8.sh --focus evidence`; final `./scripts/check-muhtari-api8.sh` | pending |
| DOC-04 | 15-05-01..02 | muhtari_api8_contract plus extended existing CheckContract/ValidateMuhtariDocs and code-to-doc review | `cmake -P cmake/CheckContract.cmake`; `cmake -P cmake/ValidateMuhtariDocs.cmake`; final command pair | pending |

## Wave 0 Requirements

- [ ] 15-01-01..03: selector/pin/package metadata and focused executable script; register profile/package/contract checks. First tracer uses its explicit configure/build/new CTest command before the wrapper exists.
- [ ] 15-02-01: generated HSC+SaveKey fixture, independent complete span/output oracle and public boundary experiment; register fixture tests before use. Keep pending behavior unclaimed if the accepted completed-write fallback is chosen.
- [ ] 15-02-02: register snapshot contract check before its first focused use; public dispatch and bounded envelope replace the unsupported API 8 route only when implemented.
- [ ] 15-03-01..03: source A/B and complete outer/native refusal tuple, actual oracle/capability and supervisor controls registered before their focused use.
- [ ] 15-04-01: moved-prefix shared public suite and independent installed A/B/negative controls before installed acceptance.
- [ ] 15-04-02..03: real validator and adversarial controls before full qualification. Intermediate validator smoke is `cmake -DRESULT_CASES=muhtari-api8-validator-smoke -P cmake/ValidateRequiredResults.cmake` and cannot qualify either route.
- [ ] 15-03-02: if required, test-only exact native-format CRC helper with known-vector check and provenance/owner. No new runtime, test framework or production dependency is planned.
- [ ] 15-05-01..02: extend contract checks, preserve all API coverage dispositions, then run final `./scripts/check-muhtari-api8.sh` and `./scripts/check.sh` after the last relevant edit and record real evidence/review results.

## Manual-Only Verifications

None anticipated. The selected local macOS arm64 proof, package relocation, process lifecycle, exact save readback, refusal controls, and documentation consistency can all be checked by the agent. Ask the maintainer only if evidence exposes a real scope, authority, or technical decision that cannot be resolved from the approved fallback.

## Validation Sign-Off

- [ ] Plan tasks have focused automated verify commands or explicit Wave 0 dependencies.
- [ ] Sampling continuity has no three consecutive tasks without automated verification.
- [ ] Wave 0 covers any currently missing checks before they are used as acceptance proof.
- [ ] No watch-mode commands are used.
- [ ] Actual feedback latency and final check identities are recorded after execution.
- [ ] Set `nyquist_compliant: true` only after required implementation checks and evidence are complete.

**Automated sign-off:** Pending implementation and agent-run verification.

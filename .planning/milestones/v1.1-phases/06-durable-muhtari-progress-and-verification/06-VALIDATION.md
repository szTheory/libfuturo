---
phase: "06"
slug: "durable-muhtari-progress-and-verification"
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-02"
---

# Phase 06 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | C17 tests registered with CTest |
| **Config file** | `CMakeLists.txt` |
| **Quick run command** | `cmake --build build/check --target conformance muhtari_session required_result_controls muhtari_save_oracle_negative_control && ctest --test-dir build/check --output-on-failure -R '^(conformance|muhtari_session|required_result_controls|muhtari_save_oracle_negative_control)$' --no-tests=error` |
| **Full suite command** | `./scripts/check.sh` |
| **Estimated runtime** | Canonical run completed successfully; individual runtime was not recorded in the phase summary. |

---

## Sampling Rate

- **After every task commit:** Run that task's mapped command below; use the quick-run command for API, adapter, consumer, and result-validation changes.
- **After every plan wave:** Run `./scripts/check.sh`, including the relocated installed consumer and required-result aggregation.
- **Before `$gsd-verify-work`:** Run the full canonical command and retain its report/artifact identities.
- **Max feedback latency:** Measure from the first local run; do not assume the full relocated route is a quick check.

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 06-01-01 | 01 | 1 | SAVE-05 | T-06-01 | Public discovery reports selected configuration metadata while preserving default values; the installed session asserts both configurations. | Installed-session build and test | `cmake --build build/check --target muhtari_session && ctest --test-dir build/check --output-on-failure -R '^muhtari_session$' --no-tests=error` | Five API/adapter/session files are Plan 06-01 Task 1 deliverables | ✅ green |
| 06-01-02 | 01 | 1 | SAVE-05, SAVE-06 | T-06-02 / T-06-03 | The selected diagnostic is copied through the relocated installed boundary, committed at 1/1, and restored by a fresh process at independent 2/2 progress. | Relocated installed tracer | `sh tests/installed-consumer/relocate-consumer.sh --muhtari-save-restart` | Consumer, oracle, downstream CMake target, and route are Plan 06-01 Task 2 deliverables | ✅ green |
| 06-02-01 | 02 | 2 | SAVE-05 | T-06-04 | Incompatible envelope fields and extent fail before import and leave all active media bytes unchanged; valid import then succeeds before guest work. | Installed consumer rejection path | `sh tests/installed-consumer/relocate-consumer.sh --muhtari-save-restart` | Save consumer/oracle from Plan 06-01; rejection modes added by this task | ✅ green |
| 06-02-02 | 02 | 2 | SAVE-06 | T-06-05 | Partial pre-rename failure preserves the exact prior envelope/acknowledgment, removes staging data, and a fresh process recovers the previous state. | Multi-process installed consumer | `sh tests/installed-consumer/relocate-consumer.sh --muhtari-save-restart` | Four process stages become deliverables in this task | ✅ green |
| 06-02-03 | 02 | 2 | SAVE-05, SAVE-06 | T-06-05 | Contract/profile/fixture docs record accepted configuration, provenance, D-05 partial pre-rename failure, exact recovery evidence, and limits enforced by a semantic validator. | Semantic documentation validation | `cmake -DROOT=. -P cmake/ValidateMuhtariDocs.cmake` | Validator, documentation, and closest analog are explicit Plan 06-02 Task 3 deliverables | ✅ green |
| 06-04-01 | 04 | 2 | SAVE-05 | T-06-10 / T-06-SC | Examples and core conformance/session callers use the new signatures with null selection and preserve their former profiles. | Canonical caller build and regression suite | `./scripts/check.sh` | Four call-site files are Plan 06-04 Task 1 deliverables | ✅ green |
| 06-04-02 | 04 | 2 | SAVE-05 | T-06-10 / T-06-SC | Nesturbator, boundary, and disabled optional Muhtari callers retain default metadata behavior and compile. | Canonical caller build and regression suite | `./scripts/check.sh` | Five call-site files are Plan 06-04 Task 2 deliverables | ✅ green |
| 06-03-01 | 03 | 3 | AUTO-04 | T-06-07 / T-06-09 | The canonical route requires separate Muhtari session/save results and validates every save identity and stage result without collapsing negative statuses. | Required-result route | `./scripts/check.sh` | CMake/result validator/shell route changes are explicit Plan 06-03 Task 1 deliverables | ✅ green |
| 06-03-02 | 03 | 3 | AUTO-04 | T-06-08 | Normal save comparison passes, while a deliberately wrong literal fails through the same comparator and its required wrapper observes the precise mismatch. | Oracle negative control | `cmake --build build/check --target required_result_controls muhtari_save_oracle_negative_control && ctest --test-dir build/check --output-on-failure -R '^(required_result_controls|muhtari_save_oracle_negative_control)$' --no-tests=error && ./scripts/check.sh` | Negative-control target and comparator wrapper are explicit Plan 06-03 Task 2 deliverables | ✅ green |

---

## Wave 0 Requirements

- [x] Extend the installed Muhtari consumer with battery configuration, copy/import rejection, independent full-span oracle, and fresh-process save modes.
- [x] Add semantic validation for configuration, ownership, fixture provenance, and evidence-limit documentation.
- [x] Register the separate save/restart required result and wrong-save/progress oracle control in the existing CMake/CTest route.
- [x] Extend the relocated consumer report with source pin and installed executable/core artifact identities for the new save proof.
- [x] Migrate every existing profile/capability query caller to the configuration-aware signature while preserving its default selection.

---

## Manual-Only Verifications

All Phase 6 behaviors have automated verification on the selected local macOS arm64 profile. No user-run UAT task is planned. Other platforms, hosted CI, and hardware remain unsupported or unqualified for this phase.

---

## Validation Sign-Off

- [x] Every implementation task has an automated verification command or an explicit Wave 0 dependency.
- [x] Sampling continuity: no three consecutive implementation tasks lack automated verification.
- [x] Wave 0 covers each missing test or report reference.
- [x] Commands do not use watch mode.
- [x] Set `nyquist_compliant: true` only after the plan and validation audit confirm the coverage map.

**Approval:** validated from automated phase evidence 2026-11-02

## Validation Audit 2026-11-02

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |

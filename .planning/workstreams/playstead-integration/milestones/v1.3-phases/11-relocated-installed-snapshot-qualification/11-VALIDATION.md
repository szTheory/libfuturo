---
phase: "11"
slug: "relocated-installed-snapshot-qualification"
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-17"
---

# Phase 11 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CTest driven by CMake; installed consumer is C17 |
| **Config file** | Root `CMakeLists.txt` and `tests/installed-consumer/CMakeLists.txt` |
| **Quick run command** | `ctest --test-dir build/gabbaboy-snapshot-phase9 --output-on-failure --no-tests=error -R '^gabbaboy_installed_consumer$'` |
| **Full suite command** | `./scripts/check.sh` |
| **Estimated runtime** | Outer installed-relocation route is bounded by its 1,200-second CTest timeout; measure actual runtime on the first authorized run |

---

## Sampling Rate

- **After each implementation task:** Run the narrow CTest or contract check changed by that task.
- **After integration:** Run the outer relocated installed-consumer route and retain its exact package/source/fixture/report identities.
- **Before phase verification:** Run `./scripts/check.sh` once after final changes and confirm the installed route appears in the canonical result inventory.
- **Max feedback latency:** 1,200 seconds for the outer installed route; use narrower checks for intermediate tasks.

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 11-01-01 | 11-01 | 1 | CONS-02 | T-11-01, T-11-02, T-11-03, T-11-04 | Moved-prefix-only consumer proves six snapshot cases; deny checkout/build/original-staging reads with a readable outside-policy staging sentinel; preserve private scratch and timeouts | integration | `ctest --test-dir build/gabbaboy-snapshot-phase9 --output-on-failure --no-tests=error -R '^gabbaboy_installed_consumer$'` | Existing outer route; six installed registrations and staging probe assigned here | Pass — final current-source report binds revision 1/4, all 33 cases, and three-path denial |
| 11-01-02 | 11-01 | 1 | CONS-02 | T-11-02 | Reject missing/duplicate/skipped/failed/substituted installed snapshot results, stale counts and two-path-only isolation | evidence controls + contract | `ctest --test-dir build/gabbaboy-snapshot-phase9 --output-on-failure --no-tests=error -R '^(gabbaboy_result_controls|contract_traceability)$'` | Existing positive/mutation harness and checker; new cases assigned here | Pass — focused controls and contract test passed; see 11-01-SUMMARY.md |
| 11-02-01 | 11-02 | 2 | DOC-01, ADOPT-01 | T-11-05 | Public support/contract/profile state exact ownership, compatibility, orderly-only SDK route/target and adoption/durability exclusions | contract | `ctest --test-dir build/gabbaboy-snapshot-phase9 --output-on-failure --no-tests=error -R '^contract_traceability$'` | Existing checker; support record and obligations assigned here | Pass — current revision-1/4 contract and historical-evidence caveat are traceable |
| 11-02-02 | 11-02 | 2 | CONS-02, DOC-01, ADOPT-01 | T-11-01 through T-11-07, T-11-SC | Scoped code/security/claim review; dispose all threats and block unresolved high severity | review + focused regression | `ctest --test-dir build/gabbaboy-snapshot-phase9 --output-on-failure --no-tests=error -R '^(gabbaboy_result_controls|contract_traceability)$'` | Existing tests; REVIEW/SECURITY records created here | Pass — review clean, all threats disposed, focused controls pass 2/2 |
| 11-02-03 | 11-02 | 2 | CONS-02, DOC-01, ADOPT-01 | T-11-06, T-11-07 | Final-source source proof remains distinct; canonical gate binds complete installed inventory and payload-free exact artifact/result evidence | source + full canonical integration | `bash scripts/check-gabbaboy-snapshot.sh --fresh-process` then `./scripts/check.sh` | Existing commands; exact QUALIFICATION record created here | Pass — exact-source source gate and canonical route passed; 33/33 installed cases and all evidence identities match |

Task IDs/waves match 11-01-PLAN.md and 11-02-PLAN.md. Statuses distinguish the historical Plan 11-01 report from the final current-source run captured in 11-QUALIFICATION.md. Each runnable command is paired with its concrete failure oracle in its plan.

## Final Source Route Identity

The authorized source and canonical routes executed against source commit
`48006ffc7f894d433a8b6ef4d735463456deaaf7` and
`source_worktree_fingerprint` is
`sha256:cd824cd3f5726965e5fe27633ace3bbfa9b3296749020b2da078370bbeba30fa`.
The later docs-only commit `4505aed9d3e21395c9cb843e9a9325ff665d167e` is not
the executed source commit; its docs and `CheckContract` content was already
present in the fingerprinted tree. The fingerprint helper covers `CMakeLists.txt`,
`cmake/`, `src/`, `include/`, `scripts/`, and `tests/`, so this validation note
does not change the recorded fingerprint.

## Required Result Inventory

The required installed inventory is 33 cases: the original 27 plus `gabbaboy_installed_snapshot_replay`, `gabbaboy_installed_snapshot_capture`, `gabbaboy_installed_snapshot_refusals`, `gabbaboy_installed_snapshot_oracle_controls`, `gabbaboy_installed_snapshot_save_restart`, and `gabbaboy_installed_snapshot_save_oracle_controls`. The final report records all 33 as passed with API/behavior revisions 1/4, all six snapshot cases, and three-path denial. The earlier Plan 11-01 report remains historical with revision 3; the final current-source result supersedes it. Research's tentative 29 count covered only the Phase 10 pair and omitted the Phase 9 snapshot refusals.

Require exact report rows, CTest registration/inventory/JUnit status and semantic markers for every installed case, distinct producer/restorer PIDs, all four wrong-oracle classes, literal continuation, R3/ack preservation, pre-rename-failure preservation and R2 reopen-before-ack. Require three-path denial `checkout,build,staging`; absence of the old prefix by itself is insufficient. Package/config/archive/executable/source/build/core/fixture/result identities must match real retained evidence. Missing, skipped, disabled, failed, duplicate, timeout, cancellation, stale/source-only substitution and any identity mismatch fail acceptance.

## Failure Oracles and Sampling Limits

- Installed CTest: nonzero/no-tests/timeout, absent 33-case outer marker, any absent or nonpassing required child, missing staging sentinel denial or wrong identity fails. The inherited wrapper retains its 1200-second outer bound; this is the decisive installed seam and cannot be replaced with a sub-minute unit check.
- Evidence controls: a valid positive or legitimate reindexed pair must pass. Each deliberate mutation must fail for the intended reason. Old 27/29-case or two-path-only reports fail. Focused controls supply quick feedback while the installed route remains the bounded integration check.
- Contract traceability: nonzero or missing support/link/identity/ownership/limit/count obligations fail. Agent review separately checks claim accuracy against actual results; presence of exclusion phrases is insufficient.
- Final source/canonical commands: either nonzero or any missing/skipped/failed required route fails final acceptance. The source command alone is never installed qualification. Both authorized commands passed on the exact identity in 11-QUALIFICATION.md; the canonical route also retained current installed evidence.
- All automated runs launch in background. Diagnose the first attributable failure and rerun affected checks after the fix without changing limits or weakening evidence.

---

## Wave 0 Requirements

Existing CMake/CTest, installed package, relocation harness, support documentation, report-mutation harness and contract-check infrastructure cover this phase. No new framework or external dependency is required. Task 11-01-01 added the six registrations, two staged supervisors and three-path probe; 11-01-02 added fail-closed evidence mutations. Task 11-02-01 adds the support record and contract obligations. Required infrastructure and final current-source evidence are complete; no unassigned missing test infrastructure remains.

---

## Manual-Only Verifications

Scoped code/security/prose judgments in 11-02-02 are agent-owned engineering review, recorded in REVIEW/SECURITY, and are not user-run UAT. No human-only acceptance step is defined. The exact current-source source and installed qualification passed as recorded in 11-QUALIFICATION.md.

## Completeness Probes

See [11-SOURCE-AUDIT.md](11-SOURCE-AUDIT.md) for all seven edge-probe dispositions, the two-stage must-NOT recall/precision pass, eight context-decision mappings and multi-source coverage. Existing no-concurrent-call and orderly-exit scope dismiss newly inferred concurrent/crash guarantees with explicit accepted-contract reasons; installed boundary/idempotency behaviors reuse existing test modes. No probe is silently discarded or converted into a new product promise.

---

## Validation Sign-Off

- [x] All planned tasks have an `<automated>` verify command and explicit failure oracle
- [x] Sampling continuity: no 3 consecutive tasks without automated verify
- [x] Missing test registrations/controls/obligations have explicit owning tasks
- [x] No watch-mode flags
- [x] Feedback latency is explicitly bounded; focused checks precede the long installed gate
- [x] `nyquist_compliant: true` set after final validation

**Status:** All planned automated checks, scoped review, threat dispositions, and exact-source qualification passed. Nyquist compliance is true.

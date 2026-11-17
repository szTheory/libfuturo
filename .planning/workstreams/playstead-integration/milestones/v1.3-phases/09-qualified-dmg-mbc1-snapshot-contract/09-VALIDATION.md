---
phase: "09"
slug: "qualified-dmg-mbc1-snapshot-contract"
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-16"
---

# Phase 09 — Validation Strategy

> Retrospective validation map for the completed Phase 9 plans.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CMake + CTest, with required inventory/JUnit checks in the phase gate |
| **Config file** | `CMakeLists.txt`; dedicated source trees under `build/gabbaboy-snapshot-phase9*` |
| **Quick run command** | `bash scripts/check-gabbaboy-snapshot.sh --focused` |
| **Full suite command** | `bash scripts/check-gabbaboy-snapshot.sh` |
| **Measured runtime** | Not recorded; the phase summary records exact pass inventories and fingerprints. |

## Sampling Rate

- **After each snapshot implementation task:** Run the focused CTest selection in the phase plan after the required object preflight and consumer link.
- **After the final plan:** Run `bash scripts/check-gabbaboy-snapshot.sh`, which includes object preflights, the full selected source compatibility inventory, default-off behavior, and the Muhtari API 8 dispatcher route.
- **Before phase verification:** The exact final snapshot CTest selection and the canonical source gate must pass with no missing or skipped required tests.
- **Max feedback latency:** Not measured. The focused command is the shortest required route; the source-only full route is the phase acceptance gate.

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 09-01-01 | 01 | 1 | PROFILE-01, SNAP-01, SNAP-02 | T-09-01, T-09-02 | Exact loaded DMG MBC1 admission and public replay preserve identity and continuation; capture and sizing do not advance the guest. | CTest | `ctest --test-dir build/gabbaboy-snapshot-phase9 --output-on-failure --no-tests=error -R '^gabbaboy_source_snapshot_replay$'` | Existing; passed in focused 4/4 inventory | pass |
| 09-01-02 | 01 | 1 | SNAP-01, SNAP-02 | T-09-01, T-09-02, T-09-03 | Exact capture size, whole-span short-buffer preservation, caller-buffer lifetime, continuation, and receiver-local media generation are checked through public calls. | CTest | `ctest --test-dir build/gabbaboy-snapshot-phase9 --output-on-failure --no-tests=error -R '^gabbaboy_source_snapshot_(replay|capture)$'` | Existing; passed in focused 4/4 inventory | pass |
| 09-02-01 | 02 | 2 | SNAP-02, SNAP-04, COMPAT-01 | T-09-04, T-09-05 | Checksum-repaired invalid identities and malformed bounds return the required status without changing native state, continuation, outputs, media, or generation. | CTest | `ctest --test-dir build/gabbaboy-snapshot-phase9 --output-on-failure --no-tests=error -R '^gabbaboy_source_snapshot_(replay|capture|refusals)$'` | Existing; passed in focused 4/4 inventory | pass |
| 09-02-02 | 02 | 2 | SNAP-04 | T-09-06 | Positive and negative controls prove that semantic refusal vectors reach their intended checks and helper failures are not swallowed. | CTest / oracle control | `ctest --test-dir build/gabbaboy-snapshot-phase9 --output-on-failure --no-tests=error -R '^gabbaboy_source_snapshot_(replay|capture|refusals|oracle_controls)$'` | Existing; passed in focused 4/4 inventory | pass |
| 09-03-01 | 03 | 3 | PROFILE-01, SNAP-01, SNAP-02, SNAP-04, COMPAT-01 | T-09-07, T-09-09 | Exact source identity, generated test membership, clean pass results, bounded stages, and zero skips are required across the selected snapshot and compatibility routes. | Source gate | `bash scripts/check-gabbaboy-snapshot.sh` | Existing; main 48/48, default-off 1/1, API 8 9/9, focused 4/4; zero skips | pass |
| 09-03-02 | 03 | 3 | PROFILE-01, SNAP-01, SNAP-02, SNAP-04, COMPAT-01 | T-09-08 | Qualification states the exact source/build/fixture boundary and deferred Phase 10/11 work; final review checks the implementation against the approved contract. | CTest + code review | `ctest --test-dir build/gabbaboy-snapshot-phase9 --output-on-failure --no-tests=error -R '^gabbaboy_source_snapshot_(replay|capture|refusals|oracle_controls)$'` and phase review | Existing; four focused tests passed and `09-REVIEW.md` has no open findings | pass |

The recorded full source gate used one source fingerprint for all stages; see [09-QUALIFICATION.md](09-QUALIFICATION.md) and [09-03-SUMMARY.md](09-03-SUMMARY.md) for exact identities and retained logs.

## Wave 0 Requirements

Existing CMake/CTest infrastructure and the phase's required source consumer cover all Phase 9 requirements. No additional test files or dependencies were needed during this retrospective audit.

## Manual-Only Verifications

All Phase 9 acceptance behavior has automated evidence. No human-run test or subjective sign-off is required.

## Validation Sign-Off

- [x] All tasks have automated verification.
- [x] Sampling continuity: no three consecutive tasks lack automated verification.
- [x] Existing test infrastructure covers all phase requirements; no Wave 0 test additions are missing.
- [x] No watch-mode flags are used.
- [x] `nyquist_compliant: true` is set after confirming the retained exact-source results.

**Approval:** Automated validation complete; no manual-only sign-off is required.

## Validation Audit 2026-11-16

| Metric | Count |
|---|---:|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |

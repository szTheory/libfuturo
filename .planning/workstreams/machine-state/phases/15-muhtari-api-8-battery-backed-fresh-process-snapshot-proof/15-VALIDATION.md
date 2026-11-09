---
phase: "15"
slug: "muhtari-api-8-battery-backed-fresh-process-snapshot-proof"
status: complete
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-08"
completed: "2026-11-09"
---

# Phase 15 — Validation Strategy

> All acceptance checks are automated and agent-run. The final evidence and limits are in [local macOS arm64 evidence](evidence/local-macos-arm64.md); no user-run UAT is needed.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Existing CMake/CTest, C17 consumers, shell process supervisors, generated fixtures, and installed-consumer relocation |
| **Configuration** | Root CMake project, installed-consumer CMake project, and production required-result validators |
| **API 7 regression command** | `./scripts/check.sh` |
| **API 8 full qualification command** | `./scripts/check-muhtari-api8.sh`; focused `--focus` modes are sampling only |
| **Hosted CI** | Not run or claimed in this phase |
| **Target** | Darwin arm64, macOS 26.6.2, Apple clang 21.0.0, CMake/CTest 4.4.3, macOS 26.5 SDK |

## Final Acceptance Results

| Requirement | Required behavior | Automated evidence | Status |
|-------------|-------------------|--------------------|--------|
| PROFILE-01 | Exact API 8 profile/package identity; API 7 and default-off behavior preserved | `./scripts/check-muhtari-api8.sh`; `./scripts/check.sh` | pass |
| SNAP-18 | Bounded snapshot size, caller ownership, no-advance capture, and unsupported operation behavior | API 8 source and moved-installed CTest results; public contract checks | pass |
| SNAP-19 | Exact identity/content preflight and shared refusal matrix | Both API 8 route reports; checksum-recomputed metadata controls; refusal preservation | pass |
| SNAP-20 | Source and moved-installed fresh-process A/B lifecycle | Both API 8 route reports independently pass | pass |
| SNAP-21 | Literal frame/video/audio/full-media replay and pending-page boundary | Both reports prove R2 frame 2 pending write and R3 frame 3 published replay at offset 2051 | pass |
| SNAP-22 | Invalid outer/native state refusal preserves continuation, media, generation, save, and acknowledgment | Source and installed refusal/oracle controls pass | pass |
| SAVE-11 | R3 custody, pre-rename failure preservation, and restored R2 commit only after exact readback | Source and installed lifecycle reports pass | pass |
| QUAL-04 | Distinct, validated source and moved-installed package evidence | API 8 validator accepts two independently identified route rows; API 7 canonical validator passes | pass |
| DOC-04 | Header, contract, profile, fixture guide, and executable traceability checks agree | `cmake -P cmake/CheckContract.cmake`; `cmake -P cmake/ValidateMuhtariDocs.cmake`; clean code review | pass |

## Final Commands

- `cmake -P cmake/CheckContract.cmake` — passed after the final documentation and implementation changes.
- `cmake -P cmake/ValidateMuhtariDocs.cmake` — passed after the final documentation and implementation changes.
- `git diff --check` — passed.
- `./scripts/check-muhtari-api8.sh` — passed full qualification: source CTest 12/12, moved-installed CTest 6/6, and both required report rows passed. Run `api8-20261109T032021Z-36597`.
- `./scripts/check.sh` — passed canonical API 7 regression: CTest 40/40 in 168.10 seconds and all 51 required results passed. API 7's hosted profile remains explicitly unsupported.
- `ctest --test-dir build/check -R '^process_tree_cleanup$' --output-on-failure` — passed in isolation after an earlier readiness-rendezvous failure; the final full CTest run also passed it.

## Plan and Wave Coverage

- [x] 15-01-01..03: API selector, package pin/identity, and focused runner checks.
- [x] 15-02-01..02: Generated HSC/SaveKey fixture, public boundary oracle, snapshot contract, and bounded envelope.
- [x] 15-03-01..03: Source A/B lifecycle, refusal preservation, host save custody, and independent negative controls.
- [x] 15-04-01..03: Moved-prefix installed proof, independent route evidence, production result validator, and mutation controls.
- [x] 15-05-01..02: Public docs and traceability, 17-function disposition audit, final reports, corrections, and local evidence.

## Automated Sign-Off

All nine phase requirements have current passing local evidence. The final standard-depth review found no open findings, and the plan-authored ASVS level 1 register has zero open threats. No human judgment or manual-only verification item remains. Local profile, orderly-restart, trust, and durability limits remain as stated in the requirements and evidence; no hosted, hardware, cross-target, release, or publication claim is made.

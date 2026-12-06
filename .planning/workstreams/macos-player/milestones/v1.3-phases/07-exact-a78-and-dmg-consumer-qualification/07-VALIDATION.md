---
phase: "07"
slug: "exact-a78-and-dmg-consumer-qualification"
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-21"
updated: "2026-12-06"
---

# Phase 07 — Validation Strategy

> Feedback was sampled with the fail-closed preflight before each expensive profile route; final source and relocated consumer evidence was refreshed after the last code change.

The December 6 refresh exercised all four plan tasks. The preflights and relocated runs checked path isolation, both profiles passed their required CTest inventories, and the evidence validator rejected the deliberate contradictions. [Current qualification and run evidence](07-QUALIFICATION.md)

## Test Infrastructure

| Property | Value |
|---|---|
| Framework | CTest plus bounded shell qualification harnesses and a standard-library Python evidence validator |
| Config files | `CMakeLists.txt`, `tests/installed-consumer/CMakeLists.txt` |
| Quick run | `scripts/check-linux-api7-profile-consumers.sh --preflight-only` |
| Full phase route | `scripts/check-linux-api7-profile-consumers.sh --profile a78`, then `--profile dmg`, then `--validate-evidence` |
| Target | Local Docker Ubuntu 24.04 x86_64 emulation; no hosted, native desktop, or hardware claim |

## Per-task validation map

| Task | Requirement | Secure behavior | Automated validation | Status |
|---|---|---|---|---|
| 07-01-01 | QUAL-02 | Local Docker context and target/path-denial preflight fails closed | `--preflight-only`; verified positive/negative path probes before route configuration | passed |
| 07-01-02 | VERIFY-06 | Exact A78 source and relocated consumers reject invalid inputs and deny checkout/build/stage access | `--profile a78`; exact 4/4 source and 4/4 relocated test inventories | passed |
| 07-02-01 | QUAL-02 | Exact DMG source and relocated consumers qualify profile, input, output, battery scope, and refusal controls | `--profile dmg`; exact 7/7 source and 7/7 relocated test inventories | passed |
| 07-02-02 | VERIFY-06 | Combined evidence binds core/profile/config, fixture, package, binaries, archives, toolchain, source fingerprint, and route outcomes; contradictions fail | `--validate-evidence`; ten identity, target, result, and latest-attempt mutations rejected | passed |

## Wave 0 and sampling

- [x] Local Docker daemon and pinned Ubuntu image identified; target execution mode recorded as emulated.
- [x] Read-only isolated path probe can read its package and fixture while checkout, build, and original stage paths are denied.
- [x] Canonical fixture sizes and byte hashes recorded for both profiles.
- [x] Exact source and relocated CTest inventories recorded in plan and enforced by each route.
- [x] Cheap syntax, AST, whitespace, and preflight checks passed before the final profile builds.
- [x] Fresh A78 and DMG source/relocated runs completed after the last code change; combined report validation passed.

## Manual-only verifications

All behaviors in Phase 7 have automated local consumer validation. Native Linux window, picker, SDL event, and device-audio behavior belong to Phase 8 and remain unrun here.

## Validation sign-off

- [x] Every plan task has an automated validation or explicit later-phase boundary.
- [x] Preflight occurs before source builds; long routes are not started when preflight fails.
- [x] Selected route CTest inventories are exact and all cases passed.
- [x] Local identity/result contradiction controls reject mismatched evidence.
- [x] Unrun native/hosted/hardware/save/snapshot work is explicitly excluded.

## Validation Audit 2026-12-06

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |

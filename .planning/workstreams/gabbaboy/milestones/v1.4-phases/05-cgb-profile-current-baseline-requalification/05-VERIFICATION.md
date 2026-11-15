---
phase: 05-cgb-profile-current-baseline-requalification
verified: 2026-11-15T18:36:57Z
status: passed
score: "14/14 must-haves verified"
covered_files:
  - .planning/workstreams/gabbaboy/phases/05-cgb-profile-current-baseline-requalification/05-01-PLAN.md
  - .planning/workstreams/gabbaboy/phases/05-cgb-profile-current-baseline-requalification/05-01-SUMMARY.md
  - .planning/workstreams/gabbaboy/phases/05-cgb-profile-current-baseline-requalification/05-02-PLAN.md
  - .planning/workstreams/gabbaboy/phases/05-cgb-profile-current-baseline-requalification/05-02-SUMMARY.md
  - .planning/workstreams/gabbaboy/phases/05-cgb-profile-current-baseline-requalification/05-03-PLAN.md
  - .planning/workstreams/gabbaboy/phases/05-cgb-profile-current-baseline-requalification/05-03-SUMMARY.md
  - .planning/workstreams/gabbaboy/phases/05-cgb-profile-current-baseline-requalification/05-04-PLAN.md
  - .planning/workstreams/gabbaboy/phases/05-cgb-profile-current-baseline-requalification/05-04-SUMMARY.md
  - .planning/workstreams/gabbaboy/phases/05-cgb-profile-current-baseline-requalification/05-05-PLAN.md
  - .planning/workstreams/gabbaboy/phases/05-cgb-profile-current-baseline-requalification/05-05-QUALIFICATION.md
  - .planning/workstreams/gabbaboy/phases/05-cgb-profile-current-baseline-requalification/05-05-SUMMARY.md
  - .planning/workstreams/gabbaboy/phases/05-cgb-profile-current-baseline-requalification/05-06-PLAN.md
  - .planning/workstreams/gabbaboy/phases/05-cgb-profile-current-baseline-requalification/05-06-QUALIFICATION.md
  - .planning/workstreams/gabbaboy/phases/05-cgb-profile-current-baseline-requalification/05-06-SUMMARY.md
  - .planning/workstreams/gabbaboy/phases/05-cgb-profile-current-baseline-requalification/05-REVIEW.md
  - .planning/workstreams/gabbaboy/phases/05-cgb-profile-current-baseline-requalification/05-SECURITY.md
  - .planning/workstreams/gabbaboy/phases/05-cgb-profile-current-baseline-requalification/05-VALIDATION.md
  - CMakeLists.txt
  - cmake/CheckContract.cmake
  - cmake/ValidateGabbaBoyResults.cmake
  - docs/gabbaboy-profile.md
  - docs/support/gabbaboy-cgb-v1.md
  - scripts/check.sh
  - src/gabbaboy_adapter.c
  - src/libfuturo_internal.h
  - tests/fixtures/gabbaboy/README.md
  - tests/gabbaboy_result_controls.cmake
  - tests/installed-consumer/CMakeLists.txt
  - tests/installed-consumer/gabbaboy_fixture.h
  - tests/installed-consumer/gabbaboy_mbc5_fixture.h
  - tests/installed-consumer/gabbaboy_mbc5_oracle.h
  - tests/installed-consumer/gabbaboy_oracle.h
  - tests/installed-consumer/gabbaboy_session.c
  - tests/installed-consumer/relocate-gabbaboy.sh
covered_digest: "v4:sha256:62e4c02fc246b04297bb3e8a615b4a1148671e073a9271a71d53e1fda8927a03"
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: gaps_found
  previous_score: "13/14"
  gaps_closed:
    - "The public CGB support record links readers to the current passing source-and-installed qualification evidence."
  gaps_remaining: []
  regressions: []
---

# Phase 5: CGB Profile Current-Baseline Requalification Verification Report

**Phase Goal:** A host can opt into the GabbaBoy CGB-CPU-E profile from current LibFuturo source and installed artifacts, run generated native-CGB and DMG-compatibility fixtures through the public consumer boundary, and rely on documented limits without changing existing DMG behavior or the public contract.

**Verified:** 2026-11-15T18:36:57Z  
**Status:** passed  
**Re-verification:** Yes — DOC-05 is closed and the full current-source route has now passed.

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | Source and installed consumers select the optional default-off CGB profile and query its complete metadata without changing public API, ABI, or enum values. | ✓ VERIFIED | The adapter and package configuration provide the profile contract; source and installed routes passed at the current CGB fingerprint. |
| 2 | ROM header flags select native CGB or DMG-compatibility behavior, and unsupported content or failed replacement preserves the active guest. | ✓ VERIFIED | Required session and refusal cases passed through source and relocated-installed consumers. |
| 3 | Generated fixtures produce expected frame progress, input response, bounded stereo audio, and deterministic RGB24 through both consumer routes. | ✓ VERIFIED | Independent fixture/oracle checks passed in the 67-test suite and 19-test installed route. |
| 4 | Invalid spans and boundary values are rejected before mutation, preserving caller spans and guest state where promised. | ✓ VERIFIED | Source and installed refusal/boundary cases passed in the canonical run. |
| 5 | The relocated installed consumer runs both CGB fixtures without checkout/build access. | ✓ VERIFIED | The installed route passed; the per-process sandbox denied checkout/build access and the evidence validator accepted the isolation markers. |
| 6 | Source and installed evidence is paired to current LibFuturo source, pinned core, fixtures, package artifacts, and consumer results. | ✓ VERIFIED | Both GabbaBoy reports passed and share commit `bf24b7c9511c3f966093d5d014b4d464c02d46c0` and CGB fingerprint `sha256:3fe6e2011c69f8d9607b8d6e2be1e1b3b390dc1a9d36c3d743bba1a68c0fa893`. |
| 7 | Existing DMG ROM-only/MBC1/MBC5, public API default-off, and other-core regressions remain intact. | ✓ VERIFIED | The canonical route passed all 80 required rows and 67 CTests; no public API/ABI/enums or CI topology change is claimed. |
| 8 | The installed-test inventory accepts 19 tests and rejects the stale 16-test inventory. | ✓ VERIFIED | Positive and negative inventory controls passed in the saved canonical route. |
| 9 | The profile guide/support record identify the pinned software model, generated fixtures, RGB555-to-RGB24 mapping, and local macOS arm64 evidence. | ✓ VERIFIED | Both support documents preserve those details and bounded local qualification claims. |
| 10 | Support claims exclude persistence, RTC, snapshots, game-level, hardware/perceptual, browser, other-platform, hosted, and release qualification. | ✓ VERIFIED | The public support record states these limits. |
| 11 | The final canonical route passes once with source/installed evidence, identities, negative controls, isolation, and compatibility regressions. | ✓ VERIFIED | Current `./scripts/check.sh`: exit 0, 67/67 CTests, 80/80 required rows; source and installed GabbaBoy reports pass, with 19/19 installed tests. The CGB source fingerprint is `sha256:3fe6e2011c69f8d9607b8d6e2be1e1b3b390dc1a9d36c3d743bba1a68c0fa893`. |
| 12 | Historical failures remain distinct and the final result is not overstated. | ✓ VERIFIED | The retained older failure is tied to commit `6b9643b`; this run is tied to `bf24b7c`. Reports and qualification addenda preserve both outcomes. |
| 13 | The MBC5 source report marker is newline-terminated and guarded by a producer-contract check. | ✓ VERIFIED | The producer and control check passed in the current canonical route. |
| 14 | The public support record links to tracked passing qualification evidence. | ✓ VERIFIED | The record links to this `05-06-QUALIFICATION.md` addendum, which records the latest passing route; `CheckContract.cmake` requires the full destination and file existence, and the updated contract passed. |

**Score:** 14/14 truths verified (0 behavior-unverified).

## Current Qualification Evidence

The focused MBC5 host preflight passed before the full route. The canonical
`./scripts/check.sh` run passed on macOS 26.6.2 arm64: 67/67 CTests and 80/80
required results. The installed GabbaBoy consumer passed 19/19 cases. Both
source and installed reports use commit `bf24b7c9511c3f966093d5d014b4d464c02d46c0`
and CGB fingerprint `sha256:3fe6e2011c69f8d9607b8d6e2be1e1b3b390dc1a9d36c3d743bba1a68c0fa893`.

The source report SHA-256 is
`d07a466de09622bb7b3cbb7da34d4f23f8a39251efb99e0d1699d9822a2c1519`; the
installed report SHA-256 is
`eb2f48c0e5789834ff7b8736237b2d67fef1a9a6aaeaede8b4e9505cd5cf9fd7`.
The detailed reports are in `build/check/` for this local run. No checkout or
build permissions were changed. The later documentation/contract-only input
fingerprint is `sha256:c68833ce417edbfff8d7bc1112aaa27fa22a7426eb12323bfbdcb04fa1511879`;
the exact-link contract check passed at that fingerprint, and the native route
was not rerun after this documentation change.

## Requirements Coverage

| Requirement | Status | Evidence |
|---|---|---|
| PROFILE-09 | ✓ SATISFIED | Optional CGB profile metadata and source/installed consumer cases passed. |
| CONTENT-03 | ✓ SATISFIED | Header-selected native and compatibility modes plus failed-replacement preservation passed. |
| OUTPUT-04 | ✓ SATISFIED | Independent frame, input, audio, and RGB24 fixture oracles passed. |
| REFUSAL-01 | ✓ SATISFIED | Invalid spans and unsupported content preserve promised state and caller buffers. |
| CONS-05 | ✓ SATISFIED | Relocated installed CGB route passed with checkout/build denied. |
| COMPAT-05 | ✓ SATISFIED | Existing profile regressions passed in the canonical route. |
| CHECK-01 | ✓ SATISFIED | Required-result identity pairing, negative controls, and route evidence passed. |
| DOC-05 | ✓ SATISFIED | Support link and exact-target/file contract point to the latest passing route addendum and are verified. |

## Review, Security, and Validation

- Code review: resolved; no active findings in `05-REVIEW.md`.
- Security: 12/12 threats closed; no open threats in `05-SECURITY.md`.
- Nyquist: `05-VALIDATION.md` is validated and compliant; Plan 05-06 Task 1 has its contract and whitespace checks recorded.
- Human verification: none required; accepted behavior is covered by automated evidence.

## Gaps Summary

**No phase gaps found.** The prior DOC-05 gap is closed, all eight requirements
have passing evidence, and the full route is bound to CGB fingerprint
`3fe6e201…`. The later link-only source fingerprint
`c68833ce…` has targeted contract evidence and is not represented as a second
native qualification. The previous failed preflight was caused by old source
that did not stage the MBC5 fixture headers; the current runner copies and
checks those headers before configuring the relocated consumer.

---
*Verified: 2026-11-15T18:36:57Z*
*Verifier: reconstructed from current phase evidence after delegated report replacement failed to save; no test rerun during report assembly.*

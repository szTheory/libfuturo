---
phase: 09-qualified-dmg-mbc1-snapshot-contract
verified: 2026-11-17T02:49:22Z
status: passed
score: "11/11 plan truths; 5/5 roadmap truths; 5/5 requirements"
covered_files:
  - .planning/workstreams/playstead-integration/phases/09-qualified-dmg-mbc1-snapshot-contract/09-01-PLAN.md
  - .planning/workstreams/playstead-integration/phases/09-qualified-dmg-mbc1-snapshot-contract/09-01-SUMMARY.md
  - .planning/workstreams/playstead-integration/phases/09-qualified-dmg-mbc1-snapshot-contract/09-02-PLAN.md
  - .planning/workstreams/playstead-integration/phases/09-qualified-dmg-mbc1-snapshot-contract/09-02-SUMMARY.md
  - .planning/workstreams/playstead-integration/phases/09-qualified-dmg-mbc1-snapshot-contract/09-03-PLAN.md
  - .planning/workstreams/playstead-integration/phases/09-qualified-dmg-mbc1-snapshot-contract/09-03-SUMMARY.md
  - .planning/workstreams/playstead-integration/phases/09-qualified-dmg-mbc1-snapshot-contract/09-QUALIFICATION.md
  - .planning/workstreams/playstead-integration/phases/09-qualified-dmg-mbc1-snapshot-contract/09-REVIEW.md
  - .planning/workstreams/playstead-integration/phases/09-qualified-dmg-mbc1-snapshot-contract/09-SECURITY.md
  - .planning/workstreams/playstead-integration/phases/09-qualified-dmg-mbc1-snapshot-contract/09-VALIDATION.md
  - CMakeLists.txt
  - cmake/ExpectGabbaBoySnapshotFailure.cmake
  - docs/gabbaboy-profile.md
  - scripts/check-gabbaboy-snapshot.sh
  - src/gabbaboy_adapter.c
  - src/libfuturo_internal.h
  - src/synthetic.c
  - tests/installed-consumer/gabbaboy_fixture.h
  - tests/installed-consumer/gabbaboy_oracle.h
  - tests/installed-consumer/gabbaboy_session.c
covered_digest: "v4:sha256:d5fbd543227f0cf9170961d1a5d103f179b28184273383df7e13ede221352dd6"
behavior_unverified: 0
overrides_applied: 0
---

# Phase 09: Qualified DMG MBC1 Snapshot Contract Verification

**Phase Goal:** A host can use the public snapshot API for the selected loaded cartridge with exact compatibility identity and predictable success/refusal effects.

**Verified:** 2026-11-17T02:49:22Z
**Status:** passed
**Human verification:** None required; the selected behaviors have automated public-consumer evidence.

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | Snapshot availability and operations are limited to the loaded DMG MBC1 type `$03`, 32 KiB ROM, 8 KiB battery RAM, no RTC or rumble. | VERIFIED | `src/gabbaboy_adapter.c` checks the loaded topology and profile. Public consumer admission/refusal cases and the canonical compatibility inventory passed. |
| 2 | Sizing and capture report the exact opaque extent without advancing the guest; short capacity preserves the destination and machine. | VERIFIED | The public capture consumer checks the exact 197,880-byte extent, zero-work behavior, caller-buffer ownership, and full-span short-buffer preservation. The focused snapshot suite passed 4/4. |
| 3 | Restore requires the exact build, pinned core, profile/configuration, native format, content identity, and bounds, then publishes state only after scratch validation and native acceptance. | VERIFIED | Adapter identity checks, retained source/build identities, exact source fingerprint, and the public replay/refusal tests verify the selected boundary. The eligible instance keeps a bounded 32 KiB ROM copy for scratch-core validation. |
| 4 | Invalid or unsupported snapshots are refused before observable mutation; resumed continuation agrees with independent expectations. | VERIFIED | The public consumer exercises 46 refusal vectors, repaired-checksum semantic mutations, output/media/generation preservation, and continued control equivalence. The exact `2^62` native-clock ceiling STOP case has a generated restore regression; positive work is rejected before execution at the ceiling. |
| 5 | Snapshot support remains optional/default-off and preserves existing DMG, CGB, MBC5, and other selected compatibility routes. | VERIFIED | The final gate passed the main inventory 48/48, default-off 1/1, API 8 9/9, and focused snapshot inventory 4/4, with zero failures or skips. |

**Score:** 5/5 roadmap truths verified; 11/11 plan must-have truths verified; 5/5 requirements satisfied.

## Plan Must-Haves

| Plan | Result | Evidence |
|---|---|---|
| 09-01 | 3/3 truths verified | Exact route admission, public API replay, and capture/sizing behavior are covered by the source consumer and retained test evidence. |
| 09-02 | 4/4 truths verified | Identity-specific refusals, mutation preservation, independent continuation, unsupported routes, and negative-control diagnostics are covered by the refusal table and oracle-control tests. |
| 09-03 | 4/4 truths verified | The canonical source gate and default-off/API 8 routes pass on one build-input fingerprint; final qualification and review retain the bounded scope and deferred later phases. |

## Requirements Coverage

| Requirement | Status | Evidence |
|---|---|---|
| PROFILE-01 | SATISFIED | Exact DMG/default availability and selected topology admission are verified through the public consumer. |
| SNAP-01 | SATISFIED | Exact extent, non-advancing capture, caller-owned storage, and short-capacity preservation pass. |
| SNAP-02 | SATISFIED | Build/core/profile/configuration/native-format/content identity checks bind restore to the qualified route. |
| SNAP-04 | SATISFIED | Refusal vectors preserve native state, continuation, outputs, media, and generation; unsupported operations remain bounded. |
| COMPAT-01 | SATISFIED | The final default-off, main, API 8, snapshot, DMG/CGB/MBC5 compatibility inventories pass. |

## Required Artifacts and Wiring

| Artifact/link | Status | Evidence |
|---|---|---|
| `src/gabbaboy_adapter.c` snapshot codec and commit boundary | VERIFIED | Exact identity and bound validation precede native mutation; scratch validation and continuation checks precede publication. |
| `src/synthetic.c` public snapshot dispatch | VERIFIED | Existing public calls reach the GabbaBoy adapter only for declared capability; unsupported profiles remain unsupported. |
| `tests/installed-consumer/gabbaboy_session.c` | VERIFIED | Public replay, capture, refusal, ceiling, and continuation regressions are wired into CTest. |
| `CMakeLists.txt` and `cmake/ExpectGabbaBoySnapshotFailure.cmake` | VERIFIED | Required positive/negative test membership and exact ordinary-failure controls are enforced. |
| Qualification, review, security, and validation records | VERIFIED | Exact source/build/fixture identity and scope are recorded; review has zero open findings and all 10 registered threats are closed. |

## Evidence Identity

The final source-only gate was `bash scripts/check-gabbaboy-snapshot.sh`. Its recorded build-input fingerprint is `ece9487739e8342c969e97d625745360ae5b6da994e5f409627ae1d03310cebf`; the independent verifier also confirmed the current build-input fingerprint matches. The gate recorded main 48/48, default-off 1/1, API 8 9/9, focused snapshots 4/4, and zero skips. The focused replay, capture, and refusal tests were rerun after the final exact-ceiling fix and passed. See [09-QUALIFICATION.md](09-QUALIFICATION.md) for retained logs, build IDs, and fixture identity.

The GSD coverage digest for this report is `v4:sha256:d5fbd543227f0cf9170961d1a5d103f179b28184273383df7e13ede221352dd6`.

## Limits

This qualifies the generated DMG MBC1 `$03` fixture through the local macOS arm64 source consumer only. Fresh-process R2/R3 persistence remains Phase 10 work; relocated installed-consumer qualification remains Phase 11 work. Other cartridges, CGB snapshot support, other platforms, hardware, hosted CI, release/publication, and game-level compatibility are not qualified here.

At exactly `2^62` half-dots, the pinned core exposes no read-only STOP query. Restore therefore trusts the wrapper STOP flag only when the scratch probe returns no progress at that exact ceiling; positive advancement is rejected before guest work. The SHA-256 envelope checksum detects corruption but does not authenticate snapshot provenance. Both limits are documented in the qualification and are outside the phase's accepted compatibility guarantee.

## Scope Decisions

The implementation keeps the API/ABI stable, uses the exact selected route and generated fixture, keeps the native state opaque, constrains snapshot storage and scratch validation, preserves default-off and other profiles, and leaves Phases 10/11 unclaimed.

## Verification Outcome

No phase-goal gaps remain. The retained exact-source evidence covers all behavior-dependent truths, no behavior is left unverified, and no human-only test is required. The workstream can complete Phase 9; continue at Phase 10 only after reconciling this result in the workstream state.

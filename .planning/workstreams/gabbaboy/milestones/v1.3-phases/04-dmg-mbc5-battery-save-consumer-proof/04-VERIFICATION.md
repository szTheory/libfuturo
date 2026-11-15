---
phase: 04-dmg-mbc5-battery-save-consumer-proof
verified: 2026-11-15T02:16:51Z
status: passed
score: 11/11 must-haves verified
covered_files:
  - .planning/workstreams/gabbaboy/phases/04-dmg-mbc5-battery-save-consumer-proof/04-01-PLAN.md
  - .planning/workstreams/gabbaboy/phases/04-dmg-mbc5-battery-save-consumer-proof/04-01-SUMMARY.md
  - .planning/workstreams/gabbaboy/phases/04-dmg-mbc5-battery-save-consumer-proof/04-02-PLAN.md
  - .planning/workstreams/gabbaboy/phases/04-dmg-mbc5-battery-save-consumer-proof/04-02-SUMMARY.md
  - .planning/workstreams/gabbaboy/phases/04-dmg-mbc5-battery-save-consumer-proof/04-03-PLAN.md
  - .planning/workstreams/gabbaboy/phases/04-dmg-mbc5-battery-save-consumer-proof/04-03-SUMMARY.md
  - .planning/workstreams/gabbaboy/phases/04-dmg-mbc5-battery-save-consumer-proof/04-04-PLAN.md
  - .planning/workstreams/gabbaboy/phases/04-dmg-mbc5-battery-save-consumer-proof/04-04-SUMMARY.md
  - CMakeLists.txt
  - cmake/CheckContract.cmake
  - cmake/ExpectGabbaBoySaveRestart.cmake
  - cmake/ValidateGabbaBoyResults.cmake
  - docs/gabbaboy-profile.md
  - docs/support/gabbaboy-dmg-mbc5-battery.md
  - scripts/check.sh
  - src/gabbaboy_adapter.c
  - tests/browser/browser-docs-contract.test.mjs
  - tests/fixtures/gabbaboy/README.md
  - tests/gabbaboy_result_controls.cmake
  - tests/installed-consumer/CMakeLists.txt
  - tests/installed-consumer/gabbaboy_mbc5_fixture.h
  - tests/installed-consumer/gabbaboy_mbc5_oracle.h
  - tests/installed-consumer/gabbaboy_session.c
  - tests/installed-consumer/relocate-gabbaboy.sh
covered_digest: "v4:sha256:94d945b91633a3f586af4d6ecfba71fe7012d9e211727ae84fd196fce8bdac03"
behavior_unverified: 0
overrides_applied: 0
source_commit: 58dafe9d7670d925b8e629aa6c6c6d7b8df498a2
source_fingerprint: "sha256:d97b456a32bf3d315c09702679729607dd6bb09798c07b988e85a73b574bff76"
---

# Phase 04: DMG MBC5 Battery Save Consumer Proof — Verification

**Phase Goal:** A host integrator can preserve and restore progress from the one supported GabbaBoy DMG MBC5 battery cartridge using the existing LibFuturo media API, with exact ownership and identity, refusal-safe behavior, and reproducible source and relocated-installed evidence.

**Verified source:** Exact-source clone `/private/tmp/libfuturo-gabbaboy-v13-final.MD3ns3`, commit `58dafe9d7670d925b8e629aa6c6c6d7b8df498a2`, tracked-source fingerprint `sha256:d97b456a32bf3d315c09702679729607dd6bb09798c07b988e85a73b574bff76`. This exact-source clone is the implementation evidence; its qualification excludes the shared worktree's unrelated CGB/browser edits. The `covered_digest` is a GSD freshness snapshot computed from the listed covered files in the shared project root, not the qualified-source identity, and does not mean those unrelated edits were tested. Long checks were not rerun; the retained exact-source qualification reports were inspected.

**Status:** passed — all 11 requirements are implemented, wired, and supported by exact-source route evidence.

## Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | The existing DMG profile admits only the selected `$1B` / 32 KiB ROM / 8 KiB RAM cartridge and exposes its bounded, caller-owned media capability without changing API/ABI. | VERIFIED | `src/gabbaboy_adapter.c` selects the MBC5 identity from the loaded cartridge and rejects other topology; `gabbaboy_source_mbc5_profile` and `gabbaboy_source_mbc5_admission` passed. Profile and limits are documented in `docs/gabbaboy-profile.md` and `docs/support/gabbaboy-dmg-mbc5-battery.md`. |
| 2 | Public copy/import transfers the exact 8,192-byte span, enforces mapper identity and pre-advance import, and preserves state and outputs on refusal. | VERIFIED | Adapter copy/import checks and `gabbaboy_session.c` full-span independent oracle/refusal cases; source media/refusal rows passed. |
| 3 | A host-owned save can be restored by a fresh process before positive guest work; malformed records and a controlled pre-rename failure preserve the previous usable record. | VERIFIED | `ExpectGabbaBoySaveRestart.cmake` and source consumer exercise fresh writer/restorer and failure-recovery processes; exact-source report records restart, refusal, oracle, and recovery markers as passed. |
| 4 | The same MBC5 journey passes from relocated installed artifacts with checkout/build access denied, and incomplete or mismatched evidence is rejected. | VERIFIED | Installed route reports all five installed MBC5 rows passed and records checkout/build as unavailable; `ValidateGabbaBoyResults.cmake` and result controls require identities and pass rows. |
| 5 | Existing default-off, ROM-only/MBC1, API 7 and API 8 compatibility remains intact; documentation and local qualification state scope and limits. | VERIFIED | `scripts/check.sh` passed 64/64 CTests and 77/77 required rows; sequential `scripts/check-muhtari-api8.sh` passed 17/17. Qualification and support docs limit evidence to local Darwin/arm64 and the generated fixture. |

**Score:** 5/5 roadmap truths verified; 11/11 requirement IDs verified.

## Requirements Coverage

| Requirement | Status | Evidence |
|---|---|---|
| PROFILE-08 | SATISFIED | Profile API/behavior revisions, caller-media-copy capability and content-selected extent in `src/gabbaboy_adapter.c`; profile CTest passed; public guide records topology, ownership and unchanged API/ABI. |
| CONTENT-02 | SATISFIED | Adapter validates the exact type/geometry; admission test accepts `$1B/00/02` and verifies unsupported replacement preserves active guest. |
| MEDIA-03 | SATISFIED | `lf_copy_media` stages bytes before publishing and reports MBC5 identity, extent and load-relative generation; full-span source media test passed. |
| MEDIA-04 | SATISFIED | `lf_import_media` checks identity, exact extent and positive-advance boundary before import; refusal tests check live guest/media and caller sentinels. |
| SAVE-04 | SATISFIED | Source report records distinct writer/restorer processes, import-before-advance, restored checkpoint 1 and continued checkpoint 2. |
| SAVE-05 | SATISFIED | Envelope-refusal row covers truncation, trailing/oversized data, payload digest, content, profile/configuration, media identity and extent; reports zero imports and exact previous record. |
| SAVE-06 | SATISFIED | Controlled pre-rename failure preserves exact prior envelope/acknowledgment and staging cleanup; separate fresh restorer succeeds. Claim is orderly replacement recovery only. |
| CONS-04 | SATISFIED | Relocated report binds source, fixture/provenance/license, installed package and consumer hashes; checkout/build access unavailable; five installed MBC5 tests passed. |
| COMPAT-04 | SATISFIED | Canonical local results include default-off, ROM-only/MBC1 and API 7 coverage; sequential Muhtari API 8 NTSC/PAL route passed 17/17; no public ABI/API revision change. |
| CI-03 | SATISFIED | `scripts/check.sh` requires MBC5 rows and validator controls; exact-source canonical route passed 64/64 CTests and 77/77 evidence rows. API 8 ran afterward; no CI job/topology change. |
| DOC-04 | SATISFIED | Guide and support record state exact fixture/provenance, license, caller ownership, import order, local evidence and exclusions; qualification is identity-bound. |

## Artifacts and Wiring

| Artifact/link | Status | Evidence |
|---|---|---|
| `src/gabbaboy_adapter.c` | VERIFIED | Substantive topology admission and media copy/import implementation; source consumer calls the public operations. |
| Generated fixture and independent oracle (`tests/installed-consumer/gabbaboy_mbc5_fixture.h`, `gabbaboy_mbc5_oracle.h`) | VERIFIED | Generated fixture is 32,768 bytes; oracle independently checks the complete 8,192-byte media span. |
| Host save consumer and restart orchestration (`gabbaboy_session.c`, `cmake/ExpectGabbaBoySaveRestart.cmake`) | VERIFIED | Host-owned envelope, validation-before-import and distinct process paths produce the reported passing markers. SHA-256 here detects accidental corruption; no keyed authenticity guarantee is claimed or required. |
| Relocated package and evidence gate (`relocate-gabbaboy.sh`, `ValidateGabbaBoyResults.cmake`, `tests/gabbaboy_result_controls.cmake`) | VERIFIED | Installed tests use moved artifacts; production validator is linked into the canonical route and negative controls cover missing/failed/skipped/duplicate/mismatched rows. |
| Consumer → adapter/oracle; installed tests → moved package; reports → validator; canonical script → required tests | WIRED | Direct calls, CTest registration, moved-package report, and route validator are evidenced in code and the retained route records. |
| Media data flow | FLOWING | Generated cartridge → LibFuturo public media copy → caller-owned save payload → validated host envelope → fresh process public import → continued media checkpoints. |

## Qualification and Existing Reviews

Evidence in `.planning/workstreams/gabbaboy/phases/04-dmg-mbc5-battery-save-consumer-proof/04-QUALIFICATION.md` agrees with the exact-source machine reports:

- `scripts/check.sh`: 64/64 CTests, 77/77 required rows; source GabbaBoy 17/17 and relocated installed GabbaBoy 16/16.
- `scripts/check-muhtari-api8.sh`, run after the canonical route: 17/17 tests.
- Source and installed reports bind commit `58dafe9…` and fingerprint `sha256:d97b…`; installed evidence records distinct executable/package hashes and path-denial results.
- UAT: 13/13 automated cases passed. Nyquist validation: compliant, zero remaining gaps. Security audit: 9/9 unique planned threats closed. Code review: clean, no findings.

The exact-source qualification is local Darwin/arm64 software evidence for the generated fixture. It does not establish other MBC5 geometries, rumble, CGB battery, RTC, retail-game or hardware accuracy, other platforms, hosted CI, crash/power-loss durability, a public save format, release, or publication qualification.

## Behavioral Spot-Checks

| Behavior | Evidence | Result |
|---|---|---|
| Public MBC5 profile, admission, media and refusal behavior | Exact-source source route report; named source CTest rows | PASS |
| Fresh-process save/restore, malformed-record refusal and orderly recovery | Exact-source source and installed route reports; named CTest markers | PASS |
| Relocated package operation under checkout/build denial | Installed route report and isolation stage | PASS |
| Required evidence fails closed; compatibility routes remain sequential | Result-control qualification and canonical/API 8 records | PASS |

These checks are based on retained exact-source execution evidence; no long tests were rerun during verification. No phase-declared `probe-*.sh` was present in the reviewed plan/qualification records. The marker scan found no unresolved debt markers; `XXXXXX` matches are `mktemp` templates.

## Anti-Patterns Found

None affecting the phase goal. The validation and UAT records show no outstanding implementation or manual verification gap.

---

_Verified: 2026-11-15T02:16:51Z_  
_Verifier: gsd-verifier_

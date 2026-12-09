---
phase: "07"
slug: "cgb-mbc1-battery-save-and-restart"
status: passed
verified: "2026-11-19T04:50:43Z"
score: "5/5 roadmap truths"
plan_truths: "16/16"
requirements: "11/11"
behavior_unverified: 0
overrides_applied: 0
scope: local Darwin/arm64; generated native-CGB MBC1 fixture; pinned GabbaBoy v0.3.0
source_commit: 2f9c97c954a9c8489fc5ba59ba5b145ba38a7fea
source_worktree_fingerprint: sha256:cbb7c28e6fc9586fbc2db21eeca8b2367fc1c7e55c6b98422a91e077d02b4f65
covered_files:
  - .planning/workstreams/gabbaboy/phases/07-cgb-mbc1-battery-save-and-restart/07-01-PLAN.md
  - .planning/workstreams/gabbaboy/phases/07-cgb-mbc1-battery-save-and-restart/07-01-SUMMARY.md
  - .planning/workstreams/gabbaboy/phases/07-cgb-mbc1-battery-save-and-restart/07-02-PLAN.md
  - .planning/workstreams/gabbaboy/phases/07-cgb-mbc1-battery-save-and-restart/07-02-SUMMARY.md
  - .planning/workstreams/gabbaboy/phases/07-cgb-mbc1-battery-save-and-restart/07-03-PLAN.md
  - .planning/workstreams/gabbaboy/phases/07-cgb-mbc1-battery-save-and-restart/07-03-SUMMARY.md
  - CMakeLists.txt
  - cmake/CheckContract.cmake
  - cmake/ExpectGabbaBoyPackage.cmake
  - cmake/ExpectGabbaBoySaveRestart.cmake
  - cmake/ValidateGabbaBoyResults.cmake
  - docs/gabbaboy-profile.md
  - docs/support/gabbaboy-cgb-v1.md
  - scripts/check-gabbaboy-cgb-mbc1-preflight.sh
  - scripts/check-gabbaboy-cgb-mbc5-preflight.sh
  - scripts/check.sh
  - src/gabbaboy_adapter.c
  - tests/fixtures/gabbaboy/README.md
  - tests/gabbaboy_result_controls.cmake
  - tests/installed-consumer/CMakeLists.txt
  - tests/installed-consumer/collect-gabbaboy-cgb-mbc5.sh
  - tests/installed-consumer/gabbaboy_cgb_mbc1_fixture.h
  - tests/installed-consumer/gabbaboy_cgb_mbc1_fixture_check.c
  - tests/installed-consumer/gabbaboy_cgb_mbc1_oracle.h
  - tests/installed-consumer/gabbaboy_session.c
  - tests/installed-consumer/relocate-gabbaboy.sh
covered_digest: "v4:sha256:c0bee04bbc3bb3a0e4ff826bbb61b545464e3013d97c215dd69ed6a0bedfc0d6"
decision_coverage:
  honored: 8
  total: 8
  not_honored: []
re_verification:
  previous_status: passed
  previous_verified: "2026-11-19T04:29:52Z"
  reason: "Refreshed after the compatibility-preflight source changes; the final paired route already qualified the exact current source."
  gaps_closed: []
  gaps_remaining: []
  regressions: []
human_verification: []
nyquist:
  status: validated
  compliant: true
---

# Phase 7 — Verification

## Goal-backward result

The selected generated native-CGB MBC1 battery cartridge now passes the public
source and relocated installed save/restart routes on local Darwin/arm64. The
canonical source and installed evidence is bound to the same commit and
worktree fingerprint. The sequential Muhtari API 8 compatibility route also
passed after canonical validation.

| Roadmap success criterion | Result | Evidence |
|---|---|---|
| Exact CGB behavior-3 tuple is admitted; unsupported neighboring tuples and CGB compatibility-mode battery are refused before replacing the guest | PASS | Source and installed CGB MBC1 preflight/admission/refusal markers and required results in the paired route reports |
| The 8,192-byte `gabbaboy-cgb-mbc1-battery-v1` span uses caller-owned buffers, correct generation semantics, pre-advance import and preservation on refusals | PASS | Source and installed media/admission/refusal results and exact marker summaries |
| Fresh-process save/restore reaches independent literal progress; malformed records and controlled replacement failure preserve the live guest and previous record | PASS | Restart, envelope-refusal, recovery and oracle-control markers in both reports; distinct-process checks passed |
| Source and relocated installed consumers bind the selected source, core, fixture, artifacts and target; installed execution is denied checkout/build/staging reads | PASS | Canonical required-results accepted 103/103; installed route report and process/isolation evidence retained |
| Default-off and existing regressions remain intact; API/ABI and dependency pin stay unchanged; sequential API 8 passes | PASS | Canonical CTest 90/90, required results 103/103, and API 8 source 17/17 plus installed 7/7; API 8 required results 2/2 |

## Requirement coverage

| Requirement | Source plan(s) | Status | Evidence |
|---|---|---|---|
| PROFILE-11 — CGB behavior revision 3 is identified without changing API/ABI | 07-01 | PASS | Source and installed profile/admission markers in the final paired reports |
| CONTENT-05 — only the selected native-CGB MBC1 battery tuple is admitted | 07-01 | PASS | Fixture, neighboring-tuple refusal, and compatibility-mode refusal cases |
| MEDIA-07 — exact 8,192-byte caller-owned media copy and identity | 07-01 | PASS | Source and installed media-copy/oracle results in the final paired reports |
| MEDIA-08 — exact identity/extent/timing imports with promised output preservation | 07-01 | PASS | Source and installed media/refusal cases in the final paired reports |
| SAVE-10 — host save and fresh-process restore reach independent literal checkpoints | 07-01, 07-02 | PASS | Source and installed restart/oracle markers, including distinct process identities |
| SAVE-11 — malformed or mismatched records are refused while usable state is preserved | 07-02 | PASS | Source and installed envelope-refusal controls in the final paired reports |
| SAVE-12 — prior complete record survives controlled pre-rename failure and restores | 07-02 | PASS | Source and installed recovery cases in the final paired reports |
| CONS-07 — source and isolated installed consumer journeys bind exact artifacts | 07-02, 07-03 | PASS | Installed route report records 41 cases and child checkout/build/staging denial; canonical validator accepted 103/103 rows |
| COMPAT-07 — existing routes and sequential API 8 remain compatible | 07-03 | PASS | Canonical CTest 90/90; API 8 source 17/17 and installed 7/7 |
| CHECK-03 — canonical validation rejects absent, failed, skipped, or stale proof | 07-03 | PASS | Adversarial result controls and final required-results validation 103/103 |
| DOC-07 — public guide, support record, and fixture provenance state the scoped contract | 07-03 | PASS | Documentation contract passed; support record links this bounded qualification |

The milestone integration review also checked the existing CGB MBC5 preflight
path and found stale route-selection, behavior-revision, and denial-schema
expectations. Those harness expectations were corrected; the source preflight
and all eight focused installed CGB MBC5 cases passed before the final paired
qualification below. This route remains a compatibility regression, not an
expansion of the selected CGB MBC1 support claim.

## Earlier passing pair (superseded by integration follow-up)

- Guarded canonical route: `2026-11-19T03:39:54Z`–`2026-11-19T03:46:02Z` (6m08s).
- CTest: 90/90 passed in 275.71s. The source GabbaBoy route recorded 43 cases;
  the relocated installed GabbaBoy route recorded 41/41, including all eight
  CGB MBC1 cases.
- Required evidence: 103/103 passed. The installed CGB MBC1 report contains
  exactly one value for each of the eight validator-required MBC1 marker fields.
- Sequential API 8: `2026-11-19T03:46:08Z`–`2026-11-19T03:47:19Z` (1m11s),
  run `api8-20261119T034608Z-97507`; source CTest 17/17 and installed CTest
  7/7 passed; both required results passed.
- Commit and fingerprint matched before and after both routes:
  `2f9c97c954a9c8489fc5ba59ba5b145ba38a7fea` /
  `sha256:c577e4dc539f94b1c1841d18b3a437db9193c7e054431a3c47c9a408de902580`.

## Final qualification run

- Guarded canonical route: `2026-11-19T04:22:19Z`–`04:28:36Z` (6m17s).
- CTest: 90/90 passed in 283.50s. The source GabbaBoy route recorded 43
  cases; the relocated installed route recorded 41/41, including all eight
  CGB MBC1 cases.
- Required evidence: 103/103 passed. The installed MBC1 report contains all
  eight required summary fields exactly once.
- Sequential API 8: `2026-11-19T04:28:41Z`–`04:29:52Z` (1m11s), run
  `api8-20261119T042841Z-20519`; source CTest 17/17, installed CTest 7/7,
  and required results 2/2 passed.
- Source identity matched before and after both routes: commit
  `2f9c97c954a9c8489fc5ba59ba5b145ba38a7fea`, fingerprint
  `sha256:cbb7c28e6fc9586fbc2db21eeca8b2367fc1c7e55c6b98422a91e077d02b4f65`.

## Focused checks

- PASS — `sh -n tests/installed-consumer/relocate-gabbaboy.sh`,
  `bash -n scripts/check.sh`, guarded-wrapper `bash -n`, and `git diff --check`.
- PASS — `cmake -DPROJECT_ROOT="$PWD" -P tests/gabbaboy_result_controls.cmake`,
  including the new missing-MBC1-summary-field rejection control.
- PASS — generated fixture preflight and `cmake -P cmake/CheckContract.cmake`.
- PASS — corrected CGB MBC5 source preflight and focused relocated installed
  route, 8/8; report SHA-256
  `ef89f88e35ff27d573a9ff9d8c4cf61623f3da4c78094ac48fb75999cb1bb94f`.
- PASS — 142 retained evidence files verify against
  `build/gabbaboy-phase7.3MvgmDxV/retained-evidence.sha256` (manifest SHA-256
  `067726a3c93ab5d4d3b954fc2d873dc259fee02ae6492f6bda19bc99f2222d5a`).

## Primary report identities

| Evidence | Path | SHA-256 |
|---|---|---|
| Canonical source route report | `build/gabbaboy-phase7.3MvgmDxV/canonical.report` | `b033c1327de0e52c46ed25aee292d0c234342d086feea5edbbe2c92b97468ab8` |
| Canonical required results | `build/check/required-results.tsv` | `1c4efa35b67ba58a279f22778ce56fa0d0ed6606191bfbcad7708bd213e1e920` |
| Relocated installed GabbaBoy report | `build/check/relocation-reports/libfuturo-gabbaboy-relocate.FPCPU1OD/installed-route.report` | `cab447de7a21efff221d8b7efc0e39f993cb58754f1f83edae6dd6a690a68759` |
| Focused installed CGB MBC5 report | `build/gabbaboy/relocation-reports/libfuturo-gabbaboy-relocate.4GB3Ib46/installed-cgb-mbc5-preflight.report` | `ef89f88e35ff27d573a9ff9d8c4cf61623f3da4c78094ac48fb75999cb1bb94f` |
| API 8 source route report | `build/gabbaboy-phase7.3MvgmDxV/api8.report` | `0273e891eb6810dd24303fdfcef68c3c66f7317ae328cd50a2e0aa7bf2563c2a` |
| API 8 installed route report | `build/muhtari-api8/evidence/api8-20261119T042841Z-20519/installed-route.report` | `81d0aa8f4d3f3f1e3a26a41024302a3b68331f7db2faf763ec8f068f5bded594` |

The complete API 8 evidence directory, installed GabbaBoy package/consumer
artifacts, canonical CTest output/JUnit/inventory, source consumer and
archives, required-results table, API 8 route artifacts, and focused CGB MBC5
preflight report are copied beneath
`build/gabbaboy-phase7.3MvgmDxV/retained-evidence/` and bound by its manifest.

## Phase-level verification checks

- Plan must-haves: 07-01 6/6, 07-02 5/5, and 07-03 5/5 are satisfied by the
  source and installed consumer routes, strict paired-report validation,
  compatibility run, and documentation contract.
- Declared artifacts: GSD's artifact checks passed 4/4 for 07-01, 3/3 for
  07-02, and 5/5 for 07-03. The C/CMake links were also traced through the
  public consumer target, route-specific CTest registrations, relocation
  staging/build, and `scripts/check.sh` validator invocation. The generic
  source-reference checker does not follow these build and command edges.
- Decision coverage: all 8 trackable Phase 7 context decisions are reflected
  in the shipped artifacts.
- Nyquist: `07-VALIDATION.md` is `validated`, `nyquist_compliant: true`, and
  every task row is green. The plan does not declare a separate probe script.
- Human checks: none. This is a core API and consumer-qualification phase;
  every acceptance behavior is covered by agent-run source/installed tests.
- The final focused CGB MBC5 compatibility review found no remaining issues;
  see [review follow-up](07-REVIEW-COMPAT-FOLLOWUP.md).

## Scope limits

This verifies one generated fixture and pinned software core on Darwin/arm64.
It does not qualify retail games, general CGB MBC1 behavior, hardware, other
platforms, hosted CI, Playstead, release behavior, crash/power-loss durability,
or cross-process locking. No Git staging, commit, reset, branch, worktree, tag,
or release operation was performed.

# Phase 04 Integration Audit — GabbaBoy v1.3

## Verdict

**PASS — 4/4 required integration paths WIRED; 3/3 end-to-end flow types complete in both source and relocated-installed routes (6/6 route-flow instances); 0 BLOCKERs.**

The audit is bound to exact-source commit `58dafe9d7670d925b8e629aa6c6c6d7b8df498a2`, tracked-source fingerprint `sha256:d97b456a32bf3d315c09702679729607dd6bb09798c07b988e85a73b574bff76`, Darwin/arm64. The retained source report and installed report both identify that commit/fingerprint and report `route_status=passed`. Evidence is recorded in [04-QUALIFICATION.md](04-QUALIFICATION.md), [04-VERIFICATION.md](04-VERIFICATION.md), and the exact-source clone's `build/check/source-route.report` and `build/check/relocation-reports/libfuturo-gabbaboy-relocate.1870BqlB/installed-route.report`.

The user-pasted preflight retained at `/private/tmp/libfuturo-gabbaboy-relocate.trJkp4em` exited 2 because its downstream consumer compile could not find `gabbaboy_mbc5_fixture.h`. That retained scratch predates commits `2fa82cf` and `590ade0`, which stage both MBC5 headers and fail early if either is missing. Exact-source commit `58dafe9` includes those fixes and passed the relocated preflight and canonical route above. A separate direct Seatbelt probe in the managed runner is not the cause of this pasted failure. No tests were rerun for this audit.

## Integration paths

| Expected connection | Status | Evidence |
|---|---|---|
| Existing public media API → GabbaBoy adapter → source consumer | **WIRED** | In the exact-source tree, `lf_copy_media` and `lf_import_media` dispatch to the GabbaBoy adapter in `src/synthetic.c`; the adapter checks MBC5 identity/extent and stages copied bytes. The source consumer links `libfuturo` and calls both public operations. |
| Installed relocation → downstream consumer → artifact/report validation | **WIRED** | Relocation installs then moves the package, stages the fixture/oracle and consumer, configures against the moved prefix with package registries disabled, and runs with checkout/build unavailable. The report binds installed archives, configs, license, fixture, consumer executable and test evidence. |
| Required source/installed evidence → canonical route and validator | **WIRED** | `scripts/check.sh` requires and checks MBC5 source cases, requires the installed route, binds source commit/fingerprint, then calls `ValidateRequiredResults.cmake`, which includes `ValidateGabbaBoyResults.cmake`. Negative controls reject missing, failed, skipped, duplicate and mismatched evidence. API 8 runs sequentially afterward. |
| Host save data → fresh-process restore and continued guest progress | **WIRED** | The writer captures the full 8,192-byte public media payload into the host-owned envelope. A distinct restorer validates content/profile/configuration/media identity/extent/payload before public import, imports before positive advance, checks restored progress, then reaches the next literal checkpoint. |

## End-to-end flows

Three user-data flow types passed through both source and relocated-installed consumers:

1. **Save/restart:** generated `$1B` cartridge → public media copy → host-owned record → fresh process → validate/import before advance → restored and continued checkpoints.
2. **Invalid-record refusal:** malformed, oversized, wrong-content/profile/configuration/media/extent/digest records are refused before import; prior record, acknowledgment and live guest remain usable.
3. **Failed replacement recovery:** controlled pre-rename failure preserves the prior complete record and acknowledgment; a fresh process restores it. The claim is orderly replacement recovery only.

The exact-source qualification reports `scripts/check.sh` at 64/64 CTests and 77/77 required evidence rows, including source GabbaBoy 17/17 and relocated installed GabbaBoy 16/16; the sequential Muhtari API 8 regression passed 17/17. The installed report records all five installed MBC5 cases as passed and checkout/build availability as unavailable.

## Requirements Integration Map

| Requirement | Integration path | Status | Issue |
|---|---|---|---|
| PROFILE-08 | Public profile query → MBC5 source consumer → canonical source gate | WIRED | W-01 evidence granularity |
| CONTENT-02 | Adapter topology admission → refusal-preserving source consumer → canonical source gate | WIRED | W-01 evidence granularity |
| MEDIA-03 | Public copy → caller-owned full-span media → source and installed consumers | WIRED | — |
| MEDIA-04 | Public import identity/extent/advance checks → refusal cases → source and installed consumers | WIRED | — |
| SAVE-04 | Host writer → record → fresh-process validate/import → second checkpoint | WIRED | — |
| SAVE-05 | Invalid envelope → zero imports → prior record and guest preserved | WIRED | — |
| SAVE-06 | Failed pre-rename update → prior record preserved → fresh recovery process | WIRED | — |
| CONS-04 | Source and moved installed consumers → identity-bound reports and isolation evidence | WIRED | — |
| COMPAT-04 | Canonical default-off/ROM-only/MBC1/API 7 route → sequential API 8 NTSC/PAL route | WIRED | — |
| CI-03 | Required MBC5 evidence → canonical `scripts/check.sh` validator | WIRED | — |
| DOC-04 | Fixture/provenance/license and ownership docs → docs contract and report validation | WIRED | — |

All 11 requirements belong to this single vertical Phase 04; none is mapped to a second phase in v1.3. The existing public media API from the prior implementation is consumed by this phase, and no requirement is orphaned.

## Warning

**W-01 — PROFILE-08, CONTENT-02: per-test report inventory is less granular than the canonical gate.** The source CTests for `gabbaboy_source_mbc5_profile` and `gabbaboy_source_mbc5_admission` are registered and explicitly checked by `scripts/check.sh`; their markers also appear in the canonical evidence-marker list. However, `ValidateGabbaBoyResults.cmake`'s enumerated source `test_count`/`source_test_result` inventory does not list those two tests. Their pass is therefore represented through the canonical route status rather than separate pair-validator result rows. The canonical exact-source route passed, so these requirements are WIRED; this is an evidence-traceability warning, not a broken flow.

No phase-to-phase connection is missing, no scoped public operation is orphaned, and no E2E flow is broken.

---
phase: "6"
slug: "cgb-mbc5-battery-save-and-restart"
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-15"
---

# Phase 6 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CMake + CTest, C17 consumers, shell/Python evidence validators |
| **Config file** | CMakeLists.txt, tests/installed-consumer/CMakeLists.txt |
| **Quick run command** | bash scripts/check-gabbaboy-cgb-mbc5-preflight.sh --source build/gabbaboy; then focused source CTests |
| **Full suite command** | bash scripts/check.sh |
| **Estimated runtime** | Final canonical CTest took 214 seconds; API 8 took 72 seconds. This is measured on the recorded local macOS arm64 host. |

## Sampling Rate

- **After every implementation task:** Compile the changed adapter/consumer object first, then run the narrowest relevant CTest.
- **After every plan wave:** Run all focused source CGB MBC5 media/save/refusal tests; run the relocated installed focused cases when their package/staging work is complete.
- **Before phase verification:** Run bash scripts/check.sh once against the final Phase 6 source, then the established API 8 regression sequentially.
- **Max feedback latency:** The focused source CGB suite takes under one second after the preflight build on this host; full native qualification takes several minutes.

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | Harness Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|---------------|--------|
| 06-01-01 | 06-01 | 1 | PROFILE-10, MEDIA-05, SAVE-07 | T-06-01..03 | Exact native topology and identity; independent 8 KiB oracle; fresh restore before positive advance | fixture/object/media/process preflight | bash scripts/check-gabbaboy-cgb-mbc5-preflight.sh --fixture-only && bash scripts/check-gabbaboy-cgb-mbc5-preflight.sh --journey build/gabbaboy | Yes: fixture/oracle and staged preflight added | ✅ passed |
| 06-01-02 | 06-01 | 1 | PROFILE-10, MEDIA-05, SAVE-07 | T-06-02..03 | Focused public source cases require exact markers and independent process evidence | CTest | cmake -S . -B build/gabbaboy && ctest --test-dir build/gabbaboy -R '^gabbaboy_source_cgb_mbc5_(preflight\|media\|save_restart)$' --output-on-failure --timeout 45 | Yes: three focused source CTests added | ✅ passed |
| 06-02-01 | 06-02 | 2 | CONTENT-04, MEDIA-06, SAVE-08/09 | T-06-04..06 | Rejections preserve active guest, caller outputs, full media, generation, and previous save/ack | refusal and failure injection | bash scripts/check-gabbaboy-cgb-mbc5-preflight.sh --source build/gabbaboy && build/gabbaboy/gabbaboy_source_consumer --cgb-mbc5-admission && build/gabbaboy/gabbaboy_source_consumer --cgb-mbc5-refusals | Yes: admission/media/envelope drivers and helper injections added | ✅ passed |
| 06-02-02 | 06-02 | 2 | CONTENT-04, MEDIA-06, SAVE-08/09 | T-06-05..07 | Hostile records cause zero imports; failed pre-rename replacement restores old record; oracle failures exit ordinarily | focused CTest and negative controls | ctest --test-dir build/gabbaboy -R '^gabbaboy_source_cgb_mbc5_' --output-on-failure --timeout 45 | Yes: required focused CTests and result controls | ✅ passed |
| 06-03-01 | 06-03 | 3 | CONS-06, SAVE-07/08/09 | T-06-08..09 | Installed consumer uses staged artifacts, proves checkout/build denial, and reports actual package identity | relocated installed consumer | bash tests/installed-consumer/relocate-gabbaboy.sh --preflight-cgb-mbc5 build/gabbaboy | Yes: relocated installed route | ✅ passed; Plan 06-03 evidence remains historical, and final current-source evidence is in Plan 06-04 |
| 06-03-02 | 06-03 | 3 | CONS-06, CHECK-02, SAVE-07/08/09 | T-06-09..10 | Paired evidence rejects stale, missing, substituted, skipped, or abnormal results | validator mutation controls | cmake -DPROJECT_ROOT=. -P tests/gabbaboy_result_controls.cmake | Yes: strict validator and mutation controls | ✅ passed |
| 06-04-01 | 06-04 | 4 | COMPAT-06, DOC-06 | T-06-11 | Support text and contract checks match implemented topology, ownership, restore order, and limits | contract/documentation | cmake -DPROJECT_ROOT=. -P cmake/CheckContract.cmake | Yes: existing contract harness | ✅ runtime-fingerprint check passed at 885882db; documentation-only follow-up passed at current fingerprint d97e1997 |
| 06-04-02 | 06-04 | 4 | PROFILE-10, CONTENT-04, MEDIA-05/06, SAVE-07/08/09, CONS-06, COMPAT-06, CHECK-02, DOC-06 | T-06-11..13 | Current source/installed identities, normal child exits, full-span checkpoints, recovery, and actual isolation support only the bounded local claim | final canonical qualification | bash scripts/check-gabbaboy-cgb-mbc5-preflight.sh --source build/gabbaboy && ctest --test-dir build/gabbaboy -R '^gabbaboy_source_cgb_mbc5_' --output-on-failure --timeout 45 && bash scripts/check.sh && bash scripts/check-muhtari-api8.sh | Yes: canonical scripts and evidence validators | ✅ historical runtime qualification passed at 885882db (CTest 75/75, required 88/88, API 8 17/17); current-source acceptance is refreshed by Plan 06-06 at 25793e06 (canonical 82/82, required 95/95; API 8 17/17, required 2/2) |
| 06-06-01 | 06-06 | 5 | CHECK-02 | T-06-18, T-06-20 | Refusal metadata serialization matches the unchanged child marker and strict validator | static serialization contract | `bash -n tests/installed-consumer/relocate-consumer.sh` plus the recorded Python child/report/validator assertion | Yes: existing serializer, child marker and validator; no new test harness | ✅ passed before native routes |
| 06-06-02 | 06-06 | 5 | CONS-06, COMPAT-06 | T-06-19 | Approval binds one canonical and one conditional API 8 attempt to the exact source, target, pins, capture context, limits and no-retry terms | source-bound maintainer authorization | Recorded response in `06-06-QUALIFICATION.md` | Yes: blocking decision record | ✅ both routes explicitly authorized; API 8 conditional on canonical success |
| 06-06-03 | 06-06 | 5 | CONS-06, COMPAT-06, CHECK-02 | T-06-18..23 | Corrected source passes the canonical CGB source/relocated-installed gate, then API 8 source/installed compatibility gate on the same identity | exact-source native qualification | `bash scripts/check.sh` once, then `bash scripts/check-muhtari-api8.sh` once; captured CTest and required-results reports | Yes: existing canonical and API 8 routes and strict validators | ✅ canonical 82/82 + 95/95; API 8 17/17 + 2/2; matching before/after fingerprint |

## Post-Qualification Documentation-Contract Refresh

The Phase 6 verifier records 16/16 plan must-haves, 5/5 roadmap truths, and
11/11 requirements, with zero behavior-dependent truths untested. The archive
path repair changes the support-record links and their contract assertion; it
does not change the adapter, core, consumer, fixture, or runtime checks. No new
behavioral coverage gap was found.

| Check | Command | Observed result |
|---|---|---|
| Archived qualification link and support-contract obligations | `cmake -DPROJECT_ROOT=. -P cmake/CheckContract.cmake` | Passed on the current documentation-contract tree. |
| Paired GabbaBoy evidence acceptance and mutation controls | `cmake -DPROJECT_ROOT=. -P tests/gabbaboy_result_controls.cmake` | Passed; valid/reindexed pairs were accepted and malformed, missing, failed, stale, skipped, or substituted evidence was rejected. |

The documentation-only follow-up is recorded at current build-input fingerprint
`sha256:d97e19974836a38b84b5110a8554eac25aa54e43c95d1f98891ff2e17a5096c1` in
`06-QUALIFICATION.md`. The source/installed gameplay and canonical runtime
qualification remains bound to its original tested fingerprint
`sha256:885882db8abad9a8af0deaff50cd29e7217a3a7351b180572b5d8fcd30059932`;
the focused follow-up checks do not renew or replace that qualification.

## Wave 0 Requirements

Existing CMake/CTest, source consumer, relocated consumer, and canonical evidence infrastructure cover the phase. The CGB MBC5 fixture/oracle preflight, focused source tests, refusal controls, and installed evidence were added without a new test framework.

## Manual-Only Verifications

All phase behaviors are intended to have automated verification. No user-run test or hardware check is required.

## Validation Sign-Off

- [x] Every plan task has an automated verify command or documented Wave 0 dependency.
- [x] Sampling continuity: no three consecutive implementation tasks lack focused automated checks.
- [x] Exact fixture/header preflight and changed-object compile ran before the long native route.
- [x] Final canonical and API 8 runtime reports share the original qualified source fingerprint.
- [x] Documentation-contract path and evidence-mutation controls reran after the archive-path repair.
- [x] No watch-mode flags.
- [x] nyquist_compliant: true set after the planned validation map is complete.

**Approval:** Source and relocated-installed CGB MBC5 evidence passed on local macOS arm64 with actual per-process checkout/build denial at the original runtime fingerprint. The documentation-only follow-up controls pass on the current tree; the hosted-current-profile check remains explicitly unsupported and does not weaken the local qualification claim.

## Validation Audit 2026-11-16

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |

## Current-source Refresh Audit 2026-11-17

### Task 06-06 current-source correction (2026-11-17)

The 79/82 CTest result listed below is an earlier historical canonical
attempt. It reported 95 required rows and 15 failures after the child sandbox
could not be applied. The later spent 06-05 attempt is the latest result:
CTest passed 82/82, the source CGB result passed, relocated GabbaBoy passed
27/27, and the aggregate failed 94/95 required rows on
installed_muhtari_session because the refusal report used a colon where the
child and strict validator use an equals sign. This latest failure was not a
sandbox-application failure. Its zsh wrapper then failed on the read-only
status special variable, leaving canonical.exit and the post-run source
fingerprint empty; those captures remain empty and unreconstructed. API 8 is
UNRUN. The unchanged [06-05 attempt record](06-05-QUALIFICATION.md) and its
retained artifact manifest remain the source of those historical details.

Plan 06-06 changed only the report delimiter to match the existing contract.
The shell syntax and static child/report/validator equality checks passed. The
corrected build-input fingerprint is
sha256:25793e06f72350401d75bf0629ca7b4d2f2873be02f32f61479b746b2f25254d
at checkout 1b897a85b9b31f51a3631fd914f1204c5dd7a324, Darwin/arm64. This is
static evidence only; it does not qualify the corrected source. Canonical and
API 8 remain UNRUN under 06-06 pending fresh exact-source authorization. See
[06-06-QUALIFICATION.md](06-06-QUALIFICATION.md). Preserve the historical
885882db qualification and every 06-05 capture unchanged.

**Coverage verdict:** No new behavioral coverage gap was found. Existing source,
relocated-installed, evidence-control, compatibility, and contract checks map
the 11 v1.5 requirements; no redundant test was added. **Execution verdict:**
the source preflight, eight focused source cases, and standalone installed
consumer passed on `a63a932a…b7461884`, but the canonical route failed and API 8
was not run. Current-source validation therefore remains incomplete. The prior
qualification at `885882db…59932` remains historical evidence for that exact
fingerprint.

| Check | Command | Observed result |
|---|---|---|
| Final CGB preflight | `bash scripts/check-gabbaboy-cgb-mbc5-preflight.sh --source build/gabbaboy` | Passed on source snapshot `a63a932a…b7461884`. |
| Focused CGB source cases | `ctest --test-dir build/gabbaboy -R '^gabbaboy_source_cgb_mbc5_' --output-on-failure --timeout 45` | Passed 8/8 on the final source snapshot. |
| Installed CGB consumer | `ctest --test-dir build/check -R '^gabbaboy_installed_consumer$' --output-on-failure --verbose` | Passed 1/1; its report records 27/27 installed cases, matching fingerprint `a63a932a…b7461884`, and checkout/build denial. |
| Earlier canonical route | `bash scripts/check.sh` | Failed at fingerprint `9ab21d21…37da5016`: CTest 82 tests, with `gabbaboy_result_controls` exceeding its 30-second timeout (571.73 seconds elapsed) and `installed_macos_host` missing a staged fixture header. The header staging was repaired and its isolated host test passed. |
| Earlier sandbox-application attempt (79/82; historical) | `bash scripts/check.sh` | Failed at current source fingerprint `a63a932a…b7461884`: CTest 79/82 passed; `gabbaboy_installed_consumer`, `installed_macos_host`, and `process_tree_cleanup` failed because nested `sandbox-exec` returned `sandbox_apply: Operation not permitted`. Required-results validation reported 95 required rows and 15 failures. Log: `build/gabbaboy/phase06-authorized-final/canonical.log`; CTest output: `build/check/ctest-output.log`. |
| API 8 | `bash scripts/check-muhtari-api8.sh` | Not run on the final source snapshot because the authorized canonical route did not pass. |

The Phase 06 verification report has been refreshed against the current source
and now reports `gaps_found`; the current-source refresh remains incomplete.
The one additional canonical attempt authorized on 2026-11-17 has been used
and failed; API 8 remains unrun. Do not retry either route under that
authorization. See `06-QUALIFICATION.md` and `STATE.md`.

### Final current-source qualification outcome (2026-11-17)

This update supersedes the preceding current-source execution summary for the
corrected fingerprint only. The earlier 79/82 sandbox-application failure and
the later spent 06-05 82/82, 94/95 marker-mismatch failure remain historical
and unchanged; the original 885882db qualification remains bound to its own
source identity.

The maintainer authorized one canonical route and one sequential API 8 route
for `sha256:25793e06f72350401d75bf0629ca7b4d2f2873be02f32f61479b746b2f25254d`,
checkout `1b897a85b9b31f51a3631fd914f1204c5dd7a324`, Darwin/arm64,
GabbaBoy `a3f3390451f9a893aa47475f15a722ada86daaa6`, and Muhtari API 8
`363b2e338f69ad7a71c4c7df93f76eea6e6fed0a`. Both routes completed once and
their before/after fingerprints match the approved identity.

| Check | Command | Observed result |
|---|---|---|
| Corrected refusal report field | `bash -n tests/installed-consumer/relocate-consumer.sh` plus the plan's static child/report/validator assertion | Passed; emitted `default-reset=pass` matches the unchanged child marker and validator. |
| Canonical qualification | `bash scripts/check.sh` | Exit 0; CTest 82/82; required-results 95/95. Source report `build/check/source-route.report` SHA-256 `ef138716348aab0fac79a43ed2644656a55dc19527e97c40facb24c41c95e413`; relocated-installed report `build/check/relocation-reports/libfuturo-gabbaboy-relocate.Uv33K3CA/installed-route.report` SHA-256 `b81d35f3334e1193c8cd7f10438483f635df423997362de1ae43f1dde1e6fcce`; installed consumer 27/27 with checkout/build unavailable in the child. |
| API 8 compatibility | `bash scripts/check-muhtari-api8.sh` | Exit 0 after canonical pass; CTest 17/17 in 151.08 seconds; required-results 2/2. Source report SHA-256 `e4477837e91048b7954e0fb7bf82816b6cc4a6934534e6997c9b20c69f8fb063`; installed report SHA-256 `f96a9f4549dfe97aa477571c4d60233532f6bb2332e378930f63036a52598021`; installed report records checkout/build unavailable during downstream configure, build and CTest. |
| Preserved API 8 artifacts | `build/gabbaboy/phase06-06-qualification-20261117T180131Z-0l1ndmx1/api8-attempt-20261117T182127Z-26caef1d/api8-attempt-artifacts-manifest.tsv` | 78 copied route and shared-result files verified byte-for-byte; manifest SHA-256 `8e2b880682b9c7d132be43675a663333597fda14238572d0a565524b36e3c1d4`. |

The phase's current-source qualification evidence passes CONS-06 and
COMPAT-06. The supported verifier refreshed `06-VERIFICATION.md` and passed
all 5 roadmap truths and 11 requirements. UAT recorded 19 automated passes
with no issues. No route was rerun during verification or UAT; both
one-attempt approvals remain consumed.

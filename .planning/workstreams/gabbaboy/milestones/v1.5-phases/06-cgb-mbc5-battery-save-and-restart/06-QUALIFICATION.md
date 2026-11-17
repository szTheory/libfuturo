---
phase: 06-cgb-mbc5-battery-save-and-restart
plan: "04"
status: qualified
qualification: qualified
current_source_refresh_status: qualification_and_verification_passed
current_source_refresh_fingerprint: sha256:25793e06f72350401d75bf0629ca7b4d2f2873be02f32f61479b746b2f25254d
canonical_source_commit: 74afa7daa9b46fd1b8b9729b0925c0e1f30f00e5
canonical_source_fingerprint: sha256:885882db8abad9a8af0deaff50cd29e7217a3a7351b180572b5d8fcd30059932
target: Darwin/arm64
core_revision: a3f3390451f9a893aa47475f15a722ada86daaa6
fixture_sha256: 0ae72990f785d63a4f7723edcf6c7c3833c7ffb2c4d1cf72a60c75a393537808
---

# Phase 6 CGB MBC5 battery qualification

## Outcome

Phase 6 qualifies the selected native CGB MBC5 battery-save behavior for the
local macOS arm64 source and relocated-installed consumer routes. The final
source and installed reports bind to commit
74afa7daa9b46fd1b8b9729b0925c0e1f30f00e5 and worktree fingerprint
sha256:885882db8abad9a8af0deaff50cd29e7217a3a7351b180572b5d8fcd30059932.

The support boundary is one native CGB cartridge with $143=$80, $147=$1B,
$148=$00, and $149=$02: a 32 KiB ROM and 8 KiB battery-backed RAM. The
generated fixture digest is
sha256:0ae72990f785d63a4f7723edcf6c7c3833c7ffb2c4d1cf72a60c75a393537808.
The tested core is pinned GabbaBoy 0.3.0 at
a3f3390451f9a893aa47475f15a722ada86daaa6.

## Final evidence

| Gate | Result and evidence |
|---|---|
| Source route | Passed 28 source CTests. All eight CGB MBC5 source cases passed. build/check/source-route.report, SHA-256 8878c619a659cc7d1ef343bc004f6d04953b86f161789616a0bf4a061e6e6ba5; matching source fingerprint. |
| Relocated installed route | Passed 27 installed CTests. All eight CGB MBC5 installed cases passed with the required checkout/build denial. build/check/relocation-reports/libfuturo-gabbaboy-relocate.BafUKIPD/installed-route.report, SHA-256 a22f65adcacf21a12fe717d644a9a583ec0be0be4fc3c5cc4d4ebae63508bc3f; matching source fingerprint and installed package identity. |
| Canonical suite | bash scripts/check.sh completed with CTest 75/75 and required-results validation required=88 passed=88. The hosted-current-profile row remains explicitly unsupported for this local target. build/check/ctest-output.log SHA-256 0ea3394e396c57ea3e14e4930117036d4027f1644a459822b79668151c3e12f5; JUnit 9905f86cfe6cf36c2cb12283bfeffcf09df7e64a8dbb0dedcf4c3a5221688f20; inventory 8ee28f363e8f50ce8a393d2236f3082f354516d3406275fc76d8861427642a5c; process facts 68242e9d330d81c2fc163d493526c6e907cfa2748d74be66229df8b206769a65; required-results 30edc89a6c490348b94f06affcd2bf814151577900ee6643345189823b4ad65e. |
| Isolation controls | build/check/verification-identity.txt records macos-per-process-read-write-deny, the child denial control, preserved host access, and passing configure/build/run stages. SHA-256 a04e55cefb4f13c0a55a46d1cc94a6b718f269915afe88106d70b0cb08cf2064. |
| API 8 compatibility | Sequential bash scripts/check-muhtari-api8.sh passed 17/17 on the same fingerprint; source and installed result reports were independently verified. Run api8-20261116T005540Z-6713: source report SHA-256 01df4616734a388c700c35eb88380dc03c4b663f5d528c991e5dcb88a6140fa7; installed report fda13730aa9e9e6c18fda761af2a241e934c79d07a37407876cf0c6216717cee; required-results 370463aac8c640e03505f25f1daebebde0b0a05378c26fdf0ab0b493bb2874f3; source process facts 81ca8d30f73773c91a85b3f17c87531577fc8d6d7943e5becbb1b6266a553139; installed process facts a58908249b0a271b3c1638385262f4689f7809f59bceaf13440b12781e15c1fa. |
| Cheap final gates | The fixture/header and source consumer preflight passed; the focused source CGB MBC5 suite passed 8/8; support contract, evidence mutation controls, and shell syntax checks passed at the final fingerprint. |

The final host-shell route ran outside the restricted Codex process context. A
disposable scratch control showed the per-process deny profile could block child
access while preserving parent access. The final installed consumer and canonical
suite then passed those same controls. This establishes the working route; it
does not establish the precise operating-system cause of the earlier EPERM.

## Post-qualification documentation-contract repair

During the 2026-11-16 verifier refresh, review found that archiving Phase 6 had
left its qualification links and required-file assertion at the pre-archive
path. The CMake contract and support links now target the existing v1.5 archive;
the duplicated generation sentence was also removed. The focused contract and
evidence-mutation checks pass on the current source. The current build-input
fingerprint is
`sha256:d97e19974836a38b84b5110a8554eac25aa54e43c95d1f98891ff2e17a5096c1`.

The source/installed gameplay evidence and 75-test canonical result remain
bound to the exact tested fingerprint above, `sha256:885882db8abad9a8af0deaff50cd29e7217a3a7351b180572b5d8fcd30059932`.
The follow-up changed only the documentation-link contract and support wording;
it did not change the adapter, core, installed consumer, fixture, or runtime
checks. The focused contract and evidence-mutation checks establish the repaired
documentation gate, but they do not claim a new full-suite fingerprint.

Docker Desktop was not used: its macOS containers run in a Linux VM and cannot
provide this Darwin/AppKit or macOS per-process isolation evidence. Its daemon
already had 25 unrelated running containers. No VM was installed or provisioned;
a VM was unnecessary after the native host route passed. The environment
comparison, tradeoffs, footguns, and future container guidance are in
[Phase 6 environment research](../../research/phase6-test-environment-options.md).

## Superseded attempts

Earlier evidence remains historical and does not replace the final fingerprint:

- At fingerprint 80e2df7e, source cases passed but the canonical suite stopped at
  70/75 after sandbox denial and incomplete staged CGB headers; API 8 stopped at
  16/17 on the same sandbox denial. The original logs remain in
  build/gabbaboy/phase06-04-final-route/check-resume.log and
  build/gabbaboy/phase06-04-final-route/api8.log.
- At fingerprint fa9adf58, the two package-mode checks passed after adding the
  fixture and oracle headers. The first native-host canonical attempt then found
  those headers were still missing from the staged macOS host consumer. The
  staging list and its contract assertion were corrected.
- At fingerprint 0cb8d827, the corrected route passed. Updating the support
  contract from pending to the now-qualified local scope changed the source
  fingerprint once more, so the final canonical and API 8 routes above were run
  again at 885882db.

At fingerprint `885882db…59932`, there were no failed or missing required
checks. The later current-source refresh below is incomplete and does not
replace that historical qualification.

## Current-source verification refresh (2026-11-17)

The completed qualification above remains valid for its exact tested source
fingerprint, `sha256:885882db8abad9a8af0deaff50cd29e7217a3a7351b180572b5d8fcd30059932`.
Later package-validation and consumer-staging changes made that verifier stale.
The final source snapshot inspected here is `sha256:a63a932a0e66a5a788ee7170ae876eeb4a5242eafeab671b813bd112b7461884`.

| Check | Outcome | Evidence |
|---|---|---|
| CGB source preflight | Passed: fixture header/checksum, adapter object, consumer object, and source media contract. | `build/gabbaboy/phase06-current-qualification/final-preflight.log` |
| Focused source cases | 8/8 passed. | `build/gabbaboy/phase06-current-qualification/final-source-focused.log` |
| Relocated installed consumer | 27/27 passed with the current source fingerprint and checkout/build denial. Report SHA-256 `ce7c237cf0e812987e9ee27727353e80d0a54e25df2493592fffbdce2a841f7b`. | `build/check/relocation-reports/libfuturo-gabbaboy-relocate.ia0ZZKuj/installed-route.report` |
| Earlier canonical route | Failed on the preceding repaired snapshot `sha256:9ab21d212e84d0426b4871c14930bd8250becb5f522e70c441ae9bdc37da5016`: CTest ran 82 tests and failed `gabbaboy_result_controls` and `installed_macos_host`; required-results validation exited 8. | `build/gabbaboy/phase06-current-qualification/canonical-host.log` |
| Evidence controls, isolated | Passed 1/1 in 9.33 seconds after the full-suite timeout. | CTest output retained under `build/check/Testing/Temporary/LastTest.log` |
| Installed macOS host, isolated | The full route exposed a missing staged `muhtari_two_button_fixture.h`. Staging is repaired; the isolated test passed 1/1 in 67.31 seconds. | `build/check/relocation-reports/relocate-libfuturo-relocate.5NlQUB.txt` |
| Earlier authorized canonical route (79/82; historical) | Failed on source fingerprint `sha256:a63a932a0e66a5a788ee7170ae876eeb4a5242eafeab671b813bd112b7461884`: 79/82 CTests passed; `gabbaboy_installed_consumer`, `installed_macos_host`, and `process_tree_cleanup` failed after `sandbox-exec` reported `sandbox_apply: Operation not permitted`. Required-results validation reported 95 required rows and 15 failures, including missing installed reports. The CGB source route passed; installed isolation evidence did not qualify. | `build/gabbaboy/phase06-authorized-final/canonical.log` (SHA-256 `7217d4d5ea08de8bca4c03c47b29c5d06a3626743e06024d37e4c3e3f0791f90`); CTest output `build/check/ctest-output.log` (SHA-256 `ea4a1e1e0537a8b4a86eae3566a476142a6ef2ee564e1a337ed93d7ef4186519`); required-results `build/check/required-results.tsv` (SHA-256 `b96e44235f12614b4b2c35e6c05514547bf2f4ae03a74d7dab93cb93395dcaa1`). |
| API 8 compatibility | Not run on the final `a63a…` source snapshot because the authorized canonical route failed. | No API 8 report exists for this refresh. |

The evidence-control case on the earlier snapshot exceeded its configured
30-second CTest limit; the CTest log reports 571.73 seconds elapsed before
termination. Its isolated rerun passed, and the repaired host staging check
passed independently. The final authorized canonical run then failed because
its child sandbox could not be applied in this execution context
(`sandbox_apply: Operation not permitted`). The exact operating-system cause is
not established. The additional canonical attempt authorized on 2026-11-17 has
now been used; do not retry the canonical route or run API 8 under that
authorization. The previous qualification and isolated checks do not replace
the failed current-source canonical gate.

The current-source verifier now records `gaps_found` (3/5 roadmap truths and
14/16 plan must-haves) with a valid GSD fingerprint. The unresolved truths are
the failed canonical route and current-source API 8, which was not run. GSD's
next route is `$gsd-plan-phase 06 --gaps`; it does not renew the spent test
authorization.

## Limits

This qualifies only generated software fixtures through public source and
relocated-installed consumers on local macOS arm64 with the pinned core. It does
not qualify other CGB topologies, compatibility-mode battery, RTC, rumble,
snapshots, cross-process locking, power-loss or crash durability, hardware,
browser or other platforms, hosted CI, game-level compatibility, or release
publication.

## Task 06-06 current-source reconciliation (2026-11-17)

The latest spent canonical attempt is the 06-05 attempt recorded in
[06-05-QUALIFICATION.md](06-05-QUALIFICATION.md). It was bound to source
fingerprint
sha256:a63a932a0e66a5a788ee7170ae876eeb4a5242eafeab671b813bd112b7461884,
checkout 1b897a85b9b31f51a3631fd914f1204c5dd7a324, GabbaBoy
a3f3390451f9a893aa47475f15a722ada86daaa6, and Darwin/arm64. CTest passed
82/82, the source CGB result passed, and relocated GabbaBoy passed 27/27
(libfuturo-gabbaboy-relocate.b9g3TFZM, report SHA-256
12ea4324a9348a0b4bba5e366a6d87df1c6cb88030bf1fec21c2653700195ae7).
The canonical aggregate failed: 94/95 required rows passed; the sole failure
was installed_muhtari_session, detail
muhtari-normal-link-or-marker-incomplete, because the report serialized the
child's default-reset=pass marker with a colon. The zsh wrapper then failed
on its read-only status special variable, leaving canonical.exit and
source-fingerprint.after empty. Those captures remain empty and have not
been reconstructed or modified. API 8 was not run.

The retained attempt manifest is
[build/gabbaboy/phase06-05-qualification/canonical-attempt-artifacts/manifest.tsv](../../../../../../build/gabbaboy/phase06-05-qualification/canonical-attempt-artifacts/manifest.tsv),
SHA-256 4b5a6001a955e41ff28ee07abf29088fd1332b5026bb3d03c139600a629436b7.
The preceding failure copy remains separately bound by manifest SHA-256
7b7462529cd1a5e15babc76f969676cf2ef647ebdca75585dd7d401ad6beb1fb.
The earlier 79/82 canonical result with 95 required rows and 15 failures
followed sandbox_apply: Operation not permitted; it is historical and is
not the cause of the later 82/82, 94/95 failure.

Plan 06-06 corrected only the refusal-report delimiter from default-reset:pass
to default-reset=pass. Its focused static checks passed:
bash -n tests/installed-consumer/relocate-consumer.sh and the plan's Python
child/report/validator equality assertion. The corrected source inputs now
fingerprint as
sha256:25793e06f72350401d75bf0629ca7b4d2f2873be02f32f61479b746b2f25254d
at checkout 1b897a85b9b31f51a3631fd914f1204c5dd7a324 with a dirty worktree.
Target is Darwin/arm64; Apple clang is 21.0.0 and the macOS SDK is 26.5.
GabbaBoy remains pinned to a3f3390451f9a893aa47475f15a722ada86daaa6.
The API 8 route uses Muhtari 0.12.0 at
363b2e338f69ad7a71c4c7df93f76eea6e6fed0a.
The corrected source is not natively qualified.

This was the state before the new exact-source authorization and route
execution recorded below.

## Final current-source qualification (2026-11-17)

Plan 06-06 corrected only the refusal report delimiter from
`default-reset:pass` to `default-reset=pass`. The corrected source fingerprint
is `sha256:25793e06f72350401d75bf0629ca7b4d2f2873be02f32f61479b746b2f25254d`
at checkout `1b897a85b9b31f51a3631fd914f1204c5dd7a324`, target Darwin/arm64,
GabbaBoy `a3f3390451f9a893aa47475f15a722ada86daaa6`, and API 8 Muhtari
`363b2e338f69ad7a71c4c7df93f76eea6e6fed0a`. The maintainer explicitly
authorized both bounded routes for this identity at 2026-11-17T17:56:55Z.

The canonical `bash scripts/check.sh` route passed once: CTest 82/82 and
required-results 95/95. Its before/after fingerprints match the authorized
identity. The source CGB report SHA-256 is
`ef138716348aab0fac79a43ed2644656a55dc19527e97c40facb24c41c95e413`; the
relocated-installed CGB report SHA-256 is
`b81d35f3334e1193c8cd7f10438483f635df423997362de1ae43f1dde1e6fcce`. The
installed consumer passed 27/27, and the child reported checkout/build
unavailable.

The sequential `bash scripts/check-muhtari-api8.sh` route passed once after
canonical success on the same fingerprint: CTest 17/17, required-results 2/2,
source and installed reports both `result=pass`. Run ID
`api8-20261117T182249Z-43572`; source report SHA-256
`e4477837e91048b7954e0fb7bf82816b6cc4a6934534e6997c9b20c69f8fb063`,
installed report SHA-256
`f96a9f4549dfe97aa477571c4d60233532f6bb2332e378930f63036a52598021`. The
installed API 8 report records checkout/build unavailable during downstream
configure, build and CTest. Its route artifact manifest is preserved at
`build/gabbaboy/phase06-06-qualification-20261117T180131Z-0l1ndmx1/api8-attempt-20261117T182127Z-26caef1d/api8-attempt-artifacts-manifest.tsv`,
SHA-256 `8e2b880682b9c7d132be43675a663333597fda14238572d0a565524b36e3c1d4`.

Both current-source qualification routes passed. This supersedes the earlier
current-source incomplete status above; the historical 885882db qualification
and failed 06-05 attempt remain intact. The supported verifier refreshed
`06-VERIFICATION.md` and verified all five roadmap truths and eleven
requirements. Automated UAT recorded 19 passes and zero issues. Both
one-attempt route authorizations are consumed; no further native route is
authorized.

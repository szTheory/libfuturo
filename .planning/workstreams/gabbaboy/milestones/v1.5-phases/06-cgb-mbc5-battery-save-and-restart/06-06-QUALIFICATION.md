---
phase: 06-cgb-mbc5-battery-save-and-restart
plan: "06"
status: qualification, verification and automated UAT passed
authorization_status: authorized
authorization_response: "Authorize both"
authorization_received_at: "2026-11-17T17:56:55Z"
canonical_authorized: TRUE
api8_authorized: TRUE
canonical_started: TRUE
canonical_started_at: "2026-11-17T18:06:56Z"
api8_started: TRUE
api8_started_at: "2026-11-17T18:22:49Z"
canonical_outcome: PASSED
api8_outcome: PASSED
stop_reason: ""
next_actor: maintainer, if continuing the broader workstream
source_fingerprint: sha256:25793e06f72350401d75bf0629ca7b4d2f2873be02f32f61479b746b2f25254d
source_commit: 1b897a85b9b31f51a3631fd914f1204c5dd7a324
source_worktree: dirty
target: Darwin/arm64
gabbaboy_revision: a3f3390451f9a893aa47475f15a722ada86daaa6
muhtari_api8_revision: 363b2e338f69ad7a71c4c7df93f76eea6e6fed0a
---

# Phase 06-06 Current-Source Qualification

## Status

The serializer correction and local static checks are complete. The approved
canonical route and separately authorized sequential API 8 route both passed
on the exact post-fix fingerprint. Current-source qualification evidence is
complete for CONS-06 and COMPAT-06. The supported verifier passed all five
roadmap truths and eleven requirements; UAT records 19 automated passes with
no user-operated checks.

## Corrected source identity

The corrected source now has passing current-source evidence for CONS-06 and
COMPAT-06; see the canonical and API 8 outcomes below.

| Field | Observed value |
|---|---|
| Repository | $HOME/projects/libfuturo |
| Build-input fingerprint | sha256:25793e06f72350401d75bf0629ca7b4d2f2873be02f32f61479b746b2f25254d |
| Checkout commit | 1b897a85b9b31f51a3631fd914f1204c5dd7a324 |
| Worktree | Dirty; the fingerprint includes the current CMake, source, header, script, and test inputs |
| Target | Darwin / arm64 |
| Compiler | Apple clang 21.0.0 (clang-2100.1.1.101) |
| macOS SDK | 26.5 |
| GabbaBoy | a3f3390451f9a893aa47475f15a722ada86daaa6 |
| API 8 Muhtari | 0.12.0, 363b2e338f69ad7a71c4c7df93f76eea6e6fed0a |
| Corrected serializer file SHA-256 | b1bd2d4d19738a552ad91628f0cef9db6ad2b7a4f94cf81899b51529a455556c |
| Corrected refusal-marker line SHA-256 | 074d889dd0f6b438af9ca6a12aa854de11f791d50810466743ab4b95347498eb |

The only change made in this plan's implementation scope is the refusal report
delimiter in tests/installed-consumer/relocate-consumer.sh: the final field
now emits default-reset=pass, matching the unchanged child marker and strict
validator. Other existing edits in the shared working tree were preserved.

## Local checks

| Check | Result |
|---|---|
| bash -n tests/installed-consumer/relocate-consumer.sh | Passed |
| Plan's Python static serialization assertion | Passed: one refusal serializer; emitted value matches the validator; child marker is unchanged |
| Canonical route | Passed: CTest 82/82 and required-results 95/95 |
| Sequential API 8 route | Passed: CTest 17/17 and required-results 2/2 |
| Route authorization | Explicitly authorized for this exact fingerprint; both attempts consumed |

The local checks establish shell syntax and report-field agreement. The native
and installed behavior is established separately by the retained canonical
and API 8 evidence below.

## Previous spent attempt

The preceding attempt is recorded unchanged in
[06-05-QUALIFICATION.md](06-05-QUALIFICATION.md), bound to
sha256:a63a932a0e66a5a788ee7170ae876eeb4a5242eafeab671b813bd112b7461884,
checkout 1b897a85b9b31f51a3631fd914f1204c5dd7a324, GabbaBoy
a3f3390451f9a893aa47475f15a722ada86daaa6, Darwin/arm64. CTest passed 82/82,
the source CGB route passed, and relocated GabbaBoy passed 27/27 with run ID
libfuturo-gabbaboy-relocate.b9g3TFZM and report SHA-256
12ea4324a9348a0b4bba5e366a6d87df1c6cb88030bf1fec21c2653700195ae7. The
aggregate failed 94/95 required results at installed_muhtari_session
(muhtari-normal-link-or-marker-incomplete).

The outer capture wrapper then failed on zsh's read-only status variable.
canonical.exit and source-fingerprint.after remain empty. They have not
been reconstructed or altered. API 8 was not run. The canonical-attempt
manifest is
[build/gabbaboy/phase06-05-qualification/canonical-attempt-artifacts/manifest.tsv](../../../../../../build/gabbaboy/phase06-05-qualification/canonical-attempt-artifacts/manifest.tsv),
SHA-256 4b5a6001a955e41ff28ee07abf29088fd1332b5026bb3d03c139600a629436b7.
The separately retained earlier failure manifest has SHA-256
7b7462529cd1a5e15babc76f969676cf2ef647ebdca75585dd7d401ad6beb1fb.

The older 79/82 CTest result with 95 required rows and 15 failures was the
earlier sandbox-application failure. It does not describe the latest 82/82,
94/95 marker-mismatch attempt.

## Route authorization terms

The old approval was exhausted by the 06-05 attempt. The maintainer explicitly
authorized the exact corrected fingerprint above and checkout, target, and
route context. The binding terms were:

- At most one bash scripts/check.sh canonical attempt.
- Separately approve at most one bash scripts/check-muhtari-api8.sh attempt,
  and only after complete canonical success on the unchanged fingerprint.
- Invoke from the checkout root using /bin/bash, login=false,
  sandbox_permissions=require_escalated, tty=false, and
  yield_time_ms=1000 in a background session. The outer evidence wrapper and
  the route scripts run in Bash; record the actual exit in route_exit_code.
- Preserve the canonical route's existing 300-second configure/fetch limit,
  180-second build limit, 300-second limits for each of its three relocated
  routes, existing per-test CTest limits, and supervised process cleanup. API
  8 keeps its declared per-test limits and has no added aggregate timeout.
- Before canonical execution, preserve the prior failed outputs with hashes,
  reserve a unique non-symlink evidence directory and four exclusive captures
  per route (log, exit, fingerprint.before, fingerprint.after). Do not reuse,
  truncate, reconstruct, or overwrite captures.
- Keep checkout/build denial and parent-access controls. On any failure,
  timeout, cancellation, source change, incomplete capture, unavailable or
  rejected context, or sandbox failure, stop with no retry, repair-and-resume,
  probe, focused/substitute route, context fallback, permission mutation, or
  sandbox bypass.

## Maintainer authorization

The maintainer responded “Authorize both” at 2026-11-17T17:56:55Z to the
displayed source/context/route decision. This authorizes at most one
bash scripts/check.sh canonical attempt and separately authorizes at most
one bash scripts/check-muhtari-api8.sh attempt, conditional on full canonical
success on the unchanged source. The decision is bound to the exact
post-fix fingerprint and commit recorded above, GabbaBoy revision
a3f3390451f9a893aa47475f15a722ada86daaa6, Muhtari API 8 revision
363b2e338f69ad7a71c4c7df93f76eea6e6fed0a, Darwin/arm64, the Bash outer
capture context, existing limits, evidence reservation procedure, and
no-retry terms in the preceding section.

Immediately before recording this approval, the source fingerprint helper
again returned
sha256:25793e06f72350401d75bf0629ca7b4d2f2873be02f32f61479b746b2f25254d;
the commit, target, and both core pins also matched. At the start of evidence
setup, neither route had started.

## Prior evidence preservation

Before any canonical invocation, the latest spent attempt's preserved files
were revalidated against the unchanged 06-05 manifest, then copied byte for
byte into a new unique directory:

- Evidence directory: build/gabbaboy/phase06-06-qualification-20261117T180131Z-0l1ndmx1
- Preservation manifest: build/gabbaboy/phase06-06-qualification-20261117T180131Z-0l1ndmx1/prior-current-canonical-failure-manifest.tsv
- Preservation manifest SHA-256: b68aacf17a3329b3e59b0037acd5781035640bade1a4d38dcba3769121ac3b8a
- Preserved files: 30; every copied byte count and SHA-256 matched its source and the prior manifest.
- Copied canonical log SHA-256: 23a6515cfdd4c23a247658cb9234ceb3fc40507504fa52a98056eebd5614a61f
- Copied canonical.exit: 0 bytes; copied source-fingerprint.after: 0 bytes; both original empty captures remain unchanged. The copied before capture contains the original raw a63a932a...b7461884 value.

The source manifest still hashes to
4b5a6001a955e41ff28ee07abf29088fd1332b5026bb3d03c139600a629436b7. The
four canonical captures were then exclusively reserved inside the evidence
directory above.

## Canonical route start

Started at 2026-11-17T18:06:56Z UTC after exclusive capture reservation and a matching source/core/target recheck. Command: bash scripts/check.sh.

- Log: $HOME/projects/libfuturo/build/gabbaboy/phase06-06-qualification-20261117T180131Z-0l1ndmx1/canonical.log
- Exit: $HOME/projects/libfuturo/build/gabbaboy/phase06-06-qualification-20261117T180131Z-0l1ndmx1/canonical.exit
- Source fingerprint before: $HOME/projects/libfuturo/build/gabbaboy/phase06-06-qualification-20261117T180131Z-0l1ndmx1/source-fingerprint.before
- Source fingerprint after: $HOME/projects/libfuturo/build/gabbaboy/phase06-06-qualification-20261117T180131Z-0l1ndmx1/source-fingerprint.after

## Canonical route outcome

The canonical command exited 0 at 2026-11-17T18:12:51Z UTC. Its retained
before and after fingerprints both equal the approved
sha256:25793e06f72350401d75bf0629ca7b4d2f2873be02f32f61479b746b2f25254d.
CTest passed 82/82, and the required-results validator passed all 95/95 rows.
The installed Muhtari refusal boundary now passed with detail
muhtari-normal-refusal-boundary-control-identities-complete. The source CGB
route report and relocated-installed CGB route report match the approved
commit, source fingerprint, GabbaBoy pin and Darwin/arm64 target. The installed
consumer passed 27/27; its child had checkout/build access denied, and the
outer process recorded the matching after fingerprint.

| Evidence | Path | SHA-256 / result |
|---|---|---|
| Canonical log | build/gabbaboy/phase06-06-qualification-20261117T180131Z-0l1ndmx1/canonical.log | 623aff91a22bfaf637c9df2a404a3627c2253b21be4bba52cc848cdb0065687e |
| Canonical exit | build/gabbaboy/phase06-06-qualification-20261117T180131Z-0l1ndmx1/canonical.exit | 0 |
| Before / after fingerprint | build/gabbaboy/phase06-06-qualification-20261117T180131Z-0l1ndmx1/source-fingerprint.before and source-fingerprint.after | Both equal approved fingerprint |
| Preserved canonical artifacts manifest | build/gabbaboy/phase06-06-qualification-20261117T180131Z-0l1ndmx1/canonical-attempt-artifacts/manifest.tsv | 4860d5765cc6d4edcd07a83f569da622bcdfdd06890df007c8125e35a366b7c7 |
| Source CGB report | build/check/source-route.report | ef138716348aab0fac79a43ed2644656a55dc19527e97c40facb24c41c95e413 |
| Relocated-installed CGB report | build/check/relocation-reports/libfuturo-gabbaboy-relocate.Uv33K3CA/installed-route.report | b81d35f3334e1193c8cd7f10438483f635df423997362de1ae43f1dde1e6fcce |
| CGB source fixture / oracle | Fixture and oracle identities recorded in the paired source/installed reports | 0ae72990f785d63a4f7723edcf6c7c3833c7ffb2c4d1cf72a60c75a393537808 / 90da5ce5c8a85ac4f04ace9f71bad9c558efb91361773dececa433499ec071bb |
| Source package archives / consumer | Captured in canonical-attempt-artifacts manifest | libfuturo f656f96865103470c0aa434d5da903da1074fe6be9536ea20fea8a39f1c6337f; GabbaBoy 999d8d4d8cf3a2ddd4852648281503b555d7a8533fe7e82c8c2379ce5a0f99c3; consumer 109a872164b9a6233ccc26a5010088c0933783b35ba1528161b889cb24afcf86 |
| Installed package archives / consumer | Captured in canonical-attempt-artifacts manifest | libfuturo 9ea278be9fbee3e1de1429887e8722cce2ac81e14e7c4e1cc09765d8da1abe6b; GabbaBoy 4b0d0d9dcce802c2250d23a77722adc1f99592b8f24209e09d2d789659211883; consumer cfaa1126c60e7d81ea7023e7a7bdacd324d4719995d7c96d6114197da38b7c2d |

The preserved canonical snapshot contains 32 route output files and verifies
byte-for-byte against its manifest.

## API 8 route start

Started at 2026-11-17T18:22:49Z UTC after exclusive capture reservation and matching source/commit/core/target/API-cache rechecks. Command: bash scripts/check-muhtari-api8.sh.

- Log: $HOME/projects/libfuturo/build/gabbaboy/phase06-06-qualification-20261117T180131Z-0l1ndmx1/api8-attempt-20261117T182127Z-26caef1d/api8.log
- Exit: $HOME/projects/libfuturo/build/gabbaboy/phase06-06-qualification-20261117T180131Z-0l1ndmx1/api8-attempt-20261117T182127Z-26caef1d/api8.exit
- Source fingerprint before: $HOME/projects/libfuturo/build/gabbaboy/phase06-06-qualification-20261117T180131Z-0l1ndmx1/api8-attempt-20261117T182127Z-26caef1d/source-fingerprint.before
- Source fingerprint after: $HOME/projects/libfuturo/build/gabbaboy/phase06-06-qualification-20261117T180131Z-0l1ndmx1/api8-attempt-20261117T182127Z-26caef1d/source-fingerprint.after
- Preserved prior shared API 8 outputs manifest: $HOME/projects/libfuturo/build/gabbaboy/phase06-06-qualification-20261117T180131Z-0l1ndmx1/api8-attempt-20261117T182127Z-26caef1d/prior-shared-api8-outputs-manifest.tsv

## API 8 route outcome

The single authorized API 8 command exited 0 at 2026-11-17T18:25:27Z UTC.
Its before and after fingerprints both equal the approved
sha256:25793e06f72350401d75bf0629ca7b4d2f2873be02f32f61479b746b2f25254d.
The complete suite passed 17/17 in 151.08 seconds. The route's required-results
validator accepted both required source and installed rows; both reports bind
to the approved checkout, source fingerprint, Darwin/arm64 target and Muhtari
0.12.0 revision 363b2e338f69ad7a71c4c7df93f76eea6e6fed0a. The installed
report records checkout/build unavailable during downstream configure, build
and CTest.

| Evidence | Path | SHA-256 / result |
|---|---|---|
| API 8 run ID | api8-20261117T182249Z-43572 | Source and installed reports share this ID |
| API 8 outer log | build/gabbaboy/phase06-06-qualification-20261117T180131Z-0l1ndmx1/api8-attempt-20261117T182127Z-26caef1d/api8.log | 86d4742f4807dc25ddd224b2928fdff333893244048be41bd3d8455db27a26e8 |
| API 8 exit | build/gabbaboy/phase06-06-qualification-20261117T180131Z-0l1ndmx1/api8-attempt-20261117T182127Z-26caef1d/api8.exit | 0 |
| Before / after fingerprint | build/gabbaboy/phase06-06-qualification-20261117T180131Z-0l1ndmx1/api8-attempt-20261117T182127Z-26caef1d/source-fingerprint.before and source-fingerprint.after | Both equal approved fingerprint |
| Source route report | build/gabbaboy/phase06-06-qualification-20261117T180131Z-0l1ndmx1/api8-attempt-20261117T182127Z-26caef1d/api8-run-artifacts/source-route.report | e4477837e91048b7954e0fb7bf82816b6cc4a6934534e6997c9b20c69f8fb063 |
| Installed route report | build/gabbaboy/phase06-06-qualification-20261117T180131Z-0l1ndmx1/api8-attempt-20261117T182127Z-26caef1d/api8-run-artifacts/installed-route.report | f96a9f4549dfe97aa477571c4d60233532f6bb2332e378930f63036a52598021 |
| Required-results | build/gabbaboy/phase06-06-qualification-20261117T180131Z-0l1ndmx1/api8-attempt-20261117T182127Z-26caef1d/api8-run-artifacts/required-results.tsv | 9f92f5191ad4cc38c65c5d93cf03d44245f95d16d82df804cc64b87f6c4fcfa7; 2/2 passed |
| Preserved route artifact manifest | build/gabbaboy/phase06-06-qualification-20261117T180131Z-0l1ndmx1/api8-attempt-20261117T182127Z-26caef1d/api8-attempt-artifacts-manifest.tsv | 8e2b880682b9c7d132be43675a663333597fda14238572d0a565524b36e3c1d4; 78 files verified byte-for-byte |
| Prior shared API 8 outputs manifest | build/gabbaboy/phase06-06-qualification-20261117T180131Z-0l1ndmx1/api8-attempt-20261117T182127Z-26caef1d/prior-shared-api8-outputs-manifest.tsv | aa298757bb8d75307f195f530189fdec06ef8cc63bf4cacd6eabb42ae8f3a008; 6 prior files preserved |

The route's source build fingerprint is
sha256:88c19ff67d26adb8cc895da9b41ff85ea482778e98ced461bc2396e512e2cbc7.
The source and installed package archives, consumers, test sources, CTest
inventory/JUnit/logs and process facts are retained under the manifest above.
Both approved attempts are consumed. No further native route is authorized by
this decision.

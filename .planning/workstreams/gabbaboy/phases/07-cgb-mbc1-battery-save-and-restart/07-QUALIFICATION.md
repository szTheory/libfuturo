---
phase: 07-cgb-mbc1-battery-save-and-restart
workstream: gabbaboy
status: qualified
scope: local generated native-CGB MBC1 fixture through source and relocated installed consumers
---

# Phase 7 CGB MBC1 Qualification

## Selected claim

The planned claim is limited to the generated software fixture, pinned GabbaBoy
v0.3.0 source `a3f3390451f9a893aa47475f15a722ada86daaa6`, the public source and
relocated installed consumers, and local Darwin/arm64. It does not imply broad
CGB MBC1, retail-game, hardware, browser, other-platform, hosted CI, Playstead,
release, crash, power-loss, or cross-process locking support.

The fixture is 32,768 bytes with SHA-256
`650f7d8d7782862ea07db1bcdf0c4c48ca72c096051af3d8ef51f266473d4fc2`. It selects
native CGB `$143=$80`, MBC1 battery type `$147=$03`, ROM-size code `$148=$00`,
and RAM-size code `$149=$02`. Its media identity is
`gabbaboy-cgb-mbc1-battery-v1`, with an 8,192-byte loaded-cartridge span and
profile-level extent zero.

## Local route outcomes

| Route | Status | Capture and tested identity |
|---|---|---|
| Task 1 adversarial report controls | PASS | `cmake -DPROJECT_ROOT="$PWD" -P tests/gabbaboy_result_controls.cmake`; positive pair accepted, reason-specific mutations rejected, repeat validation left evidence unchanged |
| Task 2 fixture and public-doc contract | PASS | `bash scripts/check-gabbaboy-cgb-mbc1-preflight.sh --fixture-only` and `cmake -P cmake/CheckContract.cmake`; fixture is 32,768 bytes, header `80/03/00/02`, checksum valid, digest `650f7d8d7782862ea07db1bcdf0c4c48ca72c096051af3d8ef51f266473d4fc2` |
| Planned bounded `scripts/check.sh` retry | FAIL at required-result aggregation | Capture: `build/gabbaboy-phase7.vg2QApC7/`; started `2026-11-19T02:04:55Z`, ended `2026-11-19T02:12:40Z`, elapsed 7m45s; CTest 90/90 passed in 369.84s, including 43/43 source and 41/41 installed GabbaBoy tests |
| Separately authorized full canonical pair | FAIL at required-result aggregation | Capture: `build/gabbaboy-phase7.kX6dlzr5/`; started `2026-11-19T02:42:00Z`, ended `2026-11-19T02:51:09Z`, elapsed 9m09s; CTest 90/90 passed in 455.40s, but 2 of 103 required results failed because the installed report omitted the CGB MBC1 builder/checker source references |
| Focused relocated CGB MBC1 route after report repair | PASS | 8/8 selected cases; report `build/gabbaboy/relocation-reports/libfuturo-gabbaboy-relocate.eh6TJ1SV/installed-route.report`, SHA-256 `d63212a041118850f570c40860d02055c312f0fba8c04b6caf8f554c3cacf853`; references and copied artifact digests match source, fingerprint `sha256:9ba9e425e7dd21ab1355d3fdf2b5db712f884616592d07aed4638aca0e20c4f9` |
| Guarded full pair after the builder/checker-reference repair | FAIL at required-result aggregation | Capture: `build/gabbaboy-phase7.34xmwj0N/`; started `2026-11-19T03:25:21Z`, ended `2026-11-19T03:31:52Z`; CTest 90/90 passed in 294.23s, but 2 of 103 required rows failed because the installed report omitted the eight CGB MBC1 summary marker fields. The installed test log and process identities passed their checks; API 8 stayed gated. Captured source report SHA-256 `eab06adf4f32b0021731f19dbc6fdb4a13e8414ce8d44a071961ce5cb6ac0919`; installed report SHA-256 `e6f5d3b7c0ae9b2b7a3e0f66e7545eab43a75a65f8687ebf475e0fd5346aafce` |
| Earlier guarded canonical and API 8 pair | PASS | Capture: `build/gabbaboy-phase7.2EzlSxF8/`; canonical CTest 90/90 and required results 103/103; API 8 source 17/17, installed 7/7, and required results 2/2. Superseded by the integration-follow-up run below. |
| CGB MBC5 focused installed compatibility preflight | PASS | `sh tests/installed-consumer/relocate-gabbaboy.sh --preflight-cgb-mbc5 build/gabbaboy`; source preflight plus installed 8/8 passed at `sha256:cbb7c28e6fc9586fbc2db21eeca8b2367fc1c7e55c6b98422a91e077d02b4f65`; report `build/gabbaboy/relocation-reports/libfuturo-gabbaboy-relocate.4GB3Ib46/installed-cgb-mbc5-preflight.report`, SHA-256 `ef89f88e35ff27d573a9ff9d8c4cf61623f3da4c78094ac48fb75999cb1bb94f` |
| Final guarded canonical and API 8 pair after the compatibility-preflight repair | PASS | Capture: `build/gabbaboy-phase7.3MvgmDxV/`; canonical `04:22:19Z`–`04:28:36Z`, CTest 90/90 in 283.50s and required results 103/103; API 8 `04:28:41Z`–`04:29:52Z`, source 17/17, installed 7/7, required results 2/2. Both bind commit `2f9c97c954a9c8489fc5ba59ba5b145ba38a7fea` and fingerprint `sha256:cbb7c28e6fc9586fbc2db21eeca8b2367fc1c7e55c6b98422a91e077d02b4f65`. |
| Sequential Muhtari API 8 route | PASS | Run `api8-20261119T034608Z-97507`; report fingerprint matches canonical and before/after checkout captures |
| Checkout identity around the separately authorized full pair | MATCHED for that run only | `build/gabbaboy-phase7.kX6dlzr5/canonical.before` and `.after`: commit `2f9c97c954a9c8489fc5ba59ba5b145ba38a7fea`, fingerprint `sha256:2f73d66403676cd50f44f997a983245b418df4c50d270f8bf7ac9eb3f722a861` |
| Checkout identity around the final pair | MATCHED across both routes | Capture `build/gabbaboy-phase7.2EzlSxF8/`; commit `2f9c97c954a9c8489fc5ba59ba5b145ba38a7fea`, fingerprint `sha256:c577e4dc539f94b1c1841d18b3a437db9193c7e054431a3c47c9a408de902580` |

The planned retry's final `ValidateRequiredResults` stage reported
`required=103, failed=3, ctest_exit=0`. The three rejections were the source
CGB STOP compatibility test plus its source and installed consumer proof:
their output still serialized `behavior=2`, while the current contract requires
behavior revision 3. This was a stale marker, not a CGB MBC1 media or
save/restart failure. The retry's source report had SHA-256
`6667ac63154f258dadd7c512b78ee97c3e05558568be27bb0e56d541424c2c56` at
`build/check/source-route.report`, but that shared path was reused by the
subsequent full pair and the earlier report bytes were overwritten. Its
checksum remains recorded here; the raw source report is no longer available.
The raw installed report is
`build/check/relocation-reports/libfuturo-gabbaboy-relocate.K0ddkxW7/installed-route.report`
(SHA-256
`516eacb0cad433a94446b86b45108ed7d354c36d27cf2227835ffa61841da328`). These
installed bytes remain available as diagnostic output from the failed
aggregate, not a successful qualification report.

After that single bounded retry, the source STOP marker and its CTest expected
expression were corrected from behavior 2 to behavior 3. The focused
`gabbaboy_cgb_source_stop_compat` CTest passed 1/1. That correction changes the
worktree fingerprint to
`sha256:2f73d66403676cd50f44f997a983245b418df4c50d270f8bf7ac9eb3f722a861`.
No fresh full canonical report was bound to this corrected fingerprint at
that point, so the focused result did not upgrade the canonical route to PASS.
The plan's retry allowance had been used, and API 8 remained gated and unrun.
The separately authorized additional full pair and its result are recorded
below.

After that repair, the maintainer authorized one additional guarded full pair
at the corrected `2f73d664…` fingerprint. Its before/after identities matched.
CTest passed 90/90 in 455.40 seconds, but final aggregation reported
`required=103, failed=2, ctest_exit=0`. The source report passed its CGB MBC1
proof-field check. The installed report
`build/check/relocation-reports/libfuturo-gabbaboy-relocate.jOjh5wto/installed-route.report`
(SHA-256
`af1d57642a2fd6fb89ed22994a023afc32d73b264a91365223298d9df3bbb308`)
omitted `cgb_mbc1_fixture_builder_ref` and `cgb_mbc1_fixture_check_ref`, so the
paired result was rejected. The corresponding source report is
`build/check/source-route.report` (SHA-256
`0c5889923e244777a9657fa5066267a86466101e0cab594153abc529496df9b2`); the
source report itself passed the proof-field check. The wrapper gated API 8.

The next bounded full pair ran after the builder/checker references were fixed.
CTest passed 90/90 in 294.23 seconds, but aggregation again rejected 2 of 103
rows because the installed report did not serialize the eight CGB MBC1 summary
marker fields. The installed consumer log did contain the markers, and the
existing log/PID checks passed before packaging. Its captured source report is
`build/gabbaboy-phase7.34xmwj0N/canonical.report` (SHA-256
`eab06adf4f32b0021731f19dbc6fdb4a13e8414ce8d44a071961ce5cb6ac0919`); the
installed report is
`build/check/relocation-reports/libfuturo-gabbaboy-relocate.FDCRUob3/installed-route.report`
(SHA-256
`e6f5d3b7c0ae9b2b7a3e0f66e7545eab43a75a65f8687ebf475e0fd5346aafce`). The
validator stayed strict and API 8 remained gated. The producer now appends the
exact validator fields only after checking the installed log markers and
distinct process identities, and verifies that each field occurs exactly
once. A missing-marker-field negative control was added to the report-control
suite.

The installed report producer now emits both missing references. The focused
relocated route passed all eight CGB MBC1 cases, verified the exact 41-case
inventory with the eight selected JUnit/log results, and retained the
checkout/build/staging denial facts. Its report is
`build/gabbaboy/relocation-reports/libfuturo-gabbaboy-relocate.eh6TJ1SV/installed-route.report`
(SHA-256
`d63212a041118850f570c40860d02055c312f0fba8c04b6caf8f554c3cacf853`). It
records commit `2f9c97c954a9c8489fc5ba59ba5b145ba38a7fea` and current source
fingerprint
`sha256:9ba9e425e7dd21ab1355d3fdf2b5db712f884616592d07aed4638aca0e20c4f9`.
This is focused installed evidence, not the current full paired qualification.

The 07-03 guarded wrapper was adjusted to copy each fresh route report and
record its digest in the unique capture directory before failing on a
nonzero route status or identity mismatch. The earlier retry's shared
`source-route.report` was overwritten before it had been copied, so its raw
bytes could not be retained. Future failed runs will preserve the report when
it exists and is safe to copy.

The default sandbox could not launch the installed `sandbox-exec` profile. The
guarded routes used the elevated runner allowance, and the installed child's
existing deny profile successfully blocked checkout, build, and source staging
reads. This limitation did not bypass the child isolation checks.

The milestone integration review found that the optional CGB MBC5 preflight
still selected the 41-case full route while requesting only its eight CGB MBC5
tests, and its collector expected behavior revision 2 and an older two-path
denial record. Two focused runs stopped at those report-contract mismatches;
the eight installed tests themselves passed. The route now selects exactly its
eight cases and validates behavior revision 3 plus checkout/build/staging
denial. The corrected source and installed preflight passed, and the guarded
canonical/API 8 pair was repeated at the resulting exact fingerprint.

## Evidence record

The final run's complete source and installed artifacts, reports, required
results, CTest inventories/JUnit/logs, API 8 evidence directory, focused CGB
MBC1 and MBC5 reports, and the two resolved preflight diagnostics are retained
under `build/gabbaboy-phase7.3MvgmDxV/retained-evidence/`. The 142-file
manifest is `build/gabbaboy-phase7.3MvgmDxV/retained-evidence.sha256` (SHA-256
`067726a3c93ab5d4d3b954fc2d873dc259fee02ae6492f6bda19bc99f2222d5a`); all
entries were checked successfully. The final source report SHA-256 is
`b033c1327de0e52c46ed25aee292d0c234342d086feea5edbbe2c92b97468ab8`, the
installed GabbaBoy report is
`cab447de7a21efff221d8b7efc0e39f993cb58754f1f83edae6dd6a690a68759`, the API
8 source report is
`0273e891eb6810dd24303fdfcef68c3c66f7317ae328cd50a2e0aa7bf2563c2a`, and the
API 8 installed report is
`81d0aa8f4d3f3f1e3a26a41024302a3b68331f7db2faf763ec8f068f5bded594`. The
goal-backward verification is in [07-VERIFICATION.md](07-VERIFICATION.md).
The earlier focused Plan 07-02 installed report remains separately
documented in [07-02-SUMMARY.md](07-02-SUMMARY.md); it is not the final paired
qualification. Existing Phase 6 CGB MBC5 evidence remains in its own record.

**Qualification status: PASS for the selected local scope.** The generated
native-CGB MBC1 fixture passed source and relocated installed qualification
on Darwin/arm64 with the pinned GabbaBoy v0.3.0 source. The final source and
installed reports and sequential API 8 report bind the same commit and
`cbb7c28e…` fingerprint after the optional CGB MBC5 preflight repair. This does
not expand any of the scope limits above.

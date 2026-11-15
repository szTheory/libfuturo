---
phase: "05"
plan: "03"
status: failed
command: "./scripts/check.sh"
started: "2026-11-15T07:55:51Z"
completed: "2026-11-15T07:58:42Z"
duration_seconds: 171
target: "macOS 26.6.2 / Darwin-arm64"
source_commit: "e4ba898e20b5d974ed839044abd29e35ebd15c75"
source_worktree_fingerprint: "sha256:6653ee212bc00a5f1ffec6c788a372fb9afb1ac90c2bd5d34fd4b70eaede3f61"
---

# Phase 05 Final CGB Qualification — Failed

The one authorized canonical run did not qualify the CGB profile. The source
consumer route passed, but the relocated installed consumer could not establish
checkout/build isolation because macOS refused to apply the child sandbox. The
source-only result does not establish installed qualification.

## Run

| Field | Result |
|---|---|
| Command | `./scripts/check.sh` (invoked once) |
| Started / completed | 2026-11-15 07:55:51 UTC / 2026-11-15 07:58:42 UTC |
| Duration / exit | 171 seconds / 1 |
| Platform | macOS 26.6.2, Darwin/arm64; macOS 26.5 SDK |
| Toolchain | Apple clang 21.0.0; CMake 4.4.3; CTest 4.4.3 |
| Full CTest batch | 64/67 passed; 3 failed |
| Required-result validation | 80 required; 15 failed; `ctest_exit=8` |

## Exact source and fixture identities

- LibFuturo commit: `e4ba898e20b5d974ed839044abd29e35ebd15c75`.
- Current source worktree fingerprint: `sha256:6653ee212bc00a5f1ffec6c788a372fb9afb1ac90c2bd5d34fd4b70eaede3f61`.
- GabbaBoy: v0.3.0, CGB-CPU-E, source commit `a3f3390451f9a893aa47475f15a722ada86daaa6`.
- Profile/configuration: `gabbaboy-cgb-v1` / `gabbaboy-cgb-default`.
- Generated native-CGB fixture: 32,768 bytes, `sha256:ed9bb56b9b761a48de26f7bd52d53401de28f35d3bcb894d6168ce919857c4ac`.
- Generated DMG-compatibility fixture: 32,768 bytes, `sha256:50ba02df4b36f99ace5dd1d3201110560b26e9e10b89d796300162103b46f4db`.
- LibFuturo build ID: `sha256:19c6dc5ca81550cfe7aa23214006d6cd432d222d4a1f9530b68015845cada8b8`.
- Source archives: LibFuturo `sha256:74c256bd028af290e9a4096b465ca4c8e3b9a66c71763d493abd785d0759b1a8`; GabbaBoy `sha256:999d8d4d8cf3a2ddd4852648281503b555d7a8533fe7e82c8c2379ce5a0f99c3`.
- Source consumer executable: `sha256:b073b65022291c352315376bfeda4f5ac17e3662b7df2d90d6ebfc2a38bc57bd`.

## Reports and installed package identity

The current source route report is
[`build/check/source-route.report`](../../../../../build/check/source-route.report)
with identity `sha256:6aec6d69e0570d1c7c7f265f9cb9b7c1ab5afce7b1e64be74646187f80393757`.
It records `route_status=passed`, all 20 GabbaBoy source tests passed, and the
three CGB source CTests passed. The CTest log is
[`build/check/ctest-output.log`](../../../../../build/check/ctest-output.log)
(`sha256:63f477e1e5846c5acfc9efd10dbb9644d56a0e1a9da2c445aa05a4247d56157`);
the full required-result table is
[`build/check/required-results.tsv`](../../../../../build/check/required-results.tsv)
(`sha256:af0b2660d187fc12c2ab3bb898202d987a6f9fa8f23ce181a11fa4f065fe7bed`).

The relocation script retained a diagnostic install report at
`/private/tmp/libfuturo-gabbaboy-relocate.QoXcH3y9/relocation-report.txt` with
run ID `libfuturo-gabbaboy-relocate.QoXcH3y9`. It records the same LibFuturo
commit, source fingerprint, GabbaBoy source, profile, and fixture identities.
Its partial installed package identity is
`gabbaboy-0.3.0@a3f3390451f9a893aa47475f15a722ada86daaa6/archive=sha256:d90a807134a744f4351abbb2afa94a5499de01a5324855f7f73f173abeabd237`; the
installed LibFuturo archive is `sha256:cfe3083f1c2045fdf191d346285b294046959c6c433ce7ba7b39d00f671c8375`.
This diagnostic did not produce an installed consumer executable identity or
an `installed-route.report`, so it does not establish a source/installed
identity pair.

## Result and blocker

The source CGB session, refusal, and boundary tests passed. The complete CTest
batch failed in `gabbaboy_installed_consumer`, `installed_macos_host`, and
`process_tree_cleanup`. Each failure came from the child sandbox launch error
`sandbox-exec: sandbox_apply: Operation not permitted`; the required isolation
probe then reported that checkout/build reads were not blocked. The run's
diagnostics show checkout and build modes stayed `700`; this execution did not
change live permissions.

The canonical route therefore did not produce a valid relocated installed
CGB result, failed its overall required-result validation, and does not support
a CGB qualification or compatibility-completion claim. This plan's one final
canonical invocation is spent; no retry was made.

## Separately authorized route

**D-08, 2026-11-15:** The user approved planning one separate route as Plan 05-04. This does not alter the failed result above or restore Plan 05-03's spent invocation. Plan 05-04 must first run the relocated MBC5 preflight through `sandbox_permissions=require_escalated` and confirm that the child sandbox launches and checkout/build reads are denied. A failed preflight stops before the canonical route. Only after that preflight passes may Plan 05-04 invoke `./scripts/check.sh` once through the same host-permission path; no retry is authorized. Record that new route in `05-04-QUALIFICATION.md`, preserving this complete Plan 05-03 record.

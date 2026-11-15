---
phase: "05"
plan: "04"
status: failed
preflight_source_commit: "c08f5162122f5f04b74598dba859f73ccbe0d119"
canonical_source_commit: "3b2497d77e6e8d6be4beff83bef69ec9882e7c2f"
source_worktree_fingerprint: "sha256:6653ee212bc00a5f1ffec6c788a372fb9afb1ac90c2bd5d34fd4b70eaede3f61"
preflight_invocation_count: 1
preflight_exit_status: 0
preflight_status: passed
preflight_gate_evidence: "gabbaboy_installed_mbc5_preflight: tests=media,save-restart checkout=denied build=denied result=pass"
canonical_invocation_count: 1
canonical_exit_status: 1
canonical_status: failed
canonical_report_audit: complete
source_route_report_status: present
required_results_status: present
ctest_output_status: present
canonical_installed_report_path: "build/check/relocation-reports/libfuturo-gabbaboy-relocate.NwtgU2E5/installed-route.report"
canonical_installed_route_status: passed
---

# Phase 05 Plan 04 Qualification

This record is separate from [Plan 05-03's failed qualification](./05-QUALIFICATION.md). The earlier failure remains historical and spent. Plan 05-04's canonical route is eligible only after the preflight below passes; it has not run yet.

## Run-time source identity

| Field | Value |
|---|---|
| LibFuturo HEAD before preflight | `c08f5162122f5f04b74598dba859f73ccbe0d119` |
| Scoped source worktree fingerprint | `sha256:6653ee212bc00a5f1ffec6c788a372fb9afb1ac90c2bd5d34fd4b70eaede3f61` |
| Host | macOS 26.6.2, Darwin/arm64 |
| Command | `bash tests/installed-consumer/relocate-gabbaboy.sh --preflight-mbc5 build/check` |

The fingerprint covers the checked-in CMake, `cmake/`, `src/`, `include/`, `scripts/`, and `tests/` build inputs. Planning-only edits are outside that fingerprint. The build tree and checkout permissions were not changed.

## Preflight

| Field | Result |
|---|---|
| Invocation count | 1 |
| Started / completed | 2026-11-15T14:28:24Z / 2026-11-15T14:28:36Z |
| Duration | 12 seconds |
| Exit status | 0 |
| Status | Passed |
| Captured output | `/private/tmp/libfuturo-gabbaboy-05-04-preflight.log` |
| Retained route diagnostic | None; the successful preflight did not retain a relocation report |
| Gate evidence | `gabbaboy_installed_mbc5_preflight: tests=media,save-restart checkout=denied build=denied result=pass` |

preflight_invocation_count=1
preflight_exit_status=0
preflight_status=passed
preflight_gate_evidence=gabbaboy_installed_mbc5_preflight: tests=media,save-restart checkout=denied build=denied result=pass

Captured stdout and stderr:

```text
[  5%] Built target nesturbator_cpu
[  5%] Built target gabbaboy_core
[ 11%] Built target muhtari_cartdb
[ 38%] Built target muhtari_objs
[ 38%] Built target muhtari_cpu
[ 79%] Built target nesturbator
[ 82%] Built target muhtari
[ 94%] Built target libfuturo
[100%] Built target gabbaboy_source_consumer
gabbaboy_installed_mbc5_preflight: tests=media,save-restart checkout=denied build=denied result=pass
```

The exact success marker confirms that the child sandbox launched, the MBC5 media and save-restart checks passed, and reads from both checkout and build paths were denied. This satisfies D-08's precondition for the one separate Plan 05-04 canonical invocation.

## Canonical route — failed

canonical_invocation_count=1
canonical_exit_status=1
canonical_status=failed
canonical_report_audit=complete
source_route_report_status=present
required_results_status=present
ctest_output_status=present
canonical_installed_report_path=build/check/relocation-reports/libfuturo-gabbaboy-relocate.NwtgU2E5/installed-route.report
canonical_failure_evidence=CMake required-result validation failed: required=80 failed=2 ctest_exit=0 signal=none; source and installed GabbaBoy rows rejected because source target identity is absent

| Field | Result |
|---|---|
| Command | `./scripts/check.sh`, invoked once after the passing preflight |
| Started / completed | 2026-11-15T14:33:21Z / 2026-11-15T14:38:36Z |
| Duration / exit | 315 seconds / 1 |
| Host | macOS 26.6.2, Darwin/arm64 |
| Toolchain | Apple clang 21.0.0; CMake 4.4.3; CTest 4.4.3; macOS 26.5 SDK |
| Console stdout/stderr capture | `/private/tmp/libfuturo-gabbaboy-05-04-canonical.log` (`sha256:8363d6f25a6dec8ed5a6b02b30021c661df02842c10f3de5f11f398a27891651`) |
| CTest result | 67/67 passed; CTest process exit 0 |
| Required-result validation | 80 required; 78 passed, 2 failed; overall command exit 1 |
| Source route report | `build/check/source-route.report`; declared `route_status=passed`; SHA-256 `2d8458929f8340f84c0dddc5de5c6ca5515ee1a4184c791279e943f2f6b49a32` |
| Required-result table | `build/check/required-results.tsv`; SHA-256 `f9fe55e5e51ca2eb385c1041d59c7c0b43d29bd5d61e0fcf01f108c39bffcdf3` |
| CTest output | `build/check/ctest-output.log`; SHA-256 `feb6da1cb2dfe6975e441e5ab43a5d6dc7c4987fe8199f33605ef861c0064224` |
| Installed route report | `build/check/relocation-reports/libfuturo-gabbaboy-relocate.NwtgU2E5/installed-route.report`; `route_status=passed`; SHA-256 `837ce03d08f8240c43294889c0c5ccf38e9685102c7b9a834b3d34ae2308e675` |
| Installed report identity sidecar | `installed-route-report-identity.txt` records the same report SHA-256 |
| Isolation evidence | Installed report records checkout/build paths unavailable to the child; the MBC5 preflight also emitted the exact denial marker above |

The CTest batch passed all source and installed CGB cases, including three source CGB cases and 19 installed-consumer cases. The installed report records all 19 installed test results as passed and source/package/fixture/consumer artifacts. The final validator still rejects the route pair because the source report does not contain a separate `target` field.

### Exact source, fixture, package, consumer, and report identities

| Identity | Value |
|---|---|
| LibFuturo run-time HEAD | `3b2497d77e6e8d6be4beff83bef69ec9882e7c2f` |
| LibFuturo source worktree fingerprint | `sha256:6653ee212bc00a5f1ffec6c788a372fb9afb1ac90c2bd5d34fd4b70eaede3f61` |
| GabbaBoy | `0.3.0`, `a3f3390451f9a893aa47475f15a722ada86daaa6`, CGB-CPU-E |
| CGB profile/configuration | `gabbaboy-cgb-v1` / `gabbaboy-cgb-default` |
| Native-CGB generated fixture | 32,768 bytes, `sha256:ed9bb56b9b761a48de26f7bd52d53401de28f35d3bcb894d6168ce919857c4ac` |
| DMG-compatibility generated fixture | 32,768 bytes, `sha256:50ba02df4b36f99ace5dd1d3201110560b26e9e10b89d796300162103b46f4db` |
| Shared LibFuturo build ID | `sha256:6ab66af34f1823e5f22ce8b33126cabea0196783ffebdf01248fa29d1947cab6` |
| Source LibFuturo archive | `sha256:9ef38da584848e956373cceaa9e555acedf8c49834da4ddd59027b9da85f1541` |
| Source GabbaBoy archive | `sha256:999d8d4d8cf3a2ddd4852648281503b555d7a8533fe7e82c8c2379ce5a0f99c3` |
| Source consumer executable | `sha256:7efa131b87444d64a0b28a4266348abf4964f1caaf4a04a0a4212176c9308094` |
| Installed package identity | `gabbaboy-0.3.0@a3f3390451f9a893aa47475f15a722ada86daaa6/archive=sha256:d2ef9d193fe7eb6d9f4c7b32ade9b0e03fd22c09a18ade80acb2695529ce127b` |
| Installed LibFuturo archive | `sha256:80d1482ce9328a77882b92c9e231e8fd03d87501e053879f498577acb137c8d2` |
| Installed GabbaBoy archive | `sha256:d2ef9d193fe7eb6d9f4c7b32ade9b0e03fd22c09a18ade80acb2695529ce127b` |
| Installed consumer executable | `sha256:8a5bf1b480074243235be6d908725c4caf0e285cb0cd3ee084149d3527933747` |
| Installed unsanitized link-check executable | `sha256:e98875670303b84703c4e364642da14302b0e913fa8cfd22c0442bf104a3c0e8` |
| CTest JUnit / inventory / process facts | `sha256:44b01fc82563bc5266dd866c53707fad53769bdc543e0992d07d684cab27e970` / `sha256:47a3c8a9a0e600f7aaa01f4a8c06c926ccc5dd961f8d789b927cef229684b2f9` / `sha256:28ebe5afec686a8fa5cd446d3a34514bea4e162a6e0d9ea43039c301b91a68ad` |

### Failed required rows and cause

| Required row | Status | Validator reason |
|---|---|---|
| `consumer|source_gabbaboy_dmg` | failed | `source-source-identity-or-status-target` |
| `consumer|installed_gabbaboy_dmg` | failed | `source-source-identity-or-status-target` |

In `build/check/source-route.report`, the `target=Darwin/arm64` text is concatenated to the end of the preceding MBC5 oracle marker instead of beginning a new `target` field. The installed report has a separate `target=Darwin/arm64` field and its own route passed, but pair validation fails on the malformed source report first. The missing field is a report-formatting defect in the existing source output. This Plan 05-04 scope does not change source files.

The canonical report audit is complete: the source route report, required-result table, CTest output, and the installed route report identified in the canonical output are all present and inspected. The only non-required missing row is the expected `unsupported|hosted_current_profile` route; no hosted claim is made. The two required Gabbaboy rows above are failed, not skipped or absent.

## Outcome and authorization limit

Plan 05-04's MBC5 preflight passed and its sole canonical command completed. The canonical command did not qualify the source/installed pair because required-result validation rejects the missing source `target` field. Plan 05-03's earlier sandbox failure remains unchanged and spent. This Plan 05-04 invocation is also spent; no further canonical invocation is authorized by D-08. Keep `CONS-05`, `COMPAT-05`, and `CHECK-01` pending. All evidence remains bounded to generated fixtures and the pinned software model on local macOS arm64; it does not support a completed CGB qualification claim.

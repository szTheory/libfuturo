---
phase: "05"
plan: "04"
status: preflight-passed
source_commit: "c08f5162122f5f04b74598dba859f73ccbe0d119"
source_worktree_fingerprint: "sha256:6653ee212bc00a5f1ffec6c788a372fb9afb1ac90c2bd5d34fd4b70eaede3f61"
preflight_invocation_count: 1
preflight_exit_status: 0
preflight_status: passed
preflight_gate_evidence: "gabbaboy_installed_mbc5_preflight: tests=media,save-restart checkout=denied build=denied result=pass"
canonical_invocation_count: 0
canonical_status: not-run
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

## Canonical route

Not run at this stage. The single invocation is now authorized by the passing preflight; its outcome and report audit will be appended separately. No retry will be made. Plan 05-03 remains failed and spent.
